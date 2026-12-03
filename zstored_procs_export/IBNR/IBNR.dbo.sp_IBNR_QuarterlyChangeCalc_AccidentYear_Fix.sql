-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyChangeCalc_AccidentYear_Fix

-- sp_IBNR_QuarterlyChangeCalc_AccidentYear_Fix '2016006','Dragon'
CREATE PROCEDURE [dbo].[sp_IBNR_QuarterlyChangeCalc_AccidentYear_Fix]
	@Period VARCHAR(10),
	@AllocationSource VARCHAR(25)
AS 


	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyChangeCalc_AccidentYear_Fix
	**		Desc:	This proc checks to see if any claims have moved from one accident to another
					between the current period and the prior period for prior accident years
					Any incurred values will not be reflected correctly in the change in ultimates
					calculation since the accident year (Date of loss from field) is not transactional in nature.
					This proc will simulate the transactional change that would have happened as it relates to the change in ultimate.
					Without this proc the actuarial reserve review may not match the changes that are automatically caculated and sent to finance.
	**		Tables:  
	**			IBNR.dbo.IBNR_History_AccidentYear_Corrections
	**	 			
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		12/30/2011	Gray Eastaugh	Initial Version
	**		09/23/2013	Gray Eastuagh	AWW Update and Addition of AssuredCountry and RiskLocationCountry
			05/03/2015	Gray Eastaugh	Update to use new History_Change table
	**		01/24/2016	Gray Eastaugh	Update to include allocationsource field
			06/07/2016	Gray Eastaugh	Update to include L-codes
			2016-12-12	Gray Eastaugh	Update to include Sol2Key
	******************************************************************************/

	
		
BEGIN
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 

DECLARE @AccountPeriod_PriorQTR VARCHAR(10)
DECLARE @AccountPeriod_CurrentQTR VARCHAR(10)
DECLARE @AccidentYear_Now VARCHAR(4)	-- This is the accident year of the claim now
DECLARE @AccidentYear_Then VARCHAR(4)	-- Need to get this from the 'as it was table for claim master;
DECLARE @AccidentYear_Current VARCHAR(4)-- Need to exclude claims from the current accident year as the monthly should handle them already
DECLARE @SunPeriodKalido VARCHAR(10)
DECLARE @SunPeriod VARCHAR(10)
DECLARE @CurrentAccidentYear VARCHAR(4)
SET @CurrentAccidentYear=LEFT(@Period,4)

	SELECT @AccountPeriod_CurrentQTR=MAX(SunPeriod) 
	FROM IBNR.dbo.IBNR_WorkTable_Monthly_Final 
	WHERE SunPeriod<=@Period-- The last month that we have run Monthly IBNR Process

	SET @AccountPeriod_CurrentQTR=LEFT(@AccountPeriod_CurrentQTR,4) + '/' + RIGHT(@AccountPeriod_CurrentQTR,2)

	IF @Period<@AccountPeriod_CurrentQTR  
	  BEGIN
		SET @AccountPeriod_CurrentQTR=@Period	
	  END

	SET @AccountPeriod_PriorQTR = CASE RIGHT(@Period,2)
				   		WHEN '03' THEN CAST((CAST(LEFT(@Period,4) as INT) -1) AS CHAR(4)) + '/12' -- Prior year since current period is Q1
						WHEN '06' THEN LEFT(@Period,4) + '/03'
						WHEN '09' THEN LEFT(@Period,4) + '/06'
						WHEN '12' THEN LEFT(@Period,4) + '/09'
						END 


SET @AccidentYear_Current =LEFT(@AccountPeriod_CurrentQTR,4)

SET @SunPeriod=REPLACE(@AccountPeriod_CurrentQTR,'/','0')
SET @SunPeriodKalido=LEFT(@AccountPeriod_CurrentQTR,4) + 'M' + RIGHT(@AccountPeriod_CurrentQTR,2)

