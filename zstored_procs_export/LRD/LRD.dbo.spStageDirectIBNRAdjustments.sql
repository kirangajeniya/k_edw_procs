-- Database: LRD
-- Schema: dbo
-- Procedure: spStageDirectIBNRAdjustments


CREATE PROCEDURE dbo.spStageDirectIBNRAdjustments
	@ReportingYear INT,
	@AllocationSource VARCHAR(15),
	@AdjustmentDesc VARCHAR(100),
	@SunPeriodCutOff VARCHAR(2) = '12'
AS 

BEGIN

-- This process is used to create the FX offsets for OSLR that impact the IBNR balance as per Max Chiao
-- The difference between the EDW USD amount versus calculated USD via OSLR montly movenemtn in orig * monthly GL rate
-- Allocate that difference as IBNR for the LRD process as an adjustment to the IBNR

SET NOCOUNT ON

DECLARE @Period VARCHAR(10)=CAST(@ReportingYear AS VARCHAR(4)) + '0' + COALESCE(@SunPeriodCutOff,'12' ) -- For LRD purposes it will always be a year end for the reporting but if a trial run is done before we have year end data use that period instead
DECLARE @Period_QTR_End VARCHAR(10)		
SET @Period_QTR_End=REPLACE(@Period,'/','0')

DECLARE @Period_End VARCHAR(10)	
SET @Period_End=LEFT(@Period_QTR_End,4) + 'M' + RIGHT(@Period_QTR_End,2)

SELECT 
	CASE WHEN CLAIM_SOURCE='iVOS' THEN 'DRAGON' ELSE CLAIM_SOURCE END as POLICYSOURCE,
	CASE  
		WHEN RSC.TRANSACTION_INS_CD='DNA' AND POL.RISK_LOC_CTRY_NAME='CANADA' AND MAP_DRG_ACT_LOB.RESERVEGROUP IS NOT NULL AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y' THEN MAP_DRG_ACT_LOB.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
		WHEN POLICY_SOURCE='DRAGON' AND MAP_DRG_ACT_LOB.RESERVEGROUP IS NOT NULL AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y' THEN MAP_DRG_ACT_LOB.RESERVEGROUP COLLATE DATABASE_DEFAULT 
		ELSE ATT_POL.ACTUARIAL_LOB COLLATE DATABASE_DEFAULT
	END  as ActuarialLOB,
	ISNULL(CAST(YEAR(CLM.DT_LOSS_FROM) as VARCHAR(10)),'Uncoded') as AccidentYear,
	CASE WHEN POLICY_SOURCE='DRAGON' THEN RSC.TRANSACTION_INS_CD ELSE POL.INSRD_CD END  as InsurerCode,
	POL.BRANCH_CD BranchCode,
	ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X') as Sun_T1_Code,
	CASE
		WHEN POL.PLCY_NBR='P000075' THEN 'GEN'
		WHEN POL.PLCY_NBR IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD IN ('RET') THEN 'RET'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD ='ENER' THEN 'ENER'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD ='TRSM' THEN 'TRSM'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD ='FGP' THEN 'FGP'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POLICY_SOURCE='DRAGON' THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ACTUARIAL_LOB LIKE '%Property%' THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ACTUARIAL_LOB LIKE '% GP%' THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ACTUARIAL_LOB LIKE '%Energy%' THEN 'ENER'
		ELSE POL.PLCY_PROD_DEPT_CD 
	END	COLLATE DATABASE_DEFAULT as Sun_T2_Code,
	CAST(CASE WHEN ISNULL(POL.RISK_LOC_ST_CD, '-9999')='Not classified at this level' THEN '-9999' ELSE ISNULL(POL.RISK_LOC_ST_CD, '-9999') END as VARCHAR(30)) StateCode,
	CURR.OLD_ORIG_CURR_CD as CurrencyCode,
	CASE WHEN CLM.LVL1_CAT_CD<>'-9999' THEN CLM.LVL1_CAT_CD
				 WHEN CLM.LVL2_CAT_CD<>'-9999' THEN CLM.LVL2_CAT_CD
				ELSE '-9999'
		END as CatCode,
	RSC.CLM_TXN_ASLOB as ASLOB,
	REPLACE(CLM_PERIOD.MONTH_CODE,'M','/') as ReportingPeriod,
	SUM(RSC.CLM_PD_USD) as ClaimPaidUSD,
	SUM(RSC.CLM_PD_RI_USD) as ClaimPaidRIUSD,
	SUM(RSC.CLM_RES_USD) as ClaimReserveUSD,
	SUM(RSC.CLM_RES_ORIG) as ClaimReserveUSD_FX,
	SUM(RSC.CLM_RES_ORIG) as ClaimReserveORIG,
	SUM(RSC.CLM_RES_RI_USD) as ClaimReserve_RI_USD,
	SUM(RSC.CLM_RES_RI_ORIG) as ClaimReserve_RI_USD_FX,
	isnull(ATT_POL.AwwFlag,'N') as AwwFlag, 
    isnull(ATT_POL.MasterAffiliateFlag,'-9999') as MasterAffiliateFlag,
    CAST(CASE WHEN POL.BRCH_GRP_NAME = 'USA' THEN 'USA' WHEN Pol.BRCH_GRP_NAME='Bermuda' AND POL.PLCY_PROD_DEPT_CD<>'C9' THEN 'USA' ELSE 'INT' END as VARCHAR(10)) as MasterRegion,
	CAST(NULL AS VARCHAR(15)) as	 AllocationSource
