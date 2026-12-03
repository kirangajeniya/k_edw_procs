-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_TRX


CREATE PROCEDURE [SSIS].[usp_DRW_TRX]
AS /*****************************************************************************
	**		Name:	schemaname.sproc_name   SRC_DRW_DB.[SSIS].[usp_DRW_TRX]
	**		Desc:	add description here
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		* 07/24/2009 rmotiani
	**		10/26/12	rmm				tuning / proc template
	**		11/27/12	tap				Update proc for subid >= 1000000
	**		01/30/13	tap				performance tune
	**		02/13/13	tap				remove stat creation
	**		05/15/13	Gray			add transactional businesstypecode
	**		02/19/14	tap				fully qualify OrigCurrencyCode and EXCHANGERATE columns
	**		06/18/14	tap				add POLICY_TRX_REASON,POLICY_TRX_COMMENTS & POLICY_TRX_PROCESSOR
	**		08/25/14	tap				write premamt record for all transactions from dragon, even ones that premamt = 0
	**		02/17/15	tap				Convert carrier AWSLIC to DSI
	**		03/26/15	Edwin			Add POLICY_PRODUCT_ID column
	**		07/17/15	tap				Convert carrier AWSIC to DNA
	**		08/12/15	Edwin			Add 2 new columns to Transactions Table Inserts (REINSDESIGNATIONCODE1, REINSDESIGNATIONCODE2)
	**		09/24/15	tap				Add PATIENTCOMPAMT and HANDLINGFEEAMT inserts into MAP_DRW_TRX & STG_TDS_Financials_DRW
	**		09/30/15	Edwin			Policy Admin Fee Block added and concantinated '8' to AuditNUmber, StatsLedgerSeq , StatsHeaderSeq columns  
	**		07/19/16	Gray			Add logic at the end of transaction load to account for Surety ICP rules override
	**		10Aug2017	Carlos Goncalves New column in EDW_Staging.dbo.MAP_DRW_TRX and STG_TDS_Financials_DRW
	**		02/14/18	tap				Update icp logic to '0' for US companies trx booked >= 1/1/2018
	**		07/11/2019	cda				Add POLICY_ACCOUNT_ZIP
	**		07/24/2019  	CDA				Add PREM_W_TRIA_ORIG, PREM_W_TRIA_USD
	****************************************************************************************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100)
      , @vn_last_processed_event_id BIGINT
      , @vn_max_event_id BIGINT
      , @vdt_process_start_datetime DATETIME
      , @vdt_process_end_datetime DATETIME
      , @vn_rows_processed BIGINT
      , @vdt_data_datetime DATETIME
      , @vs_user_message VARCHAR(8000)
      , @vn_error INT
      , @vn_error_severity INT
      , @vn_error_state INT
      , @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
		
			DECLARE @vdt_partition_date DATETIME
			SELECT  @vdt_partition_date = current_partition_date
			FROM    EDW_PREPROD.dbo.partition_manager
			WHERE   table_name = 'ALL'

			TRUNCATE TABLE edw_staging.dbo.tmp_Branches

			INSERT INTO edw_staging.dbo.tmp_Branches
			SELECT DISTINCT BranchName, SunBranch, BranchGroup 
			FROM edw_staging.dbo._usbranchmappings

			UPDATE  SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
			SET     policy_subid = REPLICATE('0' , 6 - LEN(policy_subid)) + policy_subid
			where LEN(policy_subid) < 6

			UPDATE  SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
			SET     AWLOBCODE = 'P1'
			WHERE   AWLOBCODE = 'GEN'

			ALTER INDEX ALL ON EDW_Staging.dbo.MAP_DRW_TRX DISABLE

			TRUNCATE TABLE EDW_Staging.dbo.MAP_DRW_TRX

	-- prem first
			INSERT  INTO EDW_Staging.dbo.MAP_DRW_TRX
					( [PolicyCoverageCode]
					, [RIPolicyCoverageCode]
					, [PolicySectionDetailCode]
					, [RIPolicySectionDetailCode]
					, [Time_TransactionDate]
					, [Time_AccountingDate]
					, [Time_ReportingDate]
					, [Time_EntryDate]
					, [Time_AccountedFromDate]
					, [Time_AccountedToDate]
					, [Time_AccountingPeriod]
					, [Time_GeniusTransactionDate]
					, [Participant_MajorParticipantCode]
					, [Participant_MinorParticipantCode]
					, [JournalTypeCode]
					, [TransactionTypeCode]
					, [RevenueCode]
					, [OrigCurrencyCode]
					, [GrossRICode]
					, [PremiumFlag]
					, [AccumulationSequence]
					, [TransactionAmount]
					, [TransactionAmountUSD]
					, [ExchangeRate]
					, [AuditNumber]
					, [CededPremiumPercentage]
					, [StatsLedgerSeq]
					, [EarningsStart]
					, [EarningsEnd]
					, [TotalEarningDays]
					, [Participant_ShareOfWhole]
					, [StatsHeaderSeq]
					, [PayeeCode]
					, [ClaimsSectionCode]
					, [StatsSecSeq]
					, [StatsAmtSeq]
					, [StatsPostingSeq]
					, [OrigBrkrCode]
					, [TransactionBranchCode]
					, [TransactionBrokerCode]
					, [TransactionInsurerCode]
					, [TransactionAssuredCode]
					, [NarrativeGroupCode]
					, [TransDesc]
					, [TransactionRef1]
					, [TransactionRef2]
					, [ClosedAmtOrig]
					, [ClosedAmtAcct]
					, [TotAllocAmtOrig]
					, [TotAllocAmtUSD]
					, [SettXDiffUSD]
					, [WriteOffOrig]
					, [WriteOffUSD]
					, [WriteOffSett]
					, [WriteOffSettCurr]
					, [SettlementDueDate]
					, [AllocationStatus]
					, [TotUnallocAmtOrig]
					, [TotUnallocAmtUSD]
					, [PreAllocationGroup]
					, [LineOfBusinessCode]
					, [LineOfBusiness]
					, [TransactionASLOB]
					, [Time_AdjustedAccountingPeriod]
					, [PolicyCode]
					, [ICP]
					, [ICP_Flag]
					, [PolicyState]
					, [FinProdGroup]
					, ReserveGroup
					, TXN_PROD_DEPT_CD
					, DARWIN_TRX_ID
					, COVERAGE
					, UND_COMM_RATE
					, BUSINESSTYPECODE
					, POLICY_TRX_REASON
					, POLICY_TRX_COMMENTS
					, POLICY_TRX_PROCESSOR
					, POLICY_PRODUCT_ID 

					-- 2 new columns added on 08/12/2015
					, REINSDESIGNATIONCODE1
					, REINSDESIGNATIONCODE2
					, AORTA_TRX_ID
					, POLICY_ACCOUNT_ZIP
					, PREM_W_TRIA_ORIG
					, PREM_W_TRIA_USD

			)
			SELECT  [PolicyCoverageCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState) + '001'
				  , [RIPolicyCoverageCode] = '-9999'
				  , [PolicySectionDetailCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState)
				  , [RIPolicySectionDetailCode] = '-9999'
				  , [Time_TransactionDate] = CASE WHEN MONTH(GETDATE()) < 10
												  THEN '0'
												  ELSE ''
											 END + CONVERT(VARCHAR(2) , MONTH(GETDATE())) + '/' + CASE
																  WHEN DAY(GETDATE()) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(GETDATE())) + '/' + CONVERT(VARCHAR(4) , YEAR(GETDATE())) + ' 00:00:00'
				  , [Time_AccountingDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_booking_date))
				  , [Time_ReportingDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_booking_date))
				  , [Time_EntryDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_process_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_process_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_process_date))
				  , -- done key date field for deltas
					[Time_AccountedFromDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date))
				  , -- done key date field for deltas policy_trx_eff_date, -- good
					[Time_AccountedToDate] = CONVERT(VARCHAR(4) , YEAR(policy_earnings_end_date)) + 'M' + CASE
																  WHEN MONTH(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_earnings_end_date)) + 'D' + CASE
																  WHEN DAY(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_earnings_end_date))
				  , -- done key date field for deltas policy_trx_eff_date, -- good policy_earnings_end_date, -- good
					[Time_AccountingPeriod] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))
				  , --policy_trx_booking_date, 
					[Time_GeniusTransactionDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date))
				  , -- good policy_trx_eff_date, --good
					[Participant_MajorParticipantCode] = '-9999'
				  , [Participant_MinorParticipantCode] = '-9999'
				  , [JournalTypeCode] = '3'
				  , -- premium, 1=csh, 2=jnl, 4=clm
					[TransactionTypeCode] = UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
															   '&' , '') , 25))
				  , [RevenueCode] = 'PRM'
				  , [OrigCurrencyCode] = trx.ORIGINAL_CURRENCY_CODE
				  , [GrossRICode] = '1'
				  , -- gross 0=RI
					[PremiumFlag] = CONVERT(VARCHAR(20) , 'Y')
				  , [AccumulationSequence] = CAST('1' AS VARCHAR(5))
				  , [TransactionAmount] = CAST(ORIGINALPREMCURRENCY AS FLOAT)
				  , [TransactionAmountUSD] = CAST(premamt AS FLOAT)
				  , [ExchangeRate] = CAST(ISNULL(trx.EXCHANGERATE , 1) AS FLOAT)
				  , [AuditNumber] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '1'
				  , [CededPremiumPercentage] = 0
				  , [StatsLedgerSeq] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '1'
				  , [EarningsStart] = CASE WHEN MONTH(policy_trx_eff_date) < 10
										   THEN '0'
										   ELSE ''
									  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + '/' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + ' 00:00:00'
				  , [EarningsEnd] = CASE WHEN MONTH(policy_earnings_end_date) < 10
										 THEN '0'
										 ELSE ''
									END + CONVERT(VARCHAR(2) , MONTH(policy_earnings_end_date)) + '/' + CASE
																  WHEN DAY(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_earnings_end_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(policy_earnings_end_date)) + ' 00:00:00'
				  , [TotalEarningDays] = DATEDIFF(day , policy_trx_eff_date , policy_earnings_end_date)
				  , [Participant_ShareOfWhole] = 0
				  , [StatsHeaderSeq] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '1'
				  , [PayeeCode] = 'DRP' + policy_producer_number
				  , [ClaimsSectionCode] = '-9999'
				  , [StatsSecSeq] = '1'
				  , [StatsAmtSeq] = '2'
				  , [StatsPostingSeq] = '1'
				  , [OrigBrkrCode] = '-9999'
				  , [TransactionBranchCode] = ISNULL(brn.SunBranch , '-9999')
				  ,-- get branch code,
					[TransactionBrokerCode] = 'DRP' + policy_producer_number
				  ,-- get broker code, 
					[TransactionInsurerCode] = ISNULL(carr.companycode , '-9999')
				  , -- get carrier
					[TransactionAssuredCode] = 'DRA' + policy_account_number
				  , --get assured
					[NarrativeGroupCode] = '-9999'
				  , [TransDesc] = policy_trx_type
				  , [TransactionRef1] = policy_number
				  , [TransactionRef2] = darwin_trx_id
				  , [ClosedAmtOrig] = 0
				  , [ClosedAmtAcct] = 0
				  , [TotAllocAmtOrig] = 0
				  , [TotAllocAmtUSD] = 0
				  , [SettXDiffUSD] = 0
				  , [WriteOffOrig] = 0
				  , [WriteOffUSD] = 0
				  , [WriteOffSett] = 0
				  , [WriteOffSettCurr] = 0
				  , [SettlementDueDate] = '01/01/1900'
				  , [AllocationStatus] = '2'
				  , -- fully allocated
					[TotUnallocAmtOrig] = 0
				  , [TotUnallocAmtUSD] = 0
				  , [PreAllocationGroup] = '-9999'
				  , [LineOfBusinessCode] = edwlobcode
				  , [LineOfBusiness] = lob.lob_name
				  , [TransactionASLOB] = case when trx.aslob is null then '-9999' else trx.aslob end
				  , [Time_AdjustedAccountingPeriod] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))
				  ,   --policy_trx_booking_date, 				
					[PolicyCode] = pol.PolicyCode
				  , [ICP] = 
	-- NEW ICP Code Here
					CASE WHEN YEAR(policy_trx_booking_date) >= 2018 and CARRIER_ABBREV <> 'AWAE' then '0' ELSE 
						CASE WHEN CARRIER_ABBREV = 'AWAU'
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2008'
									   THEN '0.85'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '12/31/2007'
									   THEN '0.7'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV = 'AWNAC'
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '12/31/2006' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.85'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '12/31/2007' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV in ('AWRE', 'AWIC')
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '02/29/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '02/29/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV IN ( 'DNA' , 'CIC' , 'CSIC' , 'PRIC' , 'GAIC', 'AWSIC' )
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '10/20/2008'
									   THEN '0'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV IN ( 'DSI','AWSLIC' )
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '10/20/2008'
									   THEN '0'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2010'
									   THEN '0.63'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '01/01/2010'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV = 'AWAE' THEN '0.85'
							 ELSE '0'
						END
					END
				  , [ICP_FLAG] = CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '01/01/2008'
									  THEN 'Gross'
									  ELSE 'Net'
								 END
				  , PolicyState = ISNULL(policy_account_state,ins.DomicileState)
				  , FinProdGroup = trx.financial_product_grp
				  , RESERVEGROUP = trx.reservegroup
				  , TXN_PROD_DEPT_CD = trx.awlobcode
				  , DARWIN_TRX_ID = CAST(trx.darwin_trx_id AS INT)
				  , COVERAGE = trx.coverage
				  , UND_COMM_RATE = trx.UND_COMM_RATE
				  , BUSINESSTYPECODE = trx.BUSINESSTYPECODE
				  , POLICY_TRX_REASON = trx.POLICY_TRX_REASON
				  , POLICY_TRX_COMMENTS = trx.POLICY_TRX_COMMENTS
				  , POLICY_TRX_PROCESSOR = trx.POLICY_TRX_PROCESSOR
				  	-- New Column Mar-19-15
				 , POLICY_PRODUCT_ID  = trx.POLICY_PRODUCT_ID

				 -- 2 new columns added on 08/12/2015
				 , REINSDESIGNATIONCODE1 = trx.REINSDESIGNATIONCODE1
				 , REINSDESIGNATIONCODE2 = trx.REINSDESIGNATIONCODE2
				 , AORTA_TRX_ID = trx.AORTA_TRX_ID
				 , POLICY_ACCOUNT_ZIP = trx.POLICY_ACCOUNT_ZIP
  				 , PREM_W_TRIA_ORIG = trx.PREM_W_TRIA_ORIG 
				 , PREM_W_TRIA_USD = trx.PREM_W_TRIA_USD 

			FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
					LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_INSURER carr ON trx.policy_carrier = carr.companyname
					LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins ON 'DRA' + trx.POLICY_ACCOUNT_NUMBER = ins.CompanyCode
					LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY pol ON pol.drsubmissionID = trx.policy_subid
					LEFT OUTER JOIN SRC_DRW_DB.dbo.MAP_LOB_DRAGON lob ON trx.edwlobcode = lob.LOB_CD
					LEFT OUTER JOIN edw_staging.dbo.tmp_Branches brn ON trx.TRXBRANCHBUCODE = brn.SUNBranch
					INNER JOIN EDW_PREPROD..map_time mtap ON CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))+'D01' collate database_default = mtap.DAY_CODE
			WHERE mtap.K1PERIOD_OF_TIME >= @vdt_partition_date

	-- now comm

			INSERT  INTO EDW_Staging.dbo.MAP_DRW_TRX
					( [PolicyCoverageCode]
					, [RIPolicyCoverageCode]
					, [PolicySectionDetailCode]
					, [RIPolicySectionDetailCode]
					, [Time_TransactionDate]
					, [Time_AccountingDate]
					, [Time_ReportingDate]
					, [Time_EntryDate]
					, [Time_AccountedFromDate]
					, [Time_AccountedToDate]
					, [Time_AccountingPeriod]
					, [Time_GeniusTransactionDate]
					, [Participant_MajorParticipantCode]
					, [Participant_MinorParticipantCode]
					, [JournalTypeCode]
					, [TransactionTypeCode]
					, [RevenueCode]
					, [OrigCurrencyCode]
					, [GrossRICode]
					, [PremiumFlag]
					, [AccumulationSequence]
					, [TransactionAmount]
					, [TransactionAmountUSD]
					, [ExchangeRate]
					, [AuditNumber]
					, [CededPremiumPercentage]
					, [StatsLedgerSeq]
					, [EarningsStart]
					, [EarningsEnd]
					, [TotalEarningDays]
					, [Participant_ShareOfWhole]
					, [StatsHeaderSeq]
					, [PayeeCode]
					, [ClaimsSectionCode]
					, [StatsSecSeq]
					, [StatsAmtSeq]
					, [StatsPostingSeq]
					, [OrigBrkrCode]
					, [TransactionBranchCode]
					, [TransactionBrokerCode]
					, [TransactionInsurerCode]
					, [TransactionAssuredCode]
					, [NarrativeGroupCode]
					, [TransDesc]
					, [TransactionRef1]
					, [TransactionRef2]
					, [ClosedAmtOrig]
					, [ClosedAmtAcct]
					, [TotAllocAmtOrig]
					, [TotAllocAmtUSD]
					, [SettXDiffUSD]
					, [WriteOffOrig]
					, [WriteOffUSD]
					, [WriteOffSett]
					, [WriteOffSettCurr]
					, [SettlementDueDate]
					, [AllocationStatus]
					, [TotUnallocAmtOrig]
					, [TotUnallocAmtUSD]
					, [PreAllocationGroup]
					, [LineOfBusinessCode]
					, [LineOfBusiness]
					, [TransactionASLOB]
					, [Time_AdjustedAccountingPeriod]
					, [PolicyCode]
					, [ICP]
					, [ICP_Flag]
					, [PolicyState]
					, [FinProdGroup]
					, ReserveGroup
					, TXN_PROD_DEPT_CD
					, DARWIN_TRX_ID
					, COVERAGE
					, UND_COMM_RATE
				    , BUSINESSTYPECODE
					, POLICY_TRX_REASON
					, POLICY_TRX_COMMENTS
					, POLICY_TRX_PROCESSOR
					, POLICY_PRODUCT_ID  
					
					-- 2 new columns added on 08/12/2015
					, REINSDESIGNATIONCODE1
					, REINSDESIGNATIONCODE2
					, AORTA_TRX_ID
					, POLICY_ACCOUNT_ZIP
					, PREM_W_TRIA_ORIG
					, PREM_W_TRIA_USD
	
					)
					SELECT  [PolicyCoverageCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState) + '001'
						  , [RIPolicyCoverageCode] = '-9999'
						  , [PolicySectionDetailCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState)
						  , [RIPolicySectionDetailCode] = '-9999'
						  , [Time_TransactionDate] = CASE WHEN MONTH(GETDATE()) < 10
														  THEN '0'
														  ELSE ''
													 END + CONVERT(VARCHAR(2) , MONTH(GETDATE())) + '/' + CASE
																  WHEN DAY(GETDATE()) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(GETDATE())) + '/' + CONVERT(VARCHAR(4) , YEAR(GETDATE())) + ' 00:00:00'
						  , [Time_AccountingDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_booking_date))
						  , [Time_ReportingDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_booking_date))
						  , [Time_EntryDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_process_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_process_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_process_date))
						  , -- done key date field for deltas
							[Time_AccountedFromDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date))
						  , -- done key date field for deltas policy_trx_eff_date, -- good
							[Time_AccountedToDate] = CONVERT(VARCHAR(4) , YEAR(policy_earnings_end_date)) + 'M' + CASE
																  WHEN MONTH(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_earnings_end_date)) + 'D' + CASE
																  WHEN DAY(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_earnings_end_date))
						  , -- done key date field for deltas policy_trx_eff_date, -- good policy_earnings_end_date, -- good
							[Time_AccountingPeriod] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))
						  , --policy_trx_booking_date, 
							[Time_GeniusTransactionDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date))
						  , -- good policy_trx_eff_date, --good
							[Participant_MajorParticipantCode] = '-9999'
						  , [Participant_MinorParticipantCode] = '-9999'
						  , [JournalTypeCode] = '3'
						  , -- premium, 1=csh, 2=jnl, 4=clm
							[TransactionTypeCode] = UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25))
						  , [RevenueCode] = 'COM'
						  , [OrigCurrencyCode] = trx.ORIGINAL_CURRENCY_CODE
						  , [GrossRICode] = '1'
						  , -- gross 0=RI
							[PremiumFlag] = '-9999'
						  , [AccumulationSequence] = '2'
						  , [TransactionAmount] = CONVERT(FLOAT , ORIGINALCOMMCURRENCY) * -1
						  , [TransactionAmountUSD] = CONVERT(FLOAT , commamt) * -1
						  , [ExchangeRate] = CAST(ISNULL(trx.EXCHANGERATE , 1) AS FLOAT)
						  , [AuditNumber] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '2'
						  , [CededPremiumPercentage] = 0
						  , [StatsLedgerSeq] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '2'
						  , [EarningsStart] = CASE WHEN MONTH(policy_trx_eff_date) < 10
												   THEN '0'
												   ELSE ''
											  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + '/' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + ' 00:00:00'
						  , [EarningsEnd] = CASE WHEN MONTH(policy_earnings_end_date) < 10
												 THEN '0'
												 ELSE ''
											END + CONVERT(VARCHAR(2) , MONTH(policy_earnings_end_date)) + '/' + CASE
																  WHEN DAY(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_earnings_end_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(policy_earnings_end_date)) + ' 00:00:00'
						  , [TotalEarningDays] = DATEDIFF(day , policy_trx_eff_date , policy_earnings_end_date)
						  , [Participant_ShareOfWhole] = 0
						  , [StatsHeaderSeq] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '2'
						  , [PayeeCode] = 'DRP' + policy_producer_number
						  , [ClaimsSectionCode] = '-9999'
						  , [StatsSecSeq] = '1'
						  , [StatsAmtSeq] = '2'
						  , [StatsPostingSeq] = '1'
						  , [OrigBrkrCode] = '-9999'
						  , [TransactionBranchCode] = ISNULL(brn.SunBranch ,'-9999')
						  ,-- get branch code,
							[TransactionBrokerCode] = 'DRP' + policy_producer_number
						  ,-- get broker code, 
							[TransactionInsurerCode] = ISNULL(carr.companycode , '-9999')
						  , -- get carrier
							[TransactionAssuredCode] = 'DRA' + policy_account_number
						  , --get assured
							[NarrativeGroupCode] = '-9999'
						  , [TransDesc] = policy_trx_type
						  , [TransactionRef1] = policy_number
						  , [TransactionRef2] = darwin_trx_id
						  , [ClosedAmtOrig] = 0
						  , [ClosedAmtAcct] = 0
						  , [TotAllocAmtOrig] = 0
						  , [TotAllocAmtUSD] = 0
						  , [SettXDiffUSD] = 0
						  , [WriteOffOrig] = 0
						  , [WriteOffUSD] = 0
						  , [WriteOffSett] = 0
						  , [WriteOffSettCurr] = 0
						  , [SettlementDueDate] = '01/01/1900'
						  , [AllocationStatus] = '2'
						  , -- fully allocated
							[TotUnallocAmtOrig] = 0
						  , [TotUnallocAmtUSD] = 0
						  , [PreAllocationGroup] = '-9999'
						  , [LineOfBusinessCode] = edwlobcode
						  , [LineOfBusiness] = lob.lob_name
						  , [TransactionASLOB] = case when trx.aslob is null then '-9999' else trx.aslob end
						  , [Time_AdjustedAccountingPeriod] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))
						  ,   --policy_trx_booking_date, 				
							[PolicyCode] = pol.PolicyCode
						  , [ICP] = 
	-- NEW ICP Code Here
					CASE WHEN YEAR(policy_trx_booking_date) >= 2018 and CARRIER_ABBREV <> 'AWAE' then '0' ELSE 
						CASE WHEN CARRIER_ABBREV = 'AWAU'
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2008'
									   THEN '0.85'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '12/31/2007'
									   THEN '0.7'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV = 'AWNAC'
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '12/31/2006' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.85'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '12/31/2007' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV in ('AWRE', 'AWIC')
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '02/29/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '02/29/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV IN ( 'DNA' , 'CIC' , 'CSIC' , 'PRIC' , 'GAIC', 'AWSIC' )
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '10/20/2008'
									   THEN '0'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV IN ( 'DSI','AWSLIC' )
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '10/20/2008'
									   THEN '0'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2010'
									   THEN '0.63'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '01/01/2010'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV = 'AWAE' THEN '0.85'
							 ELSE '0'
						END
					END
						  , [ICP_FLAG] = CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '01/01/2008'
											  THEN 'Gross'
											  ELSE 'Net'
										 END
						  , PolicyState = ISNULL(policy_account_state,ins.DomicileState)
						  , FinProdGroup = trx.financial_product_grp
						  , RESERVEGROUP = trx.reservegroup
						  , TXN_PROD_DEPT_CD = trx.awlobcode
						  , DARWIN_TRX_ID = CAST(trx.darwin_trx_id AS INT)
						  , COVERAGE = trx.coverage
						  , UND_COMM_RATE = trx.UND_COMM_RATE
						  , BUSINESSTYPECODE = trx.BUSINESSTYPECODE
						  , POLICY_TRX_REASON = trx.POLICY_TRX_REASON
						  , POLICY_TRX_COMMENTS = trx.POLICY_TRX_COMMENTS
						  , POLICY_TRX_PROCESSOR = trx.POLICY_TRX_PROCESSOR

						  , POLICY_PRODUCT_ID  = trx.POLICY_PRODUCT_ID

							-- 2 new columns added on 08/12/2015
							, REINSDESIGNATIONCODE1 = trx.REINSDESIGNATIONCODE1
							, REINSDESIGNATIONCODE2 = trx.REINSDESIGNATIONCODE2
							, AORTA_TRX_ID = trx.AORTA_TRX_ID
							, POLICY_ACCOUNT_ZIP = trx.POLICY_ACCOUNT_ZIP
							, PREM_W_TRIA_ORIG = trx.PREM_W_TRIA_ORIG 
							, PREM_W_TRIA_USD = trx.PREM_W_TRIA_USD 

					FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_INSURER carr ON trx.policy_carrier = carr.companyname
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins ON 'DRA' + trx.POLICY_ACCOUNT_NUMBER = ins.CompanyCode
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY pol ON pol.drsubmissionID = trx.policy_subid
							LEFT OUTER JOIN SRC_DRW_DB.dbo.MAP_LOB_DRAGON lob ON trx.edwlobcode = lob.LOB_CD
							LEFT OUTER JOIN edw_staging.dbo.tmp_Branches brn ON trx.TRXBRANCHBUCODE = brn.SUNBranch
					INNER JOIN EDW_PREPROD..map_time mtap ON CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))+'D01' collate database_default = mtap.DAY_CODE
			WHERE mtap.K1PERIOD_OF_TIME  >= @vdt_partition_date AND trx.commamt <> '0' -- 51143


	-- now Fee

			INSERT  INTO EDW_Staging.dbo.MAP_DRW_TRX
					( [PolicyCoverageCode]
					, [RIPolicyCoverageCode]
					, [PolicySectionDetailCode]
					, [RIPolicySectionDetailCode]
					, [Time_TransactionDate]
					, [Time_AccountingDate]
					, [Time_ReportingDate]
					, [Time_EntryDate]
					, [Time_AccountedFromDate]
					, [Time_AccountedToDate]
					, [Time_AccountingPeriod]
					, [Time_GeniusTransactionDate]
					, [Participant_MajorParticipantCode]
					, [Participant_MinorParticipantCode]
					, [JournalTypeCode]
					, [TransactionTypeCode]
					, [RevenueCode]
					, [OrigCurrencyCode]
					, [GrossRICode]
					, [PremiumFlag]
					, [AccumulationSequence]
					, [TransactionAmount]
					, [TransactionAmountUSD]
					, [ExchangeRate]
					, [AuditNumber]
					, [CededPremiumPercentage]
					, [StatsLedgerSeq]
					, [EarningsStart]
					, [EarningsEnd]
					, [TotalEarningDays]
					, [Participant_ShareOfWhole]
					, [StatsHeaderSeq]
					, [PayeeCode]
					, [ClaimsSectionCode]
					, [StatsSecSeq]
					, [StatsAmtSeq]
					, [StatsPostingSeq]
					, [OrigBrkrCode]
					, [TransactionBranchCode]
					, [TransactionBrokerCode]
					, [TransactionInsurerCode]
					, [TransactionAssuredCode]
					, [NarrativeGroupCode]
					, [TransDesc]
					, [TransactionRef1]
					, [TransactionRef2]
					, [ClosedAmtOrig]
					, [ClosedAmtAcct]
					, [TotAllocAmtOrig]
					, [TotAllocAmtUSD]
					, [SettXDiffUSD]
					, [WriteOffOrig]
					, [WriteOffUSD]
					, [WriteOffSett]
					, [WriteOffSettCurr]
					, [SettlementDueDate]
					, [AllocationStatus]
					, [TotUnallocAmtOrig]
					, [TotUnallocAmtUSD]
					, [PreAllocationGroup]
					, [LineOfBusinessCode]
					, [LineOfBusiness]
					, [TransactionASLOB]
					, [Time_AdjustedAccountingPeriod]
					, [PolicyCode]
					, [ICP]
					, [ICP_Flag]
					, [PolicyState]
					, [FinProdGroup]
					, ReserveGroup
					, TXN_PROD_DEPT_CD
					, DARWIN_TRX_ID
					, COVERAGE
					, UND_COMM_RATE
				    , BUSINESSTYPECODE
					, POLICY_TRX_REASON
					, POLICY_TRX_COMMENTS
					, POLICY_TRX_PROCESSOR
					, POLICY_PRODUCT_ID 
					, REINSDESIGNATIONCODE1
					, REINSDESIGNATIONCODE2
					, AORTA_TRX_ID
					, POLICY_ACCOUNT_ZIP
					, PREM_W_TRIA_ORIG
					, PREM_W_TRIA_USD  

					)
					SELECT  [PolicyCoverageCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState) + '001'
						  , [RIPolicyCoverageCode] = '-9999'
						  , [PolicySectionDetailCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState)
						  , [RIPolicySectionDetailCode] = '-9999'
						  , [Time_TransactionDate] = CASE WHEN MONTH(GETDATE()) < 10
														  THEN '0'
														  ELSE ''
													 END + CONVERT(VARCHAR(2) , MONTH(GETDATE())) + '/' + CASE
																  WHEN DAY(GETDATE()) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(GETDATE())) + '/' + CONVERT(VARCHAR(4) , YEAR(GETDATE())) + ' 00:00:00'
						  , [Time_AccountingDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_booking_date))
						  , [Time_ReportingDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_booking_date))
						  , [Time_EntryDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_process_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_process_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_process_date))
						  , -- done key date field for deltas
							[Time_AccountedFromDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date))
						  , -- done key date field for deltas policy_trx_eff_date, -- good
							[Time_AccountedToDate] = CONVERT(VARCHAR(4) , YEAR(policy_earnings_end_date)) + 'M' + CASE
																  WHEN MONTH(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_earnings_end_date)) + 'D' + CASE
																  WHEN DAY(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_earnings_end_date))
						  , -- done key date field for deltas policy_trx_eff_date, -- good policy_earnings_end_date, -- good
							[Time_AccountingPeriod] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))
						  , --policy_trx_booking_date, 
							[Time_GeniusTransactionDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date))
						  , -- good policy_trx_eff_date, --good
							[Participant_MajorParticipantCode] = '-9999'
						  , [Participant_MinorParticipantCode] = '-9999'
						  , [JournalTypeCode] = '3'
						  , -- premium, 1=csh, 2=jnl, 4=clm
							[TransactionTypeCode] = UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25))
						  , [RevenueCode] = 'FEE'
						  , [OrigCurrencyCode] = trx.ORIGINAL_CURRENCY_CODE
						  , [GrossRICode] = '1'
						  , -- gross 0=RI
							[PremiumFlag] = '-9999'
						  , [AccumulationSequence] = '-9999'
						  , [TransactionAmount] = CONVERT(FLOAT , ISNULL(ORIGINALMISCFEECURRENCY , 0))
						  , [TransactionAmountUSD] = CONVERT(FLOAT , miscfeeamt)
						  , [ExchangeRate] = CAST(ISNULL(trx.EXCHANGERATE , 1) AS FLOAT)
						  , [AuditNumber] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '3'
						  , [CededPremiumPercentage] = 0
						  , [StatsLedgerSeq] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '3'
						  , [EarningsStart] = CASE WHEN MONTH(policy_trx_eff_date) < 10
												   THEN '0'
												   ELSE ''
											  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + '/' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + ' 00:00:00'
						  , [EarningsEnd] = CASE WHEN MONTH(policy_earnings_end_date) < 10
												 THEN '0'
												 ELSE ''
											END + CONVERT(VARCHAR(2) , MONTH(policy_earnings_end_date)) + '/' + CASE
																  WHEN DAY(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_earnings_end_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(policy_earnings_end_date)) + ' 00:00:00'
						  , [TotalEarningDays] = DATEDIFF(day , policy_trx_eff_date , policy_earnings_end_date)
						  , [Participant_ShareOfWhole] = 0
						  , [StatsHeaderSeq] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '3'
						  , [PayeeCode] = 'DRP' + policy_producer_number
						  , [ClaimsSectionCode] = '-9999'
						  , [StatsSecSeq] = '1'
						  , [StatsAmtSeq] = '2'
						  , [StatsPostingSeq] = '1'
						  , [OrigBrkrCode] = '-9999'
						  , [TransactionBranchCode] = ISNULL(brn.SunBranch , '-9999')
						  ,-- get branch code,
							[TransactionBrokerCode] = 'DRP' + policy_producer_number
						  ,-- get broker code, 
							[TransactionInsurerCode] = ISNULL(carr.companycode , '-9999')
						  , -- get carrier
							[TransactionAssuredCode] = 'DRA' + policy_account_number
						  , --get assured
							[NarrativeGroupCode] = '-9999'
						  , [TransDesc] = policy_trx_type
						  , [TransactionRef1] = policy_number
						  , [TransactionRef2] = darwin_trx_id
						  , [ClosedAmtOrig] = 0
						  , [ClosedAmtAcct] = 0
						  , [TotAllocAmtOrig] = 0
						  , [TotAllocAmtUSD] = 0
						  , [SettXDiffUSD] = 0
						  , [WriteOffOrig] = 0
						  , [WriteOffUSD] = 0
						  , [WriteOffSett] = 0
						  , [WriteOffSettCurr] = 0
						  , [SettlementDueDate] = '01/01/1900'
						  , [AllocationStatus] = '2'
						  , -- fully allocated
							[TotUnallocAmtOrig] = 0
						  , [TotUnallocAmtUSD] = 0
						  , [PreAllocationGroup] = '-9999'
						  , [LineOfBusinessCode] = edwlobcode
						  , [LineOfBusiness] = lob.lob_name
						  , [TransactionASLOB] = case when trx.aslob is null then '-9999' else trx.aslob end
						  , [Time_AdjustedAccountingPeriod] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))
						  ,   --policy_trx_booking_date, 				
							[PolicyCode] = pol.PolicyCode
						  , [ICP] = 
	-- NEW ICP Code Here
					CASE WHEN YEAR(policy_trx_booking_date) >= 2018 and CARRIER_ABBREV <> 'AWAE' then '0' ELSE 
						CASE WHEN CARRIER_ABBREV = 'AWAU'
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2008'
									   THEN '0.85'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '12/31/2007'
									   THEN '0.7'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV = 'AWNAC'
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '12/31/2006' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.85'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '12/31/2007' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV in ('AWRE', 'AWIC')
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '02/29/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '02/29/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV IN ( 'DNA' , 'CIC' , 'CSIC' , 'PRIC' , 'GAIC', 'AWSIC' )
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '10/20/2008'
									   THEN '0'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV IN ( 'DSI','AWSLIC' )
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '10/20/2008'
									   THEN '0'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2010'
									   THEN '0.63'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '01/01/2010'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV = 'AWAE' THEN '0.85'
							 ELSE '0'
						END
					END
						  , [ICP_FLAG] = CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '01/01/2008'
											  THEN 'Gross'
											  ELSE 'Net'
										 END
						  , PolicyState = ISNULL(policy_account_state,ins.DomicileState)
						  , FinProdGroup = trx.financial_product_grp
						  , RESERVEGROUP = trx.reservegroup
						  , TXN_PROD_DEPT_CD = trx.awlobcode
						  , DARWIN_TRX_ID = CAST(trx.darwin_trx_id AS INT)
						  , COVERAGE = trx.coverage
						  , UND_COMM_RATE = trx.UND_COMM_RATE
						  , BUSINESSTYPECODE = trx.BUSINESSTYPECODE
						  , POLICY_TRX_REASON = trx.POLICY_TRX_REASON
						  , POLICY_TRX_COMMENTS = trx.POLICY_TRX_COMMENTS
						  , POLICY_TRX_PROCESSOR = trx.POLICY_TRX_PROCESSOR
						  , POLICY_PRODUCT_ID  = trx.POLICY_PRODUCT_ID

						 -- 2 new columns added on 08/12/2015
						 , REINSDESIGNATIONCODE1 = trx.REINSDESIGNATIONCODE1
						 , REINSDESIGNATIONCODE2 = trx.REINSDESIGNATIONCODE2
						 , AORTA_TRX_ID = trx.AORTA_TRX_ID
						 , POLICY_ACCOUNT_ZIP = trx.POLICY_ACCOUNT_ZIP
						 , PREM_W_TRIA_ORIG = trx.PREM_W_TRIA_ORIG 
						 , PREM_W_TRIA_USD = trx.PREM_W_TRIA_USD 

					FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_INSURER carr ON trx.policy_carrier = carr.companyname
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins ON 'DRA' + trx.POLICY_ACCOUNT_NUMBER = ins.CompanyCode
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY pol ON pol.drsubmissionID = trx.policy_subid
							LEFT OUTER JOIN SRC_DRW_DB.dbo.MAP_LOB_DRAGON lob ON trx.edwlobcode = lob.LOB_CD
							LEFT OUTER JOIN edw_staging.dbo.tmp_Branches brn ON trx.TRXBRANCHBUCODE = brn.SUNBranch
					
					INNER JOIN EDW_PREPROD..map_time mtap ON CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))+'D01' collate database_default = mtap.DAY_CODE
			WHERE mtap.K1PERIOD_OF_TIME  >= @vdt_partition_date AND trx.miscfeeamt <> '0'


	-- now SURCHARGEAMT

			INSERT  INTO EDW_Staging.dbo.MAP_DRW_TRX
					( [PolicyCoverageCode]
					, [RIPolicyCoverageCode]
					, [PolicySectionDetailCode]
					, [RIPolicySectionDetailCode]
					, [Time_TransactionDate]
					, [Time_AccountingDate]
					, [Time_ReportingDate]
					, [Time_EntryDate]
					, [Time_AccountedFromDate]
					, [Time_AccountedToDate]
					, [Time_AccountingPeriod]
					, [Time_GeniusTransactionDate]
					, [Participant_MajorParticipantCode]
					, [Participant_MinorParticipantCode]
					, [JournalTypeCode]
					, [TransactionTypeCode]
					, [RevenueCode]
					, [OrigCurrencyCode]
					, [GrossRICode]
					, [PremiumFlag]
					, [AccumulationSequence]
					, [TransactionAmount]
					, [TransactionAmountUSD]
					, [ExchangeRate]
					, [AuditNumber]
					, [CededPremiumPercentage]
					, [StatsLedgerSeq]
					, [EarningsStart]
					, [EarningsEnd]
					, [TotalEarningDays]
					, [Participant_ShareOfWhole]
					, [StatsHeaderSeq]
					, [PayeeCode]
					, [ClaimsSectionCode]
					, [StatsSecSeq]
					, [StatsAmtSeq]
					, [StatsPostingSeq]
					, [OrigBrkrCode]
					, [TransactionBranchCode]
					, [TransactionBrokerCode]
					, [TransactionInsurerCode]
					, [TransactionAssuredCode]
					, [NarrativeGroupCode]
					, [TransDesc]
					, [TransactionRef1]
					, [TransactionRef2]
					, [ClosedAmtOrig]
					, [ClosedAmtAcct]
					, [TotAllocAmtOrig]
					, [TotAllocAmtUSD]
					, [SettXDiffUSD]
					, [WriteOffOrig]
					, [WriteOffUSD]
					, [WriteOffSett]
					, [WriteOffSettCurr]
					, [SettlementDueDate]
					, [AllocationStatus]
					, [TotUnallocAmtOrig]
					, [TotUnallocAmtUSD]
					, [PreAllocationGroup]
					, [LineOfBusinessCode]
					, [LineOfBusiness]
					, [TransactionASLOB]
					, [Time_AdjustedAccountingPeriod]
					, [PolicyCode]
					, [ICP]
					, [ICP_Flag]
					, [PolicyState]
					, [FinProdGroup]
					, ReserveGroup
					, TXN_PROD_DEPT_CD
					, DARWIN_TRX_ID
					, COVERAGE
					, UND_COMM_RATE
				    , BUSINESSTYPECODE
					, POLICY_TRX_REASON
					, POLICY_TRX_COMMENTS
					, POLICY_TRX_PROCESSOR
					, POLICY_PRODUCT_ID  

					, REINSDESIGNATIONCODE1
					, REINSDESIGNATIONCODE2	
					, AORTA_TRX_ID
					, POLICY_ACCOUNT_ZIP
					, PREM_W_TRIA_ORIG
					, PREM_W_TRIA_USD
	
					)
					SELECT  [PolicyCoverageCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState) + '001'
						  , [RIPolicyCoverageCode] = '-9999'
						  , [PolicySectionDetailCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState)
						  , [RIPolicySectionDetailCode] = '-9999'
						  , [Time_TransactionDate] = CASE WHEN MONTH(GETDATE()) < 10
														  THEN '0'
														  ELSE ''
													 END + CONVERT(VARCHAR(2) , MONTH(GETDATE())) + '/' + CASE
																  WHEN DAY(GETDATE()) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(GETDATE())) + '/' + CONVERT(VARCHAR(4) , YEAR(GETDATE())) + ' 00:00:00'
						  , [Time_AccountingDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_booking_date))
						  , [Time_ReportingDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_booking_date))
						  , [Time_EntryDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_process_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_process_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_process_date))
						  , -- done key date field for deltas
							[Time_AccountedFromDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date))
						  , -- done key date field for deltas policy_trx_eff_date, -- good
							[Time_AccountedToDate] = CONVERT(VARCHAR(4) , YEAR(policy_earnings_end_date)) + 'M' + CASE
																  WHEN MONTH(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_earnings_end_date)) + 'D' + CASE
																  WHEN DAY(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_earnings_end_date))
						  , -- done key date field for deltas policy_trx_eff_date, -- good policy_earnings_end_date, -- good
							[Time_AccountingPeriod] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))
						  , --policy_trx_booking_date, 
							[Time_GeniusTransactionDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date))
						  , -- good policy_trx_eff_date, --good
							[Participant_MajorParticipantCode] = '-9999'
						  , [Participant_MinorParticipantCode] = '-9999'
						  , [JournalTypeCode] = '3'
						  , -- premium, 1=csh, 2=jnl, 4=clm
							[TransactionTypeCode] = UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25))
						  , [RevenueCode] = 'SUR'
						  , [OrigCurrencyCode] = trx.ORIGINAL_CURRENCY_CODE
						  , [GrossRICode] = '1'
						  , -- gross 0=RI
							[PremiumFlag] = '-9999'
						  , [AccumulationSequence] = '-9999'
						  , [TransactionAmount] = CONVERT(FLOAT , ISNULL(ORIGINALSURCHARGECURRENCY , 0))
						  , [TransactionAmountUSD] = CONVERT(FLOAT , SURCHARGEAMT)
						  , [ExchangeRate] = CAST(ISNULL(trx.EXCHANGERATE , 1) AS FLOAT)
						  , [AuditNumber] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '4'
						  , [CededPremiumPercentage] = 0
						  , [StatsLedgerSeq] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '4'
						  , [EarningsStart] = CASE WHEN MONTH(policy_trx_eff_date) < 10
												   THEN '0'
												   ELSE ''
											  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + '/' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + ' 00:00:00'
						  , [EarningsEnd] = CASE WHEN MONTH(policy_earnings_end_date) < 10
												 THEN '0'
												 ELSE ''
											END + CONVERT(VARCHAR(2) , MONTH(policy_earnings_end_date)) + '/' + CASE
																  WHEN DAY(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_earnings_end_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(policy_earnings_end_date)) + ' 00:00:00'
						  , [TotalEarningDays] = DATEDIFF(day , policy_trx_eff_date , policy_earnings_end_date)
						  , [Participant_ShareOfWhole] = 0
						  , [StatsHeaderSeq] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '4'
						  , [PayeeCode] = 'DRP' + policy_producer_number
						  , [ClaimsSectionCode] = '-9999'
						  , [StatsSecSeq] = '1'
						  , [StatsAmtSeq] = '2'
						  , [StatsPostingSeq] = '1'
						  , [OrigBrkrCode] = '-9999'
						  , [TransactionBranchCode] = ISNULL(brn.SunBranch , '-9999')
						  ,-- get branch code,
							[TransactionBrokerCode] = 'DRP' + policy_producer_number
						  ,-- get broker code, 
							[TransactionInsurerCode] = ISNULL(carr.companycode , '-9999')
						  , -- get carrier
							[TransactionAssuredCode] = 'DRA' + policy_account_number
						  , --get assured
							[NarrativeGroupCode] = '-9999'
						  , [TransDesc] = policy_trx_type
						  , [TransactionRef1] = policy_number
						  , [TransactionRef2] = darwin_trx_id
						  , [ClosedAmtOrig] = 0
						  , [ClosedAmtAcct] = 0
						  , [TotAllocAmtOrig] = 0
						  , [TotAllocAmtUSD] = 0
						  , [SettXDiffUSD] = 0
						  , [WriteOffOrig] = 0
						  , [WriteOffUSD] = 0
						  , [WriteOffSett] = 0
						  , [WriteOffSettCurr] = 0
						  , [SettlementDueDate] = '01/01/1900'
						  , [AllocationStatus] = '2'
						  , -- fully allocated
							[TotUnallocAmtOrig] = 0
						  , [TotUnallocAmtUSD] = 0
						  , [PreAllocationGroup] = '-9999'
						  , [LineOfBusinessCode] = edwlobcode
						  , [LineOfBusiness] = lob.lob_name
						  , [TransactionASLOB] = case when trx.aslob is null then '-9999' else trx.aslob end
						  , [Time_AdjustedAccountingPeriod] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))
						  ,   --policy_trx_booking_date, 				
							[PolicyCode] = pol.PolicyCode
						  , [ICP] = 
	-- NEW ICP Code Here
					CASE WHEN YEAR(policy_trx_booking_date) >= 2018 and CARRIER_ABBREV <> 'AWAE' then '0' ELSE 
						CASE WHEN CARRIER_ABBREV = 'AWAU'
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2008'
									   THEN '0.85'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '12/31/2007'
									   THEN '0.7'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV = 'AWNAC'
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '12/31/2006' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.85'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '12/31/2007' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV in ('AWRE', 'AWIC')
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '02/29/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '02/29/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV IN ( 'DNA' , 'CIC' , 'CSIC' , 'PRIC' , 'GAIC', 'AWSIC' )
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '10/20/2008'
									   THEN '0'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV IN ( 'DSI','AWSLIC' )
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '10/20/2008'
									   THEN '0'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2010'
									   THEN '0.63'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '01/01/2010'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV = 'AWAE' THEN '0.85'
							 ELSE '0'
						END
					END
						  , [ICP_FLAG] = CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '01/01/2008'
											  THEN 'Gross'
											  ELSE 'Net'
										 END
						  , PolicyState = ISNULL(policy_account_state,ins.DomicileState)
						  , FinProdGroup = trx.financial_product_grp
						  , RESERVEGROUP = trx.reservegroup
						  , TXN_PROD_DEPT_CD = trx.awlobcode
						  , DARWIN_TRX_ID = CAST(trx.darwin_trx_id AS INT)
						  , COVERAGE = trx.coverage
						  , UND_COMM_RATE = trx.UND_COMM_RATE
						  , BUSINESSTYPECODE = trx.BUSINESSTYPECODE
						  , POLICY_TRX_REASON = trx.POLICY_TRX_REASON
						  , POLICY_TRX_COMMENTS = trx.POLICY_TRX_COMMENTS
						  , POLICY_TRX_PROCESSOR = trx.POLICY_TRX_PROCESSOR
						  , POLICY_PRODUCT_ID  = trx.POLICY_PRODUCT_ID

						  -- 2 new columns added on 08/12/2015
						 , REINSDESIGNATIONCODE1 = trx.REINSDESIGNATIONCODE1
						 , REINSDESIGNATIONCODE2 = trx.REINSDESIGNATIONCODE2
						 , AORTA_TRX_ID = trx.AORTA_TRX_ID
						 , POLICY_ACCOUNT_ZIP = trx.POLICY_ACCOUNT_ZIP
						 , PREM_W_TRIA_ORIG = trx.PREM_W_TRIA_ORIG 
						 , PREM_W_TRIA_USD = trx.PREM_W_TRIA_USD 

					FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_INSURER carr ON trx.policy_carrier = carr.companyname
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins ON 'DRA' + trx.POLICY_ACCOUNT_NUMBER = ins.CompanyCode
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY pol ON pol.drsubmissionID = trx.policy_subid
							LEFT OUTER JOIN SRC_DRW_DB.dbo.MAP_LOB_DRAGON lob ON trx.edwlobcode = lob.LOB_CD
							LEFT OUTER JOIN edw_staging.dbo.tmp_Branches brn ON trx.TRXBRANCHBUCODE = brn.SUNBranch
					INNER JOIN EDW_PREPROD..map_time mtap ON CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))+'D01' collate database_default = mtap.DAY_CODE
			WHERE mtap.K1PERIOD_OF_TIME  >= @vdt_partition_date AND  trx.SURCHARGEAMT <> '0'



	-- now tax

			INSERT  INTO EDW_Staging.dbo.MAP_DRW_TRX
					( [PolicyCoverageCode]
					, [RIPolicyCoverageCode]
					, [PolicySectionDetailCode]
					, [RIPolicySectionDetailCode]
					, [Time_TransactionDate]
					, [Time_AccountingDate]
					, [Time_ReportingDate]
					, [Time_EntryDate]
					, [Time_AccountedFromDate]
					, [Time_AccountedToDate]
					, [Time_AccountingPeriod]
					, [Time_GeniusTransactionDate]
					, [Participant_MajorParticipantCode]
					, [Participant_MinorParticipantCode]
					, [JournalTypeCode]
					, [TransactionTypeCode]
					, [RevenueCode]
					, [OrigCurrencyCode]
					, [GrossRICode]
					, [PremiumFlag]
					, [AccumulationSequence]
					, [TransactionAmount]
					, [TransactionAmountUSD]
					, [ExchangeRate]
					, [AuditNumber]
					, [CededPremiumPercentage]
					, [StatsLedgerSeq]
					, [EarningsStart]
					, [EarningsEnd]
					, [TotalEarningDays]
					, [Participant_ShareOfWhole]
					, [StatsHeaderSeq]
					, [PayeeCode]
					, [ClaimsSectionCode]
					, [StatsSecSeq]
					, [StatsAmtSeq]
					, [StatsPostingSeq]
					, [OrigBrkrCode]
					, [TransactionBranchCode]
					, [TransactionBrokerCode]
					, [TransactionInsurerCode]
					, [TransactionAssuredCode]
					, [NarrativeGroupCode]
					, [TransDesc]
					, [TransactionRef1]
					, [TransactionRef2]
					, [ClosedAmtOrig]
					, [ClosedAmtAcct]
					, [TotAllocAmtOrig]
					, [TotAllocAmtUSD]
					, [SettXDiffUSD]
					, [WriteOffOrig]
					, [WriteOffUSD]
					, [WriteOffSett]
					, [WriteOffSettCurr]
					, [SettlementDueDate]
					, [AllocationStatus]
					, [TotUnallocAmtOrig]
					, [TotUnallocAmtUSD]
					, [PreAllocationGroup]
					, [LineOfBusinessCode]
					, [LineOfBusiness]
					, [TransactionASLOB]
					, [Time_AdjustedAccountingPeriod]
					, [PolicyCode]
					, [ICP]
					, [ICP_Flag]
					, [PolicyState]
					, [FinProdGroup]
					, ReserveGroup
					, TXN_PROD_DEPT_CD
					, DARWIN_TRX_ID
					, COVERAGE
					, UND_COMM_RATE
				    , BUSINESSTYPECODE
					, POLICY_TRX_REASON
					, POLICY_TRX_COMMENTS
					, POLICY_TRX_PROCESSOR
					, POLICY_PRODUCT_ID  

					-- 2 new columns added on 08/12/2015
					, REINSDESIGNATIONCODE1 
					, REINSDESIGNATIONCODE2 
					, AORTA_TRX_ID
					, POLICY_ACCOUNT_ZIP
					, PREM_W_TRIA_ORIG
					, PREM_W_TRIA_USD

					)
					SELECT  [PolicyCoverageCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState) + '001'
						  , [RIPolicyCoverageCode] = '-9999'
						  , [PolicySectionDetailCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState)
						  , [RIPolicySectionDetailCode] = '-9999'
						  , [Time_TransactionDate] = CASE WHEN MONTH(GETDATE()) < 10
														  THEN '0'
														  ELSE ''
													 END + CONVERT(VARCHAR(2) , MONTH(GETDATE())) + '/' + CASE
																  WHEN DAY(GETDATE()) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(GETDATE())) + '/' + CONVERT(VARCHAR(4) , YEAR(GETDATE())) + ' 00:00:00'
						  , [Time_AccountingDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_booking_date))
						  , [Time_ReportingDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_booking_date))
						  , [Time_EntryDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_process_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_process_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_process_date))
						  , -- done key date field for deltas
							[Time_AccountedFromDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date))
						  , -- done key date field for deltas policy_trx_eff_date, -- good
							[Time_AccountedToDate] = CONVERT(VARCHAR(4) , YEAR(policy_earnings_end_date)) + 'M' + CASE
																  WHEN MONTH(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_earnings_end_date)) + 'D' + CASE
																  WHEN DAY(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_earnings_end_date))
						  , -- done key date field for deltas policy_trx_eff_date, -- good policy_earnings_end_date, -- good
							[Time_AccountingPeriod] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))
						  , --policy_trx_booking_date, 
							[Time_GeniusTransactionDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date))
						  , -- good policy_trx_eff_date, --good
							[Participant_MajorParticipantCode] = '-9999'
						  , [Participant_MinorParticipantCode] = '-9999'
						  , [JournalTypeCode] = '3'
						  , -- premium, 1=csh, 2=jnl, 4=clm
							[TransactionTypeCode] = UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25))
						  , [RevenueCode] = 'TAX'
						  , [OrigCurrencyCode] = trx.ORIGINAL_CURRENCY_CODE
						  , [GrossRICode] = '1'
						  , -- gross 0=RI
							[PremiumFlag] = '-9999'
						  , [AccumulationSequence] = '-9999'
						  , [TransactionAmount] = CAST(ISNULL(ORIGINALTAXCURRENCY , 0) AS FLOAT)
						  , [TransactionAmountUSD] = CONVERT(FLOAT , taxamt)
						  , [ExchangeRate] = CAST(ISNULL(trx.EXCHANGERATE , 1) AS FLOAT)
						  , [AuditNumber] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '5'
						  , [CededPremiumPercentage] = 0
						  , [StatsLedgerSeq] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '5'
						  , [EarningsStart] = CASE WHEN MONTH(policy_trx_eff_date) < 10
												   THEN '0'
												   ELSE ''
											  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + '/' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + ' 00:00:00'
						  , [EarningsEnd] = CASE WHEN MONTH(policy_earnings_end_date) < 10
												 THEN '0'
												 ELSE ''
											END + CONVERT(VARCHAR(2) , MONTH(policy_earnings_end_date)) + '/' + CASE
																  WHEN DAY(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_earnings_end_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(policy_earnings_end_date)) + ' 00:00:00'
						  , [TotalEarningDays] = DATEDIFF(day , policy_trx_eff_date , policy_earnings_end_date)
						  , [Participant_ShareOfWhole] = 0
						  , [StatsHeaderSeq] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '5'
						  , [PayeeCode] = 'DRP' + policy_producer_number
						  , [ClaimsSectionCode] = '-9999'
						  , [StatsSecSeq] = '1'
						  , [StatsAmtSeq] = '2'
						  , [StatsPostingSeq] = '1'
						  , [OrigBrkrCode] = '-9999'
						  , [TransactionBranchCode] = ISNULL(brn.SunBranch , '-9999')
						  ,-- get branch code,
							[TransactionBrokerCode] = 'DRP' + policy_producer_number
						  ,-- get broker code, 
							[TransactionInsurerCode] = ISNULL(carr.companycode , '-9999')
						  , -- get carrier
							[TransactionAssuredCode] = 'DRA' + policy_account_number
						  , --get assured
							[NarrativeGroupCode] = '-9999'
						  , [TransDesc] = policy_trx_type
						  , [TransactionRef1] = policy_number
						  , [TransactionRef2] = darwin_trx_id
						  , [ClosedAmtOrig] = 0
						  , [ClosedAmtAcct] = 0
						  , [TotAllocAmtOrig] = 0
						  , [TotAllocAmtUSD] = 0
						  , [SettXDiffUSD] = 0
						  , [WriteOffOrig] = 0
						  , [WriteOffUSD] = 0
						  , [WriteOffSett] = 0
						  , [WriteOffSettCurr] = 0
						  , [SettlementDueDate] = '01/01/1900'
						  , [AllocationStatus] = '2'
						  , -- fully allocated
							[TotUnallocAmtOrig] = 0
						  , [TotUnallocAmtUSD] = 0
						  , [PreAllocationGroup] = '-9999'
						  , [LineOfBusinessCode] = edwlobcode
						  , [LineOfBusiness] = lob.lob_name
						  , [TransactionASLOB] = case when trx.aslob is null then '-9999' else trx.aslob end
						  , [Time_AdjustedAccountingPeriod] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))
						  ,   --policy_trx_booking_date, 				
							PolicyCode = pol.policycode
						  , [ICP] = 
	-- NEW ICP Code Here
					CASE WHEN YEAR(policy_trx_booking_date) >= 2018 and CARRIER_ABBREV <> 'AWAE' then '0' ELSE 
						CASE WHEN CARRIER_ABBREV = 'AWAU'
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2008'
									   THEN '0.85'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '12/31/2007'
									   THEN '0.7'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV = 'AWNAC'
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '12/31/2006' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.85'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '12/31/2007' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV in ('AWRE', 'AWIC')
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '02/29/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '02/29/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV IN ( 'DNA' , 'CIC' , 'CSIC' , 'PRIC' , 'GAIC', 'AWSIC' )
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '10/20/2008'
									   THEN '0'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV IN ( 'DSI','AWSLIC' )
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '10/20/2008'
									   THEN '0'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2010'
									   THEN '0.63'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '01/01/2010'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV = 'AWAE' THEN '0.85'
							 ELSE '0'
						END
					END
						  , [ICP_FLAG] = CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '01/01/2008'
											  THEN 'Gross'
											  ELSE 'Net'
										 END
						  , PolicyState = ISNULL(policy_account_state,ins.DomicileState)
						  , FinProdGroup = trx.financial_product_grp
						  , RESERVEGROUP = trx.reservegroup
						  , TXN_PROD_DEPT_CD = trx.awlobcode
						  , DARWIN_TRX_ID = CAST(trx.darwin_trx_id AS INT)
						  , COVERAGE = trx.coverage
						  , UND_COMM_RATE = trx.UND_COMM_RATE
						  , BUSINESSTYPECODE = trx.BUSINESSTYPECODE
						  , POLICY_TRX_REASON = trx.POLICY_TRX_REASON
						  , POLICY_TRX_COMMENTS = trx.POLICY_TRX_COMMENTS
						  , POLICY_TRX_PROCESSOR = trx.POLICY_TRX_PROCESSOR

						  , POLICY_PRODUCT_ID  = trx.POLICY_PRODUCT_ID

						 -- 2 new columns added on 08/12/2015
						 , REINSDESIGNATIONCODE1 = trx.REINSDESIGNATIONCODE1
						 , REINSDESIGNATIONCODE2 = trx.REINSDESIGNATIONCODE2
						 , AORTA_TRX_ID	= trx.AORTA_TRX_ID
						 , POLICY_ACCOUNT_ZIP = trx.POLICY_ACCOUNT_ZIP
						 , PREM_W_TRIA_ORIG = trx.PREM_W_TRIA_ORIG 
						 , PREM_W_TRIA_USD = trx.PREM_W_TRIA_USD 

					FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_INSURER carr ON trx.policy_carrier = carr.companyname
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins ON 'DRA' + trx.POLICY_ACCOUNT_NUMBER = ins.CompanyCode
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY pol ON pol.drsubmissionID = trx.policy_subid
							LEFT OUTER JOIN SRC_DRW_DB.dbo.MAP_LOB_DRAGON lob ON trx.edwlobcode = lob.LOB_CD
							LEFT OUTER JOIN edw_staging.dbo.tmp_Branches brn ON trx.TRXBRANCHBUCODE = brn.SUNBranch
							INNER JOIN EDW_PREPROD..map_time mtap ON CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))+'D01' collate database_default = mtap.DAY_CODE
			WHERE mtap.K1PERIOD_OF_TIME  >= @vdt_partition_date AND trx.taxamt <> '0' 


	-- now PATIENTCOMPAMT

			INSERT  INTO EDW_Staging.dbo.MAP_DRW_TRX
					( [PolicyCoverageCode]
					, [RIPolicyCoverageCode]
					, [PolicySectionDetailCode]
					, [RIPolicySectionDetailCode]
					, [Time_TransactionDate]
					, [Time_AccountingDate]
					, [Time_ReportingDate]
					, [Time_EntryDate]
					, [Time_AccountedFromDate]
					, [Time_AccountedToDate]
					, [Time_AccountingPeriod]
					, [Time_GeniusTransactionDate]
					, [Participant_MajorParticipantCode]
					, [Participant_MinorParticipantCode]
					, [JournalTypeCode]
					, [TransactionTypeCode]
					, [RevenueCode]
					, [OrigCurrencyCode]
					, [GrossRICode]
					, [PremiumFlag]
					, [AccumulationSequence]
					, [TransactionAmount]
					, [TransactionAmountUSD]
					, [ExchangeRate]
					, [AuditNumber]
					, [CededPremiumPercentage]
					, [StatsLedgerSeq]
					, [EarningsStart]
					, [EarningsEnd]
					, [TotalEarningDays]
					, [Participant_ShareOfWhole]
					, [StatsHeaderSeq]
					, [PayeeCode]
					, [ClaimsSectionCode]
					, [StatsSecSeq]
					, [StatsAmtSeq]
					, [StatsPostingSeq]
					, [OrigBrkrCode]
					, [TransactionBranchCode]
					, [TransactionBrokerCode]
					, [TransactionInsurerCode]
					, [TransactionAssuredCode]
					, [NarrativeGroupCode]
					, [TransDesc]
					, [TransactionRef1]
					, [TransactionRef2]
					, [ClosedAmtOrig]
					, [ClosedAmtAcct]
					, [TotAllocAmtOrig]
					, [TotAllocAmtUSD]
					, [SettXDiffUSD]
					, [WriteOffOrig]
					, [WriteOffUSD]
					, [WriteOffSett]
					, [WriteOffSettCurr]
					, [SettlementDueDate]
					, [AllocationStatus]
					, [TotUnallocAmtOrig]
					, [TotUnallocAmtUSD]
					, [PreAllocationGroup]
					, [LineOfBusinessCode]
					, [LineOfBusiness]
					, [TransactionASLOB]
					, [Time_AdjustedAccountingPeriod]
					, [PolicyCode]
					, [ICP]
					, [ICP_Flag]
					, [PolicyState]
					, [FinProdGroup]
					, ReserveGroup
					, TXN_PROD_DEPT_CD
					, DARWIN_TRX_ID
					, COVERAGE
					, UND_COMM_RATE
				    , BUSINESSTYPECODE
					, POLICY_TRX_REASON
					, POLICY_TRX_COMMENTS
					, POLICY_TRX_PROCESSOR
					, POLICY_PRODUCT_ID
					, REINSDESIGNATIONCODE1 
					, REINSDESIGNATIONCODE2
					, AORTA_TRX_ID
					, POLICY_ACCOUNT_ZIP
					, PREM_W_TRIA_ORIG
					, PREM_W_TRIA_USD

					)
					SELECT  [PolicyCoverageCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState) + '001'
						  , [RIPolicyCoverageCode] = '-9999'
						  , [PolicySectionDetailCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState)
						  , [RIPolicySectionDetailCode] = '-9999'
						  , [Time_TransactionDate] = CASE WHEN MONTH(GETDATE()) < 10
														  THEN '0'
														  ELSE ''
													 END + CONVERT(VARCHAR(2) , MONTH(GETDATE())) + '/' + CASE
																  WHEN DAY(GETDATE()) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(GETDATE())) + '/' + CONVERT(VARCHAR(4) , YEAR(GETDATE())) + ' 00:00:00'
						  , [Time_AccountingDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_booking_date))
						  , [Time_ReportingDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_booking_date))
						  , [Time_EntryDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_process_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_process_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_process_date))
						  , -- done key date field for deltas
							[Time_AccountedFromDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date))
						  , -- done key date field for deltas policy_trx_eff_date, -- good
							[Time_AccountedToDate] = CONVERT(VARCHAR(4) , YEAR(policy_earnings_end_date)) + 'M' + CASE
																  WHEN MONTH(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_earnings_end_date)) + 'D' + CASE
																  WHEN DAY(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_earnings_end_date))
						  , -- done key date field for deltas policy_trx_eff_date, -- good policy_earnings_end_date, -- good
							[Time_AccountingPeriod] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))
						  , --policy_trx_booking_date, 
							[Time_GeniusTransactionDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date))
						  , -- good policy_trx_eff_date, --good
							[Participant_MajorParticipantCode] = '-9999'
						  , [Participant_MinorParticipantCode] = '-9999'
						  , [JournalTypeCode] = '3'
						  , -- premium, 1=csh, 2=jnl, 4=clm
							[TransactionTypeCode] = UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25))
						  , [RevenueCode] = 'MCFEE'
						  , [OrigCurrencyCode] = trx.ORIGINAL_CURRENCY_CODE
						  , [GrossRICode] = '1'
						  , -- gross 0=RI
							[PremiumFlag] = '-9999'
						  , [AccumulationSequence] = '-9999'
						  , [TransactionAmount] = CAST(ISNULL(PATIENTCOMPAMT , 0) AS FLOAT)
						  , [TransactionAmountUSD] = CONVERT(FLOAT , PATIENTCOMPAMT)
						  , [ExchangeRate] = CAST(ISNULL(trx.EXCHANGERATE , 1) AS FLOAT)
						  , [AuditNumber] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '6'
						  , [CededPremiumPercentage] = 0
						  , [StatsLedgerSeq] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '6'
						  , [EarningsStart] = CASE WHEN MONTH(policy_trx_eff_date) < 10
												   THEN '0'
												   ELSE ''
											  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + '/' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + ' 00:00:00'
						  , [EarningsEnd] = CASE WHEN MONTH(policy_earnings_end_date) < 10
												 THEN '0'
												 ELSE ''
											END + CONVERT(VARCHAR(2) , MONTH(policy_earnings_end_date)) + '/' + CASE
																  WHEN DAY(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_earnings_end_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(policy_earnings_end_date)) + ' 00:00:00'
						  , [TotalEarningDays] = DATEDIFF(day , policy_trx_eff_date , policy_earnings_end_date)
						  , [Participant_ShareOfWhole] = 0
						  , [StatsHeaderSeq] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '6'
						  , [PayeeCode] = 'DRP' + policy_producer_number
						  , [ClaimsSectionCode] = '-9999'
						  , [StatsSecSeq] = '1'
						  , [StatsAmtSeq] = '2'
						  , [StatsPostingSeq] = '1'
						  , [OrigBrkrCode] = '-9999'
						  , [TransactionBranchCode] = ISNULL(brn.SunBranch , '-9999')
						  ,-- get branch code,
							[TransactionBrokerCode] = 'DRP' + policy_producer_number
						  ,-- get broker code, 
							[TransactionInsurerCode] = ISNULL(carr.companycode , '-9999')
						  , -- get carrier
							[TransactionAssuredCode] = 'DRA' + policy_account_number
						  , --get assured
							[NarrativeGroupCode] = '-9999'
						  , [TransDesc] = policy_trx_type
						  , [TransactionRef1] = policy_number
						  , [TransactionRef2] = darwin_trx_id
						  , [ClosedAmtOrig] = 0
						  , [ClosedAmtAcct] = 0
						  , [TotAllocAmtOrig] = 0
						  , [TotAllocAmtUSD] = 0
						  , [SettXDiffUSD] = 0
						  , [WriteOffOrig] = 0
						  , [WriteOffUSD] = 0
						  , [WriteOffSett] = 0
						  , [WriteOffSettCurr] = 0
						  , [SettlementDueDate] = '01/01/1900'
						  , [AllocationStatus] = '2'
						  , -- fully allocated
							[TotUnallocAmtOrig] = 0
						  , [TotUnallocAmtUSD] = 0
						  , [PreAllocationGroup] = '-9999'
						  , [LineOfBusinessCode] = edwlobcode
						  , [LineOfBusiness] = lob.lob_name
						  , [TransactionASLOB] = case when trx.aslob is null then '-9999' else trx.aslob end
						  , [Time_AdjustedAccountingPeriod] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))
						  ,   --policy_trx_booking_date, 				
							PolicyCode = pol.policycode
						  , [ICP] = 
	-- NEW ICP Code Here
					CASE WHEN YEAR(policy_trx_booking_date) >= 2018 and CARRIER_ABBREV <> 'AWAE' then '0' ELSE 
						CASE WHEN CARRIER_ABBREV = 'AWAU'
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2008'
									   THEN '0.85'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '12/31/2007'
									   THEN '0.7'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV = 'AWNAC'
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '12/31/2006' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.85'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '12/31/2007' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV in ('AWRE', 'AWIC')
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '02/29/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '02/29/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV IN ( 'DNA' , 'CIC' , 'CSIC' , 'PRIC' , 'GAIC', 'AWSIC' )
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '10/20/2008'
									   THEN '0'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV IN ( 'DSI','AWSLIC' )
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '10/20/2008'
									   THEN '0'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2010'
									   THEN '0.63'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '01/01/2010'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV = 'AWAE' THEN '0.85'
							 ELSE '0'
						END
					END
						  , [ICP_FLAG] = CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '01/01/2008'
											  THEN 'Gross'
											  ELSE 'Net'
										 END
						  , PolicyState = ISNULL(policy_account_state,ins.DomicileState)
						  , FinProdGroup = trx.financial_product_grp
						  , RESERVEGROUP = trx.reservegroup
						  , TXN_PROD_DEPT_CD = trx.awlobcode
						  , DARWIN_TRX_ID = CAST(trx.darwin_trx_id AS INT)
						  , COVERAGE = trx.coverage
						  , UND_COMM_RATE = trx.UND_COMM_RATE
						  , BUSINESSTYPECODE = trx.BUSINESSTYPECODE
						  , POLICY_TRX_REASON = trx.POLICY_TRX_REASON
						  , POLICY_TRX_COMMENTS = trx.POLICY_TRX_COMMENTS
						  , POLICY_TRX_PROCESSOR = trx.POLICY_TRX_PROCESSOR

						  , POLICY_PRODUCT_ID  = trx.POLICY_PRODUCT_ID
						 , REINSDESIGNATIONCODE1 = trx.REINSDESIGNATIONCODE1
						 , REINSDESIGNATIONCODE2 = trx.REINSDESIGNATIONCODE2
						 , AORTA_TRX_ID = trx.AORTA_TRX_ID
						 , POLICY_ACCOUNT_ZIP = trx.POLICY_ACCOUNT_ZIP
						 , PREM_W_TRIA_ORIG = trx.PREM_W_TRIA_ORIG 
						 , PREM_W_TRIA_USD = trx.PREM_W_TRIA_USD 
						
					FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_INSURER carr ON trx.policy_carrier = carr.companyname
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins ON 'DRA' + trx.POLICY_ACCOUNT_NUMBER = ins.CompanyCode
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY pol ON pol.drsubmissionID = trx.policy_subid
							LEFT OUTER JOIN SRC_DRW_DB.dbo.MAP_LOB_DRAGON lob ON trx.edwlobcode = lob.LOB_CD
							LEFT OUTER JOIN edw_staging.dbo.tmp_Branches brn ON trx.TRXBRANCHBUCODE = brn.SUNBranch
							INNER JOIN EDW_PREPROD..map_time mtap ON CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))+'D01' collate database_default = mtap.DAY_CODE
			WHERE mtap.K1PERIOD_OF_TIME  >= @vdt_partition_date AND trx.PATIENTCOMPAMT <> '0' 

	-- now HANDLINGFEEAMT

			INSERT  INTO EDW_Staging.dbo.MAP_DRW_TRX
					( [PolicyCoverageCode]
					, [RIPolicyCoverageCode]
					, [PolicySectionDetailCode]
					, [RIPolicySectionDetailCode]
					, [Time_TransactionDate]
					, [Time_AccountingDate]
					, [Time_ReportingDate]
					, [Time_EntryDate]
					, [Time_AccountedFromDate]
					, [Time_AccountedToDate]
					, [Time_AccountingPeriod]
					, [Time_GeniusTransactionDate]
					, [Participant_MajorParticipantCode]
					, [Participant_MinorParticipantCode]
					, [JournalTypeCode]
					, [TransactionTypeCode]
					, [RevenueCode]
					, [OrigCurrencyCode]
					, [GrossRICode]
					, [PremiumFlag]
					, [AccumulationSequence]
					, [TransactionAmount]
					, [TransactionAmountUSD]
					, [ExchangeRate]
					, [AuditNumber]
					, [CededPremiumPercentage]
					, [StatsLedgerSeq]
					, [EarningsStart]
					, [EarningsEnd]
					, [TotalEarningDays]
					, [Participant_ShareOfWhole]
					, [StatsHeaderSeq]
					, [PayeeCode]
					, [ClaimsSectionCode]
					, [StatsSecSeq]
					, [StatsAmtSeq]
					, [StatsPostingSeq]
					, [OrigBrkrCode]
					, [TransactionBranchCode]
					, [TransactionBrokerCode]
					, [TransactionInsurerCode]
					, [TransactionAssuredCode]
					, [NarrativeGroupCode]
					, [TransDesc]
					, [TransactionRef1]
					, [TransactionRef2]
					, [ClosedAmtOrig]
					, [ClosedAmtAcct]
					, [TotAllocAmtOrig]
					, [TotAllocAmtUSD]
					, [SettXDiffUSD]
					, [WriteOffOrig]
					, [WriteOffUSD]
					, [WriteOffSett]
					, [WriteOffSettCurr]
					, [SettlementDueDate]
					, [AllocationStatus]
					, [TotUnallocAmtOrig]
					, [TotUnallocAmtUSD]
					, [PreAllocationGroup]
					, [LineOfBusinessCode]
					, [LineOfBusiness]
					, [TransactionASLOB]
					, [Time_AdjustedAccountingPeriod]
					, [PolicyCode]
					, [ICP]
					, [ICP_Flag]
					, [PolicyState]
					, [FinProdGroup]
					, ReserveGroup
					, TXN_PROD_DEPT_CD
					, DARWIN_TRX_ID
					, COVERAGE
					, UND_COMM_RATE
				    , BUSINESSTYPECODE
					, POLICY_TRX_REASON
					, POLICY_TRX_COMMENTS
					, POLICY_TRX_PROCESSOR
					, POLICY_PRODUCT_ID  
					, REINSDESIGNATIONCODE1 
					, REINSDESIGNATIONCODE2 
					, AORTA_TRX_ID	
					, POLICY_ACCOUNT_ZIP
					, PREM_W_TRIA_ORIG
					, PREM_W_TRIA_USD

					)
					SELECT  [PolicyCoverageCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState) + '001'
						  , [RIPolicyCoverageCode] = '-9999'
						  , [PolicySectionDetailCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState)
						  , [RIPolicySectionDetailCode] = '-9999'
						  , [Time_TransactionDate] = CASE WHEN MONTH(GETDATE()) < 10
														  THEN '0'
														  ELSE ''
													 END + CONVERT(VARCHAR(2) , MONTH(GETDATE())) + '/' + CASE
																  WHEN DAY(GETDATE()) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(GETDATE())) + '/' + CONVERT(VARCHAR(4) , YEAR(GETDATE())) + ' 00:00:00'
						  , [Time_AccountingDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_booking_date))
						  , [Time_ReportingDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_booking_date))
						  , [Time_EntryDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_process_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_process_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_process_date))
						  , -- done key date field for deltas
							[Time_AccountedFromDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date))
						  , -- done key date field for deltas policy_trx_eff_date, -- good
							[Time_AccountedToDate] = CONVERT(VARCHAR(4) , YEAR(policy_earnings_end_date)) + 'M' + CASE
																  WHEN MONTH(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_earnings_end_date)) + 'D' + CASE
																  WHEN DAY(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_earnings_end_date))
						  , -- done key date field for deltas policy_trx_eff_date, -- good policy_earnings_end_date, -- good
							[Time_AccountingPeriod] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))
						  , --policy_trx_booking_date, 
							[Time_GeniusTransactionDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + 'D' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date))
						  , -- good policy_trx_eff_date, --good
							[Participant_MajorParticipantCode] = '-9999'
						  , [Participant_MinorParticipantCode] = '-9999'
						  , [JournalTypeCode] = '3'
						  , -- premium, 1=csh, 2=jnl, 4=clm
							[TransactionTypeCode] = UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25))
						  , [RevenueCode] = 'HNDFEE'
						  , [OrigCurrencyCode] = trx.ORIGINAL_CURRENCY_CODE
						  , [GrossRICode] = '1'
						  , -- gross 0=RI
							[PremiumFlag] = '-9999'
						  , [AccumulationSequence] = '-9999'
						  , [TransactionAmount] = CAST(ISNULL(HANDLINGFEEAMT , 0) AS FLOAT)
						  , [TransactionAmountUSD] = CONVERT(FLOAT , HANDLINGFEEAMT)
						  , [ExchangeRate] = CAST(ISNULL(trx.EXCHANGERATE , 1) AS FLOAT)
						  , [AuditNumber] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '7'
						  , [CededPremiumPercentage] = 0
						  , [StatsLedgerSeq] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '7'
						  , [EarningsStart] = CASE WHEN MONTH(policy_trx_eff_date) < 10
												   THEN '0'
												   ELSE ''
											  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + '/' + CASE
																  WHEN DAY(policy_trx_eff_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + ' 00:00:00'
						  , [EarningsEnd] = CASE WHEN MONTH(policy_earnings_end_date) < 10
												 THEN '0'
												 ELSE ''
											END + CONVERT(VARCHAR(2) , MONTH(policy_earnings_end_date)) + '/' + CASE
																  WHEN DAY(policy_earnings_end_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(policy_earnings_end_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(policy_earnings_end_date)) + ' 00:00:00'
						  , [TotalEarningDays] = DATEDIFF(day , policy_trx_eff_date , policy_earnings_end_date)
						  , [Participant_ShareOfWhole] = 0
						  , [StatsHeaderSeq] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + '7'
						  , [PayeeCode] = 'DRP' + policy_producer_number
						  , [ClaimsSectionCode] = '-9999'
						  , [StatsSecSeq] = '1'
						  , [StatsAmtSeq] = '2'
						  , [StatsPostingSeq] = '1'
						  , [OrigBrkrCode] = '-9999'
						  , [TransactionBranchCode] = ISNULL(brn.SunBranch , '-9999')
						  ,-- get branch code,
							[TransactionBrokerCode] = 'DRP' + policy_producer_number
						  ,-- get broker code, 
							[TransactionInsurerCode] = ISNULL(carr.companycode , '-9999')
						  , -- get carrier
							[TransactionAssuredCode] = 'DRA' + policy_account_number
						  , --get assured
							[NarrativeGroupCode] = '-9999'
						  , [TransDesc] = policy_trx_type
						  , [TransactionRef1] = policy_number
						  , [TransactionRef2] = darwin_trx_id
						  , [ClosedAmtOrig] = 0
						  , [ClosedAmtAcct] = 0
						  , [TotAllocAmtOrig] = 0
						  , [TotAllocAmtUSD] = 0
						  , [SettXDiffUSD] = 0
						  , [WriteOffOrig] = 0
						  , [WriteOffUSD] = 0
						  , [WriteOffSett] = 0
						  , [WriteOffSettCurr] = 0
						  , [SettlementDueDate] = '01/01/1900'
						  , [AllocationStatus] = '2'
						  , -- fully allocated
							[TotUnallocAmtOrig] = 0
						  , [TotUnallocAmtUSD] = 0
						  , [PreAllocationGroup] = '-9999'
						  , [LineOfBusinessCode] = edwlobcode
						  , [LineOfBusiness] = lob.lob_name
						  , [TransactionASLOB] = case when trx.aslob is null then '-9999' else trx.aslob end
						  , [Time_AdjustedAccountingPeriod] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))
						  ,   --policy_trx_booking_date, 				
							PolicyCode = pol.policycode
						  , [ICP] = 
	-- NEW ICP Code Here
					CASE WHEN YEAR(policy_trx_booking_date) >= 2018 and CARRIER_ABBREV <> 'AWAE' then '0' ELSE 
						CASE WHEN CARRIER_ABBREV = 'AWAU'
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2008'
									   THEN '0.85'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '12/31/2007'
									   THEN '0.7'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV = 'AWNAC'
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '12/31/2006' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.85'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '12/31/2007' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV in ('AWRE', 'AWIC')
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '02/29/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '02/29/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV IN ( 'DNA' , 'CIC' , 'CSIC' , 'PRIC' , 'GAIC', 'AWSIC' )
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '10/20/2008'
									   THEN '0'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV IN ( 'DSI','AWSLIC' )
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '10/20/2008'
									   THEN '0'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2010'
									   THEN '0.63'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '01/01/2010'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV = 'AWAE' THEN '0.85'
							 ELSE '0'
						END
					END
						  , [ICP_FLAG] = CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '01/01/2008'
											  THEN 'Gross'
											  ELSE 'Net'
										 END
						  , PolicyState = ISNULL(policy_account_state,ins.DomicileState)
						  , FinProdGroup = trx.financial_product_grp
						  , RESERVEGROUP = trx.reservegroup
						  , TXN_PROD_DEPT_CD = trx.awlobcode
						  , DARWIN_TRX_ID = CAST(trx.darwin_trx_id AS INT)
						  , COVERAGE = trx.coverage
						  , UND_COMM_RATE = trx.UND_COMM_RATE
						  , BUSINESSTYPECODE = trx.BUSINESSTYPECODE
						  , POLICY_TRX_REASON = trx.POLICY_TRX_REASON
						  , POLICY_TRX_COMMENTS = trx.POLICY_TRX_COMMENTS
						  , POLICY_TRX_PROCESSOR = trx.POLICY_TRX_PROCESSOR

						  , POLICY_PRODUCT_ID  = trx.POLICY_PRODUCT_ID
						 , REINSDESIGNATIONCODE1 = trx.REINSDESIGNATIONCODE1
						 , REINSDESIGNATIONCODE2 = trx.REINSDESIGNATIONCODE2
						 , AORTA_TRX_ID = trx.AORTA_TRX_ID
						 , POLICY_ACCOUNT_ZIP = trx.POLICY_ACCOUNT_ZIP
						 , PREM_W_TRIA_ORIG = trx.PREM_W_TRIA_ORIG 
						 , PREM_W_TRIA_USD = trx.PREM_W_TRIA_USD 

					FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_INSURER carr ON trx.policy_carrier = carr.companyname
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins ON 'DRA' + trx.POLICY_ACCOUNT_NUMBER = ins.CompanyCode
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY pol ON pol.drsubmissionID = trx.policy_subid
							LEFT OUTER JOIN SRC_DRW_DB.dbo.MAP_LOB_DRAGON lob ON trx.edwlobcode = lob.LOB_CD
							LEFT OUTER JOIN edw_staging.dbo.tmp_Branches brn ON trx.TRXBRANCHBUCODE = brn.SUNBranch
							INNER JOIN EDW_PREPROD..map_time mtap ON CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))+'D01' collate database_default = mtap.DAY_CODE
			WHERE mtap.K1PERIOD_OF_TIME  >= @vdt_partition_date AND trx.HANDLINGFEEAMT <> '0' 



-- Admin fee block Added 06/01/2015	in QA & 09/29/2015 in Dev  	

		INSERT INTO [EDW_Staging].[dbo].[MAP_DRW_TRX]
				   ([PolicyCoverageCode]
				   ,[RIPolicyCoverageCode]
				   ,[PolicySectionDetailCode]
				   ,[RIPolicySectionDetailCode]
				   ,[Time_TransactionDate]
				   ,[Time_AccountingDate]
				   ,[Time_ReportingDate]
				   ,[Time_EntryDate]
				   ,[Time_AccountedFromDate]
				   ,[Time_AccountedToDate]
				   ,[Time_AccountingPeriod]
				   ,[Time_GeniusTransactionDate]
				   ,[Participant_MajorParticipantCode]
				   ,[Participant_MinorParticipantCode]
				   ,[JournalTypeCode]
				   ,[TransactionTypeCode]
				   ,[RevenueCode]
				   ,[OrigCurrencyCode]
				   ,[GrossRICode]
				   ,[PremiumFlag]
				   ,[AccumulationSequence]
				   ,[TransactionAmount]
				   ,[TransactionAmountUSD]
				   ,[ExchangeRate]
				   ,[AuditNumber]
				   ,[CededPremiumPercentage]
				   ,[StatsLedgerSeq]
				   ,[EarningsStart]
				   ,[EarningsEnd]
				   ,[TotalEarningDays]
				   ,[Participant_ShareOfWhole]
				   ,[StatsHeaderSeq]
				   ,[PayeeCode]
				   ,[ClaimsSectionCode]
				   ,[StatsSecSeq]
				   ,[StatsAmtSeq]
				   ,[StatsPostingSeq]
				   ,[OrigBrkrCode]
				   ,[TransactionBranchCode]
				   ,[TransactionBrokerCode]
				   ,[TransactionInsurerCode]
				   ,[TransactionAssuredCode]
				   ,[NarrativeGroupCode]
				   ,[TransDesc]
				   ,[TransactionRef1]
				   ,[TransactionRef2]
				   ,[ClosedAmtOrig]
				   ,[ClosedAmtAcct]
				   ,[TotAllocAmtOrig]
				   ,[TotAllocAmtUSD]
				   ,[SettXDiffUSD]
				   ,[WriteOffOrig]
				   ,[WriteOffUSD]
				   ,[WriteOffSett]
				   ,[WriteOffSettCurr]
				   ,[SettlementDueDate]
				   ,[AllocationStatus]
				   ,[TotUnallocAmtOrig]
				   ,[TotUnallocAmtUSD]
				   ,[PreAllocationGroup]
				   ,[LineOfBusinessCode]
				   ,[LineOfBusiness]
				   ,[TransactionASLOB]
				   ,[Time_AdjustedAccountingPeriod]
				   ,[PolicyCode]
				   ,[ICP]
				   ,[ICP_FLAG]
				   ,[PolicyState]
				   ,[FinProdGroup]
				   ,[RESERVEGROUP]
				   ,[TXN_PROD_DEPT_CD]
				   ,[DARWIN_TRX_ID]
				   ,[COVERAGE]
				   ,[UND_COMM_RATE]
				   ,[BUSINESSTYPECODE]
				   ,[POLICY_TRX_REASON]
				   ,[POLICY_TRX_COMMENTS]
				   ,[POLICY_TRX_PROCESSOR]
				   ,[POLICY_PRODUCT_ID]
				   ,[REINSDESIGNATIONCODE1]
				   ,[REINSDESIGNATIONCODE2]
				   ,[AORTA_TRX_ID]
				   ,[POLICY_ACCOUNT_ZIP]
				   ,[PREM_W_TRIA_ORIG]
				   ,[PREM_W_TRIA_USD]

				   )
							SELECT  [PolicyCoverageCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState) + '001'
								  , [RIPolicyCoverageCode] = '-9999'
								  , [PolicySectionDetailCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState)
								  , [RIPolicySectionDetailCode] = '-9999'
								  , [Time_TransactionDate] = CASE WHEN MONTH(GETDATE()) < 10
																  THEN '0'
																  ELSE ''
															 END + CONVERT(VARCHAR(2) , MONTH(GETDATE())) + '/' + CASE
																		  WHEN DAY(GETDATE()) < 10
																		  THEN '0'
																		  ELSE ''
																		  END + CONVERT(VARCHAR(2) , DAY(GETDATE())) + '/' + CONVERT(VARCHAR(4) , YEAR(GETDATE())) + ' 00:00:00'
								  , [Time_AccountingDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																		  WHEN MONTH(policy_trx_booking_date) < 10
																		  THEN '0'
																		  ELSE ''
																		  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date)) + 'D' + CASE
																		  WHEN DAY(policy_trx_booking_date) < 10
																		  THEN '0'
																		  ELSE ''
																		  END + CONVERT(VARCHAR(2) , DAY(policy_trx_booking_date))
								  , [Time_ReportingDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																		  WHEN MONTH(policy_trx_booking_date) < 10
																		  THEN '0'
																		  ELSE ''
																		  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date)) + 'D' + CASE
																		  WHEN DAY(policy_trx_booking_date) < 10
																		  THEN '0'
																		  ELSE ''
																		  END + CONVERT(VARCHAR(2) , DAY(policy_trx_booking_date))
								  , [Time_EntryDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_process_date)) + 'M' + CASE
																		  WHEN MONTH(policy_trx_process_date) < 10
																		  THEN '0'
																		  ELSE ''
																		  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_process_date)) + 'D' + CASE
																		  WHEN DAY(policy_trx_process_date) < 10
																		  THEN '0'
																		  ELSE ''
																		  END + CONVERT(VARCHAR(2) , DAY(policy_trx_process_date))
								  , -- done key date field for deltas
									[Time_AccountedFromDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + 'M' + CASE
																		  WHEN MONTH(policy_trx_eff_date) < 10
																		  THEN '0'
																		  ELSE ''
																		  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + 'D' + CASE
																		  WHEN DAY(policy_trx_eff_date) < 10
																		  THEN '0'
																		  ELSE ''
																		  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date))
								  , -- done key date field for deltas policy_trx_eff_date, -- good
									[Time_AccountedToDate] = CONVERT(VARCHAR(4) , YEAR(policy_earnings_end_date)) + 'M' + CASE
																		  WHEN MONTH(policy_earnings_end_date) < 10
																		  THEN '0'
																		  ELSE ''
																		  END + CONVERT(VARCHAR(2) , MONTH(policy_earnings_end_date)) + 'D' + CASE
																		  WHEN DAY(policy_earnings_end_date) < 10
																		  THEN '0'
																		  ELSE ''
																		  END + CONVERT(VARCHAR(2) , DAY(policy_earnings_end_date))
								  , -- done key date field for deltas policy_trx_eff_date, -- good policy_earnings_end_date, -- good
									[Time_AccountingPeriod] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																		  WHEN MONTH(policy_trx_booking_date) < 10
																		  THEN '0'
																		  ELSE ''
																		  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))
								  , --policy_trx_booking_date, 
									[Time_GeniusTransactionDate] = CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + 'M' + CASE
																		  WHEN MONTH(policy_trx_eff_date) < 10
																		  THEN '0'
																		  ELSE ''
																		  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + 'D' + CASE
																		  WHEN DAY(policy_trx_eff_date) < 10
																		  THEN '0'
																		  ELSE ''
																		  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date))
								  , -- good policy_trx_eff_date, --good
									[Participant_MajorParticipantCode] = '-9999'
								  , [Participant_MinorParticipantCode] = '-9999'
								  , [JournalTypeCode] = '3'
								  , -- premium, 1=csh, 2=jnl, 4=clm
									[TransactionTypeCode] = UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
																		  ' ' , '') , '/' ,
																		  '') , '-' , '') ,
																		  '&' , '') , 25))
								  , [RevenueCode] = 'ADF'
								  , [OrigCurrencyCode] = trx.ORIGINAL_CURRENCY_CODE
								  , [GrossRICode] = '1'
								  , -- gross 0=RI
									[PremiumFlag] = '-9999'
								  , [AccumulationSequence] = '-9999'
								  , [TransactionAmount] = CAST(ISNULL(ORIGINALPOLADMINFEECURRENCY,  0) AS FLOAT)
								  , [TransactionAmountUSD] = CONVERT(FLOAT , POLICYADMINFEESAMT)
								  , [ExchangeRate] = CAST(ISNULL(trx.EXCHANGERATE , 1) AS FLOAT)
								  , [AuditNumber] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																		  ' ' , '') , '/' ,
																		  '') , '-' , '') ,
																		  '&' , '') , 25)))) + '8'
								  , [CededPremiumPercentage] = 0
								  , [StatsLedgerSeq] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																		  ' ' , '') , '/' ,
																		  '') , '-' , '') ,
																		  '&' , '') , 25)))) + '8'
								  , [EarningsStart] = CASE WHEN MONTH(policy_trx_eff_date) < 10
														   THEN '0'
														   ELSE ''
													  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_eff_date)) + '/' + CASE
																		  WHEN DAY(policy_trx_eff_date) < 10
																		  THEN '0'
																		  ELSE ''
																		  END + CONVERT(VARCHAR(2) , DAY(policy_trx_eff_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(policy_trx_eff_date)) + ' 00:00:00'
								  , [EarningsEnd] = CASE WHEN MONTH(policy_earnings_end_date) < 10
														 THEN '0'
														 ELSE ''
													END + CONVERT(VARCHAR(2) , MONTH(policy_earnings_end_date)) + '/' + CASE
																		  WHEN DAY(policy_earnings_end_date) < 10
																		  THEN '0'
																		  ELSE ''
																		  END + CONVERT(VARCHAR(2) , DAY(policy_earnings_end_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(policy_earnings_end_date)) + ' 00:00:00'
								  , [TotalEarningDays] = DATEDIFF(day , policy_trx_eff_date , policy_earnings_end_date)
								  , [Participant_ShareOfWhole] = 0
								  , [StatsHeaderSeq] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																		  ' ' , '') , '/' ,
																		  '') , '-' , '') ,
																		  '&' , '') , 25)))) + '8'
								  , [PayeeCode] = 'DRP' + policy_producer_number
								  , [ClaimsSectionCode] = '-9999'
								  , [StatsSecSeq] = '1'
								  , [StatsAmtSeq] = '2'
								  , [StatsPostingSeq] = '1'
								  , [OrigBrkrCode] = '-9999'
								  , [TransactionBranchCode] = ISNULL(brn.SunBranch , '-9999')
								  ,-- get branch code,
									[TransactionBrokerCode] = 'DRP' + policy_producer_number
								  ,-- get broker code, 
									[TransactionInsurerCode] = ISNULL(carr.companycode , '-9999')
								  , -- get carrier
									[TransactionAssuredCode] = 'DRA' + policy_account_number
								  , --get assured
									[NarrativeGroupCode] = '-9999'
								  , [TransDesc] = policy_trx_type
								  , [TransactionRef1] = policy_number
								  , [TransactionRef2] = darwin_trx_id
								  , [ClosedAmtOrig] = 0
								  , [ClosedAmtAcct] = 0
								  , [TotAllocAmtOrig] = 0
								  , [TotAllocAmtUSD] = 0
								  , [SettXDiffUSD] = 0
								  , [WriteOffOrig] = 0
								  , [WriteOffUSD] = 0
								  , [WriteOffSett] = 0
								  , [WriteOffSettCurr] = 0
								  , [SettlementDueDate] = '01/01/1900'
								  , [AllocationStatus] = '2'
								  , -- fully allocated
									[TotUnallocAmtOrig] = 0
								  , [TotUnallocAmtUSD] = 0
								  , [PreAllocationGroup] = '-9999'
								  , [LineOfBusinessCode] = edwlobcode
								  , [LineOfBusiness] = lob.lob_name
								  , [TransactionASLOB] = case when trx.aslob is null then '-9999' else trx.aslob end
								  , [Time_AdjustedAccountingPeriod] = CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																		  WHEN MONTH(policy_trx_booking_date) < 10
																		  THEN '0'
																		  ELSE ''
																		  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))
								  ,   --policy_trx_booking_date, 				
									PolicyCode = pol.policycode
						  , [ICP] = 
	-- NEW ICP Code Here
					CASE WHEN YEAR(policy_trx_booking_date) >= 2018 and CARRIER_ABBREV <> 'AWAE' then '0' ELSE 
						CASE WHEN CARRIER_ABBREV = 'AWAU'
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2008'
									   THEN '0.85'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '12/31/2007'
									   THEN '0.7'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV = 'AWNAC'
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '12/31/2006' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.85'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '12/31/2007' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV in ('AWRE', 'AWIC')
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '02/29/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) > '02/29/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV IN ( 'DNA' , 'CIC' , 'CSIC' , 'PRIC' , 'GAIC', 'AWSIC' )
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '10/20/2008'
									   THEN '0'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) = 'FL'
									   THEN '0.50'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND ISNULL(policy_account_state ,
																	  ins.DomicileState) <> 'FL'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV IN ( 'DSI','AWSLIC' )
							 THEN CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) < '10/20/2008'
									   THEN '0'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '10/20/2008' AND CONVERT(DATETIME , POLICY_EFF_DATE) < '01/01/2010'
									   THEN '0.63'
									   WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '01/01/2010'
									   THEN '0.70'
									   ELSE '0'
								  END
							 WHEN CARRIER_ABBREV = 'AWAE' THEN '0.85'
							 ELSE '0'
						END
					END
								  , [ICP_FLAG] = CASE WHEN CONVERT(DATETIME , POLICY_EFF_DATE) >= '01/01/2008'
													  THEN 'Gross'
													  ELSE 'Net'
												 END
								  , PolicyState = ISNULL(policy_account_state,ins.DomicileState)
								  , FinProdGroup = trx.financial_product_grp
								  , RESERVEGROUP = trx.reservegroup
								  , TXN_PROD_DEPT_CD = trx.awlobcode
								  , DARWIN_TRX_ID = CAST(trx.darwin_trx_id AS INT)
								  , COVERAGE = trx.coverage
								  , UND_COMM_RATE = trx.UND_COMM_RATE
								  , BUSINESSTYPECODE = trx.BUSINESSTYPECODE
								  , POLICY_TRX_REASON = trx.POLICY_TRX_REASON
								  , POLICY_TRX_COMMENTS = trx.POLICY_TRX_COMMENTS
								  , POLICY_TRX_PROCESSOR = trx.POLICY_TRX_PROCESSOR
								  , POLICY_PRODUCT_ID  = trx.POLICY_PRODUCT_ID
								  , REINSDESIGNATIONCODE1 = trx.REINSDESIGNATIONCODE1
								  , REINSDESIGNATIONCODE2 = trx.REINSDESIGNATIONCODE2
								  , AORTA_TRX_ID = trx.AORTA_TRX_ID
								  , POLICY_ACCOUNT_ZIP = trx.POLICY_ACCOUNT_ZIP
						 		  , PREM_W_TRIA_ORIG = trx.PREM_W_TRIA_ORIG 
						 		  , PREM_W_TRIA_USD = trx.PREM_W_TRIA_USD 

							FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
									LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_INSURER carr ON trx.policy_carrier = carr.companyname
									LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins ON 'DRA' + trx.POLICY_ACCOUNT_NUMBER = ins.CompanyCode
									LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY pol ON pol.drsubmissionID = trx.policy_subid
									LEFT OUTER JOIN SRC_DRW_DB.dbo.MAP_LOB_DRAGON lob ON trx.edwlobcode = lob.LOB_CD
									LEFT OUTER JOIN edw_staging.dbo.tmp_Branches brn ON trx.TRXBRANCHBUCODE = brn.SUNBranch
									INNER JOIN EDW_PREPROD..map_time mtap ON CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
										WHEN MONTH(policy_trx_booking_date) < 10
										THEN '0'
										ELSE ''
										END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))+'D01' collate database_default = mtap.DAY_CODE

							WHERE mtap.K1PERIOD_OF_TIME  >= @vdt_partition_date AND trx.POLICYADMINFEESAMT <> '0' 

	
	
			UPDATE  EDW_Staging.dbo.MAP_DRW_TRX
			SET     TransactionASLOB = RIGHT(transactionaslob ,LEN(transactionaslob) - 1)
			WHERE   LEFT(transactionaslob , 1) = '0' AND TransactionASLOB<>'0'

	-- tom q 13-apr-2010
			UPDATE  EDW_Staging.dbo.MAP_DRW_TRX
			SET     LineOfBusinesscode = pol.LineOfBusinessCode
				  , LineOfBusiness = lob.LOB_NAME
			FROM    EDW_Staging.dbo.MAP_DRW_TRX tds
					LEFT OUTER JOIN EDW_Staging.dbo.STG_CBE_POLICY_DRW pol ON pol.PolicyCode = 'D' + tds.PolicyCode
					LEFT OUTER JOIN SRC_DRW_DB.dbo.MAP_LOB_DRAGON lob ON lob.LOB_CD = pol.LineOfBusinessCode
			WHERE   tds.LineOfBusiness IS NULL OR tds.LineOfBusinessCode IS NULL

			ALTER INDEX ALL ON EDW_Staging.dbo.MAP_DRW_TRX
			REBUILD WITH (FILLFACTOR = 100, SORT_IN_TEMPDB = ON, maxdop = 8, ONLINE = OFF )


-- Begin Surety ICP logic as per Jim Paulhus  -- Gray added July 19, 2016 
 		SELECT DISTINCT 
			POL.SUBID
		INTO #tmpICP_Surety
		FROM 
			EDW_PREPROD.dbo.LOOKUP_DRAGON_SURETY_POLICY Main INNER JOIN
			SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC Pol ON main.SUBID=Pol.SUBID
		WHERE
			SFAA_CODE IN
			('610','611','612','613','614','615','616','619','620','621','622','623','624','625','626',
			'627','628','629','630','631','632','633','634','635','636','637','639','640','641','642',
			'643','644','645','649','650','651','652','653','654','655','656','659','660','661','664',
			'665','666','667','668','669','670','671','672','673','674','675','676','677','678','679',
			'680','681','682','683','684','685','686','687','689','695','696')
			AND POL.SUBEFFDATE>='2016-01-01'

		UPDATE 
			EDW_Staging.dbo.MAP_DRW_TRX
		SET	
			ICP='0'
		FROM
			EDW_Staging.dbo.MAP_DRW_TRX Main INNER JOIN
			#tmpICP_Surety IcpFix ON Main.PolicyCode=IcpFix.SUBID
		WHERE
			Main.TransactionInsurerCode IN ('AWAU','NUIC','AWRE','DNA','DSI', 'CIC', 'CSIC', 'PRIC', 'GAIC')

-- End of Surety ICP fix


			ALTER INDEX ALL ON EDW_Staging.dbo.STG_TDS_Financials_DRW DISABLE

			TRUNCATE TABLE EDW_Staging.dbo.STG_TDS_Financials_DRW
        
			INSERT  INTO EDW_Staging.dbo.STG_TDS_Financials_DRW
					( [PolicyCoverageCode]
					, [RIPolicyCoverageCode]
					, [PolicySectionDetailCode]
					, [RIPolicySectionDetailCode]
					, [Time_TransactionDate]
					, [Time_AccountingDate]
					, [Time_ReportingDate]
					, [Time_EntryDate]
					, [Time_AccountedFromDate]
					, [Time_AccountedToDate]
					, [Time_AccountingPeriod]
					, [Time_GeniusTransactionDate]
					, [Participant_MajorParticipantCode]
					, [Participant_MinorParticipantCode]
					, [JournalTypeCode]
					, [TransactionTypeCode]
					, [RevenueCode]
					, [OrigCurrencyCode]
					, [GrossRICode]
					, [PremiumFlag]
					, [AccumulationSequence]
					, [TransactionAmount]
					, [TransactionAmountUSD]
					, [ExchangeRate]
					, [AuditNumber]
					, [CededPremiumPercentage]
					, [StatsLedgerSeq]
					, [EarningsStart]
					, [EarningsEnd]
					, [TotalEarningDays]
					, [Participant_ShareOfWhole]
					, [StatsHeaderSeq]
					, [PayeeCode]
					, [ClaimsSectionCode]
					, [StatsSecSeq]
					, [StatsAmtSeq]
					, [StatsPostingSeq]
					, [OrigBrkrCode]
					, [TransactionBranchCode]
					, [TransactionBrokerCode]
					, [TransactionInsurerCode]
					, [TransactionAssuredCode]
					, [NarrativeGroupCode]
					, [TransDesc]
					, [TransactionRef1]
					, [TransactionRef2]
					, [ClosedAmtOrig]
					, [ClosedAmtAcct]
					, [TotAllocAmtOrig]
					, [TotAllocAmtUSD]
					, [SettXDiffUSD]
					, [WriteOffOrig]
					, [WriteOffUSD]
					, [WriteOffSett]
					, [WriteOffSettCurr]
					, [SettlementDueDate]
					, [AllocationStatus]
					, [TotUnallocAmtOrig]
					, [TotUnallocAmtUSD]
					, [PreAllocationGroup]
					, [LineOfBusinessCode]
					, [LineOfBusiness]
					, [TransactionASLOB]
					, [Time_AdjustedAccountingPeriod]
					, [PolicyCode]
					, [ICP]
					, [ICP_Flag]
					, [PolicyState]
					, [FinProdGroup]
					, ReserveGroup
					, TXN_PROD_DEPT_CD
					, DARWIN_TRX_ID
					, COVERAGE
					, UND_COMM_RATE
					, BUSINESSTYPECODE
					, POLICY_TRX_REASON
					, POLICY_TRX_COMMENTS
					, POLICY_TRX_PROCESSOR
					, POLICY_PRODUCT_ID  
					, REINSDESIGNATIONCODE1 
					, REINSDESIGNATIONCODE2
					, AORTA_TRX_ID
					, POLICY_ACCOUNT_ZIP
					, PREM_W_TRIA_ORIG
					, PREM_W_TRIA_USD

					)
					SELECT  [PolicyCoverageCode]
						  , [RIPolicyCoverageCode]
						  , [PolicySectionDetailCode]
						  , [RIPolicySectionDetailCode]
						  , [Time_TransactionDate]
						  , [Time_AccountingDate]
						  , [Time_ReportingDate]
						  , [Time_EntryDate]
						  , [Time_AccountedFromDate]
						  , [Time_AccountedToDate]
						  , [Time_AccountingPeriod]
						  , [Time_GeniusTransactionDate]
						  , [Participant_MajorParticipantCode]
						  , [Participant_MinorParticipantCode]
						  , [JournalTypeCode]
						  , [TransactionTypeCode]
						  , [RevenueCode]
						  , [OrigCurrencyCode]
						  , [GrossRICode]
						  , [PremiumFlag]
						  , [AccumulationSequence]
						  , [TransactionAmount]
						  , [TransactionAmountUSD]
						  , [ExchangeRate]
						  , [AuditNumber]
						  , [CededPremiumPercentage]
						  , [StatsLedgerSeq]
						  , [EarningsStart]
						  , [EarningsEnd]
						  , [TotalEarningDays]
						  , [Participant_ShareOfWhole]
						  , [StatsHeaderSeq]
						  , [PayeeCode]
						  , [ClaimsSectionCode]
						  , [StatsSecSeq]
						  , [StatsAmtSeq]
						  , [StatsPostingSeq]
						  , [OrigBrkrCode]
						  , [TransactionBranchCode]
						  , [TransactionBrokerCode]
						  , [TransactionInsurerCode]
						  , [TransactionAssuredCode]
						  , [NarrativeGroupCode]
						  , [TransDesc]
						  , [TransactionRef1]
						  , [TransactionRef2]
						  , [ClosedAmtOrig]
						  , [ClosedAmtAcct]
						  , [TotAllocAmtOrig]
						  , [TotAllocAmtUSD]
						  , [SettXDiffUSD]
						  , [WriteOffOrig]
						  , [WriteOffUSD]
						  , [WriteOffSett]
						  , [WriteOffSettCurr]
						  , [SettlementDueDate]
						  , [AllocationStatus]
						  , [TotUnallocAmtOrig]
						  , [TotUnallocAmtUSD]
						  , [PreAllocationGroup]
						  , [LineOfBusinessCode]
						  , [LineOfBusiness]
						  , [TransactionASLOB]
						  , [Time_AdjustedAccountingPeriod]
						  , [PolicyCode]
						  , [ICP]
						  , [ICP_Flag]
						  , [PolicyState]
						  , [FinProdGroup]
						  , ReserveGroup
						  , TXN_PROD_DEPT_CD
						  , DARWIN_TRX_ID
						  , COVERAGE
						  , UND_COMM_RATE
						  , BUSINESSTYPECODE
						  , POLICY_TRX_REASON
						  , POLICY_TRX_COMMENTS
						  , POLICY_TRX_PROCESSOR
						  , POLICY_PRODUCT_ID 
						  , REINSDESIGNATIONCODE1 
						  , REINSDESIGNATIONCODE2
						  , AORTA_TRX_ID
						  , POLICY_ACCOUNT_ZIP
						  , PREM_W_TRIA_ORIG
						  , PREM_W_TRIA_USD

					FROM    EDW_Staging.dbo.MAP_DRW_TRX

			ALTER INDEX ALL ON EDW_Staging.dbo.STG_TDS_Financials_DRW
			REBUILD WITH (FILLFACTOR = 100, SORT_IN_TEMPDB = ON, maxdop = 8, ONLINE = OFF )




		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id ,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name ,
            @pn_rows_processed = @vn_rows_processed ,
            @pdt_data_datetime = @vdt_data_datetime ,
            @pdt_process_start_datetime = @vdt_process_start_datetime ,
            @pdt_process_end_datetime = @vdt_process_end_datetime ,
            @pn_error_number = @vn_error , @ps_comment = NULL ,
            @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name ,
            @pn_rows_processed = @vn_rows_processed ,
            @pdt_process_start_datetime = @vdt_process_start_datetime ,
            @pdt_data_datetime = @vdt_data_datetime ,
            @pdt_process_end_datetime = @vdt_process_end_datetime ,
            @pn_error_number = @vn_error , @ps_comment = @vs_user_message ,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name ,
            @object_name = @vs_object_name , @user_message = @vs_user_message ,
            @status = 0 , @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

