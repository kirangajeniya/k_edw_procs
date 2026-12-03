-- Database: IBNR
-- Schema: dbo
-- Procedure: spCreate_QTR_Loss_Summary_LloydsDirect

-- exec dbo.spCreate_QTR_Loss_Summary_LloydsDirect '2019001','2019003','2019003'
CREATE  PROCEDURE [dbo].[spCreate_QTR_Loss_Summary_LloydsDirect]
	@Period_QTR_Start VARCHAR(10),
	@Period_QTR_End VARCHAR(10),
	@Period VARCHAR(7)
AS 
	/*****************************************************************************
	**		Name:	dbo.spCreate_QTR_Loss_Summary_LloydsDirect
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		01/30/2014	Gray Eastaugh	Initial Version
			03/13/2014	Gray Eastaugh	Update to use correct Openbox FX instead of TIRS or Genius rates (difference percision)
			09/19/2014	Gray Eastaugh	Update for Bermuda retro - use branch code to delineate Lloyds business instead of insurer code
			10/29/2015	Gray Eastaugh	Update for GL6 field and original currency
			12/29/2015	Gray Eastaugh	Update to use UW year on losses instead of YEAR(INCEPT)
			2016-12-13	Gray Eastaugh	Update to include SOl2Key for reporting needs
			2017-03-17	Gray Eastaugh	Update to exclude un-auth claim amounts
			2017-09-06	Gray Eastaugh	Update to support Lloyds Bermuda under separate US stream
			2019-01-30	Gray Eastaugh	Update to exclude one time Procede Histor
	******************************************************************************/
 BEGIN



	DECLARE @LastIBNRLossBuildDate DATETIME 
	SELECT @LastIBNRLossBuildDate=ISNULL(LastBuildDate,'1987-10-08') FROM ibnr.admin.LastBuild WHERE AllocationSource='LastQTD_LloydsLossBuildDate';
	
	IF DATEDIFF(HOUR,@LastIBNRLossBuildDate,GETDATE())>8
	BEGIN



		DECLARE @Period_Start VARCHAR(10)	-- The first month of the YTD period
		DECLARE @Period_End VARCHAR(10)		-- THe last month of the YTD period
		SET @Period_Start=LEFT(@Period_QTR_Start,4) + 'M' + RIGHT(@Period_QTR_Start,2)
		SET @Period_End=LEFT(@Period_QTR_End,4) + 'M' + RIGHT(@Period_QTR_End,2)


		SELECT
			CLAIM_SOURCE  as POLICYSOURCE,
			ATT_POL.ACTUARIAL_LOB COLLATE DATABASE_DEFAULT 	as ActuarialLOB,
			POL.BRANCH_CD BranchCode,
			POL.INSRD_CD   as InsurerCode,
			CASE WHEN ATT_POL.US_BUSINESS_TYPE_FLAG='-9999' THEN 'I' ELSE ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X') END as Sun_T1_Code,
			CASE
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'
				ELSE POL.PLCY_PROD_DEPT_CD 
			END	COLLATE DATABASE_DEFAULT as Sun_T2_Code,
			POL.UW__1 as PolicyYear,
			POL.ASSMD_DIRECT_CD as AssumedDirectFlag,
			ISNULL(CAST(YEAR(CLM.DT_LOSS_FROM) as VARCHAR(10)),'Uncoded') as AccidentYear,
			CAST(CASE WHEN ISNULL(POL.RISK_LOC_ST_CD, '-9999')='Not classified at this level' THEN '-9999' 
				ELSE ISNULL(POL.RISK_LOC_ST_CD, '-9999') END as VARCHAR(30)) as StateCode,
			CLM_TXN_ASLOB as TransactionASLOB,
			CURR.OLD_ORIG_CURR_CD as CurrencyCode,
			CASE WHEN CLM.LVL1_CAT_CD<>'-9999' THEN CLM.LVL1_CAT_CD
						 WHEN CLM.LVL2_CAT_CD<>'-9999' THEN CLM.LVL2_CAT_CD
						ELSE '-9999'
				END as CatCode,
			REPLACE(CLM_PERIOD.MONTH_CODE,'M','/') as ReportingPeriod,
			CASE WHEN ISNUMERIC(RSC.TransactionICP)=1 THEN CAST(CAST(RSC.TransactionICP as DECIMAL(6,5)) AS VARCHAR(10)) ELSE 'Uncoded' END as TransactionICP,
			SUM(RSC.CLM_RES_USD) as ClaimReserveUSD,
			SUM(RSC.CLM_RES_ORIG) as ClaimReserveUSD_FX,
			SUM(RSC.CLM_RES_RI_USD) as ClaimReserve_RI_USD,
			SUM(RSC.CLM_RES_RI_ORIG) as ClaimReserve_RI_USD_FX,
			SUM(RSC.CLM_PD_USD) as ClaimPaidUSD,
			SUM(RSC.CLM_PD_RI_USD) as ClaimPaidRIUSD,
			isnull(ATT_POL.AwwFlag,'N') as AwwFlag, 
			isnull(ATT_POL.MasterAffiliateFlag,'-9999') as MasterAffiliateFlag,
			isnull(AFF.[AFFILIATE_BRANCH_CD],'-9999')as [AFFILIATE_BRANCH_CD],
			isnull(AFF.[AFFILIATE_DEPT_CD],'-9999') as [AFFILIATE_DEPT_CD],
			isnull(AFF.[AFFILIATE_GL_T1CODE],'-9999') as [AFFILIATE_GL_T1CODE],
			CAST(CASE WHEN POL.BRANCH_CD IN ('LLYBDA') THEN 'USA' ELSE 'INT' END as VARCHAR(10)) as MasterRegion,
	   		ISNULL(ASSRD_CTRY,'Uncoded') as AssuredCountry,
			ISNULL(RISK_LOC_CTRY_NAME,'Uncoded') as RiskLocationCountry,
			ISNULL(SIF_OIF,'Uncoded') as OnShoreFlag	,
			CASE WHEN POL.PROD_GRP_NAME='Property' THEN 'P' ELSE 'C' END as PropCasFlag,
			SUM(RSC.CLM_RES_ORIG) as ClaimReserveOrigCur,
			SUM(RSC.CLM_RES_RI_ORIG) as CededClaimReserveOrigCur,
			SUM(RSC.CLM_PD_ORIG) as ClaimPaidOrigCur,
			SUM(RSC.CLM_PD_RI_ORIG) as CededClaimPaidOrigCur,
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
			EDW_PREPROD.dbo.ATT_PLCY_AFFILIATE_EDW AFF ON ATT_POL.PLCY_NBR=AFF.PLCY_NBR
		WHERE
				CLM_PERIOD.MONTH_CODE BETWEEN @Period_Start AND @Period_End 
				AND RET.BE_NAME='Not Retained'
				AND POL.INSRD_CD IN ('AWAL','AWLL')
				AND AUTH.AUTH_STATUS_NAME<>'Un-Authorised'
				AND ISNULL(RSC.CLM_TXN_HDR,'') NOT LIKE 'PROCEDE%HIST%ADJ'
		GROUP BY 
			CLAIM_SOURCE,
			ATT_POL.ACTUARIAL_LOB COLLATE DATABASE_DEFAULT,
			POL.BRANCH_CD ,
			POL.INSRD_CD  ,
			POL.BRANCH_CD ,
			CASE WHEN ATT_POL.US_BUSINESS_TYPE_FLAG='-9999' THEN 'I' ELSE ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X') END,
			CASE
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'
				ELSE POL.PLCY_PROD_DEPT_CD 
			END	,
			POL.UW__1,
			POL.ASSMD_DIRECT_CD,
			ISNULL(CAST(YEAR(CLM.DT_LOSS_FROM) as VARCHAR(10)),'Uncoded'),
			CASE WHEN ISNULL(POL.RISK_LOC_ST_CD, '-9999')='Not classified at this level' THEN '-9999' 
				ELSE ISNULL(POL.RISK_LOC_ST_CD, '-9999') END,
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
			CAST(CASE WHEN POL.BRANCH_CD IN ('LLYBDA') THEN 'USA' ELSE 'INT' END as VARCHAR(10)),
   	   		ISNULL(ASSRD_CTRY,'Uncoded') ,
			ISNULL(RISK_LOC_CTRY_NAME,'Uncoded') ,
			ISNULL(SIF_OIF,'Uncoded') ,
			CASE WHEN POL.PROD_GRP_NAME='Property' THEN 'P' ELSE 'C' END,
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



	



		UPDATE 
			#IBNR_WorkTable_QTD_Reserves_Temp
		SET
			ClaimReserveUSD_FX= CASE WHEN FX.EXCHANGE_RATE is NULL THEN ClaimReserveUSD ELSE ClaimReserveUSD_FX * FX.EXCHANGE_RATE END ,
			ClaimReserve_RI_USD_FX= CASE WHEN FX.EXCHANGE_RATE is NULL THEN ClaimReserve_RI_USD ELSE ClaimReserve_RI_USD_FX * FX.EXCHANGE_RATE END
		FROM
			#IBNR_WorkTable_QTD_Reserves_Temp T1 LEFT OUTER JOIN
			(SELECT DISTINCT 
				K1CURRENCY_CODE,
				CAST(YEAR(K1PERIOD_OF_TIME) as VARCHAR(4)) + CASE WHEN MONTH(K1PERIOD_OF_TIME)<10 THEN '/0' + CAST(MONTH(K1PERIOD_OF_TIME) as VARCHAR(2)) ELSE '/' + CAST(MONTH(K1PERIOD_OF_TIME) as VARCHAR(2)) END as FXPeriod,
				EXCHANGE_RATE
			 FROM EDW_PREPROD.dbo.EDW_TIRS_ROE
			 WHERE ISNUMERIC(TIRS_CURRENCY_CODE)=0 ) FX ON 
				T1.ReportingPeriod=FX.FXPeriod collate DATABASE_DEFAULT AND 
				T1.CurrencyCode=FX.K1CURRENCY_CODE  collate DATABASE_DEFAULT	
		

		SELECT 
			t1.POLICYSOURCE, ActuarialLOB, BranchCode, InsurerCode, Sun_T1_Code, Sun_T2_Code, PolicyYear,
			AssumedDirectFlag,AccidentYear,StateCode,TransactionASLOB,
			ISNULL(T2.SunCatCode,'-9999') as CatCode,
			TransactionICP,
			SUM(ClaimReserveUSD) as ClaimReserveUSD, 
			sum(ClaimReserveUSD_FX) as ClaimReserveUSD_FX, 
			sum(ClaimReserve_RI_USD) as ClaimReserve_RI_USD, 
			sum(ClaimReserve_RI_USD_FX) as ClaimReserve_RI_USD_FX,
			SUM(ClaimPaidUSD) as ClaimPaidUSD,
			SUM(ClaimPaidRIUSD) as ClaimPaidRIUSD,
			AwwFlag,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE],
			MasterRegion,
			AssuredCountry,
			RiskLocationCountry,
			OnShoreFlag,
			PropCasFlag,
			SUM(ClaimReserveOrigCur) as ClaimReserveOrigCur,
			SUM(CededClaimReserveOrigCur) as CededClaimReserveOrigCur,
			SUM(ClaimPaidOrigCur) as ClaimPaidOrigCur,
			SUM(CededClaimPaidOrigCur) as CededClaimPaidOrigCur,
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
			CurrencyCode AS OrigCurCode,
			Sol2Key
		INTO 
			#IBNR_WorkTable_QTD_Reserves
		FROM 
			#IBNR_WorkTable_QTD_Reserves_Temp T1 INNER JOIN
			IBNR.dbo.CatCode_Mapping T2 
				ON T1.CatCode=T2.EDWCatCode collate DATABASE_DEFAULT
				and t1.POLICYSOURCE=t2.POLICYSOURCE collate DATABASE_DEFAULT
		GROUP BY
			t1.POLICYSOURCE, ActuarialLOB, BranchCode, InsurerCode, Sun_T1_Code, Sun_T2_Code, PolicyYear,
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
			PropCasFlag,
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
			CurrencyCode,
			Sol2Key



		

		-- CAT Losses that need to be factored into the CAT QTR change

		DELETE  IBNR.dbo.IBNR_WorkTable_QTD_LloydsDirect WHERE SunPeriod=@Period

		INSERT INTO
			IBNR.dbo.IBNR_WorkTable_QTD_LloydsDirect
			(
			SunPeriod, 
			PolicySource, 
			Sun_T1_Code, 
			TransactionBranchCode, 
			TransactionInsurerCode, 
			Sun_T2_Code, 
			ActuarialLOB, 
			YearOfAccount, 
			AssumedDirectFlag, 
			StateCode, 
			TransactionASLOB, 
			AccidentYear,
			CatCode,	
			TransactionICP,
			CatLossTotalUSD,
			CatLossTotalCededUSD,
			CatLossTotalFXUSD,
			CatLossTotalCededFXUSD,
			AWWFlag,
			MasterAffiliateFlag,
			[AFFILIATE_BRANCH_CD],
			[AFFILIATE_DEPT_CD],
			[AFFILIATE_GL_T1CODE],
			MasterRegion,
			AssuredCountry,
			RiskLocationCountry,
			OnShoreFlag,
			PropCasFlag,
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
			ClaimReserveOrigCur,
			CededClaimReserveOrigCur,
			ClaimPaidOrigCur,
			CededClaimPaidOrigCur,
			CatLossTotalOrigCur,
			CatLossTotalCededOrigCur,
			Sol2Key
			)
		SELECT 
			@Period as SunPeriod, 
			PolicySource collate database_default as PolicySource, 
			Sun_T1_Code COLLATE database_default as Sun_T1_Code, 
			BranchCode COLLATE database_default as TransactionBranchCode, 
			InsurerCode COLLATE database_default as TransactionInsurerCode, 
			Sun_T2_Code COLLATE database_default as Sun_T2_Code, 
			ActuarialLOB COLLATE database_default as ActuarialLOB, 
			PolicyYear,
			AssumedDirectFlag  COLLATE database_default as AssumedDirectFlag,
			StateCode COLLATE database_default as StateCode,
			TransactionASLOB COLLATE database_default as TransactionASLOB,
			AccidentYear COLLATE database_default as AccidentYear,
			CatCode COLLATE database_default as CatCode,
			TransactionICP COLLATE database_default as TransactionICP,
			SUM(ClaimPaidUSD   + ClaimReserveUSD) as CatLossTotalUSD,
			SUM(ClaimPaidRIUSD + ClaimReserve_RI_USD) as CatLossTotalCededUSD,
			SUM(ClaimPaidUSD   + ClaimReserveUSD_FX) as CatLossTotalFXUSD,
			SUM(ClaimPaidRIUSD + ClaimReserve_RI_USD_FX) as CatLossTotalCededFXUSD,
			AwwFlag COLLATE database_default as AwwFlag,
			T2.MasterAffiliateFlag  COLLATE database_default  as MasterAffiliateFlag,
			AFFILIATE_BRANCH_CD COLLATE database_default  as AFFILIATE_BRANCH_CD ,
			AFFILIATE_DEPT_CD COLLATE database_default  as AFFILIATE_DEPT_CD ,
			AFFILIATE_GL_T1CODE COLLATE database_default  as AFFILIATE_GL_T1CODE 		,
			MasterRegion  COLLATE database_default as MasterRegion,  
			AssuredCountry  COLLATE database_default  as AssuredCountry,
			RiskLocationCountry  COLLATE database_default as RiskLocationCountry ,
			OnShoreFlag COLLATE database_default as OnShoreFlag,
			PropCasFlag COLLATE database_default as PropCasFlag,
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
			SUM(ClaimReserveOrigCur) AS ClaimReserveOrigCur,
			SUM(CededClaimReserveOrigCur) AS CededClaimReserveOrigCur,
			SUM(ClaimPaidOrigCur) AS ClaimPaidOrigCur,
			SUM(CededClaimPaidOrigCur) AS CededClaimPaidOrigCur,
			SUM(ClaimReserveOrigCur + ClaimPaidOrigCur) AS CatLossTotalOrigCur,
			SUM(CededClaimReserveOrigCur + CededClaimPaidOrigCur) AS CatLossTotalCededOrigCur,
			Sol2Key
		FROM 
			#IBNR_WorkTable_QTD_Reserves T2 
		GROUP BY
			PolicySource, 
			Sun_T1_Code, 
			BranchCode, 
			InsurerCode, 
			Sun_T2_Code, 
			ActuarialLOB, 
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
			PropCasFlag,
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

			
			UPDATE IBNR.admin.LastBuild SET LastBuildDate=GETDATE() WHERE AllocationSource='LastQTD_LloydsLossBuildDate';

	END
						
END