INTO 
	#IBNR_WorkTable_ITD_Temp
FROM 
	EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RSC INNER JOIN 
	EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON CLM.BE_ID=RSC.CLM_SECT_OID INNER JOIN
	EDW_PREPROD.dbo.MAP_TIME CLM_PERIOD ON RSC.REPORTING_DAY__OID=CLM_PERIOD.BE_ID INNER JOIN
	EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID INNER JOIN
	EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY CURR ON RSC.ORIG_ORIG_CURR_OID=CURR.BE_ID AND CURR.END_DATE='12/31/9999' INNER JOIN
	EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL ON POL.MSTR_PLCY_CD=ATT_POL.MSTR_PLCY_CD INNER JOIN
	EDW_PREPROD.dbo.ATT_AMOUNT_RETAINED_FLAG RET ON RSC.AMOUNT_RETAINED_FLAG_OID=RET.BE_ID AND RET.END_DATE='12/31/9999' LEFT OUTER JOIN
	EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE MAP_DRG_ACT_LOB ON RSC.FINPRODGROUP=MAP_DRG_ACT_LOB.FINANCIAL_PRODUCT_GRP COLLATE DATABASE_DEFAULT LEFT OUTER JOIN
	IBNR.map.TransactionInsurer MapInsurer ON POL.INSRD_CD=MapInsurer.TransactionInsurerCode COLLATE database_default
	--EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES FX ON REPLACE(CLM_PERIOD.MONTH_CODE,'M','/')=FX.JoinMonth collate DATABASE_DEFAULT AND CURR.ORIG_CURR_CD=FX.CurrencyCode  collate DATABASE_DEFAULT
WHERE
		CLM_PERIOD.MONTH_CODE <= @Period_End 
		AND RET.BE_NAME='Not Retained'
		AND POL.INSRD_CD NOT in ('AWAL','AWLL')
