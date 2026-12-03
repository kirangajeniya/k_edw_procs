-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_ITD_Incurred_Build_LloydsDirect


-- sp_IBNR_ITD_Incurred_Build_LloydsDirect '2019006','2019006'
CREATE PROCEDURE [dbo].[sp_IBNR_ITD_Incurred_Build_LloydsDirect]
	@Period VARCHAR(7), -- Period for ITD end date (last available monthly data date)
	@RunPeriod VARCHAR(7) -- Actual Quarter end to tie in with ultimates
AS 

	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_ITD_Incurred_Build_sp_IBNR_ITD_Incurred_Build_Lloyds_Direct
	**		Desc:	Builds the ITD incurred values to be used for intiial IBNR calcs for Lloyds Direct business
	**		Tables:  
	**			IBNR.dbo.IBNR_WorkTable_ITD_Final_Lloyds_Direct
				IBNR.dbo.IBNR_WorkTable_ITD_CAT_Lloyds_Direct

	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		01/13/2014	Gray Eaastaugh	Initial release
			10/27/2014	Gray Eastaugh	Update for Lloyds to use the branch code to make sure Bermuda Retro treaty works
			03/25/2015  Gray Eastaugh	Update to use AWAL/AWLL instead as this is more consistant
			12/29/2015	Gray Eastaugh	Update to use UW Year on losses instead of Year(incept)
			2017-09-06	Gray Eastaugh	Update to include Lloyds Bermuda stream
			2018-03-15	Gray Eastaugh	Update to only rebuild the losses if they haven't been reloaded in the past 8 hours
			2018-12-26	Gray Eastaugh	Update to include manual patches for bad Lloyds claims
			2019-01-01	Gray Eastaugh	Update to exclude one time Procede CEDED OSLR FX Fixes period 2019-01
			2019-08-29	Gray Eastaugh	Remove policy source from the final grouping as it's causing an issue for same actuarial lob across multiple source systems
	******************************************************************************/

		
BEGIN


	DECLARE @LastIBNRLossBuildDate DATETIME 
	SELECT @LastIBNRLossBuildDate=ISNULL(LastBuildDate,'1987-10-08') FROM ibnr.admin.LastBuild WHERE AllocationSource='LastITD_LloydsLossBuildDate';
	
	IF DATEDIFF(HOUR,@LastIBNRLossBuildDate,GETDATE())>8
	BEGIN

