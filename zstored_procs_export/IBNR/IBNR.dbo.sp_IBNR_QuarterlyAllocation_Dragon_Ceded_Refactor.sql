-- Database: IBNR
-- Schema: dbo
-- Procedure: sp_IBNR_QuarterlyAllocation_Dragon_Ceded_Refactor




CREATE PROCEDURE  [dbo].[sp_IBNR_QuarterlyAllocation_Dragon_Ceded_Refactor] 
	@Period VARCHAR(7), @AdhocAllocationFlag SMALLINT =0,
	@ForceRebuild SMALLINT=0
AS 
	/*****************************************************************************
	**		Name:	dbo.sp_IBNR_QuarterlyAllocation_Dragon_Ceded 
	**		Desc:	add description here
				
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		07/23/2014	Gray Eastaugh	Initial version (rewrite to combine gross and ceded where possible)
			11/12/2014	Gray Eastaugh	Adhocallocationflag fix		
			11/14/2014	Gray Eastaugh	Loss/ALAE addition for reporting	
			11/24/2014	Gray Eastaugh	Participant Name code for insert into detail table
			12/15/2014	Gray Eastaugh	Bermuda re-org code for US Business type
			03/24/2014	Gray Eastaugh	Update to include new Energy lobs for Dragon
			04/15/2015	Gray Eastaugh	Update to use keyed table to save space and speed up allocation
			06/09/2015	Gray Eastaugh	Update to use partition switching for IBNR_History_Swing_Rated_Key
										Update to use LastBuild date to determine the need to rebuild certain static data
			10/15/2015	Gray Eastagh	Update to include GL6 fields and original currency
			03/01/2016	Gray Eastaugh	Update to exclude CATA companies from ceded IBNR allocation process
			09/20/2016	Gray Eastaugh	Update to exclude specific XOL treaty from the allocation process		
			10/11/2016	Gray Eastaugh	Update to only include PRM TransactionRevCD from earnings
			2018-12-16	Gray Eastaugh	Update to optimize earned premium code to use summary cross funtion table
			2020-06-10	Gray Eastaugh	Update to factor in no Q1 and Q3 actuarial close, only calc and close on Q2 and Q4
			2024-10-14	Infosys			Modified the SP as part of optimization
	******************************************************************************/

		
BEGIN
PRINT CONCAT(CAST(GETDATE() AS VARCHAR(50)),'    SP START');
SET NOCOUNT ON

DECLARE @PartitionKey INT		-- Used to find the current partition and to store the partitionkey in the history table


DECLARE @SunPeriod INT = CAST(@Period AS INT)	
DECLARE @create_constraint_sql NVARCHAR(2000) 
DECLARE @CurrentPartitionID INT			-- The partition that will be swapped OUT/IN

DECLARE @AllocationSourceID INT 
DECLARE @AllocationSourceChar VARCHAR(3)	-- USED to get the correct Partition Key as the partition key is a combined key of Sunperiod and allocation source id formatted to pad zero
SELECT @AllocationSourceID = AllocationSourceID FROM IBNR.map.AllocationSource (NOLOCK) WHERE AllocationSource='Dragon Ced'
SELECT @AllocationSourceChar=REPLICATE('0',2-LEN(CAST(AllocationSourceID AS VARCHAR(2)) ))+ CAST(AllocationSourceID	AS VARCHAR(2)) FROM IBNR.map.AllocationSource (NOLOCK) WHERE AllocationSource='Dragon Ced'

DECLARE @PolicySourceID INT 
SELECT @PolicySourceID = PolicySourceID FROM IBNR.map.PolicySource (NOLOCK) WHERE PolicySource='DRAGON'

DECLARE @LastBuildIBNR SMALLDATETIME	-- Store the latest IBNR Dragon ceded allocation build date. 
DECLARE @LastBuildEDW SMALLDATETIME		-- Store the latest EDW build date.  If this hasn't changed don't rebuild the static portions of IBNR

-- Get last build date of Dragon Ceded Allocation Process
SELECT @LastBuildIBNR = ISNULL(LastBuildDate,'2000-01-01') FROM IBNR.admin.LastBuild (NOLOCK)  WHERE AllocationSourceID=@AllocationSourceID


-- Check to see if the work.EarnedPremiumSummary needs to be rebuilt
	DECLARE @PeriodInt INT = CAST(@Period AS INT)
	EXEC IBNR.admin.spBuildEarnedSummary @PeriodINT


SET @ForceRebuild=	CASE
						 WHEN @ForceRebuild=1 THEN 1 -- User has forced a rebuild
						 WHEN @LastBuildEDW<@LastBuildIBNR THEN 0 
						 ELSE 1
					END


DECLARE @Format_Period VARCHAR(10)=SUBSTRING(@Period,1,4) + '/' + SUBSTRING(@Period,6,2)	-- Used for ALAE/LOSS picks

DECLARE @Period_Previous VARCHAR(10)
DECLARE @Period_CurrentDate DATE
DECLARE @Current_AccidentYear VARCHAR(4)
DECLARE @ReportingPeriod VARCHAR(10)
SET @Period_CurrentDate=DATEADD(d,-1,DATEADD(mm,1,(LEFT(@Period,4) + '/' + right(@Period,2) + '/01')))      --'2011-12-31'
SET @ReportingPeriod=LEFT(@Period,4) + 'M' + RIGHT(@Period,2)

-- Check to see if this is a 'pre-run' before the actual quarter end
-- if it is a pre-run then the Period variable needs to be adjusted to only use 
-- data that is available for Earnings and Claims

DECLARE @CurrentDatePeriod VARCHAR(7)  -- This is the 'real' date to use for claim or earnings based calcs
SELECT @CurrentDatePeriod=MAX(SunPeriod) FROM IBNR.dbo.IBNR_WorkTable_Monthly_Final (NOLOCK) -- The last month that we have run Monthly IBNR Process
SET @CurrentDatePeriod=LEFT(@CurrentDatePeriod,4) + '0' + RIGHT(@CurrentDatePeriod,2)

IF @Period<@CurrentDatePeriod  
  BEGIN
	SET @CurrentDatePeriod=@Period	
  END

SET @ReportingPeriod=LEFT(@CurrentDatePeriod,4) + 'M' + RIGHT(@CurrentDatePeriod,2)

SELECT @Period, @Period_CurrentDate, @ReportingPeriod

SET @Current_AccidentYear=YEAR(@Period_CurrentDate)

/*SET @Period_Previous = CASE RIGHT(@Period,2)
					WHEN '03' THEN CAST((CAST(LEFT(@Period,4) as INT) -1) AS CHAR(4)) + '012' -- Prior year since current period is Q1
					WHEN '06' THEN LEFT(@Period,4) + '003'
					WHEN '09' THEN LEFT(@Period,4) + '006'
					WHEN '12' THEN LEFT(@Period,4) + '009'
					END 
*/
SET @Period_Previous = CASE 
					WHEN RIGHT(@Period,2)  IN ('03','06') THEN CAST((CAST(LEFT(@Period,4) as INT) -1) AS CHAR(4)) + '012' -- Prior year since current period is Q1 or Q2
					WHEN RIGHT(@Period,2)  IN ('09','12') THEN LEFT(@Period,4) + '006'
					END 

-- DECLARE @Period VARCHAR(7)='2015006' DECLARE @AdhocAllocationFlag SMALLINT =0
DROP TABLE IF EXISTS #AdjustmentQtr;
SELECT 
	Adj_Qtr_Accident_Year as AccidentYear,
	Adj_Qtr_Reserve_Group as ActuarialLob,
	Adj_Qtr_Ceded_IBNR as GroupTotal_CededIBNR
INTO
	#AdjustmentQtr
FROM
	IBNR.dbo.Adjustments_Qtr T1 (NOLOCK)
WHERE
-- Remove the run time calculation to declared variable (IBNR Refactor)
	Adj_Qtr_Period=@Format_Period --LEFT(@Period,4) +'/' + RIGHT(@Period,2)
	AND PolicySource='DRAGON'
	AND ISNULL(AdhocAllocationFlag,0)=@AdhocAllocationFlag

IF @AdhocAllocationFlag=0 
BEGIN



IF @ForceRebuild=1 
BEGIN
	-- CREATE TABLE FOR LIST OF SWING RATED TREATIES  DROP TABLE #TreatyList
	-- DECLARE @ReportingPeriod VARCHAR(10)='2015M06'
