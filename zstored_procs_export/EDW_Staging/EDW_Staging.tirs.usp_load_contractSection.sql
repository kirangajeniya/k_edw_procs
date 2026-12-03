-- Database: EDW_Staging
-- Schema: tirs
-- Procedure: usp_load_contractSection


--SELECT SUB_PREM_TYPE, * FROM EDW_Staging.[tirs].[contractSection] WHERE SUB_PREM_TYPE IS NOT NULL
/*
SELECT TOP 1000 INIT_BASE_CURR FROM EDW_Staging.[tirs].[contractSection] WHERE INIT_BASE_CURR IS NOT NULL
SELECT TOP 1000 LIMIT_CURR_CD FROM EDW_Staging.[tirs].[contractSection] WHERE LIMIT_CURR_CD IS NOT NULL

SELECT TOP 1000 LIMIT_CURR_NAME FROM EDW_Staging.[tirs].[contractSection] WHERE LIMIT_CURR_NAME IS NOT NULL
SELECT TOP 1000 BRKRG_CURR FROM EDW_Staging.[tirs].[contractSection] WHERE BRKRG_CURR IS NOT NULL
SELECT TOP 1000 SEC_INDXN_CLSE_CURR FROM EDW_Staging.[tirs].[contractSection] WHERE SEC_INDXN_CLSE_CURR IS NOT NULL
*/
--SELECT CNTRCT_SEC_NBR, COUNT(*) FROM EDW_Staging.[tirs].[contractSection] GROUP BY CNTRCT_SEC_NBR HAVING COUNT(*) > 1 ORDER BY COUNT(*) DESC
--SELECT LIMIT_CURR_CD, LIMIT_CURR_NAME, COUNT(*) FROM EDW_Staging.[tirs].[contractSection] GROUP BY LIMIT_CURR_CD, LIMIT_CURR_NAME ORDER BY LIMIT_CURR_CD, LIMIT_CURR_NAME

-- exec [tirs].[usp_load_contractSection]
-- select top 1000 * from [tirs].[contractSection]