GROUP BY
	CASE WHEN CLAIM_SOURCE='iVOS' THEN 'DRAGON' ELSE CLAIM_SOURCE END,
	CASE  
		WHEN RSC.TRANSACTION_INS_CD='DNA' AND POL.RISK_LOC_CTRY_NAME='CANADA' AND MAP_DRG_ACT_LOB.RESERVEGROUP IS NOT NULL AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y' THEN MAP_DRG_ACT_LOB.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
		WHEN POLICY_SOURCE='DRAGON' AND MAP_DRG_ACT_LOB.RESERVEGROUP IS NOT NULL AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y' THEN MAP_DRG_ACT_LOB.RESERVEGROUP COLLATE DATABASE_DEFAULT 
		ELSE ATT_POL.ACTUARIAL_LOB COLLATE DATABASE_DEFAULT
	END,
	ISNULL(CAST(YEAR(CLM.DT_LOSS_FROM) as VARCHAR(10)),'Uncoded'),
	CASE WHEN POLICY_SOURCE='DRAGON' THEN RSC.TRANSACTION_INS_CD ELSE POL.INSRD_CD END,
	POL.BRANCH_CD ,
	ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X')  ,
	CASE
		WHEN POL.PLCY_NBR='P000075' THEN 'GEN'
		WHEN POL.PLCY_NBR IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD IN ('RET') THEN 'RET'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD ='ENER' THEN 'ENER'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD ='TRSM' THEN 'TRSM'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD ='FGP' THEN 'FGP'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POLICY_SOURCE='DRAGON' THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ACTUARIAL_LOB LIKE '%Property%' THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ACTUARIAL_LOB LIKE '% GP%' THEN 'GEN'
		WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ACTUARIAL_LOB LIKE '%Energy%' THEN 'ENER'
		ELSE POL.PLCY_PROD_DEPT_CD 
	END	COLLATE DATABASE_DEFAULT,
	CAST(CASE WHEN ISNULL(POL.RISK_LOC_ST_CD, '-9999')='Not classified at this level' THEN '-9999' ELSE ISNULL(POL.RISK_LOC_ST_CD, '-9999') END as VARCHAR(30)),
	RSC.CLM_TXN_ASLOB,
	CURR.OLD_ORIG_CURR_CD,
	REPLACE(CLM_PERIOD.MONTH_CODE,'M','/'),
	CASE WHEN CLM.LVL1_CAT_CD<>'-9999' THEN CLM.LVL1_CAT_CD
				 WHEN CLM.LVL2_CAT_CD<>'-9999' THEN CLM.LVL2_CAT_CD
				ELSE '-9999'
	END,
	isnull(ATT_POL.AwwFlag,'N'), 
    isnull(ATT_POL.MasterAffiliateFlag,'-9999'),
    CAST(CASE WHEN POL.BRCH_GRP_NAME  = 'USA' THEN 'USA' WHEN Pol.BRCH_GRP_NAME='Bermuda' AND POL.PLCY_PROD_DEPT_CD<>'C9' THEN 'USA' ELSE 'INT' END as VARCHAR(10))


	UPDATE 
		#IBNR_WorkTable_ITD_Temp
	SET
		ClaimReserveUSD_FX= CASE WHEN FX.ExchangeRate IS NULL THEN ClaimReserveUSD ELSE ClaimReserveUSD_FX * FX.ExchangeRate END ,
		ClaimReserve_RI_USD_FX= CASE WHEN FX.ExchangeRate IS NULL THEN ClaimReserve_RI_USD ELSE ClaimReserve_RI_USD_FX * FX.ExchangeRate END
	FROM
		#IBNR_WorkTable_ITD_Temp T1 LEFT OUTER JOIN
		EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES FX ON 
			T1.ReportingPeriod=FX.JoinMonth COLLATE DATABASE_DEFAULT AND 
			T1.CurrencyCode=FX.CurrencyCode  COLLATE DATABASE_DEFAULT	


    
	-- UPDATE the Allocation Source
	UPDATE 
		#IBNR_WorkTable_ITD_Temp
	SET
		AllocationSource=LookupAllocSource.AllocationSource
	FROM
		#IBNR_WorkTable_ITD_Temp Main OUTER APPLY
		(
			SELECT * FROM IBNR.dbo.GetAllocationSource (InsurerCode,BranchCode,PolicySource , ISNULL(AwwFlag,'N'), MasterRegion, Sun_T2_Code)  
		) LookupAllocSource

		

	SELECT 
		@Period_QTR_End AS SunPeriod,
		t1.POLICYSOURCE, 
		ActuarialLOB,	
		AccidentYear,
		ISNULL(T2.SunCatCode,'-9999') AS CatCode,
		BranchCode,
		InsurerCode,
		StateCode,
		ASLOB,
		SUM(ClaimPaidUSD) AS ClaimPaidUSD,
		SUM(ClaimPaidRIUSD) AS ClaimPaidRIUSD,
		SUM(ClaimReserveUSD) AS ClaimReserveUSD, 
		SUM(ClaimReserveUSD_FX) AS ClaimReserveUSD_FX, 
		SUM(ClaimReserve_RI_USD) AS ClaimReserve_RI_USD, 
		SUM(ClaimReserve_RI_USD_FX) AS ClaimReserve_RI_USD_FX,
		AwwFlag, 
		MasterAffiliateFlag,
		MasterRegion,
		AllocationSource
	INTO 
		#IBNR_WorkTable_ITD_Temp2
	FROM 
		#IBNR_WorkTable_ITD_Temp T1 LEFT OUTER JOIN
		IBNR.dbo.CatCode_Mapping T2 
			ON T1.CatCode=T2.EDWCatCode COLLATE DATABASE_DEFAULT
			AND T1.POLICYSOURCE=T2.PolicySource COLLATE DATABASE_DEFAULT
	GROUP BY
		T1.POLICYSOURCE, ActuarialLOB,AccidentYear, ISNULL(T2.SunCatCode,'-9999'),		BranchCode,
		InsurerCode,StateCode,	ASLOB,
		AwwFlag, 
		MasterAffiliateFlag,
		MasterRegion,
		AllocationSource


	-- CLaim reserve fix to align to SunGL Claim Reserve balances as per Peter Cooper table
	INSERT INTO
		#IBNR_WorkTable_ITD_Temp2
		(
		SunPeriod,
		POLICYSOURCE, 
		ActuarialLOB,	
		AccidentYear,
		CatCode,
		BranchCode,
		InsurerCode,
		ClaimPaidUSD,
		ClaimPaidRIUSD,
		ClaimReserveUSD, 
		ClaimReserveUSD_FX, 
		ClaimReserve_RI_USD, 
		ClaimReserve_RI_USD_FX,
		AwwFlag, 
		MasterAffiliateFlag,
		MasterRegion,
		AllocationSource
		)
	SELECT
		@Period_QTR_End,
		PolicySource, 
		ActuarialLOB,	
		AccidentYear,
		'-9999',
		BranchCode,
		InsurerCode,
		0 AS ClaimPaidUSD,
		0 AS ClaimPaidRIUSD,
		0 AS ClaimReserveUSD, 
		SUM(ClaimReserveUSD) AS ClaimReserveUSD_FX, 
		0 AS ClaimReserve_RI_USD, 
		SUM(ClaimReserveRIUSD) AS ClaimReserve_RI_USD_FX,
		'N' AS AwwFlag, 
		'-9999' AS MasterAffiliateFlag,
		CASE WHEN BranchCode='BERMUDA' AND Sun_T2_Code<>'C9' THEN 'USA' ELSE 'INT' END AS MasterRegion,
		CASE WHEN BranchCode='BERMUDA' AND Sun_T2_Code<>'C9' THEN 'Genius US' ELSE 'Genius INT' END AS AllocationSource
	FROM 
		IBNR.dbo.Claim_Reserve_Fix_SunGL
	GROUP BY
		PolicySource, 
		ActuarialLOB,	
		AccidentYear,
		BranchCode,
		InsurerCode,
		CASE WHEN BranchCode='BERMUDA' AND Sun_T2_Code<>'C9' THEN 'USA' ELSE 'INT' END ,
		CASE WHEN BranchCode='BERMUDA' AND Sun_T2_Code<>'C9' THEN 'Genius US' ELSE 'Genius INT' END




	-- Check for combined diffs in FX

	SELECT 
		ActuarialLOB,	
		AccidentYear,
		SUM(ClaimReserveUSD) as ClaimReserveUSD, 
		sum(ClaimReserveUSD_FX) as ClaimReserveUSD_FX, 
		SUM(ClaimReserveUSD_FX)-SUM(ClaimReserveUSD) AS GrossFX_Diff,
		-1 * (SUM(ClaimReserve_RI_USD_FX)-SUM(ClaimReserve_RI_USD)) AS CededFX_Diff, -- Ceded is the inverse for the diff
		sum(ClaimReserve_RI_USD) as ClaimReserve_RI_USD, 
		sum(ClaimReserve_RI_USD_FX) as ClaimReserve_RI_USD_FX,
		AllocationSource
	INTO #tmpFinalCombined
	FROM
		#IBNR_WorkTable_ITD_Temp2 
	WHERE
		AllocationSource=@AllocationSource
	GROUP BY
		PolicySource, 
		ActuarialLOB,
		AccidentYear,
		AwwFlag, 
		MasterAffiliateFlag,
		MasterRegion,
		AllocationSource
	having 
		ABS(SUM(ClaimReserveUSD_FX)-SUM(ClaimReserveUSD))>1
		OR ABS(SUM(ClaimReserve_RI_USD_FX)-SUM(ClaimReserve_RI_USD))>1
	ORDER BY 1,2,3
	

	CREATE TABLE #Adjustments_Qtr
		(
		AccidentYear varchar(4) NULL,
		ActuarialLob varchar(50) NULL,
		GrossIBNR money NULL,
		CededIBNR money NULL
		);


	INSERT INTO #Adjustments_Qtr
	SELECT 
		AccidentYear, 
		ActuarialLob,
		GrossFX_Diff AS GrossUltimate, 
		CededFX_Diff AS CededUltimate 
	FROM 
		#tmpFinalCombined
	WHERE 
		Actuariallob NOT LIKE 'US%'	
	ORDER BY 1,2

	DECLARE @AllocationSourceID INT
	SELECT @AllocationSourceID=AllocationSourceID FROM IBNR.map.AllocationSource WHERE AllocationSource=@AllocationSource

	DECLARE @Period_ITD VARCHAR(10)		-- THe last month of the YTD period
	SET @Period_ITD=LEFT(CAST(@Period AS VARCHAR(8)),4) + '/' + RIGHT(CAST(@Period AS VARCHAR(8)),2)


	-- Determine the Act Lobs that are relevant for this allocation
	SELECT 
		ActuarialLob,
		AccidentYear,
		GrossIBNR AS GroupTotal_GrossIBNR,
		CededIBNR AS GroupTotal_CededIBNR
	INTO 
		#ActuarialIBNR
	FROM
		#Adjustments_Qtr 


	-------------------------------------------------------------
	--- BEGIN Addition for Bermuda to remove problem policies
	-------------------------------------------------------------
		SELECT DISTINCT 
			T1.PLCY_NBR , 
			T1.BRANCH_CD  collate database_default BRANCH_CD, 
			T1.INSRD_CD  collate database_default INSRD_CD,
			ISNULL(T2.SIF_OIF,'') collate database_default as OnShoreFlag,
			D6.L6 AS L06,
			L1_Lookup.L1 AS L01,
			L1_Lookup.MBU AS MBU,
			L2_Lookup.L2 AS L02
		INTO 
			#tmpPolicyBranch  
		FROM 
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT T1 INNER JOIN
			EDW_PREPROD.dbo.ATT_PLCY_EDW T2 
				ON T1.PLCY_NBR=T2.PLCY_NBR INNER JOIN
			#ActuarialIBNR ActIBNR 
				ON T2.ACTUARIAL_LOB=ActIBNR.ActuarialLob collate database_default  INNER JOIN
			DM_DataStandard.dbo.DirectL6Mapping D6 ON T1.BRANCH_CD= D6.branchcode COLLATE database_default  OUTER APPLY
			(SELECT L1,MBU FROM EDW_PREPROD.dbo.GET_DirectL1Mapping (T1.INSRD_CD,T1.BRANCH_CD ,T1.RISK_LOC_CTRY_CD)) L1_Lookup   OUTER APPLY
			(SELECT L2 FROM EDW_PREPROD.dbo.GET_DirectL2Mapping (BRANCH_CD,T2.AwwFlag,ASSMD_DIRECT_CD,T1.PLCY_PROD_DEPT_CD)) L2_Lookup
		WHERE 
			T1.BRCH_GRP_NAME='Bermuda'



		SELECT DISTINCT PLCY_NBR collate database_default as CededPolicyNumber , 1 as BermudaRetroFlag INTO #BermudaRetro FROM EDW_PREPROD.dbo.MAP_POLICY_RI WHERE SpecialProcessingCode is not null
	-------------------------------------------------------------
	--- END Addition for Bermuda to remove problem policies
	-------------------------------------------------------------



	-- Create detailed allocation table - based on Policy Source and Allocation Type
	SELECT
		@Period as SunPeriod,
		Earn.PolicySource,
		[Policy Number] as PolicyNumber,
		Earn.CededPolicyNumber,
		YOA as PolicyYear,
		Earn.ActuarialLOB collate database_default   as ActuarialLOB,
		COALESCE(PolBranch.INSRD_CD  collate database_default,Earn.TransactionInsurerCode collate database_default) as TransactionInsurerCode,
		COALESCE(PolBranch.BRANCH_CD collate database_default,Earn.TransactionBranchCode collate database_default) as TransactionBranchCode,
		CASE 
			WHEN USBusinessType='International' THEN 'I'
			WHEN USBusinessType in ('Runoff','Uncoded') THEN 'X'
			WHEN USBusinessType='Brokerage' THEN 'B'
			WHEN USBusinessType='Specialty' THEN 'S'
			WHEN USBusinessType='Reinsurance' THEN 'R'
			ELSE 'X' 
		END  as Sun_T1_Code,
		CASE
			WHEN [Policy Number]='P000075' THEN 'GEN'
			WHEN [Policy Number] IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='ENER' THEN 'ENER'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
			WHEN [Product Department Code]= 'P1' AND Earn.PolicySource='DRAGON' THEN 'GEN'
			WHEN [Product Department Code]= 'P1' AND Earn.ActuarialLOB LIKE '%Property%' THEN 'GEN'
			WHEN [Product Department Code]= 'P1' AND Earn.ActuarialLOB LIKE '% GP%' THEN 'GEN'
			WHEN [Product Department Code]= 'P1' AND Earn.ActuarialLOB LIKE '%Energy%' THEN 'ENER'
			ELSE [Product Department Code] 
		END	collate database_default Sun_T2_Code,
		YEAR(Earn.[Accounting Period Date]) as AccidentYear,
		CASE 
			WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A' 
			WHEN Earn.AssumedDirectFlag='Direct' THEN 'D' 
			WHEN Earn.AssumedDirectFlag IS NULL THEN '' 
			ELSE Earn.AssumedDirectFlag 
		END as AssumedDirectFlag,
 		SUM([Earned Premium (USD)]) as EarnPremUSD,
		CAST(0 as FLOAT) as GroupTotal_EarnedPremUSD,
		CAST(ActIBNR.GroupTotal_GrossIBNR as FLOAT) as GroupTotal_GrossIBNR,
		CAST(0 as FLOAT) as GrossRatio,
		CAST(0 as FLOAT) as GrossIBNR ,
		SUM([Earned Ceded Premium (USD)])  as EarnCededPremUSD,
		CAST(0 as FLOAT) as GroupTotal_EarnedCededPremUSD,
		CAST(ActIBNR.GroupTotal_CededIBNR as FLOAT) as GroupTotal_CededIBNR,	
		CAST(0 as FLOAT) as CededRatio,
		CAST(0 as FLOAT) as CededIBNR,
		EARN.solvency_II_regulatory_key as Sol2Key,
		COALESCE(PolBranch.MBU,Earn.MBU) AS MBU,
		COALESCE(PolBranch.L01,Earn.L01) AS L01, 
		COALESCE(PolBranch.L02,Earn.L02) AS L02,
		L03,
		YEAR(Earn.[Accounting Period Date]) AS L04,
		L05,
		COALESCE(PolBranch.L06,Earn.L06) AS L06, -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
		L07,
		L08,
		L09,
		L10,
		GD1,
		CAST(0 as FLOAT) as GrossLossRatio,
		CAST(0 as FLOAT) as CededLossRatio,
		ISNULL(FinProdGroup,'Uncoded') AS FinProdGroup,
		[Participant Code] AS ParticipantCode
	INTO
		#IBNR_Current_WorkTable
	FROM  
		EARNINGS.dbo.tbl_ep_gp Earn INNER JOIN
		#ActuarialIBNR ActIBNR 
			ON Earn.ActuarialLob=ActIBNR.ActuarialLob collate database_default 
			AND YEAR(Earn.[Accounting Period Date])=ActIBNR.AccidentYear LEFT OUTER JOIN
		#tmpPolicyBranch PolBranch ON Earn.[Policy Number]=PolBranch.PLCY_NBR collate database_default
	WHERE 
		AccountingPeriod<=@Period_ITD
	GROUP BY
		Earn.PolicySource,
		[Policy Number],
		Earn.CededPolicyNumber,
		YOA,
		CASE
			WHEN [Policy Number]='P000075' THEN 'GEN'
			WHEN [Policy Number] IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
			WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='ENER' THEN 'ENER'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
			WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
			WHEN [Product Department Code]= 'P1' AND Earn.PolicySource='DRAGON' THEN 'GEN'
			WHEN [Product Department Code]= 'P1' AND Earn.ActuarialLOB LIKE '%Property%' THEN 'GEN'
			WHEN [Product Department Code]= 'P1' AND Earn.ActuarialLOB LIKE '% GP%' THEN 'GEN'
			WHEN [Product Department Code]= 'P1' AND Earn.ActuarialLOB LIKE '%Energy%' THEN 'ENER'
			ELSE [Product Department Code] 
		END,
		Earn.ActuarialLOB  COLLATE DATABASE_DEFAULT,
		COALESCE(PolBranch.INSRD_CD  collate database_default,Earn.TransactionInsurerCode collate database_default),
		COALESCE(PolBranch.BRANCH_CD collate database_default,Earn.TransactionBranchCode collate database_default) ,
		CASE 
			WHEN USBusinessType='International' THEN 'I'
			WHEN USBusinessType in ('Runoff','Uncoded') THEN 'X'
			WHEN USBusinessType='Brokerage' THEN 'B'
			WHEN USBusinessType='Specialty' THEN 'S'
			WHEN USBusinessType='Reinsurance' THEN 'R'
			ELSE 'X' 
		END ,
		YEAR(Earn.[Accounting Period Date]),
		CASE WHEN Earn.AssumedDirectFlag='Assumed' THEN 'A' 	WHEN Earn.AssumedDirectFlag='Direct' THEN 'D' 	WHEN Earn.AssumedDirectFlag IS NULL THEN '' 	ELSE Earn.AssumedDirectFlag END,
		EARN.solvency_II_regulatory_key,
		CAST(ActIBNR.GroupTotal_GrossIBNR as FLOAT),
		CAST(ActIBNR.GroupTotal_CededIBNR as FLOAT),
		COALESCE(PolBranch.MBU,Earn.MBU) ,
		COALESCE(PolBranch.L01,Earn.L01), 
		COALESCE(PolBranch.L02,Earn.L02),
		L03,
		L04,
		L05,
		COALESCE(PolBranch.L06,Earn.L06), -- Update to use the policy level version of L06 for Branch Code/Actuarial Lob mismaps on changes
		L07,
		L08,
		L09,
		L10,
		GD1,
		ISNULL(FinProdGroup,'Uncoded'),
		[Participant Code]
	HAVING
		(SUM([Earned Premium (USD)]) <>0	OR SUM([Earned Ceded Premium (USD)])<>0)



	-------------------------------------------------------------
	--- BEGIN Addition for Bermuda to remove problem policies
	-------------------------------------------------------------
	-- Exlcude Policies that change companies as this causes 
	-- issues with the policy level allocation process
	-- when calculation quarterly changes due to the transactional nature of the 
	SELECT 
		PolicyNumber,
		TransactionInsurerCode, 
		TransactionBranchCode,
		Sun_t2_Code,
		AccidentYear,
		SUM(EarnPremUSD) as EP,
		SUM(EarnCededPremUSD) as CEP
	INTO 
		#tmpPOL
	FROM 
		#IBNR_Current_WorkTable
	WHERE
		(TransactionBranchCode IN ('BERMUDA','BDA') AND @AllocationSource='Genius US')
		OR 
		(@AllocationSource='Genius Int')
	group by 
		PolicyNumber,
		TransactionInsurerCode, 
		TransactionBranchCode,
		Sun_t2_Code,
		AccidentYear
	HAVING 
		(SUM(EarnPremUSD) <>0 OR	SUM(EarnCededPremUSD)<>0) 
	
	SELECT
		PolicyNumber,AccidentYear
	INTO
		#tmpPolicyExclusions
	FROM	
		#tmpPOL 
	GROUP BY
		PolicyNumber,AccidentYear
	HAVING
		COUNT(0)>1
	-- END OF Policy Exclusions

	DELETE 	#IBNR_Current_WorkTable WHERE PolicyNumber IN (SELECT PolicyNumber FROM #tmpPolicyExclusions)

	-- Added at 2015/06 allocation due to weird codings of these policies between earnings and policy table - excluding until they can be sorted out in EDW
	DELETE #IBNR_Current_WorkTable WHERE PolicyNumber IN ('P001016','P001207','P000277','P001094','P000332','P001154','P000445','P001233','P001270','P001083','P000409',
	'P000289','P001011','P001254','P000398','P000075','P000268','P001009','P001687/001','P001686/001','P001819/001','P000190','P000157','P000162','P000184','P000143','P000567','P000151',
	'P000732','P000161','P000122','P000217','P000621/002','P005086/002','P007382/001','P000681/008')

	-------------------------------------------------------------
	--- END Addition for Bermuda to remove problem policies
	-------------------------------------------------------------

	-------------------------------------------------------------
	--- Ceded allocation exclusions
	-------------------------------------------------------------

	UPDATE 
		#IBNR_Current_WorkTable 
	SET
		EarnCededPremUSD=0
	FROM
		#IBNR_Current_WorkTable Main INNER JOIN 
		IBNR.admin.CededIbnrAllocationExclusion CedEx 
			ON Main.CededPolicyNumber=CedEx.CededPolicyNumber
			AND Main.ParticipantCode=CedEx.ParticipantCode
	WHERE
		CedEx.AllocationSource LIKE '%Genius US%'			

	-- END Ceded allocation Exclusions

	--------------------------------------------------------------
	-- FIX L03 codes for Property that had the T2 remapped
	--------------------------------------------------------------

	UPDATE
		#IBNR_Current_WorkTable
	SET	
		L03=L3_Lookup.L3
	FROM #IBNR_Current_WorkTable Main
	OUTER APPLY
			(SELECT L3 FROM EDW_PREPROD.dbo.GET_DirectL3Mapping ('P1',Main.Sun_T2_Code,Main.TransactionInsurerCode,Main.TransactionBranchCode,Main.Sun_T1_Code)) L3_Lookup
	WHERE 
		Main.L03<>L3_Lookup.L3 COLLATE database_default
		AND Main.Sun_T2_Code IN ('GEN','ENER','INT','FGP')


	SELECT 
		ActuarialLob,
		AccidentYear,
		CAST(SUM(EarnPremUSD) as FLOAT) as GroupEarnedPremUSD,
		CAST(SUM(EarnCededPremUSD) as FLOAT) as GroupEarnedCededPremUSD 
	INTO
		#IBNR_Current_WorkTable_GroupEarnings_Genius_US
	FROM
		#IBNR_Current_WorkTable Earn 
	GROUP BY
		ActuarialLob,
		AccidentYear

	UPDATE 
		#IBNR_Current_WorkTable
	SET
		GroupTotal_EarnedPremUSD = GroupEarnedPremUSD,
		GroupTotal_EarnedCededPremUSD = GroupEarnedCededPremUSD ,
		GrossRatio=CASE WHEN GroupEarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/CAST(GroupEarnedPremUSD as FLOAT) ELSE 0 END,
		GrossIBNR= (CASE WHEN GroupEarnedPremUSD <> 0 THEN CAST(EarnPremUSD as FLOAT)/CAST(GroupEarnedPremUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_GrossIBNR as FLOAT),
		CededRatio=CASE WHEN GroupEarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD as FLOAT)/CAST(GroupEarnedCededPremUSD as FLOAT) ELSE 0 END,
		CededIBNR= (CASE WHEN GroupEarnedCededPremUSD <> 0 THEN CAST(EarnCededPremUSD as FLOAT)/CAST(GroupEarnedCededPremUSD as FLOAT) ELSE 0 END) * CAST(GroupTotal_CededIBNR as FLOAT)
	FROM
		#IBNR_Current_WorkTable T1 INNER JOIN
		#IBNR_Current_WorkTable_GroupEarnings_Genius_US  T2 
		ON T1.ActuarialLOB=t2.ActuarialLOB AND t1.AccidentYear=t2.AccidentYear

	-- OC Calculation
	UPDATE 
		#IBNR_Current_WorkTable 
	SET 
		GrossLossRatio=CASE WHEN EarnPremUSD <>0 THEN grossIBNR/EarnPremUSD ELSE 0 END,
		CededLossRatio=CASE WHEN EarnCededPremUSD<>0 THEN  CededIBNR/EarnCededPremUSD ELSE 0 END ;




	CREATE TABLE #DirectIBNRAdjustments
		(
		[SunPeriod] [int] NOT NULL,
		[ReportingYear] [smallint] NOT NULL,
		[AllocationSourceID] [int] NOT NULL,
		[AdhocAllocationFlag] [bit] NOT NULL,
		[PolicySourceID] [tinyint] NOT NULL,
		[ActuarialLobID] [smallint] NOT NULL,
		[TransactionInsurerID] [tinyint] NOT NULL,
		[TransactionBranchID] [tinyint] NOT NULL,
		[SunT1CodeID] [tinyint] NOT NULL,
		[SunT2CodeID] [tinyint] NOT NULL,
		[FinProdGroupID] [smallint] NOT NULL,
		[PolicyYear] [smallint] NOT NULL,
		[AccidentYear] [smallint] NOT NULL,
		[Sol2Key] [int] NOT NULL,
		[MBU] [varchar](3) NULL,
		[L01] [varchar](3) NULL,
		[L02] [varchar](3) NULL,
		[L03] [varchar](7) NULL,
		[L04] [varchar](9) NULL,
		[L05] [varchar](8) NULL,
		[L06] [varchar](4) NULL,
		[L07] [varchar](15) NULL,
		[L08] [varchar](15) NULL,
		[L09] [varchar](10) NULL,
		[L10] [varchar](10) NULL,
		[GD1] [varchar](10) NULL,
		[PolicyNumber] [varchar](30) NULL,
		[CededPolicyNumber] [varchar](100) NULL,
		[GrossIbnrUSD] [money] NULL,
		[CededIbnrUSD] [money] NULL,
		[AddDate] [datetime] NOT NULL,
		[Active] [bit] NOT NULL
	);