-- Holding place to fix problem claims that keep resetting date of loss incorrectly during the build
	-- Clm 1	90140451015
	UPDATE EDW_PREPROD.dbo.map_clm_EDW SET DT_LOSS_FROM='2015-11-05' WHERE CLM_MSTR_REF='90140451015';

	-- Clm 2	60658601117
	UPDATE EDW_PREPROD.dbo.map_clm_EDW SET DT_LOSS_FROM='2017-01-01' WHERE CLM_MSTR_REF='60658601117';

	-- CLm 3	40563551217
	UPDATE EDW_PREPROD.dbo.map_clm_EDW SET DT_LOSS_FROM='2014-09-01' WHERE CLM_MSTR_REF='40563551217';

	-- CLm 4	60038621216
	UPDATE EDW_PREPROD.dbo.map_clm_EDW SET DT_LOSS_FROM='2016-09-01' WHERE CLM_MSTR_REF='60038621216';




		SET NOCOUNT ON

		DECLARE @Period_QTR_End VARCHAR(10)		
		SET @Period_QTR_End=REPLACE(@Period,'/','0')

		DECLARE @Period_End VARCHAR(10)	
		SET @Period_End=LEFT(@Period_QTR_End,4) + 'M' + RIGHT(@Period_QTR_End,2)

		SELECT 
		--	POL.PLCY_NBR,
			CLAIM_SOURCE  as POLICYSOURCE,
			ATT_POL.ACTUARIAL_LOB COLLATE DATABASE_DEFAULT   as ActuarialLOB,
			ISNULL(YEAR(CLM.DT_LOSS_FROM),0) as AccidentYear,
			ISNULL(POL.UW__1,0) as YearOfAccount,
			POL.INSRD_CD   as InsurerCode,
			POL.BRANCH_CD BranchCode,
			CASE WHEN ATT_POL.US_BUSINESS_TYPE_FLAG='-9999' THEN 'I' ELSE ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X') END as Sun_T1_Code,
			CASE
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'
				ELSE POL.PLCY_PROD_DEPT_CD 
			END	COLLATE DATABASE_DEFAULT as Sun_T2_Code,
			CAST(CASE WHEN ISNULL(POL.RISK_LOC_ST_CD, '-9999')='Not classified at this level' THEN '-9999' ELSE ISNULL(POL.RISK_LOC_ST_CD, '-9999') END as VARCHAR(30)) StateCode,
			CURR.ORIG_CURR_CD as CurrencyCode,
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
			CAST(CASE WHEN POL.BRANCH_CD IN ('LLYBDA') THEN 'USA' ELSE 'INT' END as VARCHAR(10)) as MasterRegion
		INTO 
			#IBNR_WorkTable_ITD_Temp
		FROM 
			EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RSC INNER JOIN 
			EDW_PREPROD.dbo.MAP_CLM_EDW CLM ON CLM.BE_ID=RSC.CLM_SECT_OID INNER JOIN
			EDW_PREPROD.dbo.MAP_TIME CLM_PERIOD ON RSC.REPORTING_DAY__OID=CLM_PERIOD.BE_ID INNER JOIN
			EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID INNER JOIN
			EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY CURR ON RSC.ORIG_ORIG_CURR_OID=CURR.BE_ID AND CURR.END_DATE='12/31/9999' INNER JOIN
			EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL ON POL.MSTR_PLCY_CD=ATT_POL.MSTR_PLCY_CD INNER JOIN
			EDW_PREPROD.dbo.ATT_AMOUNT_RETAINED_FLAG RET ON RSC.AMOUNT_RETAINED_FLAG_OID=RET.BE_ID AND RET.END_DATE='12/31/9999' 
		WHERE
				CLM_PERIOD.MONTH_CODE <= @Period_End 
				AND RET.BE_NAME='Not Retained'
				AND POL.INSRD_CD in ('AWAL','AWLL')
				AND ISNULL(RSC.CLM_TXN_HDR,'') NOT LIKE 'PROCEDE%HIST%ADJ'
		GROUP BY
			CLAIM_SOURCE ,
			ATT_POL.ACTUARIAL_LOB COLLATE DATABASE_DEFAULT,
			ISNULL(YEAR(CLM.DT_LOSS_FROM),0),
			ISNULL(POL.UW__1,0) ,
			POL.INSRD_CD,
			POL.BRANCH_CD ,
			CASE WHEN ATT_POL.US_BUSINESS_TYPE_FLAG='-9999' THEN 'I' ELSE ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X') END ,
			CASE
				WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND PLCY_LOB_CD IN ('GEN','INT') THEN 'GEN'
				ELSE POL.PLCY_PROD_DEPT_CD 
			END	COLLATE DATABASE_DEFAULT,
			CAST(CASE WHEN ISNULL(POL.RISK_LOC_ST_CD, '-9999')='Not classified at this level' THEN '-9999' ELSE ISNULL(POL.RISK_LOC_ST_CD, '-9999') END as VARCHAR(30)),
			RSC.CLM_TXN_ASLOB,
			CURR.ORIG_CURR_CD,
			REPLACE(CLM_PERIOD.MONTH_CODE,'M','/'),
			CASE WHEN CLM.LVL1_CAT_CD<>'-9999' THEN CLM.LVL1_CAT_CD
						 WHEN CLM.LVL2_CAT_CD<>'-9999' THEN CLM.LVL2_CAT_CD
						ELSE '-9999'
			END,
			isnull(ATT_POL.AwwFlag,'N'), 
			isnull(ATT_POL.MasterAffiliateFlag,'-9999'),
			CAST(CASE WHEN POL.BRANCH_CD IN ('LLYBDA') THEN 'USA' ELSE 'INT' END as VARCHAR(10))

		UPDATE 
			#IBNR_WorkTable_ITD_Temp
		SET
			ClaimReserveUSD_FX= CASE WHEN FX.EXCHANGE_RATE is NULL THEN ClaimReserveUSD ELSE ClaimReserveUSD_FX * FX.EXCHANGE_RATE END ,
			ClaimReserve_RI_USD_FX= CASE WHEN FX.EXCHANGE_RATE is NULL THEN ClaimReserve_RI_USD ELSE ClaimReserve_RI_USD_FX * FX.EXCHANGE_RATE END
		FROM
			#IBNR_WorkTable_ITD_Temp T1 LEFT OUTER JOIN
			(SELECT DISTINCT 
				K1CURRENCY_CODE,
				CAST(YEAR(K1PERIOD_OF_TIME) as VARCHAR(4)) + CASE WHEN MONTH(K1PERIOD_OF_TIME)<10 THEN '/0' + CAST(MONTH(K1PERIOD_OF_TIME) as VARCHAR(2)) ELSE '/' + CAST(MONTH(K1PERIOD_OF_TIME) as VARCHAR(2)) END as FXPeriod,
				EXCHANGE_RATE
			 FROM EDW_PREPROD.dbo.EDW_TIRS_ROE
			 WHERE ISNUMERIC(TIRS_CURRENCY_CODE)=0 ) FX ON 
				T1.ReportingPeriod=FX.FXPeriod collate DATABASE_DEFAULT AND 
				T1.CurrencyCode=FX.K1CURRENCY_CODE  collate DATABASE_DEFAULT	
		
		SELECT 
			@Period_QTR_End as SunPeriod,
			/*T1.POLICYSOURCE,*/ 
			ActuarialLOB,	
			AccidentYear,
			YearOfAccount,
			ISNULL(T2.SunCatCode,'-9999') as CatCode,
			BranchCode,
			InsurerCode,
			StateCode,
			ASLOB,
			SUM(ClaimPaidUSD) as ClaimPaidUSD,
			SUM(ClaimPaidRIUSD) as ClaimPaidRIUSD,
			SUM(ClaimReserveUSD) as ClaimReserveUSD, 
			sum(ClaimReserveUSD_FX) as ClaimReserveUSD_FX, 
			sum(ClaimReserve_RI_USD) as ClaimReserve_RI_USD, 
			sum(ClaimReserve_RI_USD_FX) as ClaimReserve_RI_USD_FX,
			AwwFlag, 
			MasterAffiliateFlag,
			CAST(MasterRegion as VARCHAR(10)) as MasterRegion
		INTO 
			#IBNR_WorkTable_ITD_Temp2
		FROM 
			#IBNR_WorkTable_ITD_Temp T1 LEFT OUTER JOIN
			IBNR.dbo.CatCode_Mapping T2 
				ON T1.CatCode=T2.EDWCatCode collate DATABASE_DEFAULT
				AND t1.POLICYSOURCE=t2.PolicySource collate DATABASE_DEFAULT
		GROUP BY
			/*t1.POLICYSOURCE, */
			ActuarialLOB,AccidentYear, YearOfAccount,ISNULL(T2.SunCatCode,'-9999'),		BranchCode,
			InsurerCode,StateCode,	ASLOB,
			AwwFlag, 
			MasterAffiliateFlag,
			CAST(MasterRegion as VARCHAR(10))


		DELETE 	IBNR.dbo.IBNR_WorkTable_ITD_Final_LloydsDirect WHERE SunPeriod=REPLACE(@RunPeriod,'/','0') and ITDPeriod=@Period_QTR_End 

		INSERT INTO 
			IBNR.dbo.IBNR_WorkTable_ITD_Final_LloydsDirect
			(
			SunPeriod, ITDPeriod, 
			/*POLICYSOURCE,*/
			ActuarialLOB, YearOfAccount, 
			AccidentYear, CatCode, ClaimPaidUSD, 
			ClaimPaidRIUSD, ClaimReserveUSD, ClaimReserveUSD_FX, 
			ClaimReserve_RI_USD, ClaimReserve_RI_USD_FX, 
			AwwFlag, MasterAffiliateFlag, MasterRegion
			)
		SELECT 
			REPLACE(@RunPeriod,'/','0') as SunPeriod,
			@Period_QTR_End as ITDPeriod, 
			/*POLICYSOURCE, */
			ActuarialLOB,	
			YearOfAccount,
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
			MasterRegion 
		FROM
			#IBNR_WorkTable_ITD_Temp2 
		GROUP BY
			/*POLICYSOURCE, */
			ActuarialLOB,
			YearOfAccount,	
			AccidentYear,
			CatCode,
			AwwFlag, 
			MasterAffiliateFlag,
			MasterRegion
	

		DELETE IBNR.dbo.IBNR_WorkTable_ITD_Final_CAT_LloydsDirect WHERE SunPeriod=REPLACE(@RunPeriod,'/','0') and ITDPeriod=@Period_QTR_End 


		INSERT INTO 
			IBNR.dbo.IBNR_WorkTable_ITD_Final_CAT_LloydsDirect
			(
			SunPeriod, ITDPeriod,/*POLICYSOURCE,*/
			ActuarialLOB, 
			YearOfAccount, AccidentYear, BranchCode, InsurerCode, 
			CatCode, ClaimPaidUSD, ClaimPaidRIUSD, ClaimReserveUSD, 
			ClaimReserveUSD_FX, ClaimReserve_RI_USD, ClaimReserve_RI_USD_FX, 
			AwwFlag, MasterAffiliateFlag, MasterRegion
			)
		SELECT 
			REPLACE(@RunPeriod,'/','0') as SunPeriod,
			@Period_QTR_End as ITDPeriod, 
			/*POLICYSOURCE, */
			ActuarialLOB,	
			YearOfAccount,
			AccidentYear,
			BranchCode, 
			InsurerCode, 
			CatCode,
			SUM(ClaimPaidUSD) as ClaimPaidUSD,
			SUM(ClaimPaidRIUSD) as ClaimPaidRIUSD,
			SUM(ClaimReserveUSD) as ClaimReserveUSD, 
			sum(ClaimReserveUSD_FX) as ClaimReserveUSD_FX, 
			sum(ClaimReserve_RI_USD) as ClaimReserve_RI_USD, 
			sum(ClaimReserve_RI_USD_FX) as ClaimReserve_RI_USD_FX,
			AwwFlag, 
			MasterAffiliateFlag,
			MasterRegion
		FROM
			#IBNR_WorkTable_ITD_Temp2 
		WHERE
			CatCode <>'-9999'	
		GROUP BY
			/*POLICYSOURCE, */
			ActuarialLOB,
			YearOfAccount,
			AccidentYear,
			BranchCode, 
			InsurerCode, 
			CatCode,
			AwwFlag, 
			MasterAffiliateFlag,
			MasterRegion
    

			SET NOCOUNT OFF

		
			UPDATE IBNR.admin.LastBuild SET LastBuildDate=GETDATE() WHERE AllocationSource='LastITD_LloydsLossBuildDate';



		END


END