CREATE PROCEDURE [tirs].[usp_load_contractSection]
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
	
    TRUNCATE TABLE [tirs].[contractSection]

    INSERT INTO [tirs].[contractSection]
               ([CNTRCT_SEC_NBR]
               , CNTRCT_SEC_NAME
               , CONTRACT_NBR
               , CNTRCT_SEC_TYPE
               ,[TRTY_TYP]
			   ,[TRTY_TYPE_CD]
			   ,[SUNST]
               ,[SUNST_MO]
               ,[SUBJECT_PREMIUM__]
               ,[MAX_PLCY_LMT_AMT]
               ,[PLCY_LEN_MAX]
               ,[PLCY_LEN_AVG]
               , PLCY_RETRO_DT_MAX
               , PLCY_RETRO_DT_AVG
               , LIMIT_CURR_CD
               , LIMIT_CURR_NAME
               , EXT_RPT_PRD_MONTH_MAX
               , EXT_RPT_PRD_MONTH_AVG
               , CMN_PLCY_INCEPT_MAX
               , CMN_PLCY_EXPR_MAX
               , PREM_CLMS_PCT
               , PREM_OCC_PCT
               , MAX_PLCY_LMT_CLM
               , MAX_PLCY_LMT_OCC
               ,[APP_LMT]
               ,[ACTL_SGN_LN_PCT]
               ,[EST_LOSS]
               ,[STD_DEV]
               ,[RELCT_FCT]
               , FXD_RT_EXCH
               , ACCM_LMT
               , TRTY_LMT_AMT
               ,[RTN_AMT]
               ,[AWAC_LMT_AMT]
               , CO_INSR_FCT
               , ADJ_DT_FROM
               , ADJ_DT_TO
               ,[RT]
               , PAYBACK
               , EXPCT_LOSS_RATIO
               , RT_LN
               , EXPCT_MRGN
               , CAT_MOD_TYPE
               , CAT_MOD_VER
               , INIT_BASE_CURR
               ,[CEDNG_COMM_FLAT_PCT]
               ,[CEDNG_COMM_OVRRD_ORIG_PLS]
               ,[CEDNG_COMM_OVRRD_OF]
               , CEDNG_COMM_OVRRD_NOT_EXCD
               ,[CEDNG_COMM_OVRRD_PCT_OF]
               ,[CEDNG_COMM_PREM_TAX]
               ,[CEDNG_COMM_SURVEY_FEE_PCT]
                , BRKRG_PCT
               ,[BRKRG_OF]
               ,[BRKRG_CURR]
               ,[NO_CLM_BONUS_PCT]
               , NO_CLM_BONUS_DT 
               , RPRT_FREQ_CD
               , RPRT_FREQ_TXT
               , ANN_RPTD_LOSS_RES
               , PREM_ADJ_DT
               , RPRT_DAYS
               , PREM_CURR
               , REM_DAYS
               , DEPOSIT_PREMIUM
               ,[NBR_INSTL]
               , MIN_PREM
               , CNFRM_DAYS
               , PREM_WRRNT_DAYS
               , SUB_PREM_TYPE
               , GRSS_UP_PREM_PCT
               ,[SEC_AGG_LMT_DESC]
               ,[SEC_AGG_LMT_AMT]
               ,[SEC_AGG_LMT_PCT]
               ,[SEC_AGG_LMT_PCT_PREM]
               ,[SEC_AGG_LMT_AMT_CENT_PCT]
               ,[SEC_AGG_LMT_AWAC_AMT]
               ,[SEC_OCC_LMT_DESC]
               ,[SEC_OCC_LMT_AMT]
               ,[SEC_OCC_LMT_PCT]
               , SEC_OCC_LMT_PCT_PREM
               , SEC_OCC_LMT_AMT_CENT_PCT
               ,[SEC_OCC_LMT_AWAC_AMT]
               ,[SEC_ANN_AGG_LMT_DESC]
               ,[SEC_ANN_AGG_LMT_AMT]
               ,[SEC_ANN_AGG_LMT_PCT]
               ,[SEC_ANN_AGG_LMT_PCT_PREM]
               ,[SEC_ANN_AGG_AMT_CENT_PCT]
               ,[SEC_ANN_AGG_AWAC_AMT]
               ,[SEC_CUR_LOSS_CAP_LMT_DESC]
               ,[SEC_CUR_LOSS_CAP_LMT_AMT]
               , SEC_CUR_LOSS_CAP_LMT_PCT
               ,[SEC_CUR_LOSS_AMT_CENT_PCT]
               ,[SEC_CUR_LOSS_AWAC_AMT]
               ,[SEC_FRNCHS_MIN_AMT]
               ,[SEC_FRNCHS_MAX_AMT]
               ,[SEC_FRNCHS_EST_AMT]
               ,[SEC_WRRNT_RSK_PRG]
               ,[SEC_WRRNT_INDSTR_LOSS]
               ,[SEC_LC_LOSS_RATIO_BGN_PCT]
               ,[SEC_LC_LOSS_RATIO_END_PCT]
               ,[SEC_LC_EXCSS_RT_BGN_PCT]           
               ,[SEC_LC_EXCSS_RT_END_PCT]
               ,[SEC_LC_CC_TKBK_BEG_PCT]           
               ,[SEC_LP_LOSS_RATIO_BGN_PCT]
               ,[SEC_LP_LOSS_RATIO_END]
               ,[SEC_LP_CC_TKBK_BGN_PCT]
               ,[SEC_XPL_DESC]
               ,[SEC_XPL_OCC_LMT]           
               ,[SEC_XPL_PCT]
               ,[SEC_XPL_ANN_AGG]
               ,[SEC_ECO_DESC]
               ,[SEC_ECO_OCC_LMT]
               ,[SEC_ECO_PCT]
               ,[SEC_ECO_ANN_AGG]
               ,[SEC_INDXN_CLSE_INDX]
               ,[SEC_INDXN_CLSE_DT]
               ,[SEC_INDXN_CLSE_INDX_NM]          
               ,[SEC_INDXN_CLSE_MRGN]
               ,[SEC_INDXN_CLSE_CURR]
               ,[SEC_INDXN_CLSE_TYP]
               ,[SEC_PROFIT_COMM_TYPE]
               ,[SEC_COMM_PCT]
               ,[SEC_MGMT_EXPNS_AFTR]
               ,[SEC_MGMT_BASE]
               ,[SEC_PC_ADJ_FRST_DT]
               ,[SEC_PC_ADJ_FNL_DT]
               ,[SEC_PC_ADJ_FREQ]
               ,[NBR_SLIDES]
               ,[MIN_COMM]
               ,[MIN_COMM_AT]
               ,[PREM_BASIS]
               ,[PREM_BASIS_SLDNG_COMM]
               ,[PREM_BASIS_SLDNG_EVERY]
               ,[PROVISIONAL_COMM_]
               ,[SLDG_SCLE_MAX_COMM]
               ,[DEFCT_ATTACH_PT]
               ,[CRDT_ATTACH_PT]
               ,[REINSTMT_NBR_ALLWD]
               ,[REINSTMT_FREE]
               ,[REINSTMT_PRO_RATA_TIME]
               ,[REINSTMT_TIME_SUB_MIN_PCT]
               ,[REINSTMT_PRO_RATA_AMT]
               ,[REINSTMT_PREM_PCT]
               ,[REINSTMT_BRKR_PCT]
               ,[REINSTMT_ADDN_PREM_ID]
               ,[REINSTMT_PYBL_AS]
               ,[REINSTMT_PYBL_AMT]
               ,[REINSTMT_PYBL_PCT]
               ,[REINSTMT_EXTRA_COND]
               ,[SECTION_STATUS]
               ,[SEC_NAME]
               ,[SECTION_REFERENCE]
               , RI_COV_CD
               , PREM_ADJ_FREQ_CD
               , TIRS_UW_ALAE_CD
               , RT_BASIS_CD
               , LOSS_PRD_CD
               , LOSS_BASIS_CD
               , ATTACH_BASIS_CD
			   ,LYR_CD
			   ,SIR_CD
			   ,SUNST_CLSE_CD
  )

		SELECT cntsec.[CNTRCT_SEC_NBR]
               , cntsec.CNTRCT_SEC_NAME
               ,CONVERT(VARCHAR(20),cntsec.trty_no)+CONVERT(VARCHAR(4),cntsec.und_yr) AS CONTRACT_NBR
               , cntsec.CNTRCT_SEC_TYPE
               ,cntsec.[TRTY_TYP]
			   ,cntsec.[TRTY_TYPE_CD]
			   ,cntsec.[SUNST]
               ,cntsec.[SUNST_MO]
               ,cntsec.SUBJ_PREM AS [SUBJECT_PREMIUM__]
               ,cntsec.[MAX_PLCY_LMT_AMT]
               ,cntsec.[PLCY_LEN_MAX]
               ,cntsec.[PLCY_LEN_AVG]
               , cntsec.PLCY_RETRO_DT_MAX
               , cntsec.PLCY_RETRO_DT_AVG
               ,accsec.LMT_CURR_CD AS LIMIT_CURR_CD 
               ,lmtcurr.CURR_NAME AS LIMIT_CURR_NAME
               ,cntsec.EXT_RPT_PRD_MONTH_MAX
               ,cntsec.EXT_RPT_PRD_MONTH_AVG
               ,cntsec.CMN_PLCY_INCEPT_MAX
               ,cntsec.CMN_PLCY_EXPR_MAX
               ,cntsec.PREM_CLMS_PCT
               ,cntsec.PREM_OCC_PCT
               ,cntsec.MAX_PLCY_LMT_CLM
               ,cntsec.MAX_PLCY_LMT_OCC
               ,cntsec.[APP_LMT]
               ,cntsec.[ACTL_SGN_LN_PCT]
               ,cntsec.[EST_LOSS]
               ,cntsec.[STD_DEV]
               ,cntsec.[RELCT_FCT]
               ,cntsec.FXD_RT_EXCH
               ,cntsec.ACCM_LMT
               ,cntsec.TRTY_LMT_AMT
               ,cntsec.[RTN_AMT]
               ,cntsec.[AWAC_LMT_AMT]
               ,cntsec.CO_INSR_FCT
               ,cntsec.ADJ_DT_FROM
               ,cntsec.ADJ_DT_TO
               ,cntsec.[RT]
               , cnt.PAYBACK
               , cntsec.EXPCT_LOSS_RATIO
               , cnt.RT_LN
               ,cntsec.EXPCT_MRGN
               ,cntsec.CAT_MOD_TYPE
               ,cntsec.CAT_MOD_VER
               ,cntsec.INIT_BASE_CURR
               ,cntsec.[CEDNG_COMM_FLAT_PCT]
               ,cntsec.[CEDNG_COMM_OVRRD_ORIG_PLS]
               ,cntsec.[CEDNG_COMM_OVRRD_OF]
               ,cntsec.CEDNG_COMM_OVRRD_NOT_EXCD
               ,cntsec.[CEDNG_COMM_OVRRD_PCT_OF]
               ,cntsec.[CEDNG_COMM_PREM_TAX]
               ,cntsec.[CEDNG_COMM_SURVEY_FEE_PCT]
                , cntsec.BRKRG_PCT
               ,cntsec.[BRKRG_OF]
               ,cntsec.[BRKRG_CURR]
               ,cntsec.[NO_CLM_BONUS_PCT]
               ,cntsec.NO_CLM_BONUS_DT 
               , accsec.RPRT_FREQ_CD
               , accsec.RPRT_FREQ_TXT
               , accsec.ANN_RPTD_LOSS_RES
               , cntsec.PREM_ADJ_DT
               , accsec.RPRT_DAYS
               , cntsec.PREM_CURR
               , accsec.REM_DAYS
               , accsec.DPST_PREM AS DEPOSIT_PREMIUM 
               ,accsec.[NBR_INSTL]
               , accsec.MIN_PREM
               , accsec.CNFRM_DAYS
               , accsec.PREM_WRRNT_DAYS
               , accsec.SUB_PREM_TYPE
               , accsec.GRSS_UP_PREM_PCT
               ,losslmtsec.[AGG_LMT_DESC] AS [SEC_AGG_LMT_DESC]
               ,losslmtsec.[AGG_LMT_AMT] AS [SEC_AGG_LMT_AMT]
               ,losslmtsec.[AGG_LMT_PCT] AS [SEC_AGG_LMT_PCT]
               ,losslmtsec.[AGG_LMT_PCT_PREM] AS [SEC_AGG_LMT_PCT_PREM]
               ,losslmtsec.[AGG_LMT_AMT_CENT_PCT] AS [SEC_AGG_LMT_AMT_CENT_PCT]
               ,losslmtsec.[AGG_LMT_AWAC_AMT] AS [SEC_AGG_LMT_AWAC_AMT]
               ,losslmtsec.[OCC_LMT_DESC] AS [SEC_OCC_LMT_DESC]
               ,losslmtsec.[OCC_LMT_AMT] AS [SEC_OCC_LMT_AMT]
               ,losslmtsec.[OCC_LMT_PCT] AS [SEC_OCC_LMT_PCT]
               ,losslmtsec.OCC_LMT_PCT_PREM AS SEC_OCC_LMT_PCT_PREM
               ,losslmtsec.OCC_LMT_AMT_CENT_PCT AS SEC_OCC_LMT_AMT_CENT_PCT
               ,losslmtsec.[OCC_LMT_AWAC_AMT] AS [SEC_OCC_LMT_AWAC_AMT]
               ,losslmtsec.[ANN_AGG_LMT_DESC] AS [SEC_ANN_AGG_LMT_DESC]
               ,losslmtsec.[ANN_AGG_LMT_AMT] AS [SEC_ANN_AGG_LMT_AMT]               
			   ,losslmtsec.[ANN_AGG_LMT_PCT] AS [SEC_ANN_AGG_LMT_PCT]
               ,losslmtsec.[ANN_AGG_LMT_PCT_PREM] AS [SEC_ANN_AGG_LMT_PCT_PREM]
               ,losslmtsec.[ANN_AGG_LMT_AMT] AS [SEC_ANN_AGG_AMT_CENT_PCT] -- TIRS EDW1 [ANN_AGG_LMT_AMT] always matches [SEC_ANN_AGG_AMT_CENT_PCT]
               ,losslmtsec.[ANN_AGG_AWAC_AMT] AS [SEC_ANN_AGG_AWAC_AMT]
               ,losslmtsec.[CUR_LOSS_CAP_LMT_DESC] AS [SEC_CUR_LOSS_CAP_LMT_DESC]
               ,losslmtsec.[CUR_LOSS_CAP_LMT_AMT] AS [SEC_CUR_LOSS_CAP_LMT_AMT]
               ,losslmtsec.CUR_LOSS_CAP_LMT_PCT AS SEC_CUR_LOSS_CAP_LMT_PCT
               ,losslmtsec.[CUR_LOSS_AMT_CENT_PCT] AS [SEC_CUR_LOSS_AMT_CENT_PCT]
               ,losslmtsec.[CUR_LOSS_AWAC_AMT] AS [SEC_CUR_LOSS_AWAC_AMT]
               ,losslmtsec.[FRNCHS_MIN_AMT] AS [SEC_FRNCHS_MIN_AMT]
               ,losslmtsec.[FRNCHS_MAX_AMT] AS [SEC_FRNCHS_MAX_AMT]
               ,losslmtsec.[FRNCHS_EST_AMT] AS [SEC_FRNCHS_EST_AMT]
               ,losslmtsec.[WRRNT_RSK_PRG] AS [SEC_WRRNT_RSK_PRG]
               ,losslmtsec.[WRRNT_INDSTR_LOSS] AS [SEC_WRRNT_INDSTR_LOSS]
               ,losslmtsec.[LC_LOSS_RATIO_BGN_PCT] AS [SEC_LC_LOSS_RATIO_BGN_PCT]
               ,losslmtsec.[LC_LOSS_RATIO_END_PCT] AS [SEC_LC_LOSS_RATIO_END_PCT]
               ,losslmtsec.[LC_EXCSS_RT_BGN_PCT]            AS [SEC_LC_EXCSS_RT_BGN_PCT]
               ,losslmtsec.[LC_EXCSS_RT_END_PCT] AS [SEC_LC_EXCSS_RT_END_PCT]
               ,losslmtsec.[LC_CC_TKBK_BEG_PCT]            AS [SEC_LC_CC_TKBK_BEG_PCT]
               ,losslmtsec.[LP_LOSS_RATIO_BGN_PCT] AS [SEC_LP_LOSS_RATIO_BGN_PCT]
               ,losslmtsec.[LP_LOSS_RATIO_END] AS [SEC_LP_LOSS_RATIO_END]
               ,losslmtsec.[LP_CC_TKBK_BGN_PCT] AS [SEC_LP_CC_TKBK_BGN_PCT]
               ,losslmtsec.[XPL_DESC] AS [SEC_XPL_DESC]
               ,losslmtsec.[XPL_OCC_LMT]            AS [SEC_XPL_OCC_LMT]
               ,losslmtsec.[XPL_PCT] AS [SEC_XPL_PCT]
               ,losslmtsec.[XPL_ANN_AGG] AS [SEC_XPL_ANN_AGG]
               ,losslmtsec.[ECO_DESC] AS [SEC_ECO_DESC]
               ,losslmtsec.[ECO_OCC_LMT] AS [SEC_ECO_OCC_LMT]
               ,losslmtsec.[ECO_PCT] AS [SEC_ECO_PCT]
               ,losslmtsec.[ECO_ANN_AGG] AS [SEC_ECO_ANN_AGG]
               ,losslmtsec.[INDXN_CLSE_INDX] AS [SEC_INDXN_CLSE_INDX]
               ,losslmtsec.[INDXN_CLSE_DT] AS [SEC_INDXN_CLSE_DT]
               ,losslmtsec.[INDXN_CLSE_INDX_NM] AS [SEC_INDXN_CLSE_INDX_NM]
               ,losslmtsec.[INDXN_CLSE_MRGN] AS [SEC_INDXN_CLSE_MRGN]
               ,losslmtsec.[INDXN_CLSE_CURR] AS [SEC_INDXN_CLSE_CURR]
               ,losslmtsec.[INDXN_CLSE_TYP] AS [SEC_INDXN_CLSE_TYP]
               ,pftcommsec.PROFIT_COMM_TYP [SEC_PROFIT_COMM_TYPE]
               ,pftcommsec.[COMM_PCT] AS [SEC_COMM_PCT]
               ,pftcommsec.MGMT_EXP_AFTR AS [SEC_MGMT_EXPNS_AFTR]
               ,pftcommsec.[MGMT_BASE] AS [SEC_MGMT_BASE]
			   ,ISNULL(pftcommsec.PROFIT_COMM_ADJ_FRST_DT, '01/01/1900') AS [SEC_PC_ADJ_FRST_DT]
               ,ISNULL(pftcommsec.PROFIT_COMM_ADJ_FNL_DT, '01/01/1900') AS [SEC_PC_ADJ_FNL_DT]
               ,pftcommsec.PROFIT_COMM_ADJ_FREQ AS [SEC_PC_ADJ_FREQ]
               ,sldsclsec.[NBR_SLIDES]
               ,sldsclsec.[MIN_COMM]
               ,sldsclsec.[MIN_COMM_AT]
               ,sldsclsec.[PREM_BASIS]
               ,sldsclsec.[PREM_BASIS_SLDNG_COMM]
               ,sldsclsec.[PREM_BASIS_SLDNG_EVERY]
               ,sldsclsec.PROV_COMM AS [PROVISIONAL_COMM_]
               ,sldsclsec.MAX_COMM AS [SLDG_SCLE_MAX_COMM]
               ,sldsclsec.[DEFCT_ATTACH_PT]
               ,sldsclsec.[CRDT_ATTACH_PT]
               ,reinsec.[REINSTMT_NBR_ALLWD]
               ,reinsec.[REINSTMT_FREE]
               ,reinsec.[REINSTMT_PRO_RATA_TIME]
               ,reinsec.[REINSTMT_TIME_SUB_MIN_PCT]
               ,reinsec.[REINSTMT_PRO_RATA_AMT]
               ,reinsec.[REINSTMT_PREM_PCT]
               ,reinsec.[REINSTMT_BRKR_PCT]
               ,reinsec.[REINSTMT_ADDN_PREM_ID]
               ,reinsec.[REINSTMT_PYBL_AS]
               ,reinsec.[REINSTMT_PYBL_AMT]
               ,reinsec.[REINSTMT_PYBL_PCT]
               ,reinsec.[REINSTMT_EXTRA_COND]
               ,NULL AS [SECTION_STATUS] -- contract level
               ,cntsec.[SEC_NAME]
               ,NULL AS [SECTION_REFERENCE] -- what is this?
               , cntsec.RI_COV_CD
               , cntsec.PREM_ADJ_FREQ_CD
               ,cntsec.ALAE_CD AS TIRS_UW_ALAE_CD
               , cntsec.RT_BASIS_CD
               , cntsec.LOSS_PRD_CD
               , cntsec.LOSS_BASIS_CD
               , cntsec.ATTACH_BASIS_CD
			   ,cntsec.LYR_CD
			   ,cntsec.SIR_CD
			   ,cntsec.SUNST_CLSE_CD
		FROM SRC_TIRS_DB.SSIS.vw_TIRS_UW_ContractSection_SubjBus cntsec
		LEFT JOIN SRC_TIRS_DB.SSIS.vw_LKP_TIRS_UW_ContractSection_LossLimitsTreaty losslmtsec ON cntsec.trty_no = losslmtsec.trty_no AND cntsec.und_yr = losslmtsec.und_yr and cntsec.section_no = losslmtsec.section_no
		LEFT JOIN SRC_TIRS_DB.SSIS.vw_LKP_TIRS_UW_ContractSection_04Acct accsec ON cntsec.trty_no = accsec.trty_no AND cntsec.und_yr = accsec.und_yr and cntsec.section_no = accsec.section_no
		LEFT JOIN SRC_TIRS_DB.SSIS.vw_LKP_TIRS_UW_ContractSection_06ReinstAddl reinsec ON cntsec.trty_no = reinsec.trty_no AND cntsec.und_yr = reinsec.und_yr and cntsec.section_no = reinsec.section_no
		LEFT JOIN SRC_TIRS_DB.SSIS.vw_LKP_TIRS_UW_ContractSection_ProfitComm pftcommsec ON cntsec.trty_no = pftcommsec.trty_no AND cntsec.und_yr = pftcommsec.und_yr and cntsec.section_no = pftcommsec.section_no
		LEFT JOIN SRC_TIRS_DB.SSIS.vw_LKP_TIRS_UW_ContractSection_SlidingScale sldsclsec ON cntsec.trty_no = sldsclsec.trty_no AND cntsec.und_yr = sldsclsec.und_yr and cntsec.section_no = sldsclsec.section_no
		LEFT JOIN SRC_TIRS_DB.SSIS.vw_LKP_TIRS_UW_Contract_01General cnt ON cntsec.trty_no = cnt.trty_no AND cntsec.und_yr = cnt.und_yr
		LEFT JOIN [tirs].[currencies] lmtcurr on accsec.LMT_CURR_CD = lmtcurr.curr_cd  
		WHERE CONVERT(VARCHAR(20),cntsec.trty_no)+CONVERT(VARCHAR(4),cntsec.und_yr) IN (SELECT CONTRACT_NBR FROM EDW_Staging.tirs.contract) --use delta applied in contract load

    --rowcount for etl_controller record
    SELECT @vn_rows_processed = COUNT(*) FROM EDW_STAGING.tirs.contractSection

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
