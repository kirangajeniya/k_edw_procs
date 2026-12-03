-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_Load_TDS_DIRECT_UNDERWRITING_PROCEDE_RI_MINPREM



CREATE PROCEDURE [dbo].[usp_Load_TDS_DIRECT_UNDERWRITING_PROCEDE_RI_MINPREM]

AS 
	/*****************************************************************************
	**		Name:	usp_Load_TDS_DIRECT_UNDERWRITING_PROCEDE_RI_MINPREM
	**		Desc:	Data Source to load Procede staging table [EDW_Preprod].[Procede].[TDS_DIRECT_UNDERWRITING_PROCEDE_RI]
	**             for Minimum Ceded Premium
	**		Tables: Select from [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
	**
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		03/07/2013	Masha Shtaveman		initial verstion
	******************************************************************************/

     SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)
		
		DECLARE 
		@CurrentPartitionDate datetime,
		@AccountingPeriod_Date DATETIME,
		@AccountingPeriod_str varchar(7)


    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

		-- Get Accounting period to use - check if we have value in the control table
		IF   NOT EXISTS ( SELECT accounting_period_date FROM  src_procede_db.dbo.MinCededPrem_accounting_period WHERE accounting_period_date IS NOT NULL) 
		BEGIN 
			SELECT TOP 1 @AccountingPeriod_Date = current_partition_date 
			FROM EDW_PREPROD.dbo.partition_manager
			WHERE   table_name = 'ALL'
		END
 
		ELSE
		BEGIN 
			SELECT TOP 1 @AccountingPeriod_Date = accounting_period_date 
			FROM  src_procede_db.dbo.MinCededPrem_accounting_period 
			WHERE accounting_period_date IS NOT NULL
		END


		SELECT @AccountingPeriod_str = Convert( Varchar(4),YEAR(@AccountingPeriod_Date) )+ '/'+ Right('0' + Convert(Varchar(2),MONTH(@AccountingPeriod_Date) ),2)

		DELETE TDS
		FROM EDW_Staging.[Procede].TDS_DIRECT_UNDERWRITING_PROCEDE_MinPrem_Summary TDS
		JOIN EDW_PREPROD.dbo.MAP_TIME mtap ON tds.ACCOUNTING_PERIOD_MONTH = mtap.BE_ID
		WHERE    mtap.K1PERIOD_OF_TIME =@AccountingPeriod_Date

			INSERT INTO EDW_Staging.[Procede].TDS_DIRECT_UNDERWRITING_PROCEDE_MinPrem_Summary
			(	
			[AD_ID]							,
			[BATCH_ID]						 ,
			[TRANSACTION_ID]				, 
			[TRANSACTION_DATE]				,
			[TRANSACTION_REF]				,
			[TRANSACTION_NOTE]				,
			[SUB_BATCH_ID]					,
			[ORIGINAL_BROKER]				,
			[PAYEE] ,
			[DIRECT_MASTER_POLICY]			,
			[ACCOUNTING_DAY]				,
			[PARTICIPANT]					, 
			[GROSS_RI]						, 
			ACCUMULATION_SEQUENCE	,
			[PREMIUM_FLAG]	,
			[ORIG_ORIGINAL_CURRENCY]		 , 
			[REVENUE_CODE]					,
			[TRANSACTION_TYPE]				,
			[JOURNAL_TYPE]					, 
			[TRANSACTION_BRANCH]			,
			[TRANSACTION_AMOUNT]			,
			[TRANSACTION_AMOUNT_UOM]		,
			[TRANSACTION_AMOUNT__USD_]		,
			[TRANSACTION_AMOUNT__USD__UOM]	,
			[FINANCIALS_EXCHANGE_RATE]		,
			[FINANCIALS_EXCHANGE_RATE_UOM]	,
			[CEDED_PREMIUM_PERCENTAGE]		,
			[CEDED_PREMIUM_PERCENTAGE_UOM]	,
			[SHARE_OF_WHOLE_PERCENT]		,
			[SHARE_OF_WHOLE_PERCENT_UOM]	,
			[CLAIM_SECTION]					, 
			[ACCOUNTING_PERIOD_MONTH]		, 
			[REPORTING_DAY]					,
			[TRANSACTION_DATE_DAY]			,
			[ACCOUNTED_FROM_DAY]			,
			[ACCOUNTED_TO_DAY]				,
			[ENTRY_DATE_DAY]				,
			[AUDIT_NBR]						,
			[TOTAL_EARNINGS_DAYS]			,
			[EARNINGS_START_DATE]			,
			[EARNINGS_END_DATE]				,
			[STATSHEADERSEQ]				,
			[StatsSecSeq]					,
			[StatsAmtSeq]					,
			[StatsLedgerSeq]				,
			[StatsPostingSeq]				,
			[CEDED_MASTER_POLICY]			,
			[TRANSACTION_INSURER]			,
			[TRANSACTION_BROKER]		, 
			[TRANSACTION_ASSURED] ,
			[NARRATIVE]						,
			[ALLOCATION_STATUS]				,
			[CLOSED_AMT_ORIG]			,
			[CLOSEDAMTORIG_UOM]				,
			[CLOSED_AMT_USD]			,
			[CLOSEDAMTUSD_UOM]				,
			[SETTLE_EXC_DIFF_USD]			,
			[SETTLEEXCDIFFUSD_UOM]			,
			[TOT_ALLOC_AMT_ORIG]			,
			[TOTALLOCAMTORIG_UOM]			,
			[TOT_ALLOC_AMT_USD]			,
			[TOTALLOCAMTUSD_UOM]			,
			[WRITEOFF_AMT_ORIG]				,
			[WRITEOFFAMTORIG_UOM]			,
			[WRITEOFF_AMT_SETT]				,
			[WRITEOFFAMTSETT_UOM]			,
			[WRITEOFF_AMT_USD]				,
			[WRITEOFFAMTUSD_UOM]			,
			[TRANS_DESC]					 ,
			[TRANS_REF1]					 ,
			[TRANS_REF2]					 ,
			[SETTL_DUE_DT]					 ,
			[WOFF_SETTL_CURR]				, 
			[TOT_UNALLOCATED_ORIG]			,
			[TOT_UNALLOCATED_ORIG_UOM]		,
			[TOT_UNALLOCATED_USD]			,
			[TOT_UNALLOCATED_USD_UOM],
			[TRANSACTION_LOB]			,
			[TRANSACTION_ASLOB] , 
			[PREALLOCATION_GROUP]	, 
			[ADJ_ACCT_PERIOD_MONTH]			,
			[TRANSACTIONICPFLAG]			,
			[TRANSACTIONICP]				,
			--[FINPRODGROUP]					,
			--ReserveGroup					,
			TXN_PROD_DEPT_CD				,
			DARWIN_TRX_ID					,
			COVERAGE						,
			[UnallocatedTranAmount]	,
			[UnallocatedTranAmountUSD]		,
			[CededContractLayerCode] ,
			[REINSDESIGNATIONCODE1]  ,
			[REINSDESIGNATIONCODE2] ,
			IRSourceCode
			)	

			SELECT 
			[AD_ID]							= '19781661',
			[BATCH_ID]						= 'RI' + @AccountingPeriod_str ,
			[TRANSACTION_ID]				= AuditNumber, 
			[TRANSACTION_DATE]				= Time_TransactionDate,
			[TRANSACTION_REF]				= AuditNumber,
			[TRANSACTION_NOTE]				= NULL,
			[SUB_BATCH_ID]					= 'RI99999',
			[ORIGINAL_BROKER]				= CAST(OrigBrkrCode as varchar(10)),
			[PAYEE] = '7065194',
			[DIRECT_MASTER_POLICY]			= trx.DIRECT_MASTER_POLICY,
			[ACCOUNTING_DAY]				= mt_acct.BE_ID,
			[PARTICIPANT]					= tp.BE_ID, 
			[GROSS_RI]						= '486618' , -- RI
			ACCUMULATION_SEQUENCE	= CASE accumulationsequence WHEN '1' THEN '6829448' WHEN '2' THEN '264927' ELSE '6829444' END,
			[PREMIUM_FLAG]					= case when premiumflag = 'Y' then '486793' else '7061474' end,
			[ORIG_ORIGINAL_CURRENCY]		= cast ( ccy.BE_ID as varchar(10)) , 
			[REVENUE_CODE]					= rev.BE_ID,
			[TRANSACTION_TYPE]				= tt.BE_ID,
			[JOURNAL_TYPE]					= '486656', --jnl.BE_ID,
			--[TRANSACTION_BRANCH]			= b.BE_ID,
			[TRANSACTION_BRANCH] = CAST( trx.TransactionBranchCode AS [varchar](10)),
			[TRANSACTION_AMOUNT]			= CAST(TransactionAmount as MONEY),
			[TRANSACTION_AMOUNT_UOM]		= '$M_100903',
			[TRANSACTION_AMOUNT__USD_]		= CAST(TransactionAmountUSD as MONEY),
			[TRANSACTION_AMOUNT__USD__UOM]	= '508706',
			[FINANCIALS_EXCHANGE_RATE]		= ExchangeRate,
			[FINANCIALS_EXCHANGE_RATE_UOM]	= '$M_100903',
			[CEDED_PREMIUM_PERCENTAGE]		= CAST(CededPremiumPercentage as DECIMAL(38,15)) ,
			[CEDED_PREMIUM_PERCENTAGE_UOM]	= '$M_100903',
			[SHARE_OF_WHOLE_PERCENT]		=  CAST(Participant_SHAREOFWHOLE as DECIMAL(38,15)),
			[SHARE_OF_WHOLE_PERCENT_UOM]	= '$M_100903',
			[CLAIM_SECTION]					= '10783162', -- uncoded
			[ACCOUNTING_PERIOD_MONTH]		= mt_acctperiod.month_, -- get month_ column so it returns the day = NOOID
			[REPORTING_DAY]					= mt_rpt.BE_ID,
			[TRANSACTION_DATE_DAY]			= mt_entry.BE_ID,
			[ACCOUNTED_FROM_DAY]			=cast(  time_AccountedFromDate as varchar(10)) ,--mt_afrom.BE_ID,
			[ACCOUNTED_TO_DAY]				=cast(  time_AccountedToDate as varchar(10)) ,--mt_ato.BE_ID, 04/22/2013
			[ENTRY_DATE_DAY]				= mt_entry.BE_ID,
			[AUDIT_NBR]						= auditnumber,
			[TOTAL_EARNINGS_DAYS]			= totalearningdays,
			[EARNINGS_START_DATE]			= earningsstart,
			[EARNINGS_END_DATE]				= earningsend,
			[STATSHEADERSEQ]				= statsheaderseq,
			[StatsSecSeq]					= statssecseq,
			[StatsAmtSeq]					= statsamtseq,
			[StatsLedgerSeq]				= statsledgerseq,
			[StatsPostingSeq]				= statspostingseq,
			[CEDED_MASTER_POLICY]			= 
				CASE IRSourceCode WHEN 'DRAGON' THEN  CAST('RI_' + CededPolicyCode AS VARCHAR(30)) ELSE cast('RI_' + CededPolicyCode+'001' as VARCHAR(30))END ,
			[TRANSACTION_INSURER]			= tins.BE_ID,
			[TRANSACTION_BROKER]			=CASE trx.transactionbrokercode WHEN  '-9999'THEN '22963066' ELSE tb.BE_ID END, --06/04/2012
			--[TRANSACTION_ASSURED]			= isnull(tass.BE_ID,'22963056'),
			[TRANSACTION_ASSURED] =  CAST (ISNULL(trx.transactionassuredcode, '22963056') AS [varchar](10)),
			[NARRATIVE]						= '24010831',
			[ALLOCATION_STATUS]				= alloc.BE_ID,
			[CLOSED_AMT_ORIG]			=CAST(TransactionAmount - UnallocatedTranAmount as MONEY),
			[CLOSEDAMTORIG_UOM]				= '$M_100903',
			[CLOSED_AMT_USD]			= CAST(TransactionAmountUSD - UnallocatedTranAmountUSD as MONEY),
			[CLOSEDAMTUSD_UOM]				= '508706',
			[SETTLE_EXC_DIFF_USD]			= 0,
			[SETTLEEXCDIFFUSD_UOM]			= '508706',
			[TOT_ALLOC_AMT_ORIG]			= CAST(TransactionAmount   as MONEY),
			[TOTALLOCAMTORIG_UOM]			= '$M_100903',
			[TOT_ALLOC_AMT_USD]			= CAST(TransactionAmountUSD  as MONEY),
			[TOTALLOCAMTUSD_UOM]			= '508706',
			[WRITEOFF_AMT_ORIG]				= 0,
			[WRITEOFFAMTORIG_UOM]			= '$M_100903',
			[WRITEOFF_AMT_SETT]				= 0,
			[WRITEOFFAMTSETT_UOM]			= '$M_100903',
			[WRITEOFF_AMT_USD]				= 0,
			[WRITEOFFAMTUSD_UOM]			= '508706',
			[TRANS_DESC]					= TransDesc,
			[TRANS_REF1]					= TransactionRef1,
			[TRANS_REF2]					= TransactionRef2,
			[SETTL_DUE_DT]					= SettlementDueDate ,
			[WOFF_SETTL_CURR]				= '7064814', -- Uncoded
			[TOT_UNALLOCATED_ORIG]			=  0.00,
			[TOT_UNALLOCATED_ORIG_UOM]		= '$M_100903',
			[TOT_UNALLOCATED_USD]			=  0.00,
			[TOT_UNALLOCATED_USD_UOM]		= '508706',
			[TRANSACTION_LOB]				= lob.BE_ID,
			[TRANSACTION_ASLOB] =   trx.transactionASLOB, 
			[PREALLOCATION_GROUP]			=  '27907336', -- -9999
			[ADJ_ACCT_PERIOD_MONTH]			= mt_acctperiod.month_,
			[TRANSACTIONICPFLAG]			= trx.ICP_Flag,
			[TRANSACTIONICP]				= trx.ICP,
			TXN_PROD_DEPT_CD				= trx.TXN_PROD_DEPT_CD,
			DARWIN_TRX_ID					=trx.DARWIN_TRX_ID,
			COVERAGE						=trx.COVERAGE,
			[UnallocatedTranAmount]	= trx.[UnallocatedTranAmount],
			[UnallocatedTranAmountUSD]	= trx.[UnallocatedTranAmountUSD]	,
			[CededContractLayerCode] = trx.ContractLayerCode,
			[REINSDESIGNATIONCODE1] = trx.[REINSDESIGNATIONCODE1] ,
			[REINSDESIGNATIONCODE2] = trx.[REINSDESIGNATIONCODE2],
			IRSourceCode			
		FROM 
		(SELECT 
		 TREATY_ID = ContractUID 
		,POLICY_SUBID = Convert(varchar(10),'-9999') 
		,CEDEDPREMID = [AUDIT_NBR]-- UNIQUE ID to Identify a Ceded Transaction
		,[PolicyCoverageCode]				= convert(nvarchar(20),'-9999')
		,[RIPolicyCoverageCode] = Convert(Varchar(30),'RI_' + replicate('0',6-len(ContractUID)) + Convert(Varchar(50),ContractUID)  + '_' + Convert(Varchar(50),ContractLayerNumber) /*+ '001001'*/ )
		,[PolicySectionDetailCode]			= convert(nvarchar(20),'-9999')
		,[RIPolicySectionDetailCode]			= Convert(Varchar(30),'RI_' + replicate('0',6-len(ContractUID)) + Convert(Varchar(50),ContractUID)  + '_' + Convert(Varchar(50),ContractLayerNumber) + '001' )
		,[Time_TransactionDate]				= case when month(ProcessingDate) < 10 then '0' else '' end + convert(varchar(2),month(ProcessingDate)) + '/' + case when day(ProcessingDate) < 10 then '0' else '' end + convert(varchar(2),day(ProcessingDate)) + '/' + convert(varchar(4),year(ProcessingDate))  + ' 00:00:00' 
		,[Time_AccountingDate]	=	convert(varchar(4),year(AffiliateBookingPeriodStartDate)) + 'M' + case when month(AffiliateBookingPeriodStartDate ) < 10 then '0' else '' end + convert(varchar(2),month(AffiliateBookingPeriodStartDate)) + 'D' + case when day(AffiliateBookingPeriodStartDate) < 10 then '0' else '' end + convert(varchar(2),day(AffiliateBookingPeriodStartDate))    
		,[Time_ReportingDate]	=	convert(varchar(4),year(AffiliateBookingPeriodStartDate)) + 'M' + case when month(AffiliateBookingPeriodStartDate ) < 10 then '0' else '' end + convert(varchar(2),month(AffiliateBookingPeriodStartDate)) + 'D' + case when day(AffiliateBookingPeriodStartDate) < 10 then '0' else '' end + convert(varchar(2),day(AffiliateBookingPeriodStartDate))    
		,[Time_EntryDate]	= convert(varchar(4),year(ProcessingDate)) + 'M' + case when month(ProcessingDate ) < 10 then '0' else '' end + convert(varchar(2),month(ProcessingDate)) + 'D' + case when day(ProcessingDate) < 10 then '0' else '' end + convert(varchar(2),day(ProcessingDate))  	
		,[Time_AccountedFromDate]	= 
			convert(varchar(4),year(AccountingPeriodStartDate)) + 'M' + case when month(AccountingPeriodStartDate) < 10 then '0' else '' end + convert(varchar(2),month(AccountingPeriodStartDate)) + 'D' + case when day(AccountingPeriodStartDate) < 10 then '0' else '' end + convert(varchar(2),day(AccountingPeriodStartDate))  
		,[Time_AccountedToDate]	= 
			convert(varchar(4),year(AccountingPeriodEndDate)) + 'M' + case when month(AccountingPeriodEndDate) < 10 then '0' else '' end + convert(varchar(2),month(AccountingPeriodEndDate)) + 'D' + case when day(AccountingPeriodEndDate) < 10 then '0' else '' end + convert(varchar(2),day(AccountingPeriodEndDate)) --,[Time_AccountedFromDate]	= 
		,[Time_AccountingPeriod]	= convert(varchar(4),year(AffiliateBookingPeriodEndDate)) + 'M' + case when month(AffiliateBookingPeriodEndDate ) < 10 then '0' else '' end + convert(varchar(2),month(AffiliateBookingPeriodEndDate))  
		,[Time_GeniusTransactionDate]		= convert(varchar(4),year(EffectiveDate)) + 'M' + case when month(EffectiveDate) < 10 then '0' else '' end + convert(varchar(2),month(EffectiveDate)) + 'D' + case when day(EffectiveDate) < 10 then '0' else '' end + convert(varchar(2),day(EffectiveDate))  
		,[Participant_MajorParticipantCode]	= '-9999'
		,[Participant_MinorParticipantCode]	=  OrganizationCode_Part
		,[JournalTypeCode]					= '3' -- premium, 1=csh, 2=jnl, 4=clm
		,[TransactionTypeCode] =  'ADJ'
		,[RevenueCode]	= CededTransactionCode
		,[OrigCurrencyCode] = CAST( CASE CurrencyCode WHEN 'USD' THEN UserAttachment10  ELSE CurrencyCode END as char(3))
		,[GrossRICode]						= '0' -- gross 0=RI
		,[PremiumFlag]						= CASE CededTransactionCode WHEN 'PCMINNETPRM' THEN 'Y' WHEN 'PCMINNETPRMEXP' THEN 'Y' ELSE 'N' END
		,[AccumulationSequence]				= CASE CededTransactionCode WHEN 'PCMINNETPRM' THEN '1' WHEN 'PCMINNETPRMEXP' THEN '1'   ELSE '2' END
	
			,[TransactionAmount]	= cast(round(CASE CurrencyCode 
				WHEN 'USD' THEN 
				CASE UserAttachment10 
					WHEN 'USD' THEN TransactionAmount
					ELSE TransactionAmount*ForeignExchangeRate
				END
				ELSE TransactionAmount END,2) as MONEY) 
				*( CASE CededTransactionCode WHEN 'WP' THEN -1 WHEN 'EPR' THEN -1 ELSE 1 END)
		
			,[TransactionAmountUSD]	= cast(round(CASE CurrencyCode 
				WHEN 'USD' THEN TransactionAmount
				ELSE TransactionAmount/(CASE ForeignExchangeRate WHEN 0 THEN 1 ELSE	ForeignExchangeRate END) END, 2)   as MONEY) 
				*( CASE CededTransactionCode WHEN 'WP' THEN -1 WHEN 'EPR' THEN -1 ELSE 1 END) -- in DRW load PRM Only is being multiplied by -1  

			,[ExchangeRate]						= ForeignExchangeRate
			,[AuditNumber]	= [AUDIT_NBR]-- UNIQUE ID to Identify a Ceded Transaction
		   ,[CededPremiumPercentage]  =  CAST( PremiumRatePercent* LayerPercentage /100 as DECIMAL(18,15))
		   ,[StatsLedgerSeq]	=[AUDIT_NBR]-- UNIQUE ID to Identify a Ceded Transaction
		   ,[EarningsStart]  = '1900-01-01 00:00:00'
			,[EarningsEnd]	  = '1900-01-01 00:00:00' 
			,[TotalEarningDays] = datediff(day,AccountingPeriodStartDate,AccountingPeriodEndDate)
			,[Participant_ShareOfWhole]	= CAST(CASE LayerPercentage WHEN 0 THEN 0 ELSE  ( ParticipationSharePercent /LayerPercentage )*100  END as DECIMAL(18,15))
			,[StatsHeaderSeq]	= [AUDIT_NBR] -- UNIQUE ID to Identify a Ceded Transaction
			,[PayeeCode]	= CAST( '-9999'  as nvarchar(14)) 
			,[ClaimsSectionCode]					= '-9999'
			,[StatsSecSeq]						= '1'
			,[StatsAmtSeq]						= '2'
			,[StatsPostingSeq]					= '1'
			,[OrigBrkrCode]						= '-9999'
			,[TransactionBranchCode]	= '-9999'	
			,[TransactionBrokerCode]	= convert( nvarchar(14), OrganizationCode_Brk )-- get broker code
			,[TransactionInsurerCode]	=  CompanyCode 
			,[TransactionAssuredCode]			=convert( nvarchar(14),InsuredCompanyCode)--'DRA' + TRX.policy_account_number, --get assured
			,[NarrativeGroupCode]				= '-9999'
			,[TransDesc]					= convert( nvarchar(105), CededTransactionCode )--'RI - ' + trx_master.policy_trx_type,
			,[TransactionRef1]	= 	convert( nvarchar(20), ContractLayerCode) 
			,[TransactionRef2]	=   Convert( varchar(25),'Not classified at this level') 
			,[SettlementDueDate]	= CAST (case when month(DueDate) < 10 then '0' else '' end + convert(varchar(2),month(DueDate)) + '/' + case when day(DueDate) < 10 then '0' else '' end + convert(varchar(2),day(DueDate)) + '/' + convert(varchar(4),year(DueDate))   as varchar(10) ) 
			 ,[AllocationStatus] = '2' -- 1/Fully Unallocated, 2/Fully Allocated, 3/Partially Allocated, --03/27
			,[PreAllocationGroup]				= '-9999' 
			,[LineOfBusiness]			= CAST(CoverageLineCode as varchar(10)) 	--lob.LineOfBusinessName,
			,[TransactionASLOB]  = '-9999'	
			,[Time_AdjustedAccountingPeriod]	=  convert(varchar(4),year(AffiliateBookingPeriodEndDate)) + 'M' + case when month(AffiliateBookingPeriodEndDate ) < 10 then '0' else '' end + convert(varchar(2),month(AffiliateBookingPeriodEndDate))   			
			-- 02/08/12 - Set ICP to default values
			,[ICP] = '0.00'
			,[ICP_FLAG] = '-9999'
			,[CededPolicyCode]		=  Convert(Varchar(30),convert(varchar(20),replicate('0',6-len(ContractUID))+Convert(Varchar(50),ContractUID)) + replicate('0',2-len(ContractLayerNumber))+Convert(Varchar(50),ContractLayerNumber)) 
			,[PolicyState]					= convert( nvarchar(6),  GeoLocationOfRisk) 
			,TXN_PROD_DEPT_CD				= CAST(ProductLineCode as varchar(10))
			,DARWIN_TRX_ID  = DARWIN_TRX_ID
			,COVERAGE =rtrim(CoverageSubLineCode) --03/19/2012
			,[UnallocatedTranAmount]	= 0.00
			,[UnallocatedTranAmountUSD]	= 0.00
			,InwardRiskUID = InwardRiskUID
			,ContractLayerCode = ContractLayerCode
			,IRSourceCode = InRiskOriginCode --'MINPRM'
			,[TransactionID]  = [TransactionID] 
			,[DIRECT_MASTER_POLICY] = '7053568'
			,REINSDESIGNATIONCODE1 = UserAttachment8
			,REINSDESIGNATIONCODE2 = UserAttachment9
			FROM [src_procede_db].[dbo].[V_Procede_RI_Premium_TRX_MinCededPrem]
			--WHERE  AffiliateBookingPeriodEndDate > @AccountingPeriod_Date
			WHERE   AffiliateBookingPeriodStartDate = @AccountingPeriod_Date
	)		trx
			inner join [EDW_PREPROD].[dbo].map_time mt_acct on time_accountingdate collate database_default = mt_acct.DAY_CODE 
			inner join [EDW_PREPROD].[dbo].vw_MAP_ORIGINAL_CURRENCY  ccy  ON trx.OrigCurrencyCode collate database_default = ccy.ISO_CODE
			inner join [EDW_PREPROD].[dbo].map_time mt_acctperiod on time_accountingperiod+'D01' collate database_default = mt_acctperiod.DAY_CODE
			inner join [EDW_PREPROD].[dbo].map_time mt_rpt on time_reportingdate collate database_default = mt_rpt.DAY_CODE
			inner join [EDW_PREPROD].[dbo].map_time mt_entry on time_EntryDate collate database_default = mt_entry.DAY_CODE
		    inner join [EDW_PREPROD].[dbo].ATT_REV_CD_EDW rev on trx.[RevenueCode] collate database_default = rev.rev_cd_cd 
			inner join [EDW_PREPROD].[dbo].ATT_TXN_TYPE_EDW tt on trx.transactiontypecode collate database_default = tt.txn_type_cd 
			Inner join [EDW_PREPROD].[dbo].ATT_TXN_BRCH b on b.TXN_BRCH_CD collate database_default = trx.TransactionBranchCode --MapBranch.BranchCode 
			inner join [EDW_PREPROD].[dbo].MAP_TRANSACTION_INSURER_EDW tins on trx.transactioninsurercode collate database_default = tins.transaction_insurer_code 
			inner join [EDW_PREPROD].[dbo].ATT_PART_EDW tp on trx.Participant_MinorParticipantCode collate database_default = tp.PART_CD 
			left outer join [EDW_PREPROD].[dbo].ATT_TRANSACTION_BROKER_EDW tb on 'P' + trx.transactionbrokercode collate database_default = tb.transaction_broker_code AND tb.end_date = '12/31/9999' 
			AND tb.BE_ID LIKE 'RI_%'
			inner join [EDW_PREPROD].[dbo].ATT_ALLOC_STATUS alloc on trx.allocationstatus collate database_default = alloc.alloc_cd 
			inner join [EDW_PREPROD].[dbo].MAP_TRANSACTION_LOB_EDW lob on trx.LineOfBusiness collate database_default = lob.transaction_line_of_busin 
			WHERE  tins.end_date = '12/31/9999'
			AND tp.END_DATE = '12/31/9999' 
			AND tp.BE_ID LIKE 'RI_%'
			AND b.end_date = '12/31/9999'
			AND rev.end_date = '12/31/9999'
			AND tt.end_date = '12/31/9999'
			AND alloc.end_date = '12/31/9999'
			AND lob.end_date = '12/31/9999'
			--OPTION (MAXDOP 8);OPTION (MAXDOP 8);
			
		SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id	
			
	    COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading TDS_DIRECT_UNDERWRITING_PROCEDE_RI between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

