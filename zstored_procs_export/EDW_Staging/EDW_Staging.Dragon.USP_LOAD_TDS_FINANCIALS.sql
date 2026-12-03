-- Database: EDW_Staging
-- Schema: Dragon
-- Procedure: USP_LOAD_TDS_FINANCIALS


CREATE PROCEDURE Dragon.USP_LOAD_TDS_FINANCIALS
AS

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF
   -- Adding FFW Transaction  Audit number will be _F   for Retaind  Sekhar Mandava07/16/2020 and RD code will be 104  and Retaind amount will be deducted  from premium  trx
   -- 2025-06-03	Seva Posviatenko		DENG-95 Added SettlementDueDate value population instead of 1900/01/01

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

		    DECLARE @source_key TINYINT;
			SELECT  @source_key = source_key
			FROM    Insight.dbo.sources
			WHERE   source_name = 'Dragon';

			DECLARE @vdt_partition_date DATETIME
			SELECT  @vdt_partition_date = current_partition_date
			FROM    EDW_PREPROD.dbo.partition_manager
			WHERE   table_name = 'ALL'

			TRUNCATE TABLE edw_staging.dbo.tmp_Branches

			INSERT INTO edw_staging.dbo.tmp_Branches
			SELECT DISTINCT BranchName, SunBranch, BranchGroup
			FROM DM_DataStandard.dbo.USBranchMappings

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
					,FairFax_Worldwide
			)
			SELECT  [PolicyCoverageCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState) + '001'
				  , [RIPolicyCoverageCode] = '-9999'
				  , [PolicySectionDetailCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState)
				  , [RIPolicySectionDetailCode] = '-9999'
				, [Time_TransactionDate] = CASE WHEN MONTH(Policy_TRX_Process_date) < 10
												  THEN '0'
												  ELSE ''
											 END + CONVERT(VARCHAR(2) , MONTH(Policy_TRX_Process_date)) + '/' + CASE
																  WHEN DAY(Policy_TRX_Process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(Policy_TRX_Process_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(Policy_TRX_Process_date)) + ' 00:00:00'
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
				  CASE WHEN trx.FairFax_Worldwide_adj_ret ='Returned Premium' THEN
				    'RET'  ELSE
					 UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
															   '&' , '') , 25)) END 	[TransactionTypeCode]
				  , [RevenueCode] = 'PRM'
				  , [OrigCurrencyCode] = trx.ORIGINAL_CURRENCY_CODE
				  , [GrossRICode] = '1'
				  , -- gross 0=RI
					[PremiumFlag] = CONVERT(VARCHAR(20) , 'Y')
				  , [AccumulationSequence] = CAST('1' AS VARCHAR(5))
				  , [TransactionAmount] = CAST(ORIGINALPREMCURRENCY AS FLOAT) - CAST(IsNull(trx.ORIGINALFAIRWORLDRETCURRENCY,0) AS FLOAT)
				  , [TransactionAmountUSD] = CAST(premamt AS FLOAT) - CAST(IsNull(trx.FairFaxWorldwideret,0) AS FLOAT)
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
					[TransactionInsurerCode] = ISNULL(trx.CARRIER_ABBREV , '-9999')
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
				 ,LEFT(trx.FairFax_Worldwide ,10) FairFax_Worldwide

			FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
					LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins ON 'DRA' + trx.POLICY_ACCOUNT_NUMBER = ins.CompanyCode
					LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY pol ON pol.drsubmissionID = trx.policy_subid
					LEFT OUTER JOIN DM_DATASTANDARD.dragon.MAP_LOB_DRAGON lob ON trx.edwlobcode = lob.LOB_CD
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
	                ,FairFax_Worldwide
					)
					SELECT  [PolicyCoverageCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState) + '001'
						  , [RIPolicyCoverageCode] = '-9999'
						  , [PolicySectionDetailCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState)
						  , [RIPolicySectionDetailCode] = '-9999'
						 ,  [Time_TransactionDate] = CASE WHEN MONTH(Policy_TRX_Process_date) < 10
												  THEN '0'
												  ELSE ''
											 END + CONVERT(VARCHAR(2) , MONTH(Policy_TRX_Process_date)) + '/' + CASE
																  WHEN DAY(Policy_TRX_Process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(Policy_TRX_Process_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(Policy_TRX_Process_date)) + ' 00:00:00'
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
							--[TransactionTypeCode] = UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
							--									  ' ' , '') , '/' ,
							--									  '') , '-' , '') ,
							--									  '&' , '') , 25))
							CASE WHEN trx.FairFax_Worldwide_adj_ret ='Returned Premium' THEN
				    'RET'  ELSE
					 UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
															   '&' , '') , 25)) END 	[TransactionTypeCode]
						  , [RevenueCode] = 'COM'
						  , [OrigCurrencyCode] = trx.ORIGINAL_CURRENCY_CODE
						  , [GrossRICode] = '1'
						  , -- gross 0=RI
							[PremiumFlag] = '-9999'
						  , [AccumulationSequence] = '2'
						  , [TransactionAmount] = (CONVERT(FLOAT , ORIGINALCOMMCURRENCY) -(CONVERT(FLOAT , isnull(ORIGINALFAIRWORLDCOMCURRENCY,0)) ))  * -1
						  , [TransactionAmountUSD] = (CONVERT(FLOAT , commamt) -(CONVERT(FLOAT , isnull(FAIRFAXWORLDWIDECOMM,0)))) * -1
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
							[TransactionInsurerCode] = ISNULL(trx.CARRIER_ABBREV , '-9999')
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
							 ,LEFT(trx.FairFax_Worldwide ,10) FairFax_Worldwide
					FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins ON 'DRA' + trx.POLICY_ACCOUNT_NUMBER = ins.CompanyCode
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY pol ON pol.drsubmissionID = trx.policy_subid
							LEFT OUTER JOIN DM_DATASTANDARD.dragon.MAP_LOB_DRAGON lob ON trx.edwlobcode = lob.LOB_CD
							LEFT OUTER JOIN edw_staging.dbo.tmp_Branches brn ON trx.TRXBRANCHBUCODE = brn.SUNBranch
					INNER JOIN EDW_PREPROD..map_time mtap ON CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))+'D01' collate database_default = mtap.DAY_CODE
			WHERE mtap.K1PERIOD_OF_TIME  >= @vdt_partition_date AND trx.commamt <> '0' -- 51143