-- Remove existing matching entries
	DELETE LRD.stgEDW.DirectIBNRAdjustments WHERE SunPeriod=@Period AND AdjustmentDesc=@AdjustmentDesc


	INSERT INTO
		LRD.stgEDW.DirectIBNRAdjustments
		(
			SunPeriod,
			ReportingYear,
			AllocationSourceID,
			AdhocAllocationFlag,
			PolicySourceID,
			ActuarialLOBID, 
			TransactionInsurerID, 
			TransactionBranchID, 
			SunT1CodeID, 
			SunT2CodeID, 
			FinProdGroupID,
			PolicyYear,
			AccidentYear,
			Sol2Key,
			MBU	,
			L01	,
			L02,
			L03	,
			L04	,
			L05,	
			L06	,
			L07	,
			L08	,
			L09	,
			L10	,
			GD1	,
			PolicyNumber	,
			CededPolicyNumber	,
			GrossIbnrUSD	,
			CededIbnrUSD	,
			AddDate	,
			Active ,
			AdjustmentDesc
		)
		SELECT
			CAST(@Period AS INT) AS SunPeriod,
			@ReportingYear AS ReportingYear,
			@AllocationSourceID AS AllocationSourceID,
			1 AS AdhocAllocationFlag,
			PolicySourceID,
			ActLob.ActuarialLOBID, 
			Insurer.TransactionInsurerID, 
			Branch.TransactionBranchID, 
			SunT1.SunT1CodeID, 
			SunT2.SunT2CodeID, 
			ISNULL(FinProdGroupID,0) AS FinProdGroupID,
			PolicyYear,
			AccidentYear,
			Sol2Key,
			MBU	,
			L01	,
			L02,
			L03	,
			L04	,
			L05,	
			L06	,
			L07	,
			L08	,
			L09	,
			L10	,
			GD1	,
			PolicyNumber	,
			CededPolicyNumber	,
			SUM(GrossIBNR) AS GrossIbnrUSD	,
			SUM(CededIbnr) AS CededIbnrUSD	,
			GETDATE() AS AddDate	,
			1 AS Active ,
			@AdjustmentDesc AS AdjustmentDesc
		FROM
			#IBNR_Current_WorkTable Main INNER JOIN
			IBNR.map.TransactionInsurer Insurer ON Main.TransactionInsurerCode=Insurer.TransactionInsurerCode  COLLATE database_default  INNER JOIN
			IBNR.map.TransactionBranch Branch ON Main.TransactionBranchCode=Branch.TransactionBranchCode  COLLATE database_default  INNER JOIN
			IBNR.map.ActuarialLob ActLob ON Main.ActuarialLob=ActLob.ActuarialLob  COLLATE database_default INNER JOIN
			IBNR.map.PolicySource PS ON Main.PolicySource=PS.PolicySource  COLLATE database_default  INNER JOIN
			IBNR.map.SunT1Code SunT1 ON Main.Sun_T1_Code=SunT1.Sun_T1_Code  COLLATE database_default  INNER JOIN
			IBNR.map.SunT2Code SunT2 ON Main.Sun_T2_Code=SunT2.Sun_T2_Code  COLLATE database_default  LEFT OUTER JOIN
			IBNR.map.FinProdGroup MapFinProd ON Main.FinProdGroup=MapFinProd.FinProdGroup COLLATE database_default
		WHERE
			GrossIBNR<>0 or CededIBNR<>0 
	GROUP BY 
			PolicySourceID,
			ActLob.ActuarialLOBID, 
			Insurer.TransactionInsurerID, 
			Branch.TransactionBranchID, 
			SunT1.SunT1CodeID, 
			SunT2.SunT2CodeID, 
			FinProdGroupID,
			PolicyYear,
			AccidentYear,
			Sol2Key,
			MBU	,
			L01	,
			L02,
			L03	,
			L04	,
			L05	,
			L06	,
			L07	,
			L08	,
			L09	,
			L10	,
			GD1	,
			PolicyNumber	,
			CededPolicyNumber	
	HAVING SUM(GrossIBNR)<>0 OR SUM(CededIBNR) <>0

SET NOCOUNT OFF
END

