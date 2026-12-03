-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_MonthlyIBNRCalculation_RI_4



/* Fixed copy of main/sp_IBNR_MonthlyIBNRCalculation_RI procedure to address duplicates issue (ERPTIRS-432).
   This version should be tested and merged after validation. */
CREATE  PROC [dbo].[sp_IBNR_MonthlyIBNRCalculation_RI_4]
	@Period VARCHAR(10)
AS 
BEGIN

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_MonthlyIBNRCalculation_RI 
	**
	**		Date:		Author:						Description:
	**		----------	------------				------------------------------
	**		10/11/2013	Gray Eastaugh/Max Gluzman	Initial version
    **		2018-10-22	Maxwell Hill                Exclude FIRV
	**		2018-11-19	Maxwell Hill				US 2018 Zero ICP
	**		2019-02-05	Maxwell Hill				Import FIRV IBNR from TIRS
	**      2020-05-28  Sekhar Mandava		        Fix the FIV IBNR Duplicats for Tirs Adj
	**      2020-11-11 Sekhar Mandava	            update CEDED IBNR for FWW flip the sign of gross and Get the Ceded contract .
	**		2024-05-10	Ben Renshaw					Added InceptionFrom and InceptionTo to the dbo.solvency_II_regulatory_etl table to allow Solvency II mapping by inception date
	**      2025-10-06  ERPTIRS-432                 Fix the FIRV duplicates
	******************************************************************************/

	--DECLARE @PERIOD  VARCHAR(10)='2016003'
	--DECLARE @Reg_Date_Prior_YearEnd SMALLDATETIME = CAST(LEFT(@Period,4) -1  as VARCHAR(4)) + '-12-01' -- Prior year end period for YTD calculation
	DECLARE @Reg_Date SMALLDATETIME=CAST(LEFT(@Period,4) as VARCHAR(4)) + '-' +  CAST(RIGHT(@Period,2) as VARCHAR(2)) + '-01'
	DECLARE @Reg_Date_Year_Start SMALLDATETIME = CAST(LEFT(@Period,4) as VARCHAR(4)) + '-01-01' ;



	--SELECT DISTINCT 
	--	--CAST(ISNULL(M.ActuarialLob,'Uncoded') as VARCHAR(100))  as ActuarialLob,
	--	--CAST(ISNULL(M.InsurerCode,'-9999') as VARCHAR(25))  as InsurerCode,
	--	--CAST(ISNULL(M.SunBranchCode,'-9999') as VARCHAR(25)) as SunBranchCode,
	--	--CAST(ISNULL(RPT_OFF_NAME,'Uncoded') as VARCHAR(100)) COLLATE database_default as ReportingOffice, 
	--	--CAST(ISNULL(Financial_LOB,'-9999') as VARCHAR(25)) COLLATE database_default as Sun_T2_Code,
	--	CAST(ISNULL(CONTRACT_NBR,'-9999') as VARCHAR(50)) COLLATE database_default as CONTRACT_NBR,
	----	PremiumICP ,
	--	--LossICP 
	--	--CAST(ISNULL(SIF_OIF,'Uncoded') as VARCHAR(20))  COLLATE database_default as OnShoreFlag,
	--	--CAST(ISNULL(T9_Code,'-9999') as VARCHAR(20)) COLLATE database_default as T9_PropCasualtyFlag ,
	--	--ISNULL(LloydsFlag,0) As LloydsFlag
	--INTO -- drop table
	--	#mapping  
	--FROM 
	--	EDW_PREPROD.dbo.MAP_CONTRACT_EDW M
	--WHERE 
	--	DIV_NAME <>'Not classified at this level'  AND
	--	CNTRCT_SEC<>'$NOID';


	 SELECT 
		RSU.ActuarialLob, 
		RSU.TIRS_ORIG_CURR_CD,
		RSU.InsurerCode,
		RSU.SunBranchCode,
		RSU.Sun_T2_Code,
		RSU.reg_date,
		RSU.AccidentYear,
		RSU.YearOfAccount,
		RSU.ICP,
		RSU.Aslob,
		RSU.OnshoreFlag,
		RSU.T9_PropCasualtyFlag,
		RSU.ReportingOffice,
		RSU.ContractNumber,
		RSU.LloydsFlag,
		RSU.PolicySource,
		RSU.sol2Key,
		RSU.catcode,
		RSU.MBU,RSU.GD1,RSU.L01,RSU.L02,RSU.L03,RSU.L04,RSU.L05,RSU.L06,RSU.l07,RSU.l08,RSU.l09,RSU.L10,
		RSU.RPTCURR1_CD,RSU.RPTCURR2_CD,
		SUM(WrittenPremUSD) as WrittenPremUSD,
		SUM(WrittenCededPremUSD) as WrittenCededPremUSD,
		SUM(UeprUSD) as UeprUSD,
		SUM(UeprCededUSD) as UeprCededUSD,
		SUM(EarnedPremUSD) as EarnedPremUSD,
		SUM(EarnedCededPremUSD) as EarnedCededPremUSD,

		SUM(WrittenPremOrig) as WrittenPremOrig,
		SUM(WrittenCededPremOrig) as WrittenCededPremOrig,
		SUM(UeprOrig) as UeprOrig,
		SUM(UeprCededOrig) as UeprCededOrig,
		SUM(EarnedPremOrig) as EarnedPremOrig,
		SUM(EarnedCededPremOrig) as EarnedCededPremOrig,

		SUM(NoClaimRebatePremCreditOrig) as NoClaimRebatePremCreditOrig,
		SUM(NoClaimRebatePremCreditUSD) as NoClaimRebatePremCreditUSD

	INTO 
		#tmpEarnedPremYTD
	FROM
		(
		/*
		For US companies 2018 and post, we need to apply 0% ICP for premium but not for earnings
		Rather than break the grain of rs_tirs_underwriting and separate out premium and earnings we can load each individually.
		Fixing rs_tirs_underwriting is a whole project unto itself to be tackled ASAP
		*/
		SELECT
			RSU.ActuarialLob, 
			RSU.TIRS_ORIG_CURR_CD,
			RSU.InsurerCode,
			RSU.t7_Code as SunBranchCode,
			isnull(RSU.FINANCIAL_LOB,'Uncoded') as Sun_T2_Code,
			CASE WHEN RSU.[RPT_OFC_NM] = 'FIRV' THEN @Reg_Date ELSE ISNULL(rsu.topside_reg_date, RSU.reg_date) END AS reg_date,
		    YEAR(ISNULL(rsu.topside_reg_date, RSU.reg_date))   AS AccidentYear,
			RSU.UNDERWRITING_YEAR as YearOfAccount,
			CASE WHEN Year(RSU.reg_date) >=2018 AND RSU.RPT_OFC_NM IN ('Miami','Miami Lloyds Coverholder','NY Fac','NY Treaty') THEN CONVERT(NUMERIC(18,4), 0) 
			WHEN Year(RSU.UNDERWRITING_YEAR) >=2025 AND RSU.RPT_OFC_NM IN ('Swiss Operating Co.') AND RSU.MBU= 'SWC' AND RSU.L01= 'SOC' AND RSU.L03 <> 'RPR0203' THEN CONVERT(NUMERIC(18,4), 0)
			ELSE ISNULL(ICP.LossICP, 0.0) END as ICP,
				CAST(RSU.aslob as VARCHAR(10)) COLLATE database_default as Aslob,
			isnull(RSU.T8_Code,'Uncoded') as OnshoreFlag,
			RSU.T9_CODE as  T9_PropCasualtyFlag,
			RSU.RPT_OFC_NM AS ReportingOffice ,
			RSU.CONTRACT_NBR as ContractNumber,
			IIF(RSU.InsurerCode IN ('LSL','LSS'),1,0) AS LloydsFlag,
			RSU.Source as PolicySource,
			RSU.solvency_II_regulatory_key as sol2Key,
			'' AS catcode,
			RSU.MBU,RSU.GD1,RSU.L01,RSU.L02,RSU.L03
			,CAST(YEAR(ISNULL(RSU.topside_reg_date,  RSU.reg_Date ) )AS varchar(10)) COLLATE DATABASE_DEFAULT AS L04
		
			,RSU.L05,RSU.L06,RSU.l07,RSU.l08,RSU.l09,RSU.L10,RSU.RPTCURR1_CD,RSU.RPTCURR2_CD,
            	CASE WHEN RSU.[RPT_OFC_NM] = 'FIRV' THEN ISNULL(Summable_WRTN_PREM_ALL_DOC_TYPES_USD,0) -  ISNULL(Summable_WRTN_PREM_Reinstatement_Premium_USD,0)

			ELSE CASE WHEN RSU.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(Summable_WRTN_PREM_ALL_DOC_TYPES_USD,0) -  ISNULL(Summable_WRTN_PREM_Reinstatement_Premium_USD,0) ELSE 0 END END as WrittenPremUSD,
			CASE WHEN RSU.[RPT_OFC_NM] = 'FIRV' THEN ISNULL(SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD,0) - ISNULL(Summable_CEDED_WRTN_PREM_Reinstatement_Premium_USD,0)
			 ELSE CASE WHEN RSU.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD,0) - ISNULL(Summable_CEDED_WRTN_PREM_Reinstatement_Premium_USD,0) ELSE 0 END  END AS WrittenCededPremUSD,
			CONVERT(NUMERIC(18,4), 0) as UeprUSD,
			CONVERT(NUMERIC(18,4), 0) as UeprCededUSD,
			CONVERT(NUMERIC(18,4), 0) as EarnedPremUSD,
			CONVERT(NUMERIC(18,4), 0) as EarnedCededPremUSD,
			CASE WHEN RSU.[RPT_OFC_NM] = 'FIRV' THEN 
			  ISNULL(Summable_WRTN_PREM_ALL_DOC_TYPES,0) -  ISNULL(Summable_WRTN_PREM_Reinstatement_Premium,0)
			  ELSE 
			   CASE WHEN RSU.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(Summable_WRTN_PREM_ALL_DOC_TYPES,0) -  ISNULL(Summable_WRTN_PREM_Reinstatement_Premium,0) ELSE 0 END END as WrittenPremOrig,
		    CASE WHEN RSU.[RPT_OFC_NM] = 'FIRV' THEN 
			      ISNULL(SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES,0) -  ISNULL(Summable_CEDED_WRTN_PREM_Reinstatement_Premium,0)
			  ELSE 
			    CASE WHEN RSU.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES,0) -  ISNULL(Summable_CEDED_WRTN_PREM_Reinstatement_Premium,0) ELSE 0 END END as WrittenCededPremOrig,
			CONVERT(NUMERIC(18,4), 0) as UeprOrig,
			CONVERT(NUMERIC(18,4), 0) as UeprCededOrig,
			CONVERT(NUMERIC(18,4), 0) as EarnedPremOrig,
			CONVERT(NUMERIC(18,4), 0) as EarnedCededPremOrig,
				CASE WHEN RSU.[RPT_OFC_NM] = 'FIRV' THEN 
				      ISNULL(CAST(SUMMABLE_NO_CLM_RBT as FLOAT),0)
                 ELSE 
			        CASE WHEN RSU.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(CAST(SUMMABLE_NO_CLM_RBT as FLOAT),0) ELSE 0 END END  as NoClaimRebatePremCreditOrig,
                CASE WHEN RSU.[RPT_OFC_NM] = 'FIRV' THEN 
				 ISNULL(CAST(SUMMABLE_NO_CLM_RBT_USD as FLOAT),0)

			 ELSE CASE WHEN RSU.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(CAST(SUMMABLE_NO_CLM_RBT_USD as FLOAT),0) ELSE 0 END END as NoClaimRebatePremCreditUSD
		FROM	EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING RSU 
		LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON RSU.RPT_OFC_NM=L.rpt_ofc_nm AND RSU.Source='TIRS'
		OUTER APPLY EDW_PREPROD..GET_TIRS_ICP (IIF(RSU.source='openbox','AWAL',L.insurercode),RSU.RPT_OFC_NM,RSU.UNDERWRITING_YEAR, RSU.ICP_CEDED_FLG) ICP	
		WHERE
		 RSU.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date
	    OR (RSU.[RPT_OFC_NM] = 'FIRV'	AND reg_date <= @Reg_Date)--include all FIRV contracts even if nothing in year

		UNION ALL

		SELECT
			RSU.ActuarialLob, 
			RSU.TIRS_ORIG_CURR_CD,
			RSU.InsurerCode,
			RSU.t7_Code as SunBranchCode,
			isnull(RSU.FINANCIAL_LOB,'Uncoded') as Sun_T2_Code,
			CASE WHEN RSU.[RPT_OFC_NM] = 'FIRV' THEN @Reg_Date ELSE ISNULL(rsu.topside_reg_date, RSU.reg_date) END  AS reg_date,
		    YEAR(ISNULL(rsu.topside_reg_date, RSU.reg_date))   AS AccidentYear,
			RSU.UNDERWRITING_YEAR as YearOfAccount,
			CASE WHEN Year(RSU.UNDERWRITING_YEAR) >=2025 AND RSU.RPT_OFC_NM IN ('Swiss Operating Co.') AND RSU.MBU= 'SWC' AND RSU.L01= 'SOC' AND RSU.L03 <> 'RPR0203' THEN CONVERT(NUMERIC(18,4), 0)
				ELSE ISNULL(ICP.LossICP, 0.0) END as ICP,
			CAST(RSU.aslob as VARCHAR(10)) COLLATE database_default as Aslob,
			isnull(RSU.T8_Code,'Uncoded') as OnshoreFlag,
			RSU.T9_CODE as  T9_PropCasualtyFlag,
			RSU.RPT_OFC_NM AS ReportingOffice ,
			RSU.CONTRACT_NBR as ContractNumber,
			IIF(RSU.InsurerCode IN ('LSL','LSS'),1,0) AS LloydsFlag,
			RSU.Source as PolicySource,
			RSU.solvency_II_regulatory_key as sol2Key,
			'' AS catcode,
			RSU.MBU,RSU.GD1,RSU.L01,RSU.L02,RSU.L03
			,CAST(YEAR(ISNULL(RSU.topside_reg_date,  RSU.reg_Date ) )AS varchar(10)) COLLATE DATABASE_DEFAULT AS L04
		
			,RSU.L05,RSU.L06,RSU.l07,RSU.l08,RSU.l09,RSU.L10,RSU.RPTCURR1_CD,RSU.RPTCURR2_CD,
			CONVERT(NUMERIC(18,4), 0) as WrittenPremUSD,
			CONVERT(NUMERIC(18,4), 0) as WrittenCededPremUSD,
			CASE WHEN RSU.[RPT_OFC_NM] = 'FIRV' THEN   ISNULL(SUMMABLE_UEPR_USD,0)
			  ELSE CASE WHEN RSU.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_UEPR_USD,0) ELSE 0 END END as UeprUSD,
			  CASE WHEN RSU.[RPT_OFC_NM] = 'FIRV' THEN  ISNULL(SUMMABLE_CEDED_UEPR_USD,0) 
			  ELSE CASE WHEN RSU.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_CEDED_UEPR_USD,0) ELSE 0 END END  AS UeprCededUSD,
			  CASE WHEN RSU.[RPT_OFC_NM] = 'FIRV' THEN ISNULL(CAST(Summable_WRTN_PREM_ALL_DOC_TYPES_USD as FLOAT),0) -  ISNULL(CAST(Summable_WRTN_PREM_Reinstatement_Premium_USD as FLOAT),0) - ISNULL(CAST(SUMMABLE_UEPR_USD as FLOAT),0) - ISNULL(CAST(RSU.SUMMABLE_NO_CLM_RBT_USD as FLOAT),0)
			    ELSE CASE WHEN RSU.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(CAST(Summable_WRTN_PREM_ALL_DOC_TYPES_USD as FLOAT),0) -  ISNULL(CAST(Summable_WRTN_PREM_Reinstatement_Premium_USD as FLOAT),0) - ISNULL(CAST(SUMMABLE_UEPR_USD as FLOAT),0) - ISNULL(CAST(RSU.SUMMABLE_NO_CLM_RBT_USD as FLOAT),0) ELSE 0 END END as EarnedPremUSD,
				CASE WHEN RSU.[RPT_OFC_NM] = 'FIRV' then ISNULL(SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD,0)          -  ISNULL(Summable_CEDED_WRTN_PREM_Reinstatement_Premium_USD,0)          - ISNULL(SUMMABLE_CEDED_UEPR_USD,0)          - ISNULL(RSU.SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD,0) 
			      ELSE CASE WHEN RSU.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD,0)          -  ISNULL(Summable_CEDED_WRTN_PREM_Reinstatement_Premium_USD,0)          - ISNULL(SUMMABLE_CEDED_UEPR_USD,0)          - ISNULL(RSU.SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD,0) ELSE 0 END end as EarnedCededPremUSD,

			CONVERT(NUMERIC(18,4), 0) as WrittenPremOrig,
			CONVERT(NUMERIC(18,4), 0) as WrittenCededPremOrig,
				CASE WHEN RSU.[RPT_OFC_NM] = 'FIRV' THEN  ISNULL(SUMMABLE_UEPR,0) 
			   ELSE  CASE WHEN RSU.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_UEPR,0) ELSE 0 END END as UeprOrig,
			   	CASE WHEN RSU.[RPT_OFC_NM] = 'FIRV' THEN  ISNULL(SUMMABLE_CEDED_UEPR,0)
			     ELSE    CASE WHEN RSU.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_CEDED_UEPR,0) ELSE 0 END END as UeprCededOrig,
               	CASE WHEN RSU.[RPT_OFC_NM] = 'FIRV' THEN  ISNULL(CAST(Summable_WRTN_PREM_ALL_DOC_TYPES as FLOAT),0) -  ISNULL(CAST(Summable_WRTN_PREM_Reinstatement_Premium as FLOAT),0) - ISNULL(CAST(SUMMABLE_UEPR as FLOAT),0) -  ISNULL(CAST(SUMMABLE_NO_CLM_RBT as FLOAT),0)
		        	ELSE  CASE WHEN RSU.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(CAST(Summable_WRTN_PREM_ALL_DOC_TYPES as FLOAT),0) -  ISNULL(CAST(Summable_WRTN_PREM_Reinstatement_Premium as FLOAT),0) - ISNULL(CAST(SUMMABLE_UEPR as FLOAT),0) -  ISNULL(CAST(SUMMABLE_NO_CLM_RBT as FLOAT),0) ELSE 0 END END as EarnedPremOrig,
			CASE WHEN RSU.[RPT_OFC_NM] = 'FIRV' THEN ISNULL(SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES,0) -  ISNULL(Summable_CEDED_WRTN_PREM_Reinstatement_Premium,0)  - ISNULL(SUMMABLE_CEDED_UEPR,0)- ISNULL(summable_CEDED_NO_CLM_RBT,0)
			 ELSE CASE WHEN RSU.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES,0) -  ISNULL(Summable_CEDED_WRTN_PREM_Reinstatement_Premium,0)  - ISNULL(SUMMABLE_CEDED_UEPR,0)- ISNULL(summable_CEDED_NO_CLM_RBT,0) ELSE 0 END END AS EarnedCededPremOrig,

			CONVERT(NUMERIC(18,4), 0) as NoClaimRebatePremCreditOrig,
			CONVERT(NUMERIC(18,4), 0) as NoClaimRebatePremCreditUSD
		FROM	EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING RSU 
		LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON RSU.RPT_OFC_NM=L.rpt_ofc_nm AND RSU.Source='TIRS'
		OUTER APPLY EDW_PREPROD..GET_TIRS_ICP (IIF(RSU.source='openbox','AWAL',L.insurercode),RSU.RPT_OFC_NM,RSU.UNDERWRITING_YEAR, RSU.ICP_CEDED_FLG) ICP	
		WHERE 
		RSU.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date
	   OR  (RSU.[RPT_OFC_NM] = 'FIRV'	AND reg_date <= @Reg_Date)--include all FIRV contracts even if nothing in year

		) RSU
	GROUP BY 		RSU.ActuarialLob, 
		RSU.TIRS_ORIG_CURR_CD,
		RSU.InsurerCode,
		RSU.SunBranchCode,
		RSU.Sun_T2_Code,
		RSU.reg_date,
		RSU.AccidentYear,
		RSU.YearOfAccount,
		RSU.ICP,
		RSU.Aslob,
		RSU.OnshoreFlag,
		RSU.T9_PropCasualtyFlag,
		RSU.ReportingOffice ,
		RSU.ContractNumber,
		RSU.LloydsFlag,
		RSU.PolicySource,
		RSU.sol2Key,
		RSU.catcode,
		RSU.MBU,RSU.GD1,RSU.L01,RSU.L02,RSU.L03,RSU.L04,RSU.L05,RSU.L06,RSU.l07,RSU.l08,RSU.l09,RSU.L10,
		RSU.RPTCURR1_CD,RSU.RPTCURR2_CD



	--;with Claim  as (
	--	SELECT [TREATY_NBR]      ,[UNDERWRITING_YEAR]      ,[CONTRACT_NBR]      ,[TIRS_ORIG_CURR_CD]      ,[TIRS_ORIG_CURR_NAME]      ,[lob_name]      ,[AccidentYear]     ,[aslob]      ,[CLMS_PROCSS_CLM_DEPT]      ,[TIRS_UW_ASSM_CEDED_NAME]      ,[reg_date]      ,[TIRS_CLM_CD], CAT_KEY       ,[Summable_LOSS_PAID]      ,[SUMMABLE_LOSS_PAID_USD]      ,[SUMMABLE_LOSS_EXP_PAID]      ,[SUMMABLE_LOSS_EXP_PAID_USD]      ,[SUMMABLE_LAE]      ,[SUMMABLE_LAE_USD]      ,[SUMMABLE_CASH_LOSS_ADV_AMT]      ,[SUMMABLE_CASH_LOSS_ADV_AMT_USD]      ,[SUMMABLE_CASH_LOSS_REFUND]      ,[SUMMABLE_CASH_LOSS_REFUND_USD]      ,[SUMMABLE_NO_CLM_RBT]      ,[SUMMABLE_NO_CLM_RBT_USD]      ,[SUMMABLE_OS_LOSS]      ,[SUMMABLE_OS_LOSS_EXP]      ,[SUMMABLE_OS_LOSS_USD]      ,[SUMMABLE_OS_LOSS_EXP_USD]      ,[Summable_Ceded_LOSS_PAID]      ,[SUMMABLE_Ceded_LOSS_PAID_USD]      ,[SUMMABLE_Ceded_LOSS_EXP_PAID]      ,[SUMMABLE_Ceded_LOSS_EXP_PAID_USD]      ,[SUMMABLE_Ceded_LAE]      ,[SUMMABLE_Ceded_LAE_USD]      ,[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT]      ,[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD]      ,[SUMMABLE_Ceded_CASH_LOSS_REFUND]      ,[SUMMABLE_Ceded_CASH_LOSS_REFUND_USD]      ,[SUMMABLE_Ceded_NO_CLM_RBT]      ,[SUMMABLE_Ceded_NO_CLM_RBT_USD]      ,[SUMMABLE_Ceded_OS_LOSS]      ,[SUMMABLE_Ceded_OS_LOSS_EXP]      ,[SUMMABLE_Ceded_OS_LOSS_USD]      ,[SUMMABLE_Ceded_OS_LOSS_EXP_USD]  ,[Source]    ,[MATCH_SOURCE_FLAG]  FROM [EDW_PREPROD].[dbo].[RS_TIRS_CLAIMS]
	--	union all
	--	SELECT [TREATY_NBR]      ,[UNDERWRITING_YEAR]      ,[CONTRACT_NBR]      ,[TIRS_ORIG_CURR_CD]      ,[TIRS_ORIG_CURR_NAME]      ,[lob_name]      ,[AccidentYear]     ,[aslob]      ,[CLMS_PROCSS_CLM_DEPT]      ,[TIRS_UW_ASSM_CEDED_NAME]      ,[reg_date]      ,-99999,		   '-9999'       ,[Summable_LOSS_PAID]      ,[SUMMABLE_LOSS_PAID_USD]      ,[SUMMABLE_LOSS_EXP_PAID]      ,[SUMMABLE_LOSS_EXP_PAID_USD]      ,[SUMMABLE_LAE]      ,[SUMMABLE_LAE_USD]      ,[SUMMABLE_CASH_LOSS_ADV_AMT]      ,[SUMMABLE_CASH_LOSS_ADV_AMT_USD]      ,[SUMMABLE_CASH_LOSS_REFUND]      ,[SUMMABLE_CASH_LOSS_REFUND_USD]      ,[SUMMABLE_NO_CLM_RBT]      ,[SUMMABLE_NO_CLM_RBT_USD]      ,0      ,0      ,0      ,0      ,[Summable_Ceded_LOSS_PAID]      ,[SUMMABLE_Ceded_LOSS_PAID_USD]      ,[SUMMABLE_Ceded_LOSS_EXP_PAID]      ,[SUMMABLE_Ceded_LOSS_EXP_PAID_USD]      ,[SUMMABLE_Ceded_LAE]      ,[SUMMABLE_Ceded_LAE_USD]      ,[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT]      ,[SUMMABLE_Ceded_CASH_LOSS_ADV_AMT_USD]      ,[SUMMABLE_Ceded_CASH_LOSS_REFUND]      ,[SUMMABLE_Ceded_CASH_LOSS_REFUND_USD]      ,[SUMMABLE_Ceded_NO_CLM_RBT]      ,[SUMMABLE_Ceded_NO_CLM_RBT_USD]      ,0      ,0      ,0      ,0    ,[Source]  ,[MATCH_SOURCE_FLAG]  FROM [EDW_PREPROD].[dbo].[RS_TIRS_CUTOFF_ADJUSTMENTS]
	--)

	-- Build the claims YTD portion		


		SELECT  
			RSC.ActuarialLob, --COALESCE(AM.ActuarialLob,AME.ActuarialLob,M.ActuarialLob) AS ActuarialLob ,
			RSC.TIRS_ORIG_CURR_CD,
			RSC.InsurerCode   as InsurerCode,
			RSC.t7_Code as SunBranchCode,
			--M.Sun_T2_Code,
			isnuLL(RSC.FINANCIAL_LOB,'Uncoded') as Sun_T2_Code,
			RSC.AccidentYear,
			RSC.UNDERWRITING_YEAR as YearOfAccount,
			CASE WHEN RSC.[RPT_OFC_NM] = 'FIRV' THEN @reg_date ELSE RSC.reg_date END AS reg_date,
			CASE WHEN Year(RSC.UNDERWRITING_YEAR) >=2025 AND RSC.RPT_OFC_NM IN ('Swiss Operating Co.') AND RSC.MBU= 'SWC' AND RSC.L01= 'SOC' AND RSC.L03 <> 'RPR0203' THEN CONVERT(NUMERIC(18,4), 0)
				ELSE ISNULL(ICP.LossICP, 0.0) END as ICP,
			RSC.aslob  COLLATE database_default as Aslob,
			--M.OnShoreFlag,
			isnull(RSC.T8_Code,'Uncoded') as OnShoreFlag,
			--M.T9_PropCasualtyFlag,
			RSC.T9_CODE as T9_PropCasualtyFlag,
			RSC.RPT_OFC_NM ReportingOffice,
			RSC.CONTRACT_NBR as ContractNumber,
			IIF(RSC.InsurerCode IN ('LSL','LSS'),1,0) AS LloydsFlag,
			RSC.Source as PolicySource,
			RSC.solvency_II_regulatory_key as sol2key,
			RSC.catcode,
			RSC.MBU,RSC.GD1,RSC.L01,RSC.L02,RSC.L03,RSC.L04,RSC.L05,RSC.L06,RSC.l07,RSC.l08,RSC.l09,RSC.L10,RSC.RPTCURR1_CD,RSC.RPTCURR2_CD,
			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_LOSS_PAID_USD,0) + ISNULL(SUMMABLE_CASH_LOSS_ADV_AMT_USD,0) - ISNULL(SUMMABLE_CASH_LOSS_REFUND_USD,0) ELSE 0 END) as PaidLossUSD,
			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_LOSS_EXP_PAID_USD,0) ELSE 0 END) as PaidExpUSD, 
			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_LAE_USD,0) ELSE 0 END) as PaidLAEUSD,

			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_LOSS_PAID,0) + ISNULL(SUMMABLE_CASH_LOSS_ADV_AMT,0) - ISNULL(SUMMABLE_CASH_LOSS_REFUND,0) ELSE 0 END) as PaidLossOrig,
			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_LOSS_EXP_PAID,0) ELSE 0 END) as PaidExpOrig, 
			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_LAE,0) ELSE 0 END) as PaidLAEOrig,

			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_OS_LOSS,0) ELSE 0 END) as ReserveOrig,
			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_OS_LOSS_EXP,0) ELSE 0 END) as ReserveExpOrig,
			
			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_OS_LOSS_USD,0) ELSE 0 END) as ReserveUSD,
			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_OS_LOSS_EXP_USD,0) ELSE 0 END) as ReserveExpUSD,

			--SUM(ISNULL(CAST(SUMMABLE_NO_CLM_RBT as FLOAT),0)) as NoClaimRebatePremCreditOrig,
			--SUM(ISNULL(CAST(SUMMABLE_NO_CLM_RBT_USD as FLOAT),0)) as NoClaimRebatePremCreditUSD,
			
			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_CEDED_LOSS_PAID_USD,0) + ISNULL(SUMMABLE_CEDED_CASH_LOSS_ADV_AMT_USD,0) - ISNULL(SUMMABLE_CEDED_CASH_LOSS_REFUND_USD,0) ELSE 0 END) as CededPaidLossUSD,
			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_CEDED_LOSS_EXP_PAID_USD,0) ELSE 0 END) as CededPaidExpUSD, 
			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_CEDED_LAE_USD,0) ELSE 0 END) as CededPaidLAEUSD,
			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_CEDED_OS_LOSS_USD,0) ELSE 0 END) as CededReserveUSD,
			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_CEDED_OS_LOSS_EXP_USD,0) ELSE 0 END) as CededReserveExpUSD,
			--SUM(ISNULL(SUMMABLE_CEDED_NO_CLM_RBT_USD,0)) as CededNoClaimRebatePremCreditUSD,



			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_CEDED_LOSS_PAID,0) + ISNULL(SUMMABLE_CEDED_CASH_LOSS_ADV_AMT,0) - ISNULL(SUMMABLE_CEDED_CASH_LOSS_REFUND,0) ELSE 0 END) as CededPaidLossOrig,
			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_CEDED_LOSS_EXP_PAID,0) ELSE 0 END) as CededPaidExpOrig, 
			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_CEDED_LAE,0) ELSE 0 END) as CededPaidLAEOrig,
			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_CEDED_OS_LOSS,0) ELSE 0 END) as CededReserveOrig,
			SUM(CASE WHEN RSC.reg_date BETWEEN @Reg_Date_Year_Start and @Reg_Date THEN ISNULL(SUMMABLE_CEDED_OS_LOSS_EXP,0) ELSE 0 END) as CededReserveExpOrig--,
			--SUM(ISNULL(SUMMABLE_CEDED_NO_CLM_RBT,0)) as CededNoClaimRebatePremCreditOrig

		INTO
			#tmpClaims
		FROM 
			EDW_PREPROD.dbo.RS_TIRS_CLAIMS RSC
			 --LEFT JOIN Insight.dbo.accounting_periods P ON RSC.reg_Date=P.accounting_period_date
			--LEFT join edw_preprod.dbo.T_Code_history H on P.accounting_period_close_date > H.START_DATE and P.accounting_period_close_date < H.end_date AND RSC.CONTRACT_NBR=H.Contract_NBR  AND rsc.lob_name=H.lob_name
			--LEFT JOIN EDW_Staging..TIRS_ActuarialLobMapping AM ON AM.rpt_ofc_nm=H.RPT_OFF_NAME AND AM.division_nm=H.DIV_NAME AND AM.dept_nm=H.DEPT_NAME AND AM.sub_dept_nm=H.SUB_DEPT_NAME AND   RSC.Source='TIRS'
			--LEFT JOIN EDW_Staging..TIRS_ActuarialLobMapping_Exceptions AME ON AME.CONTRACT_NBR=H.Contract_NBR AND RSC.Source='TIRS'
		  --LEFT JOIN [EDW_Staging].[dbo].[OpenBox_ActuarialLobMapping] OAM 
		  --on   H.DEPT_NAME		  =     OAM.[Department] 	AND
			 --  H.DIV_NAME		  =		OAM.[ProductGroup]	
		--	LEFT JOIN #mapping M on RSC.CONTRACT_NBR=M.CONTRACT_NBR COLLATE DATABASE_DEFAULT 
				   LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON RSC.RPT_OFC_NM=L.rpt_ofc_nm AND RSC.Source='TIRS'
			 outer APPLY  EDW_PREPROD..GET_TIRS_ICP (IIF(RSC.source='openbox','AWAL',L.insurercode),RSC.RPT_OFC_NM,RSC.UNDERWRITING_YEAR, RSC.ICP_CEDED_FLG) ICP	
	
		WHERE 1=1
			AND reg_date between @Reg_Date_Year_Start and @Reg_Date 
	    or  (RSC.[RPT_OFC_NM] = 'FIRV'	AND reg_date <= @Reg_Date)--include all FIRV contracts even if nothing in year
		GROUP BY RSC.MBU,RSC.GD1,RSC.L01,RSC.L02,RSC.L03,RSC.L04,RSC.L05,RSC.L06,RSC.l07,RSC.l08,RSC.l09,RSC.L10,RSC.RPTCURR1_CD,RSC.RPTCURR2_CD,
			RSC.ActuarialLob,
			--COALESCE(AM.ActuarialLob,AME.ActuarialLob,M.ActuarialLob),
			RSC.InsurerCode ,
			RSC.t7_Code,
			RSC.TIRS_ORIG_CURR_CD,
			--M.Sun_T2_Code,
			RSC.FINANCIAL_LOB,
			RSC.AccidentYear,
			RSC.UNDERWRITING_YEAR, -- YearOfAccount,
			CASE WHEN Year(RSC.UNDERWRITING_YEAR) >=2025 AND RSC.RPT_OFC_NM IN ('Swiss Operating Co.') AND RSC.MBU= 'SWC' AND RSC.L01= 'SOC' AND RSC.L03 <> 'RPR0203' THEN CONVERT(NUMERIC(18,4), 0)
				ELSE ISNULL(ICP.LossICP, 0.0) END ,
			RSC.aslob COLLATE database_default ,
			--M.OnShoreFlag,
			--T9_PropCasualtyFlag  ,
			RSC.T8_CODE,
			RSC.T9_CODE,
			rSC.RPT_OFC_NM ,
			RSC.CONTRACT_NBR ,
			IIF(RSC.InsurerCode IN ('LSL','LSS'),1,0),
			RSC.Source,
			RSC.solvency_II_regulatory_key,
			RSC.catcode,
			 CASE WHEN RSC.[RPT_OFC_NM] = 'FIRV' THEN @reg_date ELSE RSC.reg_date END 

	-- Merge the earned and claim data for final monthly IBNR data
	SELECT 
		COALESCE(T1.ActuarialLob COLLATE database_default ,T2.ActuarialLob COLLATE database_default ) as ActuarialLob,
		COALESCE(T1.TIRS_ORIG_CURR_CD COLLATE database_default ,T2.TIRS_ORIG_CURR_CD COLLATE database_default ) as TIRS_ORIG_CURR_CD,
		COALESCE(T1.InsurerCode COLLATE database_default ,T2.InsurerCode COLLATE database_default ) as InsurerCode,
		COALESCE(T1.SunBranchCode COLLATE database_default ,T2.SunBranchCode COLLATE database_default ) as SunBranchCode,
		COALESCE(T1.ReportingOffice COLLATE database_default ,T2.ReportingOffice COLLATE database_default ) as ReportingOffice,
		COALESCE(T1.Sun_T2_Code COLLATE database_default ,T2.Sun_T2_Code COLLATE database_default ) as Sun_T2_Code,
		COALESCE(T1.AccidentYear,T2.AccidentYear) as AccidentYear,
		COALESCE(T1.YearOfAccount COLLATE database_default,T2.YearOfAccount COLLATE database_default) as YearOfAccount,
		COALESCE(T1.ICP ,T2.ICP ) as ICP,
		COALESCE(T1.aslob COLLATE database_default ,T2.aslob COLLATE database_default ) as Aslob,
		COALESCE(T1.OnShoreFlag COLLATE database_default ,T2.OnShoreFlag COLLATE database_default ) as OnShoreFlag,
		COALESCE(T1.T9_PropCasualtyFlag COLLATE database_default ,T2.T9_PropCasualtyFlag COLLATE database_default ) as T9_PropCasualtyFlag,
		COALESCE(T1.ContractNumber COLLATE database_default ,T2.ContractNumber COLLATE database_default ) as ContractNumber,
		COALESCE(T1.LloydsFlag  ,T2.LloydsFlag) as LloydsFlag,
		COALESCE(T1.PolicySource  ,T2.PolicySource) as PolicySource,
		COALESCE(t1.sol2key, t2.sol2key) as sol2key,
		COALESCE(t1.catcode COLLATE database_default, t2.catcode COLLATE database_default) as catcode,

		COALESCE(t1.reg_date, t2.reg_date) as reg_date,

		COALESCE(t1.MBU, t2.MBU) as MBU,
		COALESCE(t1.GD1, t2.GD1) as GD1,
		COALESCE(t1.L01, t2.L01) as L01,
		COALESCE(t1.L02, t2.L02) as L02,
		COALESCE(t1.L03, t2.L03) as L03,
		COALESCE(t1.L04 COLLATE DATABASE_DEFAULT, t2.L04 COLLATE DATABASE_DEFAULT) as L04,
		COALESCE(t1.L05, t2.L05) as L05,
		COALESCE(t1.L06, t2.L06) as L06,
		COALESCE(t1.l07, t2.l07) as l07,
		COALESCE(t1.l09, t2.l09) as l09,
		COALESCE(t1.L10, t2.L10) as L10,
		COALESCE(t1.RPTCURR1_CD, t2.RPTCURR1_CD) as RPTCURR1_CD,
		COALESCE(t1.RPTCURR2_CD, t2.RPTCURR2_CD) as RPTCURR2_CD,

		SUM(ISNULL(T1.WrittenPremUSD,0)) as WrittenPremUSD,
		SUM(ISNULL(T1.UeprUSD,0)) as UeprUSD,
		SUM(ISNULL(CAST(T1.EarnedPremUSD as FLOAT),0) /* - ISNULL(CAST(T2.NoClaimRebatePremCreditUSD as FLOAT),0)*/) as EarnedPremUSD,
		SUM(ISNULL(T2.PaidLossUSD,0)) as PaidLossUSD,
		SUM(ISNULL(T2.PaidExpUSD,0)) as PaidExpUSD, 
		SUM(ISNULL(T2.PaidLAEUSD,0)) as PaidLAEUSD,
		SUM(ISNULL(T2.ReserveUSD,0)) as ReserveUSD,
		SUM(ISNULL(T2.ReserveExpUSD,0)) as ReserveExpUSD,
		SUM(ISNULL(T1.NoClaimRebatePremCreditUSD,0)) as NoClaimRebatePremCreditUSD,

		SUM(ISNULL(T1.WrittenPremOrig,0)) as WrittenPremOrig,
		SUM(ISNULL(T1.UeprOrig,0)) as UeprOrig,
		SUM(ISNULL(CAST(T1.EarnedPremOrig as FLOAT),0) /*- ISNULL(CAST(T2.NoClaimRebatePremCreditOrig as FLOAT),0)*/) as EarnedPremOrig,
		SUM(ISNULL(T2.PaidLossOrig,0)) as PaidLossOrig,
		SUM(ISNULL(T2.PaidExpOrig,0)) as PaidExpOrig, 
		SUM(ISNULL(T2.PaidLAEOrig,0)) as PaidLAEOrig,
		SUM(ISNULL(T2.ReserveOrig,0)) as ReserveOrig,
		SUM(ISNULL(T2.ReserveExpOrig,0)) as ReserveExpOrig,
		SUM(ISNULL(T1.NoClaimRebatePremCreditOrig,0)) as NoClaimRebatePremCreditOrig,


		CAST(NULL as FLOAT) as LossPickPercentage,
		CAST(NULL as MONEY) as ULAEPercentage,
		CAST(NULL as MONEY) as IBNR_LossPercentage,
		CAST(NULL as MONEY) as IBNR_AlaePercentage,
		CAST(NULL as MONEY) as IBNR_GrossLossChange,
		CAST(NULL as MONEY) as IBNR_GrossAlaeChange,
		CAST(NULL as MONEY) as IBNR_CededLossChange,
		CAST(NULL as MONEY) as IBNR_CededAlaeChange,
		CAST(NULL as MONEY) as GrossIBNRChange,
		CAST(NULL as MONEY) as CededIBNRChange,
		CAST(NULL as MONEY) as Accrued_GrossIBNR,
		CAST(NULL as MONEY) as Accrued_CededIBNR,
		CAST(NULL as MONEY) as LossPickPercentageCeded,


		CAST(NULL as MONEY) as IBNR_LossPercentageOrig,
		CAST(NULL as MONEY) as IBNR_AlaePercentageOrig,
		CAST(NULL as MONEY) as IBNR_GrossLossChangeOrig,
		CAST(NULL as MONEY) as IBNR_GrossAlaeChangeOrig,
		CAST(NULL as MONEY) as IBNR_CededLossChangeOrig,
		CAST(NULL as MONEY) as IBNR_CededAlaeChangeOrig,
		CAST(NULL as MONEY) as GrossIBNRChangeOrig,
		CAST(NULL as MONEY) as CededIBNRChangeOrig,
		CAST(NULL as MONEY) as Accrued_GrossIBNROrig,
		CAST(NULL as MONEY) as Accrued_CededIBNROrig,
		CAST(NULL as MONEY) as LossPickPercentageCededOrig
	INTO 
		#tmpFinalMonthlyIBNR
	FROM
		#tmpEarnedPremYTD T1 FULL OUTER JOIN
		#tmpClaims T2 on
			T1.InsurerCode=T2.InsurerCode  COLLATE database_default AND
			t1.TIRS_ORIG_CURR_CD=T2.TIRS_ORIG_CURR_CD and
			T1.AccidentYear=T2.AccidentYear  COLLATE database_default AND
			T1.TIRS_ORIG_CURR_CD=T2.TIRS_ORIG_CURR_CD  COLLATE database_default AND
			T1.ReportingOffice=T2.ReportingOffice  COLLATE database_default AND
			T1.SunBranchCode=T2.SunBranchCode  COLLATE database_default AND
			T1.Sun_T2_Code=T2.Sun_T2_Code  COLLATE database_default AND
			T1.YearOfAccount=T2.YearOfAccount  COLLATE database_default AND
			T1.ICP=T2.ICP  AND
			T1.Aslob=T2.Aslob  COLLATE database_default AND
			T1.OnShoreFlag=T2.OnShoreFlag  COLLATE database_default AND
			T1.T9_PropCasualtyFlag=T2.T9_PropCasualtyFlag  COLLATE database_default AND
			T1.ContractNumber=T2.ContractNumber  COLLATE database_default AND
			T1.LloydsFlag=T2.LloydsFlag  AND
            t1.reg_date=t2.reg_date and
			t1.sol2key=t2.sol2key AND
			ISNULL(t1.catcode COLLATE database_default ,'')=ISNULL(t2.catcode COLLATE database_default,'') AND 
            ISNULL(t1.MBU,'')= ISNULL( t2.MBU,'') AND
			ISNULL(t1.GD1,'')= ISNULL( t2.GD1,'') AND
			ISNULL(t1.L01,'')= ISNULL(t2.L01,'') AND
			ISNULL(t1.L02,'')= ISNULL( t2.L02,'') AND
			ISNULL(t1.L03,'')= ISNULL( t2.L03,'') AND
			ISNULL(t1.L04 COLLATE DATABASE_DEFAULT,'')= ISNULL(t2.L04 COLLATE DATABASE_DEFAULT,'') AND
			ISNULL(t1.L05,'')= ISNULL( t2.L05,'') AND
			ISNULL(t1.L06,'')= ISNULL( t2.L06,'') AND
			ISNULL(t1.l07,'')= ISNULL( t2.l07,'') AND
			ISNULL(t1.l09,'')= ISNULL( t2.l09,'') AND
			ISNULL(t1.L10,'')= ISNULL( t2.L10,'') AND
			ISNULL(t1.RPTCURR1_CD,'')= ISNULL( t2.RPTCURR1_CD,'') AND
			ISNULL(t1.RPTCURR2_CD,'')= ISNULL( t2.RPTCURR2_CD,'') AND
    		ISNULL(T1.ActuarialLob,'')=ISNULL(T2.ActuarialLob,'') 
	GROUP BY 
		COALESCE(T1.ActuarialLob COLLATE database_default ,T2.ActuarialLob COLLATE database_default ) ,
		COALESCE(T1.TIRS_ORIG_CURR_CD COLLATE database_default ,T2.TIRS_ORIG_CURR_CD COLLATE database_default ),
		COALESCE(T1.InsurerCode COLLATE database_default ,T2.InsurerCode COLLATE database_default ) ,
		COALESCE(T1.SunBranchCode COLLATE database_default ,T2.SunBranchCode COLLATE database_default ),
		COALESCE(T1.ReportingOffice COLLATE database_default ,T2.ReportingOffice COLLATE database_default ),
		COALESCE(T1.Sun_T2_Code COLLATE database_default ,T2.Sun_T2_Code COLLATE database_default ),
		COALESCE(T1.AccidentYear,T2.AccidentYear),
		COALESCE(T1.YearOfAccount COLLATE database_default,T2.YearOfAccount COLLATE database_default),
		COALESCE(T1.ICP ,T2.ICP) ,
		COALESCE(T1.aslob COLLATE database_default ,T2.aslob COLLATE database_default ) ,
		COALESCE(T1.OnShoreFlag COLLATE database_default ,T2.OnShoreFlag COLLATE database_default ),
		COALESCE(T1.T9_PropCasualtyFlag COLLATE database_default ,T2.T9_PropCasualtyFlag COLLATE database_default ),
		COALESCE(T1.ContractNumber COLLATE database_default ,T2.ContractNumber COLLATE database_default ),
		COALESCE(T1.LloydsFlag  ,T2.LloydsFlag ),
		COALESCE(T1.PolicySource  ,T2.PolicySource),
		COALESCE(t1.sol2key, t2.sol2key),
		COALESCE(t1.catcode COLLATE database_default, t2.catcode COLLATE database_default),
		COALESCE(t1.TIRS_ORIG_CURR_CD, t2.TIRS_ORIG_CURR_CD),
		COALESCE(t1.MBU, t2.MBU),
		COALESCE(t1.GD1, t2.GD1),
		COALESCE(t1.L01, t2.L01),
		COALESCE(t1.L02, t2.L02),
		COALESCE(t1.L03, t2.L03),
		COALESCE(t1.L04 COLLATE DATABASE_DEFAULT, t2.L04 COLLATE DATABASE_DEFAULT),
		COALESCE(t1.L05, t2.L05),
		COALESCE(t1.L06, t2.L06),
		COALESCE(t1.l07, t2.l07),
		COALESCE(t1.l09, t2.l09),
		COALESCE(t1.L10, t2.L10),
		COALESCE(t1.RPTCURR1_CD, t2.RPTCURR1_CD),
		COALESCE(t1.RPTCURR2_CD, t2.RPTCURR2_CD),
		COALESCE(t1.reg_date,t2.reg_date)
							
	-- Apply the current loss picks except for FIRV (IBNR is imported from TIRS and changes in LPs can create duplicate rows)
	UPDATE 
		#tmpFinalMonthlyIBNR
	SET
		LossPickPercentage=ISNULL(T2.LossPickPercent,0), 
		ULAEPercentage=ISNULL(T2.ULAEPercent,0), 
		Accrued_GrossIBNR=T2.LossPickPercent * CAST(T1.EarnedPremUSD as FLOAT),
		Accrued_GrossIBNROrig=T2.LossPickPercent * CAST(T1.EarnedPremOrig as FLOAT),
		Accrued_CededIBNR=0, 
		Accrued_CededIBNROrig=0, 
		LossPickPercentageCeded=ISNULL(T2.LossPickPercentCeded,0)
	FROM
		#tmpFinalMonthlyIBNR T1 
		--INNER JOIN
		--IBNR.dbo.LossPick T2
		--	ON T1.InsurerCode=T2.InsurerCode	collate database_default			
		--	AND T1.SunBranchCode=T2.LossPickT7Code	collate database_default			
		--	AND T1.Sun_T2_Code=T2.LossPickT2Code collate database_default
		CROSS APPLY (SELECT TOP 1 * FROM IBNR.dbo.LossPick T2 WHERE T2.LossPickSource='TIRS'	 	
		AND IIF( YEAR(t1.reg_date) < YEAR(@Reg_Date), '12/1/'+CAST(YEAR(reg_date) AS CHAR(4)),@Reg_Date) BETWEEN t2.LossPickStartDate AND t2.LossPickEndDate  -- if its a topside from a prior year use that decembers loss pick else use the @reg_date
				AND 
				(
						(
								T1.InsurerCode=T2.InsurerCode	collate database_default			
							AND T1.SunBranchCode=T2.LossPickT7Code	collate database_default			
							AND T1.Sun_T2_Code=T2.LossPickT2Code collate DATABASE_DEFAULT
						)
						OR
						(
								t1.L01=T2.L01 collate DATABASE_DEFAULT
							AND	t1.l03=T2.L03 COLLATE DATABASE_DEFAULT
							AND t1.l06=t2.L06 collate DATABASE_DEFAULT
						)
				)

		)T2

	WHERE
		 T1.LloydsFlag=0
	AND NOT ReportingOffice = 'FIRV'


