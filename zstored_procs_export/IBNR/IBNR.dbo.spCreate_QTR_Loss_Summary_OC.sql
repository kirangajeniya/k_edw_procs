-- Database: IBNR
-- Schema: dbo
-- Procedure: spCreate_QTR_Loss_Summary_OC

-- exec dbo.spCreate_QTR_Loss_Summary_OC '2018001','2018001','2018003'
CREATE 
 PROCEDURE [dbo].[spCreate_QTR_Loss_Summary_OC]
	@Period_QTR_Start VARCHAR(10),
	@Period_QTR_End VARCHAR(10),
	@Period VARCHAR(7)
AS 

	/*****************************************************************************
	**		Name:	dbo.spCreate_QTR_Loss_Summary_OC
	**		Desc:	add description here
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		12/14/2011	Gray Eastaugh	Initial Version
	**
	**		03/26/2013  Gray Eastaugh	Removal of proc template to prevent locking on ETL
	**		
	**		06/18/2013  Max Gluzman		Added AWW Flag 
	**		09/10/2013  Gray Eastaugh	Changed to use RSC for paid claims, added AWW Master region field
			03/14/2014	Gray Eastaugh	Addition of OnshoreFlag for Asian branches
			12/15/2014	Gray Eastaugh	Bermuda re-org addition of usbusinesstype logic
			03/20/2015	Gray Eastaygh	Added new Energy mappings for new lob codes from Dragon
			06/03/2015	Gray Eastaugh	Added logic for Bermuda moving to USA and AllocationSource
			09/02/2015	Gray Eastaugh	Changes to incorporate OC and L codes
			2016-12-12	Gray Eastaugh	Add Sol2Key 
			2017-03-17	Gray Eastaugh	Update to exclude the un-auth claim amounts
			2017-12-14	Gray Eastaugh	Update to use loss area cd instead of Risk Location State code for Dragon cat losses
			2017-12-15	Gray Eastaugh	Update to include Lloyds US in Cat loss calculations for US CAT
			2018-02-15	Gray Eastaugh	Update to include AWW in UAT Cat for Dragon
			2018-03-15	Gray Eastaugh	Update to only build losses if it's been more than 8 hours since last build
			2019-09-20	Gray Eastaugh	Exclude Premium source
			2020-12-21	Gray Eastaugh	Update to filter out specific Covid Cats and make them attrional losses for IBNR purposes
	******************************************************************************/
		
 BEGIN

	DECLARE @LastIBNRLossBuildDate DATETIME 
	SELECT @LastIBNRLossBuildDate=ISNULL(LastBuildDate,'1987-10-08') FROM ibnr.admin.LastBuild WHERE AllocationSource='LastQTD_LossBuildDate';
	
	IF DATEDIFF(HOUR,@LastIBNRLossBuildDate,GETDATE())>8
	BEGIN





		DECLARE @Period_Start VARCHAR(10)	-- The first month of the YTD period
		DECLARE @Period_End VARCHAR(10)		-- THe last month of the YTD period
		SET @Period_Start=LEFT(@Period_QTR_Start,4) + 'M' + RIGHT(@Period_QTR_Start,2)
		SET @Period_End=LEFT(@Period_QTR_End,4) + 'M' + RIGHT(@Period_QTR_End,2)

		DECLARE @Period_Start_Date DATE = CAST((LEFT(@Period_QTR_Start,4) + '-' + RIGHT(@Period_QTR_Start,2) + '-01') AS DATE) 
		DECLARE @Period_End_Date DATE = CAST((LEFT(@Period_QTR_End,4) + '-' + RIGHT(@Period_QTR_End,2) + '-01') AS DATE) 

		SELECT
			CASE WHEN CLM.CLAIM_SOURCE='iVOS' THEN 'DRAGON' ELSE CLM.CLAIM_SOURCE END as POLICYSOURCE,
			CASE  
				WHEN RSC.TRANSACTION_INS_CD='DNA' AND POL.RISK_LOC_CTRY_NAME='CANADA' AND MAP_DRG_ACT_LOB.RESERVEGROUP IS NOT NULL AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y' THEN MAP_DRG_ACT_LOB.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
				WHEN ATT_POL.POLICY_SOURCE='DRAGON' AND MAP_DRG_ACT_LOB.RESERVEGROUP IS NOT NULL AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y' THEN MAP_DRG_ACT_LOB.RESERVEGROUP COLLATE DATABASE_DEFAULT 
				ELSE ATT_POL.ACTUARIAL_LOB COLLATE DATABASE_DEFAULT
			END  as ActuarialLOB,
			POL.BRANCH_CD BranchCode,
			CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN RSC.TRANSACTION_INS_CD ELSE POL.INSRD_CD END  as InsurerCode,
			ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X')  as Sun_T1_Code,
			CASE
				WHEN POL.PLCY_NBR='P000075' THEN 'GEN'
				WHEN POL.PLCY_NBR IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD IN ('RET') THEN 'RET'
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD ='TRSM' THEN 'TRSM'
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD ='FGP' THEN 'FGP'
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.POLICY_SOURCE='DRAGON' THEN 'GEN'
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ACTUARIAL_LOB LIKE '%Property%' THEN 'GEN'
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ACTUARIAL_LOB LIKE '% GP%' THEN 'GEN'
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ACTUARIAL_LOB LIKE '%Energy%' THEN 'ENER'
				ELSE POL.PLCY_PROD_DEPT_CD 
			END	Sun_T2_Code,
			ISNULL(RSC.FINPRODGROUP,'Uncoded') as FinProdGroup,
			YEAR(POL.INCEPT__1) as PolicyYear,
			POL.ASSMD_DIRECT_CD as AssumedDirectFlag,
			ISNULL(CAST(YEAR(CLM.DT_LOSS_FROM) as VARCHAR(10)),'Uncoded') as AccidentYear,
			CAST(CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN ISNULL(CLM.LOSS_AREA_CD,'-9999') ELSE
					 CASE WHEN ISNULL(POL.RISK_LOC_ST_CD, '-9999')='Not classified at this level' THEN '-9999' 
				ELSE ISNULL(POL.RISK_LOC_ST_CD, '-9999') END
				END as VARCHAR(30)) as StateCode,
			CLM_TXN_ASLOB as TransactionASLOB,
			CURR.OLD_ORIG_CURR_CD as CurrencyCode,
			CASE WHEN CLM.LVL1_CAT_CD<>'-9999' THEN CLM.LVL1_CAT_CD
						 WHEN CLM.LVL2_CAT_CD<>'-9999' THEN CLM.LVL2_CAT_CD
						ELSE '-9999'
				END as CatCode,
			REPLACE(CLM_PERIOD.MONTH_CODE,'M','/') as ReportingPeriod,
			CASE WHEN ISNUMERIC(RSC.TransactionICP)=1 THEN CAST(CAST(RSC.TransactionICP as DECIMAL(6,5)) AS VARCHAR(10)) ELSE 'Uncoded' END as TransactionICP,
			SUM(RSC.CLM_RES_USD) as ClaimReserveUSD,
			SUM(RSC.clm_res_usd_GL_monthly) as ClaimReserveUSD_FX,
			SUM(RSC.CLM_RES_RI_USD) as ClaimReserve_RI_USD,
			SUM(RSC.clm_res_ri_usd_GL_monthly) as ClaimReserve_RI_USD_FX,
			SUM(RSC.CLM_PD_USD) as ClaimPaidUSD,
			SUM(RSC.CLM_PD_RI_USD) as ClaimPaidRIUSD,
			isnull(ATT_POL.AwwFlag,'N') as AwwFlag, 
			isnull(ATT_POL.MasterAffiliateFlag,'-9999') as MasterAffiliateFlag,
			isnull(AFF.[AFFILIATE_BRANCH_CD],'-9999')as [AFFILIATE_BRANCH_CD],
			isnull(AFF.[AFFILIATE_DEPT_CD],'-9999') as [AFFILIATE_DEPT_CD],
			isnull(AFF.[AFFILIATE_GL_T1CODE],'-9999') as [AFFILIATE_GL_T1CODE],
			CAST(CASE WHEN POL.BRCH_GRP_NAME = 'USA' THEN 'USA' WHEN Pol.BRCH_GRP_NAME='Bermuda' AND POL.PLCY_PROD_DEPT_CD<>'C9' THEN 'USA' ELSE 'INT' END as VARCHAR(10)) as MasterRegion,
	   		ISNULL(ASSRD_CTRY,'Uncoded') as AssuredCountry,
			ISNULL(RISK_LOC_CTRY_NAME,'Uncoded') as RiskLocationCountry,
			ISNULL(ATT_POL.SIF_OIF,'Uncoded') as OnShoreFlag,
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
			CASE WHEN CLM.CLAIM_SOURCE='iVOS' THEN 'DRAGON' ELSE GD1 END GD1,
			CURR.ORIG_CURR_CD AS OrigCurCode,
			SUM(RSC.CLM_RES_ORIG) as ClaimReserveOrigCur,
			SUM(RSC.CLM_RES_RI_ORIG) as CededClaimReserveOrigCur,
			SUM(RSC.CLM_PD_ORIG) as ClaimPaidOrigCur,
			SUM(RSC.CLM_PD_RI_ORIG) as CededClaimPaidOrigCur,
			solvency_II_regulatory_key AS Sol2Key
		INTO
			#IBNR_WorkTable_QTD_Reserves_Temp
		FROM 
			EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RSC INNER JOIN 
			EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON CLM.BE_ID=RSC.CLM_SECT_OID INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME CLM_PERIOD ON RSC.REPORTING_DAY__OID=CLM_PERIOD.BE_ID INNER JOIN
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID INNER JOIN
			EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL ON POL.MSTR_PLCY_CD=ATT_POL.MSTR_PLCY_CD INNER JOIN
			EDW_PREPROD.dbo.ATT_AMOUNT_RETAINED_FLAG RET ON RSC.AMOUNT_RETAINED_FLAG_OID=RET.BE_ID AND RET.END_DATE='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.MAP_AUTH_STATUS AUTH ON RSC.AUTH_STATUS_OID=AUTH.BE_ID AND AUTH.END_DATE='9999-12-31' INNER JOIN
			EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY CURR ON RSC.ORIG_ORIG_CURR_OID=CURR.BE_ID AND CURR.END_DATE='12/31/9999' LEFT OUTER JOIN 
			EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE MAP_DRG_ACT_LOB ON RSC.FINPRODGROUP=MAP_DRG_ACT_LOB.FINANCIAL_PRODUCT_GRP COLLATE DATABASE_DEFAULT LEFT OUTER JOIN
			EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW AFF ON ATT_POL.PLCY_NBR=AFF.PLCY_NBR
		WHERE
				rsc.accounting_period_date BETWEEN @Period_Start_Date AND @Period_End_Date
				--CLM_PERIOD.MONTH_CODE BETWEEN @Period_Start AND @Period_End 
				AND RET.BE_NAME='Not Retained'
				AND AUTH.AUTH_STATUS_NAME<>'Un-Authorised'
				AND ISNULL(RSC.CLM_TXN_HDR,'') NOT LIKE 'PROCEDE%HIST%ADJ'
				AND ISNULL(pol.policy_source,'')<>'PREMIUM'
		group by 
			CASE WHEN CLM.CLAIM_SOURCE='iVOS' THEN 'DRAGON' ELSE CLM.CLAIM_SOURCE END,
			CASE  
				WHEN RSC.TRANSACTION_INS_CD='DNA' AND POL.RISK_LOC_CTRY_NAME='CANADA' AND MAP_DRG_ACT_LOB.RESERVEGROUP IS NOT NULL AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y' THEN MAP_DRG_ACT_LOB.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
				WHEN ATT_POL.POLICY_SOURCE='DRAGON' AND MAP_DRG_ACT_LOB.RESERVEGROUP IS NOT NULL AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y' THEN MAP_DRG_ACT_LOB.RESERVEGROUP COLLATE DATABASE_DEFAULT 
				ELSE ATT_POL.ACTUARIAL_LOB COLLATE DATABASE_DEFAULT
			END,
			POL.BRANCH_CD ,
			CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN RSC.TRANSACTION_INS_CD ELSE POL.INSRD_CD END ,
			POL.BRANCH_CD ,
			ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X') ,
			CASE
				WHEN POL.PLCY_NBR='P000075' THEN 'GEN'
				WHEN POL.PLCY_NBR IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD IN ('RET') THEN 'RET'
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD ='TRSM' THEN 'TRSM'
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD ='FGP' THEN 'FGP'
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.POLICY_SOURCE='DRAGON' THEN 'GEN'
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ACTUARIAL_LOB LIKE '%Property%' THEN 'GEN'
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ACTUARIAL_LOB LIKE '% GP%' THEN 'GEN'
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ACTUARIAL_LOB LIKE '%Energy%' THEN 'ENER'
				ELSE POL.PLCY_PROD_DEPT_CD 
			END,
			ISNULL(RSC.FINPRODGROUP,'Uncoded'),
			YEAR(POL.INCEPT__1),
			POL.ASSMD_DIRECT_CD,
			ISNULL(CAST(YEAR(CLM.DT_LOSS_FROM) as VARCHAR(10)),'Uncoded'),
			CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN ISNULL(CLM.LOSS_AREA_CD,'-9999') ELSE 
				CASE WHEN ISNULL(POL.RISK_LOC_ST_CD, '-9999')='Not classified at this level' THEN '-9999' 
				ELSE ISNULL(POL.RISK_LOC_ST_CD, '-9999') END
			END	,
			CLM_TXN_ASLOB,
			CURR.OLD_ORIG_CURR_CD,
			CASE WHEN CLM.LVL1_CAT_CD<>'-9999' THEN CLM.LVL1_CAT_CD
						 WHEN CLM.LVL2_CAT_CD<>'-9999' THEN CLM.LVL2_CAT_CD
						ELSE '-9999'
			END,
			REPLACE(CLM_PERIOD.MONTH_CODE,'M','/'),
			CASE WHEN ISNUMERIC(RSC.TransactionICP)=1 THEN CAST(CAST(RSC.TransactionICP as DECIMAL(6,5)) AS VARCHAR(10)) ELSE 'Uncoded' END,
			isnull(ATT_POL.AwwFlag,'N'), 
			isnull(ATT_POL.MasterAffiliateFlag,'-9999') ,
			isnull(AFF.[AFFILIATE_BRANCH_CD],'-9999'),
			isnull(AFF.[AFFILIATE_DEPT_CD],'-9999'),
			isnull(AFF.[AFFILIATE_GL_T1CODE],'-9999')	,
			CAST(CASE WHEN POL.BRCH_GRP_NAME = 'USA' THEN 'USA' WHEN Pol.BRCH_GRP_NAME='Bermuda' AND POL.PLCY_PROD_DEPT_CD<>'C9' THEN 'USA' ELSE 'INT' END as VARCHAR(10)),
   	   		ISNULL(ASSRD_CTRY,'Uncoded') ,
			ISNULL(RISK_LOC_CTRY_NAME,'Uncoded') ,
			ISNULL(ATT_POL.SIF_OIF,'Uncoded'),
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
			CASE WHEN CLM.CLAIM_SOURCE='iVOS' THEN 'DRAGON' ELSE GD1 END,
			CURR.ORIG_CURR_CD,
			solvency_II_regulatory_key
					


		
