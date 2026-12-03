-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_ITD_Incurred_Build

-- sp_IBNR_ITD_Incurred_Build '2019/12'
CREATE 

PROCEDURE [dbo].[sp_IBNR_ITD_Incurred_Build]
	@Period VARCHAR(7)
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_ITD_Incurred_Build
	**		Desc:	Builds the ITD incurred values to be used for intiial IBNR calcs
	**		Tables:  
	**			IBNR.dbo.IBNR_WorkTable_ITD_Final
				IBNR.dbo.IBNR_WorkTable_ITD_CAT
				IBNR.dbo.IBNR_WorkTable_ITD_INT_CAT
				IBNR.dbo.IBNR_WorkTable_ITD_US_CAT		**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		12/05/2011	Gray Eaastaugh	Initial release
	**      06/18/2013  Max Gluzman		Updates for AWW
	**		09/04/2013	Gray Eastaugh	Added MasterRegion field
			03/17/2014	Gray Eastaugh	Canada change for reserve group mapping (DNA / Risk location country = CANADA)
			12/15/2014	Gray Eastaugh	Bermuda re-org addition for usbusinesstype
			06/03/2015	Gray Eastaugh	Update to have Bermuda as USA stream
			06/04/2015	Gray Eastaugh	Update to include allocationsource field for mapping losses during pre-allocation
			05/27/2016	Gray Eastaugh	Update to use allocationsource function to determine the correct allocation source (except for claim fudge table it's still hard coded and static).
			09/29/2016	Gray Eastaugh	Update to include AWW Lloyds losses 
			2017-02-09	Gray Eaastug	Update to specify policy_source table prefix
			2017-10-19	Gray Eastaugh	Update to include AsiaPac and Rpt1 losses
			2017-12-17	Gray Eastaugh	Update to use loss area cd instead of Risk Location State code for Dragon cat losses
			2018-02-08	Gray Eastaugh	Update to include CededPolicyNumber for special targeted allocations
			2018-03-15	Gray Eastaugh	Update to only build if we haven't built for the past 8 hours
			2018-12-11	Gray Eastaugh	Update to include CededPolicyNumber for special targeted allocations (Genius CAT)
			2019-01-30	Gray Eastaugh	Update to include the exlcusion for Procede one time CEDED OSLR FX Fix
			2019-06-18	Gray Eastaugh	Update to fix ceded policy target allocation calculation of gross/ceded measures for US Cats and optimize
			2019-09-20	Gray Eastaugh	Exclude Premium source
			2019-10-16	Gray Eastaugh	Add Premium source for Labuan and use actuariallob from RS Direct Claim, update rpt currency logic for AsiaPac
			2020-04-22	Gray Eastaugh	Add logic to include level 3 cat code 
			2020-05-25	Gray Eastaugh	Add logic for Genius Labuan to use RSC actuarial lob
			2020-12-21	Gray Eastaugh	Update to filter out specific Covid Cats and make them attrional losses for IBNR purposes
	******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
BEGIN



	DECLARE @LastIBNRLossBuildDate DATETIME 
	SELECT @LastIBNRLossBuildDate=ISNULL(LastBuildDate,'1987-10-08') FROM ibnr.admin.LastBuild WHERE AllocationSource='LastITD_LossBuildDate';

	-- Secondary check for any new target Ceded Policy Numbers for US CAT
	DECLARE @CheckCededPol INT =0
	SELECT @CheckCededPol=COUNT(0) FROM 
		(SELECT DISTINCT ISNULL(CededPolicyNumber,'Uncoded') AS CededPolicyNumber FROM IBNR.dbo.stg_ADJ_US_Cat WHERE  ADJPeriod =@Period) T1
			FULL OUTER JOIN
		(SELECT DISTINCT CededPolicyNumber FROM IBNR.dbo.IBNR_Worktable_ITD_US_CAT ) T2 
			ON T2.CededPolicyNumber = T1.CededPolicyNumber
	WHERE T1.CededPolicyNumber IS NULL OR T2.CededPolicyNumber IS NULL

	
	
	IF DATEDIFF(HOUR,@LastIBNRLossBuildDate,GETDATE())>8 --OR @CheckCededPol>0
	BEGIN


			SET NOCOUNT ON

			DECLARE @Period_QTR_End VARCHAR(10)		
			SET @Period_QTR_End=REPLACE(@Period,'/','0')

			DECLARE @ITD_Accounting_Period_Date DATETIME = CAST(LEFT(@Period_QTR_End,4) + '-' + RIGHT(@Period_QTR_End,2) +'-01' as DATETIME)


			SELECT 
				CASE WHEN CLAIM_SOURCE='iVOS' THEN 'DRAGON' ELSE CLAIM_SOURCE END as POLICYSOURCE,
				CASE  
					WHEN RSC.source_key=6 OR (rsc.source_key=2 AND RSC.L01='ALB' AND isnull(ATT_POL.AwwFlag,'N')='N') THEN rsc.ActuarialLOB COLLATE DATABASE_DEFAULT 
					WHEN RSC.TRANSACTION_INS_CD='DNA' AND POL.RISK_LOC_CTRY_NAME='CANADA' AND MAP_DRG_ACT_LOB.RESERVEGROUP IS NOT NULL AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y' THEN MAP_DRG_ACT_LOB.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
					WHEN ATT_POL.POLICY_SOURCE='DRAGON' AND MAP_DRG_ACT_LOB.RESERVEGROUP IS NOT NULL AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y' THEN MAP_DRG_ACT_LOB.RESERVEGROUP COLLATE DATABASE_DEFAULT 
					ELSE ATT_POL.ACTUARIAL_LOB COLLATE DATABASE_DEFAULT
				END  as ActuarialLOB,
				ISNULL(CAST(YEAR(CLM.DT_LOSS_FROM) as VARCHAR(10)),'Uncoded') as AccidentYear,
				CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN RSC.TRANSACTION_INS_CD ELSE POL.INSRD_CD END  as InsurerCode,
				POL.BRANCH_CD BranchCode,
				CASE
					WHEN POL.PLCY_NBR='P000075' THEN 'GEN'
					WHEN POL.PLCY_NBR IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
					WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD IN ('RET') THEN 'RET'
					WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'
					WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD ='ENER' THEN 'ENER'
					WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD ='TRSM' THEN 'TRSM'
					WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD ='FGP' THEN 'FGP'
					WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.POLICY_SOURCE='DRAGON' THEN 'GEN'
					WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.ACTUARIAL_LOB LIKE '%Property%' THEN 'GEN'
					WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.ACTUARIAL_LOB LIKE '% GP%' THEN 'GEN'
					WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.ACTUARIAL_LOB LIKE '%Energy%' THEN 'ENER'
					ELSE POL.PLCY_PROD_DEPT_CD 
				END	COLLATE DATABASE_DEFAULT as Sun_T2_Code,
				CAST(
				CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN ISNULL(CLM.LOSS_AREA_CD,'-9999') ELSE 
					CASE WHEN ISNULL(POL.RISK_LOC_ST_CD, '-9999')='Not classified at this level' THEN '-9999' ELSE ISNULL(POL.RISK_LOC_ST_CD, '-9999') END
				 END AS VARCHAR(30)) StateCode,
				CASE WHEN CLM.LVL1_CAT_CD<>'-9999' THEN CLM.LVL1_CAT_CD
							 WHEN CLM.LVL2_CAT_CD<>'-9999' THEN CLM.LVL2_CAT_CD
							 WHEN clm.LVL3_CAT_CD<>'-9999' THEN CLM.LVL3_CAT_CD
							ELSE '-9999'
					END as CatCode,
				RSC.CLM_TXN_ASLOB as ASLOB,
				SUM(RSC.CLM_PD_USD) as ClaimPaidUSD,
				SUM(RSC.CLM_PD_RI_USD) as ClaimPaidRIUSD,
				SUM(RSC.CLM_RES_USD) as ClaimReserveUSD,
				SUM(RSC.clm_res_usd_GL_monthly) as ClaimReserveUSD_FX,
				SUM(RSC.CLM_RES_RI_USD) as ClaimReserve_RI_USD,
				SUM(rsc.clm_res_ri_usd_GL_monthly) AS ClaimReserve_RI_USD_FX,
				isnull(ATT_POL.AwwFlag,'N') as AwwFlag, 
				isnull(ATT_POL.MasterAffiliateFlag,'-9999') as MasterAffiliateFlag,
				CAST(CASE WHEN POL.BRCH_GRP_NAME = 'USA' THEN 'USA' WHEN Pol.BRCH_GRP_NAME='Bermuda' AND POL.PLCY_PROD_DEPT_CD<>'C9' THEN 'USA' ELSE 'INT' END as VARCHAR(10)) as MasterRegion,
				CAST(NULL AS VARCHAR(15)) as	 AllocationSource,
				CASE WHEN ISNULL(RSC.RPTCURR1_CD,'')='' THEN 'USD' ELSE RSC.RPTCURR1_CD END as Rpt1CurCode,
				SUM(CASE WHEN ISNULL(RSC.RPTCURR1_CD,'')='' THEN RSC.CLM_PD_USD ELSE  RSC.CLM_PD_ORIG * RSC.RPTCURR1 END) as GrossPaidRpt1,
				SUM(CASE WHEN ISNULL(RSC.RPTCURR1_CD,'')='' THEN RSC.CLM_PD_RI_USD ELSE  RSC.CLM_PD_RI_ORIG  * RSC.RPTCURR1 END) as CededPaidRpt1,
				SUM(CASE WHEN ISNULL(RSC.RPTCURR1_CD,'')='' THEN RSC.clm_res_usd_GL_monthly ELSE RSC.CLM_RES_ORIG * RSC.RPTCURR1 END) as GrossReserveRpt1,
				SUM(CASE WHEN ISNULL(RSC.RPTCURR1_CD,'')='' THEN RSC.clm_res_ri_usd_GL_monthly ELSE RSC.CLM_RES_RI_ORIG * RSC.RPTCURR1 END) as CededReserveRpt1,
				RSC.L04,
				RI_POL.PLCY_NBR AS CededPolicyNumber
			INTO 
				#IBNR_WorkTable_ITD_Temp
			FROM 
				EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RSC INNER JOIN 
				EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON CLM.BE_ID=RSC.CLM_SECT_OID INNER JOIN
				EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID INNER JOIN
				EDW_PREPROD.dbo.MAP_POLICY_RI RI_POL ON RSC.CEDED_MSTR_PLCY_OID=RI_POL.BE_ID INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL ON POL.MSTR_PLCY_CD=ATT_POL.MSTR_PLCY_CD INNER JOIN
				EDW_PREPROD.dbo.ATT_AMOUNT_RETAINED_FLAG RET ON RSC.AMOUNT_RETAINED_FLAG_OID=RET.BE_ID AND RET.END_DATE='12/31/9999' LEFT OUTER JOIN
				EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE MAP_DRG_ACT_LOB ON RSC.FINPRODGROUP=MAP_DRG_ACT_LOB.FINANCIAL_PRODUCT_GRP COLLATE DATABASE_DEFAULT LEFT OUTER JOIN
				IBNR.map.TransactionInsurer MapInsurer ON POL.INSRD_CD=MapInsurer.TransactionInsurerCode COLLATE database_default 
			WHERE
					RSC.accounting_period_date <= @ITD_Accounting_Period_Date 
					AND RET.BE_NAME='Not Retained'
					AND 
					(
					POL.INSRD_CD NOT in ('AWAL','AWLL')
					OR
					ATT_POL.AwwFlag='Y'
					OR
					POL.BRANCH_CD='LLYBDA'
					)
					AND ISNULL(RSC.CLM_TXN_HDR,'') NOT LIKE 'PROCEDE%HIST%ADJ'
					AND rsc.source_key NOT IN (5,7,18)
			GROUP BY
				CASE WHEN CLAIM_SOURCE='iVOS' THEN 'DRAGON' ELSE CLAIM_SOURCE END,
				CASE  
					WHEN RSC.source_key=6 OR (rsc.source_key=2 AND RSC.L01='ALB' AND isnull(ATT_POL.AwwFlag,'N')='N') THEN rsc.ActuarialLOB COLLATE DATABASE_DEFAULT 
					WHEN RSC.TRANSACTION_INS_CD='DNA' AND POL.RISK_LOC_CTRY_NAME='CANADA' AND MAP_DRG_ACT_LOB.RESERVEGROUP IS NOT NULL AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y' THEN MAP_DRG_ACT_LOB.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
					WHEN ATT_POL.POLICY_SOURCE='DRAGON' AND MAP_DRG_ACT_LOB.RESERVEGROUP IS NOT NULL AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y' THEN MAP_DRG_ACT_LOB.RESERVEGROUP COLLATE DATABASE_DEFAULT 
					ELSE ATT_POL.ACTUARIAL_LOB COLLATE DATABASE_DEFAULT
				END,
				ISNULL(CAST(YEAR(CLM.DT_LOSS_FROM) as VARCHAR(10)),'Uncoded'),
				CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN RSC.TRANSACTION_INS_CD ELSE POL.INSRD_CD END,
				POL.BRANCH_CD ,
				CASE
					WHEN POL.PLCY_NBR='P000075' THEN 'GEN'
					WHEN POL.PLCY_NBR IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
					WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD IN ('RET') THEN 'RET'
					WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'
					WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD ='ENER' THEN 'ENER'
					WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD ='TRSM' THEN 'TRSM'
					WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD ='FGP' THEN 'FGP'
					WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.POLICY_SOURCE='DRAGON' THEN 'GEN'
					WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.ACTUARIAL_LOB LIKE '%Property%' THEN 'GEN'
					WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.ACTUARIAL_LOB LIKE '% GP%' THEN 'GEN'
					WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND ATT_POL.ACTUARIAL_LOB LIKE '%Energy%' THEN 'ENER'
					ELSE POL.PLCY_PROD_DEPT_CD 
				END	COLLATE DATABASE_DEFAULT,
				CAST(CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN ISNULL(CLM.LOSS_AREA_CD,'-9999') ELSE 
					CASE WHEN ISNULL(POL.RISK_LOC_ST_CD, '-9999')='Not classified at this level' THEN '-9999' ELSE ISNULL(POL.RISK_LOC_ST_CD, '-9999') END
					END as VARCHAR(30)),
				RSC.CLM_TXN_ASLOB,
				CASE WHEN CLM.LVL1_CAT_CD<>'-9999' THEN CLM.LVL1_CAT_CD
							 WHEN CLM.LVL2_CAT_CD<>'-9999' THEN CLM.LVL2_CAT_CD
							 WHEN clm.LVL3_CAT_CD<>'-9999' THEN CLM.LVL3_CAT_CD
							ELSE '-9999'
				END,
				isnull(ATT_POL.AwwFlag,'N'), 
				isnull(ATT_POL.MasterAffiliateFlag,'-9999'),
				CAST(CASE WHEN POL.BRCH_GRP_NAME  = 'USA' THEN 'USA' WHEN Pol.BRCH_GRP_NAME='Bermuda' AND POL.PLCY_PROD_DEPT_CD<>'C9' THEN 'USA' ELSE 'INT' END as VARCHAR(10)),
				CASE WHEN ISNULL(RSC.RPTCURR1_CD,'')='' THEN 'USD' ELSE RSC.RPTCURR1_CD END,
				RSC.L04,
				RI_POL.PLCY_NBR		
    
			-- UPDATE the Allocation Source


			SELECT 	DISTINCT 
				InsurerCode AS TransactionInsurerCode,
				BranchCode AS TransactionBranchCode,
				PolicySource , 
				ISNULL(AwwFlag,'N') AS AwwFlag, 
				MasterRegion, Sun_T2_Code, 
				CAST(NULL AS VARCHAR(20)) AS AllocationSource 
			INTO 
				#AllocMapClaim
			FROM 
				#IBNR_WorkTable_ITD_Temp


			UPDATE 
				#AllocMapClaim
			SET
				AllocationSource=LookupAllocSource.AllocationSource
			FROM
				#AllocMapClaim Main OUTER APPLY
				(
					SELECT * FROM IBNR.dbo.GetAllocationSource (TransactionInsurerCode,TransactionBranchCode,PolicySource , ISNULL(AwwFlag,'N'), MasterRegion, Sun_T2_Code)  
				) LookupAllocSource



			UPDATE 
				#IBNR_WorkTable_ITD_Temp
			SET
				AllocationSource=AllocSrc.AllocationSource
			FROM
				#IBNR_WorkTable_ITD_Temp Main 
				JOIN #AllocMapClaim AllocSrc ON
					AllocSrc.TransactionInsurerCode = Main.InsurerCode
					AND AllocSrc.TransactionBranchCode = Main.BranchCode
					AND AllocSrc.AwwFlag = Main.AwwFlag
					AND AllocSrc.MasterRegion = Main.MasterRegion
					AND AllocSrc.PolicySource = Main.PolicySource
					AND AllocSrc.Sun_T2_Code = Main.Sun_T2_Code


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
				AllocationSource,
				Rpt1CurCode,
				SUM(GrossPaidRpt1) as GrossPaidRpt1,
				SUM(CededPaidRpt1) as CededPaidRpt1,
				SUM(GrossReserveRpt1) as GrossReserveRpt1,
				SUM(CededReserveRpt1) as CededReserveRpt1,
				T1.CededPolicyNumber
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
				AllocationSource,
				Rpt1CurCode,
				T1.CededPolicyNumber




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
				AllocationSource,
				CededPolicyNumber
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
				SUM(ClaimReserveUSD) AS ClaimReserveUSD, 
				SUM(ClaimReserveUSD) AS ClaimReserveUSD_FX, 
				SUM(ClaimReserveRIUSD) AS ClaimReserve_RI_USD, 
				SUM(ClaimReserveRIUSD) AS ClaimReserve_RI_USD_FX,
				'N' AS AwwFlag, 
				'-9999' AS MasterAffiliateFlag,
				CASE WHEN BranchCode='BERMUDA' AND Sun_T2_Code<>'C9' THEN 'USA' ELSE 'INT' END AS MasterRegion,
				CASE WHEN BranchCode='BERMUDA' AND Sun_T2_Code<>'C9' THEN 'Genius US' ELSE 'Genius INT' END AS AllocationSource,
				NULL AS CededPolicyNumber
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
	

	-- Special Covid exceptions
			UPDATE #IBNR_WorkTable_ITD_Temp2
			SET
				CatCode='-9999'
			WHERE 
				(AllocationSource IN ('Dragon','Aww USA') and CatCode='CVD20' AND ActuarialLOB <> 'Property')
				OR
				(AllocationSource IN ('Genius US') and CatCode='CVD20' AND ActuarialLOB <> 'Bermuda GP')
	-- End Special Covid exceptions

			--IF EXISTS (SELECT * FROM IBNR.dbo.sysobjects WHERE [name] = 'IBNR_WorkTable_ITD_Final')
			--DROP TABLE IBNR.dbo.IBNR_WorkTable_ITD_Final

			DELETE IBNR.dbo.IBNR_WorkTable_ITD_Final WHERE SunPeriod=@Period_QTR_End

			INSERT INTO IBNR.dbo.IBNR_WorkTable_ITD_Final
				(
				SunPeriod, 
				POLICYSOURCE, 
				ActuarialLOB, 
				AccidentYear, 
				CatCode, 
				ClaimPaidUSD, 
				ClaimPaidRIUSD, 
				ClaimReserveUSD, 
				ClaimReserveUSD_FX, 
				ClaimReserve_RI_USD, 
				ClaimReserve_RI_USD_FX, 
				AwwFlag, 
				MasterAffiliateFlag, 
				MasterRegion, 
				AllocationSource, 
				Rpt1CurCode, 
				GrossPaidRpt1, 
				GrossReserveRpt1, 
				CededPaidRpt1, 
				CededReserveRpt1
				)

			SELECT 
				@Period_QTR_End as SunPeriod,
				POLICYSOURCE, 
				ActuarialLOB,	
				AccidentYear,
				CatCode,
				SUM(ClaimPaidUSD) as ClaimPaidUSD,
				SUM(ClaimPaidRIUSD) as ClaimPaidRIUSD,
				SUM(ClaimReserveUSD) as ClaimReserveUSD, 
				sum(ClaimReserveUSD_FX) as ClaimReserveUSD_FX, 
				sum(ClaimReserve_RI_USD) as ClaimReserve_RI_USD, 
				sum(ClaimReserve_RI_USD_FX) as ClaimReserve_RI_USD_FX,
				AwwFlag, 
				MasterAffiliateFlag,
				MasterRegion,
				AllocationSource,
				Rpt1CurCode, 
				SUM(GrossPaidRpt1) as GrossPaidRpt1, 
				SUM(GrossReserveRpt1) as GrossReserveRpt1, 
				SUM(CededPaidRpt1) as CededPaidRpt1, 
				SUM(CededReserveRpt1) as CededReserveRpt1
			FROM
				#IBNR_WorkTable_ITD_Temp2 
			WHERE 
				CatCode='-9999'
			GROUP BY
				POLICYSOURCE, 
				ActuarialLOB,
				AccidentYear,
				CatCode,
				AwwFlag, 
				MasterAffiliateFlag,
				MasterRegion,
				AllocationSource,
				Rpt1CurCode
	


			-- Set up list of cededpolicynumbers that are being used for the current quarter special allocation

			DECLARE @PeriodADJ VARCHAR(10)
			SELECT @PeriodADJ= CASE 
									WHEN RIGHT(@Period,2) IN ('01','02','03') THEN LEFT(@Period,4) + '/03'
									WHEN RIGHT(@Period,2) IN ('04','05','06') THEN LEFT(@Period,4) + '/06'
									WHEN RIGHT(@Period,2) IN ('07','08','09') THEN LEFT(@Period,4) + '/09'
									WHEN RIGHT(@Period,2) IN ('10','11','12') THEN LEFT(@Period,4) + '/12'
									END

			SELECT DISTINCT ReserveGroup,AccidentYear,CatCode,InsurerCode,BranchCode,CededPolicyNumber INTO #CededPolList_INT
			FROM IBNR.dbo.stg_ADJ_US_Cat WHERE ADJPeriod=@PeriodADJ  AND ISNULL(InsurerCode,'')<>''
				
    
			IF EXISTS (SELECT * FROM IBNR.dbo.sysobjects WHERE [name] = 'IBNR_WorkTable_ITD_Final_INT_CAT')
			DROP TABLE IBNR.dbo.IBNR_WorkTable_ITD_Final_INT_CAT

			SELECT 
				@Period_QTR_End as SunPeriod,
				Main.POLICYSOURCE, 
				Main.ActuarialLOB,	
				Main.AccidentYear,
				Main.BranchCode,
				Main.InsurerCode,
				Main.CatCode,
				SUM(ClaimPaidUSD) as ClaimPaidUSD,
				SUM(ClaimPaidRIUSD) as ClaimPaidRIUSD,
				SUM(ClaimReserveUSD) as ClaimReserveUSD, 
				sum(ClaimReserveUSD_FX) as ClaimReserveUSD_FX, 
				sum(ClaimReserve_RI_USD) as ClaimReserve_RI_USD, 
				sum(ClaimReserve_RI_USD_FX) as ClaimReserve_RI_USD_FX,
				AwwFlag, 
				MasterAffiliateFlag,
				MasterRegion,
				CASE 
					WHEN AllocationSource IN ('Genius US','Dragon','Lloyds US') THEN 'US Cat'
					WHEN AllocationSource='Genius INT' THEN 'Int Cat'
					ELSE 'UNCODED'
				END AllocationSource,
				CASE 
					WHEN AllocationSource IN ('Genius US','Dragon','Lloyds US') THEN ISNULL(CedPol.CededPolicyNumber,'Uncoded')
					ELSE 'Uncoded'
				END COLLATE DATABASE_DEFAULT AS CededPolicyNumber
			INTO 
				IBNR.dbo.IBNR_WorkTable_ITD_Final_INT_CAT
			FROM
				#IBNR_WorkTable_ITD_Temp2 Main LEFT JOIN
				#CededPolList_INT CedPol 
					ON Main.CededPolicyNumber=CedPol.CededPolicyNumber COLLATE DATABASE_DEFAULT
					and Main.ActuarialLOB=CedPol.ReserveGroup COLLATE DATABASE_DEFAULT
					and Main.AccidentYear=CedPol.AccidentYear 
					and Main.InsurerCode=CedPol.InsurerCode COLLATE DATABASE_DEFAULT
					AND main.BranchCode=CedPol.BranchCode COLLATE DATABASE_DEFAULT
					AND main.CatCode=CedPol.CatCode COLLATE DATABASE_DEFAULT
			WHERE 
					ISNULL(Main.CatCode,'-9999') <>'-9999' 
					AND
					( 
					AllocationSource NOT IN ('Genius US','Dragon','Lloyds US') 
						OR 
						(
						main.AllocationSource IN ('Genius US','Lloyds US')   
						AND Main.BranchCode IN ('BERMUDA','BDA','LLYBDA')
						AND Main.InsurerCode IN ('AWAC','AWSW','AWAL')
						AND Main.PolicySource in ('GENIUS','OPENBOX')
						)
					)
					--		CatCode <>'-9999' and CatCode IS NOT NULL
			GROUP BY
				Main.POLICYSOURCE, 
				Main.ActuarialLOB,
				Main.AccidentYear,
				Main.CatCode,
				Main.BranchCode,
				Main.InsurerCode,
				AwwFlag, 
				MasterAffiliateFlag,
				MasterRegion,
						CASE 
						WHEN AllocationSource IN ('Genius US','Dragon','Lloyds US') THEN 'US Cat'
						WHEN AllocationSource='Genius INT' THEN 'Int Cat'
						ELSE 'UNCODED'
					END ,
				CASE 
					WHEN AllocationSource IN ('Genius US','Dragon','Lloyds US') THEN ISNULL(CedPol.CededPolicyNumber,'Uncoded')
					ELSE 'Uncoded'
				END COLLATE DATABASE_DEFAULT


			SELECT DISTINCT ReserveGroup,AccidentYear,CatCode,ASLOB,StateCode,CededPolicyNumber INTO #tmpCededPol2
			FROM IBNR.dbo.stg_ADJ_US_Cat WHERE ADJPeriod=@PeriodADJ 
	


			IF EXISTS (SELECT * FROM IBNR.dbo.sysobjects WHERE [name] = 'IBNR_Worktable_ITD_US_CAT')
			DROP TABLE IBNR.dbo.IBNR_Worktable_ITD_US_CAT

			SELECT
				SunPeriod, 
				CAST(main.POLICYSOURCE as VARCHAR(30)) as PolicySource, 
				CAST(main.ActuarialLOB as VARCHAR(100)) as ActuarialLOB, 
				CAST(main.StateCode as VARCHAR(30)) as StateCode,
				CAST(main.ASLOB as VARCHAR(30)) as ASLOB,
				main.AccidentYear, 
				CAST(main.CatCode as VARCHAR(25)) as CatCode, 
				SUM(ClaimPaidUSD) as ClaimPaidUSD, 
				SUM(ClaimPaidRIUSD) as ClaimPaidRIUSD, 
				SUM(ClaimReserveUSD) as ClaimReserveUSD, 
				SUM(ClaimReserveUSD_FX) as ClaimReserveUSD_FX, 
				SUM(ClaimReserve_RI_USD) as ClaimReserve_RI_USD, 
				SUM(ClaimReserve_RI_USD_FX) as ClaimReserve_RI_USD_FX,
				AwwFlag, 
				MasterAffiliateFlag,
				MasterRegion,
				CASE 
					WHEN AllocationSource IN ('Genius US','Dragon','Lloyds US','AWW Usa') THEN 'US Cat'
					WHEN AllocationSource IN ('Genius INT','Aww Int') THEN 'Int Cat'
					ELSE 'UNCODED'
				END AllocationSource,
				ISNULL(CedPol.CededPolicyNumber,'Uncoded') AS CededPolicyNumber
			INTO
				IBNR.dbo.IBNR_Worktable_ITD_US_CAT
			FROM 
				#IBNR_WorkTable_ITD_Temp2  Main LEFT JOIN
				#tmpCededPol2 CedPol 
					ON Main.ActuarialLOB=CedPol.ReserveGroup  COLLATE DATABASE_DEFAULT
					AND main.AccidentYear=CedPol.AccidentYear
					AND main.CatCode=CedPol.CatCode  COLLATE DATABASE_DEFAULT
					AND main.StateCode=CedPol.StateCode COLLATE DATABASE_DEFAULT
					AND main.ASLOB=cedpol.ASLOB  COLLATE DATABASE_DEFAULT
					AND Main.CededPolicyNumber=CedPol.CededPolicyNumber  COLLATE DATABASE_DEFAULT

			WHERE
				main.CatCode <>'-9999' and main.CatCode IS NOT NULL
			GROUP BY
				SunPeriod, 
				CAST(main.POLICYSOURCE as VARCHAR(30)), 
				CAST(main.ActuarialLOB as VARCHAR(100)), 
				CAST(main.StateCode as VARCHAR(30)),
				CAST(main.ASLOB as VARCHAR(30)),
				main.AccidentYear, 
				CAST(main.CatCode as VARCHAR(25)),
				AwwFlag, 
				MasterAffiliateFlag,
				MasterRegion,
				CASE 
					WHEN AllocationSource IN ('Genius US','Dragon','Lloyds US','AWW Usa') THEN 'US Cat'
					WHEN AllocationSource IN ('Genius INT','Aww Int') THEN 'Int Cat'
					ELSE 'UNCODED'
				END ,
				ISNULL(CedPol.CededPolicyNumber,'Uncoded')



			SET NOCOUNT OFF

			UPDATE IBNR.admin.LastBuild SET LastBuildDate=GETDATE() WHERE AllocationSource='LastITD_LossBuildDate';

	END

END
						

