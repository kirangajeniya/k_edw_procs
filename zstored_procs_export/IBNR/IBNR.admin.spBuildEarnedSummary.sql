-- Database: IBNR
-- Schema: admin
-- Procedure: spBuildEarnedSummary



-- admin.spBuildEarnedSummary '2025006'
CREATE PROCEDURE [admin].[spBuildEarnedSummary]
	@Period INT
AS 

	/*****************************************************************************
	**		Name:	admin.spBuildEarnedSummary
	**		Desc:	
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		12/05/2016	Gray Eastaugh	Initial verstion
			2018-12-16	Gray Eastaugh	Update to include Dragon specific fields to optimize
			2019-01-18	Gray Eastaugh	Update branch group to split Dragon into US/INT streams		
			2019-2-27	Gray Eastaugh	Update for policy exclusions
			2019-09-20	Gray Eastaugh	Update for Miami TradeCredit Exception
			2019-10-16	Gray Eastaugh	Update to include Premium Labuan Earnings
			2021-05-03	Gray Eastaugh	Update to include Premium Singapore and HongKong Earnings
			-- SD-182200_grayeastaugh_Replace_IBNR_Balance_AsiaPac_Part2

	******************************************************************************/
BEGIN


	
		DECLARE @LastIBNREarningBuildDate DATETIME 
		SELECT @LastIBNREarningBuildDate=ISNULL(LastBuildDate,'1987-10-08') FROM ibnr.admin.LastBuild WHERE AllocationSource='LastEarningBuildDate';

		DECLARE @LastEDW_EarningBuildDate DATETIME
		SELECT TOP 1 @LastEDW_EarningBuildDate=ISNULL(process_end_datetime,'1987-10-08') FROM ETL.dbo.etl_controller WITH (NOLOCK) WHERE group_name='earnings' AND (is_active=1 OR active='Y') ORDER BY group_sequence_number DESC,process_sequence_number desc


		IF @LastIBNREarningBuildDate<=@LastEDW_EarningBuildDate
		BEGIN


		-- Dragon Ceded Allocation set up Treaty table
			TRUNCATE TABLE IBNR.dbo.SwingRated_TreatyList

			INSERT INTO IBNR.dbo.SwingRated_TreatyList
				(
					CededPolicyID,
					CededPolicyNumber, 
					FinTreaty, 
					LayerNum, 
					MinRate, 
					LCF, 
					CommuteFlag, 
					CommuteDate, 
					SwingRated
				)
			SELECT 
				MapCedPol.CededPolicyID,
				DRG_TREATY.EDW_CededPolicyNumber as CededPolicyNumber,
				DRG_TREATY.FINTREATY as FinTreaty,
				CAST(LAYER_NUM as INT) as LayerNum,
				CAST(MinRate as DECIMAL(6,5)) as MinRate,
				CAST(LCF as DECIMAL(7,5)) as LCF,
				COMMUTEFLAG as CommuteFlag,
				COMMUTEDATE as CommuteDate,
				SWINGRATED as SwingRated
			FROM
				EDW_PREPROD.dbo.LOOKUP_DRAGON_RI_TREATY DRG_TREATY INNER JOIN
				IBNR.map.CededPolicy MapCedPol ON DRG_TREATY.EDW_CededPolicyNumber=MapCedPol.CededPolicyNumber COLLATE database_default


	
			DECLARE @Period_ITD VARCHAR(7) =LEFT(CAST(@Period AS VARCHAR(7)),4) + '/' + RIGHT(CAST(@Period AS VARCHAR(7)),2)

			IF EXISTS (SELECT * FROM sys.indexes WHERE name='idxWorkEarnPremium') 
				DROP INDEX work.EarnedPremiumSummary.idxWorkEarnPremium;

			IF EXISTS(SELECT * FROM sys.indexes WHERE name='idxWorkEarnPremium2')
				DROP INDEX  work.EarnedPremiumSummary.idxWorkEarnPremium2;


			TRUNCATE TABLE IBNR.work.EarnedPremiumSummary;

			INSERT INTO work.EarnedPremiumSummary
			(
				SunPeriod,
				PolicySource,
				PolicyNumber,
				PolicyYear,
				ActuarialLOB,
				TransactionInsurerCode,
				TransactionBranchCode,
				Sun_T1_Code,
				Sun_T2_Code,
				AccidentYear,
				TransactionASLOB,
				StateCode,
				FinProdGroup,
				TransactionICP,
				TransactionICPFlag,
				AssumedDirectFlag,
				ParticipantCode,
				CededPolicyNumber,
				Sol2Key,
				AssuredCountry,
				RiskLocationCountry,
				TransactionLob,
				OrigCurCode,
				MBU,
				L01,
				L02,
				L03,
				L05,
				L06,
				L07,
				L08,
				L09,
				L10,
				GD1,
				GD8,
				EarnPremUSD,
				EarnCededPremUSD,
				EarnPremOrigCur,
				EarnCededPremOrigCur,
				Rpt1CurCode,
 				EarnPremRpt1,
				EarnCededPremRpt1,
				InceptionDate,
				PolicyQuarter,
				PolicyMonth,
				SwingRated,
				SubjectPremiumEarnedUSD,
				TreatyKey,
				BranchGroup,
				AwwFlag,
				MasterAffiliateFlag,
				AFFILIATE_BRANCH_CD,
				AFFILIATE_DEPT_CD,
				AFFILIATE_GL_T1CODE/*,
				MasterRegion */
			)
			SELECT
				@Period as SunPeriod,
				PolicySource,
				[Policy Number] as PolicyNumber,
				YEAR([Inception Date]) as PolicyYear,
				CASE  
					WHEN TransactionInsurerCode='DNA' AND RiskLocationCountry='CANADA' AND ResMap.RESERVEGROUP IS NOT NULL AND ISNULL(Earn.AwwFlag,'N')<>'Y' THEN ResMap.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
					WHEN Earn.PolicySource='DRAGON' AND ResMap.RESERVEGROUP IS NOT NULL AND ISNULL(Earn.AwwFlag,'N')<>'Y' THEN ResMap.RESERVEGROUP COLLATE DATABASE_DEFAULT 
					ELSE Earn.ActuarialLOB 
				END COLLATE database_default as ActuarialLOB,
				Earn.TransactionInsurerCode,
				Earn.TransactionBranchCode,
				CASE 
					WHEN USBusinessType='International' THEN 'I'
					WHEN USBusinessType in ('Runoff','Uncoded') THEN 'X'
					WHEN USBusinessType='Brokerage' THEN 'B'
					WHEN USBusinessType='Specialty' THEN 'S'
					WHEN USBusinessType='Reinsurance' THEN 'R'
					ELSE 'X' 
				END  as Sun_T1_Code,
				CASE
					WHEN Earn.[Policy Number]='P000075' THEN 'GEN'
					WHEN Earn.[Policy Number] IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
					WHEN Earn.[Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
					WHEN Earn.[Product Department Code]= 'P1' AND LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
					WHEN Earn.[Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
					WHEN Earn.[Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
					WHEN Earn.[Product Department Code]= 'P1' AND LOB_CD ='RET' THEN 'RET'
					WHEN Earn.[Product Department Code]= 'P1' AND Earn.PolicySource='DRAGON' THEN 'GEN'
					WHEN Earn.[Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Property%' THEN 'GEN'
					WHEN Earn.[Product Department Code]= 'P1' AND ActuarialLOB LIKE '% GP%' THEN 'GEN'
					WHEN Earn.[Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Energy%' THEN 'ENER'
					ELSE Earn.[Product Department Code] 
				END	collate database_default Sun_T2_Code,
				YEAR([Accounting Period Date]) as AccidentYear,
				Earn.TransactionASLOB,
				CASE WHEN RiskLocationStateCode IN ('Not classified at this level','Not classi') THEN '-9999' ELSE RiskLocationStateCode END as StateCode,
				Earn.FinProdGroup,
				CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY)  ELSE CAST(0 as MONEY) END TransactionICP,
				LEFT(EARN.transactionICPFlag,1) AS TransactionICPFlag,
				CASE 
					WHEN AssumedDirectFlag='Assumed' THEN 'A'
					WHEN AssumedDirectFlag='Direct' THEN 'D'
					ELSE AssumedDirectFlag 
				END as AssumedDirectFlag,
				[Participant Code] as ParticipantCode,
				Earn.CededPolicyNumber AS CededPolicyNumber,
				solvency_II_regulatory_key as Sol2Key,
				ISNULL([Assured Country], '') as AssuredCountry,
				ISNULL(RiskLocationCountry,'') as RiskLocationCountry,
				LOB_CD as TransactionLob,
				OriginalCurrencyCode AS OrigCurCode,
				MBU,
				L01, 
				L02,
				L03,
				L05,
				L06, 
				L07,
				L08,
				L09,
				L10,
				GD1,
				GD8,
 				SUM([Earned Premium (USD)]) as EarnPremUSD,
 				SUM([Earned Ceded Premium (USD)]) as EarnCededPremUSD,
				SUM([Earned Premium (Original)]) AS EarnPremOrigCur,
				SUM([Earned Ceded Premium (Original)]) AS EarnCededPremOrigCur,
				CASE WHEN ISNULL(Earn.RPTCURR1_CD,'') IN ('','USD') THEN 'USD' ELSE Earn.RPTCURR1_CD END AS Rtp1CurCode,
				SUM([Earned Premium (RPTCURR1)]) AS EarnPremRpt1,
				SUM([Earn].[Earned Ceded Premium (RPTCURR1)]) AS EarnCededPremRpt1,
				Earn.[Inception Date] AS InceptionDate,
				DATEPART(QUARTER,Earn.[Inception Date]) AS PolicyQuarter,
				DATEPART(MONTH,Earn.[Inception Date]) AS PolicyMonth,
				ISNULL(SwingRated,'No') as SwingRated,
				SUM(case 
						WHEN PartCommute.CommuteFlag ='Y' AND Earn.[Accounting Period Date] > PartCommute.CommuteDate THEN 0
						WHEN RI_TREATY.COMMUTEFLAG ='Y' AND Earn.[Accounting Period Date] > RI_TREATY.CommuteDate THEN 0
						ELSE Earn.subjectpremiumearned 
					END	) as SubjectPremiumEarnedUSD,
				RI_TREATY.TreatyKey,
				Earn.BranchGroup,
				ISNULL(Earn.AwwFlag,'N') as AwwFlag,
				Earn.MasterAffiliateFlag,
				Earn.AFFILIATE_BRANCH_CD,
				Earn.AFFILIATE_DEPT_CD,
				Earn.AFFILIATE_GL_T1CODE/*,
				CASE WHEN BranchGroup ='USA' THEN 'USA' WHEN BranchGroup='Bermuda' AND Earn.[Product Department Code] <>'C9' THEN 'USA'  ELSE 'INT' END */
			FROM
				EARNINGS.dbo.TBL_EP_GP Earn 
				LEFT JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE ResMap ON Earn.FinProdGroup=ResMap.FINANCIAL_PRODUCT_GRP	 COLLATE DATABASE_DEFAULT
				LEFT  JOIN IBNR.dbo.SwingRated_TreatyList RI_TREATY ON Earn.CededPolicyNumber=RI_TREATY.CededPolicyNumber 
				LEFT  JOIN IBNR.dbo.TreatyCommutationParticipation PartCommute on Earn.CededPolicyNumber=PartCommute.CededPolicyNumber 
						AND Earn.[Participant Code]=PartCommute.ParticipantCode COLLATE DATABASE_DEFAULT
			WHERE 
				AccountingPeriod <= @Period_ITD
				AND earn.TransactionREVCD='PRM'
				AND earn.PolicySource NOT IN ('STEADFAST','VAULT','FIRSTGEN')
				AND (
				(ABS(earn.[Earned Premium (USD)])>100 OR ABS(Earn.[Earned Ceded Premium (USD)])>50 AND L01 NOT IN ('ASC','AHC','ALB','AOZ'))
				OR
				(ABS(earn.[Earned Premium (USD)])>10 OR ABS(Earn.[Earned Ceded Premium (USD)])>5 AND L01  IN ('ASC','AHC','ALB','AOZ'))
				)
			GROUP BY
				PolicySource,
				[Policy Number],
				YEAR([Inception Date]),
				CASE
					WHEN [Policy Number]='P000075' THEN 'GEN'
					WHEN [Policy Number] IN ('P007076/001','P003589/001','P003589/002') THEN 'FGP'
					WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('GEN','INT') THEN 'GEN'
					WHEN [Product Department Code]= 'P1' AND LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
					WHEN [Product Department Code]= 'P1' AND LOB_CD ='TRSM' THEN 'TRSM'
					WHEN [Product Department Code]= 'P1' AND LOB_CD ='FGP' THEN 'FGP'
					WHEN Earn.[Product Department Code]= 'P1' AND LOB_CD ='RET' THEN 'RET'
					WHEN [Product Department Code]= 'P1' AND Earn.PolicySource='DRAGON' THEN 'GEN'
					WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Property%' THEN 'GEN'
					WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '% GP%' THEN 'GEN'
					WHEN [Product Department Code]= 'P1' AND ActuarialLOB LIKE '%Energy%' THEN 'ENER'
					ELSE [Product Department Code] 
				END	collate database_default,
				CASE  
					WHEN TransactionInsurerCode='DNA' AND RiskLocationCountry='CANADA' AND ResMap.RESERVEGROUP IS NOT NULL AND ISNULL(Earn.AwwFlag,'N')<>'Y' THEN ResMap.RESERVEGROUP +'-CAN'  COLLATE DATABASE_DEFAULT 
					WHEN Earn.PolicySource='DRAGON' AND ResMap.RESERVEGROUP IS NOT NULL AND ISNULL(Earn.AwwFlag,'N')<>'Y' THEN ResMap.RESERVEGROUP COLLATE DATABASE_DEFAULT 
					ELSE Earn.ActuarialLOB 
				END COLLATE database_default,
				Earn.TransactionInsurerCode,
				TransactionBranchCode,
				CASE 
					WHEN USBusinessType='International' THEN 'I'
					WHEN USBusinessType in ('Runoff','Uncoded') THEN 'X'
					WHEN USBusinessType='Brokerage' THEN 'B'
					WHEN USBusinessType='Specialty' THEN 'S'
					WHEN USBusinessType='Reinsurance' THEN 'R'
					ELSE 'X' 
				END,
				YEAR([Accounting Period Date]),
				TransactionASLOB,
				CASE WHEN AssumedDirectFlag='Assumed' THEN 'A' 
					WHEN AssumedDirectFlag='Direct' THEN 'D' 
					ELSE AssumedDirectFlag END,
				CASE WHEN RiskLocationStateCode IN ('Not classified at this level','Not classi') THEN '-9999' ELSE RiskLocationStateCode END,
				Earn.FinProdGroup,
				CASE WHEN ISNUMERIC(TransactionICP)=1 THEN CAST(TransactionICP as MONEY) ELSE CAST(0 as MONEY) END,
				LEFT(EARN.transactionICPFlag,1),
				[Participant Code],
				Earn.CededPolicyNumber,
				solvency_II_regulatory_key,
				ISNULL([Assured Country], ''),
				ISNULL(Earn.RiskLocationCountry,'')	,
				Earn.LOB_CD,
				Earn.OriginalCurrencyCode,
				Earn.MBU,
				Earn.L01, 
				Earn.L02,
				Earn.L03,
				Earn.L05,
				Earn.L06, 
				Earn.L07,
				Earn.L08,
				Earn.L09,
				Earn.L10,
				Earn.GD1,
				Earn.GD8,
				CASE WHEN ISNULL(Earn.RPTCURR1_CD,'') IN ('','USD') THEN 'USD' ELSE Earn.RPTCURR1_CD END,
				Earn.[Inception Date],
				ISNULL(SwingRated,'No'),
				RI_TREATY.TreatyKey,
				Earn.BranchGroup,
				ISNULL(Earn.AwwFlag,'N') ,
				Earn.MasterAffiliateFlag,
				Earn.AFFILIATE_BRANCH_CD,
				Earn.AFFILIATE_DEPT_CD,
				Earn.AFFILIATE_GL_T1CODE/*,
				CASE WHEN BranchGroup ='USA' THEN 'USA' WHEN BranchGroup='Bermuda' AND Earn.[Product Department Code] <>'C9' THEN 'USA'  ELSE 'INT' END */

			DELETE IBNR.work.EarnedPremiumSummary WHERE EarnPremUSD=0 AND EarnCededPremUSD=0 AND EarnPremOrigCur=0 AND EarnCededPremOrigCur=0 AND ISNULL(EarnPremRpt1,0)=0 AND ISNULL(EarnCededPremRpt1,0)=0 AND ISNULL(SubjectPremiumEarnedUSD,0)=0
/*
			SELECT DISTINCT TransactionInsurerCode,TransactionBranchCode,PolicySource , ISNULL(AwwFlag,'N') AS AwwFlag,
			 MasterRegion,  Sun_T2_Code, CAST(NULL AS VARCHAR(20)) AS AllocationSource 
			  INTO #AllocMap FROM IBNR.work.EarnedPremiumSummary

			CREATE INDEX idxTemp ON #AllocMap( TransactionInsurerCode,TransactionBranchCode,PolicySource,AwwFlag,MasterRegion,Sun_T2_Code)


			UPDATE 
				#AllocMap
			SET
				AllocationSource=LookupAllocSource.AllocationSource
			FROM
				#AllocMap Main OUTER APPLY
				(
					SELECT * FROM IBNR.dbo.GetAllocationSource (TransactionInsurerCode,TransactionBranchCode,PolicySource , ISNULL(AwwFlag,'N'), MasterRegion, Sun_T2_Code)  
				) LookupAllocSource

			IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name='idxEarnSumTemp2')
			BEGIN
				CREATE INDEX idxEarnSumTemp2 ON IBNR.work.EarnedPremiumSummary( TransactionInsurerCode,TransactionBranchCode,PolicySource,AwwFlag,MasterRegion,Sun_T2_Code);
			END 

			UPDATE 
				Main
			SET
				AllocationSource=AllocSrc.AllocationSource
			FROM
				IBNR.work.EarnedPremiumSummary Main 
				JOIN #AllocMap AllocSrc ON
					AllocSrc.TransactionInsurerCode = Main.TransactionInsurerCode
					AND AllocSrc.TransactionBranchCode = Main.TransactionBranchCode
					AND AllocSrc.AwwFlag = Main.AwwFlag
					AND AllocSrc.PolicySource = Main.PolicySource
					AND AllocSrc.MasterRegion = Main.MasterRegion
					AND AllocSrc.Sun_T2_Code = Main.Sun_T2_Code
			WHERE
				1=1


			
			IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name='idxWorkEarnPremium2')
			BEGIN
				CREATE INDEX idxWorkEarnPremium2 ON work.EarnedPremiumSummary (AllocationSource,ActuarialLOB,AccidentYear);
			END
*/
			IF NOT EXISTS(SELECT * FROM sys.indexes WHERE name='idxWorkEarnPremium')
			BEGIN
				CREATE INDEX idxWorkEarnPremium ON work.EarnedPremiumSummary (ActuarialLOB,AccidentYear);
			END
			

			UPDATE IBNR.admin.LastBuild SET LastBuildDate=GETDATE() WHERE AllocationSource='LastEarningBuildDate';

			DELETE IBNR.work.EarnedPremiumSummary WHERE PolicyNumber IN (SELECT DISTINCT PolicyNumber FROM ibnr.admin.PolicyExclusions)

			UPDATE ibnr.work.EarnedPremiumSummary SET BranchGroup='Europe' WHERE ActuarialLOB='Miami TradeCredit'
		
--BEGIN EarnedPremBackFill 

			UPDATE ibnr.work.EarnedPremBackFill
			SET SunPeriod = @Period
		
		
			INSERT INTO ibnr.work.EarnedPremiumSummary 
			(
				    SunPeriod
					,PolicySource
					,PolicyNumber
					,PolicyYear
					,ActuarialLOB
					,TransactionInsurerCode
					,TransactionBranchCode
					,Sun_T1_Code
					,Sun_T2_Code
					,AccidentYear
					,TransactionASLOB
					,StateCode
					,FinProdGroup
					,TransactionICP
					,TransactionICPFlag
					,AssumedDirectFlag
					,ParticipantCode
					,CededPolicyNumber
					,Sol2Key
					,AssuredCountry
					,RiskLocationCountry
					,TransactionLob
					,OrigCurCode
					,InceptionDate
					,PolicyQuarter
					,PolicyMonth
					,EarnPremUSD
					,EarnCededPremUSD
					,EarnPremOrigCur
					,EarnCededPremOrigCur
					,MBU
					,L01
					,L02
					,L03
					,L05
					,L06
					,L07
					,L08
					,L09
					,L10
					,GD1
					,GD8
					,Rpt1CurCode
					,EarnPremRpt1
					,EarnCededPremRpt1
					,SubjectPremiumEarnedUSD
					,SwingRated
					,TreatyKey
					,BranchGroup
					,AwwFlag
					,MasterAffiliateFlag
					,AFFILIATE_BRANCH_CD
					,AFFILIATE_DEPT_CD
					,AFFILIATE_GL_T1CODE
				)
			
			SELECT 
					SunPeriod
					,PolicySource
					,PolicyNumber
					,PolicyYear
					,ActuarialLOB
					,TransactionInsurerCode
					,TransactionBranchCode
					,Sun_T1_Code
					,Sun_T2_Code
					,AccidentYear
					,TransactionASLOB
					,StateCode
					,FinProdGroup
					,TransactionICP
					,TransactionICPFlag
					,AssumedDirectFlag
					,ParticipantCode
					,CededPolicyNumber
					,Sol2Key
					,AssuredCountry
					,RiskLocationCountry
					,TransactionLob
					,OrigCurCode
					,InceptionDate
					,PolicyQuarter
					,PolicyMonth
					,EarnPremUSD
					,EarnCededPremUSD
					,EarnPremOrigCur
					,EarnCededPremOrigCur
					,MBU
					,L01
					,L02
					,L03
					,L05
					,L06
					,L07
					,L08
					,L09
					,L10
					,GD1
					,GD8
					,Rpt1CurCode
					,EarnPremRpt1
					,EarnCededPremRpt1
					,SubjectPremiumEarnedUSD
					,SwingRated
					,TreatyKey
					,BranchGroup
					,AwwFlag
					,MasterAffiliateFlag
					,AFFILIATE_BRANCH_CD
					,AFFILIATE_DEPT_CD
					,AFFILIATE_GL_T1CODE
			FROM ibnr.work.EarnedPremBackFill

--END EarnedPremBackFill 

		END

END -- Proc