/*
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
*/
		
	----------------------------------------------------
	-- Create EDW_REINS_CEDED_CLAIMS_SUMMARY
	----------------------------------------------------
	PRINT 'Start Claims Summary Table:' +  CAST(GETDATE() as VARCHAR(100))


	-- Dropping the index before inserting the data into the table (IBNR Refactor)	
	IF EXISTS(SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_SwingRated_ClaimSummary')
	DROP INDEX IDX_SwingRated_ClaimSummary ON IBNR.dbo.SwingRated_ClaimSummary

	TRUNCATE TABLE 	IBNR.dbo.SwingRated_ClaimSummary

	INSERT INTO IBNR.dbo.SwingRated_ClaimSummary
	(
		WorkPeriod, -- added the new column in the table and assign the period value (IBNR Refactor)
		TreatyKey,
		PolicyNumber, 
		LayerNum, 
		MinRate, 
		LCF, 
		CommuteFlag, 
		CommuteDate, 
		ActuarialLob, 
		PolicySource, 
		TransactionBranchCode, 
		TransactionInsurerCode, 
		FinProdGroup, 
		PolicyYear, 
		InceptionDate, 
		AssumedDirectFlag, 
		AccidentYear, 
		StateCode, 
		TransactionASLOB, 
		TransactionICP, 
		ClaimReserveRILayer1USD, 
		CededPaidLossLayer1USD, 
		CededIncurredLayer1USD, 
		ParticipantCode, 
		Sol2Key, 
		AssuredCountry, 
		RiskLocationCountry, 
		Sun_T1_Code, 
		Sun_T2_Code,
		OrigCurCode,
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
		GD1
	)
	SELECT 
		@Period , -- added the new column in the table and assign the period value (IBNR Refactor)
		DRG_TREATY.TreatyKey,
		CAST(POL.PLCY_NBR as VARCHAR(30)) collate database_default as PolicyNumber,
		DRG_TREATY.LayerNum,	
		DRG_TREATY.MinRate,
		DRG_TREATY.LCF,
		COALESCE(DRG_TREATY.CommuteFlag collate database_default, PartCommute.CommuteFlag  collate database_default  ,'N' collate database_default ) as CommuteFlag,
		COALESCE(DRG_TREATY.CommuteDate,PartCommute.CommuteDate,NULL) as CommuteDate,
		CAST(CASE WHEN RSC.TRANSACTION_INS_CD='DNA' and POL.RISK_LOC_CTRY_NAME='CANADA' THEN ALLOC_MAP.RESERVEGROUP + '-CAN' ELSE ALLOC_MAP.RESERVEGROUP END as VARCHAR(75)) collate database_default  as ActuarialLob,
		CAST('DRAGON' as VARCHAR(10)) collate database_default as PolicySource,
		CAST(POL.BRANCH_CD as VARCHAR(20)) collate database_default as TransactionBranchCode,
		CAST(CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN RSC.TRANSACTION_INS_CD ELSE POL.INSRD_CD END as VARCHAR(20)) collate database_default  as TransactionInsurerCode,
		CAST(ISNULL(RSC.FINPRODGROUP,'') as VARCHAR(20))  collate database_default as FinProdGroup,
		YEAR(POL.INCEPT__1) as PolicyYear,
		POL.INCEPT__1 as InceptionDate,
		ISNULL(CAST(POL.ASSMD_DIRECT_CD as VARCHAR(1)),'') collate database_default as AssumedDirectFlag,
		YEAR(CLM.DT_LOSS_FROM) as AccidentYear,
		CAST(CASE WHEN ISNULL(CLM.INSURED_STATE, '-9999')='Not classified at this level' THEN '' ELSE ISNULL(CLM.INSURED_STATE, '-9999') END as VARCHAR(30))  collate database_default as StateCode,
		CAST(CLM_TXN_ASLOB as VARCHAR(10)) collate database_default as TransactionASLOB,
		CASE WHEN ISNUMERIC(RSC.TransactionICP)=1 THEN CAST(RSC.TransactionICP as DECIMAL(6,5)) ELSE NULL END as TransactionICP,
		CAST(SUM(RSC.CLM_RES_RI_ORIG * FX.ExchangeRate) AS DECIMAL(19,4)) as ClaimReserveRILayer1USD,
		CAST(SUM(RSC.CLM_PD_RI_USD) as DECIMAL(19,4))  as CededPaidLossLayer1USD, 
		CAST((SUM(RSC.CLM_RES_RI_ORIG * FX.ExchangeRate) + SUM(RSC.CLM_PD_RI_USD)) * -1  as DECIMAL(19,4)) as CededIncurredLayer1USD,
		CAST(PART.PART_CD as VARCHAR(20)) collate database_default as ParticipantCode,
		CAST(solvency_II_regulatory_key as INT) as Sol2Key,
		CAST(ISNULL(POL.ASSRD_CTRY, '') as VARCHAR(100)) collate database_default as AssuredCountry,
		CAST(ISNULL(POL.RISK_LOC_CTRY_NAME,'') as VARCHAR(100)) collate database_default as RiskLocationCountry	,
		CAST(ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X') as VARCHAR(1)) collate database_default as Sun_T1_Code,
		CAST(CASE
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
			WHEN POL.PLCY_PROD_DEPT_CD='P1' AND POL.PLCY_LOB_CD NOT IN ('ENER','P1ENAR','P1END') THEN 'GEN'
			ELSE POL.PLCY_PROD_DEPT_CD 
		END as VARCHAR(10))	collate database_default Sun_T2_Code ,
		Curr.ORIG_CURR_CD AS OrigCurCode,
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
		'DRAGON' AS GD1
	FROM 
		EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RSC (NOLOCK) INNER JOIN 
		EDW_PREPROD.dbo.MAP_CLM_EDW CLM (NOLOCK) ON CLM.BE_ID=RSC.CLM_SECT_OID AND CLAIM_SOURCE='iVOS' INNER JOIN
		EDW_PREPROD.dbo.MAP_TIME CLM_PERIOD (NOLOCK) ON RSC.REPORTING_DAY__OID=CLM_PERIOD.BE_ID AND CLM_PERIOD.MONTH_CODE <=@ReportingPeriod INNER JOIN
		EDW_PREPROD.dbo.MAP_POLICY_DIRECT POL (NOLOCK) ON RSC.DIRECT_MSTR_PLCY_OID=POL.BE_ID INNER JOIN
		EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_POL (NOLOCK) ON POL.MSTR_PLCY_CD=ATT_POL.MSTR_PLCY_CD AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y' INNER JOIN
		EDW_PREPROD.dbo.MAP_POLICY_RI RI_POL (NOLOCK) ON RSC.CEDED_MSTR_PLCY_OID=RI_POL.BE_ID INNER JOIN
		EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY CURR (NOLOCK) ON RSC.ORIG_ORIG_CURR_OID=CURR.BE_ID AND CURR.END_DATE='12/31/9999'  INNER JOIN
		EDW_PREPROD.dbo.ATT_AMOUNT_RETAINED_FLAG RET (NOLOCK) ON RSC.AMOUNT_RETAINED_FLAG_OID=RET.BE_ID AND RET.END_DATE='12/31/9999' AND RET.BE_NAME='Not Retained'  LEFT OUTER JOIN
		EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES FX (NOLOCK) ON REPLACE(CLM_PERIOD.MONTH_CODE,'M','/')=FX.JoinMonth collate DATABASE_DEFAULT AND CURR.ORIG_CURR_CD=FX.CurrencyCode  collate DATABASE_DEFAULT LEFT OUTER JOIN
		EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE ALLOC_MAP (NOLOCK) ON RSC.FINPRODGROUP=ALLOC_MAP.FINANCIAL_PRODUCT_GRP collate database_default INNER JOIN
		IBNR.dbo.SwingRated_TreatyList DRG_TREATY (NOLOCK) ON RI_POL.PLCY_NBR=DRG_TREATY.CededPolicyNumber collate database_default AND DRG_TREATY.SwingRated='Yes'	AND DRG_TREATY.LayerNum=1 INNER JOIN
		EDW_PREPROD.dbo.ATT_PART_EDW PART (NOLOCK) ON RSC.PART_OID=PART.BE_ID AND PART.END_DATE='9999-12-31' LEFT OUTER JOIN
		IBNR.dbo.TreatyCommutationParticipation PartCommute (NOLOCK) on RI_POL.PLCY_NBR=PartCommute.CededPolicyNumber COLLATE DATABASE_DEFAULT 
			AND PART.PART_CD=PartCommute.ParticipantCode COLLATE DATABASE_DEFAULT 
	--- Remove the where claus and added  with join conditions (IBNR Refactor)
	--WHERE
	--		CLM_PERIOD.MONTH_CODE <=@ReportingPeriod
	--		AND RET.BE_NAME='Not Retained' 
	--		AND CLAIM_SOURCE='iVOS'
	--		AND DRG_TREATY.LayerNum=1
	--		AND ISNULL(ATT_POL.AwwFlag,'N')<>'Y'
	--		AND DRG_TREATY.SwingRated='Yes'
	GROUP BY
		DRG_TREATY.TreatyKey,
		CAST(POL.PLCY_NBR as VARCHAR(30)) collate database_default,
		LayerNum,	
		MinRate,
		LCF,
		COALESCE(DRG_TREATY.CommuteFlag collate database_default, PartCommute.CommuteFlag  collate database_default  ,'N' collate database_default ),
		COALESCE(DRG_TREATY.CommuteDate,PartCommute.CommuteDate,NULL) ,
		CAST(CASE WHEN RSC.TRANSACTION_INS_CD='DNA' and POL.RISK_LOC_CTRY_NAME='CANADA' THEN ALLOC_MAP.RESERVEGROUP + '-CAN' ELSE ALLOC_MAP.RESERVEGROUP END as VARCHAR(75)) collate database_default,
		CAST(POL.BRANCH_CD as VARCHAR(20)) collate database_default,
		CAST(CASE WHEN ATT_POL.POLICY_SOURCE='DRAGON' THEN RSC.TRANSACTION_INS_CD ELSE POL.INSRD_CD END as VARCHAR(20)) collate database_default ,
		CAST(ISNULL(RSC.FINPRODGROUP,'') as VARCHAR(20))  collate database_default,
		YEAR(POL.INCEPT__1),
		POL.INCEPT__1 ,
		ISNULL(CAST(POL.ASSMD_DIRECT_CD as VARCHAR(1)),'') collate database_default,
		YEAR(CLM.DT_LOSS_FROM),
		CAST(CASE WHEN ISNULL(CLM.INSURED_STATE, '-9999')='Not classified at this level' THEN '' ELSE ISNULL(CLM.INSURED_STATE, '-9999') END as VARCHAR(30))  collate database_default,
		CAST(CLM_TXN_ASLOB as VARCHAR(10)) collate database_default,
		CASE WHEN ISNUMERIC(RSC.TransactionICP)=1 THEN CAST(RSC.TransactionICP as DECIMAL(6,5)) ELSE NULL END ,
		CAST(PART.PART_CD as VARCHAR(20)) collate database_default,
		CAST(solvency_II_regulatory_key as INT),
		CAST(ISNULL(POL.ASSRD_CTRY, '') as VARCHAR(100)) collate database_default,
		CAST(ISNULL(POL.RISK_LOC_CTRY_NAME,'') as VARCHAR(100)) collate database_default ,
		CAST(ISNULL(ATT_POL.US_BUSINESS_TYPE_FLAG,'X') as VARCHAR(1)) collate database_default,
		CAST(CASE
			WHEN POL.PLCY_PROD_DEPT_CD= 'P1' AND POL.PLCY_LOB_CD IN ('ENER','P1ENAR','P1END') THEN 'ENER'
			WHEN POL.PLCY_PROD_DEPT_CD='P1' AND POL.PLCY_LOB_CD NOT IN ('ENER','P1ENAR','P1END') THEN 'GEN'
			ELSE POL.PLCY_PROD_DEPT_CD 
		END as VARCHAR(10))	collate database_default ,
		Curr.ORIG_CURR_CD ,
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
		L10
	OPTION (MAXDOP 16);

	--Creating the indexes after data is loaded into the table (IBNR Refactor)
	IF NOT EXISTS(SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_SwingRated_ClaimSummary')
	CREATE NONCLUSTERED COLUMNSTORE INDEX IDX_SwingRated_ClaimSummary ON IBNR.dbo.SwingRated_ClaimSummary (ActuarialLob,AccidentYear)
	
	PRINT 'END Claims Summary Table:' +  CAST(GETDATE() as VARCHAR(100))
	

	PRINT 'Start Claims Remove ceded allocation exceptions Table:' +  CAST(GETDATE() as VARCHAR(100))

	DELETE 
		IBNR.dbo.SwingRated_ClaimSummary 
	FROM 
		IBNR.dbo.SwingRated_ClaimSummary T1 INNER JOIN
		IBNR.admin.CededIbnrAllocationExclusion T2 ON 
			T1.TransactionInsurerCode=T2.TransactionInsurerCode AND AllocationSource='Dragon Ced'
	-- Remove the where claus and added in join condiations (IBNR Refactor)
	--WHERE 
	--	AllocationSource='Dragon Ced'

	DELETE 
		IBNR.dbo.SwingRated_ClaimSummary 
	FROM 
		IBNR.dbo.SwingRated_ClaimSummary Main INNER JOIN
		IBNR.dbo.SwingRated_TreatyList DRG_TREATY ON Main.TreatyKey=DRG_TREATY.TreatyKey  INNER JOIN
		IBNR.admin.CededIbnrAllocationExclusion Ex ON 
			DRG_TREATY.CededPolicyNumber=Ex.CededPolicyNumber AND Ex.TransactionInsurerCode='All'
		AND Ex.ParticipantCode='All' AND 	AllocationSource='Dragon Ced'
	-- Remove the where claus and added in join condiations (IBNR Refactor)
	--WHERE 
	--	AllocationSource='Dragon Ced'
	--	AND Ex.TransactionInsurerCode='All'
	--	AND Ex.ParticipantCode='All'		
	PRINT 'END Claims Remove ceded allocation exceptions Table:' +  CAST(GETDATE() as VARCHAR(100))



	----------------------------------------------------
	-- Create prior quarter Ceded Premium Change table
	----------------------------------------------------
-- DECLARE @Period_Previous VARCHAR(10)='2015003'
	PRINT 'Start PremPriorCHG Table:' +  CAST(GETDATE() as VARCHAR(100))

	-- Dropping the index before inserting the data into the table (IBNR Refactor)	
		IF  EXISTS (SELECT 1 FROM SYS.indexes WHERE NAME = 'IDX_SwingRated_TreatyKey')
		DROP INDEX IDX_SwingRated_TreatyKey ON IBNR.[dbo].[SwingRated_CededPremChgPriorQtr]
	
	TRUNCATE TABLE 	IBNR.dbo.SwingRated_CededPremChgPriorQtr;
	
	INSERT INTO IBNR.dbo.SwingRated_CededPremChgPriorQtr
	(
	WorkPeriod, PolicyNumber, TransactionInsurerCode, TransactionBranchCode, FinProdGroup, TreatyKey, StateCode, TransactionASLOB, PolicyYear, AccidentYear, InceptionDate, AssumedDirectFlag, TransactionICP, ParticipantCode, Sol2Key, AssuredCountry, RiskLocationCountry, Sun_T1_Code, Sun_T2_Code, CededPremChg_thru_prior_qtr,
	OrigCurCode,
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
	GD1
	)
		SELECT 
		@period,
		PolicyNumber,
		TransactionInsurerCode,
		TransactionBranchCode,
		FinProdGroup,
		TreatyList.TreatyKey,
		StateCode,
		TransactionASLOB,
		PolicyYear,
		AccidentYear,
		InceptionDate,
		AssumedDirectFlag,
		TransactionICP,
		ParticipantCode,
		Sol2Key,
		AsrdCountry.Country AS AssuredCountry,
		RiskCountry.Country AS RiskLocationCountry,
		Sun_T1_Code,
		Sun_T2_Code,
		SUM(ISNULL(CededPremChgPriorQTRITD,0) + ISNULL(CededPremiumChange,0)) as CededPremChg_thru_prior_qtr,
		OrigCurCode,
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
		GD1
	FROM 
		IBNR_History_SwingRated_Key Main (NOLOCK) INNER JOIN
		IBNR.map.CededPolicy CededPOL (NOLOCK)  ON Main.CededPolicyNumberID=CededPOL.CededPolicyID AND SunPeriod=@Period_Previous INNER JOIN
		IBNR.map.TransactionInsurer Insurer (NOLOCK)  ON Main.TransactionInsurerID=Insurer.TransactionInsurerID INNER JOIN
		IBNR.map.TransactionBranch Branch (NOLOCK)  ON Main.TransactionBranchID=Branch.TransactionBranchID  INNER JOIN
		IBNR.map.TransactionASLOB ASLOB  (NOLOCK) ON Main.TransactionASLOBID=ASLOB.TransactionASLOBID INNER JOIN
		IBNR.map.FinProdGroup FinProd  (NOLOCK) ON Main.FinProdGroupID=FinProd.FinProdGroupID INNER JOIN
		IBNR.map.ActuarialLob ActLob  (NOLOCK) ON Main.ActuarialLobID=ActLob.ActuarialLobID INNER JOIN
		IBNR.map.StateCode State (NOLOCK)  ON Main.StateCodeID=State.StateCodeID INNER JOIN
		IBNR.map.SunT1Code SunT1  (NOLOCK) ON Main.SunT1CodeID=SunT1.SunT1CodeID INNER JOIN
		IBNR.map.SunT2Code SunT2  (NOLOCK) ON Main.SunT2CodeID=SunT2.SunT2CodeID LEFT OUTER JOIN
		IBNR.map.Participant Part (NOLOCK)  ON Main.ParticipantID=Part.ParticipantID LEFT OUTER JOIN
		IBNR.map.Country AsrdCountry  (NOLOCK) ON Main.AssuredCountryID=AsrdCountry.CountryID LEFT OUTER JOIN
		IBNR.map.Country RiskCountry  (NOLOCK) ON Main.RiskLocationCountryID=RiskCountry.CountryID LEFT OUTER JOIN
		IBNR.dbo.SwingRated_TreatyList TreatyList (NOLOCK) 	ON CededPOL.CededPolicyNumber=TreatyList.CededPolicyNumber
	-- Remove the where claus and added in join conditions (IBNR Refactor)
	--WHERE 
	--	SunPeriod=@Period_Previous
	GROUP BY 
			PolicyNumber,
			TransactionInsurerCode,
			TransactionBranchCode,
			FinProdGroup,
			TreatyKey,
			StateCode,
			TransactionASLOB,
			PolicyYear,
			AccidentYear,
			InceptionDate,
			AssumedDirectFlag,
			TransactionICP,
			ParticipantCode,
			Sol2Key,
			AsrdCountry.Country,
			RiskCountry.Country,
			Sun_T1_Code,
			Sun_T2_Code,
			OrigCurCode,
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
			GD1,SunPeriod
	HAVING 
		SUM(ISNULL(CededPremChgPriorQTRITD,0) + ISNULL(CededPremiumChange,0))<>0
		OPTION (MAXDOP 16);

	--Creating the indexes after data is loaded into the table (IBNR Refactor)
	IF NOT EXISTS (SELECT 1 FROM SYS.indexes WHERE NAME = 'IDX_SwingRated_TreatyKey')
		CREATE NONCLUSTERED INDEX IDX_SwingRated_TreatyKey
		ON IBNR.[dbo].[SwingRated_CededPremChgPriorQtr] ([TreatyKey])
		INCLUDE ([PolicyNumber],[TransactionInsurerCode],[TransactionBranchCode],[FinProdGroup],[StateCode],[TransactionASLOB],[PolicyYear],[AccidentYear],[InceptionDate],[AssumedDirectFlag],[TransactionICP],[ParticipantCode],[Sol2Key],[AssuredCountry],[RiskLocationCountry],[Sun_T1_Code],[Sun_T2_Code],[CededPremChg_thru_prior_qtr],[MBU],[L01],[L02],[L03],[L04],[L05],[L06],[L07],[L08],[L09],[L10],[GD1],[OrigCurCode])


	PRINT 'END PremPriorCHG Table:' +  CAST(GETDATE() as VARCHAR(100))

	
	PRINT 'Start PremPriorChg Remove ceded allocation exceptions Table:' +  CAST(GETDATE() as VARCHAR(100))

	DELETE 
		IBNR.dbo.SwingRated_CededPremChgPriorQtr 
	FROM 
		IBNR.dbo.SwingRated_CededPremChgPriorQtr T1 INNER JOIN
		IBNR.admin.CededIbnrAllocationExclusion T2 ON 
			T1.TransactionInsurerCode=T2.TransactionInsurerCode AND AllocationSource='Dragon Ced'
	-- Remove the where claus and added in join condiations (IBNR Refactor)
	--WHERE 
	--	AllocationSource='Dragon Ced'

	DELETE 
		IBNR.dbo.SwingRated_CededPremChgPriorQtr 
	FROM 
		IBNR.dbo.SwingRated_CededPremChgPriorQtr Main INNER JOIN
		IBNR.dbo.SwingRated_TreatyList DRG_TREATY ON Main.TreatyKey=DRG_TREATY.TreatyKey INNER JOIN
		IBNR.admin.CededIbnrAllocationExclusion Ex ON 
			DRG_TREATY.CededPolicyNumber=Ex.CededPolicyNumber 
					AND AllocationSource='Dragon Ced'
					AND Ex.TransactionInsurerCode='All'
					AND Ex.ParticipantCode='All'
		-- Remove the where claus and added in join condiations (IBNR Refactor)
	--WHERE 
	--	AllocationSource='Dragon Ced'
	--	AND Ex.TransactionInsurerCode='All'
	--	AND Ex.ParticipantCode='All'		


	PRINT 'END PremPriorChg Remove ceded allocation exceptions Table:' +  CAST(GETDATE() as VARCHAR(100))



	PRINT 'Start EarnCurr Table:' +  CAST(GETDATE() as VARCHAR(100))

	-- DECLARE @Period_CurrentDate SMALLDATETIME ='2015-06-30'
	-- Dropping the index before inserting the data into the table (IBNR Refactor)	
	IF EXISTS(SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_SwingRated_CededPremCurrQtr')
	DROP INDEX IDX_SwingRated_CededPremCurrQtr ON IBNR.dbo.SwingRated_CededPremCurrQtr;

	TRUNCATE TABLE IBNR.dbo.SwingRated_CededPremCurrQtr;
	
	INSERT INTO IBNR.dbo.SwingRated_CededPremCurrQtr WITH (TABLOCK)
	(
	Workperiod, PolicyNumber, TransactionInsurerCode, TransactionBranchCode, FinProdGroup, TreatyKey, StateCode, TransactionASLOB, 
	PolicyYear, AccidentYear, InceptionDate, AssumedDirectFlag, TransactionICP, SubjectEarnPrem, 
	CededEarnedPrem, ParticipantCode, Sol2Key, AssuredCountry, RiskLocationCountry, Sun_T1_Code, Sun_T2_Code, --MinRate, 
	SwingRated,
	OrigCurCode,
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
	CededEarnedPremOrigCur
	)
		SELECT 
			@period,
			Earn.PolicyNumber,
			Earn.TransactionInsurerCode,
			Earn.TransactionBranchCode,
			Earn.FinProdGroup,
			Earn.TreatyKey,
			Earn.StateCode,
			Earn.TransactionASLOB,
			Earn.PolicyYear,
			Earn.AccidentYear,
			MAX(Earn.InceptionDate) AS InceptionDate,
			Earn.AssumedDirectFlag,
			Earn.TransactionICP,
			SUM(SubjectPremiumEarnedUSD) AS SubjectEarnPrem,  
			SUM(Earn.EarnCededPremUSD * -1) as CededEarnedPrem,
			Earn.ParticipantCode,
			Earn.Sol2Key,
			Earn.AssuredCountry,
			Earn.RiskLocationCountry,
			Earn.Sun_T1_Code,
			Earn.Sun_T2_Code,
			Earn.SwingRated,
			Earn.OrigCurCode,
			Earn.MBU,
			Earn.L01, 
			Earn.L02,
			Earn.L03,
			Earn.AccidentYear AS L04,
			Earn.L05,
			Earn.L06,
			Earn.L07,
			Earn.L08,
			Earn.L09,
			Earn.L10,
			Earn.GD1,
			SUM(Earn.EarnCededPremOrigCur * -1) AS 	CededEarnedPremOrigCur
		FROM 
			IBNR.work.EarnedPremiumSummary Earn WITH (NOLOCK) JOIN 
			IBNR.map.TransactionInsurer MapInsurer (NOLOCK) ON Earn.TransactionInsurerCode=MapInsurer.TransactionInsurerCode 
			AND (MapInsurer.USA=1 OR (Earn.TransactionBranchCode IN ('BERMUDA','BDA') AND Earn.Sun_T2_Code NOT IN ('C9')))
			AND Earn.TransactionBranchCode <>'LONDON'
			AND Earn.PolicySource='Dragon'
			AND Earn.AwwFlag='N'
		--Remove the where claus and added login with join conditions (IBNR Refactor)
		--WHERE
		--	(MapInsurer.USA=1 OR (Earn.TransactionBranchCode IN ('BERMUDA','BDA') AND Earn.Sun_T2_Code NOT IN ('C9')))
			--AND Earn.TransactionBranchCode <>'LONDON'
			--AND Earn.PolicySource='Dragon'
			--AND Earn.AwwFlag='N'
		GROUP BY 
			Earn.PolicyNumber ,
			Earn.TransactionInsurerCode,
			Earn.TransactionBranchCode ,
			Earn.FinProdGroup,
			Earn.TreatyKey,
			Earn.StateCode ,
			Earn.TransactionASLOB ,
			Earn.PolicyYear,
			Earn.AccidentYear,
			Earn.AssumedDirectFlag,
			Earn.TransactionICP,
			Earn.ParticipantCode,
			Earn.Sol2Key,
			Earn.AssuredCountry,
			Earn.RiskLocationCountry,
			Earn.Sun_T1_Code,
			Earn.Sun_T2_Code,
			Earn.SwingRated,
			Earn.OrigCurCode,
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
			Earn.GD1
		HAVING 
			SUM(Earn.EarnCededPremUSD)<>0 
			OPTION (MAXDOP 16);

	--Creating the indexes after data is loaded into the table (IBNR Refactor)
	IF NOT EXISTS(SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_SwingRated_CededPremCurrQtr')
	CREATE NONCLUSTERED COLUMNSTORE INDEX IDX_SwingRated_CededPremCurrQtr ON IBNR.dbo.SwingRated_CededPremCurrQtr (AccidentYear)



	PRINT 'END EarnCurr Table:' +  CAST(GETDATE() as VARCHAR(100))


PRINT 'START Remove Ceded Exceptions CEP:' +  CAST(GETDATE() as VARCHAR(100))

	DELETE 
		IBNR.dbo.SwingRated_CededPremCurrQtr 
	FROM 
		IBNR.dbo.SwingRated_CededPremCurrQtr T1 INNER JOIN
		IBNR.admin.CededIbnrAllocationExclusion T2 ON 
			T1.TransactionInsurerCode=T2.TransactionInsurerCode AND AllocationSource='Dragon Ced'
		-- Remove the where claus and added in join condiations (IBNR Refactor)
	--WHERE 
	--	AllocationSource='Dragon Ced'

	DELETE 
		IBNR.dbo.SwingRated_CededPremCurrQtr 
	FROM 
		IBNR.dbo.SwingRated_CededPremCurrQtr Main INNER JOIN
		IBNR.dbo.SwingRated_TreatyList DRG_TREATY ON Main.TreatyKey=DRG_TREATY.TreatyKey INNER JOIN
		IBNR.admin.CededIbnrAllocationExclusion Ex ON 
			DRG_TREATY.CededPolicyNumber=Ex.CededPolicyNumber 
			AND AllocationSource='Dragon Ced'
		AND Ex.TransactionInsurerCode='All'
		AND Ex.ParticipantCode='All'
--Remove the where claus and added login with join conditions (IBNR Refactor)
	--WHERE 
	--	AllocationSource='Dragon Ced'
	--	AND Ex.TransactionInsurerCode='All'
	--	AND Ex.ParticipantCode='All'		



		-- Allocation Exclusions drop table #tmpAllocExclusions
		DECLARE @AllocationExclusionSQL NVARCHAR(3000)=''
		DECLARE @RowID INT =0
		SELECT * INTO #tmpAllocExclusions FROM IBNR.admin.AllocationExclusions (NOLOCK) WHERE AllocationSource='Dragon Ced'

		WHILE EXISTS (SELECT * FROM #tmpAllocExclusions)
			BEGIN
				SELECT TOP 1 @AllocationExclusionSQL=ExclusionClause, @RowID=AllocationExclusionID FROM #tmpAllocExclusions  (NOLOCK) 
				EXEC sp_executesql @AllocationExclusionSQL
				DELETE #tmpAllocExclusions where AllocationExclusionID=@RowID
			END




PRINT 'END Remove Ceded Exceptions CEP:' +  CAST(GETDATE() as VARCHAR(100))





	----------------------------------------------------------------------------------------
	-- Calculate the adjusted ceded earned premium to be used for the Ceded IBNR allocation
	----------------------------------------------------------------------------------------
	PRINT 'Start PremADJ Table:' +  CAST(GETDATE() as VARCHAR(100))
	-- DECLARE @Current_AccidentYear INT =2015
	
	-- Dropping the index before inserting the data into the table (IBNR Refactor)	
	IF  EXISTS(SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_SwingRated_CededPremiumAdjusted')
	DROP INDEX IDX_SwingRated_CededPremiumAdjusted ON IBNR.dbo.SwingRated_CededPremiumAdjusted;

	TRUNCATE TABLE IBNR.dbo.SwingRated_CededPremiumAdjusted;


	INSERT INTO IBNR.dbo.SwingRated_CededPremiumAdjusted
	(
	Workperiod,TransactionInsurerCode, TreatyKey, ActuarialLob, FinProdGroup, AccidentYear, PolicyYear, TransactionBranchCode, CededEarnPrem, SubjectEarnPrem, CededPremChg_Thru_Prior_Qtr, cededearnedprem_adjusted, PolicyNumber, StateCode, TransactionAslob, InceptionDate, AssumedDirectFlag, TransactionICP, Sun_T2_Code, ParticipantCode, Sol2Key, AssuredCountry, RiskLocationCountry, Sun_T1_Code, MinRate, SwingRated, CommuteFlag, CommuteDate,
	LCF,LayerNum,
	OrigCurCode,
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
	CededEarnedPremOrigCur
	)
		SELECT 
			@Period,
			TransactionInsurerCode,
			Total_Union.TreatyKey,
			CASE WHEN Total_Union.TransactionInsurerCode='DNA' and Total_Union.RiskLocationCountry='CANADA' THEN MapLob.RESERVEGROUP + '-CAN' ELSE MapLob.ReserveGroup END    Collate Database_Default ActuarialLob,
			FinProdGroup,
			AccidentYear,
			PolicyYear,
			TransactionBranchCode,
			SUM(CEDEDEARNEDPREM) as CededEarnPrem,
			SUM(SUBJECTEARNPREM) as SubjectEarnPrem,
			SUM(CEDEDPREMCHG_THRU_PRIOR_QTR) as CededPremChg_Thru_Prior_Qtr, 
			SUM(case 
				when accidentyear = @Current_AccidentYear /*or ISNULL(cededearnedprem,0) = 0*/ then cededearnedprem
				else ISNULL(cededearnedprem,0) + ISNULL(cededpremchg_thru_prior_qtr,0) - (MinRate * SubjectEarnPrem)
			end) as cededearnedprem_adjusted,
			PolicyNumber,
			StateCode,
			TransactionAslob,
			InceptionDate,
			AssumedDirectFlag,
			TransactionICP,
			Sun_T2_Code,
			Total_Union.ParticipantCode,
			Sol2Key,
			AssuredCountry,
			RiskLocationCountry,
			Sun_T1_Code,
			MinRate,
			ISNULL(Total_Union.SwingRated,'No') as SwingRated,
			COALESCE(TL.CommuteFlag collate database_default ,PartCommute.CommuteFlag  collate database_default ,'N' collate database_default ) as CommuteFlag,
			COALESCE(TL.CommuteDate,PartCommute.CommuteDate,NULL) as CommuteDate,
			LCF,
			LayerNum,
			OrigCurCode,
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
			SUM(CededEarnedPremOrigCur) AS CededEarnedPremOrigCur
		FROM (
			SELECT 
				TransactionInsurerCode ,
				FinProdGroup,
				AccidentYear,
				PolicyYear,
				TransactionBranchCode,
				CAST(ISNULL(s.CededEarnedPrem,0) as FLOAT) as CededEarnedPrem,
				CAST(ISNULL(s.SubjectEarnPrem,0) as FLOAT) as SubjectEarnPrem,
				StateCode,
				CAST(0 as FLOAT) as cededpremchg_thru_prior_qtr,
				PolicyNumber,
				TreatyKey,
				TransactionAslob,
				InceptionDate ,
				AssumedDirectFlag,
				TransactionICP,
				Sun_T2_Code,
				ParticipantCode,
				Sol2Key,
				AssuredCountry ,
				RiskLocationCountry,
				Sun_T1_Code,
				SwingRated,
				OrigCurCode,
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
				CAST(ISNULL(s.CededEarnedPremOrigCur,0) as FLOAT) as CededEarnedPremOrigCur
			FROM 
				IBNR.dbo.SwingRated_CededPremCurrQtr s  (NOLOCK) 
		UNION ALL
			SELECT	 	
				TransactionInsurerCode,
				FinProdGroup,
				AccidentYear,
				PolicyYear,
				TransactionBranchCode,
				CAST(0 as FLOAT) as CededEarnedPrem,
				CAST(0 as FLOAT) as SubjectEarnPrem,
				StateCode,
				CAST(cededpremchg_thru_prior_qtr as FLOAT) as cedepremchg_thru_prior_qtr,
				PolicyNumber,
				--CededPolicyNumber collate database_default CededPolicyNumber,
				TreatyKey,
				TransactionASLOB,
				InceptionDate,
				AssumedDirectFlag,
				TransactionICP,
				Sun_T2_Code,
				ParticipantCode,
				Sol2Key,
				AssuredCountry,
				RiskLocationCountry,
				Sun_T1_Code,
				'Yes' as SwingRated,
				OrigCurCode,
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
				CAST(0 as FLOAT) as CededEarnedPremOrigCur
			FROM
				IBNR.dbo.SwingRated_CededPremChgPriorQtr t1  (NOLOCK) 
		) Total_Union INNER JOIN
		IBNR.dbo.SwingRated_TreatyList TL  (NOLOCK)  ON Total_Union.TreatyKey=TL.TreatyKey LEFT OUTER JOIN
			IBNR.dbo.TreatyCommutationParticipation PartCommute  (NOLOCK)  on TL.CededPolicyNumber=PartCommute.CededPolicyNumber COLLATE DATABASE_DEFAULT 
				AND Total_Union.ParticipantCode=PartCommute.ParticipantCode COLLATE DATABASE_DEFAULT LEFT OUTER JOIN
		EDW_PREPROD.dbo.LOOKUP_DRAGON_DW_ALLOC_MAPPING_TABLE MapLob   (NOLOCK) 
			ON Total_Union.FinProdGroup=MapLob.FINANCIAL_PRODUCT_GRP collate database_default
		GROUP BY
			TransactionInsurerCode,
			CASE WHEN Total_Union.TransactionInsurerCode='DNA' and Total_Union.RiskLocationCountry='CANADA' THEN MapLob.RESERVEGROUP + '-CAN' ELSE MapLob.ReserveGroup END    Collate Database_Default,
			--Total_Union.CededPolicyNumber,
			Total_Union.TreatyKey,
			FinProdGroup,
			AccidentYear,
			PolicyYear,
			TransactionBranchCode,
			PolicyNumber,
			StateCode,
			TransactionAslob,
			InceptionDate,
			AssumedDirectFlag,
			TransactionICP,
			Sun_T2_Code,
			Total_Union.ParticipantCode,
			Sol2Key,
			AssuredCountry,
			RiskLocationCountry,
			Sun_T1_Code,
			MinRate,
			ISNULL(Total_Union.SwingRated,'No'),
			COALESCE(TL.CommuteFlag collate database_default ,PartCommute.CommuteFlag  collate database_default ,'N' collate database_default ),
			COALESCE(TL.CommuteDate,PartCommute.CommuteDate,NULL),
			LCF,
			LayerNum,
			OrigCurCode,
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
			GD1
		OPTION (MAXDOP 16);

	--Creating the indexes after data is loaded into the table (IBNR Refactor)
	IF NOT EXISTS(SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_SwingRated_CededPremiumAdjusted')
	CREATE NONCLUSTERED COLUMNSTORE INDEX IDX_SwingRated_CededPremiumAdjusted ON IBNR.dbo.SwingRated_CededPremiumAdjusted (ActuarialLob,AccidentYear)
	


	PRINT 'END PremADJ Table:' +  CAST(GETDATE() as VARCHAR(100))


	---------------------------------
	---- EDW_ALLOC_GRP_CEDEDEARNPREM_ADJ TABLE
	---------------------------------

	PRINT 'Start GROUPPremADJ Table:' +  CAST(GETDATE() as VARCHAR(100))

	TRUNCATE TABLE IBNR.dbo.SwingRated_GroupCededEarnPrem_ADJ

	INSERT INTO IBNR.dbo.SwingRated_GroupCededEarnPrem_ADJ
	SELECT  
		@PERIOD,
		ActuarialLob, 
		AccidentYear, 
		SUM(cededearnedprem_adjusted) AS grp_cededearnedprem_adj
	FROM
		IBNR.dbo.SwingRated_CededPremiumAdjusted  (NOLOCK) 
	WHERE     
		(ISNULL(CommuteFlag, 'N') <> 'Y')
	GROUP BY 
		ActuarialLob, AccidentYear


	PRINT 'END GROUPPremADJ Table:' +  CAST(GETDATE() as VARCHAR(100))

END  -- Force rebuild loop based on if Dragon Ceded Allocation has already been run today

	---------------------------------
	---- CEDED IBNR TABLE
	---------------------------------
	-- DECLARE @Period VARCHAR(10)='2015006'  --select top 10 * from IBNR.dbo.SwingRated_CededIBNR
	-- DROP TABLE #EDW_ALLOC_CEDEDIBNR
	PRINT 'Start IBNR Table:' +  CAST(GETDATE() as VARCHAR(100))


	-- Dropping the index before inserting the data into the table (IBNR Refactor)	
	IF EXISTS(SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_SwingRated_CededIBNR')
	DROP INDEX IDX_SwingRated_CededIBNR ON IBNR.dbo.SwingRated_CededIBNR;


	TRUNCATE TABLE IBNR.dbo.SwingRated_CededIBNR

	INSERT INTO IBNR.dbo.SwingRated_CededIBNR
	(
	WorkPeriod,ActuarialLob, TransactionInsurerCode, FinProdGroup, AccidentYear, PolicyYear, TransactionBranchCode, 
	CededEarnPrem, SubjectEarnPrem, CededPremChg_Thru_Prior_Qtr, MinRate, CededEarnedPrem_Adjusted, 
	grp_CededEarnedprem_adj, AllocationPercent, CededIBNR, TransactionAslob, TreatyKey, PolicyNumber, 
	StateCode, InceptionDate, AssumedDirectFlag, TransactionICP, Sun_T2_Code, ParticipantCode, Sol2Key, 
	AssuredCountry, RiskLocationCountry, Sun_T1_Code, GroupTotal_CededIBNR, SwingRated, CommuteFlag, CommuteDate, LCF, LayerNum,
	OrigCurCode,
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
	CededEarnedPremOrigCur,
	CededIbnrOrigCur
	)
	SELECT 
		@period,
		Earnings.ActuarialLob, 
		Earnings.TransactionInsurerCode,
		Earnings.FinProdGroup, 
		Earnings.AccidentYear,
		Earnings.PolicyYear, 
		Earnings.TransactionBranchCode, 
		Earnings.CededEarnPrem, 
		Earnings.SubjectEarnPrem, 
		Earnings.CededPremChg_Thru_Prior_Qtr,
		Earnings.MinRate, 
		Earnings.CededEarnedPrem_Adjusted, 
		Earnings.grp_cededearnedprem_adj, 
		Earnings.AllocationPercent,
		CAST(ADJQTR.GroupTotal_CededIBNR as FLOAT) * Earnings.AllocationPercent as new_cededibnr, 
		Earnings.TransactionAslob,
	--	Earnings.CededPolicyNumber,
		TreatyKey,
		Earnings.PolicyNumber,
		Earnings.StateCode,
		Earnings.InceptionDate,
	--	c.FinTreaty,
		Earnings.AssumedDirectFlag,
		Earnings.TransactionICP,
		Earnings.Sun_T2_Code,
		Earnings.ParticipantCode,
		Earnings.Sol2Key,
		Earnings.AssuredCountry,
		Earnings.RiskLocationCountry,
		Earnings.Sun_T1_Code,
		ADJQTR.GroupTotal_CededIBNR,
		Earnings.SwingRated,
		Earnings.CommuteFlag,
		Earnings.CommuteDate,
		Earnings.LCF,
		Earnings.LayerNum,
		OrigCurCode,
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
		CededEarnedPremOrigCur,
		CededIbnrOrigCur=
						CASE 
							WHEN OrigCurCode='USD' THEN CAST(ADJQTR.GroupTotal_CededIBNR as FLOAT) * Earnings.AllocationPercent

							WHEN OrigCurCode<>'USD' AND CededEarnPrem <> 0 THEN (CAST(ADJQTR.GroupTotal_CededIBNR as FLOAT) * AllocationPercent)/CededEarnPrem * CededEarnedPremOrigCur 
							ELSE 
								0 
							End
	FROM 
		(
		SELECT  
			EarnDetail.ActuarialLob, 
			EarnDetail.TransactionInsurerCode, 
	--		EarnDetail.CededPolicyNumber, 
			EarnDetail.TreatyKey,
			EarnDetail.FinProdGroup, 
			EarnDetail.AccidentYear,
			EarnDetail.PolicyYear, 
			EarnDetail.TransactionBranchCode, 
			EarnDetail.CededEarnPrem, 
			EarnDetail.SubjectEarnPrem, 
			EarnDetail.CededPremChg_Thru_Prior_Qtr,
			EarnDetail.MINRATE, 
			EarnDetail.CEDEDEARNEDPREM_ADJUSTED, 
			EarnGroup.grp_cededearnedprem_adj,
			case 
				when EarnDetail.CommuteFlag='Y' then 0
				else 
					CASE 
						when ISNULL(EarnGroup.grp_cededearnedprem_adj,0) <>0 THEN EarnDetail.cededearnedprem_adjusted/EarnGroup.grp_cededearnedprem_adj 
						ELSE 0 
					END 
			END as AllocationPercent,
			EarnDetail.StateCode,
			EarnDetail.PolicyNumber, 
			EarnDetail.TransactionAslob, 
			EarnDetail.InceptionDate, 
			EarnDetail.AssumedDirectFlag, 
			EarnDetail.TransactionICP,
			EarnDetail.Sun_T2_Code,
			EarnDetail.ParticipantCode,
			EarnDetail.Sol2Key,
			EarnDetail.AssuredCountry,
			EarnDetail.RiskLocationCountry,
			EarnDetail.Sun_T1_Code,
			EarnDetail.SwingRated,
			EarnDetail.CommuteFlag,
			EarnDetail.CommuteDate,
			EarnDetail.LCF,
			EarnDetail.LayerNum,
			OrigCurCode,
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
			EarnDetail.CededEarnedPremOrigCur
		FROM 
			IBNR.dbo.SwingRated_CededPremiumAdjusted EarnDetail  (NOLOCK) LEFT OUTER JOIN 
			IBNR.dbo.SwingRated_GroupCededEarnPrem_ADJ EarnGroup  (NOLOCK) ON 
				EarnDetail.accidentyear = EarnGroup.Accidentyear
				AND EarnDetail.ActuarialLob = EarnGroup.ActuarialLob 
			) Earnings LEFT OUTER JOIN
			#AdjustmentQtr ADJQTR  (NOLOCK) 
				ON Earnings.accidentyear = ADJQTR.accidentyear
				AND Earnings.ActuarialLob = ADJQTR.ActuarialLob
			OPTION (MAXDOP 16);

	-- END V_ALLOC_CEDEDIBNR

	--Creating the indexes after data is loaded into the table (IBNR Refactor)
	IF NOT EXISTS(SELECT 1 FROM SYS.INDEXES WHERE NAME = 'IDX_SwingRated_CededIBNR')
	CREATE NONCLUSTERED COLUMNSTORE INDEX IDX_SwingRated_CededIBNR ON IBNR.dbo.SwingRated_CededIBNR (ActuarialLob,AccidentYear)
	
	PRINT 'End IBNR Table:' +  CAST(GETDATE() as VARCHAR(100))


	--------------------------------------
	--		SWING RATED HISTORY			--
	--------------------------------------
	-- DECLARE @SunPeriod VARCHAR(10)='2015006'
	TRUNCATE TABLE work.IBNR_History_SwingRated_Key_IN

	IF EXISTS ( SELECT  1
			FROM    sys.check_constraints
			WHERE   name = 'IBNR_History_SwingRated_Key_IN_SunPeriod' )
	BEGIN
		ALTER TABLE work.IBNR_History_SwingRated_Key_IN
		DROP CONSTRAINT IBNR_History_SwingRated_Key_IN_SunPeriod
	END	


	SET @create_constraint_sql = 'ALTER TABLE work.IBNR_History_SwingRated_Key_IN WITH CHECK ADD CONSTRAINT IBNR_History_SwingRated_Key_IN_SunPeriod CHECK ( SunPeriod = ' + CAST(@SunPeriod AS VARCHAR(10)) + ' AND SunPeriod IS NOT NULL)'
	EXEC sys.sp_executesql @create_constraint_sql

		
	-- Get the partition number for the current period being processed
	SELECT @CurrentPartitionID=$partition.IbnrHistorySwingRated_Function(@SunPeriod) 


	TRUNCATE TABLE IBNR.work.IBNR_History_SwingRated_Key_OUT
			ALTER TABLE dbo.IBNR_History_SwingRated_Key SWITCH PARTITION @CurrentPartitionID TO work.IBNR_History_SwingRated_Key_OUT

	PRINT 'Start History_SwingRated_Key Insert to Swap Partition:' +  CAST(GETDATE() as VARCHAR(100)) 


	INSERT INTO 
		IBNR.work.IBNR_History_SwingRated_Key_IN
			(
			SunPeriod, 
			CededPolicyNumberID, 
			PolicyNumber, 
			InceptionDate, 
			StateCodeID, 
			ActuarialLobID, 
			TransactionAslobID, 
			TransactionInsurerID, 
			FinProdGroupID, 
			SunT1codeID, 
			SunT2codeID, 
			AccidentYear, 
			PolicyYear, 
			TransactionBranchID, 
			TransactionICP, 
			AssumedDirectFlag, 
			CededEarnedPrem, 
			SubjectEarnPrem, 
			CededPremChgPriorQTRITD, 
			CededEarnedPremAdjusted, 
			GroupCededEarnedPremAdjusted, 
			AllocationPercent, 
			CededIBNR, 
			CededPremiumChange, 
			new_cededearnprem, 
			LayerNum, 
			LCF, 
			MinRate, 
			CededIncurredLayer1USD, 
			CededPaidLossLayer1USD, 
			ParticipantID, 
			Sol2Key, 
			AssuredCountryID, 
			RiskLocationCountryID,
			OrigCurCode,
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
			CededEarnedPremOrigCur,
			CededIbnrOrigCur
		)
		SELECT 
			@SunPeriod AS SunPeriod,
			CededPolicyID, 
			PolicyNumber, 
			InceptionDate, 
			StateCodeID, 
			ActuarialLobID, 
			TransactionAslobID, 
			TransactionInsurerID, 
			FinProdGroupID, 
			SunT1codeID, 
			SunT2codeID, 
			AccidentYear, 
			PolicyYear, 
			TransactionBranchID, 
			TransactionICP, 
			AssumedDirectFlag, 
			CededEarnPrem AS CededEarnedPrem, 
			SubjectEarnPrem, 
			CededPremChgPriorQTRITD, 
			cededearnedprem_adjusted AS CededEarnedPremAdjusted, 
			grp_cededearnedprem_adj AS GroupCededEarnedPremAdjusted, 
			AllocationPercent, 
			CededIBNR, 
			CASE 
				WHEN (ISNULL(Commuteflag,'N') = 'Y' AND CommuteDate IS NOT NULL) OR Accidentyear < @Current_AccidentYear THEN
				ROUND((CAST(minrate AS FLOAT) * CAST(SubjectEarnPrem AS FLOAT))+((CAST(ISNULL(CededIncurredLayer1USD,0) AS FLOAT) + CAST(CededIBNR AS FLOAT) )* CAST(LCF AS FLOAT)),2) 
			ELSE CAST(CededEarnPrem AS FLOAT)
			END - (CAST(CededEarnPrem AS FLOAT)  + CAST(CededPremChgPriorQTRITD AS FLOAT)) AS CededPremiumChange , 
			CASE 
				WHEN (ISNULL(commuteflag,'N') = 'Y' AND commutedate IS NOT NULL) OR accidentyear < @Current_AccidentYear THEN
				ROUND((MinRate * SubjectEarnPrem)+((ISNULL(CededIncurredLayer1USD,0)+ CededIBNR )* LCF),2) 
			ELSE CededEarnPrem 
			END AS new_cededearnprem, 
			LayerNum, 
			LCF, 
			MinRate, 
			CededIncurredLayer1USD, 
			CededPaidLossLayer1USD, 
			ParticipantID, 
			Sol2Key, 
			AsrdCountry.CountryID AS  AssuredCountryID, 
			RiskCountry.CountryID AS  RiskLocationCountryID, -- select count(0)
			OrigCurCode,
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
			'DRAGON' AS GD1,
			CededEarnedPremOrigCur,
			CededIbnrOrigCur
	FROM
	(
		SELECT
				ActuarialLob,
				TransactionInsurerCode, 
				FinProdGroup, 
				AccidentYear,
				PolicyYear,
				TransactionBranchCode, 
				CededPolicyNumber,
				PolicyNumber, 
				StateCode,
				TransactionASLOB,
				InceptionDate,
				TransactionICP,
				AssumedDirectFlag,
				SUM(CededEarnPrem) as CededEarnPrem,
				SUM(SubjectEarnPrem) as SubjectEarnPrem,
				SUM(CededPremChgPriorQTRITD) as CededPremChgPriorQTRITD, 
				SUM(cededearnedprem_adjusted) as cededearnedprem_adjusted, 
				SUM(grp_cededearnedprem_adj) as grp_cededearnedprem_adj,
				SUM(AllocationPercent) as AllocationPercent,
				SUM(CededIBNR) as CededIBNR,
				SUM(CededPaidLossLayer1USD) as CededPaidLossLayer1USD, 
				SUM(CededIncurredLayer1USD) as CededIncurredLayer1USD,
				Sun_T2_Code,
				ParticipantCode,
				Sol2Key,
				AssuredCountry,
				RiskLocationCountry,
				Sun_T1_Code,
				Total_Union.LayerNum, 
				Total_Union.minrate,
				Total_Union.LCF,
				Total_Union.CommuteFlag,
				Total_Union.CommuteDate,
				OrigCurCode,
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
				SUM(CededEarnedPremOrigCur) AS CededEarnedPremOrigCur,
				SUM(CededIbnrOrigCur) AS CededIbnrOrigCur
			FROM 
	   (SELECT 
				ActuarialLob,
				TransactionInsurerCode, 
				FinProdGroup, 
				AccidentYear,
				PolicyYear,
				TransactionBranchCode, 
				TreatyKey,
				PolicyNumber, 
				StateCode,
				TransactionASLOB,
				InceptionDate,
				TransactionICP,
				AssumedDirectFlag,
				CAST(CI.CededEarnPrem as FLOAT) as CededEarnPrem,
				CAST(CI.SubjectEarnPrem as FLOAT) as SubjectEarnPrem,
				CAST(CI.cededpremchg_thru_prior_qtr as FLOAT)as CededPremChgPriorQTRITD, 
				CAST(CI.cededearnedprem_adjusted as FLOAT) as cededearnedprem_adjusted, 
				CAST(CI.grp_cededearnedprem_adj as FLOAT) as grp_cededearnedprem_adj,
				CAST(AllocationPercent as FLOAT) as AllocationPercent,
				CAST(CI.CededIBNR as FLOAT) as CededIBNR,
				CAST(0 as FLOAT) as CededPaidLossLayer1USD, 
				CAST(0 as FLOAT) as CededIncurredLayer1USD,
				Sun_T2_Code,
				CI.ParticipantCode,
				Sol2Key,
				AssuredCountry,
				RiskLocationCountry,
				Sun_T1_Code,
				CI.LayerNum , 
				CI.MinRate,
				CI.LCF ,
				CI.CommuteFlag ,
				CI.CommuteDate ,
				OrigCurCode,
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
				CededEarnedPremOrigCur,
				CededIbnrOrigCur
			FROM 
				IBNR.dbo.SwingRated_CededIBNR CI  (NOLOCK) 
			WHERE
				CI.SwingRated='Yes'
		UNION ALL
			SELECT
				ActuarialLob,
				TransactionInsurerCode, 
				FinProdGroup, 
				AccidentYear,
				PolicyYear,
				TransactionBranchCode, 
				TreatyKey,
				PolicyNumber, 
				StateCode,
				TransactionASLOB,
				InceptionDate,
				TransactionICP,
				AssumedDirectFlag,
				CAST(0 as FLOAT) as CededEarnedPrem,
				CAST(0 as FLOAT) as SubjectEarnPrem,
				CAST(0 as FLOAT) as CededPremChgPriorQTRITD, 
				CAST(0 as FLOAT) as cededearnedprem_adjusted, 
				CAST(0 as FLOAT) as grp_cededearnedprem_adj,
				CAST(0 as FLOAT) as AllocationPercent,
				CAST(0 as FLOAT) as CededIBNR,
				CAST(CS.CededPaidLossLayer1USD as FLOAT) as CededPaidLossLayer1USD, 
				CAST(CS.CededIncurredLayer1USD as FLOAT) as CededIncurredLayer1USD,
				Sun_T2_Code,
				ParticipantCode,
				Sol2Key,
				AssuredCountry,
				RiskLocationCountry,
				Sun_T1_Code,
				LayerNum, 
				MinRate,
				LCF,
				CommuteFlag,
				CommuteDate,
				OrigCurCode,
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
				CAST(0 AS FLOAT) AS CededEarnedPremOrigCur,
				CAST(0 AS FLOAT) AS CededIbnrOrigCur
			FROM 
				IBNR.dbo.SwingRated_ClaimSummary CS  (NOLOCK) 
	) Total_Union INNER JOIN
		IBNR.dbo.SwingRated_TreatyList TL  (NOLOCK) 
		ON Total_Union.TreatyKey=TL.TreatyKey
			GROUP BY		
				ActuarialLob,
				TransactionInsurerCode, 
				FinProdGroup, 
				AccidentYear,
				PolicyYear,
				TransactionBranchCode, 
				Total_Union.LayerNum, 
				Total_Union.MinRate,
				Total_Union.LCF,
				Total_Union.CommuteFlag,
				Total_Union.CommuteDate,
				CededPolicyNumber,
				Total_Union.TreatyKey,
				PolicyNumber, 
				StateCode,
				TransactionASLOB,
				InceptionDate,
				TransactionICP,
				AssumedDirectFlag,
				Sun_T2_Code,
				ParticipantCode,
				Sol2Key,
				AssuredCountry,
				RiskLocationCountry ,
				Sun_T1_Code,
				OrigCurCode,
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
				GD1
	) Main INNER JOIN 
	IBNR.map.CededPolicy CededPOL  (NOLOCK) ON Main.CededPolicyNumber=CededPOL.CededPolicyNumber INNER JOIN
	IBNR.map.TransactionInsurer Insurer  (NOLOCK)  ON Main.TransactionInsurerCode=Insurer.TransactionInsurerCode INNER JOIN
	IBNR.map.TransactionBranch Branch (NOLOCK)  ON Main.TransactionBranchCode=Branch.TransactionBranchCode  INNER JOIN
	IBNR.map.TransactionASLOB ASLOB  (NOLOCK) ON Main.TransactionASLOB=ASLOB.TransactionASLOB INNER JOIN
	IBNR.map.FinProdGroup FinProd  (NOLOCK) ON Main.FinProdGroup=FinProd.FinProdGroup INNER JOIN
	IBNR.map.ActuarialLob ActLob (NOLOCK)  ON Main.ActuarialLob=ActLob.ActuarialLob INNER JOIN
	IBNR.map.StateCode State (NOLOCK)  ON Main.StateCode=State.StateCode INNER JOIN
	IBNR.map.SunT1Code T1  (NOLOCK) ON Main.Sun_T1_Code=T1.Sun_T1_Code INNER JOIN
	IBNR.map.SunT2Code T2 (NOLOCK)  ON Main.Sun_T2_Code=T2.Sun_T2_Code LEFT OUTER JOIN
	IBNR.map.Participant Part  (NOLOCK) ON Main.ParticipantCode=Part.ParticipantCode LEFT OUTER JOIN
	IBNR.map.Country AsrdCountry  (NOLOCK) ON Main.AssuredCountry=AsrdCountry.Country LEFT OUTER JOIN
	IBNR.map.Country RiskCountry (NOLOCK) ON Main.RiskLocationCountry=RiskCountry.Country
	OPTION (MAXDOP 16);
	PRINT 'END Final SwingRated Insert to Swap table :' +  CAST(GETDATE() as VARCHAR(100)) 



	PRINT 'Start SwingRated Swap in partition :' +  CAST(GETDATE() as VARCHAR(100)) 
		/* Swap in the new partition. */
		ALTER TABLE work.IBNR_History_SwingRated_Key_IN
		SWITCH TO dbo.IBNR_History_SwingRated_Key PARTITION @CurrentPartitionID
	PRINT 'Start SwingRated Swap in partition :' +  CAST(GETDATE() as VARCHAR(100)) 
		




-- Create the partition work tables to swap the data out of IBNR_History_Direct_Detail_Key and the current allocation data into the History table
EXEC admin.spCreatPartitionWorkTables 'DragonCed' -- No spaces allowed, the proc will remove them

-- Determine the Partition Key
SET @PartitionKey = CAST(CAST(LEFT(@Period,4) AS VARCHAR(4)) + CAST(RIGHT(@Period,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)  
	IF EXISTS ( SELECT  1
			FROM    sys.check_constraints
			WHERE   name = 'IBNR_History_Swap_DragonCed_PartitionKey')
	BEGIN
		ALTER TABLE work.IBNR_History_Swap_DragonCed_IN 
		DROP CONSTRAINT IBNR_History_Swap_DragonCed_PartitionKey
	END	

	SET @create_constraint_sql = 'ALTER TABLE work.IBNR_History_Swap_DragonCed_IN WITH CHECK ADD CONSTRAINT IBNR_History_Swap_DragonCed_PartitionKey CHECK ( PartitionKey = ' + CAST(@PartitionKey AS VARCHAR(10)) + ' AND PartitionKey IS NOT NULL)'
	EXEC sys.sp_executesql @create_constraint_sql

		
	-- Get the partition number for the current period being processed
	SELECT @CurrentPartitionID=$partition.IbnrHistoryDirect_Function(@PartitionKey) 

	ALTER TABLE dbo.IBNR_History_Direct_Detail_Key SWITCH PARTITION @CurrentPartitionID TO work.IBNR_History_Swap_DragonCed_OUT

	PRINT 'Start Insert to IN table:' + CAST(GETDATE() AS VARCHAR(100))

	

		INSERT INTO IBNR.work.IBNR_History_Swap_DragonCed_IN
				( 
					PartitionKey,
					SunPeriod ,
					AllocationSourceID ,
					PolicySourceID ,
					PolicyNumber ,
					CededPolicyNumberID ,
					ActuarialLOBID ,
					TransactionInsurerID ,
					TransactionBranchID ,
					SunT1CodeID ,
					SunT2CodeID ,
					AssumedDirectFlag ,
					PolicyYear ,
					TransactionASLOBID ,
					StateCodeID ,
					TransactionICP ,
					AccidentYear ,
					Sol2Key ,
					AwwFlag ,
					AssuredCountryID ,
					RiskLocationCountryID ,
					FinProdGroupID ,
					ParticipantID ,
					CatCode ,
					CatAllocation ,
					CededIBNR ,
					AdhocAllocationFlag ,
					LossPercentage ,
					AlaePercentage ,
					CededAlaeIBNR ,
					CededLossIBNR,
					EarnCededPremUSD,
					OrigCurCode,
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
					CededIbnrOrigCur
					)
			SELECT
				@PartitionKey AS PartitionKey,
				@Period as SunPeriod,
				@AllocationSourceID,
				@PolicySourceID,
				Main.PolicyNumber,
				T2.CededPolicyID,
				ActuarialLOBID,
				TransactionInsurerID,
				TransactionBranchID,
				SunT1CodeID, 
				SunT2CodeID,
				AssumedDirectFlag ,
				PolicyYear,
				TransactionASLOBID ,
				StateCodeID,
				TransactionICP,
				AccidentYear ,
				Sol2Key ,
				'N' as AwwFlag ,
				MapAssrdCountry.CountryID AS  AssuredCountryID ,
				MapRiskCountry.CountryID AS  RiskLocationCountryID ,
				FinProdGroupID ,
				ParticipantID ,
				'' as CatCode ,
				0 as CatAllocation ,
				SUM(CededIBNR) as CededIBNR,
				0 as AdhocAllocationFlag,
				LP.LossPickLossPercent as LossPercentage,
				LP.LossPickALAEPercent as AlaePercentage,
				SUM(CededIBNR * ISNULL(LP.LossPickALAEPercent,0)) as CededAlaeIBNR,
				SUM(CededIBNR * ISNULL(LP.LossPickLossPercent,0)) as CededLossIBNR ,
				SUM(CededEarnPrem) AS CededEarnPrem,
				OrigCurCode,
				Main.MBU,
				Main.L01, 
				Main.L02,
				Main.L03,
				Main.L04,
				Main.L05,
				Main.L06,
				Main.L07,
				Main.L08,
				Main.L09,
				Main.L10,
				'DRAGON' AS GD1,
				SUM(CededIbnrOrigCur) AS CededIbnrOrigCur 
			FROM
				IBNR.dbo.SwingRated_CededIBNR Main  (NOLOCK) INNER JOIN
				IBNR.dbo.SwingRated_TreatyList T2 (NOLOCK) ON Main.TreatyKey=T2.TreatyKey INNER JOIN
				IBNR.map.TransactionInsurer MapIns  (NOLOCK) ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode  INNER JOIN
				IBNR.map.TransactionBranch MapBranch  (NOLOCK) ON Main.TransactionBranchCode=MapBranch.TransactionBranchCode INNER JOIN
				IBNR.map.Country MapAssrdCountry  (NOLOCK) ON Main.AssuredCountry=MapAssrdCountry.Country  INNER JOIN
				IBNR.map.Country MapRiskCountry  (NOLOCK) ON Main.RiskLocationCountry=MapRiskCountry.Country INNER JOIN
				IBNR.map.SunT1Code MapSunT1  (NOLOCK) ON Main.Sun_T1_Code=MapSunT1.Sun_T1_Code INNER JOIN
				IBNR.map.SunT2Code MapSunT2  (NOLOCK) ON Main.Sun_T2_Code  = MapSunT2.Sun_T2_Code INNER JOIN
				IBNR.map.TransactionASLOB MapASLOB  (NOLOCK) ON Main.TransactionASLOB=MapASLOB.TransactionASLOB INNER JOIN
				IBNR.map.StateCode MapState  (NOLOCK) ON Main.StateCode=MapState.StateCode INNER JOIN
				IBNR.map.ActuarialLob MapActLob (NOLOCK) ON Main.ActuarialLob=MapActLob.ActuarialLob INNER JOIN
				IBNR.map.FinProdGroup MapFinProd  (NOLOCK) ON Main.FinProdGroup=MapFinProd.FinProdGroup INNER JOIN
				IBNR.map.Participant MapPart  (NOLOCK) ON MapPart.ParticipantCode = Main.ParticipantCode LEFT OUTER JOIN
				IBNR.dbo.LossPick LP  (NOLOCK)	ON 
						MapFinProd.FinProdGroup=LP.LossPickFinProdGroup
						AND @Format_Period BETWEEN LP.LossPickStartPeriod AND LP.LossPickEndPeriod  
						AND LP.LossPickSource='Dragon' 
				--Remove the where claus and added login with join conditions (IBNR Refactor)
				--WHERE 		MapFinProd.FinProdGroup=LP.LossPickFinProdGroup
				--		AND @Format_Period BETWEEN LP.LossPickStartPeriod AND LP.LossPickEndPeriod  
				--		AND LP.LossPickSource='Dragon' 
			GROUP BY 
				Main.PolicyNumber,
				CededPolicyID,
				ActuarialLOBID,
				TransactionInsurerID,
				TransactionBranchID,
				SunT1CodeID, 
				SunT2CodeID,
				AssumedDirectFlag ,
				PolicyYear,
				TransactionASLOBID ,
				StateCodeID,
				TransactionICP,
				AccidentYear ,
				Sol2Key ,
				MapAssrdCountry.CountryID ,
				MapRiskCountry.CountryID ,
				FinProdGroupID ,
				ParticipantID ,
				LP.LossPickLossPercent,
				LP.LossPickALAEPercent,
				Main.OrigCurCode,
				Main.MBU,
				Main.L01, 
				Main.L02,
				Main.L03,
				Main.L04,
				Main.L05,
				Main.L06,
				Main.L07,
				Main.L08,
				Main.L09,
				Main.L10,
				CededIbnrOrigCur
			HAVING (SUM(CededIBNR)<>0 OR SUM(CededIBNROrigCur) <>0)

-- Insert any existing adhoc allocations that are on the swap out partition so we don't lose them by swapping in the latest regular allocation
			INSERT INTO IBNR.work.IBNR_History_Swap_DragonCed_IN
					( 
					  PartitionKey,
					  SunPeriod ,
					  AllocationSourceID ,
					  PolicySourceID ,
					  PolicyNumber ,
					  CededPolicyNumberID ,
					  ActuarialLOBID ,
					  TransactionInsurerID ,
					  TransactionBranchID ,
					  SunT1CodeID ,
					  SunT2CodeID ,
					  AssumedDirectFlag ,
					  PolicyYear ,
					  TransactionASLOBID ,
					  StateCodeID ,
					  TransactionICP ,
					  AccidentYear ,
					  Sol2Key ,
					  AwwFlag ,
					  AssuredCountryID ,
					  RiskLocationCountryID ,
					  FinProdGroupID ,
					  ParticipantID ,
					  CatCode ,
					  CatAllocation ,
					  CededIBNR ,
					  AdhocAllocationFlag ,
					  LossPercentage ,
					  AlaePercentage ,
					  CededAlaeIBNR ,
					  CededLossIBNR,
					  EarnCededPremUSD,
			OrigCurCode,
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
			CededIbnrOrigCur

					)
				SELECT 
					  PartitionKey,
					  SunPeriod ,
					  AllocationSourceID ,
					  PolicySourceID ,
					  PolicyNumber ,
					  CededPolicyNumberID ,
					  ActuarialLOBID ,
					  TransactionInsurerID ,
					  TransactionBranchID ,
					  SunT1CodeID ,
					  SunT2CodeID ,
					  AssumedDirectFlag ,
					  PolicyYear ,
					  TransactionASLOBID ,
					  StateCodeID ,
					  TransactionICP ,
					  AccidentYear ,
					  Sol2Key ,
					  AwwFlag ,
					  AssuredCountryID ,
					  RiskLocationCountryID ,
					  FinProdGroupID ,
					  ParticipantID ,
					  CatCode ,
					  CatAllocation ,
					  CededIBNR ,
					  AdhocAllocationFlag ,
					  LossPercentage ,
					  AlaePercentage ,
					  CededAlaeIBNR ,
					  CededLossIBNR,
			EarnCededPremUSD,
			OrigCurCode,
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
			CededIbnrOrigCur
				FROM
					IBNR.work.IBNR_History_Swap_DragonCed_OUT  (NOLOCK) 
				WHERE
					  AdhocAllocationFlag=1

	PRINT 'END Insert to IN table:' + CAST(GETDATE() AS VARCHAR(100))

	-- Special Loss/Alae update for Dragon Canada policies that key on ActuarialLob instead of finprodgroup
	UPDATE 
		IBNR.work.IBNR_History_Swap_DragonCed_IN
	SET
		LossPercentage=LP.LossPickLossPercent ,
		AlaePercentage=LP.LossPickALAEPercent ,
		CededAlaeIBNR=CededIBNR * ISNULL(LP.LossPickALAEPercent,0),
		CededLossIBNR=CededIBNR * ISNULL(LP.LossPickLossPercent,0)
	FROM
		IBNR.work.IBNR_History_Swap_DragonCed_IN Main INNER JOIN
		IBNR.map.TransactionInsurer MapIns
			ON Main.TransactionInsurerID=MapIns.TransactionInsurerID AND 	MapIns.TransactionInsurerCode='DNA' INNER JOIN
		IBNR.map.ActuarialLob MapActLob 
			ON MapActLob.ActuarialLobID = Main.ActuarialLobID INNER JOIN
		IBNR.map.Country MapRiskCountry 
			ON Main.RiskLocationCountryID=MapRiskCountry.CountryID AND MapRiskCountry.Country='CANADA' INNER JOIN
		IBNR.dbo.LossPick LP
			ON MapActLob.ActuarialLob=LP.ActuarialLOB AND LP.LossPickSource IN ('CANADA','OVERRIDE') AND @Format_Period BETWEEN LP.LossPickStartPeriod AND LP.LossPickEndPeriod  
	--Remove the where claus and added login with join conditions (IBNR Refactor)
	--WHERE
	--	MapRiskCountry.Country='CANADA' AND
	--	MapIns.TransactionInsurerCode='DNA' AND
	--	LP.LossPickSource IN ('CANADA','OVERRIDE') AND
	--	@Format_Period BETWEEN LP.LossPickStartPeriod AND LP.LossPickEndPeriod  

	PRINT 'END Update to IN table:' + CAST(GETDATE() AS VARCHAR(100))


	ALTER TABLE work.IBNR_History_Swap_DragonCed_IN SWITCH TO dbo.IBNR_History_Direct_Detail_Key PARTITION @CurrentPartitionID 
	PRINT 'END Switch partition to Main table:' + CAST(GETDATE() AS VARCHAR(100))



	-------------------------------------------------------------
	-- UPDATE LastBuild Date for Dragon Ceded Allocation Process
	--------------------------------------------------------------

	UPDATE 
		IBNR.admin.LastBuild 
	SET 
		LastBuildDate= GETDATE()
	WHERE
		AllocationSourceID=@AllocationSourceID


END  -- Check for AdhocAllocationFlag

IF @AdhocAllocationFlag=1
BEGIN
	-- NOTE AT THIS TIME 10/01/2014 this process won't make any accomodations for late adhoc IBNR for swing rated calculations 

/*
		-- Create the partition work tables to swap the data out of IBNR_History_Direct_Detail_Key and the current allocation data into the History table
	EXEC admin.spCreatPartitionWorkTables 'DragonCed' -- No spaces allowed, the proc will remove them

	-- Determine the Partition Key
	SET @PartitionKey = CAST(CAST(LEFT(@Period,4) AS VARCHAR(4)) + CAST(RIGHT(@Period,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)  
	IF EXISTS ( SELECT  1
			FROM    sys.check_constraints
			WHERE   name = 'IBNR_History_Swap_DragonCed_PartitionKey')
	BEGIN
		ALTER TABLE work.IBNR_History_Swap_DragonCed_IN
		DROP CONSTRAINT IBNR_History_Swap_DragonCed_PartitionKey
	END	


	SET @create_constraint_sql = 'ALTER TABLE work.IBNR_History_Swap_DragonCed_IN WITH CHECK ADD CONSTRAINT IBNR_History_Swap_DragonCed_PartitionKey CHECK ( PartitionKey = ' + CAST(@PartitionKey AS VARCHAR(10)) + ' AND PartitionKey IS NOT NULL)'
	EXEC sys.sp_executesql @create_constraint_sql

		
	-- Get the partition number for the current period being processed
	SELECT @CurrentPartitionID=$partition.IbnrHistoryDirect_Function(@PartitionKey) 

	ALTER TABLE dbo.IBNR_History_Direct_Detail_Key SWITCH PARTITION @CurrentPartitionID TO work.IBNR_History_Swap_DragonCed_OUT

	PRINT 'Start Insert to IN table:' + CAST(GETDATE() AS VARCHAR(100))
*/
	SELECT 
		T1.*,
		Adhoc.GroupTotal_CededIBNR AS AdhocGroupTotal_CededIBNR
	INTO 
		#tmpAdhoc 
	FROM 
		IBNR.dbo.SwingRated_CededIBNR T1 (NOLOCK)  INNER JOIN
		IBNR.dbo.SwingRated_TreatyList T2  (NOLOCK)  
			ON T1.TreatyKey=T2.TreatyKey INNER JOIN
		#AdjustmentQtr Adhoc   (NOLOCK)  
			ON T1.ActuarialLob=Adhoc.ActuarialLob 
			AND T1.AccidentYear=Adhoc.AccidentYear
	
	UPDATE 
		#tmpAdhoc
	SET
		CededIBNR=CAST(AdhocGroupTotal_CededIBNR AS FLOAT) * AllocationPercent

	SET @PartitionKey = CAST(CAST(LEFT(@Period,4) AS VARCHAR(4)) + CAST(RIGHT(@Period,2) AS VARCHAR(2)) + @AllocationSourceChar AS INT)  

	PRINT 'Start Ibnr_history_Direct_detail_Key Delete for ADHOC:' +  CAST(GETDATE() AS VARCHAR(100)) 
	DELETE IBNR.dbo.IBNR_History_Direct_Detail_Key WHERE PartitionKey=@PartitionKey AND ISNULL(AdhocAllocationFlag,0)=1
	PRINT 'END Ibnr_history_Direct_detail_Key Delete:' +  CAST(GETDATE() AS VARCHAR(100)) 


	PRINT 'Start Ibnr_history_Direct_detail_Key Insert for ADHOC:' +  CAST(GETDATE() AS VARCHAR(100))
	INSERT INTO
		IBNR.dbo.IBNR_History_Direct_Detail_Key
		(
			PartitionKey,
			SunPeriod,
			PolicySourceID,
			PolicyNumber,
			CededPolicyNumberID,
			ActuarialLOBID,
			TransactionInsurerID,
			TransactionBranchID,
			SunT1CodeID, 
			SunT2CodeID,
			AssumedDirectFlag ,
			PolicyYear,
			TransactionASLOBID ,
			StateCodeID,
			TransactionICP,
			AccidentYear ,
			Sol2Key ,
			AwwFlag ,
			AssuredCountryID ,
			RiskLocationCountryID ,
			FinProdGroupID ,
			ParticipantID ,
			CatCode,
			CatAllocation ,
			CededIBNR,
			AllocationSourceID,
			AdhocAllocationFlag,
			LossPercentage,
			AlaePercentage,
			CededAlaeIBNR,
			CededLossIBNR,
			OrigCurCode,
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
			CededIbnrOrigCur
		)
		SELECT 
			@PartitionKey,
			@Period as SunPeriod,
			@PolicySourceID,
			Main.PolicyNumber,
			T2.CededPolicyID,
			ActuarialLOBID,
			TransactionInsurerID,
			TransactionBranchID,
			SunT1CodeID, 
			SunT2CodeID,
			AssumedDirectFlag ,
			PolicyYear,
			TransactionASLOBID ,
			StateCodeID,
			TransactionICP,
			AccidentYear ,
			Sol2Key ,
			'N' as AwwFlag ,
			MapAssrdCountry.CountryID AS  AssuredCountryID ,
			MapRiskCountry.CountryID AS  RiskLocationCountryID ,
			MapFinProd.FinProdGroupID ,
			ParticipantID ,
			'' as CatCode ,
			0 as CatAllocation ,
			SUM(CededIBNR) as CededIBNR,
			@AllocationSourceID,
			1 as AdhocAllocationFlag,
			LP.LossPickLossPercent as LossPercentage,
			LP.LossPickALAEPercent as AlaePercentage,
			SUM(CededIBNR * ISNULL(LP.LossPickALAEPercent,0)) as CededAlaeIBNR,
			SUM(CededIBNR * ISNULL(LP.LossPickLossPercent,0)) as CededLossIBNR  ,
			OrigCurCode,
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
			'DRAGON' AS GD1,
			SUM(CededIbnrOrigCur) AS CededIbnrOrigCur
		FROM
			#tmpAdhoc Main  (NOLOCK)  INNER JOIN
			IBNR.dbo.SwingRated_TreatyList T2 (NOLOCK)  ON Main.TreatyKey=T2.TreatyKey INNER JOIN
			IBNR.map.TransactionInsurer MapIns  (NOLOCK)  ON Main.TransactionInsurerCode=MapIns.TransactionInsurerCode  INNER JOIN
			IBNR.map.TransactionBranch MapBranch  (NOLOCK)  ON Main.TransactionBranchCode=MapBranch.TransactionBranchCode INNER JOIN
			IBNR.map.Country MapAssrdCountry  (NOLOCK)  ON Main.AssuredCountry=MapAssrdCountry.Country  INNER JOIN
			IBNR.map.Country MapRiskCountry  (NOLOCK)  ON Main.RiskLocationCountry=MapRiskCountry.Country INNER JOIN
			IBNR.map.SunT1Code MapSunT1  (NOLOCK)  ON Main.Sun_T1_Code=MapSunT1.Sun_T1_Code INNER JOIN
			IBNR.map.SunT2Code MapSunT2  (NOLOCK)  ON Main.Sun_T2_Code  = MapSunT2.Sun_T2_Code INNER JOIN
			IBNR.map.TransactionASLOB MapASLOB  (NOLOCK)  ON Main.TransactionASLOB=MapASLOB.TransactionASLOB INNER JOIN
			IBNR.map.StateCode MapState  (NOLOCK)  ON Main.StateCode=MapState.StateCode INNER JOIN
			IBNR.map.ActuarialLob MapActLob  (NOLOCK)  ON Main.ActuarialLob=MapActLob.ActuarialLob INNER JOIN
			IBNR.map.FinProdGroup MapFinProd  (NOLOCK)  ON Main.FinProdGroup=MapFinProd.FinProdGroup INNER JOIN
			IBNR.map.Participant MapPart  (NOLOCK)  ON MapPart.ParticipantCode = Main.ParticipantCode LEFT OUTER JOIN
			IBNR.dbo.LossPick LP  (NOLOCK)  ON 
			--Remove the where claus and added login with join conditions (IBNR Refactor)
					MapFinProd.FinProdGroup=LP.LossPickFinProdGroup
					AND @Format_Period BETWEEN LP.LossPickStartPeriod AND LP.LossPickEndPeriod 
					AND LP.LossPickSource='Dragon'
		GROUP BY 
			Main.PolicyNumber,
			T2.CededPolicyID,
			ActuarialLOBID,
			TransactionInsurerID,
			TransactionBranchID,
			SunT1CodeID, 
			SunT2CodeID,
			AssumedDirectFlag ,
			PolicyYear,
			TransactionASLOBID ,
			StateCodeID,
			TransactionICP,
			AccidentYear ,
			Sol2Key ,
			MapAssrdCountry.CountryID,
			MapRiskCountry.CountryID,
			MapFinProd.FinProdGroupID ,
			ParticipantID ,
			LP.LossPickLossPercent,
			LP.LossPickALAEPercent,
			OrigCurCode,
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
			L10
		HAVING (SUM(CededIBNR) <>0 OR SUM(CededIBNROrigCur) <>0)
		

-- Special Loss/Alae update for Dragon Canada policies that key on ActuarialLob instead of finprodgroup
UPDATE 
	IBNR.dbo.IBNR_History_Direct_Detail_Key
SET
	LossPercentage=LP.LossPickLossPercent ,
	AlaePercentage=LP.LossPickALAEPercent ,
	CededAlaeIBNR=CededIBNR * ISNULL(LP.LossPickALAEPercent,0),
	CededLossIBNR=CededIBNR * ISNULL(LP.LossPickLossPercent,0)
FROM
	IBNR.dbo.IBNR_History_Direct_Detail_Key Main INNER JOIN
	IBNR.map.TransactionInsurer MapIns
		ON Main.TransactionInsurerID=MapIns.TransactionInsurerID AND MapIns.TransactionInsurerCode='DNA' AND  Main.AdhocAllocationFlag=1INNER JOIN
	IBNR.map.ActuarialLob MapActLob 
		ON MapActLob.ActuarialLobID = Main.ActuarialLobID INNER JOIN
	IBNR.map.Country MapRiskCountry 
		ON Main.RiskLocationCountryID=MapRiskCountry.CountryID AND MapRiskCountry.Country='CANADA' INNER JOIN
	IBNR.dbo.LossPick LP
		ON MapActLob.ActuarialLob=LP.ActuarialLOB AND LP.LossPickSource IN ('CANADA','OVERRIDE') AND
				@Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
WHERE
	PartitionKey=@PartitionKey 
	
	--Remove the where claus and added login with join conditions (IBNR Refactor)
	--AND
	--MapRiskCountry.Country='CANADA' AND
	--MapIns.TransactionInsurerCode='DNA' AND
	--LP.LossPickSource IN ('CANADA','OVERRIDE') AND
	--@Format_Period BETWEEN LossPickStartPeriod AND LossPickEndPeriod  
	--AND Main.AdhocAllocationFlag=1


END

PRINT CONCAT(CAST(GETDATE() AS VARCHAR(50)),'    SP END');

END
