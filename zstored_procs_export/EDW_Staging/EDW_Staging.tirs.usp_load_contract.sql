-- Database: EDW_Staging
-- Schema: tirs
-- Procedure: usp_load_contract


--SELECT number, id, annual_aggregate_limit_rule, * FROM aw_src.tirs.treaties t where number = 20032

--SELECT TOp 1000 CONTRACT_NBR, ACTIVE_DT, CANCELBLE_FREQ, AGG_LMT_DESC, OCC_LMT_DESC, * FROM [EDW_Staging].[tirs].[contract] WHERE CONTRACT_NBR = '100012005'
--SELECT top 100 BRKR_CONT, PLCY_SRC, * FROM [EDW_preprod].dbo.map_contract_edw where BRKR_CONT IS NOT NULL AND PLCY_SRC = 'TIRS' order by start_date desc
--SELECT COUNT(*) FROM [EDW_Staging].[tirs].[contract]  -- 43146

--EXEC [EDW_Staging].[tirs].[usp_load_contract]
--select * from [EDW_Staging].tirs.contract

CREATE PROCEDURE [tirs].[usp_load_contract]
AS

SET NOCOUNT ON;

DECLARE @vs_process_name VARCHAR(100),
        @vn_last_processed_event_id BIGINT,
        @vn_max_event_id BIGINT,
        @vdt_process_start_datetime DATETIME,
        @vdt_process_end_datetime DATETIME,
        @vn_rows_processed BIGINT,
        @vdt_data_datetime DATETIME,
        @vs_user_message VARCHAR(8000),
        @vn_error INT,
        @vn_error_severity INT,
        @vn_error_state INT,
        @vs_object_name VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY

    BEGIN TRANSACTION;

		DECLARE @cdc_date DATETIME = (SELECT DATEADD(DAY, -2, CAST(etlData AS DATETIME)) FROM EDW_Staging.dbo._ETLControl WHERE etlKey = 'TIRS_CDC_Date' )
									
		IF OBJECT_ID('tempdb..#MAP_TIRS_UW_CDC') IS NOT NULL DROP TABLE #MAP_TIRS_UW_CDC

		-- change detection logic. the non-transaction level logic modified from [SRC_TIRS_DB].[SSIS].[usp_TIRS_UW_Drop_Create_MAP_TIRS_UW_CDC] 
		SELECT DISTINCT CONTRACT_NBR
		INTO #MAP_TIRS_UW_CDC
		FROM (
			SELECT convert(VARCHAR(10), trty_no) + '' + convert(VARCHAR(4), und_yr) AS CONTRACT_NBR 
			FROM SRC_TIRS_DB.DBO.trty_master tm
			INNER JOIN [EDW_PREPROD].[dbo].[MAP_CONTRACT_EDW] mc ON mc.CONTRACT_NBR = CONVERT(VARCHAR(10), trty_no) + CONVERT(VARCHAR(4), und_yr) collate database_default
				AND mc.END_DATE = '12/31/9999'
			WHERE 1 = 1
				AND (
					mc.RPT_OFF_NAME = 'Not classified at this level'
					OR mc.CNTRCT_STATUS_NAME = 'Not classified at this level'
					OR mc.UNDERWRITING_YEAR IS NULL
					OR mc.EFF_DT IS NULL
					OR mc.EXP_DT IS NULL
					OR (
						mc.ACTL_SGND_LN IS NULL
						AND tm.actual_sign_pct IS NOT NULL
						)
					OR CEDNG_COMPANY_NAME IS NULL
					OR CEDNG_COMPANY_NAME = 'Not classified at this level'
					OR CUR_UW_NAME IS NULL
					OR CUR_UW_NAME = 'Not classified at this level'
					OR BRKR_COMPANY_NAME IS NULL
					OR BRKR_COMPANY_NAME = 'Not classified at this level'
					OR EXPOS_TERR_NAME IS NULL
					OR EXPOS_TERR_NAME = 'Not classified at this level'
					OR CLMS_PROCSS_CLM_DEPT IS NULL
					OR CLMS_PROCSS_CLM_DEPT = 'Not classified at this level'
					OR COMPANY_DOMICILE_NAME IS NULL
					OR COMPANY_DOMICILE_NAME = 'Not classified at this level'
					OR NEW_RENW_NAME IS NULL
					OR NEW_RENW_NAME = 'Not classified at this level'
					OR PRO_RATA_XOL_NAME IS NULL
					OR PRO_RATA_XOL_NAME = 'Not classified at this level'
					)

			UNION ALL

			SELECT CONVERT(VARCHAR(10), trty_no) + '' + CONVERT(VARCHAR(4), und_yr) AS CONTRACT_NBR
			FROM SRC_TIRS_DB.dbo.EDW_UW_01General
			WHERE touch_dt >= @cdc_date

			UNION ALL

			SELECT CONVERT(VARCHAR(10), trty_no) + '' + CONVERT(VARCHAR(4), und_yr) AS CONTRACT_NBR
			FROM SRC_TIRS_DB.dbo.trty_section ts
			INNER JOIN SRC_TIRS_DB.dbo.trty_master tm ON tm.trty_key = ts.trty_key
			WHERE ts.touch_dt >= @cdc_date

			-- pick up any contracts which have new txns
			UNION ALL

			SELECT CONVERT(VARCHAR(10), trty_no) + '' + CONVERT(VARCHAR(4), underwriting_year) AS CONTRACT_NBR
			FROM  src_tirs_db.dbo.EDW_ACCTS_MasterView
			WHERE lastmod_dt >= @cdc_date OR touch_dt >= @cdc_date

			UNION ALL

			-- pick up any contracts which have new financials - byline_key not found in dest
			SELECT CAST(src.trty_no AS VARCHAR(30)) + src.underwriting_year AS CONTRACT_NBR
			FROM   src_tirs_db.dbo.EDW_ACCTS_MasterView src
			LEFT JOIN EDW_PREPROD.WHSUSR.RS_RI_ACCT dest ON CAST(src.byline_key AS VARCHAR(30)) = dest.BYLINE_KEY  
			WHERE dest.source_key = 4 AND dest.BYLINE_KEY IS NULL 

			UNION ALL

			-- pick up any contracts which have new financials - docnumber not found in dest
			SELECT CAST(src.trty_no AS VARCHAR(30)) + src.underwriting_year AS CONTRACT_NBR
			FROM   src_tirs_db.dbo.EDW_ACCTS_MasterView src
			LEFT JOIN EDW_PREPROD.WHSUSR.RS_RI_ACCT dest ON CAST(src.doc_no AS VARCHAR(30)) = dest.DOCUMENT_NUMBER 
			WHERE dest.source_key = 4 AND dest.DOCUMENT_NUMBER IS NULL
		) CDC

    TRUNCATE TABLE [tirs].[contract]

    INSERT INTO [tirs].[contract]
               ( CONTRACT_NBR
               , CONTRACT_NAME
               , FRNCHS_EST_AMT
               , FRNCHS_MIN_AMT
               , FRNCHS_MAX_AMT
               , STOP_PYMNT_FLG
               , STOP_PYMNT_TXT
               , STOP_PYMNT_DT
               , LC_LOSS_RATIO_BGN_PCT
               , LC_LOSS_RATIO_END_PCT
               , LC_EXCSS_RT_BGN_PCT
               , LC_EXCSS_RT_END_PCT
               , OCC_LMT_DESC
               ,[OCC_LMT_AMT]
               ,[OCC_LMT_PCT]
               ,[OCC_LMT_PCT_PREM]
               ,[OCC_LMT_AMT_CENT_PCT]
               ,[OCC_LMT_AWAC_AMT]
               ,[ANN_AGG_DED_LMT_DESC]
               ,[ANN_AGG_DED_LMT_AMT]
               ,[ANN_AGG_DED_LMT_PCT]
               ,[ANN_AGG_DED_LMT_PCT_PREM]
               ,[ANN_AGG_DED_AMT_CENT_PCT]
               ,[ANN_AGG_DED_AWAC_AMT]
               ,[CUR_LR_CAP_LMT_DESC]
               ,[CUR_LR_CAP_LMT_AMT]
               ,[CUR_LR_CAP_LMT_PCT]
               ,[CUR_LR_CAP_LMT_PCT_PREM]
               ,[CUR_LR_AMT_CENT_PCT]
               ,[CUR_LR_AWAC_AMT]
               , AGG_LMT_DESC
               ,[AGG_LMT_AMT]
               ,[AGG_LMT_PCT]
               ,[AGG_LMT_PCT_PREM]
               ,[AGG_LMT_AMT_CENT_PCT]
               ,[AGG_LMT_AWAC_AMT]
               ,[SOB_TRTY_PCT]
               ,[SOB_DIRECT_PRM_PCT]
               ,[SOB_TOTAL_PCT]
               ,[SOB_RETRO_PCT]
               , SOB_RETRO_FAC_PCT
               , PROFIT_COMM_TYP
               ,[PROFIT_COMM_ADJ_FREQ]
               ,[PROFIT_COMM_ADJ_FNL_DT]
               , PROFIT_COMM_ADJ_FRST_DT
               , INDXN_CLSE_TYPE
               , INDXN_CLSE_MRGN
               ,[INDXN_CLSE_CURR]
               ,[INDXN_CLSE_INDX]
               ,[INDXN_CLSE_INDX_NM]
               ,[INDXN_CLSE_DT]
               ,[CANCELED_DT]
               ,[CANCELED_BY]
               ,[CANCELED_RSN]
               ,[CANCELBLE_DAYS]
               ,[CANCELBLE_FREQ]
               ,[XPL_DESC]
               ,[XPL_OCC_LMT]
               ,[XPL_PCT]
               ,[XPL_ANN_AGG]
               ,[ECO_DESC]
               ,[ECO_OCC_LMT]
               ,[ECO_PCT]
               ,[ECO_ANN_AGG]
               , MGMT_EXP_AFTR
               , ACTIVE_DT
               ,[REACTIVE_DT]
               ,[TERM_CONTNS]
               ,[PNOC_BY]
               ,[GRP_NAME]
               , AWAC_LND_REFR
               , PSAC_NBR
               ,[LIRMA_BUS]
               ,[AUTHRZD_LN_PCT]
               ,[EST_SGND_LN_PCT]
               ,[ACTL_SGND_LN]
               ,ASSTD_TRTY_NBR
               ,[US_COAST]
               ,[CLMS_PROCSS_CLM_DEPT]
               ,[INCL_WORKERS_COMP]
               ,[ACTL_REV]
               ,[INRNG_RI]
               ,[AUTO_CALC_UNERND_PREM]
               ,[ASSM_LIAB_CUT]
               ,[REV_QUAL_CNTRL]
               ,[ACCMD_BUS]
               ,[UNUSL_LOSS_LMTNS]
               ,[AWAC_LEAD]
               ,[UNDERWRITING_YEAR]
               ,[TIRS_UW_VER_NBR]
               ,[RENEW_SUBMSS]
               ,[CRTD]
               ,[LAST_UPDT]
               , LC_CDNG_CMP_TKBK_BEG
               ,[LP_LOSS_RATIO_BEG_PCT]
               ,[LP_LOSS_RATIO_END]
               ,[LLOYDS_BOX]
               ,[SGND_LN_SLIP_ORD_PCT]
               ,[SLIP_ORDR_PCT]
               ,[DWNGRD_CLSE]
               ,[RTNG_AGNCY_TRIG]
               ,[TWO_WAY_TRIG]
               ,[THRSH]
               ,[TIME_PRD]
               ,[CDNG_COMPANY_REF]
               ,[CDNG_COMPANY_CONT]
               ,[BRKR_REF]
               ,[BRKR_CONT]
               ,[BILL_COMPANY_REF]
               ,[BILL_COMPANY_CONT]
               ,[INCEPT_DT]
               ,[EFF_DT]
               ,[EXP_DT]
               ,[LP_CDNG_CMP_TKBK_BEG_PCT]
               ,[TERMS_TRD_DT]
               ,[LAST_UW_AUDIT_DT]
               ,[MULTI_YR_FROM]
               ,[MULTI_YR_TO]

               ,[PLCY_SRC]
               ,[FINANCIAL_LOB]
               ,[LMT_EXCHANGE_RATE]
               ,[WRRNT_RSK_PRG]
               ,[CONTRACT_REFERENCE]
               ,[WRRNT_INDSTR_LOSS]
               , BRKR_PARENT_CD
               , DIV_CD
               , DEPT_CD
               , SUB_DEPT_CD
			   ,BRKR_COMPANY_CD
               , BILLING_COMPANY_CD
               , CEDNG_COMPANY_CD
               , MGA_COMPANY_CD
               , CNTRCT_STATUS_NAME
               , TRTY_TYPE_CD
               
               , RPT_OFF_CD
               , EXPOS_TERR_CD
               , NBC_EXPOS_CD
               , LYR_CD
               , TRROR_EXPOS_CD
               , SCHDL_COMPANY_CD  -- this is needed in aw_stg.cognos.map_contract
               , CUR_UW_CD
               , ASSM_CEDED_CD  -- this is needed in aw_stg.cognos.map_contract
               , TRTY_FAC_CD
               , PRO_RATA_XOL_NAME
               , NEW_RENW_CD
               , CTRY_CD
               --, ActuarialLob
               --section level attributes???
               ,[LMT_CURR_CD]
               ,[LMT_CURR_NAME]
               , MGMT_BASE
               , COMM_PCT
			   ,LAST_UPDT_USER_CD
			   ,CNTRCT_PRTY_CD
			   ,DFND_ACT_EXPOS_CD
			   ,ORIG_UW_CD
			   ,Y2K_EXPOS_CD
               --, RI_COV_CD  -- also at section level
               --, PREM_ADJ_FREQ_CD
               --, TIRS_UW_ALAE_CD
               --, RT_BASIS_CD
               --, LOSS_PRD_CD
               --, LOSS_BASIS_CD
               --, ATTACH_BASIS_CD
    )
	SELECT CAST(cnt.trty_no AS VARCHAR(20)) + CAST(cnt.und_yr AS VARCHAR(4)) AS CONTRACT_NBR
               , cnt.CONTRACT_NAME
               , losslmt.FRNCHS_EST_AMT
               , losslmt.FRNCHS_MIN_AMT
               , losslmt.FRNCHS_MAX_AMT
               , bkrdates.STOP_PYMNT_FLG
               , bkrdates.STOP_PYMNT_TXT
               , ISNULL(bkrdates.STOP_PYMNT_DT, '01/01/1900') AS STOP_PYMNT_DT
               , losslmt.LC_LOSS_RATIO_BGN_PCT
               , losslmt.LC_LOSS_RATIO_END_PCT
               , losslmt.LC_EXCSS_RT_BGN_PCT
               , losslmt.LC_EXCSS_RT_END_PCT
               , losslmt.OCC_LMT_DESC
               ,losslmt.[OCC_LMT_AMT]
               ,losslmt.[OCC_LMT_PCT]
               ,losslmt.[OCC_LMT_PCT_PREM]
               ,losslmt.[OCC_LMT_AMT_CENT_PCT]
               ,losslmt.[OCC_LMT_AWAC_AMT]
               ,losslmt.ANN_AGG_LMT_DESC AS [ANN_AGG_DED_LMT_DESC]

               ,losslmt.[ANN_AGG_DED_LMT_AMT]-- added to vw_LKP_TIRS_UW_Contract_LossLimitsTreaty
               ,losslmt.[ANN_AGG_DED_LMT_PCT]-- as above
               ,losslmt.[ANN_AGG_DED_LMT_PCT_PREM]-- as above
               ,losslmt.[ANN_AGG_DED_AMT_CENT_PCT]-- as above
               ,losslmt.[ANN_AGG_DED_AWAC_AMT]-- as above
               ,losslmt.[CUR_LR_CAP_LMT_DESC]-- as above
               ,losslmt.[CUR_LR_CAP_LMT_AMT]-- as above
               ,losslmt.[CUR_LR_CAP_LMT_PCT]-- as above-- as above
               ,losslmt.[CUR_LR_CAP_LMT_PCT_PREM]-- as above
               ,losslmt.[CUR_LR_AMT_CENT_PCT]-- as above
               ,losslmt.[CUR_LR_AWAC_AMT]-- as above
			   
               ,losslmt.AGG_LMT_DESC
               ,losslmt.[AGG_LMT_AMT]
               ,losslmt.[AGG_LMT_PCT]
               ,losslmt.[AGG_LMT_PCT_PREM]
               ,losslmt.[AGG_LMT_AMT_CENT_PCT]
               ,losslmt.[AGG_LMT_AWAC_AMT]
               ,cnt.[SOB_TRTY_PCT]
               ,cnt.[SOB_DIRECT_PRM_PCT]
               ,cnt.[SOB_TOTAL_PCT]
               ,cnt.[SOB_RETRO_PCT]
               ,cnt.SOB_RETRO_FAC_PCT
               ,pftcomm.PROFIT_COMM_TYP
               ,pftcomm.[PROFIT_COMM_ADJ_FREQ]
               ,pftcomm.[PROFIT_COMM_ADJ_FNL_DT]
               ,pftcomm.PROFIT_COMM_ADJ_FRST_DT
               ,losslmt.INDXN_CLSE_TYP INDXN_CLSE_TYPE
               ,losslmt.INDXN_CLSE_MRGN
               ,losslmt.[INDXN_CLSE_CURR]
               ,losslmt.[INDXN_CLSE_INDX]
               ,losslmt.[INDXN_CLSE_INDX_NM]
               ,ISNULL(NULLIF(losslmt.[INDXN_CLSE_DT],''),'01/01/1900') AS [INDXN_CLSE_DT]
			   ,ISNULL(bkrdates.[CANCELED_DT],'01/01/1900') AS [CANCELED_DT]
               ,bkrdates.[CANCELED_BY]
               ,bkrdates.[CANCELED_RSN]
               ,bkrdates.[CANCELBLE_DAYS]
               ,bkrdates.[CANCELBLE_FREQ]
               ,losslmt.[XPL_DESC]
               ,losslmt.[XPL_OCC_LMT]
               ,losslmt.[XPL_PCT]
               ,losslmt.[XPL_ANN_AGG]
               ,losslmt.[ECO_DESC]
               ,losslmt.[ECO_OCC_LMT]
               ,losslmt.[ECO_PCT]
               ,losslmt.[ECO_ANN_AGG]
               ,pftcomm.MGMT_EXP_AFTR
               ,ISNULL(bkrdates.ACTIVE_DT,'01/01/1900') AS ACTIVE_DT
			   ,ISNULL(bkrdates.[REACTIVE_DT],'01/01/1900') AS [REACTIVE_DT]
               ,bkrdates.[TERM_CONTNS]
               ,bkrdates.[PNOC_BY]
               ,cnt.[GRP_NAME]
               ,cnt.AWAC_LND_REFR
               ,cnt.PSAC_NBR
               ,cnt.[LIRMA_BUS]
               ,cnt.[AUTHRZD_LN_PCT]
               ,cnt.[EST_SGND_LN_PCT]
               ,cnt.[ACTL_SGND_LN]
               ,cnt.ASSTD_TRTY_NBR
               ,cnt.[US_COAST]
               ,cnt.[CLMS_PROCSS_CLM_DEPT]
               ,cnt.[INCL_WORKERS_COMP]
               ,cnt.[ACTL_REV]
               ,cnt.[INRNG_RI]
               ,cnt.[AUTO_CALC_UNERND_PREM]
               ,cnt.[ASSM_LIAB_CUT]
               ,cnt.[REV_QUAL_CNTRL]
               ,cnt.[ACCMD_BUS]
               ,cnt.[UNUSL_LOSS_LMTNS]
               ,cnt.[AWAC_LEAD]
               ,cnt.und_yr AS [UNDERWRITING_YEAR]
               ,cnt.[TIRS_UW_VER_NBR]
               ,cnt.[RENEW_SUBMSS]
               ,cnt.[CRTD]
               ,cnt.[LAST_UPDT]
			   ,losslmt.LC_CDNG_CMP_TKBK_BEG-- added to vw_LKP_TIRS_UW_Contract_LossLimitsTreaty
               ,losslmt.[LP_LOSS_RATIO_BEG_PCT]-- added to vw_LKP_TIRS_UW_Contract_LossLimitsTreaty
               ,losslmt.[LP_LOSS_RATIO_END]
               ,cnt.[LLOYDS_BOX]
               ,cnt.[SGND_LN_SLIP_ORD_PCT]
               ,cnt.[SLIP_ORDR_PCT]
               ,cnt.[DWNGRD_CLSE]
               ,cnt.[RTNG_AGNCY_TRIG]
               ,cnt.[TWO_WAY_TRIG]
               ,cnt.[THRSH]
               ,cnt.[TIME_PRD]
               ,bkrdates.[CDNG_COMPANY_REF]
               ,bkrdates.[CDNG_COMPANY_CONT]
               ,bkrdates.[BRKR_REF]
               ,bkrdates.[BRKR_CONT]
               ,bkrdates.[BILL_COMPANY_REF]
               ,bkrdates.[BILL_COMPANY_CONT]
               ,bkrdates.[INCEPT_DT]
               ,bkrdates.[EFF_DT]
               ,bkrdates.[EXP_DT]
               ,losslmt.[LP_CDNG_CMP_TKBK_BEG_PCT] 
               ,ISNULL(bkrdates.[TERMS_TRD_DT],'01/01/1900') AS [TERMS_TRD_DT]
			   ,ISNULL(bkrdates.[LAST_UW_AUDIT_DT],'01/01/1900') AS [LAST_UW_AUDIT_DT]
			   ,ISNULL(bkrdates.[MULTI_YR_FROM],'01/01/1900') AS [MULTI_YR_FROM]
			   ,ISNULL(bkrdates.[MULTI_YR_TO],'01/01/1900') AS [MULTI_YR_TO]
               ,'TIRS' AS [PLCY_SRC]
               ,cnt.FIN_LOB AS [FINANCIAL_LOB]
               ,NULL AS [LMT_EXCHANGE_RATE] 
               ,losslmt.WRRNT_RSK_PRG AS [WRRNT_RSK_PRG]
               ,CAST(cnt.trty_no AS VARCHAR(20)) + CAST(cnt.und_yr AS VARCHAR(4)) AS [CONTRACT_REFERENCE] -- space for useful info if required
               ,losslmt.WRRNT_INDSTR_LOSS
               ,brk.BRKR_PARENT_KEY AS BRKR_PARENT_CD
               ,cnt.DIV_CD
               ,cnt.DEPT_CD
               ,cnt.SUB_DEPT_CD
			   ,brk.BRKR_COMPANY_CD 
               ,ISNULL(bkrdates.BILL_COMPANY_CD, '-9999') AS BILLING_COMPANY_CD
               ,ISNULL(bkrdates.CEDNG_COMPANY_CD, '-9999') AS CEDNG_COMPANY_CD
               ,ISNULL(bkrdates.MGA_COMPANY_CD, '-9999') AS MGA_COMPANY_CD
               ,cnt.CNTRCT_STATUS_CD AS CNTRCT_STATUS_NAME -- mapping the code to this column as there is a dupe be_name in EDW_PREPROD.cognos.ATT_CNTRCT_STATUS
               ,NULL AS TRTY_TYPE_CD -- section level
               ,cnt.RPT_OFF_CD
               ,cnt.EXPOS_TERR_CD
               ,cnt.NBC_EXPOS_CD
               ,NULL LYR_CD -- section levelri_c
               ,cnt.TRROR_EXPOS_CD
               ,bkrdates.SCHDL_COMPANY_CD
               ,cnt.CUR_UW_CD
               ,cnt.ASSM_CEDED_CD 
               ,cnt.TRTY_FAC_CD
               ,prorata.PRO_RATA_XOL_NAME
               ,cnt.NEW_RENW_CD
               ,cnt.CTRY_CD
               ,acc.[LMT_CURR_CD]
               ,lmtcurr.CURR_NAME AS [LMT_CURR_NAME]
               ,pftcomm.MGMT_BASE
               ,pftcomm.COMM_PCT 
			   ,cnt.LAST_UPDT_USER_CD
			   ,cnt.CNTRCT_PRTY_CD
			   ,cnt.DFND_ACT_EXPOS_CD
			   ,cnt.ORIG_UW_CD
			   ,cnt.Y2K_EXPOS_CD
               --,NULL AS RI_COV_CD  -- section level
               --,NULL AS PREM_ADJ_FREQ_CD -- section level
               --,NULL AS TIRS_UW_ALAE_CD -- section level, UW_ALAE
               --,NULL AS RT_BASIS_CD -- section level
               --,NULL AS LOSS_PRD_CD -- section level
               --,NULL AS LOSS_BASIS_CD -- section level
               --,NULL AS ATTACH_BASIS_CD -- section level
	FROM SRC_TIRS_DB.SSIS.vw_TIRS_UW_Contract_General cnt
	LEFT JOIN SRC_TIRS_DB.SSIS.vw_LKP_TIRS_UW_Contract_LossLimitsTreaty losslmt ON cnt.trty_no = losslmt.trty_no AND cnt.und_yr = losslmt.und_yr
	LEFT JOIN  SRC_TIRS_DB.SSIS.vw_LKP_TIRS_UW_Contract_04Acct acc ON cnt.trty_no = acc.trty_no AND cnt.und_yr = acc.und_yr
	LEFT JOIN  SRC_TIRS_DB.SSIS.vw_LKP_TIRS_UW_Contract_BrokerDates bkrdates ON cnt.trty_no = bkrdates.trty_no AND cnt.und_yr = bkrdates.und_yr
	LEFT JOIN  SRC_TIRS_DB.SSIS.vw_LKP_TIRS_UW_Contract_ProfitComm pftcomm ON cnt.trty_no = pftcomm.trty_no AND cnt.und_yr = pftcomm.und_yr
	LEFT JOIN SRC_TIRS_DB.SSIS.vw_TIRS_UW_BrokerCompany brk ON bkrdates.BRKR_COMPANY_CD = brk.BRKR_COMPANY_CD
	LEFT JOIN SRC_TIRS_DB.SSIS.vw_TIRS_UW_ProRataXOL prorata ON cnt.PRO_RATA_XOL_CD = prorata.PRO_RATA_XOL_CD
	LEFT JOIN [tirs].[currencies] lmtcurr ON acc.LMT_CURR_CD = lmtcurr.curr_cd 
	WHERE CAST(cnt.trty_no AS VARCHAR(20)) + CAST(cnt.und_yr AS VARCHAR(4)) IN (SELECT CONTRACT_NBR FROM #MAP_TIRS_UW_CDC)

	-- below logic adapted from SRC_TIRS_DB.SSIS.usp_TIRS_UW_Contract_Financial_LOB
	UPDATE CNTRCT
	SET FINANCIAL_LOB = MAP.FIN_LOB
	FROM EDW_Staging.tirs.contract CNTRCT
		LEFT JOIN EDW_Staging.tirs.reportingOffice REP
			ON CNTRCT.RPT_OFF_CD = REP.RPT_OFF_CD
		LEFT JOIN EDW_Staging.tirs.subDepartments SD
			ON CNTRCT.SUB_DEPT_CD = SD.SUB_DEPT_CD
		LEFT JOIN EDW_Staging.tirs.departments D
			ON CNTRCT.DEPT_CD = D.DEPT_CD
		LEFT JOIN EDW_Staging.tirs.divisions DIV
			ON CNTRCT.DIV_CD = DIV.DIV_CD
		JOIN EDW_PREPROD.dbo.MAP_TIRS_FINANCIAL_LOB MAP
			ON REP.RPT_OFF_NAME COLLATE DATABASE_DEFAULT = MAP.RPT_OFF_NAME
			   AND D.DEPT_NAME COLLATE DATABASE_DEFAULT = MAP.DEPT_NAME
			   AND DIV.DIV_NAME COLLATE DATABASE_DEFAULT = MAP.DIV_NAME
			   AND SD.SUB_DEPT_NAME COLLATE DATABASE_DEFAULT = MAP.sub_dept_nm;

	--rowcount for etl_controller record
    SELECT @vn_rows_processed = COUNT(*) FROM EDW_STAGING.tirs.contract

    /*Gather info for etl_controller*/
	
    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime =
    (
        SELECT sql_date FROM ETL.dbo.day WHERE today = 1
    );

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = NULL,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    COMMIT TRANSACTION;

END TRY
BEGIN CATCH

    IF @@TRANCOUNT > 0
    BEGIN
        ROLLBACK TRANSACTION;
    END;

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

    SET @vs_user_message
        = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
          + CAST(@vn_max_event_id AS VARCHAR) + '.';

    /*Update etl_controller:*/

    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                                       @pn_rows_processed = @vn_rows_processed,
                                       @pdt_process_start_datetime = @vdt_process_start_datetime,
                                       @pdt_data_datetime = @vdt_data_datetime,
                                       @pdt_process_end_datetime = @vdt_process_end_datetime,
                                       @pn_error_number = @vn_error,
                                       @ps_comment = @vs_user_message,
                                       @pn_max_processed_event_id = @vn_max_event_id;

    /*Log error in error_log table */

    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
                                  @object_name = @vs_object_name,
                                  @user_message = @vs_user_message,
                                  @status = 0,
                                  @remedy = 'Contact EDW team';

    /*Raise error to SQL Agent*/

    SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();

    RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

END CATCH;