DECLARE @PriorYearPeriod VARCHAR(7) = CAST(CAST(LEFT(@Period,4) as INT) -1 as VARCHAR(4))  + 'M' + '12'

	-- Store the current period claim data
	DELETE IBNR.dbo.History_Claim_AccidentYear  WHERE AccountPeriod=@AccountPeriod_CurrentQTR

	INSERT INTO
		IBNR.dbo.History_Claim_AccidentYear 
	SELECT DISTINCT
		 @AccountPeriod_CurrentQTR,
		 CLM_MSTR_REF, 
		 DT_LOSS_FROM,
		 YEAR(DT_LOSS_FROM) as AccidentYear
	FROM 
		EDW_PREPROD.dbo.MAP_CLM_EDW 



	-- Find claims that have changed from one accident year to another
	-- Exclude the current accident year though as this would show up on the monthly YTD process

	SELECT 
		T1.ClaimNumber, T1.AccidentYear_CurrentQTR, T2.AccidentYear_PriorQTR		
	INTO
		#tmpClaimList
	FROM
		(SELECT ClaimNumber,AccidentYear as AccidentYear_CurrentQTR FROM IBNR.dbo.History_Claim_AccidentYear WHERE AccountPeriod=@AccountPeriod_CurrentQTR AND AccidentYear<>@AccidentYear_Current) T1 LEFT OUTER JOIN
		(SELECT ClaimNumber,AccidentYear as AccidentYear_PriorQTR FROM IBNR.dbo.History_Claim_AccidentYear WHERE AccountPeriod=@AccountPeriod_PriorQTR AND AccidentYear<>@AccidentYear_Current) T2
			ON T1.ClaimNumber=T2.ClaimNumber
	WHERE
		T1.AccidentYear_CurrentQTR <>T2.AccidentYear_PriorQTR	


	-- Create off set change transaction
	-- Need to get the ITD amount at the prior quarter as this would be the value that is affected
	-- Need to determine what happens in the scenario of an accident year changing mid-way through a quarter
	-- for example the the accident year changes in month 2 or 3 of a 3 month process.  The monthly process has already recorded
	-- the changes as per the corrected accident year

	-- Newly added union to include the reversal for any claims that were prior accident year claims that also had claim 
	-- paid/reserve activity in the current quarter monthly process since the last quarter