--- FWW Com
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
	                ,FairFax_Worldwide
					)
					SELECT  [PolicyCoverageCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState) + '001'
						  , [RIPolicyCoverageCode] = '-9999'
						  , [PolicySectionDetailCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState)
						  , [RIPolicySectionDetailCode] = '-9999'
						 ,  [Time_TransactionDate] = CASE WHEN MONTH(Policy_TRX_Process_date) < 10
												  THEN '0'
												  ELSE ''
											 END + CONVERT(VARCHAR(2) , MONTH(Policy_TRX_Process_date)) + '/' + CASE
																  WHEN DAY(Policy_TRX_Process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(Policy_TRX_Process_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(Policy_TRX_Process_date)) + ' 00:00:00'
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
							--[TransactionTypeCode] = UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
							--									  ' ' , '') , '/' ,
							--									  '') , '-' , '') ,
							--									  '&' , '') , 25))
							CASE WHEN trx.FairFax_Worldwide_adj_ret ='Returned Premium' THEN
				    'RET'  ELSE
					 UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
															   '&' , '') , 25)) END 	[TransactionTypeCode]
						  , [RevenueCode] = 'COM'
						  , [OrigCurrencyCode] = trx.ORIGINAL_CURRENCY_CODE
						  , [GrossRICode] = '1'
						  , -- gross 0=RI
							[PremiumFlag] = '-9999'
						  , [AccumulationSequence] = '2'
						  , [TransactionAmount] =  (CONVERT(FLOAT , isnull(ORIGINALFAIRWORLDCOMCURRENCY,0)))* -1
						  , [TransactionAmountUSD] = (CONVERT(FLOAT , isnull(FAIRFAXWORLDWIDECOMM,0))) * -1
						  , [ExchangeRate] = CAST(ISNULL(trx.EXCHANGERATE , 1) AS FLOAT)
						  , [AuditNumber] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + 'C'
						  , [CededPremiumPercentage] = 0
						  , [StatsLedgerSeq] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + 'C'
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
																  '&' , '') , 25)))) + 'C'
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
							[TransactionInsurerCode] = ISNULL(trx.CARRIER_ABBREV , '-9999')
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
						  , DARWIN_TRX_ID =  CAST(trx.darwin_trx_id AS INT)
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
							 ,LEFT(trx.FairFax_Worldwide ,10) FairFax_Worldwide
					FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins ON 'DRA' + trx.POLICY_ACCOUNT_NUMBER = ins.CompanyCode
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY pol ON pol.drsubmissionID = trx.policy_subid
							LEFT OUTER JOIN DM_DATASTANDARD.dragon.MAP_LOB_DRAGON lob ON trx.edwlobcode = lob.LOB_CD
							LEFT OUTER JOIN edw_staging.dbo.tmp_Branches brn ON trx.TRXBRANCHBUCODE = brn.SUNBranch
					INNER JOIN EDW_PREPROD..map_time mtap ON CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))+'D01' collate database_default = mtap.DAY_CODE
			WHERE mtap.K1PERIOD_OF_TIME  >= @vdt_partition_date AND CONVERT(FLOAT , isnull(FAIRFAXWORLDWIDECOMM,0)) <> '0' -- 51143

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
					,FairFax_Worldwide
					)
					SELECT  [PolicyCoverageCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState) + '001'
						  , [RIPolicyCoverageCode] = '-9999'
						  , [PolicySectionDetailCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState)
						  , [RIPolicySectionDetailCode] = '-9999'
						, [Time_TransactionDate] = CASE WHEN MONTH(Policy_TRX_Process_date) < 10
												  THEN '0'
												  ELSE ''
											 END + CONVERT(VARCHAR(2) , MONTH(Policy_TRX_Process_date)) + '/' + CASE
																  WHEN DAY(Policy_TRX_Process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(Policy_TRX_Process_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(Policy_TRX_Process_date)) + ' 00:00:00'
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
							--[TransactionTypeCode] = UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
							--									  ' ' , '') , '/' ,
							--									  '') , '-' , '') ,
							--									  '&' , '') , 25))
							CASE WHEN trx.FairFax_Worldwide_adj_ret ='Returned Premium' THEN
				    'RET'  ELSE
					 UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
															   '&' , '') , 25)) END 	[TransactionTypeCode]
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
							[TransactionInsurerCode] = ISNULL(trx.CARRIER_ABBREV , '-9999')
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
						 ,LEFT(trx.FairFax_Worldwide,10) FairFax_Worldwide
					FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins ON 'DRA' + trx.POLICY_ACCOUNT_NUMBER = ins.CompanyCode
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY pol ON pol.drsubmissionID = trx.policy_subid
							LEFT OUTER JOIN DM_DATASTANDARD.dragon.MAP_LOB_DRAGON lob ON trx.edwlobcode = lob.LOB_CD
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
					,FairFax_Worldwide

					)
					SELECT  [PolicyCoverageCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState) + '001'
						  , [RIPolicyCoverageCode] = '-9999'
						  , [PolicySectionDetailCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState)
						  , [RIPolicySectionDetailCode] = '-9999'
						  , [Time_TransactionDate] = CASE WHEN MONTH(Policy_TRX_Process_date) < 10
												  THEN '0'
												  ELSE ''
											 END + CONVERT(VARCHAR(2) , MONTH(Policy_TRX_Process_date)) + '/' + CASE
																  WHEN DAY(Policy_TRX_Process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(Policy_TRX_Process_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(Policy_TRX_Process_date)) + ' 00:00:00'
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
							--[TransactionTypeCode] = UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
							--									  ' ' , '') , '/' ,
							--									  '') , '-' , '') ,
							--									  '&' , '') , 25))
							CASE WHEN trx.FairFax_Worldwide_adj_ret ='Returned Premium' THEN
				    'RET'  ELSE
					 UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
															   '&' , '') , 25)) END 	[TransactionTypeCode]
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
							[TransactionInsurerCode] = ISNULL(trx.CARRIER_ABBREV , '-9999')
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
						 ,LEFT( trx.FairFax_Worldwide,10) FairFax_Worldwide

					FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins ON 'DRA' + trx.POLICY_ACCOUNT_NUMBER = ins.CompanyCode
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY pol ON pol.drsubmissionID = trx.policy_subid
							LEFT OUTER JOIN DM_DATASTANDARD.dragon.MAP_LOB_DRAGON lob ON trx.edwlobcode = lob.LOB_CD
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
					,FairFax_Worldwide

					)
					SELECT  [PolicyCoverageCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState) + '001'
						  , [RIPolicyCoverageCode] = '-9999'
						  , [PolicySectionDetailCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState)
						  , [RIPolicySectionDetailCode] = '-9999'
						, [Time_TransactionDate] = CASE WHEN MONTH(Policy_TRX_Process_date) < 10
												  THEN '0'
												  ELSE ''
											 END + CONVERT(VARCHAR(2) , MONTH(Policy_TRX_Process_date)) + '/' + CASE
																  WHEN DAY(Policy_TRX_Process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(Policy_TRX_Process_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(Policy_TRX_Process_date)) + ' 00:00:00'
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
							--[TransactionTypeCode] = UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
							--									  ' ' , '') , '/' ,
							--									  '') , '-' , '') ,
							--									  '&' , '') , 25))
							CASE WHEN trx.FairFax_Worldwide_adj_ret ='Returned Premium' THEN
				    'RET'  ELSE
					 UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
															   '&' , '') , 25)) END 	[TransactionTypeCode]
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
							[TransactionInsurerCode] = ISNULL(trx.CARRIER_ABBREV , '-9999')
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
						 ,LEFT( trx.FairFax_Worldwide,10) FairFax_Worldwide
					FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins ON 'DRA' + trx.POLICY_ACCOUNT_NUMBER = ins.CompanyCode
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY pol ON pol.drsubmissionID = trx.policy_subid
							LEFT OUTER JOIN DM_DATASTANDARD.dragon.MAP_LOB_DRAGON lob ON trx.edwlobcode = lob.LOB_CD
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
					,FairFax_Worldwide
					)
					SELECT  [PolicyCoverageCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState) + '001'
						  , [RIPolicyCoverageCode] = '-9999'
						  , [PolicySectionDetailCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState)
						  , [RIPolicySectionDetailCode] = '-9999'
						, [Time_TransactionDate] = CASE WHEN MONTH(Policy_TRX_Process_date) < 10
												  THEN '0'
												  ELSE ''
											 END + CONVERT(VARCHAR(2) , MONTH(Policy_TRX_Process_date)) + '/' + CASE
																  WHEN DAY(Policy_TRX_Process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(Policy_TRX_Process_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(Policy_TRX_Process_date)) + ' 00:00:00'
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
							--[TransactionTypeCode] = UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
							--									  ' ' , '') , '/' ,
							--									  '') , '-' , '') ,
							--									  '&' , '') , 25))

							CASE WHEN trx.FairFax_Worldwide_adj_ret ='Returned Premium' THEN
				    'RET'  ELSE
					 UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
															   '&' , '') , 25)) END 	[TransactionTypeCode]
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
							[TransactionInsurerCode] = ISNULL(trx.CARRIER_ABBREV , '-9999')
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
						 ,LEFT( trx.FairFax_Worldwide,10) FairFax_Worldwide

					FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins ON 'DRA' + trx.POLICY_ACCOUNT_NUMBER = ins.CompanyCode
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY pol ON pol.drsubmissionID = trx.policy_subid
							LEFT OUTER JOIN DM_DATASTANDARD.dragon.MAP_LOB_DRAGON lob ON trx.edwlobcode = lob.LOB_CD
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
					,FairFax_Worldwide
					)
					SELECT  [PolicyCoverageCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState) + '001'
						  , [RIPolicyCoverageCode] = '-9999'
						  , [PolicySectionDetailCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState)
						  , [RIPolicySectionDetailCode] = '-9999'
						  , [Time_TransactionDate] = CASE WHEN MONTH(Policy_TRX_Process_date) < 10
												  THEN '0'
												  ELSE ''
											 END + CONVERT(VARCHAR(2) , MONTH(Policy_TRX_Process_date)) + '/' + CASE
																  WHEN DAY(Policy_TRX_Process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(Policy_TRX_Process_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(Policy_TRX_Process_date)) + ' 00:00:00'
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
							--[TransactionTypeCode] = UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
							--									  ' ' , '') , '/' ,
							--									  '') , '-' , '') ,
							--									  '&' , '') , 25))
							CASE WHEN trx.FairFax_Worldwide_adj_ret ='Returned Premium' THEN
				    'RET'  ELSE
					 UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
															   '&' , '') , 25)) END 	[TransactionTypeCode]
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
							[TransactionInsurerCode] = ISNULL(trx.CARRIER_ABBREV , '-9999')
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
						 ,LEFT( trx.FairFax_Worldwide,10) FairFax_Worldwide

					FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins ON 'DRA' + trx.POLICY_ACCOUNT_NUMBER = ins.CompanyCode
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY pol ON pol.drsubmissionID = trx.policy_subid
							LEFT OUTER JOIN DM_DATASTANDARD.dragon.MAP_LOB_DRAGON lob ON trx.edwlobcode = lob.LOB_CD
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
				   ,FairFax_Worldwide

				   )
							SELECT  [PolicyCoverageCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState) + '001'
								  , [RIPolicyCoverageCode] = '-9999'
								  , [PolicySectionDetailCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState)
								  , [RIPolicySectionDetailCode] = '-9999'
							 , [Time_TransactionDate] = CASE WHEN MONTH(Policy_TRX_Process_date) < 10
												  THEN '0'
												  ELSE ''
											 END + CONVERT(VARCHAR(2) , MONTH(Policy_TRX_Process_date)) + '/' + CASE
																  WHEN DAY(Policy_TRX_Process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(Policy_TRX_Process_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(Policy_TRX_Process_date)) + ' 00:00:00'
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
									--[TransactionTypeCode] = UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
									--									  ' ' , '') , '/' ,
									--									  '') , '-' , '') ,
									--									  '&' , '') , 25))
									CASE WHEN trx.FairFax_Worldwide_adj_ret ='Returned Premium' THEN
				    'RET'  ELSE
					 UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
															   '&' , '') , 25)) END 	[TransactionTypeCode]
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
									[TransactionInsurerCode] = ISNULL(trx.CARRIER_ABBREV , '-9999')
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
								  ,LEFT( trx.FairFax_Worldwide,10) FairFax_Worldwide
							FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
									LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins ON 'DRA' + trx.POLICY_ACCOUNT_NUMBER = ins.CompanyCode
									LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY pol ON pol.drsubmissionID = trx.policy_subid
									LEFT OUTER JOIN DM_DATASTANDARD.dragon.MAP_LOB_DRAGON lob ON trx.edwlobcode = lob.LOB_CD
									LEFT OUTER JOIN edw_staging.dbo.tmp_Branches brn ON trx.TRXBRANCHBUCODE = brn.SUNBranch
									INNER JOIN EDW_PREPROD..map_time mtap ON CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
										WHEN MONTH(policy_trx_booking_date) < 10
										THEN '0'
										ELSE ''
										END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))+'D01' collate database_default = mtap.DAY_CODE

							WHERE mtap.K1PERIOD_OF_TIME  >= @vdt_partition_date AND trx.POLICYADMINFEESAMT <> '0'
