-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_populate_MAP_Contract_EDW


CREATE PROCEDURE dbo.usp_populate_MAP_Contract_EDW
AS 

	/*****************************************************************************
	**		Name:	dbo.usp_populate_MAP_Contract_EDW
	**		Desc:	Populated MAP_CONTRACT_EDW with the active rows from map_contract and appends acturial LOB
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		12/14/2013	Max Gluzman		Initial Version
	**
	**
	******************************************************************************/


SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP


     BEGIN TRY 

        BEGIN TRANSACTION 

			TRUNCATE TABLE EDW_PREPROD.dbo.MAP_CONTRACT_EDW

				SELECT
				  P.ProductGroupName COLLATE Latin1_General_CI_AI ProductGroupName,
				  P.ProductDepartmentName COLLATE Latin1_General_CI_AI ProductDepartmentName,
				  P.SectionName COLLATE Latin1_General_CI_AI SectionName,
				  P.T2Code COLLATE Latin1_General_CI_AI T2Code,
				  P.T9Code COLLATE Latin1_General_CI_AI AS T9Code
				  INTO #LOOKUP_PMD_CLASS
				FROM SRC_LLOYDS_DB.lkp.LOOKUP_PMD_CLASS P
			CREATE clustered INDEX PIndex
				ON #LOOKUP_PMD_CLASS ( ProductGroupName,ProductDepartmentName, SectionName);
	


				SELECT * into #Limit_Original_Currency	 
				FROM (
					SELECT *,
					/*Below row number orders by the LIMIT AMOUNT USD for each contract, this is then used to load contract section row in map_contract_EDW and contract section rows with no default */
					ROW_NUMBER()  OVER(PARTITION BY contract_nbr ORDER BY lmt_amt_usd desc) as ROWNUM,
					/*Below row number finds rows where there are multiple line items per contract section and this data is then excluded */
					ROW_NUMBER()  OVER(PARTITION BY contract_nbr, [EDW_CNTRCT_SEC]  ORDER BY  case ACCM_LMT when 'Y' then 1 when 'N' then 2 end asc, lmt_amt_usd desc) as ROWNUM2
						
					 FROM (
						SELECT  LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) collate Latin1_General_CI_AI CONTRACT_NBR,
						LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) + LTRIM(RTRIM(ts.section_no)) as contract_section_nbr,
						cs.be_ID   COLLATE Latin1_General_CI_AI as 	[EDW_CNTRCT_SEC],
						isnull(SUM(tl.lmt_amt),0) AS TRTY_LMT_AMT ,
						isnull(SUM(tl.lmt_amt) * fx.EXCHANGE_RATE,0) AS lmt_amt_usd ,
						isnull(MAX(ISNULL(retention_amt, 0)),0) AS RTN_AMT ,
						isnull(MAX(ISNULL(retention_amt, 0)) * fx.EXCHANGE_RATE,0) AS retention_amt_usd ,
						isnull(SUM(tl.trc_trty_lmt),0) AS AWAC_LMT_AMT ,
						isnull(SUM(tl.trc_trty_lmt) * fx.EXCHANGE_RATE,0) AS aw_trty_lmt_usd ,
						tl.accum_lmt_flg ACCM_LMT,
						tl.curr_cd  as LMT_CURR,
						fx.K1CURRENCY_CODE AS isocode ,
						fx.EXCHANGE_RATE AS fxrate			
						FROM    SRC_TIRS_DB.dbo.trty_limit tl
								INNER JOIN SRC_TIRS_DB.dbo.trty_master tm ON tm.trty_key = tl.trty_key
								INNER JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE fx ON fx.tirs_currency_code = tl.curr_cd COLLATE database_default
																			  AND fx.latest_rates_flg = 'Y'
																			--  AND tm.rpt_ofc_cd in ('10','15')
																			-- AND accum_lmt_flg = 'y'
								LEFT join SRC_TIRS_DB.dbo.trty_section ts
								on ts.section_key = tl.section_key and tl.trty_key = ts.trty_key   
									LEFT join EDW_PREPROD.dbo.ATT_CNTRCT_SEC cs
									on cs.CNTRCT_SEC_NBR = LTRIM(rtrim(convert(varchar(10),tm.trty_no)))+LTRIM(rtrim(convert(varchar(10),tm.und_yr)))+LTRIM(rtrim(convert(varchar(10),ts.section_no))) collate Latin1_General_CI_AI
									and cs.end_date='12/31/9999'                                                        
								--AND trty_no = '13006'
						GROUP BY        trty_no ,
										und_yr ,
										curr_cd ,
										accum_lmt_flg ,
										fx.EXCHANGE_RATE ,
										fx.K1CURRENCY_CODE,
										ts.section_no,
										cs.be_ID,
										tl.accum_lmt_flg
					) a )a where rownum2=1

				OPTION (MAXDOP 1)
				CREATE clustered INDEX PIndex
				ON #Limit_Original_Currency ( CONTRACT_NBR,EDW_CNTRCT_SEC, Rownum);

			
			;with T_Codes as (
						select distinct ro.rpt_ofc_cd,TC.und_YR,ro.rpt_ofc_nm, sd.division_nm, sd.dept_nm, sd.sub_dept_key,sub_dept_nm,RTRIM(LTRIM( t2_code)) as t2_code , RTRIM(LTRIM( t7_code)) as t7_code
						,RTRIM(LTRIM(SD.[pro_cas_flg])) 								COLLATE Latin1_General_CI_AI					as T9_code,
						TIM.InsurerCode
						from 	SRC_TIRS_DB.dbo.xrf_sun_tcode_mappings tc
						LEFT join SRC_TIRS_DB.dbo.xrf_rpt_ofc ro
						on ro.rpt_ofc_cd = tc.rpt_ofc_cd
						LEFT join SRC_TIRS_DB.dbo.xrf_sub_dept_cds sd
						on sd.sub_dept_key = tc.sub_dept_key
						left join EDW_STAGING..[TIRS_InsurerCodeMapping] TIM on RO.rpt_ofc_nm COLLATE Latin1_General_CI_AI = TIM.rpt_ofc_nm
			)
	


			, ICP as (
			SELECT DISTINCT 
				RTRIM(LTRIM(CAST (tm.trty_no AS CHAR(5)) 
				+ CAST (tm.und_yr AS CHAR(4))))								COLLATE Latin1_General_CI_AI						AS CONTRACT_NBR
				--,atsec.be_ID   COLLATE Latin1_General_CI_AI as 	 [CNTRCT_SEC]
				,ISNULL(CONVERT(VARCHAR(10),tm.icp_ceded_flg),'Uncoded')					COLLATE Latin1_General_CI_AI					AS ICPFlag
				,ISNULL(CONVERT(VARCHAR(10),tm.offshore_onshore_cd), 'Uncoded')				COLLATE Latin1_General_CI_AI					AS SIF_OIF
				,TM.assumed_ceded_flg														COLLATE Latin1_General_CI_AI					AS assumed_ceded_flg
				,MIN(tm.create_dt) OVER (PARTITION BY tm.trty_NO, tM.und_YR) create_dt
				,CASE tm.assumed_ceded_flg WHEN 'C' THEN 'Ceded' WHEN 'A' THEN 'Assumed' END COLLATE Latin1_General_CI_AI  AS TIRS_UW_ASSM_CEDED_NAME
				,RO.rpt_ofc_nm --COLLATE Latin1_General_CI_AI rpt_ofc_nm
				,XR.co_full_nm AS InsurerName
				,CAST(XCC.coverage_cd AS VARCHAR(10))  RI_COV
				,XCC.desc_txt  RI_COV_NAME
				,ARC.BE_ID AS  RI_COV_CD 
							--,XR.co_short_nm as SourceInsurerCode
				FROM  				
				src_tirs_db.dbo.acct_byline ab
				inner join SRC_TIRS_DB.dbo.acct_doc ad on ab.doc_key = ad.doc_key
				inner join SRC_TIRS_DB.dbo.xrf_rpt_ofc ro on  AD.rpt_ofc_cd = ro.rpt_ofc_cd
				inner join SRC_TIRS_DB.dbo.trty_master tm on tm.trty_key = ad.trty_key
				LEFT JOIN src_TIRS_DB..xrf_rpt_ofc XR ON TM.rpt_ofc_cd=XR.rpt_ofc_cd
				inner join SRC_TIRS_DB.dbo.trty_section sec on tm.trty_key=sec.trty_key 
				LEFT JOIN SRC_TIRS_DB.dbo.xrf_coverage_cds XCC ON sec.coverage_cd=XCC.coverage_cd
				LEFT JOIN EDW_PREPROD..ATT_RI_COV  ARC ON ARC.RI_COV_CD= CAST(XCC.coverage_cd AS VARCHAR)
				--inner join EDW_PREPROD..ATT_CNTRCT_SEC atsec on atsec.CNTRCT_SEC_NBR collate database_default = RTRIM(LTRIM(CAST (tm.trty_no as char(5)) + cast (tm.und_yr as char(4))))+cast(sec.section_no as varchar)
				--and	atsec.START_DATE <= getdate() and atsec.END_DATE > getdate() 
			)
		  , contract_attachment AS (
			SELECT 
			CONVERT(VARCHAR(10),trty_no) + CONVERT(VARCHAR(10),und_yr) COLLATE Latin1_General_CI_AI AS Contract_NBR,
			trty_no,
			und_yr,
			tm.trty_key,
			br.full_nm AS brkr_name,
			CED.full_nm as CedingCompanyName,
			br.addr_1 brkr_add1,
			br.addr_2 brkr_add2,
			br.addr_3 brkr_add3,
			br.city brkr_city,
			xc.desc_txt brkr_country,
			br.[state] brkr_state,
			br.zip_cd brkr_zip_cd,
			br.telephone brkr_phone,
			--ts.section_key,
			--ts.section_no
			AAB.BE_ID AS ATTACH_BASIS,
			xatt.attachment_cd AS ATTACH_BASIS_CD,
			xatt.desc_txt  COLLATE Latin1_General_CI_AI ATTACH_BASIS_NAME,

			ALB.BE_ID AS LOSS_BASIS,
			xloss.loss_basis_cd,
			xloss.desc_txt COLLATE Latin1_General_CI_AI AS LOSS_BASIS_NAME,

			ALP.BE_ID AS LOSS_PRD,
			xp.loss_period_cd AS LOSS_PRD_CD,
			xp.desc_txt  COLLATE Latin1_General_CI_AI AS LOSS_PRD_NAME

			FROM SRC_TIRS_DB.dbo.trty_master tm
			INNER JOIN SRC_TIRS_DB.dbo.trty_section ts ON ts.trty_key = tm.trty_key
			INNER JOIN SRC_TIRS_DB.dbo.xrf_attachment_cds xatt ON xatt.attachment_cd = ts.attachment_cd
			 LEFT JOIN SRC_TIRS_DB.dbo.vw_producer br ON TM.brkr_br_key=br.prod_br_key
			left JOIN SRC_TIRS_DB.dbo.vw_producer CED ON CED.prod_key = tm.ceding_co_key and CED.prod_br_key=TM.ceding_co_br_key  AND CED.status_flg = 'a'
			  left join SRC_TIRS_DB..xrf_country XC on BR.country= XC.country_cd
			LEFT JOIN SRC_TIRS_DB.dbo.xrf_loss_basis xloss ON xloss.loss_basis_cd = ts.loss_basis_cd
			LEFT JOIN SRC_TIRS_DB.dbo.xrf_loss_period xp ON xp.loss_period_cd = ts.loss_period_cd
			
			LEFT JOIN EDW_PREPROD..ATT_ATTACH_BASIS AAB ON NULLIF(AAB.ATTACH_BASIS_CD,'Not classified at this level')=xatt.attachment_cd AND AAB.END_DATE = '9999-12-31 00:00:00.000'
			LEFT JOIN EDW_PREPROD..ATT_LOSS_BASIS ALB ON NULLIF(ALB.LOSS_BASIS_CD,'Not classified at this level')= xloss.loss_basis_cd AND ALB.END_DATE = '9999-12-31 00:00:00.000'
			LEFT JOIN EDW_PREPROD..ATT_LOSS_PRD ALP ON  NULLIF(ALP.LOSS_PRD_CD,'Not classified at this level') = CAST(XP.loss_period_cd AS VARCHAR) AND ALP.END_DATE = '9999-12-31 00:00:00.000'

			WHERE ts.section_no=1
		) 

		,Claims_Dept_Processed as
			(
			SELECT DISTINCT RTRIM(LTRIM(CAST (tm.trty_no as char(5)) 
				+ cast (tm.und_yr as char(4))))								COLLATE Latin1_General_CI_AI						as CONTRACT_NBR
				,TM.clm_rpt_flg
				FROM SRC_TIRS_DB.dbo.trty_master tm

			)

			
		, openboxICP AS (	SELECT DISTINCT
                        P.sPolicyReference as policyno,
                                PS.ssectionreference as sectionref,
                                CASE WHEN ps.lICPCededKey = 2 THEN 'Y'
                                     ELSE 'N'
                                END AS icpflag
                       FROM     SRC_LLOYDS_DB.dbo.PolicySection PS
                                JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA ON PA.lPolicyActivityKey = PS.lPolicyActivityKey
                                JOIN SRC_LLOYDS_DB.dbo.Policy P ON P.lActivePolicyActivityKey = PA.lPolicyActivityKey
			)


		--	SELECT trty_NO,tM.und_yr
		--	,tM.brkr_br_key
		--	,P.*
		--	 FROM SRC_TIRS_DB..trty_master tM
		--	 LEFT JOIN SRC_TIRS_DB.dbo.vw_producer P ON TM.brkr_br_key=P.prod_br_key
		--	WHERE tM.trty_no='13102' AND tM.und_yr='2014'

		--	 SELECT DISTINCT CONTRACT_NBR,BRKR_COMPANY_CD,[BRKR_COMPANY], BRKR_COMPANY_NAME
		--,BRKR_ADDR_1
		--,BRKR_ADDR_2
		--,BRKR_PHONE
		--,BRKR_CITY		
		--,BRKR_PARENT_CD	 
		--	  FROM EDW_PREPROD..MAP_CONTRACT
		--WHERE BRKR_PARENT_COMP_NAME <>'Not classified at this level'	
		--AND CONTRACT_NBR='131022014'

		INSERT INTO [EDW_PREPROD].[dbo].[MAP_CONTRACT_EDW]
		( [BE_ID] ,[START_DATE] ,[END_DATE] ,[SUB_DEPT] ,[SUB_DEPT_NAME] ,[SUB_DEPT_CD] ,[BRKR_PARENT_COMP] ,[BRKR_PARENT_CD] ,[BRKR_PARENT_COMP_NAME] 
		,[DIV] ,[DIV_NAME] ,[DIV_CD] ,[ACCML_RSK] ,[ACCML_RSK_NAME] ,[ACCML_RSK_CD] ,[LAST_UPDT_USER] ,[LAST_UPDT_USER_NAME] 
		,[LAST_UPDT_USER_CD] ,[VAT] ,[VAT_NAME] ,[VAT_CD] ,[CNTRCT_PRTY] ,[CNTRCT_PRTY_NAME] ,[CNTRCT_PRTY_CD] ,[COMPANY_DOMICILE] 
		,[COMPANY_DOMICILE_NAME] ,[CTRY_CD] ,[MGA_COMPANY] ,[MGA_COMPANY_NAME] ,[MGA_COMPANY_CD] ,[MGA_PROD_KEY] ,[MGA_ADDR_2] 
		,[MGA_TAX_ID] ,[MGA_CITY] ,[MGA_ADDR_3] ,[MGA_NAIC] ,[MGA_ADDR_1] ,[MGA_ZIP] ,[MGA_PHONE] ,[MGA_STATUS_FLG] ,[MGA_PROD_NBR] 
		,[MGA_PARENT_KEY] ,[BILL_COMPANY] ,[BILL_COMPANY_NAME] ,[BILL_COMPANY_CD] ,[BILL_ADDR_1] ,[BILL_PARENT_KEY] ,[BILL_PROD_NBR] ,[BILL_NAIC] 
		,[BILL_TAX_ID] ,[BILL_PHONE] ,[BILL_ZIP] ,[BILL_CITY] ,[BILL_STATUS_FLG] ,[BILL_PROD_KEY] ,[BILL_ADDR_2] ,[BILL_ADDR_3] ,[CEDNG_COMPANY] 
		,[CEDNG_COMPANY_NAME] ,[CEDNG_COMPANY_CD] ,[CEDNG_NAIC] ,[CEDNG_PROD_KEY] ,[CEDNG_PROD_NBR] ,[CEDNG_TAX_ID] ,[CEDNG_CITY] ,[CEDNG_ADDR_3] 
		,[CEDNG_STATUS_FLG] ,[CEDNG_PARENT_KEY] ,[CEDNG_ADDR_2] ,[CEDNG_ADDR_1] ,[CEDNG_PHONE] ,[CEDNG_ZIP] ,[CEDING_COUNTRY] ,[CEDING_STATE] ,[TRTY_FAC] 
		,[TRTY_FAC_NAME] ,[TRTY_FAC_CD] ,[TIRS_UW_ASSM_CEDED] ,[TIRS_UW_ASSM_CEDED_NAME] ,[TIRS_UW_ASSM_CEDED_CD] ,[PRO_RATA_XOL] ,[PRO_RATA_XOL_NAME] 
		,[PRO_RATA_XOL_CD] ,[DFND_ACT_EXPOS] ,[DFND_ACT_EXPOS_NAME] ,[DFND_ACT_EXPOS_CD] ,[SCHDL_COMPANY] ,[SCHDL_COMPANY_NAME] ,[SCHDL_COMPANY_CD] 
		,[SCHDL_PARENT_KEY] ,[SCHDL_STATUS_FLG] ,[SCHDL_ZIP] ,[SCHDL_NAIC] ,[SCHDL_TAX_ID] ,[SCHDL_PROD_NBR] ,[SCHDL_ADDR_1] ,[SCHDL_PHONE] 
		,[SCHDL_PROD_KEY] ,[SCHDL_CITY] ,[SCHDL_ADDR_3] ,[SCHDL_ADDR_2] ,[TRROR_EXPOS] ,[TRROR_EXPOS_NAME] ,[TRROR_EXPOS_CD] ,[CLM_TPA_COMPANY] 
		,[CLM_TPA_COMPANY_NAME] ,[CLM_TPA_COMPANY_CD] ,[CLM_TPA_PROD_KEY] ,[CLM_TPA_NAIC] ,[CLM_TPA_PARENT_KEY] ,[CLM_TPA_CITY] ,[CLM_TPA_ADDR_2] ,[CLM_TPA_ZIP] 
		,[CLM_TPA_TAX_ID] ,[CLM_TPA_ADDR_3] ,[CLM_TPA_STATUS_FLG] ,[CLM_TPA_PROD_NBR] ,[CLM_TPA_PHONE] ,[CLM_TPA_ADDR_1] ,[RPT_OFF] 
		,[RPT_OFF_NAME] ,[RPT_OFF_CD] ,[Y2K_EXPOS] ,[Y2K_EXPOS_NAME] ,[Y2K_EXPOS_CD] ,[EXPOS] ,[EXPOS_NAME] ,[EXPOS_CD] ,[NBC_EXPOS] ,[NBC_EXPOS_NAME] 
		,[NBC_EXPOS_CD] ,[EXPOS_TERR] ,[EXPOS_TERR_NAME] ,[EXPOS_TERR_CD] ,[CUR_UW] ,[CUR_UW_NAME] ,[CUR_UW_CD] ,[ORIG_UW] ,[ORIG_UW_NAME] ,[ORIG_UW_CD] 
		,[CNTRCT_TYP] ,[CNTRCT_TYP_NAME] ,[CNTRCT_TYP_CD] ,[CNTRCT_STATUS] ,[CNTRCT_STATUS_NAME] ,[CNTRCT_STATUS_CD] ,[NEW_RENW] ,[NEW_RENW_NAME] ,[NEW_RENW_CD] 
		,[LYR] ,[LYR_NAME] ,[LYR_CD] ,[SIR] ,[SIR_NAME] ,[SIR_CD] ,[TIRS_UW_ALAE] ,[TIRS_UW_ALAE_NAME] ,[TIRS_UW_ALAE_CD] ,[RT_BASIS] ,[RT_BASIS_NAME] 
		,[RT_BASIS_CD] ,[SUNST_CLSE] ,[SUNST_CLSE_NAME] ,[SUNST_CLSE_CD] ,[LOSS_PRD] ,[LOSS_PRD_NAME] ,[LOSS_PRD_CD] ,[LOSS_BASIS] ,[LOSS_BASIS_NAME]
		 ,[LOSS_BASIS_CD] ,[ATTACH_BASIS] ,[ATTACH_BASIS_NAME] ,[ATTACH_BASIS_CD] ,[PREM_ADJ_FREQ] ,[PREM_ADJ_FREQ_NAME] ,[PREM_ADJ_FREQ_CD] ,[TRTY_TYPE] 
		 ,[TRTY_TYPE_NAME] ,[TRTY_TYPE_CD] ,[RI_COV] ,[RI_COV_NAME] ,[RI_COV_CD] ,[BRKR_COMPANY] ,[BRKR_COMPANY_NAME] ,[BRKR_COMPANY_CD] ,[BRKR_PARENT_KEY] ,[BRKR_ADDR_1] 
		 ,[BRKR_STATUS_FLG] ,[BRKR_ADDR_3] ,[BROKER_NAIC] ,[BRKR_PHONE] ,[BRKR_CITY] ,[BRKR_PROD_KEY] ,[BRKR_TAX_ID] ,[BRKR_PROD_NBR] ,[BRKR_ZIP] ,[BRKR_ADDR_2] ,[BROKER_COUNTRY] 
		 ,[BROKER_STATE] ,[CONTRACT] ,[CONTRACT_NAME] ,[CONTRACT_NBR] ,[FRNCHS_EST_AMT] ,[WRRNT_RSK_PRG] ,[STOP_PYMNT_FLG] ,[STOP_PYMNT_TXT] ,[STOP_PYMNT_DT] ,[WRRNT_INDSTR_LOSS] 
		 ,[LC_LOSS_RATIO_BGN_PCT] ,[CANCELED_DT] ,[OCC_LMT_AMT] ,[OCC_LMT_PCT] ,[LC_LOSS_RATIO_END_PCT] ,[LC_EXCSS_RT_BGN_PCT] ,[LC_EXCSS_RT_END_PCT] ,[PROFIT_COMM_ADJ_FNL_DT] 
		 ,[PROFIT_COMM_ADJ_FREQ] ,[MGMT_EXP_AFTR] ,[MGMT_BASE] ,[OCC_LMT_PCT_PREM] ,[ANN_AGG_DED_LMT_PCT_PREM] ,[ANN_AGG_DED_AMT_CENT_PCT] ,[INDXN_CLSE_TYPE] ,[PROFIT_COMM_TYP] 
		 ,[COMM_PCT] ,[PROFIT_COMM_ADJ_FRST_DT] ,[OCC_LMT_AWAC_AMT] ,[ANN_AGG_DED_LMT_DESC] ,[ANN_AGG_DED_AWAC_AMT] ,[ANN_AGG_DED_LMT_AMT] ,[INDXN_CLSE_MRGN] ,[INDXN_CLSE_INDX_NM] 
		 ,[INDXN_CLSE_CURR] ,[CUR_LR_CAP_LMT_PCT] ,[CUR_LR_CAP_LMT_PCT_PREM] ,[CUR_LR_AMT_CENT_PCT] ,[CANCELED_BY] ,[CANCELED_RSN] ,[ACTIVE_DT] ,[REACTIVE_DT] ,[TERM_CONTNS] 
		 ,[CANCELBLE_DAYS] ,[CANCELBLE_FREQ] ,[ANN_AGG_DED_LMT_PCT] ,[PNOC_BY] ,[AGG_LMT_DESC] ,[GRP_NAME] ,[CUR_LR_CAP_LMT_DESC] ,[CUR_LR_CAP_LMT_AMT] ,[AGG_LMT_PCT_PREM] 
		 ,[OCC_LMT_DESC] ,[AGG_LMT_AMT] ,[AGG_LMT_PCT] ,[AGG_LMT_AWAC_AMT] ,[SOB_RETRO_FAC_PCT] ,[SOB_TRTY_PCT] ,[SOB_DIRECT_PRM_PCT] ,[SOB_TOTAL_PCT] ,[AWAC_LND_REFR] 
		 ,[PSAC_NBR] ,[LIRMA_BUS] ,[AUTHRZD_LN_PCT] ,[EST_SGND_LN_PCT] ,[ACTL_SGND_LN] ,[ASSTD_TRTY_NBR] ,[US_COAST] ,[CLMS_PROCSS_CLM_DEPT] ,[INCL_WORKERS_COMP] ,[ACTL_REV] 
		 ,[OCC_LMT_AMT_CENT_PCT] ,[INRNG_RI] ,[AUTO_CALC_UNERND_PREM] ,[ASSM_LIAB_CUT] ,[REV_QUAL_CNTRL] ,[ACCMD_BUS] ,[UNUSL_LOSS_LMTNS] ,[AWAC_LEAD] ,[SOB_RETRO_PCT] 
		 ,[UNDERWRITING_YEAR] ,[TIRS_UW_VER_NBR] ,[RENEW_SUBMSS] ,[CRTD] ,[LAST_UPDT] ,[CUR_LR_AWAC_AMT] ,[FRNCHS_MIN_AMT] ,[FRNCHS_MAX_AMT] ,[AGG_LMT_AMT_CENT_PCT] 
		 ,[LC_CDNG_CMP_TKBK_BEG] ,[LP_LOSS_RATIO_BEG_PCT] ,[LP_LOSS_RATIO_END] ,[LLOYDS_BOX] ,[SGND_LN_SLIP_ORD_PCT] ,[SLIP_ORDR_PCT] ,[DWNGRD_CLSE] ,[RTNG_AGNCY_TRIG] ,[TWO_WAY_TRIG]
		  ,[THRSH] ,[TIME_PRD] ,[CDNG_COMPANY_REF] ,[CDNG_COMPANY_CONT] ,[BRKR_REF] ,[BRKR_CONT] ,[BILL_COMPANY_REF] ,[BILL_COMPANY_CONT] ,[INCEPT_DT] ,[EFF_DT] ,[EXP_DT]
		   ,[LP_CDNG_CMP_TKBK_BEG_PCT] ,[XPL_DESC] ,[XPL_OCC_LMT] ,[XPL_PCT] ,[XPL_ANN_AGG] ,[ECO_DESC] ,[ECO_OCC_LMT] ,[ECO_PCT] ,[ECO_ANN_AGG] ,[INDXN_CLSE_INDX] ,[INDXN_CLSE_DT] 
		   ,[TERMS_TRD_DT] ,[LAST_UW_AUDIT_DT] ,[MULTI_YR_FROM] ,[MULTI_YR_TO] ,[LMT_CURR_CD] ,[LMT_CURR_NAME] ,[PLCY_SRC] ,[CONTRACT_REFERENCE] ,[FINANCIAL_LOB] ,[SunBranchCode]
		   , [LMT_EXCHANGE_RATE] ,[CNTRCT_SEC] ,[SECTION_STATUS] ,[SECTION_REFERENCE] ,[DEPT] ,[DEPT_NAME] ,[DEPT_CD] ,[BRCH_GRP_PARENT] ,[BRKRGRP_PARENT] ,[ActuarialLob],premiumICP 
		   ,lossICP  ,T9_CODE,   InsurerCode,SIF_OIF,lloydsflag, [TRTY_LMT_AMT] ,[RTN_AMT],[AWAC_LMT_AMT],[ACCM_LMT],[LMT_CURR],[ICPFlag],InsurerName, SourceInsurerCode,CreateDate
		  ,source_key
		  ,insert_datetime)
		  SELECT 
		   [MC].[BE_ID]
		  ,[MC].[START_DATE]
		  ,[MC].[END_DATE]
		  ,[MC].[SUB_DEPT]
		  --,[MC].[SUB_DEPT_NAME]
		  ,isnull(T.sub_dept_nm,MC.[SUB_DEPT_NAME])
		  ,[MC].[SUB_DEPT_CD]
		  ,[MC].[BRKR_PARENT_COMP]
		  ,[MC].[BRKR_PARENT_CD]
		  ,[MC].[BRKR_PARENT_COMP_NAME]
		  ,[MC].[DIV]
		  --,[MC].[DIV_NAME]
		  ,isnull(T.division_nm,mc.[DIV_NAME])
		  ,[MC].[DIV_CD]
		  ,[MC].[ACCML_RSK]
		  ,[MC].[ACCML_RSK_NAME]
		  ,[MC].[ACCML_RSK_CD]
		  ,[MC].[LAST_UPDT_USER]
		  ,[MC].[LAST_UPDT_USER_NAME]
		  ,[MC].[LAST_UPDT_USER_CD]
		  ,[MC].[VAT]
		  ,[MC].[VAT_NAME]
		  ,[MC].[VAT_CD]
		  ,[MC].[CNTRCT_PRTY]
		  ,[MC].[CNTRCT_PRTY_NAME]
		  ,[MC].[CNTRCT_PRTY_CD]
		  ,[MC].[COMPANY_DOMICILE]
		  ,[MC].[COMPANY_DOMICILE_NAME]
		  ,[MC].[CTRY_CD]
		  ,[MC].[MGA_COMPANY]
		  ,[MC].[MGA_COMPANY_NAME]
		  ,[MC].[MGA_COMPANY_CD]
		  ,[MC].[MGA_PROD_KEY]
		  ,[MC].[MGA_ADDR_2]
		  ,[MC].[MGA_TAX_ID]
		  ,[MC].[MGA_CITY]
		  ,[MC].[MGA_ADDR_3]
		  ,[MC].[MGA_NAIC]
		  ,[MC].[MGA_ADDR_1]
		  ,[MC].[MGA_ZIP]
		  ,[MC].[MGA_PHONE]
		  ,[MC].[MGA_STATUS_FLG]
		  ,[MC].[MGA_PROD_NBR]
		  ,[MC].[MGA_PARENT_KEY]
		  ,[MC].[BILL_COMPANY]
		  ,[MC].[BILL_COMPANY_NAME]
		  ,[MC].[BILL_COMPANY_CD]
		  ,[MC].[BILL_ADDR_1]
		  ,[MC].[BILL_PARENT_KEY]
		  ,[MC].[BILL_PROD_NBR]
		  ,[MC].[BILL_NAIC]
		  ,[MC].[BILL_TAX_ID]
		  ,[MC].[BILL_PHONE]
		  ,[MC].[BILL_ZIP]
		  ,[MC].[BILL_CITY]
		  ,[MC].[BILL_STATUS_FLG]
		  ,[MC].[BILL_PROD_KEY]
		  ,[MC].[BILL_ADDR_2]
		  ,[MC].[BILL_ADDR_3]
		  ,[MC].[CEDNG_COMPANY]
		  ,isnull(CA.CedingCompanyName,[MC].[CEDNG_COMPANY_NAME]) [CEDNG_COMPANY_NAME]
		  ,[MC].[CEDNG_COMPANY_CD]
		  ,[MC].[CEDNG_NAIC]
		  ,[MC].[CEDNG_PROD_KEY]
		  ,[MC].[CEDNG_PROD_NBR]
		  ,[MC].[CEDNG_TAX_ID]
		  ,[MC].[CEDNG_CITY]
		  ,[MC].[CEDNG_ADDR_3]
		  ,[MC].[CEDNG_STATUS_FLG]
		  ,[MC].[CEDNG_PARENT_KEY]
		  ,[MC].[CEDNG_ADDR_2]
		  ,[MC].[CEDNG_ADDR_1]
		  ,[MC].[CEDNG_PHONE]
		  ,[MC].[CEDNG_ZIP]
		  ,[MC].[CEDING_COUNTRY]
		  ,[MC].[CEDING_STATE]
		  ,[MC].[TRTY_FAC]
		  ,[MC].[TRTY_FAC_NAME]
		  ,[MC].[TRTY_FAC_CD]
		  ,isnull(A.assumed_ceded_flg,[MC].[TIRS_UW_ASSM_CEDED])
		  --,[MC].[TIRS_UW_ASSM_CEDED_NAME]
		  ,isnull(A.[TIRS_UW_ASSM_CEDED_NAME],[MC].[TIRS_UW_ASSM_CEDED_NAME])
	--	  ,[MC].[TIRS_UW_ASSM_CEDED_CD]
			,isnull(A.assumed_ceded_flg,[MC].TIRS_UW_ASSM_CEDED_CD)
		  ,[MC].[PRO_RATA_XOL]
		  ,[MC].[PRO_RATA_XOL_NAME]
		  ,[MC].[PRO_RATA_XOL_CD]
		  ,[MC].[DFND_ACT_EXPOS]
		  ,[MC].[DFND_ACT_EXPOS_NAME]
		  ,[MC].[DFND_ACT_EXPOS_CD]
		  ,[MC].[SCHDL_COMPANY]
		  ,[MC].[SCHDL_COMPANY_NAME]
		  ,[MC].[SCHDL_COMPANY_CD]
		  ,[MC].[SCHDL_PARENT_KEY]
		  ,[MC].[SCHDL_STATUS_FLG]
		  ,[MC].[SCHDL_ZIP]
		  ,[MC].[SCHDL_NAIC]
		  ,[MC].[SCHDL_TAX_ID]
		  ,[MC].[SCHDL_PROD_NBR]
		  ,[MC].[SCHDL_ADDR_1]
		  ,[MC].[SCHDL_PHONE]
		  ,[MC].[SCHDL_PROD_KEY]
		  ,[MC].[SCHDL_CITY]
		  ,[MC].[SCHDL_ADDR_3]
		  ,[MC].[SCHDL_ADDR_2]
		  ,[MC].[TRROR_EXPOS]
		  ,[MC].[TRROR_EXPOS_NAME]
		  ,[MC].[TRROR_EXPOS_CD]
		  ,[MC].[CLM_TPA_COMPANY]
		  ,[MC].[CLM_TPA_COMPANY_NAME]
		  ,[MC].[CLM_TPA_COMPANY_CD]
		  ,[MC].[CLM_TPA_PROD_KEY]
		  ,[MC].[CLM_TPA_NAIC]
		  ,[MC].[CLM_TPA_PARENT_KEY]
		  ,[MC].[CLM_TPA_CITY]
		  ,[MC].[CLM_TPA_ADDR_2]
		  ,[MC].[CLM_TPA_ZIP]
		  ,[MC].[CLM_TPA_TAX_ID]
		  ,[MC].[CLM_TPA_ADDR_3]
		  ,[MC].[CLM_TPA_STATUS_FLG]
		  ,[MC].[CLM_TPA_PROD_NBR]
		  ,[MC].[CLM_TPA_PHONE]
		  ,[MC].[CLM_TPA_ADDR_1]
		  ,[MC].[RPT_OFF]
		  ,ISNULL(A.rpt_ofc_nm, [MC].[RPT_OFF_NAME]) AS [RPT_OFF_NAME]
		  ,[MC].[RPT_OFF_CD]
		  ,[MC].[Y2K_EXPOS]
		  ,[MC].[Y2K_EXPOS_NAME]
		  ,[MC].[Y2K_EXPOS_CD]
		  ,[MC].[EXPOS]
		  ,[MC].[EXPOS_NAME]
		  ,[MC].[EXPOS_CD]
		  ,[MC].[NBC_EXPOS]
		  ,[MC].[NBC_EXPOS_NAME]
		  ,[MC].[NBC_EXPOS_CD]
		  ,[MC].[EXPOS_TERR]
		  ,[MC].[EXPOS_TERR_NAME]
		  ,[MC].[EXPOS_TERR_CD]
		  ,[MC].[CUR_UW]
		  ,[MC].[CUR_UW_NAME]
		  ,[MC].[CUR_UW_CD]
		  ,[MC].[ORIG_UW]
		  ,[MC].[ORIG_UW_NAME]
		  ,[MC].[ORIG_UW_CD]
		  ,[MC].[CNTRCT_TYP]
		  ,[MC].[CNTRCT_TYP_NAME]
		  ,[MC].[CNTRCT_TYP_CD]
		  ,[MC].[CNTRCT_STATUS]
		  ,[MC].[CNTRCT_STATUS_NAME]
		  ,[MC].[CNTRCT_STATUS_CD]
		  ,[MC].[NEW_RENW]
		  ,[MC].[NEW_RENW_NAME]
		  ,[MC].[NEW_RENW_CD]
		  ,[MC].[LYR]
		  ,[MC].[LYR_NAME]
		  ,[MC].[LYR_CD]
		  ,[MC].[SIR]
		  ,[MC].[SIR_NAME]
		  ,[MC].[SIR_CD]
		  ,[MC].[TIRS_UW_ALAE]
		  ,[MC].[TIRS_UW_ALAE_NAME]
		  ,[MC].[TIRS_UW_ALAE_CD]
		  ,[MC].[RT_BASIS]
		  ,[MC].[RT_BASIS_NAME]
		  ,[MC].[RT_BASIS_CD]
		  ,[MC].[SUNST_CLSE]
		  ,[MC].[SUNST_CLSE_NAME]
		  ,[MC].[SUNST_CLSE_CD]
		  
		  ,isnull(CA.LOSS_PRD,[MC].[LOSS_PRD]) [LOSS_PRD]
		  ,isnull(CA.LOSS_PRD_NAME,[MC].[LOSS_PRD_NAME]) [LOSS_PRD_NAME]
		  ,isnull(CA.LOSS_PRD_CD, nullif([MC].[LOSS_PRD_CD],'Not classified at this level')) [LOSS_PRD_CD]

		  ,isnull(CA.LOSS_BASIS,[MC].[LOSS_BASIS]) [LOSS_BASIS]
		  ,isnull(CA.LOSS_BASIS_NAME,[MC].[LOSS_BASIS_NAME]) [LOSS_BASIS_NAME]
		  ,isnull(CA.loss_basis_cd, nullif([MC].[LOSS_BASIS_CD],'Not classified at this level')) [LOSS_BASIS_CD]

		  ,isnull(CA.ATTACH_BASIS ,[MC].[ATTACH_BASIS]) [ATTACH_BASIS]
		  ,isnull(CA.ATTACH_BASIS_NAME,[MC].[ATTACH_BASIS_NAME]) [ATTACH_BASIS_NAME]
		  ,isnull(CA.ATTACH_BASIS_CD , nullif([MC].[ATTACH_BASIS_CD],'Not classified at this level')) [ATTACH_BASIS_CD]
		  ,[MC].[PREM_ADJ_FREQ]
		  ,[MC].[PREM_ADJ_FREQ_NAME]
		  ,[MC].[PREM_ADJ_FREQ_CD]
		  ,[MC].[TRTY_TYPE]
		  ,[MC].[TRTY_TYPE_NAME]
		  ,[MC].[TRTY_TYPE_CD]
		  ,ISNULL(A.RI_COV,[MC].[RI_COV])  [RI_COV]
		  ,ISNULL(A.RI_COV_NAME,[MC].[RI_COV_NAME])[RI_COV_NAME]
		  ,ISNULL(A.RI_COV_CD,[MC].[RI_COV_CD]) [RI_COV_CD]
		  ,[MC].[BRKR_COMPANY]
		  --,[MC].[BRKR_COMPANY_NAME]
		  ,isnull(ca.brkr_name,[MC].[BRKR_COMPANY_NAME]) [BRKR_COMPANY_NAME]
		  ,[MC].[BRKR_COMPANY_CD]
		  ,[MC].[BRKR_PARENT_KEY]
		  --,[MC].[BRKR_ADDR_1]
		  ,isnull(ca.brkr_add1,[MC].[BRKR_ADDR_1])  [BRKR_ADDR_1]
		  ,[MC].[BRKR_STATUS_FLG]
		  --,[MC].[BRKR_ADDR_3]
		  ,isnull(ca.brkr_add3,[MC].[BRKR_ADDR_3]) brkr_add3
		  ,[MC].[BROKER_NAIC]
		  ,[MC].[BRKR_PHONE]
		  ,[MC].[BRKR_CITY]
		  ,[MC].[BRKR_PROD_KEY]
		  ,[MC].[BRKR_TAX_ID]
		  ,[MC].[BRKR_PROD_NBR]
		  ,[MC].[BRKR_ZIP]
		  --,[MC].[BRKR_ADDR_2]
		  ,isnull(ca.brkr_add2,[MC].[BRKR_ADDR_2]) [BRKR_ADDR_2]
		  --,[MC].[BROKER_COUNTRY]
		  ,isnull(ca.brkr_country,[MC].[BROKER_COUNTRY]) [BROKER_COUNTRY]
		  --,[MC].[BROKER_STATE]
		  ,isnull (ca.brkr_state,[MC].[BROKER_STATE]) [BROKER_STATE]
		  ,[MC].[CONTRACT]
		  ,isnull(NULLIF([MC].[CONTRACT_NAME],'Unknown'),MC.CEDNG_COMPANY_NAME) AS [CONTRACT_NAME]
		  ,[MC].[CONTRACT_NBR]
		  , IIF( ISNUMERIC([MC].[FRNCHS_EST_AMT]) = 1 , CAST([MC].[FRNCHS_EST_AMT] AS money) , NULL ) 
		  ,[MC].[WRRNT_RSK_PRG]
		  ,[MC].[STOP_PYMNT_FLG]
		  ,[MC].[STOP_PYMNT_TXT]
		  ,[MC].[STOP_PYMNT_DT]
		  ,[MC].[WRRNT_INDSTR_LOSS]
		  , IIF( ISNUMERIC([MC].[LC_LOSS_RATIO_BGN_PCT]) = 1 , CAST([MC].[LC_LOSS_RATIO_BGN_PCT] AS decimal(18,4)) , NULL ) 
		  ,[MC].[CANCELED_DT]
		  , IIF( ISNUMERIC([MC].[OCC_LMT_AMT]) = 1 , CAST( [MC].[OCC_LMT_AMT] AS MONEY), NULL ) 
		  , IIF( ISNUMERIC([MC].[OCC_LMT_PCT]) = 1 , CAST([MC].[OCC_LMT_PCT] AS decimal(18,4)) , NULL ) 

		  --,convert(money,REPLACE([MC].[OCC_LMT_AMT],'Not classified at this level','0')) as [OCC_LMT_AMT]
		  --,convert(decimal,REPLACE([MC].[OCC_LMT_PCT],'Not classified at this level','0')) as [OCC_LMT_PCT]

		  , IIF( ISNUMERIC([MC].[LC_LOSS_RATIO_END_PCT]) = 1 ,CAST( [MC].[LC_LOSS_RATIO_END_PCT] AS decimal(18,4)), NULL ) 
		  , IIF( ISNUMERIC([MC].[LC_EXCSS_RT_BGN_PCT]) = 1 ,  CAST([MC].[LC_EXCSS_RT_BGN_PCT] AS decimal(18,4)), NULL ) 
		  , IIF( ISNUMERIC([MC].[LC_EXCSS_RT_END_PCT]) = 1 ,  CAST([MC].[LC_EXCSS_RT_END_PCT] AS decimal(18,4)), NULL ) 

		  ,[MC].[PROFIT_COMM_ADJ_FNL_DT]
		  ,[MC].[PROFIT_COMM_ADJ_FREQ]
		  ,[MC].[MGMT_EXP_AFTR]
		  ,[MC].[MGMT_BASE]

		  ,IIF(ISNUMERIC([MC].[OCC_LMT_PCT_PREM]) = 1, CAST([MC].[OCC_LMT_PCT_PREM]  AS DECIMAL(18,4)), NULL)
		  ,IIF(ISNUMERIC([MC].[ANN_AGG_DED_LMT_PCT_PREM]) = 1 , CAST( [MC].[ANN_AGG_DED_LMT_PCT_PREM] AS DECIMAL(18,4)), NULL)
		  , IIF( ISNUMERIC([MC].[ANN_AGG_DED_AMT_CENT_PCT]) = 1 , CAST([MC].[ANN_AGG_DED_AMT_CENT_PCT] AS decimal(18,4)) , NULL )
		  --,convert(decimal,REPLACE(REPLACE(isnull([MC].[OCC_LMT_PCT_PREM],0),'Not classified at this level','0'),'Uncoded','0')) as [OCC_LMT_PCT_PREM]
		  --,convert(decimal,REPLACE(REPLACE(isnull([MC].[ANN_AGG_DED_LMT_PCT_PREM],0),'Not classified at this level','0'),'Uncoded','0'))  as [ANN_AGG_DED_LMT_PCT_PREM]
		  ,[MC].[INDXN_CLSE_TYPE]
		  ,[MC].[PROFIT_COMM_TYP]
		  , IIF( ISNUMERIC([MC].[COMM_PCT]) = 1 , CAST([MC].[COMM_PCT]AS decimal(18,4)) , NULL )
		  ,[MC].[PROFIT_COMM_ADJ_FRST_DT]
		  , IIF( ISNUMERIC([MC].[OCC_LMT_AWAC_AMT]) = 1 ,CAST( [MC].[OCC_LMT_AWAC_AMT] AS MONEY)  , NULL )
		  --,convert(decimal,REPLACE(REPLACE(isnull([MC].[OCC_LMT_AWAC_AMT],0),'Not classified at this level','0'),'Uncoded','0')) as [OCC_LMT_AWAC_AMT]
		  ,[MC].[ANN_AGG_DED_LMT_DESC]

		  , IIF( ISNUMERIC([MC].[ANN_AGG_DED_AWAC_AMT]) = 1 , CAST( [MC].[ANN_AGG_DED_AWAC_AMT] AS money) , NULL ) 
		  , IIF( ISNUMERIC([MC].[ANN_AGG_DED_LMT_AMT]) = 1 , CAST( [MC].[ANN_AGG_DED_LMT_AMT] AS MONEY), NULL ) 

		  --,convert(decimal,REPLACE(REPLACE(isnull([MC].[ANN_AGG_DED_LMT_AMT],0),'Not classified at this level','0'),'Uncoded','0')) as [ANN_AGG_DED_LMT_AMT]
		  ,[MC].[INDXN_CLSE_MRGN]
		  ,[MC].[INDXN_CLSE_INDX_NM]
		  ,[MC].[INDXN_CLSE_CURR]
		  , IIF( ISNUMERIC([MC].[CUR_LR_CAP_LMT_PCT]) = 1 , CAST( [MC].[CUR_LR_CAP_LMT_PCT] AS DECIMAL (5,2)) , NULL ) 
		  ,[MC].[CUR_LR_CAP_LMT_PCT_PREM]
		  --,convert(decimal,REPLACE(REPLACE(isnull([MC].[CUR_LR_CAP_LMT_PCT],0),'Not classified at this level','0'),'Uncoded','0')) as [CUR_LR_CAP_LMT_PCT]
		  --,convert(decimal,REPLACE(REPLACE(isnull([MC].[CUR_LR_CAP_LMT_PCT_PREM],0),'Not classified at this level','0'),'Uncoded','0'))	 [CUR_LR_CAP_LMT_PCT_PREM]	  
		  , IIF( ISNUMERIC([MC].[CUR_LR_AMT_CENT_PCT]) = 1 , CAST([MC].[CUR_LR_AMT_CENT_PCT] AS decimal(18,4)) , NULL ) 
		  ,[MC].[CANCELED_BY]
		  ,[MC].[CANCELED_RSN]
		  ,[MC].[ACTIVE_DT]
		  ,[MC].[REACTIVE_DT]
		  ,[MC].[TERM_CONTNS]
		  ,[MC].[CANCELBLE_DAYS]
		  ,[MC].[CANCELBLE_FREQ]
		  , IIF( ISNUMERIC([MC].[ANN_AGG_DED_LMT_PCT]) = 1 , CAST([MC].[ANN_AGG_DED_LMT_PCT] AS decimal(18,4)), NULL ) 
		  --,convert(decimal,REPLACE([MC].[ANN_AGG_DED_LMT_PCT],'Not classified at this level','0')) [ANN_AGG_DED_LMT_PCT]
		  ,[MC].[PNOC_BY]
		  ,[MC].[AGG_LMT_DESC]
		  ,[MC].[GRP_NAME]
		  ,[MC].[CUR_LR_CAP_LMT_DESC]
		  , IIF( ISNUMERIC([MC].[CUR_LR_CAP_LMT_AMT]) = 1 , CAST( [MC].[CUR_LR_CAP_LMT_AMT] AS money) , NULL ) 
		  , IIF( ISNUMERIC([MC].[AGG_LMT_PCT_PREM]) = 1 , CAST( [MC].[AGG_LMT_PCT_PREM] AS money) , NULL ) 
		  --,convert(money,REPLACE([MC].[CUR_LR_CAP_LMT_AMT],'Not classified at this level','0')) [CUR_LR_CAP_LMT_AMT]
		  --,convert(decimal,REPLACE(REPLACE(isnull([MC].[AGG_LMT_PCT_PREM],0),'Not classified at this level','0'),'Uncoded','0')) [AGG_LMT_PCT_PREM]
		  ,[MC].[OCC_LMT_DESC]

		  , IIF( ISNUMERIC([MC].[AGG_LMT_AMT]) = 1 , CAST([MC].[AGG_LMT_AMT] AS money) , NULL ) 
		  , IIF( ISNUMERIC([MC].[AGG_LMT_PCT]) = 1 , CAST([MC].[AGG_LMT_PCT] AS decimal(18,4)), NULL ) 
		  , IIF( ISNUMERIC([MC].[AGG_LMT_AWAC_AMT]) = 1 , CAST([MC].[AGG_LMT_AWAC_AMT] AS MONEY), NULL ) 
		  --,convert(money,REPLACE([MC].[AGG_LMT_AMT],'Not classified at this level','0')) [AGG_LMT_AMT]
		  --,convert(decimal,REPLACE(REPLACE(isnull([MC].[AGG_LMT_PCT],0),'Not classified at this level','0'),'Uncoded','0')) as [AGG_LMT_PCT]
		  --,convert(money,REPLACE([MC].[AGG_LMT_AWAC_AMT],'Not classified at this level','0')) [AGG_LMT_AWAC_AMT]

		  , IIF( ISNUMERIC([MC].[SOB_RETRO_FAC_PCT]) = 1 , CAST([MC].[SOB_RETRO_FAC_PCT] AS decimal(18,4)), NULL ) 
		  , IIF( ISNUMERIC([MC].[SOB_TRTY_PCT]) = 1 , CAST([MC].[SOB_TRTY_PCT] AS decimal(18,4)), NULL ) 
		  , IIF( ISNUMERIC([MC].[SOB_DIRECT_PRM_PCT]) = 1 , CAST([MC].[SOB_DIRECT_PRM_PCT]AS decimal(18,4)) , NULL ) 
		  , IIF( ISNUMERIC([MC].[SOB_TOTAL_PCT]) = 1 ,CAST( [MC].[SOB_TOTAL_PCT] AS decimal(18,4)), NULL ) 

		  ,[MC].[AWAC_LND_REFR]
		  ,[MC].[PSAC_NBR]
		  ,[MC].[LIRMA_BUS]
		  , IIF( ISNUMERIC([MC].[AUTHRZD_LN_PCT]) = 1 ,CAST( [MC].[AUTHRZD_LN_PCT] AS decimal(18,4)), NULL ) 
		  , IIF( ISNUMERIC([MC].[EST_SGND_LN_PCT]) = 1 ,CAST( [MC].[EST_SGND_LN_PCT]AS decimal(18,4)) , NULL ) 
		  ,[MC].[ACTL_SGND_LN]
		  ,[MC].[ASSTD_TRTY_NBR]
		  ,[MC].[US_COAST]
		  ,CDP.clm_rpt_flg AS CLMS_PROCSS_CLM_DEPT  -- ,[MC].[CLMS_PROCSS_CLM_DEPT]
		  ,[MC].[INCL_WORKERS_COMP]
		  ,[MC].[ACTL_REV]
		  , IIF( ISNUMERIC([MC].[OCC_LMT_AMT_CENT_PCT]) = 1 , CAST( [MC].[OCC_LMT_AMT_CENT_PCT] AS decimal(18,4)), NULL ) 
		--  ,convert(decimal,  REPLACE(REPLACE(isnull([MC].[OCC_LMT_AMT_CENT_PCT],0),'Not classified at this level','0'),'Uncoded','0')) as [OCC_LMT_AMT_CENT_PCT]
		  ,[MC].[INRNG_RI]
		  ,[MC].[AUTO_CALC_UNERND_PREM]
		  ,[MC].[ASSM_LIAB_CUT]
		  ,[MC].[REV_QUAL_CNTRL]
		  ,[MC].[ACCMD_BUS]
		  ,[MC].[UNUSL_LOSS_LMTNS]
		  ,[MC].[AWAC_LEAD]
		  , IIF( ISNUMERIC([MC].[SOB_RETRO_PCT]) = 1 , CAST([MC].[SOB_RETRO_PCT]AS decimal(18,4)) , NULL ) 
		  --,[MC].[UNDERWRITING_YEAR]
		  ,ISNULL(MC.UNDERWRITING_YEAR, CASE WHEN ISNUMERIC(RIGHT(MC.CONTRACT_NBR,1)) =0 THEN LEFT(RIGHT(MC.contract_NBR,5),4) ELSE RIGHT(MC.contract_NBR,4) END ) AS [UNDERWRITING_YEAR]	  
		  ,[MC].[TIRS_UW_VER_NBR]
		  ,[MC].[RENEW_SUBMSS]
		  ,[MC].[CRTD]
		  ,[MC].[LAST_UPDT]
		  , IIF( ISNUMERIC([MC].[CUR_LR_AWAC_AMT]) = 1 , CAST([MC].[CUR_LR_AWAC_AMT] AS money) , NULL ) 
		  , IIF( ISNUMERIC([MC].[FRNCHS_MIN_AMT]) = 1 ,CAST( [MC].[FRNCHS_MIN_AMT]  AS MONEY), NULL ) 
		  , IIF( ISNUMERIC([MC].[FRNCHS_MAX_AMT]) = 1 , CAST([MC].[FRNCHS_MAX_AMT]  AS MONEY), NULL ) 
		  , IIF( ISNUMERIC([MC].[AGG_LMT_AMT_CENT_PCT]) = 1 , CAST([MC].[AGG_LMT_AMT_CENT_PCT] AS decimal(18,4)) , NULL ) 

		 -- ,convert(decimal,  REPLACE(REPLACE(isnull([MC].[AGG_LMT_AMT_CENT_PCT],0),'Not classified at this level','0'),'Uncoded','0')) as [AGG_LMT_AMT_CENT_PCT]
		  , IIF( ISNUMERIC([MC].[LC_CDNG_CMP_TKBK_BEG]) = 1 ,CAST( [MC].[LC_CDNG_CMP_TKBK_BEG] AS money) , NULL ) 
		  , IIF( ISNUMERIC([MC].[LP_LOSS_RATIO_BEG_PCT]) = 1 ,CAST( [MC].[LP_LOSS_RATIO_BEG_PCT] AS decimal(18,4)), NULL ) 
		  ,IIF(ISNUMERIC([MC].[LP_LOSS_RATIO_END]) = 1, CAST([MC].[LP_LOSS_RATIO_END] AS DECIMAL(18,4)), NULL)
		  ,[MC].[LLOYDS_BOX]
		  , IIF( ISNUMERIC([MC].[SGND_LN_SLIP_ORD_PCT]) = 1 , CAST([MC].[SGND_LN_SLIP_ORD_PCT]AS decimal(18,4)) , NULL )
		  , IIF( ISNUMERIC([MC].[SLIP_ORDR_PCT]) = 1 , CAST([MC].[SLIP_ORDR_PCT]AS decimal(18,4)) , NULL )  
		  ,[MC].[DWNGRD_CLSE]
		  ,[MC].[RTNG_AGNCY_TRIG]
		  ,[MC].[TWO_WAY_TRIG]
		  ,[MC].[THRSH]
		  ,[MC].[TIME_PRD]
		  ,[MC].[CDNG_COMPANY_REF]
		  ,[MC].[CDNG_COMPANY_CONT]
		  ,[MC].[BRKR_REF]
		  ,[MC].[BRKR_CONT]
		  ,[MC].[BILL_COMPANY_REF]
		  ,[MC].[BILL_COMPANY_CONT]
		  ,[MC].[INCEPT_DT]
		  ,[MC].[EFF_DT]
		  ,[MC].[EXP_DT]
		  , IIF( ISNUMERIC([MC].[LP_CDNG_CMP_TKBK_BEG_PCT]) = 1 ,CAST( [MC].[LP_CDNG_CMP_TKBK_BEG_PCT]AS decimal(18,4)) , NULL ) 
		  ,[MC].[XPL_DESC]
		  , IIF( ISNUMERIC([MC].[XPL_OCC_LMT]) = 1 , CAST([MC].[XPL_OCC_LMT] AS decimal(18,4)), NULL )  
		  --,convert(decimal,REPLACE([MC].[XPL_OCC_LMT],'Not classified at this level','0')) as [XPL_OCC_LMT]
		  , IIF( ISNUMERIC([MC].[XPL_PCT]) = 1 ,  CAST([MC].[XPL_PCT] AS decimal(18,4)), NULL ) 
		  , IIF( ISNUMERIC([MC].[XPL_ANN_AGG]) = 1 , CAST( [MC].[XPL_ANN_AGG] AS MONEY), NULL ) 
		  ,[MC].[ECO_DESC]
		  , IIF( ISNUMERIC([MC].[ECO_OCC_LMT]) = 1 , CAST( [MC].[ECO_OCC_LMT]AS money) , NULL ) 
		  -- ,convert(decimal,REPLACE([MC].[ECO_OCC_LMT],'Not classified at this level','0')) as [ECO_OCC_LMT]
		  , IIF( ISNUMERIC([MC].[ECO_PCT]) = 1 ,  CAST([MC].[ECO_PCT] AS decimal(18,4)), NULL )
		  , IIF( ISNUMERIC([MC].[ECO_ANN_AGG]) = 1 , CAST( [MC].[ECO_ANN_AGG] AS money) , NULL )
		  ,[MC].[INDXN_CLSE_INDX]
		  ,[MC].[INDXN_CLSE_DT]
		  ,[MC].[TERMS_TRD_DT]
		  ,[MC].[LAST_UW_AUDIT_DT]
		  ,[MC].[MULTI_YR_FROM]
		  ,[MC].[MULTI_YR_TO]
		  ,[MC].[LMT_CURR_CD]
		  ,[MC].[LMT_CURR_NAME]
		  ,[MC].[PLCY_SRC]
		  ,[MC].[CONTRACT_REFERENCE]
		--  ,[MC].[FINANCIAL_LOB]
		  ,coalesce(T.t2_code,P.t2code,[MC].[FINANCIAL_LOB] collate database_default) as [FINANCIAL_LOB]
		  ,CASE  MC.PLCY_SRC WHEN 'TIRS' THEN BM.BranchCode WHEN 'OPENBOX' THEN 'LLY' END as SunBranchCode 
		  -- ,T.t7_code as [SunBranchCode]
		  ,MC.[LMT_EXCHANGE_RATE]
		  --,convert(decimal,REPLACE([MC].[LMT_EXCHANGE_RATE],'Not classified at this level','0')) as [LMT_EXCHANGE_RATE]
		  ,[MC].[CNTRCT_SEC]
		  ,[MC].[SECTION_STATUS]
		  ,[MC].[SECTION_REFERENCE]
		  ,[MC].[DEPT]
		  --,[MC].[DEPT_NAME]
		  ,isnull(t.dept_nm,[MC].[DEPT_NAME])
		  ,[MC].[DEPT_CD]
		  ,[MC].[BRCH_GRP_PARENT]
		  ,[MC].[BRKRGRP_PARENT]
		  , CASE MC.PLCY_SRC 
				WHEN 'TIRS' then  isnull(AME.ActuarialLob,AM.ActuarialLob)   COLLATE DATABASE_DEFAULT
				WHEN 'OPENBOX' THEN OAM.ActuarialLob   COLLATE DATABASE_DEFAULT
				END as ActuarialLob  
		 -- ,isnull(CASE MC.PLCY_SRC 
			--WHEN 'TIRS' then  IL.premiumICP 
			--WHEN 'OPENBOX' then ILO.PremiumICP
		 --  END,0) as premiumICP

		 -- ,isnull(CASE MC.PLCY_SRC 
			--WHEN 'TIRS' then  IL.lossICP 
			--WHEN 'OPENBOX' then ILO.lossICP
		 --  END,0) as lossICP
		  ,IL.premiumICP
		  ,IL.lossicp
		  
		  ,ISNULL(T.T9_CODE,P.t9code) AS t9_code
    	  ,CASE  MC.PLCY_SRC WHEN 'TIRS' THEN T.InsurerCode WHEN 'OPENBOX' THEN 'LSL' END as InsurerCode 
		  ,SIF_OIF
		  ,CASE WHEN T.InsurerCode in ('LSL','LSS') and mc.PLCY_SRC = 'TIRS' then 1 
		        WHEN mc.PLCY_SRC ='OPENBOX'  THEN 1
		  else 0 END as Lloydsflag
		  ,coalesce(LOC.[TRTY_LMT_AMT], LOC_Max.[TRTY_LMT_AMT]) as [TRTY_LMT_AMT]
		  ,coalesce(LOC.[RTN_AMT]	  , LOC_Max.[RTN_AMT])		as [RTN_AMT]
		  ,coalesce(LOC.[AWAC_LMT_AMT], LOC_Max.[AWAC_LMT_AMT]) as [AWAC_LMT_AMT]
		  ,coalesce(LOC.[ACCM_LMT]	  , LOC_Max.[ACCM_LMT])		as [ACCM_LMT]
		  ,coalesce(LOC.[LMT_CURR]	  , LOC_Max.[LMT_CURR])		as [LMT_CURR]
		  ,CASE  MC.PLCY_SRC WHEN 'TIRS' THEN A.ICPFLAG  WHEN 'OPENBOX' THEN O_ICP.icpflag END as ICPFLAG
		  ,A.InsurerName
		  ,IIF(MC.PLCY_SRC='Openbox','AWAL', L.InsurerCode)
		  ,a.create_dt
		  ,MC.source_key
		  ,MC.insert_datetime
		  FROM  EDW_PREPROD.dbo.MAP_CONTRACT  MC
		  left join ICP A on A.contract_NBR=MC.contract_NBR  and mc.PLCY_SRC = 'TIRS'--and A.cntrct_sec=mc.cntrct_sec
		  LEFT JOIN [EDW_Staging].[dbo].[TIRS_ActuarialLobMapping] AM 
		  on	ISNULL(A.rpt_ofc_nm COLLATE DATABASE_DEFAULT, [MC].[RPT_OFF_NAME])	  =		AM.[rpt_ofc_nm]		AND
				MC.DIV_NAME			  =		AM.[division_nm]	AND
				MC.DEPT_NAME		  =		AM.[dept_nm]		AND
				MC.SUB_DEPT_NAME	  =		AM.[sub_dept_nm]	AND
				ISNULL(MC.UNDERWRITING_YEAR, CASE WHEN ISNUMERIC(RIGHT(MC.CONTRACT_NBR,1)) =0 THEN LEFT(RIGHT(MC.contract_NBR,5),4) ELSE RIGHT(MC.contract_NBR,4) END )  =		AM.UNDERWRITING_YEAR  COLLATE DATABASE_DEFAULT AND
				mc.PLCY_SRC = 'TIRS'
		  LEFT JOIN [EDW_Staging].[dbo].[OpenBox_ActuarialLobMapping] OAM 
		  on   MC.DEPT_NAME		  =     OAM.[Department] 	AND
			   MC.DIV_NAME		  =		OAM.[ProductGroup]	AND
			   ISNULL(MC.UNDERWRITING_YEAR, CASE WHEN ISNUMERIC(RIGHT(MC.CONTRACT_NBR,1)) =0 THEN LEFT(RIGHT(MC.contract_NBR,5),4) ELSE RIGHT(MC.contract_NBR,4) END )=	oam.UNDERWRITING_YEAR COLLATE DATABASE_DEFAULT and
			   MC.PLCY_SRC=   'OpenBox'
		  LEFT JOIN [EDW_Staging].[dbo].[TIRS_ActuarialLobMapping_Exceptions] AME 
		  on MC.contract_NBR COLLATE DATABASE_DEFAULT=AME.contract_NBR  COLLATE DATABASE_DEFAULT
		  and mc.PLCY_SRC = 'TIRS'	
		  LEFT  join T_Codes t on T.rpt_ofc_nm collate database_default=ISNULL(A.rpt_ofc_nm COLLATE database_default, [MC].[RPT_OFF_NAME]collate database_default )  
		  and T.division_nm collate database_default=MC.DIV_NAME collate database_default
		  and T.dept_nm collate database_default=MC.DEPT_NAME collate database_default 
		  and T.sub_dept_nm collate database_default =MC.SUB_DEPT_NAME collate database_default
		 -- and T.und_YR  = isnull(MC.UNDERWRITING_YEAR,right(MC.contract_NBR,4))
		  and T.und_YR  =  ISNULL(MC.UNDERWRITING_YEAR, CASE WHEN ISNUMERIC(RIGHT(MC.CONTRACT_NBR,1)) =0 THEN LEFT(RIGHT(MC.contract_NBR,5),4) ELSE RIGHT(MC.contract_NBR,4) END )
			 AND mc.PLCY_SRC = 'TIRS'
		  --left join ICP_LOOKUP IL on IL.PolicyNumber COLLATE DATABASE_DEFAULT=MC.CONTRACT_NBR COLLATE DATABASE_DEFAULT and mc.PLCY_SRC = 'TIRS'
		  --left join ICP_LOOKUP ILO on ILO.PolicyNumber=MC.CONTRACT_REFERENCE and mc.PLCY_SRC = 'OPENBOX'
		  LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON MC.RPT_OFF_NAME=L.rpt_ofc_nm AND MC.PLCY_SRC='TIRS'
		  OUTER APPLY EDW_PREPROD..GET_TIRS_ICP(IIF(MC.PLCY_SRC='openbox','AWAL',L.insurercode) ,MC.RPT_OFF_NAME,MC.UNDERWRITING_YEAR,ISNULL(ICPFLAG,'N')) IL		 
		  left join [edw_staging].dbo.TIRS_BranchCodeMapping BM on ISNULL(A.rpt_ofc_nm COLLATE DATABASE_DEFAULT, [MC].[RPT_OFF_NAME]) = BM.[rpt_ofc_nm] and mc.PLCY_SRC = 'TIRS'
		  left join #Limit_Original_Currency LOC on LOC.CONTRACT_NBR COLLATE DATABASE_DEFAULT=MC.CONTRACT_NBR and LOC.[EDW_CNTRCT_SEC]= mc.cntrct_sec
		  left join #Limit_Original_Currency LOC_Max on LOC_Max.CONTRACT_NBR COLLATE DATABASE_DEFAULT=MC.CONTRACT_NBR and LOC_Max.ROWNUM= 1
		  -- and  (LOC.[EDW_CNTRCT_SEC]= mc.cntrct_sec or isnull(nullif(mc.cntrct_sec,'$NOOID'),1) = LOC.ROWNUM )  
		  and mc.PLCY_SRC = 'TIRS'
		  LEFT JOIN contract_attachment CA ON CA.Contract_NBR=MC.contract_NBR
		   LEFT JOIN Claims_Dept_Processed CDP ON CDP.CONTRACT_NBR=MC.CONTRACT_NBR
		  LEFT JOIN #LOOKUP_PMD_CLASS  P 
			 ON P.ProductGroupName   =MC.DIV_NAME
			AND P.ProductDepartmentName = MC.DEPT_NAME
			AND P.SectionName  =MC.SUB_DEPT_NAME
			 and mc.PLCY_SRC = 'OPENBOX'
		   LEFT JOIN openboxICP O_ICP ON O_ICP.policyno=MC.CONTRACT_REFERENCE COLLATE DATABASE_DEFAULT
		   AND MC.PLCY_SRC='OPENBOX'
         where 
		 mc.START_DATE <= getdate() and mc.END_DATE > getdate()  
		 and mc.[CONTRACT_NBR] not in ( 'Not classified at this level','-9999')

		-- and mc.PLCY_SRC = 'TIRS'
		-- and MC.cntrct_SEC ='$NOOID'
		--OPTION (MAXDOP 1) 

		DROP TABLE #Limit_Original_Currency
		DROP TABLE #LOOKUP_PMD_CLASS
		
		
		--- TOPSIDES
		
		INSERT INTO [EDW_PREPROD].[dbo].[MAP_CONTRACT_EDW]
		( [BE_ID] ,[START_DATE] ,[END_DATE] ,[SUB_DEPT] ,[SUB_DEPT_NAME] ,[SUB_DEPT_CD] ,[BRKR_PARENT_COMP] ,[BRKR_PARENT_CD] ,[BRKR_PARENT_COMP_NAME] ,[DIV] ,[DIV_NAME] ,[DIV_CD] ,[ACCML_RSK] ,[ACCML_RSK_NAME] ,[ACCML_RSK_CD] ,[LAST_UPDT_USER] ,[LAST_UPDT_USER_NAME] ,[LAST_UPDT_USER_CD] ,[VAT] ,[VAT_NAME] ,[VAT_CD] ,[CNTRCT_PRTY] ,[CNTRCT_PRTY_NAME] ,[CNTRCT_PRTY_CD] ,[COMPANY_DOMICILE] ,[COMPANY_DOMICILE_NAME] ,[CTRY_CD] ,[MGA_COMPANY] ,[MGA_COMPANY_NAME] ,[MGA_COMPANY_CD] ,[MGA_PROD_KEY] ,[MGA_ADDR_2] ,[MGA_TAX_ID] ,[MGA_CITY] ,[MGA_ADDR_3] ,[MGA_NAIC] ,[MGA_ADDR_1] ,[MGA_ZIP] ,[MGA_PHONE] ,[MGA_STATUS_FLG] ,[MGA_PROD_NBR] ,[MGA_PARENT_KEY] ,[BILL_COMPANY] ,[BILL_COMPANY_NAME] ,[BILL_COMPANY_CD] ,[BILL_ADDR_1] ,[BILL_PARENT_KEY] ,[BILL_PROD_NBR] ,[BILL_NAIC] ,[BILL_TAX_ID] ,[BILL_PHONE] ,[BILL_ZIP] ,[BILL_CITY] ,[BILL_STATUS_FLG] ,[BILL_PROD_KEY] ,[BILL_ADDR_2] ,[BILL_ADDR_3] ,[CEDNG_COMPANY] ,[CEDNG_COMPANY_NAME] ,[CEDNG_COMPANY_CD] ,[CEDNG_NAIC] ,[CEDNG_PROD_KEY] ,[CEDNG_PROD_NBR] ,[CEDNG_TAX_ID] ,[CEDNG_CITY] ,[CEDNG_ADDR_3] ,[CEDNG_STATUS_FLG] ,[CEDNG_PARENT_KEY] ,[CEDNG_ADDR_2] ,[CEDNG_ADDR_1] ,[CEDNG_PHONE] ,[CEDNG_ZIP] ,[CEDING_COUNTRY] ,[CEDING_STATE] ,[TRTY_FAC] ,[TRTY_FAC_NAME] ,[TRTY_FAC_CD] ,[TIRS_UW_ASSM_CEDED] ,[TIRS_UW_ASSM_CEDED_NAME] ,[TIRS_UW_ASSM_CEDED_CD] ,[PRO_RATA_XOL] ,[PRO_RATA_XOL_NAME] ,[PRO_RATA_XOL_CD] ,[DFND_ACT_EXPOS] ,[DFND_ACT_EXPOS_NAME] ,[DFND_ACT_EXPOS_CD] ,[SCHDL_COMPANY] ,[SCHDL_COMPANY_NAME] ,[SCHDL_COMPANY_CD] ,[SCHDL_PARENT_KEY] ,[SCHDL_STATUS_FLG] ,[SCHDL_ZIP] ,[SCHDL_NAIC] ,[SCHDL_TAX_ID] ,[SCHDL_PROD_NBR] ,[SCHDL_ADDR_1] ,[SCHDL_PHONE] ,[SCHDL_PROD_KEY] ,[SCHDL_CITY] ,[SCHDL_ADDR_3] ,[SCHDL_ADDR_2] ,[TRROR_EXPOS] ,[TRROR_EXPOS_NAME] ,[TRROR_EXPOS_CD] ,[CLM_TPA_COMPANY] ,[CLM_TPA_COMPANY_NAME] ,[CLM_TPA_COMPANY_CD] ,[CLM_TPA_PROD_KEY] ,[CLM_TPA_NAIC] ,[CLM_TPA_PARENT_KEY] ,[CLM_TPA_CITY] ,[CLM_TPA_ADDR_2] ,[CLM_TPA_ZIP] ,[CLM_TPA_TAX_ID] ,[CLM_TPA_ADDR_3] ,[CLM_TPA_STATUS_FLG] ,[CLM_TPA_PROD_NBR] ,[CLM_TPA_PHONE] ,[CLM_TPA_ADDR_1] ,[RPT_OFF] ,[RPT_OFF_NAME] ,[RPT_OFF_CD] ,[Y2K_EXPOS] ,[Y2K_EXPOS_NAME] ,[Y2K_EXPOS_CD] ,[EXPOS] ,[EXPOS_NAME] ,[EXPOS_CD] ,[NBC_EXPOS] ,[NBC_EXPOS_NAME] ,[NBC_EXPOS_CD] ,[EXPOS_TERR] ,[EXPOS_TERR_NAME] ,[EXPOS_TERR_CD] ,[CUR_UW] ,[CUR_UW_NAME] ,[CUR_UW_CD] ,[ORIG_UW] ,[ORIG_UW_NAME] ,[ORIG_UW_CD] ,[CNTRCT_TYP] ,[CNTRCT_TYP_NAME] ,[CNTRCT_TYP_CD] ,[CNTRCT_STATUS] ,[CNTRCT_STATUS_NAME] ,[CNTRCT_STATUS_CD] ,[NEW_RENW] ,[NEW_RENW_NAME] ,[NEW_RENW_CD] ,[LYR] ,[LYR_NAME] ,[LYR_CD] ,[SIR] ,[SIR_NAME] ,[SIR_CD] ,[TIRS_UW_ALAE] ,[TIRS_UW_ALAE_NAME] ,[TIRS_UW_ALAE_CD] ,[RT_BASIS] ,[RT_BASIS_NAME] ,[RT_BASIS_CD] ,[SUNST_CLSE] ,[SUNST_CLSE_NAME] ,[SUNST_CLSE_CD] ,[LOSS_PRD] ,[LOSS_PRD_NAME] ,[LOSS_PRD_CD] ,[LOSS_BASIS] ,[LOSS_BASIS_NAME] ,[LOSS_BASIS_CD] ,[ATTACH_BASIS] ,[ATTACH_BASIS_NAME] ,[ATTACH_BASIS_CD] ,[PREM_ADJ_FREQ] ,[PREM_ADJ_FREQ_NAME] ,[PREM_ADJ_FREQ_CD] ,[TRTY_TYPE] ,[TRTY_TYPE_NAME] ,[TRTY_TYPE_CD] ,[RI_COV] ,[RI_COV_NAME] ,[RI_COV_CD] ,[BRKR_COMPANY] ,[BRKR_COMPANY_NAME] ,[BRKR_COMPANY_CD] ,[BRKR_PARENT_KEY] ,[BRKR_ADDR_1] ,[BRKR_STATUS_FLG] ,[BRKR_ADDR_3] ,[BROKER_NAIC] ,[BRKR_PHONE] ,[BRKR_CITY] ,[BRKR_PROD_KEY] ,[BRKR_TAX_ID] ,[BRKR_PROD_NBR] ,[BRKR_ZIP] ,[BRKR_ADDR_2] ,[BROKER_COUNTRY] ,[BROKER_STATE] ,[CONTRACT] ,[CONTRACT_NAME] ,[CONTRACT_NBR] ,[FRNCHS_EST_AMT] ,[WRRNT_RSK_PRG] ,[STOP_PYMNT_FLG] ,[STOP_PYMNT_TXT] ,[STOP_PYMNT_DT] ,[WRRNT_INDSTR_LOSS] ,[LC_LOSS_RATIO_BGN_PCT] ,[CANCELED_DT] ,[OCC_LMT_AMT] ,[OCC_LMT_PCT] ,[LC_LOSS_RATIO_END_PCT] ,[LC_EXCSS_RT_BGN_PCT] ,[LC_EXCSS_RT_END_PCT] ,[PROFIT_COMM_ADJ_FNL_DT] ,[PROFIT_COMM_ADJ_FREQ] ,[MGMT_EXP_AFTR] ,[MGMT_BASE] ,[OCC_LMT_PCT_PREM] ,[ANN_AGG_DED_LMT_PCT_PREM] ,[ANN_AGG_DED_AMT_CENT_PCT] ,[INDXN_CLSE_TYPE] ,[PROFIT_COMM_TYP] ,[COMM_PCT] ,[PROFIT_COMM_ADJ_FRST_DT] ,[OCC_LMT_AWAC_AMT] ,[ANN_AGG_DED_LMT_DESC] ,[ANN_AGG_DED_AWAC_AMT] ,[ANN_AGG_DED_LMT_AMT] ,[INDXN_CLSE_MRGN] ,[INDXN_CLSE_INDX_NM] ,[INDXN_CLSE_CURR] ,[CUR_LR_CAP_LMT_PCT] ,[CUR_LR_CAP_LMT_PCT_PREM] ,[CUR_LR_AMT_CENT_PCT] ,[CANCELED_BY] ,[CANCELED_RSN] ,[ACTIVE_DT] ,[REACTIVE_DT] ,[TERM_CONTNS] ,[CANCELBLE_DAYS] ,[CANCELBLE_FREQ] ,[ANN_AGG_DED_LMT_PCT] ,[PNOC_BY] ,[AGG_LMT_DESC] ,[GRP_NAME] ,[CUR_LR_CAP_LMT_DESC] ,[CUR_LR_CAP_LMT_AMT] ,[AGG_LMT_PCT_PREM] ,[OCC_LMT_DESC] ,[AGG_LMT_AMT] ,[AGG_LMT_PCT] ,[AGG_LMT_AWAC_AMT] ,[SOB_RETRO_FAC_PCT] ,[SOB_TRTY_PCT] ,[SOB_DIRECT_PRM_PCT] ,[SOB_TOTAL_PCT] ,[AWAC_LND_REFR] ,[PSAC_NBR] ,[LIRMA_BUS] ,[AUTHRZD_LN_PCT] ,[EST_SGND_LN_PCT] ,[ACTL_SGND_LN] ,[ASSTD_TRTY_NBR] ,[US_COAST] ,[CLMS_PROCSS_CLM_DEPT] ,[INCL_WORKERS_COMP] ,[ACTL_REV] ,[OCC_LMT_AMT_CENT_PCT] ,[INRNG_RI] ,[AUTO_CALC_UNERND_PREM] ,[ASSM_LIAB_CUT] ,[REV_QUAL_CNTRL] ,[ACCMD_BUS] ,[UNUSL_LOSS_LMTNS] ,[AWAC_LEAD] ,[SOB_RETRO_PCT] ,[UNDERWRITING_YEAR] ,[TIRS_UW_VER_NBR] ,[RENEW_SUBMSS] ,[CRTD] ,[LAST_UPDT] ,[CUR_LR_AWAC_AMT] ,[FRNCHS_MIN_AMT] ,[FRNCHS_MAX_AMT] ,[AGG_LMT_AMT_CENT_PCT] ,[LC_CDNG_CMP_TKBK_BEG] ,[LP_LOSS_RATIO_BEG_PCT] ,[LP_LOSS_RATIO_END] ,[LLOYDS_BOX] ,[SGND_LN_SLIP_ORD_PCT] ,[SLIP_ORDR_PCT] ,[DWNGRD_CLSE] ,[RTNG_AGNCY_TRIG] ,[TWO_WAY_TRIG] ,[THRSH] ,[TIME_PRD] ,[CDNG_COMPANY_REF] ,[CDNG_COMPANY_CONT] ,[BRKR_REF] ,[BRKR_CONT] ,[BILL_COMPANY_REF] ,[BILL_COMPANY_CONT] ,[INCEPT_DT] ,[EFF_DT] ,[EXP_DT] ,[LP_CDNG_CMP_TKBK_BEG_PCT] ,[XPL_DESC] ,[XPL_OCC_LMT] ,[XPL_PCT] ,[XPL_ANN_AGG] ,[ECO_DESC] ,[ECO_OCC_LMT] ,[ECO_PCT] ,[ECO_ANN_AGG] ,[INDXN_CLSE_INDX] ,[INDXN_CLSE_DT] ,[TERMS_TRD_DT] ,[LAST_UW_AUDIT_DT] ,[MULTI_YR_FROM] ,[MULTI_YR_TO] ,[LMT_CURR_CD] ,[LMT_CURR_NAME] ,[PLCY_SRC] ,[CONTRACT_REFERENCE] ,[FINANCIAL_LOB] ,[SunBranchCode], [LMT_EXCHANGE_RATE] ,[CNTRCT_SEC] ,[SECTION_STATUS] ,[SECTION_REFERENCE] ,[DEPT] ,[DEPT_NAME] ,[DEPT_CD] ,[BRCH_GRP_PARENT] ,[BRKRGRP_PARENT] ,[ActuarialLob],premiumICP ,lossICP  ,T9_CODE,   InsurerCode,SIF_OIF,lloydsflag, [TRTY_LMT_AMT] ,[RTN_AMT],[AWAC_LMT_AMT],[ACCM_LMT],[LMT_CURR],[insurername],[sourceinsurercode] )
		SELECT [BE_ID] ,[START_DATE] ,[END_DATE] ,[SUB_DEPT] ,[SUB_DEPT_NAME] ,[SUB_DEPT_CD] ,[BRKR_PARENT_COMP] ,[BRKR_PARENT_CD] ,[BRKR_PARENT_COMP_NAME] ,[DIV] ,[DIV_NAME] ,[DIV_CD] ,[ACCML_RSK] ,[ACCML_RSK_NAME] ,[ACCML_RSK_CD] ,[LAST_UPDT_USER] ,[LAST_UPDT_USER_NAME] ,[LAST_UPDT_USER_CD] ,[VAT] ,[VAT_NAME] ,[VAT_CD] ,[CNTRCT_PRTY] ,[CNTRCT_PRTY_NAME] ,[CNTRCT_PRTY_CD] ,[COMPANY_DOMICILE] ,[COMPANY_DOMICILE_NAME] ,[CTRY_CD] ,[MGA_COMPANY] ,[MGA_COMPANY_NAME] ,[MGA_COMPANY_CD] ,[MGA_PROD_KEY] ,[MGA_ADDR_2] ,[MGA_TAX_ID] ,[MGA_CITY] ,[MGA_ADDR_3] ,[MGA_NAIC] ,[MGA_ADDR_1] ,[MGA_ZIP] ,[MGA_PHONE] ,[MGA_STATUS_FLG] ,[MGA_PROD_NBR] ,[MGA_PARENT_KEY] ,[BILL_COMPANY] ,[BILL_COMPANY_NAME] ,[BILL_COMPANY_CD] ,[BILL_ADDR_1] ,[BILL_PARENT_KEY] ,[BILL_PROD_NBR] ,[BILL_NAIC] ,[BILL_TAX_ID] ,[BILL_PHONE] ,[BILL_ZIP] ,[BILL_CITY] ,[BILL_STATUS_FLG] ,[BILL_PROD_KEY] ,[BILL_ADDR_2] ,[BILL_ADDR_3] ,[CEDNG_COMPANY] ,[CEDNG_COMPANY_NAME] ,[CEDNG_COMPANY_CD] ,[CEDNG_NAIC] ,[CEDNG_PROD_KEY] ,[CEDNG_PROD_NBR] ,[CEDNG_TAX_ID] ,[CEDNG_CITY] ,[CEDNG_ADDR_3] ,[CEDNG_STATUS_FLG] ,[CEDNG_PARENT_KEY] ,[CEDNG_ADDR_2] ,[CEDNG_ADDR_1] ,[CEDNG_PHONE] ,[CEDNG_ZIP] ,[CEDING_COUNTRY] ,[CEDING_STATE] ,[TRTY_FAC] ,[TRTY_FAC_NAME] ,[TRTY_FAC_CD] ,[TIRS_UW_ASSM_CEDED] ,[TIRS_UW_ASSM_CEDED_NAME] ,[TIRS_UW_ASSM_CEDED_CD] ,[PRO_RATA_XOL] ,[PRO_RATA_XOL_NAME] ,[PRO_RATA_XOL_CD] ,[DFND_ACT_EXPOS] ,[DFND_ACT_EXPOS_NAME] ,[DFND_ACT_EXPOS_CD] ,[SCHDL_COMPANY] ,[SCHDL_COMPANY_NAME] ,[SCHDL_COMPANY_CD] ,[SCHDL_PARENT_KEY] ,[SCHDL_STATUS_FLG] ,[SCHDL_ZIP] ,[SCHDL_NAIC] ,[SCHDL_TAX_ID] ,[SCHDL_PROD_NBR] ,[SCHDL_ADDR_1] ,[SCHDL_PHONE] ,[SCHDL_PROD_KEY] ,[SCHDL_CITY] ,[SCHDL_ADDR_3] ,[SCHDL_ADDR_2] ,[TRROR_EXPOS] ,[TRROR_EXPOS_NAME] ,[TRROR_EXPOS_CD] ,[CLM_TPA_COMPANY] ,[CLM_TPA_COMPANY_NAME] ,[CLM_TPA_COMPANY_CD] ,[CLM_TPA_PROD_KEY] ,[CLM_TPA_NAIC] ,[CLM_TPA_PARENT_KEY] ,[CLM_TPA_CITY] ,[CLM_TPA_ADDR_2] ,[CLM_TPA_ZIP] ,[CLM_TPA_TAX_ID] ,[CLM_TPA_ADDR_3] ,[CLM_TPA_STATUS_FLG] ,[CLM_TPA_PROD_NBR] ,[CLM_TPA_PHONE] ,[CLM_TPA_ADDR_1] ,[RPT_OFF] ,[RPT_OFF_NAME] ,[RPT_OFF_CD] ,[Y2K_EXPOS] ,[Y2K_EXPOS_NAME] ,[Y2K_EXPOS_CD] ,[EXPOS] ,[EXPOS_NAME] ,[EXPOS_CD] ,[NBC_EXPOS] ,[NBC_EXPOS_NAME] ,[NBC_EXPOS_CD] ,[EXPOS_TERR] ,[EXPOS_TERR_NAME] ,[EXPOS_TERR_CD] ,[CUR_UW] ,[CUR_UW_NAME] ,[CUR_UW_CD] ,[ORIG_UW] ,[ORIG_UW_NAME] ,[ORIG_UW_CD] ,[CNTRCT_TYP] ,[CNTRCT_TYP_NAME] ,[CNTRCT_TYP_CD] ,[CNTRCT_STATUS] ,[CNTRCT_STATUS_NAME] ,[CNTRCT_STATUS_CD] ,[NEW_RENW] ,[NEW_RENW_NAME] ,[NEW_RENW_CD] ,[LYR] ,[LYR_NAME] ,[LYR_CD] ,[SIR] ,[SIR_NAME] ,[SIR_CD] ,[TIRS_UW_ALAE] ,[TIRS_UW_ALAE_NAME] ,[TIRS_UW_ALAE_CD] ,[RT_BASIS] ,[RT_BASIS_NAME] ,[RT_BASIS_CD] ,[SUNST_CLSE] ,[SUNST_CLSE_NAME] ,[SUNST_CLSE_CD] ,[LOSS_PRD] ,[LOSS_PRD_NAME] ,[LOSS_PRD_CD] ,[LOSS_BASIS] ,[LOSS_BASIS_NAME] ,[LOSS_BASIS_CD] ,[ATTACH_BASIS] ,[ATTACH_BASIS_NAME] ,[ATTACH_BASIS_CD] ,[PREM_ADJ_FREQ] ,[PREM_ADJ_FREQ_NAME] ,[PREM_ADJ_FREQ_CD] ,[TRTY_TYPE] ,[TRTY_TYPE_NAME] ,[TRTY_TYPE_CD] ,[RI_COV] ,[RI_COV_NAME] ,[RI_COV_CD] ,[BRKR_COMPANY] ,[BRKR_COMPANY_NAME] ,[BRKR_COMPANY_CD] ,[BRKR_PARENT_KEY] ,[BRKR_ADDR_1] ,[BRKR_STATUS_FLG] ,[BRKR_ADDR_3] ,[BROKER_NAIC] ,[BRKR_PHONE] ,[BRKR_CITY] ,[BRKR_PROD_KEY] ,[BRKR_TAX_ID] ,[BRKR_PROD_NBR] ,[BRKR_ZIP] ,[BRKR_ADDR_2] ,[BROKER_COUNTRY] ,[BROKER_STATE] ,[CONTRACT] ,[CONTRACT_NAME] ,[CONTRACT_NBR] ,[FRNCHS_EST_AMT] ,[WRRNT_RSK_PRG] ,[STOP_PYMNT_FLG] ,[STOP_PYMNT_TXT] ,[STOP_PYMNT_DT] ,[WRRNT_INDSTR_LOSS] ,[LC_LOSS_RATIO_BGN_PCT] ,[CANCELED_DT] ,[OCC_LMT_AMT] ,[OCC_LMT_PCT] ,[LC_LOSS_RATIO_END_PCT] ,[LC_EXCSS_RT_BGN_PCT] ,[LC_EXCSS_RT_END_PCT] ,[PROFIT_COMM_ADJ_FNL_DT] ,[PROFIT_COMM_ADJ_FREQ] ,[MGMT_EXP_AFTR] ,[MGMT_BASE] ,[OCC_LMT_PCT_PREM] ,[ANN_AGG_DED_LMT_PCT_PREM] ,[ANN_AGG_DED_AMT_CENT_PCT] ,[INDXN_CLSE_TYPE] ,[PROFIT_COMM_TYP] ,[COMM_PCT] ,[PROFIT_COMM_ADJ_FRST_DT] ,[OCC_LMT_AWAC_AMT] ,[ANN_AGG_DED_LMT_DESC] ,[ANN_AGG_DED_AWAC_AMT] ,[ANN_AGG_DED_LMT_AMT] ,[INDXN_CLSE_MRGN] ,[INDXN_CLSE_INDX_NM] ,[INDXN_CLSE_CURR] ,[CUR_LR_CAP_LMT_PCT] ,[CUR_LR_CAP_LMT_PCT_PREM] ,[CUR_LR_AMT_CENT_PCT] ,[CANCELED_BY] ,[CANCELED_RSN] ,[ACTIVE_DT] ,[REACTIVE_DT] ,[TERM_CONTNS] ,[CANCELBLE_DAYS] ,[CANCELBLE_FREQ] ,[ANN_AGG_DED_LMT_PCT] ,[PNOC_BY] ,[AGG_LMT_DESC] ,[GRP_NAME] ,[CUR_LR_CAP_LMT_DESC] ,[CUR_LR_CAP_LMT_AMT] ,[AGG_LMT_PCT_PREM] ,[OCC_LMT_DESC] ,[AGG_LMT_AMT] ,[AGG_LMT_PCT] ,[AGG_LMT_AWAC_AMT] ,[SOB_RETRO_FAC_PCT] ,[SOB_TRTY_PCT] ,[SOB_DIRECT_PRM_PCT] ,[SOB_TOTAL_PCT] ,[AWAC_LND_REFR] ,[PSAC_NBR] ,[LIRMA_BUS] ,[AUTHRZD_LN_PCT] ,[EST_SGND_LN_PCT] ,[ACTL_SGND_LN] ,[ASSTD_TRTY_NBR] ,[US_COAST] ,[CLMS_PROCSS_CLM_DEPT] ,[INCL_WORKERS_COMP] ,[ACTL_REV] ,[OCC_LMT_AMT_CENT_PCT] ,[INRNG_RI] ,[AUTO_CALC_UNERND_PREM] ,[ASSM_LIAB_CUT] ,[REV_QUAL_CNTRL] ,[ACCMD_BUS] ,[UNUSL_LOSS_LMTNS] ,[AWAC_LEAD] ,[SOB_RETRO_PCT] ,[UNDERWRITING_YEAR] ,[TIRS_UW_VER_NBR] ,[RENEW_SUBMSS] ,[CRTD] ,[LAST_UPDT] ,[CUR_LR_AWAC_AMT] ,[FRNCHS_MIN_AMT] ,[FRNCHS_MAX_AMT] ,[AGG_LMT_AMT_CENT_PCT] ,[LC_CDNG_CMP_TKBK_BEG] ,[LP_LOSS_RATIO_BEG_PCT] ,[LP_LOSS_RATIO_END] ,[LLOYDS_BOX] ,[SGND_LN_SLIP_ORD_PCT] ,[SLIP_ORDR_PCT] ,[DWNGRD_CLSE] ,[RTNG_AGNCY_TRIG] ,[TWO_WAY_TRIG] ,[THRSH] ,[TIME_PRD] ,[CDNG_COMPANY_REF] ,[CDNG_COMPANY_CONT] ,[BRKR_REF] ,[BRKR_CONT] ,[BILL_COMPANY_REF] ,[BILL_COMPANY_CONT] ,[INCEPT_DT] ,[EFF_DT] ,[EXP_DT] ,[LP_CDNG_CMP_TKBK_BEG_PCT] ,[XPL_DESC] ,[XPL_OCC_LMT] ,[XPL_PCT] ,[XPL_ANN_AGG] ,[ECO_DESC] ,[ECO_OCC_LMT] ,[ECO_PCT] ,[ECO_ANN_AGG] ,[INDXN_CLSE_INDX] ,[INDXN_CLSE_DT] ,[TERMS_TRD_DT] ,[LAST_UW_AUDIT_DT] ,[MULTI_YR_FROM] ,[MULTI_YR_TO] ,[LMT_CURR_CD] ,[LMT_CURR_NAME] ,[PLCY_SRC] ,[CONTRACT_REFERENCE] ,[FINANCIAL_LOB] ,[SunBranchCode], [LMT_EXCHANGE_RATE] ,[CNTRCT_SEC] ,[SECTION_STATUS] ,[SECTION_REFERENCE] ,[DEPT] ,[DEPT_NAME] ,[DEPT_CD] ,[BRCH_GRP_PARENT] ,[BRKRGRP_PARENT] ,[ActuarialLob],premiumICP ,lossICP  ,T9_CODE,   InsurerCode,SIF_OIF,lloydsflag, [TRTY_LMT_AMT] ,[RTN_AMT],[AWAC_LMT_AMT],[ACCM_LMT],[LMT_CURR] ,[insurername],[sourceinsurercode] 
		FROM EDW_PREPROD..MAP_CONTRACT_EDW_TOPSIDE
		EXCEPT
		SELECT [BE_ID] ,[START_DATE] ,[END_DATE] ,[SUB_DEPT] ,[SUB_DEPT_NAME] ,[SUB_DEPT_CD] ,[BRKR_PARENT_COMP] ,[BRKR_PARENT_CD] ,[BRKR_PARENT_COMP_NAME] ,[DIV] ,[DIV_NAME] ,[DIV_CD] ,[ACCML_RSK] ,[ACCML_RSK_NAME] ,[ACCML_RSK_CD] ,[LAST_UPDT_USER] ,[LAST_UPDT_USER_NAME] ,[LAST_UPDT_USER_CD] ,[VAT] ,[VAT_NAME] ,[VAT_CD] ,[CNTRCT_PRTY] ,[CNTRCT_PRTY_NAME] ,[CNTRCT_PRTY_CD] ,[COMPANY_DOMICILE] ,[COMPANY_DOMICILE_NAME] ,[CTRY_CD] ,[MGA_COMPANY] ,[MGA_COMPANY_NAME] ,[MGA_COMPANY_CD] ,[MGA_PROD_KEY] ,[MGA_ADDR_2] ,[MGA_TAX_ID] ,[MGA_CITY] ,[MGA_ADDR_3] ,[MGA_NAIC] ,[MGA_ADDR_1] ,[MGA_ZIP] ,[MGA_PHONE] ,[MGA_STATUS_FLG] ,[MGA_PROD_NBR] ,[MGA_PARENT_KEY] ,[BILL_COMPANY] ,[BILL_COMPANY_NAME] ,[BILL_COMPANY_CD] ,[BILL_ADDR_1] ,[BILL_PARENT_KEY] ,[BILL_PROD_NBR] ,[BILL_NAIC] ,[BILL_TAX_ID] ,[BILL_PHONE] ,[BILL_ZIP] ,[BILL_CITY] ,[BILL_STATUS_FLG] ,[BILL_PROD_KEY] ,[BILL_ADDR_2] ,[BILL_ADDR_3] ,[CEDNG_COMPANY] ,[CEDNG_COMPANY_NAME] ,[CEDNG_COMPANY_CD] ,[CEDNG_NAIC] ,[CEDNG_PROD_KEY] ,[CEDNG_PROD_NBR] ,[CEDNG_TAX_ID] ,[CEDNG_CITY] ,[CEDNG_ADDR_3] ,[CEDNG_STATUS_FLG] ,[CEDNG_PARENT_KEY] ,[CEDNG_ADDR_2] ,[CEDNG_ADDR_1] ,[CEDNG_PHONE] ,[CEDNG_ZIP] ,[CEDING_COUNTRY] ,[CEDING_STATE] ,[TRTY_FAC] ,[TRTY_FAC_NAME] ,[TRTY_FAC_CD] ,[TIRS_UW_ASSM_CEDED] ,[TIRS_UW_ASSM_CEDED_NAME] ,[TIRS_UW_ASSM_CEDED_CD] ,[PRO_RATA_XOL] ,[PRO_RATA_XOL_NAME] ,[PRO_RATA_XOL_CD] ,[DFND_ACT_EXPOS] ,[DFND_ACT_EXPOS_NAME] ,[DFND_ACT_EXPOS_CD] ,[SCHDL_COMPANY] ,[SCHDL_COMPANY_NAME] ,[SCHDL_COMPANY_CD] ,[SCHDL_PARENT_KEY] ,[SCHDL_STATUS_FLG] ,[SCHDL_ZIP] ,[SCHDL_NAIC] ,[SCHDL_TAX_ID] ,[SCHDL_PROD_NBR] ,[SCHDL_ADDR_1] ,[SCHDL_PHONE] ,[SCHDL_PROD_KEY] ,[SCHDL_CITY] ,[SCHDL_ADDR_3] ,[SCHDL_ADDR_2] ,[TRROR_EXPOS] ,[TRROR_EXPOS_NAME] ,[TRROR_EXPOS_CD] ,[CLM_TPA_COMPANY] ,[CLM_TPA_COMPANY_NAME] ,[CLM_TPA_COMPANY_CD] ,[CLM_TPA_PROD_KEY] ,[CLM_TPA_NAIC] ,[CLM_TPA_PARENT_KEY] ,[CLM_TPA_CITY] ,[CLM_TPA_ADDR_2] ,[CLM_TPA_ZIP] ,[CLM_TPA_TAX_ID] ,[CLM_TPA_ADDR_3] ,[CLM_TPA_STATUS_FLG] ,[CLM_TPA_PROD_NBR] ,[CLM_TPA_PHONE] ,[CLM_TPA_ADDR_1] ,[RPT_OFF] ,[RPT_OFF_NAME] ,[RPT_OFF_CD] ,[Y2K_EXPOS] ,[Y2K_EXPOS_NAME] ,[Y2K_EXPOS_CD] ,[EXPOS] ,[EXPOS_NAME] ,[EXPOS_CD] ,[NBC_EXPOS] ,[NBC_EXPOS_NAME] ,[NBC_EXPOS_CD] ,[EXPOS_TERR] ,[EXPOS_TERR_NAME] ,[EXPOS_TERR_CD] ,[CUR_UW] ,[CUR_UW_NAME] ,[CUR_UW_CD] ,[ORIG_UW] ,[ORIG_UW_NAME] ,[ORIG_UW_CD] ,[CNTRCT_TYP] ,[CNTRCT_TYP_NAME] ,[CNTRCT_TYP_CD] ,[CNTRCT_STATUS] ,[CNTRCT_STATUS_NAME] ,[CNTRCT_STATUS_CD] ,[NEW_RENW] ,[NEW_RENW_NAME] ,[NEW_RENW_CD] ,[LYR] ,[LYR_NAME] ,[LYR_CD] ,[SIR] ,[SIR_NAME] ,[SIR_CD] ,[TIRS_UW_ALAE] ,[TIRS_UW_ALAE_NAME] ,[TIRS_UW_ALAE_CD] ,[RT_BASIS] ,[RT_BASIS_NAME] ,[RT_BASIS_CD] ,[SUNST_CLSE] ,[SUNST_CLSE_NAME] ,[SUNST_CLSE_CD] ,[LOSS_PRD] ,[LOSS_PRD_NAME] ,[LOSS_PRD_CD] ,[LOSS_BASIS] ,[LOSS_BASIS_NAME] ,[LOSS_BASIS_CD] ,[ATTACH_BASIS] ,[ATTACH_BASIS_NAME] ,[ATTACH_BASIS_CD] ,[PREM_ADJ_FREQ] ,[PREM_ADJ_FREQ_NAME] ,[PREM_ADJ_FREQ_CD] ,[TRTY_TYPE] ,[TRTY_TYPE_NAME] ,[TRTY_TYPE_CD] ,[RI_COV] ,[RI_COV_NAME] ,[RI_COV_CD] ,[BRKR_COMPANY] ,[BRKR_COMPANY_NAME] ,[BRKR_COMPANY_CD] ,[BRKR_PARENT_KEY] ,[BRKR_ADDR_1] ,[BRKR_STATUS_FLG] ,[BRKR_ADDR_3] ,[BROKER_NAIC] ,[BRKR_PHONE] ,[BRKR_CITY] ,[BRKR_PROD_KEY] ,[BRKR_TAX_ID] ,[BRKR_PROD_NBR] ,[BRKR_ZIP] ,[BRKR_ADDR_2] ,[BROKER_COUNTRY] ,[BROKER_STATE] ,[CONTRACT] ,[CONTRACT_NAME] ,[CONTRACT_NBR] ,[FRNCHS_EST_AMT] ,[WRRNT_RSK_PRG] ,[STOP_PYMNT_FLG] ,[STOP_PYMNT_TXT] ,[STOP_PYMNT_DT] ,[WRRNT_INDSTR_LOSS] ,[LC_LOSS_RATIO_BGN_PCT] ,[CANCELED_DT] ,[OCC_LMT_AMT] ,[OCC_LMT_PCT] ,[LC_LOSS_RATIO_END_PCT] ,[LC_EXCSS_RT_BGN_PCT] ,[LC_EXCSS_RT_END_PCT] ,[PROFIT_COMM_ADJ_FNL_DT] ,[PROFIT_COMM_ADJ_FREQ] ,[MGMT_EXP_AFTR] ,[MGMT_BASE] ,[OCC_LMT_PCT_PREM] ,[ANN_AGG_DED_LMT_PCT_PREM] ,[ANN_AGG_DED_AMT_CENT_PCT] ,[INDXN_CLSE_TYPE] ,[PROFIT_COMM_TYP] ,[COMM_PCT] ,[PROFIT_COMM_ADJ_FRST_DT] ,[OCC_LMT_AWAC_AMT] ,[ANN_AGG_DED_LMT_DESC] ,[ANN_AGG_DED_AWAC_AMT] ,[ANN_AGG_DED_LMT_AMT] ,[INDXN_CLSE_MRGN] ,[INDXN_CLSE_INDX_NM] ,[INDXN_CLSE_CURR] ,[CUR_LR_CAP_LMT_PCT] ,[CUR_LR_CAP_LMT_PCT_PREM] ,[CUR_LR_AMT_CENT_PCT] ,[CANCELED_BY] ,[CANCELED_RSN] ,[ACTIVE_DT] ,[REACTIVE_DT] ,[TERM_CONTNS] ,[CANCELBLE_DAYS] ,[CANCELBLE_FREQ] ,[ANN_AGG_DED_LMT_PCT] ,[PNOC_BY] ,[AGG_LMT_DESC] ,[GRP_NAME] ,[CUR_LR_CAP_LMT_DESC] ,[CUR_LR_CAP_LMT_AMT] ,[AGG_LMT_PCT_PREM] ,[OCC_LMT_DESC] ,[AGG_LMT_AMT] ,[AGG_LMT_PCT] ,[AGG_LMT_AWAC_AMT] ,[SOB_RETRO_FAC_PCT] ,[SOB_TRTY_PCT] ,[SOB_DIRECT_PRM_PCT] ,[SOB_TOTAL_PCT] ,[AWAC_LND_REFR] ,[PSAC_NBR] ,[LIRMA_BUS] ,[AUTHRZD_LN_PCT] ,[EST_SGND_LN_PCT] ,[ACTL_SGND_LN] ,[ASSTD_TRTY_NBR] ,[US_COAST] ,[CLMS_PROCSS_CLM_DEPT] ,[INCL_WORKERS_COMP] ,[ACTL_REV] ,[OCC_LMT_AMT_CENT_PCT] ,[INRNG_RI] ,[AUTO_CALC_UNERND_PREM] ,[ASSM_LIAB_CUT] ,[REV_QUAL_CNTRL] ,[ACCMD_BUS] ,[UNUSL_LOSS_LMTNS] ,[AWAC_LEAD] ,[SOB_RETRO_PCT] ,[UNDERWRITING_YEAR] ,[TIRS_UW_VER_NBR] ,[RENEW_SUBMSS] ,[CRTD] ,[LAST_UPDT] ,[CUR_LR_AWAC_AMT] ,[FRNCHS_MIN_AMT] ,[FRNCHS_MAX_AMT] ,[AGG_LMT_AMT_CENT_PCT] ,[LC_CDNG_CMP_TKBK_BEG] ,[LP_LOSS_RATIO_BEG_PCT] ,[LP_LOSS_RATIO_END] ,[LLOYDS_BOX] ,[SGND_LN_SLIP_ORD_PCT] ,[SLIP_ORDR_PCT] ,[DWNGRD_CLSE] ,[RTNG_AGNCY_TRIG] ,[TWO_WAY_TRIG] ,[THRSH] ,[TIME_PRD] ,[CDNG_COMPANY_REF] ,[CDNG_COMPANY_CONT] ,[BRKR_REF] ,[BRKR_CONT] ,[BILL_COMPANY_REF] ,[BILL_COMPANY_CONT] ,[INCEPT_DT] ,[EFF_DT] ,[EXP_DT] ,[LP_CDNG_CMP_TKBK_BEG_PCT] ,[XPL_DESC] ,[XPL_OCC_LMT] ,[XPL_PCT] ,[XPL_ANN_AGG] ,[ECO_DESC] ,[ECO_OCC_LMT] ,[ECO_PCT] ,[ECO_ANN_AGG] ,[INDXN_CLSE_INDX] ,[INDXN_CLSE_DT] ,[TERMS_TRD_DT] ,[LAST_UW_AUDIT_DT] ,[MULTI_YR_FROM] ,[MULTI_YR_TO] ,[LMT_CURR_CD] ,[LMT_CURR_NAME] ,[PLCY_SRC] ,[CONTRACT_REFERENCE] ,[FINANCIAL_LOB] ,[SunBranchCode], [LMT_EXCHANGE_RATE] ,[CNTRCT_SEC] ,[SECTION_STATUS] ,[SECTION_REFERENCE] ,[DEPT] ,[DEPT_NAME] ,[DEPT_CD] ,[BRCH_GRP_PARENT] ,[BRKRGRP_PARENT] ,[ActuarialLob],premiumICP ,lossICP  ,T9_CODE,   InsurerCode,SIF_OIF,lloydsflag, [TRTY_LMT_AMT] ,[RTN_AMT],[AWAC_LMT_AMT],[ACCM_LMT],[LMT_CURR] ,[insurername],[sourceinsurercode] 
		FROM EDW_PREPROD..MAP_CONTRACT_EDW
		
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
	   COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