SELECT * INTO #tmpFix FROM
(	SELECT
		CAST(@Period as VARCHAR(10)) as SunPeriod,
		CAST(AccidentYear_PriorQTR as VARCHAR(4)) as AccidentYear_PriorQTR,
		CAST(CASE WHEN clm.CLAIM_SOURCE='iVOS' THEN 'DRAGON' ELSE clm.CLAIM_SOURCE END as VARCHAR(25)) as PolicySource,
		CAST(CASE WHEN clm.CLAIM_SOURCE='iVOS' THEN ISNULL(ALLOC_MAP.RESERVEGROUP, RSC.RESERVEGROUP) collate database_default ELSE ATT_POL.ACTUARIAL_LOB collate database_default  END as VARCHAR(100)) as ActuarialLOB,
		CAST(POL.BRANCH_CD as VARCHAR(25)) as  BranchCode,
		CAST(CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN RSC.TRANSACTION_INS_CD ELSE POL.INSRD_CD END as VARCHAR(25)) as InsurerCode,
		CAST(CASE WHEN (ATT_POL.US_BUSINESS_TYPE_FLAG='-9999') THEN 'I' ELSE ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X') END as VARCHAR(10)) as Sun_T1_Code,
		CASE
			WHEN POL.PLCY_NBR='P000075' THEN 'GEN'
			WHEN POL.PLCY_NBR IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.Policy_Source='DRAGON' THEN 'GEN'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.Actuarial_LOB LIKE '%Property%' THEN 'GEN'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.Actuarial_LOB LIKE '% GP%' THEN 'GEN'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.Actuarial_LOB LIKE '%Energy%' THEN 'ENER'
			ELSE POL.PLCY_PROD_DEPT_CD 
		END	collate database_default Sun_T2_Code,
		CAST(ISNULL(RSC.FINPRODGROUP,'Uncoded') as VARCHAR(25)) as FinProdGroup,
		CAST(YEAR(POL.INCEPT__1) as VARCHAR(10)) as PolicyYear,
		CAST(POL.ASSMD_DIRECT_CD as VARCHAR(10)) as AssumedDirectFlag,
		ISNULL(CAST(YEAR(CLM.DT_LOSS_FROM) as VARCHAR(10)),'Uncoded') as AccidentYear,
		CAST(CASE WHEN ISNULL(CLM.INSURED_STATE, '-9999')='Not classified at this level' THEN '-9999' 
				ELSE ISNULL(CLM.INSURED_STATE, '-9999') END as VARCHAR(30)) as StateCode,
		CAST(CLM_TXN_ASLOB as VARCHAR(10)) as TransactionASLOB,
		CASE WHEN ISNUMERIC(RSC.TransactionICP)=1 THEN CAST(CAST(RSC.TransactionICP as DECIMAL(6,5)) AS VARCHAR(10)) ELSE 'Uncoded' END as TransactionICP,
		SUM(RSC.CLM_RES_ORIG * FX.ExchangeRate) + SUM(RSC.CLM_PD_USD) as GrossIncurredITD,
		SUM(RSC.CLM_RES_RI_ORIG * FX.ExchangeRate) + SUM(RSC.CLM_PD_RI_USD) as CededIncurredITD,
		isnull(ATT_POL.AwwFlag,'N') as AwwFlag, 
		isnull(ATT_POL.MasterAffiliateFlag,'-9999') as MasterAffiliateFlag,
		isnull(AFF.[AFFILIATE_BRANCH_CD],'-9999')as [AFFILIATE_BRANCH_CD],
		isnull(AFF.[AFFILIATE_DEPT_CD],'-9999') as [AFFILIATE_DEPT_CD],
		isnull(AFF.[AFFILIATE_GL_T1CODE],'-9999') as [AFFILIATE_GL_T1CODE],
	    CAST(CASE WHEN POL.BRCH_GRP_NAME='USA' THEN 'USA' ELSE 'INT' END as VARCHAR(10)) as MasterRegion,
	   	ISNULL(ASSRD_CTRY,'Uncoded') as AssuredCountry,
		ISNULL(RISK_LOC_CTRY_NAME,'Uncoded') as RiskLocationCountry,
		CAST(NULL AS VARCHAR(30)) AS AllocationSource,
		CAST(ATT_POL.SIF_OIF AS VARCHAR(10)) AS OnShoreFlag,		
		MBU,
		L01,
		L02,
		L03,
		L04,
		L05,
		L06,
		L07,
		L08,
		L09,
		L10,
		GD1,
		solvency_II_regulatory_key AS Sol2Key
	FROM 
		EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RSC INNER JOIN 
		EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON CLM.BE_ID=RSC.CLM_SECT_OID INNER JOIN
		EDW_PREPROD.dbo.MAP_TIME CLM_PERIOD ON RSC.REPORTING_DAY__OID=CLM_PERIOD.BE_ID INNER JOIN
		EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID INNER JOIN
		EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL ON POL.MSTR_PLCY_CD=ATT_POL.MSTR_PLCY_CD INNER JOIN
		EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY CURR ON RSC.ORIG_ORIG_CURR_OID=CURR.BE_ID AND CURR.END_DATE='12/31/9999'  INNER JOIN
		#tmpClaimList ClmList ON CLM.CLM_MSTR_REF=ClmList.ClaimNumber COLLATE DATABASE_DEFAULT INNER JOIN
		EDW_PREPROD.dbo.ATT_AMOUNT_RETAINED_FLAG RET ON RSC.AMOUNT_RETAINED_FLAG_OID=RET.BE_ID AND RET.END_DATE='12/31/9999' LEFT OUTER JOIN
		EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES FX ON REPLACE(CLM_PERIOD.MONTH_CODE,'M','/')=FX.JoinMonth collate DATABASE_DEFAULT AND CURR.ORIG_CURR_CD=FX.CurrencyCode  collate DATABASE_DEFAULT LEFT OUTER JOIN
		EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE ALLOC_MAP ON RSC.FINPRODGROUP=ALLOC_MAP.FINANCIAL_PRODUCT_GRP collate database_default LEFT OUTER JOIN
		EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW AFF ON ATT_POL.PLCY_NBR=AFF.PLCY_NBR
	WHERE
			CLM_PERIOD.MONTH_CODE <= @PriorYearPeriod--REPLACE(@AccountPeriod_PriorQTR,'/','M')
			AND RET.BE_NAME='Not Retained'
	group by 
		CASE WHEN clm.CLAIM_SOURCE='iVOS' THEN 'DRAGON' ELSE clm.CLAIM_SOURCE END,
		CAST(AccidentYear_PriorQTR as VARCHAR(4)),
		CAST(CASE WHEN CLAIM_SOURCE='iVOS' THEN ISNULL(ALLOC_MAP.RESERVEGROUP, RSC.RESERVEGROUP) collate database_default  ELSE ATT_POL.ACTUARIAL_LOB collate database_default  END as VARCHAR(100)),
		POL.BRANCH_CD ,
		CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN RSC.TRANSACTION_INS_CD ELSE POL.INSRD_CD END ,
		POL.BRANCH_CD ,
		CASE WHEN (ATT_POL.US_BUSINESS_TYPE_FLAG='-9999') THEN 'I' ELSE ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X') END,
		CASE
			WHEN POL.PLCY_NBR='P000075' THEN 'GEN'
			WHEN POL.PLCY_NBR IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD IN ('RET') THEN 'RET'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.Policy_Source='DRAGON' THEN 'GEN'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.Actuarial_LOB LIKE '%Property%' THEN 'GEN'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.Actuarial_LOB LIKE '% GP%' THEN 'GEN'
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.Actuarial_LOB LIKE '%Energy%' THEN 'ENER'
			ELSE POL.PLCY_PROD_DEPT_CD 
		END	collate database_default ,
		ISNULL(RSC.FINPRODGROUP,'Uncoded'),
		YEAR(POL.INCEPT__1),
		POL.ASSMD_DIRECT_CD,
		ISNULL(CAST(YEAR(CLM.DT_LOSS_FROM) as VARCHAR(10)),'Uncoded'),
		CAST(CASE WHEN ISNULL(CLM.INSURED_STATE, '-9999')='Not classified at this level' THEN '-9999' 
				ELSE ISNULL(CLM.INSURED_STATE, '-9999') END as VARCHAR(30)),	
		CLM_TXN_ASLOB,
		CASE WHEN ISNUMERIC(RSC.TransactionICP)=1 THEN CAST(CAST(RSC.TransactionICP as DECIMAL(6,5)) AS VARCHAR(10)) ELSE 'Uncoded' END,
		isnull(ATT_POL.AwwFlag,'N'), 
		isnull(ATT_POL.MasterAffiliateFlag,'-9999'),
		isnull(AFF.[AFFILIATE_BRANCH_CD],'-9999'),
		isnull(AFF.[AFFILIATE_DEPT_CD],'-9999') ,
		isnull(AFF.[AFFILIATE_GL_T1CODE],'-9999'),
	    CAST(CASE WHEN POL.BRCH_GRP_NAME='USA' THEN 'USA' ELSE 'INT' END as VARCHAR(10)),
	   	ISNULL(ASSRD_CTRY,'Uncoded'),
		ISNULL(RISK_LOC_CTRY_NAME,'Uncoded'),
		CAST(ATT_POL.SIF_OIF AS VARCHAR(10)),		
		MBU,
		L01,
		L02,
		L03,
		L04,
		L05,
		L06,
		L07,
		L08,
		L09,
		L10,
		GD1,
		solvency_II_regulatory_key
) T1
	UPDATE #tmpFIX
	SET
		AllocationSource=LookupAllocSource.AllocationSource
	FROM
	#tmpFIX  Main OUTER APPLY
	(
		SELECT * FROM IBNR.dbo.GetAllocationSource (InsurerCode,BranchCode,PolicySource , ISNULL(AwwFlag,'N'), MasterRegion, Sun_T2_Code)  
	) LookupAllocSource


	-- REMOVE ENTRIES THAT DON'T APPLY TO THIS ALLOCATION SOURCE
/*	UPDATE #tmpFIX
		SET AllocationSource=CASE
								WHEN BranchCode IN ('BERMUDA','BDA') AND Sun_T2_Code <>'C9' AND AWwFlag<>'Y' AND PolicySource='DRAGON' THEN 'Dragon' /* Bermuda US Rule Exception for weird Dragon policies*/
								WHEN BranchCode IN ('BERMUDA','BDA') AND Sun_T2_Code <>'C9' AND AWwFlag<>'Y' AND PolicySource='GENIUS' THEN 'Genius US' /* Bermuda US Rule Exception*/
								WHEN BranchCode IN ('BERMUDA','BDA') AND Sun_T2_Code <>'C9' AND AWwFlag='Y' THEN 'Aww USA'	/* Bermuda US Rule Exception*/
								WHEN PolicySource='DRAGON' AND Main.BranchCode='LONDON' AND AwwFlag<>'Y' THEN 'Genius INT'	/* Handles LONDON M&A exceptions */										
								WHEN PolicySource='GENIUS' AND MapInsurer.USA=1 AND AwwFlag<>'Y' THEN 'Genius US'											
								WHEN PolicySource='DRAGON' AND AwwFlag<>'Y' THEN 'Dragon'											
								WHEN AwwFlag='Y' AND MasterRegion='USA' THEN 'Aww USA'
								WHEN AwwFlag='Y' AND MasterRegion='INT' THEN 'Aww Int'
								WHEN PolicySource='GENIUS' AND MapInsurer.USA=0 AND Main.InsurerCode NOT IN ('AWAL','AWLL') THEN 'Genius INT'
								WHEN InsurerCode IN ('AWAL','AWLL') THEN 'Lloyds'		
								ELSE 'Uncoded'
							END
		FROM	
			#tmpFIX Main INNER JOIN 
			IBNR.map.TransactionInsurer MapInsurer
				ON Main.InsurerCode=MapInsurer.TransactionInsurerCode COLLATE database_default
*/

	DELETE #tmpFix WHERE AllocationSource <>@AllocationSource

	-- CREATE FLIP TRANSACTIONS FOR THE IN/OUT TO MOVE ACCIDENT YEARS
	-- REVERSE OUT CURRENT 
	DELETE IBNR.dbo.IBNR_History_AccidentYear_Corrections WHERE SunPeriod=@Period AND AllocationSource=@AllocationSource

	INSERT INTO 
		IBNR.dbo.IBNR_History_AccidentYear_Corrections
		(
		SunPeriod, 
		PolicySource, 
		ActuarialLOB, 
		BranchCode, 
		InsurerCode, 
		Sun_T1_Code, 
		Sun_T2_Code, 
		FinProdGroup, 
		PolicyYear, 
		AssumedDirectFlag, 
		AccidentYear, 
		StateCode, 
		TransactionASLOB, 
		TransactionICP, 
		GrossIncurredITD, 
		CededIncurredITD,
		AwwFlag, 
		MasterAffiliateFlag,
		[AFFILIATE_BRANCH_CD],
		[AFFILIATE_DEPT_CD],
		[AFFILIATE_GL_T1CODE],
	    MasterRegion,
	   	AssuredCountry,
		RiskLocationCountry,
		AllocationSource,
		MBU,
		L01,
		L02,
		L03,
		L04,
		L05,
		L06,
		L07,
		L08,
		L09,
		L10,
		GD1,
		OrigCurCode,
		GrossIBNRQtrChangeOrigCur,
		CededIBNRQtrChangeOrigCur,
		Sol2Key
		)
	SELECT
		SunPeriod, 
		PolicySource, 
		ActuarialLOB, 
		BranchCode, 
		InsurerCode, 
		Sun_T1_Code, 
		Sun_T2_Code, 
		FinProdGroup, 
		PolicyYear, 
		AssumedDirectFlag, 
		AccidentYear, 
		StateCode, 
		TransactionASLOB, 
		TransactionICP, 
		GrossIncurredITD , 
		CededIncurredITD ,
		AwwFlag, 
		MasterAffiliateFlag,
		[AFFILIATE_BRANCH_CD],
		[AFFILIATE_DEPT_CD],
		[AFFILIATE_GL_T1CODE],
	    MasterRegion,
	   	AssuredCountry,
		RiskLocationCountry,
		@AllocationSource,
		MBU,
		L01,
		L02,
		L03,
		L04,
		L05,
		L06,
		L07,
		L08,
		L09,
		L10,
		GD1,
		'USD' AS OrigCurCode,
		GrossIncurredITD AS GrossIBNRQtrChangeOrigCur,
		CededIncurredITD  AS CededIBNRQtrChangeOrigCur,
		Sol2Key
	FROM
		#tmpFIX
	
		
	-- CREDIT TO PRIOR

	INSERT INTO 
		IBNR.dbo.IBNR_History_AccidentYear_Corrections
		(
		SunPeriod, 
		PolicySource, 
		ActuarialLOB, 
		BranchCode, 
		InsurerCode, 
		Sun_T1_Code, 
		Sun_T2_Code, 
		FinProdGroup, 
		PolicyYear, 
		AssumedDirectFlag, 
		AccidentYear, 
		StateCode, 
		TransactionASLOB, 
		TransactionICP, 
		GrossIncurredITD, 
		CededIncurredITD,
		AwwFlag, 
		MasterAffiliateFlag,
		[AFFILIATE_BRANCH_CD],
		[AFFILIATE_DEPT_CD],
		[AFFILIATE_GL_T1CODE],
	    MasterRegion,
	   	AssuredCountry,
		RiskLocationCountry,
		AllocationSource,
		MBU,
		L01,
		L02,
		L03,
		L04,
		L05,
		L06,
		L07,
		L08,
		L09,
		L10,
		GD1,
		OrigCurCode,
		GrossIBNRQtrChangeOrigCur,
		CededIBNRQtrChangeOrigCur,
		Sol2Key
		)
	SELECT
		SunPeriod, 
		PolicySource, 
		ActuarialLOB, 
		BranchCode, 
		InsurerCode, 
		Sun_T1_Code, 
		Sun_T2_Code, 
		FinProdGroup, 
		PolicyYear, 
		AssumedDirectFlag, 
		AccidentYear_PriorQTR, 
		StateCode, 
		TransactionASLOB, 
		TransactionICP, 
		GrossIncurredITD * -1, 
		CededIncurredITD * -1,
		AwwFlag, 
		MasterAffiliateFlag,
		[AFFILIATE_BRANCH_CD],
		[AFFILIATE_DEPT_CD],
		[AFFILIATE_GL_T1CODE],
	    MasterRegion,
	   	AssuredCountry,
		RiskLocationCountry,
		@AllocationSource,
		MBU,
		L01,
		L02,
		L03,
		L04,
		L05,
		L06,
		L07,
		L08,
		L09,
		L10,
		GD1,
		'USD' AS OrigCurCode,
		GrossIncurredITD * -1 AS GrossIBNRQtrChangeOrigCur,
		CededIncurredITD * -1 AS CededIBNRQtrChangeOrigCur,
		Sol2Key
	FROM
		#tmpFIX

	-- MERGE Changes with normally calcualted changes
	
INSERT INTO 
	IBNR.dbo.IBNR_History_Direct_Changes
			( 
			SunPeriod ,
			AllocationSource ,
			CatAllocation ,
			PolicySource ,
			ActuarialLOB ,
			Sun_T1_Code ,
			Sun_T2_Code ,
			FinProdGroup ,
			TransactionBranchCode ,
			TransactionInsurerCode ,
			AssumedDirectFlag ,
			StateCode ,
			PolicyYear ,
			AccidentYear ,
			TransactionASLOB ,
			TransactionICP ,
			GrossIBNRQtrChange ,
			GrossIBNRCurrent ,
			GrossIBNRPrevious ,
			GrossIBNRMonthly ,
			GrossCatLoss ,
			CededIBNRQtrChange ,
			CededIBNRCurrent ,
			CededIBNRPrevious ,
			CededIBNRMonthly ,
			CededCatLoss ,
			AwwFlag ,
			MasterAffiliateFlag ,
			AFFILIATE_BRANCH_CD ,
			AFFILIATE_DEPT_CD ,
			AFFILIATE_GL_T1CODE ,
			MasterRegion ,
			AssuredCountry ,
			RiskLocationCountry ,
			AdhocAllocationFlag,
			MBU,
			L01,
			L02,
			L03,
			L04,
			L05,
			L06,
			L07,
			L08,
			L09,
			L10,
			GD1,
			OrigCurCode,
			GrossIBNRQtrChangeOrigCur,
			CededIBNRQtrChangeOrigCur,
			Sol2Key
        )
		SELECT
			@Period AS  SunPeriod,
			@AllocationSource AS AllocationSource,
			CASE WHEN @AllocationSource IN ('INT CAT','US CAT') THEN 1 ELSE 0 END AS CatAllocation,
			PolicySource,
			ActuarialLOB,
			Sun_T1_Code,
			Sun_T2_Code,
			FinProdGroup,
			BranchCode,
			InsurerCode,
			AssumedDirectFlag,
			StateCode,
			PolicyYear,
			AccidentYear,
			TransactionASLOB,
			TransactionICP,
			GrossIncurredITD AS GrossIBNRQtrChange,
			0 AS GrossIBNRCurrent,
			0 AS GrossIBNRPrevious,
			0 AS GrossIBNRMonthly,
			0 AS GrossCatLoss,
			CededIncurredITD * -1 AS CededIBNRQtrChange,
			0 AS CededIBNRCurrent,
			0 AS CededIBNRPrevious,
			0 AS CededIBNRMonthly,
			0 AS CededCatLoss,
			AwwFlag,
			MasterAffiliateFlag,
			AFFILIATE_BRANCH_CD,
			AFFILIATE_DEPT_CD,
			AFFILIATE_GL_T1CODE,
			MasterRegion ,
			AssuredCountry,
			RiskLocationCountry,
			0  as AdhocAllocationFlag,
			MBU,
			L01,
			L02,
			L03,
			L04,
			L05,
			L06,
			L07,
			L08,
			L09,
			L10,
			GD1,
			OrigCurCode,
			GrossIncurredITD AS GrossIBNRQtrChangeOrigCur,
			CededIncurredITD * -1 AS CededIBNRQtrChangeOrigCur,
			Sol2Key
		FROM
			IBNR.dbo.IBNR_History_AccidentYear_Corrections
		WHERE
			SunPeriod=@Period AND AllocationSource=@AllocationSource

END	