-- FWW Retained Premium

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
					,FairFax_Worldwide
			)
			SELECT  [PolicyCoverageCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState) + '001'
				  , [RIPolicyCoverageCode] = '-9999'
				  , [PolicySectionDetailCode] = CONVERT(VARCHAR(20) , trx.policy_subid) + '01001' + ISNULL(policy_account_state , ins.DomicileState)
				  , [RIPolicySectionDetailCode] = '-9999'
				, [Time_TransactionDate] = CASE WHEN MONTH(Policy_TRX_Process_date) < 10
												  THEN '0'
												  ELSE ''
											 END + CONVERT(VARCHAR(2) , MONTH(Policy_TRX_Process_date)) + '/' + CASE
																  WHEN DAY(Policy_TRX_Process_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , DAY(Policy_TRX_Process_date)) + '/' + CONVERT(VARCHAR(4) , YEAR(Policy_TRX_Process_date)) + ' 00:00:00'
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
				  CASE WHEN trx.FairFax_Worldwide_adj_ret ='Returned Premium' THEN
				    'RET'  ELSE
					 UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(policy_trx_type ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
															   '&' , '') , 25)) END 	[TransactionTypeCode]
				  , [RevenueCode] = 'PRM'
				  , [OrigCurrencyCode] = trx.ORIGINAL_CURRENCY_CODE
				  , [GrossRICode] = '1'
				  , -- gross 0=RI
					[PremiumFlag] = CONVERT(VARCHAR(20) , 'Y')
				  , [AccumulationSequence] = CAST('1' AS VARCHAR(5))
				  , [TransactionAmount] = CAST(isnull(ORIGINALFAIRWORLDRETCURRENCY,0) AS FLOAT)
				  , [TransactionAmountUSD] = CAST(isnull(FairFaxWorldwideret,0) AS FLOAT)
				  , [ExchangeRate] = CAST(ISNULL(trx.EXCHANGERATE , 1) AS FLOAT)
				  , [AuditNumber] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + 'F'
				  , [CededPremiumPercentage] = 0
				  , [StatsLedgerSeq] = 'DT' + CONVERT(VARCHAR(10) , darwin_trx_id) + UPPER(LTRIM(RTRIM(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(trx.coverage ,
																  ' ' , '') , '/' ,
																  '') , '-' , '') ,
																  '&' , '') , 25)))) + 'F'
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
																  '&' , '') , 25)))) + 'F'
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
					[TransactionInsurerCode] = ISNULL(trx.CARRIER_ABBREV , '-9999')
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
				  , DARWIN_TRX_ID =  CAST(trx.darwin_trx_id AS INT)
				  , COVERAGE = trx.coverage
				  , UND_COMM_RATE = trx.UND_COMM_RATE
				  , BUSINESSTYPECODE = trx.BUSINESSTYPECODE
				  , POLICY_TRX_REASON = trx.POLICY_TRX_REASON
				  , POLICY_TRX_COMMENTS = trx.POLICY_TRX_COMMENTS
				  , POLICY_TRX_PROCESSOR = trx.POLICY_TRX_PROCESSOR
				  	-- New Column Mar-19-15
				 , POLICY_PRODUCT_ID  = trx.POLICY_PRODUCT_ID

				 -- 2 new columns added on 08/12/2015
				 , REINSDESIGNATIONCODE1 = 'RD104'  --FWW Retaind trx RD101 changed to RD104  for Proecede .
				 , REINSDESIGNATIONCODE2 = trx.REINSDESIGNATIONCODE2
				 , AORTA_TRX_ID = trx.AORTA_TRX_ID
				 , POLICY_ACCOUNT_ZIP = trx.POLICY_ACCOUNT_ZIP
  				 , PREM_W_TRIA_ORIG = trx.PREM_W_TRIA_ORIG
				 , PREM_W_TRIA_USD = trx.PREM_W_TRIA_USD
				 ,LEFT(trx.FairFax_Worldwide ,10) FairFax_Worldwide

			FROM    SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
					LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins ON 'DRA' + trx.POLICY_ACCOUNT_NUMBER = ins.CompanyCode
					LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY pol ON pol.drsubmissionID = trx.policy_subid
					LEFT OUTER JOIN DM_DATASTANDARD.dragon.MAP_LOB_DRAGON lob ON trx.edwlobcode = lob.LOB_CD
					LEFT OUTER JOIN edw_staging.dbo.tmp_Branches brn ON trx.TRXBRANCHBUCODE = brn.SUNBranch
					INNER JOIN EDW_PREPROD..map_time mtap ON CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
																  WHEN MONTH(policy_trx_booking_date) < 10
																  THEN '0'
																  ELSE ''
																  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date))+'D01' collate database_default = mtap.DAY_CODE
			WHERE mtap.K1PERIOD_OF_TIME >= @vdt_partition_date and  CONVERT(FLOAT , isnull(trx.ORIGINALFAIRWORLDRETCURRENCY,0)) <>0






			UPDATE  EDW_Staging.dbo.MAP_DRW_TRX
			SET     TransactionASLOB = RIGHT(transactionaslob ,LEN(transactionaslob) - 1)
			WHERE   LEFT(transactionaslob , 1) = '0' AND TransactionASLOB<>'0'

			UPDATE  EDW_Staging.dbo.MAP_DRW_TRX
			SET     TransactionInsurerCode = 'NUIC'
			WHERE   TransactionInsurerCode = 'AWNAC'


	-- tom q 13-apr-2010
			UPDATE  EDW_Staging.dbo.MAP_DRW_TRX
			SET     LineOfBusinesscode = pol.LineOfBusinessCode
				  , LineOfBusiness = lob.LOB_NAME
			FROM    EDW_Staging.dbo.MAP_DRW_TRX tds
					LEFT OUTER JOIN EDW_Staging.Dragon.Policy pol ON pol.PolicyCode = 'D' + tds.PolicyCode
					LEFT OUTER JOIN DM_DATASTANDARD.dragon.MAP_LOB_DRAGON lob ON lob.LOB_CD = pol.LineOfBusinessCode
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

		UPDATE
			EDW_Staging.dbo.MAP_DRW_TRX
		SET
			SettlementDueDate = COALESCE(B.PAYMENT_DUE_DATE,LTRX.INVOICE_DUE_DATE, '1900-01-01')
		FROM EDW_Staging.dbo.MAP_DRW_TRX Main
			INNER JOIN	SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC TR ON TR.DARWIN_TRX_ID = Main.DARWIN_TRX_ID
			LEFT JOIN EDW_PREPROD.[dbo].[LOOKUP_DARWIN_TRX] LTRX ON MAIN.DARWIN_TRX_ID = LTRX.DARWIN_TRX_ID
			LEFT JOIN SRC_DRW_DB.dbo.EDW_AR_CUSTOMER_BILL_ITEM BI ON BI.BILL_ITEM_ID = LTRX.BILL_ITEM_ID
			LEFT JOIN SRC_DRW_DB.dbo.EDW_AR_CUSTOMER_BILL B ON BI.BILL_ID = B.BILL_ID
		WHERE ( Main.SettlementDueDate = '01/01/1900' OR Main.SettlementDueDate IS NULL )

			ALTER INDEX ALL ON EDW_Staging.dragon.tds_financials DISABLE

			TRUNCATE TABLE EDW_Staging.dragon.tds_financials

			INSERT  INTO EDW_Staging.dragon.tds_financials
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
					,Loaded_by_Subquery
					,Source_key
		,Transaction_reference
		,FairFax_Worldwide		)


					SELECT /* [PolicyCoverageCode]=CASE WHEN MDT.PolicySTATE IS NULL THEN 'DC' + MDT.Policycode + RIGHT(MDT.POLICYcoveragecode,1) ELSE 'DC' + MDT.Policycode + MDT.PolicySTATE + RIGHT(MDT.POLICYCOVERAGECODE,1) END */
					[PolicyCoverageCode]='Dummy'
						  , [RIPolicyCoverageCode]='Dummy'
						  , [PolicySectionDetailCode]=CASE WHEN MDT.POLICYSTATE IS NULL THEN 'DSD' + MDT.Policycode ELSE 'DSD' + MDT.Policycode + MDT.POLICYSTATE END
						  , [RIPolicySectionDetailCode]
						  , Cast([Time_TransactionDate] as date)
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
						  , [NarrativeGroupCode]='24010831'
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
						  , [WriteOffSettCurr]='7064814'
						  , [SettlementDueDate]
						  , [AllocationStatus]=alloc.be_id
						  , [TotUnallocAmtOrig]
						  , [TotUnallocAmtUSD]
						  , [PreAllocationGroup]='27907336'
						  , [LineOfBusinessCode]
						  , [LineOfBusiness]
						  , [TransactionASLOB]
						  , [Time_AdjustedAccountingPeriod]
						  , [PolicyCode] = 'D'+ MDT.Policycode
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
						  ,Loaded_by_Subquery=
											CASE
												WHEN RevenueCode='PRM' THEN 1
												WHEN RevenueCode='COM' THEN 2
												WHEN RevenueCode='FEE' THEN 3
												WHEN RevenueCode='SUR' THEN 4
												WHEN RevenueCode='TAX' THEN 5
												WHEN RevenueCode='McFee' THEN 6
												WHEN RevenueCode='HNDFEE' THEN 7
												WHEN RevenueCode='ADF' THEN 8
											END
						  ,@source_key
					,auditNumber
					,FairFax_Worldwide
					FROM    EDW_Staging.dbo.MAP_DRW_TRX MDT
					inner join
					EDW_PREPROD.dbo.ATT_ALLOC_STATUS alloc on MDT.allocationstatus collate database_default = alloc.alloc_cd
					and alloc.end_date = '12/31/9999'

			ALTER INDEX ALL ON EDW_Staging.dragon.tds_financials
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