-- Lloyds
	UPDATE 
		#tmpFinalMonthlyIBNR
	SET
		LossPickPercentage=ISNULL(T2.LossPickPercent,0), 
		ULAEPercentage=ISNULL(T2.ULAEPercent,0), 
		Accrued_GrossIBNR=ISNULL(T2.LossPickPercent,0) * (ISNULL(T1.EarnedPremUSD,0)),
		Accrued_GrossIBNROrig=ISNULL(T2.LossPickPercent,0) * (ISNULL(T1.EarnedPremOrig,0)),
		Accrued_CededIBNR=0, 
		Accrued_CededIBNROrig=0,
		LossPickPercentageCeded=ISNULL(T2.LossPickPercentCeded,0)
	FROM
		#tmpFinalMonthlyIBNR T1
		 --INNER JOIN
		--IBNR.dbo.LossPick T2
		--	ON T1.YearOfAccount=T2.YearOfAccount
		--	AND T1.Sun_T2_Code=T2.LossPickT2Code collate database_default
		--	AND T1.T9_PropCasualtyFlag=T2.PropCasFlag collate database_default
		--	AND T1.InsurerCode=T2.InsurerCode
		--	and T1.SunBranchCode=T2.Losspickt7code
		CROSS APPLY (SELECT TOP 1 * FROM IBNR.dbo.LossPick T2 WHERE T2.LossPickSource='LLOYDS' AND @Reg_Date BETWEEN t2.LossPickStartDate AND t2.LossPickEndDate -- find the active loss pick for the period the AT is being run for
			AND 
				(
						(
								T1.YearOfAccount=T2.YearOfAccount
							AND T1.Sun_T2_Code=T2.LossPickT2Code collate database_default
							AND T1.T9_PropCasualtyFlag=T2.PropCasFlag collate database_default
							AND T1.InsurerCode=T2.InsurerCode collate database_default
							and T1.SunBranchCode=T2.Losspickt7code collate database_default
						)
						OR
						(
								T1.YearOfAccount=T2.YearOfAccount
							AND t1.L01=T2.L01 collate database_default
							AND	t1.l03=T2.L03 collate database_default
							AND t1.l06=t2.L06 collate database_default
						)
				)

		)T2
	
	WHERE
		--AND T2.LossPickEndPeriod='9999/12'  -- (Just filter on end period since the loss picks use year of account and shouldn't 'expire'
		
		--AND t1.reg_date BETWEEN t2.LossPickStartDate AND t2.LossPickEndDate
		 T1.LloydsFlag=1
	AND NOT ReportingOffice = 'FIRV'


	-- End loss Picks

	-- Apply Loss/Alae split based on ASLOB mapping
	UPDATE 
		#tmpFinalMonthlyIBNR
	SET
		IBNR_LossPercentage=T2.LossPercent,
		IBNR_AlaePercentage=T2.AlaePercent
	FROM
		#tmpFinalMonthlyIBNR T1 INNER JOIN
		IBNR.dbo.LossPickTirsASLOB T2
			ON T1.L10=T2.ASLOB COLLATE database_default
	WHERE
		T2.EndPeriod='9999/12'
		AND T1.mbu='USC'
	AND NOT ReportingOffice = 'FIRV'
	-- End loss Picks

    -- End Loss/Alae picks
	--------Process Firv Rows eliminat Duplicate data  makking one to  one row for source Firv IBNR

---- Group all the messurs Excluding the Gd1
 

			SELECT  ActuarialLob, TIRS_ORIG_CURR_CD, InsurerCode, SunBranchCode, ReportingOffice, Sun_T2_Code, AccidentYear, YearOfAccount, ICP,
			Aslob, OnShoreFlag, T9_PropCasualtyFlag, ContractNumber, LloydsFlag, PolicySource, sol2key, catcode, reg_date, MBU, 'Tirs' AS GD1, L01, L02,
			L03, L04, L05, L06, l07, l09, L10, RPTCURR1_CD, RPTCURR2_CD, SUM(WrittenPremUSD) WrittenPremUSD, SUM(UeprUSD) UeprUSD, SUM(EarnedPremUSD) EarnedPremUSD,SUM(PaidLossUSD) PaidLossUSD, SUM(PaidExpUSD) PaidExpUSD,
			SUM(PaidLAEUSD) PaidLAEUSD,  SUM(ReserveUSD) ReserveUSD, SUM(ReserveExpUSD) ReserveExpUSD, SUM(NoClaimRebatePremCreditUSD) NoClaimRebatePremCreditUSD, SUM(WrittenPremOrig) WrittenPremOrig, SUM(UeprOrig) UeprOrig, SUM(EarnedPremOrig) EarnedPremOrig, SUM(PaidLossOrig) PaidLossOrig,
			SUM(PaidExpOrig) PaidExpOrig, SUM(PaidLAEOrig) PaidLAEOrig, SUM(ReserveOrig) ReserveOrig, SUM(ReserveExpOrig) ReserveExpOrig, SUM(NoClaimRebatePremCreditOrig) NoClaimRebatePremCreditOrig, SUM(LossPickPercentage) LossPickPercentage, SUM(ULAEPercentage) ULAEPercentage 
			,   IBNR_LossPercentage, IBNR_AlaePercentage, IBNR_GrossLossChange, IBNR_GrossAlaeChange, IBNR_CededLossChange, IBNR_CededAlaeChange, GrossIBNRChange, CededIBNRChange, Accrued_GrossIBNR, Accrued_CededIBNR, LossPickPercentageCeded, IBNR_LossPercentageOrig, IBNR_AlaePercentageOrig, IBNR_GrossLossChangeOrig, IBNR_GrossAlaeChangeOrig, IBNR_CededLossChangeOrig, IBNR_CededAlaeChangeOrig, GrossIBNRChangeOrig, CededIBNRChangeOrig, Accrued_GrossIBNROrig, Accrued_CededIBNROrig, LossPickPercentageCededOrig 
			INTO  #tmpFinalMonthlyIBNRFIRV
			FROM #tmpFinalMonthlyIBNR 
			
			WHERE ReportingOffice ='FIRV' 
	 


			GROUP BY 
			ActuarialLob, TIRS_ORIG_CURR_CD, InsurerCode, SunBranchCode, ReportingOffice, Sun_T2_Code, AccidentYear, YearOfAccount, ICP,
			Aslob, OnShoreFlag, T9_PropCasualtyFlag, ContractNumber, LloydsFlag, PolicySource, sol2key, catcode, reg_date, MBU,  L01, L02,
			L03, L04, L05, L06, l07, l09, L10, RPTCURR1_CD, RPTCURR2_CD,    IBNR_LossPercentage, IBNR_AlaePercentage, IBNR_GrossLossChange, IBNR_GrossAlaeChange,
			IBNR_CededLossChange, IBNR_CededAlaeChange, GrossIBNRChange, CededIBNRChange, Accrued_GrossIBNR, Accrued_CededIBNR, LossPickPercentageCeded, IBNR_LossPercentageOrig, IBNR_AlaePercentageOrig, IBNR_GrossLossChangeOrig, IBNR_GrossAlaeChangeOrig, IBNR_CededLossChangeOrig, IBNR_CededAlaeChangeOrig, GrossIBNRChangeOrig, CededIBNRChangeOrig, Accrued_GrossIBNROrig, Accrued_CededIBNROrig, LossPickPercentageCededOrig 
			HAVING     ( SUM(WrittenPremUSD) <>0 or  SUM(UeprUSD) <>0 or SUM(EarnedPremUSD) <>0 OR SUM(PaidLossUSD) <>0 or SUM(PaidExpUSD) <>0 or
			SUM(PaidLAEUSD) <>0 or  SUM(ReserveUSD) <>0 or SUM(ReserveExpUSD) <>0 or SUM(NoClaimRebatePremCreditUSD) <>0 or SUM(WrittenPremOrig) <>0 or SUM(UeprOrig) <>0 or SUM(EarnedPremOrig) <>0 or SUM(PaidLossOrig) <>0 or
			SUM(PaidExpOrig) <>0 or SUM(PaidLAEOrig) <>0 or SUM(ReserveOrig) <>0 or SUM(ReserveExpOrig) <>0 or SUM(NoClaimRebatePremCreditOrig) 
			<>0 )
				 
				 
	---- Bring the missing rows those dont have any mesurs 		 
				  
			SELECT  ActuarialLob, I.TIRS_ORIG_CURR_CD, InsurerCode, SunBranchCode, ReportingOffice, Sun_T2_Code, i.AccidentYear, YearOfAccount, ICP,
			Aslob, OnShoreFlag, T9_PropCasualtyFlag, I.ContractNumber, LloydsFlag, PolicySource, sol2key, catcode, reg_date, MBU, 'Tirs' AS GD1, L01, L02,
			L03, L04, L05, L06, l07, l09, L10, RPTCURR1_CD, RPTCURR2_CD, SUM(WrittenPremUSD) WrittenPremUSD, SUM(UeprUSD) UeprUSD, SUM(EarnedPremUSD) EarnedPremUSD,SUM(PaidLossUSD) PaidLossUSD, SUM(PaidExpUSD) PaidExpUSD,
			SUM(PaidLAEUSD) PaidLAEUSD,  SUM(ReserveUSD) ReserveUSD, SUM(ReserveExpUSD) ReserveExpUSD, SUM(NoClaimRebatePremCreditUSD) NoClaimRebatePremCreditUSD, SUM(WrittenPremOrig) WrittenPremOrig, SUM(UeprOrig) UeprOrig, SUM(EarnedPremOrig) EarnedPremOrig, SUM(PaidLossOrig) PaidLossOrig,
			SUM(PaidExpOrig) PaidExpOrig, SUM(PaidLAEOrig) PaidLAEOrig, SUM(ReserveOrig) ReserveOrig, SUM(ReserveExpOrig) ReserveExpOrig, SUM(NoClaimRebatePremCreditOrig) NoClaimRebatePremCreditOrig, SUM(LossPickPercentage) LossPickPercentage, SUM(ULAEPercentage) ULAEPercentage 
			,   IBNR_LossPercentage, IBNR_AlaePercentage, IBNR_GrossLossChange, IBNR_GrossAlaeChange, IBNR_CededLossChange, IBNR_CededAlaeChange, GrossIBNRChange, CededIBNRChange, Accrued_GrossIBNR, Accrued_CededIBNR, LossPickPercentageCeded, IBNR_LossPercentageOrig, IBNR_AlaePercentageOrig, IBNR_GrossLossChangeOrig, IBNR_GrossAlaeChangeOrig, IBNR_CededLossChangeOrig, IBNR_CededAlaeChangeOrig, GrossIBNRChangeOrig, CededIBNRChangeOrig, Accrued_GrossIBNROrig, Accrued_CededIBNROrig, LossPickPercentageCededOrig 
			INTO  #IBNRFIRV_withnomessures
			FROM #tmpFinalMonthlyIBNR I
			LEFT OUTER JOIN  (SELECT F.ContractNumber,F.AccidentYear,f.TIRS_ORIG_CURR_CD FROM  #tmpFinalMonthlyIBNRFIRV F ) x
			ON x.AccidentYear = I.AccidentYear AND x.ContractNumber = I.ContractNumber AND x.TIRS_ORIG_CURR_CD = I.TIRS_ORIG_CURR_CD
			WHERE ReportingOffice ='FIRV' AND x.ContractNumber IS NULL AND x.AccidentYear  IS NULL  AND x.TIRS_ORIG_CURR_CD is NULL 
	 

	 
		GROUP BY 
			ActuarialLob, I.TIRS_ORIG_CURR_CD, InsurerCode, SunBranchCode, ReportingOffice, Sun_T2_Code, I.AccidentYear, YearOfAccount, ICP,
			Aslob, OnShoreFlag, T9_PropCasualtyFlag, i.ContractNumber, LloydsFlag, PolicySource, sol2key, catcode, reg_date, MBU,  L01, L02,
			L03, L04, L05, L06, l07, l09, L10, RPTCURR1_CD, RPTCURR2_CD,    IBNR_LossPercentage, IBNR_AlaePercentage, IBNR_GrossLossChange, IBNR_GrossAlaeChange,
			IBNR_CededLossChange, IBNR_CededAlaeChange, GrossIBNRChange, CededIBNRChange, Accrued_GrossIBNR, Accrued_CededIBNR, LossPickPercentageCeded, IBNR_LossPercentageOrig, IBNR_AlaePercentageOrig, IBNR_GrossLossChangeOrig, IBNR_GrossAlaeChangeOrig, IBNR_CededLossChangeOrig, IBNR_CededAlaeChangeOrig, GrossIBNRChangeOrig, CededIBNRChangeOrig, Accrued_GrossIBNROrig, Accrued_CededIBNROrig, LossPickPercentageCededOrig 
				HAVING      SUM(WrittenPremUSD) =0 AND   SUM(UeprUSD) =0 AND  SUM(EarnedPremUSD) =0 AND  SUM(PaidLossUSD) =0 AND  SUM(PaidExpUSD)=0 AND 
				SUM(PaidLAEUSD) =0 AND   SUM(ReserveUSD) =0 AND  SUM(ReserveExpUSD) =0 AND  SUM(NoClaimRebatePremCreditUSD) =0 AND  SUM(WrittenPremOrig) =0 AND  SUM(UeprOrig) =0 AND  SUM(EarnedPremOrig) =0 AND  SUM(PaidLossOrig) =0 AND 
				SUM(PaidExpOrig) =0 AND  SUM(PaidLAEOrig) =0 AND  SUM(ReserveOrig) =0 AND  SUM(ReserveExpOrig) =0 AND SUM(NoClaimRebatePremCreditOrig) =0  


---Delete  the rows  that was added  from source
			DELETE 	FROM #tmpFinalMonthlyIBNR 			
			 WHERE ReportingOffice ='FIRV' 

---Insert back the rows aggregated 
				INSERT INTO #tmpFinalMonthlyIBNR    	
				SELECT * FROM  #tmpFinalMonthlyIBNRFIRV
				UNION 
               SELECT * FROM #IBNRFIRV_withnomessures

	
	DELETE ibnr.dbo.IBNR_WorkTable_Monthly_Final_RI WHERE SunPeriod=@Period

	INSERT INTO 
		ibnr.dbo.IBNR_WorkTable_Monthly_Final_RI
		(
		SunPeriod, 
		PolicySource, 
		Sun_T1_Code, 
		OrigCurCode,
		TransactionBranchCode, 
		TransactionInsurerCode, 
		ReportingOffice,
		Sun_T2_Code, 
		ActuarialLOB, 
		YearOfAccount, 
		AssumedDirectFlag, 
		TransactionASLOB, 
		AccidentYear, 
		OnShoreFlag,
		T9_PropCasualtyFlag,
		WrittenPremUSD,
		UeprUSD,
		EarnPremUSD, 
		EarnCededPremUSD, 
		PaidLossUSD,
		PaidExpUSD, 
		PaidLAEUSD,
		PaidLossCededUSD,
		PaidExpCededUSD, 
		PaidLAECededUSD,
		ReserveUSD,
		ReserveExpUSD,
		ReserveCededUSD,
		ReserveExpCededUSD,
		NoClaimRebatePremCreditUSD,
		LossPickPercentage, 
		ULAEPercentage, 
		IBNR_LossPercentage, 
		IBNR_AlaePercentage, 
		IBNR_GrossLossChange, 
		IBNR_GrossAlaeChange, 
		IBNR_CededLossChange, 
		IBNR_CededAlaeChange, 
		GrossIBNRChange, 
		CededIBNRChange, 
		Accrued_GrossIBNR, 
		Accrued_CededIBNR, 
		LossPickPercentageCeded, 
		TransactionICP, 
		Sol2Key,
		catcode,
		LloydsFlag,
		ContractNumber,

		WrittenPremOrig,
		UeprOrig,
		EarnPremOrig, 
		EarnCededPremOrig, 
		PaidLossOrig,
		PaidExpOrig, 
		PaidLAEOrig,
		PaidLossCededOrig,
		PaidExpCededOrig, 
		PaidLAECededOrig,
		ReserveOrig,
		ReserveExpOrig,
		ReserveCededOrig,
		ReserveExpCededOrig,
		NoClaimRebatePremCreditOrig,
		IBNR_GrossLossChangeOrig,
		IBNR_GrossAlaeChangeOrig,
		IBNR_CededLossChangeOrig,
		IBNR_CededAlaeChangeOrig,
		GrossIBNRChangeOrig,
		CededIBNRChangeOrig,
		Accrued_GrossIBNROrig,
		Accrued_CededIBNROrig,

		MBU,
		GD1, 
		L01,
		L02,
		L03,
		L04,
		L05, 
		L06, 
		l07, 
		l09,
		L10, 
		RPTCURR1_CD,
		RPTCURR2_CD
		)
	SELECT
		@Period as SunPeriod, 
		--'TIRS' as PolicySource, 
		PolicySource,
		'R' as Sun_T1_Code, 
		R.K1CURRENCY_CODE,
		SunBranchCode as TransactionBranchCode, 
		InsurerCode as TransactionInsurerCode, 
		ReportingOffice,
		Sun_T2_Code, 
		ISNULL(ActuarialLOB,'Uncoded') as ActuarialLob, 
		YearOfAccount, 
		'A' as AssumedDirectFlag, 
		ASLOB as TransactionASLOB, 
		AccidentYear, 
		OnShoreFlag,
		T9_PropCasualtyFlag,
		SUM(WrittenPremUSD) as WrittenPremUSD,
		SUM(UeprUSD) as UeprUSD,
		SUM(EarnedPremUSD) as EarnPremUSD, 
		0 as EarnCededPremUSD, 
		SUM(PaidLossUSD) as PaidLossUSD,
		SUM(PaidExpUSD) as PaidExpUSD, 
		SUM(PaidLAEUSD) as PaidLAEUSD,
		0 as PaidLossCededUSD,
		0 as PaidExpCededUSD,
		0 as PaidLAECededUSD,
		SUM(ReserveUSD) as ReserveUSD,
		SUM(ReserveExpUSD) as ReserveExpUSD,
		0 as ReserveCededUSD,
		0 as ReserveExpCededUSD,
		SUM(NoClaimRebatePremCreditUSD) as NoClaimRebatePremCreditUSD,
		LossPickPercentage, 
		ULAEPercentage, 
		IBNR_LossPercentage, 
		IBNR_AlaePercentage, 
		0 as IBNR_GrossLossChange, 
		0 as IBNR_GrossAlaeChange, 
		0 as IBNR_CededLossChange, 
		0 as IBNR_CededAlaeChange, 
		0 as GrossIBNRChange, 
		0 as CededIBNRChange, 
		SUM(CAST(Accrued_GrossIBNR as FLOAT)) as Accrued_GrossIBNR, 
		0 as Accrued_CededIBNR, 
		0 as LossPickPercentageCeded, 
		ICP as TransactionICP, 
		Sol2Key,
		catcode,
		LloydsFlag,
		ContractNumber,

		SUM(WrittenPremOrig) as WrittenPremOrig,
		SUM(UeprOrig) as UeprOrig,
		SUM(EarnedPremOrig) as EarnedPremOrig, 
		0 as EarnCededPremOrig, 
		SUM(PaidLossOrig) as PaidLossOrig,
		SUM(PaidExpOrig) as PaidExpOrig, 
		SUM(PaidLAEOrig) as PaidLAEOrig,
		0 as PaidLossCededOrig,
		0 as PaidExpCededOrig,
		0 as PaidLAECededOrig,
		SUM(ReserveOrig) as ReserveOrig,
		SUM(ReserveExpOrig) as ReserveExpOrig,
		0 as ReserveCededOrig,
		0 as ReserveExpCededOrig,
		SUM(NoClaimRebatePremCreditOrig) as NoClaimRebatePremCreditOrig,
		0 as IBNR_GrossLossChangeOrig, 
		0 as IBNR_GrossAlaeChangeOrig, 
		0 as IBNR_CededLossChangeOrig, 
		0 as IBNR_CededAlaeChangeOrig, 
		0 as GrossIBNRChangeOrig, 
		0 as CededIBNRChangeOrig, 
		SUM(CAST(Accrued_GrossIBNROrig as FLOAT)) as Accrued_GrossIBNROrig, 
		0 as Accrued_CededIBNROrig,
		MBU,
		GD1, 
		L01,
		L02,
		L03,
		L04,
		L05, 
		L06, 
		l07, 
		l09,
		L10, 
		RPTCURR1_CD,
		RPTCURR2_CD

	FROM
		#tmpFinalMonthlyIBNR M 
        LEFT JOIN (SELECT distinct	R.K1CURRENCY_CODE, R.TIRS_CURRENCY_CODE FROM EDW_PREPROD.dbo.EDW_TIRS_ROE R) R
		on M.TIRS_ORIG_CURR_CD COLLATE DATABASE_DEFAULT =R.TIRS_CURRENCY_CODE COLLATE DATABASE_DEFAULT 
	GROUP BY
		SunBranchCode, 
		InsurerCode, 
		ReportingOffice,
		K1CURRENCY_CODE,
		Sun_T2_Code, 
		ISNULL(ActuarialLOB,'Uncoded'), 
		YearOfAccount, 
		ASLOB, 
		AccidentYear, 
		OnShoreFlag,
		T9_PropCasualtyFlag,
		LossPickPercentage, 
		ULAEPercentage, 
		IBNR_LossPercentage, 
		IBNR_AlaePercentage, 
		ICP,
		ContractNumber,
		LloydsFlag,
		PolicySource,
		Sol2Key,
		catcode,
		MBU,
		GD1, 
		L01,
		L02,
		L03,
		L04,
		L05, 
		L06, 
		l07, 
		l09,
		L10, 
		RPTCURR1_CD,
		RPTCURR2_CD

		
		
	UPDATE
		ibnr.dbo.IBNR_WorkTable_Monthly_Final_RI
	SET	-- Accrued_GrossIBNR - ReserveExpUSD-ReserveUSD-PaidLossUSD-PaidLAEUSD-PaidExpUSD
		GrossIBNRChange=ISNULL(Accrued_GrossIBNR,0) - ISNULL(PaidLossUSD,0) - ISNULL(PaidLaeUSD,0) - /*ISNULL(PaidExpUSD,0) -*/ ISNULL(ReserveUSD,0) - ISNULL(ReserveExpUSD,0),
		CededIBNRChange=ISNULL(Accrued_CededIBNR,0) - ISNULL(PaidLossCededUSD,0) - ISNULL(PaidLaeCededUSD,0) - ISNULL(PaidExpCededUSD,0) - ISNULL(ReserveCededUSD,0) - ISNULL(ReserveExpCededUSD,0),
		GrossIBNRChangeOrig=ISNULL(Accrued_GrossIBNROrig,0) - ISNULL(PaidLossOrig,0) - ISNULL(PaidLAEOrig,0) - /*ISNULL(PaidExpUSD,0) -*/ ISNULL(ReserveOrig,0) - ISNULL(ReserveExpOrig,0),
		CededIBNRChangeOrig=ISNULL(Accrued_CededIBNROrig,0) - ISNULL(PaidLossCededOrig,0) - ISNULL(PaidLAECededOrig,0) - ISNULL(PaidExpCededOrig,0) - ISNULL(ReserveCededOrig,0) - ISNULL(ReserveExpCededOrig,0)
	WHERE
		SunPeriod=@Period
		AND [ReportingOffice] != 'FIRV'


---update CEDED IBNR for FWW flip the sign of gross



	INSERT INTO 
		ibnr.dbo.IBNR_WorkTable_Monthly_Final_RI
		(
		SunPeriod, 
		PolicySource, 
		Sun_T1_Code, 
		OrigCurCode,
		TransactionBranchCode, 
		TransactionInsurerCode, 
		ReportingOffice,
		Sun_T2_Code, 
		ActuarialLOB, 
		YearOfAccount, 
		AssumedDirectFlag, 
		TransactionASLOB, 
		AccidentYear, 
		OnShoreFlag,
		T9_PropCasualtyFlag,
		WrittenPremUSD,
		UeprUSD,
		EarnPremUSD, 
		EarnCededPremUSD, 
		PaidLossUSD,
		PaidExpUSD, 
		PaidLAEUSD,
		PaidLossCededUSD,
		PaidExpCededUSD, 
		PaidLAECededUSD,
		ReserveUSD,
		ReserveExpUSD,
		ReserveCededUSD,
		ReserveExpCededUSD,
		NoClaimRebatePremCreditUSD,
		LossPickPercentage, 
		ULAEPercentage, 
		IBNR_LossPercentage, 
		IBNR_AlaePercentage, 
		IBNR_GrossLossChange, 
		IBNR_GrossAlaeChange, 
		IBNR_CededLossChange, 
		IBNR_CededAlaeChange, 
		GrossIBNRChange, 
		CededIBNRChange, 
		Accrued_GrossIBNR, 
		Accrued_CededIBNR, 
		LossPickPercentageCeded, 
		TransactionICP, 
		Sol2Key,
		catcode,
		LloydsFlag,
		ContractNumber,

		WrittenPremOrig,
		UeprOrig,
		EarnPremOrig, 
		EarnCededPremOrig, 
		PaidLossOrig,
		PaidExpOrig, 
		PaidLAEOrig,
		PaidLossCededOrig,
		PaidExpCededOrig, 
		PaidLAECededOrig,
		ReserveOrig,
		ReserveExpOrig,
		ReserveCededOrig,
		ReserveExpCededOrig,
		NoClaimRebatePremCreditOrig,
		IBNR_GrossLossChangeOrig,
		IBNR_GrossAlaeChangeOrig,
		IBNR_CededLossChangeOrig,
		IBNR_CededAlaeChangeOrig,
		GrossIBNRChangeOrig,
		CededIBNRChangeOrig,
		Accrued_GrossIBNROrig,
		Accrued_CededIBNROrig,

		MBU,
		GD1, 
		L01,
		L02,
		L03,
		L04,
		L05, 
		L06, 
		l07, 
		l09,
		L10, 
		RPTCURR1_CD,
		RPTCURR2_CD
		)

	 

		SELECT  SunPeriod, 
		PolicySource, 
		Sun_T1_Code, 
		OrigCurCode,
		TransactionBranchCode, 
		TransactionInsurerCode, 
		ReportingOffice,
		Sun_T2_Code, 
		IBNR.ActuarialLOB, 
		YearOfAccount, 
		AssumedDirectFlag, 
		TransactionASLOB, 
		AccidentYear, 
		OnShoreFlag,
		T9_PropCasualtyFlag,
		WrittenPremUSD,
		UeprUSD,
		EarnPremUSD, 
		EarnCededPremUSD, 
		PaidLossUSD,
		PaidExpUSD, 
		PaidLAEUSD,
		PaidLossCededUSD,
		PaidExpCededUSD, 
		PaidLAECededUSD,
		ReserveUSD,
		ReserveExpUSD,
		ReserveCededUSD,
		ReserveExpCededUSD,
		NoClaimRebatePremCreditUSD,
		LossPickPercentage, 
		ULAEPercentage, 
		IBNR_LossPercentage, 
		IBNR_AlaePercentage, 
		IBNR_GrossLossChange, 
		IBNR_GrossAlaeChange, 
		IBNR_CededLossChange, 
		IBNR_CededAlaeChange, 
		0.00, 
		-ISNULL(GrossIBNRChange,0),
		Accrued_GrossIBNR, 
		Accrued_CededIBNR, 
		LossPickPercentageCeded, 
		TransactionICP, 
		Sol2Key,
		catcode,
		LloydsFlag,
		t.CEDED_CONTRACT_NBR,

		WrittenPremOrig,
		UeprOrig,
		EarnPremOrig, 
		EarnCededPremOrig, 
		PaidLossOrig,
		PaidExpOrig, 
		PaidLAEOrig,
		PaidLossCededOrig,
		PaidExpCededOrig, 
		PaidLAECededOrig,
		ReserveOrig,
		ReserveExpOrig,
		ReserveCededOrig,
		ReserveExpCededOrig,
		NoClaimRebatePremCreditOrig,
		IBNR_GrossLossChangeOrig,
		IBNR_GrossAlaeChangeOrig,
		IBNR_CededLossChangeOrig,
		IBNR_CededAlaeChangeOrig,
		0.00,
		- isnull(GrossIBNRChangeOrig,0),
		Accrued_GrossIBNROrig,
		Accrued_CededIBNROrig,

		IBNR.MBU,
		IBNR.GD1, 
		IBNR.L01,
		IBNR.L02,
		IBNR.L03,
		IBNR.L04,
		IBNR.L05, 
		IBNR.L06, 
		IBNR.l07, 
		IBNR.l09,
		IBNR.L10, 
		IBNR.RPTCURR1_CD,
		IBNR.RPTCURR2_CD

		 FROM 
		  
		ibnr.dbo.IBNR_WorkTable_Monthly_Final_RI IBNR 
		INNER JOIN (SELECT TOP 1 CEDED_CONTRACT_NBR,CONTRACT_NBR  FROM  EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING WHERE RPT_OFC_NM ='FFWW' AND TIRS_UW_ASSM_CEDED_NAME ='Assumed' AND @Reg_Date =reg_date )T ON  IBNR.ContractNumber =T.CONTRACT_NBR COLLATE Latin1_General_CI_AI
		 
	WHERE
	  ReportingOffice ='FFWW'   AND IBNR.SunPeriod =@Period;


	--Import FIRV values directly from TIRS - we should have rows ready to update

	WITH iwmfr AS (
		-- The final IBNR table may contain multiple rows for the same logical group 
		-- (defined by ContractNumber, L04, OrigCurCode, SunPeriod, AccidentYear, TransactionASLOB),
		-- especially when different L07 codes exist for the same treaty and period.
		-- This can lead to multiple rows being updated during the final IBNR calculation, which is not correct.
		-- To prevent this, the CTE ranks rows within each group using a weighted ordering based on premium and loss metrics:
		-- ABS(WrittenPremUSD) + ABS(UeprUSD) + ABS(EarnPremUSD) + ABS(EarnCededPremUSD) + ABS(PaidLossUSD)
		-- Only the top-ranked row (_rn = 1) is updated with IBNR values, ensuring consistent and non-duplicated updates.
	SELECT *
		,_rn = ROW_NUMBER() OVER (
			PARTITION BY [ContractNumber],
			 [L04],
			 [OrigCurCode],
			 [SunPeriod],
			 [AccidentYear],
			 [TransactionASLOB] ORDER BY ABS(WrittenPremUSD) + ABS(UeprUSD) + ABS(EarnPremUSD) + ABS(EarnCededPremUSD) + ABS(PaidLossUSD) DESC
		)
	FROM ibnr.dbo.IBNR_WorkTable_Monthly_Final_RI
	WHERE [ReportingOffice] = 'FIRV'
		AND [SunPeriod] = @Period
	)
	UPDATE 	iwmfr
	SET		[Accrued_GrossIBNR] = firv.[Assumed_IBNR_End] * firv.[xch_rt_end],
			[Accrued_GrossIBNROrig] = firv.[Assumed_IBNR_End],
			[Accrued_CededIBNR] = firv.[Ceded_IBNR_End] * firv.[xch_rt_end], 
			[Accrued_CededIBNROrig] =  firv.[Ceded_IBNR_End],
			[GrossIBNRChange] = ((firv.[Assumed_IBNR_End] - firv.[Assumed_IBNR_Beg]) * firv.[xch_rt_end]),
			[CededIBNRChange] = ((firv.[Ceded_IBNR_End] - firv.[Ceded_IBNR_Beg]) * firv.[xch_rt_end]),
			[GrossIBNRChangeOrig] = (firv.[Assumed_IBNR_End] - firv.[Assumed_IBNR_Beg]),
			[CededIBNRChangeOrig] = (firv.[Ceded_IBNR_End] - firv.[Ceded_IBNR_Beg])
 
	 
	 
	FROM	iwmfr
	LEFT JOIN -- LEFT because FIRV records without IBNR in TIRS should be NULL
	(
		SELECT	CONVERT(CHAR(5), tm.[trty_no]) + CONVERT(CHAR(4), tm.[und_yr]) COLLATE DATABASE_DEFAULT [ContractNumber],
				tm.[und_yr],
				am.[ASLOB] COLLATE DATABASE_DEFAULT [ASLOB],
				xrend.[curr_iso_cd] COLLATE DATABASE_DEFAULT [curr_iso_cd], 
				xrend.[xch_rt] [xch_rt_end],
				solII.solvency_II_regulatory_key,
				SUM(CASE detl.[assumed_ceded_flg] WHEN 'A' THEN detl.[rpt_ibnr_beg] ELSE 0.0 END) [Assumed_IBNR_Beg], 
				SUM(CASE detl.[assumed_ceded_flg] WHEN 'C' THEN detl.[rpt_ibnr_beg] ELSE 0.0 END) [Ceded_IBNR_Beg], 
				SUM(CASE detl.[assumed_ceded_flg] WHEN 'A' THEN detl.[rpt_ibnr_end] ELSE 0.0 END) [Assumed_IBNR_End], 
				SUM(CASE detl.[assumed_ceded_flg] WHEN 'C' THEN detl.[rpt_ibnr_end] ELSE 0.0 END) [Ceded_IBNR_End]
		FROM	[SRC_TIRS_DB].[dbo].[trty_master] tm 
		JOIN	[SRC_TIRS_DB].[dbo].[xrf_rpt_ofc] ro ON tm.[rpt_ofc_cd] = ro.[rpt_ofc_cd]
		JOIN	[SRC_TIRS_DB].[dbo].[m_detl_oc] detl ON detl.[trty_key] = tm.[trty_key]
		JOIN	[SRC_TIRS_DB].[dbo].[xrf_curr_cds] xrend ON detl.[curr_cd] = xrend.[curr_cd] AND detl.[reg_dt] = xrend.[xch_rt_dt]
		LEFT JOIN	[SRC_TIRS_DB].[dbo].[xrf_lob_cds] lob on lob.[lob_cd] = detl.[pr_cls_cd]
		LEFT JOIN	[SRC_TIRS_DB].[dbo].[xrf_annl_stmt_line] aslob on lob.[annl_stmt_key] = aslob.[annl_stmt_key]
	    LEFT outer JOIN SRC_TIRS_DB.dbo.xrf_sub_dept_cds AS sd ON tm.sub_dept_key = sd.sub_dept_key
		LEFT JOIN	[EDW_STAGING].[dbo].[TIRS_ASLOBCodeMapping] AM  on AM.[pro_xol_flg] = tm.[pro_xol_flg] COLLATE Latin1_General_CI_AI AND am.[annl_stmt_ln] = aslob.[annl_stmt_ln] COLLATE Latin1_General_CI_AI
		LEFT OUTER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_etl solII on	solII.source='TIRS' and  solII.assumed_or_direct = 'Assumed'
						and isnull(solII.branch_name,'') collate Latin1_General_CI_AI =				isnull(RO.rpt_ofc_nm,'') 
						and isnull(solII.product_group_name,'')collate Latin1_General_CI_AI =		isnull(sd.division_nm,'') 
						and isnull(solII.product_department_name,'') collate Latin1_General_CI_AI =	isnull(sd.dept_nm,'') 
						and isnull(solII.sub_product,'')  collate Latin1_General_CI_AI=				isnull(Sd.sub_dept_nm,'') 
						and isnull(solII.lob_name,'')collate Latin1_General_CI_AI=					isnull(lob.desc_txt,'') 
						and isnull(solII.prorata_or_xol,'') collate Latin1_General_CI_AI=			isnull(case when TM.pro_xol_flg ='X' then 'XOL' else 'Pro Rata' END ,'')  
						and isnull(solII.treaty_or_fav,'') collate Latin1_General_CI_AI =			isnull(CASE WHEN TM.trty_or_fac_flg='F' then 'FAC' else 'Treaty' end ,'') 
						and isnull(solII.property_or_casualty,'') collate Latin1_General_CI_AI=  	isnull(case when sd.division_nm like '%property%' then 'PROPERTY' when sd.division_nm like '%marine%' then 'PROPERTY'  else 'CASUALTY' END,'')
						and isnull(solII.is_lloyds,'')collate Latin1_General_CI_AI= isnull(case when  RO.rpt_ofc_nm like '%lloyd%' then 'Lloyds' else 'Non-Lloyds' end,'')
						and isnull(solII.transaction_ASLOB_code,'')collate Latin1_General_CI_AI= isnull(aslob.annl_stmt_ln,'')
						AND COALESCE(solII.InceptionFrom, tm.inception_dt, '1 Jan 1900') <= COALESCE(tm.inception_dt, '1 Jan 1900')
						AND COALESCE(solII.InceptionTo, tm.inception_dt, '1 Jan 1900') >= COALESCE(tm.inception_dt, '1 Jan 1900')
		WHERE	detl.[reg_dt] = @Reg_Date
		AND		ro.[rpt_ofc_nm] = 'FIRV'
		GROUP BY tm.[trty_no], 
				tm.[und_yr],
				am.[ASLOB],
				xrend.[curr_iso_cd],
				solII.solvency_II_regulatory_key,
				xrend.[xch_rt]
	) firv ON firv.[ContractNumber] = iwmfr.[ContractNumber]
			AND	firv.[curr_iso_cd] = iwmfr.[OrigCurCode]
			AND firv.[und_yr] = iwmfr.[AccidentYear]
			AND firv.[ASLOB] = iwmfr.[TransactionASLOB]
			AND ISNULL(firv.solvency_II_regulatory_key,0) =iwmfr.Sol2Key
	WHERE	iwmfr.[ReportingOffice] = 'FIRV'
	AND		iwmfr.[SunPeriod] = @Period
	AND 	iwmfr.[_rn] = 1

	--WITH IBNR AS (
	--	SELECT   ActuarialLOB, YearOfAccount,SUM(GrossIBNRChange) GrossIBNRChange  FROM IBNR.dbo.IBNR_WorkTable_Monthly_Final_RI
	--	WHERE 1=1
	--	AND SunPeriod='2015003'
	--	AND LloydsFlag=0
	--	GROUP BY  ActuarialLOB, YearOfAccount
	--)

	--,ITD_PREM AS (
	--	SELECT m.ActuarialLob,U.UNDERWRITING_YEAR, SUM(ISNULL(U.SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD,0)) - SUM(ISNULL(U.SUMMABLE_UEPR_USD,0))- SUM(ISNULL(u.SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD,0)) AS Earn 
	--	FROM EDW_PREPROD..RS_TIRS_UNDERWRITING U 
	--	LEFT JOIN EDW_PREPROD..MAP_CONTRACT_EDW M 
	--	ON M.CONTRACT_NBR=U.CONTRACT_NBR AND M.cntrct_SEC='$NOOID'
	--	WHERE U.reg_date >='2015/03/01'
	--	GROUP BY m.ActuarialLob,U.UNDERWRITING_YEAR
	--)
	--,ITD_RBT AS (
	--	SELECT m.ActuarialLob,U.UNDERWRITING_YEAR, SUM(U.SUMMABLE_NO_CLM_RBT_USD) RBT_USD
	--	FROM EDW_PREPROD..RS_TIRS_CLAIMS U LEFT JOIN EDW_PREPROD..MAP_CONTRACT_EDW M 
	--	ON M.CONTRACT_NBR=U.CONTRACT_NBR AND M.cntrct_SEC='$NOOID'
	--	WHERE U.reg_date >='2015/03/01'
	--	GROUP BY  m.ActuarialLob,U.UNDERWRITING_YEAR
	--)
	


	--,ITD_EARN AS (
	--	SELECT P.ActuarialLob, P.UNDERWRITING_YEAR, SUM(P.Earn-ISNULL(R.RBT_USD,0)) AS ITD_EARNING_USD FROM ITD_PREM P 
	--	LEFT JOIN ITD_RBT R ON P.ActuarialLob=R.ActuarialLob AND P.UNDERWRITING_YEAR=R.ActuarialLob AND P.UNDERWRITING_YEAR=R.UNDERWRITING_YEAR
	--	GROUP BY  P.ActuarialLob, P.UNDERWRITING_YEAR
	--)



	--,non_lloyds AS 
	--(
	--	SELECT I.ActuarialLOB, I.YearOfAccount, SUM(I.GrossIBNRChange/NULLIF(E.ITD_EARNING_USD,0)) AS loss_pick 
	--	FROM IBNR I LEFT JOIN ITD_EARN E ON
	--	 E.ActuarialLob=I.ActuarialLOB  COLLATE DATABASE_DEFAULT
	--	AND E.UNDERWRITING_YEAR=I.YearOfAccount
	--	GROUP BY I.ActuarialLOB, I.YearOfAccount
	--)


	--UPDATE IBNR.dbo.IBNR_WorkTable_Monthly_Final_RI SET CalculatedLossPick=N.loss_pick, GrossIBNRChangeAllocated= ISNULL(EarnPremUSD * N.loss_pick, 0)
	--, GrossIBNRChangeAllocatedOrig=ISNULL(EarnPremOrig * N.loss_pick,0) 
	--FROM  IBNR.dbo.IBNR_WorkTable_Monthly_Final_RI R LEFT JOIN non_lloyds N ON R.ActuarialLOB=N.ActuarialLOB AND R.YearOfAccount=N.YearOfAccount
	--WHERE SunPeriod='2015003'
	 
	-- SELECT ActuarialLOB, YearOfAccount,CalculatedLossPick, SUM(EarnPremUSD)EarnPremUSD, SUM(GrossIBNRChange)GrossIBNRChange, SUM(GrossIBNRChangeAllocated)GrossIBNRChangeAllocated 
	-- FROM IBNR.dbo.IBNR_WorkTable_Monthly_Final_RI WHERE ActuarialLOB='Bermuda RI - Property Cat'
	-- 	and SunPeriod='2015003'
	--	GROUP BY ActuarialLOB, YearOfAccount,CalculatedLossPick
	--	ORDER BY YearOfAccount

	--		 SELECT ActuarialLOB, ContractNumber, EarnPremUSD, YearOfAccount,CalculatedLossPick, GrossIBNRChange, PaidLossUSD, ReserveUSD
	--		 FROM IBNR.dbo.IBNR_WorkTable_Monthly_Final_RI WHERE ActuarialLOB='Bermuda RI - Property Cat'
	-- 	and SunPeriod='2015003'
	--	AND YearOfAccount='2008'
	


	-- Calcuate the LOSS/ALAE Amounts for Gross and Ceded
	UPDATE
		ibnr.dbo.IBNR_WorkTable_Monthly_Final_RI
	SET
		IBNR_GrossLossChange=GrossIBNRChange * IBNR_LossPercentage,
		IBNR_GrossAlaeChange=GrossIBNRChange * IBNR_AlaePercentage,
		IBNR_CededLossChange=CededIBNRChange * IBNR_LossPercentage,
		IBNR_CededAlaeChange=CededIBNRChange * IBNR_AlaePercentage,

		IBNR_GrossLossChangeOrig=GrossIBNRChangeOrig * IBNR_LossPercentage,
		IBNR_GrossAlaeChangeOrig=GrossIBNRChangeOrig * IBNR_AlaePercentage,
		IBNR_CededLossChangeOrig=CededIBNRChangeOrig * IBNR_LossPercentage,
		IBNR_CededAlaeChangeOrig=CededIBNRChangeOrig * IBNR_AlaePercentage
	WHERE
		SunPeriod=@Period
		

		
		--DROP TABLE #mapping
		DROP TABLE #tmpFinalMonthlyIBNR
		DROP TABLE #tmpEarnedPremYTD
		 DROP TABLE #tmpFinalMonthlyIBNRFIRV 
		 
 END