/*
		UPDATE 
			#IBNR_WorkTable_QTD_Reserves_Temp
		SET
			ClaimReserveUSD_FX= CASE WHEN FX.ExchangeRate is NULL THEN ClaimReserveUSD ELSE ClaimReserveUSD_FX * FX.ExchangeRate END ,
			ClaimReserve_RI_USD_FX= CASE WHEN FX.ExchangeRate is NULL THEN ClaimReserve_RI_USD ELSE ClaimReserve_RI_USD_FX * FX.ExchangeRate END
		FROM
			#IBNR_WorkTable_QTD_Reserves_Temp T1 LEFT OUTER JOIN
			EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES FX ON 
				T1.ReportingPeriod=FX.JoinMonth collate DATABASE_DEFAULT AND 
				T1.CurrencyCode=FX.CurrencyCode  collate DATABASE_DEFAULT	
		WHERE
			1=1	
*/
		SELECT 
			T1.POLICYSOURCE, ActuarialLOB, BranchCode, InsurerCode, Sun_T1_Code, Sun_T2_Code, FinProdGroup, PolicyYear,
			AssumedDirectFlag,AccidentYear,StateCode,TransactionASLOB,
			ISNULL(T2.SunCatCode,'-9999') as CatCode,
			TransactionICP,
			SUM(ClaimReserveUSD) as ClaimReserveUSD, 
			sum(ClaimReserveUSD_FX) as ClaimReserveUSD_FX, 
			sum(ClaimReserve_RI_USD) as ClaimReserve_RI_USD, 
			sum(ClaimReserve_RI_USD_FX) as ClaimReserve_RI_USD_FX,
			SUM(ClaimPaidUSD) as ClaimPaidUSD,
			SUM(ClaimPaidRIUSD) as ClaimPaidRIUSD,
			SUM(ClaimReserveOrigCur) as ClaimReserveOrigCur,
			SUM(CededClaimReserveOrigCur) as CededClaimReserveOrigCur,
			SUM(ClaimPaidOrigCur) as ClaimPaidOrigCur,
			SUM(CededClaimPaidOrigCur) as CededClaimPaidOrigCur,
			AwwFlag,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE],
			MasterRegion,
			AssuredCountry,
			RiskLocationCountry,
			OnShoreFlag,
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
			Sol2Key
		INTO 
			#IBNR_WorkTable_QTD_Reserves
		FROM 
			#IBNR_WorkTable_QTD_Reserves_Temp T1 LEFT OUTER JOIN
			IBNR.dbo.CatCode_Mapping T2 
				ON T1.CatCode=T2.EDWCatCode collate DATABASE_DEFAULT
				AND T1.POLICYSOURCE=T2.PolicySource COLLATE DATABASE_DEFAULT
		GROUP BY
			T1.POLICYSOURCE, ActuarialLOB, BranchCode, InsurerCode, Sun_T1_Code, Sun_T2_Code, FinProdGroup, PolicyYear,
			AssumedDirectFlag,AccidentYear,StateCode,TransactionASLOB,
			ISNULL(T2.SunCatCode,'-9999'), TransactionICP, 
			AwwFlag,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE] ,
			MasterRegion,
			AssuredCountry,
			RiskLocationCountry,
			OnShoreFlag,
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
			Sol2Key



		

		DELETE IBNR.dbo.IBNR_WorkTable_QTD_Final WHERE SunPeriod=@Period_QTR_End

		INSERT INTO IBNR.dbo.IBNR_WorkTable_QTD_Final
			(
			SunPeriod, 
			PolicySource, 
			Sun_T1_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			Sun_T2_Code, 
			ActuarialLOB, 
			FinProdGroup, 
			PolicyYear, 
			AssumedDirectFlag, 
			StateCode, 
			TransactionASLOB, 
			AccidentYear,
			CatCode, 
			TransactionICP,
			PaidClaim_USD, 
			PaidClaim_USD_RI, 
			ClaimReserve_USD, 
			ClaimReserve_USD_FX,
			ClaimReserve_RI_USD, 
			ClaimReserve_RI_USD_FX,
			ClaimReserveOrigCur,
			CededClaimReserveOrigCur,
			ClaimPaidOrigCur,
			CededClaimPaidOrigCur,
			AwwFlag,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE],
			MasterRegion,
			AssuredCountry,
			RiskLocationCountry,
			OnShoreFlag,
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
			Sol2Key

	 )
		SELECT 
			@Period_QTR_End as SunPeriod, 
			PolicySource collate database_default as PolicySource, 
			Sun_T1_Code COLLATE database_default as Sun_T1_Code, 
			BranchCode COLLATE database_default as TransactionBranchCode, 
			InsurerCode COLLATE database_default as TransactionInsurerCode, 
			Sun_T2_Code COLLATE database_default as Sun_T2_Code, 
			ActuarialLOB COLLATE database_default as ActuarialLOB, 
			FinProdGroup COLLATE database_default as FinProdGroup, 
			PolicyYear,
			AssumedDirectFlag  COLLATE database_default as AssumedDirectFlag,
			StateCode COLLATE database_default as StateCode,
			TransactionASLOB COLLATE database_default as TransactionASLOB,
			AccidentYear COLLATE database_default as AccidentYear,
			CatCode COLLATE database_default as CatCode,
			TransactionICP COLLATE database_default as TransactionICP,
			ClaimPaidUSD as PaidClaim_USD, 
			ClaimPaidRIUSD  as PaidClaim_USD_RI, 
			ClaimReserveUSD as ClaimReserve_USD, 
			ClaimReserveUSD_FX as ClaimReserve_USD_FX, 
			ClaimReserve_RI_USD  as ClaimReserve_RI_USD, 
			ClaimReserve_RI_USD_FX  as ClaimReserve_RI_USD_FX,
			ClaimReserveOrigCur,
			CededClaimReserveOrigCur,
			ClaimPaidOrigCur,
			CededClaimPaidOrigCur,
			AwwFlag COLLATE database_default as AwwFlag,
			Main.MasterAffiliateFlag  COLLATE database_default  as MasterAffiliateFlag,
			AFFILIATE_BRANCH_CD COLLATE database_default  as AFFILIATE_BRANCH_CD ,
			AFFILIATE_DEPT_CD COLLATE database_default  as AFFILIATE_DEPT_CD ,
			AFFILIATE_GL_T1CODE COLLATE database_default  as AFFILIATE_GL_T1CODE 		,
			MasterRegion  COLLATE database_default as MasterRegion,  
			AssuredCountry  COLLATE database_default  as AssuredCountry,
			RiskLocationCountry  COLLATE database_default as RiskLocationCountry ,
			OnShoreFlag COLLATE database_default as OnShoreFlag,
 			CAST(NULL AS VARCHAR(15)) AS AllocationSource,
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
			Sol2Key
		FROM 
			#IBNR_WorkTable_QTD_Reserves Main INNER JOIN
			IBNR.map.TransactionInsurer MapInsurer
				ON Main.InsurerCode=MapInsurer.TransactionInsurerCode COLLATE database_default



				
		DELETE IBNR.dbo.IBNR_WorkTable_QTD_Final WHERE CatCode COLLATE DATABASE_DEFAULT NOT IN (SELECT SunCatCode FROM IBNR.dbo.CatCode_Mapping) 


	-- UPDATE the Allocation Source
	UPDATE 
		IBNR.dbo.IBNR_WorkTable_QTD_Final
	SET
		AllocationSource=LookupAllocSource.AllocationSource
	FROM
		IBNR.dbo.IBNR_WorkTable_QTD_Final Main OUTER APPLY
		(
			SELECT * FROM IBNR.dbo.GetAllocationSource (TransactionInsurerCode,TransactionBranchCode,PolicySource , ISNULL(AwwFlag,'N'), MasterRegion, Sun_T2_Code)  
		) LookupAllocSource


		-- Special Covid exceptions
		UPDATE IBNR.dbo.IBNR_WorkTable_QTD_Final
		SET
			CatCode='-9999'
		WHERE 
			(AllocationSource IN ('Dragon','Aww USA') and CatCode='CVD20' AND ActuarialLOB <> 'Property')
			OR
			(AllocationSource IN ('Genius US') and CatCode='CVD20' AND ActuarialLOB <> 'Bermuda GP')
		-- End Special Covid exceptions




		-- CAT Losses that need to be deducted from from the attritional QTR change
		DELETE IBNR.dbo.IBNR_WorkTable_QTD_Final_Summary WHERE SunPeriod=@Period


		INSERT INTO
			IBNR.dbo.IBNR_WorkTable_QTD_Final_Summary
		(		
			SunPeriod, 
			PolicySource, 
			Sun_T1_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			Sun_T2_Code, 
			ActuarialLOB, 
			FinProdGroup, 
			PolicyYear, 
			AssumedDirectFlag, 
			StateCode, 
			TransactionASLOB, 
			AccidentYear,
			TransactionICP,
			CatLossTotal,
			CatLossTotalCeded,
			CatLossTotal_NonFX,
			CatLossTotalCeded_NonFX,
			CatLossTotalOrigCur,
			CatLossTotalCededOrigCur,
			AwwFlag,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE] ,
			MasterRegion,
			AssuredCountry,
			RiskLocationCountry,
			OnShoreFlag,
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
			Sol2Key
			)
		SELECT
			@Period as SunPeriod, 
			PolicySource, 
			Sun_T1_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			Sun_T2_Code, 
			ActuarialLOB, 
			FinProdGroup, 
			PolicyYear, 
			AssumedDirectFlag, 
			StateCode, 
			TransactionASLOB, 
			AccidentYear,
			TransactionICP,
			SUM(PaidClaim_USD + ClaimReserve_USD_FX) as CatLossTotal,
			SUM(PaidClaim_USD_RI + ClaimReserve_RI_USD_FX) as CatLossTotalCeded,
			SUM(PaidClaim_USD  + ClaimReserve_USD) as CatLossTotal_NonFX,
			SUM(PaidClaim_USD_RI + ClaimReserve_RI_USD) as CatLossTotalCeded_NonFX,
			SUM(ClaimPaidOrigCur + ClaimReserveOrigCur) as CatLossTotalOrigCur,
			SUM(CededClaimPaidOrigCur + CededClaimReserveOrigCur) as CatLossTotalCededOrigCur,
			AwwFlag,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE] ,
			MasterRegion,
			AssuredCountry,
			RiskLocationCountry,
			OnShoreFlag,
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
			Sol2Key
		FROM
			IBNR.dbo.IBNR_WorkTable_QTD_Final
		WHERE 
			CatCode<>'-9999'
			AND SunPeriod=@Period_QTR_End
		GROUP BY
			PolicySource, 
			Sun_T1_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			Sun_T2_Code, 
			ActuarialLOB, 
			FinProdGroup, 
			PolicyYear, 
			AssumedDirectFlag, 
			StateCode, 
			TransactionASLOB, 
			AccidentYear,
			TransactionICP,
			AwwFlag,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE] ,
			MasterRegion,
			AssuredCountry,
			RiskLocationCountry,
			OnShoreFlag,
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
			Sol2Key


		-- CAT Losses that need to be factored into the CAT QTR change

		TRUNCATE TABLE IBNR.dbo.IBNR_WorkTable_QTD_Final_Summary_CAT

		INSERT INTO
			IBNR.dbo.IBNR_WorkTable_QTD_Final_Summary_CAT
			(
			SunPeriod, 
			PolicySource, 
			Sun_T1_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			Sun_T2_Code, 
			ActuarialLOB, 
			FinProdGroup, 
			PolicyYear, 
			AssumedDirectFlag, 
			StateCode, 
			TransactionASLOB, 
			AccidentYear,
			CatCode,	
			TransactionICP,
			CatLossTotal,
			CatLossTotalCeded,
			CatLossTotal_NonFX,
			CatLossTotalCeded_NonFX,
			CatLossTotalOrigCur,
			CatLossTotalCededOrigCur,
			AWWFlag,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE],
			MasterRegion,
			AssuredCountry,
			RiskLocationCountry,
			OnShoreFlag,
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
			Sol2Key
			)
		SELECT
			@Period as SunPeriod, 
			PolicySource, 
			Sun_T1_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			Sun_T2_Code, 
			ActuarialLOB, 
			FinProdGroup, 
			PolicyYear, 
			AssumedDirectFlag, 
			StateCode, 
			TransactionASLOB, 
			AccidentYear,
			CatCode,	
			TransactionICP,
			SUM(PaidClaim_USD   + ClaimReserve_USD_FX) as CatLossTotal,
			SUM(PaidClaim_USD_RI + ClaimReserve_RI_USD_FX) as CatLossTotalCeded,
			SUM(PaidClaim_USD   + ClaimReserve_USD) as CatLossTotal_NonFX,
			SUM(PaidClaim_USD_RI + ClaimReserve_RI_USD) as CatLossTotalCeded_NonFX,
			SUM(ClaimPaidOrigCur   + ClaimReserveOrigCur) as CatLossTotalOrigCur,
			SUM(CededClaimPaidOrigCur + CededClaimReserveOrigCur) as CatLossTotalCededOrigCur,
			AWWFlag,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE],
			MasterRegion,
			AssuredCountry,
			RiskLocationCountry,
			OnShoreFlag,
			CASE 
				WHEN AllocationSource IN ('Genius US','Dragon','Lloyds US','AWW USA') THEN 'US Cat'
				WHEN AllocationSource IN ('AWW Int','Genius INT') THEN 'Int Cat'
				ELSE 'UNCODED'
			END AllocationSource,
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
			Sol2Key
		FROM
			IBNR.dbo.IBNR_WorkTable_QTD_Final
		WHERE 
			CatCode<>'-9999'
			AND SunPeriod=@Period_QTR_End
		GROUP BY
			PolicySource, 
			Sun_T1_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			Sun_T2_Code, 
			ActuarialLOB, 
			FinProdGroup, 
			PolicyYear, 
			AssumedDirectFlag, 
			StateCode, 
			TransactionASLOB, 
			AccidentYear,
			CatCode,
			TransactionICP,
			AWWFlag,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE],
			MasterRegion,
			AssuredCountry,
			RiskLocationCountry,
			OnShoreFlag,
			CASE 
				WHEN AllocationSource IN ('Genius US','Dragon','Lloyds US','AWW USA') THEN 'US Cat'
				WHEN AllocationSource IN ('AWW Int','Genius INT') THEN 'Int Cat'
				ELSE 'UNCODED'
			END ,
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
			Sol2Key

		
			UPDATE IBNR.admin.LastBuild SET LastBuildDate=GETDATE() WHERE AllocationSource='LastQTD_LossBuildDate';

	END
						

END
