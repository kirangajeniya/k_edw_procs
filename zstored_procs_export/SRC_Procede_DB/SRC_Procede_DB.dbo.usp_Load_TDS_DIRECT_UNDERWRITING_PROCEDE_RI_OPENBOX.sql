-- Database: SRC_Procede_DB
-- Schema: dbo
-- Procedure: usp_Load_TDS_DIRECT_UNDERWRITING_PROCEDE_RI_OPENBOX



CREATE PROCEDURE [dbo].[usp_Load_TDS_DIRECT_UNDERWRITING_PROCEDE_RI_OPENBOX]

AS 
	/*****************************************************************************
	**		Name:	dbo.usp_Load_TDS_DIRECT_UNDERWRITING_PROCEDE_RI_OPENBOX
	**		Desc:	Data Source to load Procede staging table [EDW_Preprod].[Procede].[TDS_DIRECT_UNDERWRITING_PROCEDE_RI]
	**              Code was moved from Procede_Outward_RI_Premium.dtsx
	**		Tables: Select from [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI]
	**
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		12/16/2013	Masha Shtaveman		initial verstion
	**      12/09/2015  MAS switched to ORIG_CURR_CD from Old_Orig_curr_cd
	**      12/16/2015  MAS switched to use currency view
  **    08/21/2017	Robert Mc Gonigle Added source_key.
	**	                                AccuRev #3928, Jira #: SD-10884, CCB #: 9099	
	** 09/04/2024 MAS replace ATT_TRANSACTION_LOB  with MAP_TRANSACTION_LOB_EDW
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

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
			DECLARE @stringdate varchar(25) = CONVERT(VARCHAR, GETDATE() - 1, 112) ;
			
			SELECT 
			[AD_ID]							= '19781661',
			[BATCH_ID]						= 'RI' + @stringdate ,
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
			[REPORTING_DAY]					= mt_entry.BE_ID,
			[TRANSACTION_DATE_DAY]			= mt_entry.BE_ID,
			[ACCOUNTED_FROM_DAY]			=cast(  time_AccountedFromDate as varchar(10)) ,
			[ACCOUNTED_TO_DAY]				=cast(  time_AccountedToDate as varchar(10)) ,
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
			[CEDED_MASTER_POLICY]			= cast('RI_' + CededPolicyCode+'001' as VARCHAR(30)) ,
			[TRANSACTION_INSURER]			= tins.BE_ID,
			[TRANSACTION_BROKER]			=CASE trx.transactionbrokercode WHEN  '-9999'THEN '22963066' ELSE tb.BE_ID END, --06/04/2012
			[TRANSACTION_ASSURED] =  CAST (ISNULL(trx.transactionassuredcode, '22963056') AS [varchar](10)),
			[NARRATIVE]						= '24010831',
			[ALLOCATION_STATUS]				= alloc.BE_ID,
			[CLOSED_AMT_ORIG]			=CAST(TransactionAmount - UnallocatedTranAmount as MONEY),
			[CLOSEDAMTORIG_UOM]				= '$M_100903',
			[CLOSED_AMT_USD]			= CAST(TransactionAmountUSD - UnallocatedTranAmountUSD as MONEY),
			[CLOSEDAMTUSD_UOM]				= '508706',
			[SETTLE_EXC_DIFF_USD]			= 0,
			[SETTLEEXCDIFFUSD_UOM]			= '508706',
			[TOT_ALLOC_AMT_ORIG]			= CAST(TransactionAmount - UnallocatedTranAmount  as MONEY),
			[TOTALLOCAMTORIG_UOM]			= '$M_100903',
			[TOT_ALLOC_AMT_USD]			= CAST(TransactionAmountUSD - UnallocatedTranAmountUSD as MONEY),
			[TOTALLOCAMTUSD_UOM]			= '508706',
			[WRITEOFF_AMT_ORIG]				= 0,
			[WRITEOFFAMTORIG_UOM]			= '$M_100903',
			[WRITEOFF_AMT_SETT]				= 0,
			[WRITEOFFAMTSETT_UOM]			= '$M_100903',
			[WRITEOFF_AMT_USD]				= 0,
			[WRITEOFFAMTUSD_UOM]			= '508706',
			[TRANS_DESC]					= TransDesc,
			[TRANS_REF1]					= CAST(TransactionRef2 as nvarchar(20)) ,--opposite reference for openbox only
			[TRANS_REF2]					= CAST(TransactionRef1 as varchar(25)) ,--opposite reference for openbox only
			[SETTL_DUE_DT]					= SettlementDueDate ,
			[WOFF_SETTL_CURR]				= '7064814', -- Uncoded
			[TOT_UNALLOCATED_ORIG]			=  trx.[UnallocatedTranAmount],
			[TOT_UNALLOCATED_ORIG_UOM]		= '$M_100903',
			[TOT_UNALLOCATED_USD]			=  trx.[UnallocatedTranAmountUSD],
			[TOT_UNALLOCATED_USD_UOM]		= '508706',
			[TRANSACTION_LOB]				= lob.BE_ID,
			[TRANSACTION_ASLOB]				= '42668111',	
			[PREALLOCATION_GROUP]			=  '27907336', -- -9999
			[ADJ_ACCT_PERIOD_MONTH]			= mt_acctperiod.month_,
			[TRANSACTIONICPFLAG]			= trx.ICP_Flag,
			[TRANSACTIONICP]				= trx.ICP,
			[FINPRODGROUP]					= trx.finprodgroup,
			ReserveGroup					=trx.reservegroup,
			TXN_PROD_DEPT_CD				= trx.TXN_PROD_DEPT_CD,
			DARWIN_TRX_ID					=trx.DARWIN_TRX_ID,
			COVERAGE						=trx.COVERAGE,
			[UnallocatedTranAmount]	= trx.[UnallocatedTranAmount],
			[UnallocatedTranAmountUSD]	= trx.[UnallocatedTranAmountUSD]	,
			[CededContractLayerCode] = trx.ContractLayerCode,
			[REINSDESIGNATIONCODE1] = trx.[REINSDESIGNATIONCODE1] ,
			[REINSDESIGNATIONCODE2] = trx.[REINSDESIGNATIONCODE2],
			IRSourceCode			= trx.IRSourceCode,
			BUSINESSTYPECODE = trx.BUSINESSTYPECODE,
			PREMIUM_TYPE = trx.PREMIUM_TYPE, --OpenBox only
			SECTION_STATUS = trx.SECTION_STATUS,  --OpenBox only
			[SIGN_LN_PCT]  = trx.[SIGN_LN_PCT],
			[ACTL_SGN_LN_PCT] = trx.[ACTL_SGN_LN_PCT],
			[ACTL_SGN_ORDER_PCT] = trx.[ACTL_SGN_ORDER_PCT],
			[TREATY_CLAWBACK] =trx.[TREATY_CLAWBACK],
			[FAC_CLAWBACK] =trx.[FAC_CLAWBACK],
			[TREATY_CLAWBACK_USD] =trx.[TREATY_CLAWBACK_USD],
			[FAC_CLAWBACK_USD]=trx.[FAC_CLAWBACK_USD],
			SETTLEMENT_ORIG_CURR_OID = trx.SETTLEMENT_ORIG_CURR_OID
			,
			source_key=trx.source_key
			FROM [EDW_Staging].[Procede].[STG_TDS_Financials_Procede_RI] trx
			inner join [EDW_PREPROD].[dbo].map_time mt_acct on time_accountingdate collate database_default = mt_acct.DAY_CODE 
			--inner join [EDW_PREPROD].[dbo].MAP_ORIGINAL_CURRENCY  ccy  ON trx.OrigCurrencyCode collate database_default = ccy.ORIG_CURR_CD			
			inner join [EDW_PREPROD].[dbo].vw_MAP_ORIGINAL_CURRENCY  ccy  ON trx.OrigCurrencyCode collate database_default = ccy.ISO_CODE
			inner join [EDW_PREPROD].[dbo].map_time mt_acctperiod on time_accountingperiod+'D01' collate database_default = mt_acctperiod.DAY_CODE
			inner join [EDW_PREPROD].[dbo].map_time mt_entry on time_EntryDate collate database_default = mt_entry.DAY_CODE
			inner join [EDW_PREPROD].[dbo].ATT_REV_CD_EDW rev on trx.revenuecode collate database_default = rev.rev_cd_cd 
			inner join [EDW_PREPROD].[dbo].ATT_TXN_TYPE_EDW tt on trx.transactiontypecode collate database_default = tt.txn_type_cd 
			inner join [EDW_PREPROD].[dbo].MAP_TRANSACTION_INSURER_EDW tins on trx.transactioninsurercode collate database_default = tins.transaction_insurer_code 
			inner join [EDW_PREPROD].[dbo].ATT_PART_EDW tp on trx.Participant_MinorParticipantCode collate database_default = tp.PART_CD 
			left outer join [EDW_PREPROD].[dbo].ATT_TRANSACTION_BROKER_EDW tb on 'P' + trx.transactionbrokercode collate database_default = tb.transaction_broker_code AND tb.end_date = '12/31/9999' 
			AND tb.BE_ID LIKE 'RI_%'
			inner join [EDW_PREPROD].[dbo].ATT_ALLOC_STATUS alloc on trx.allocationstatus collate database_default = alloc.alloc_cd 
		--	inner join [EDW_PREPROD].[dbo].ATT_TRANSACTION_LOB lob on trx.LineOfBusiness collate database_default = lob.transaction_line_of_busin 
			inner join [EDW_PREPROD].[dbo].MAP_TRANSACTION_LOB_EDW lob on trx.LineOfBusiness collate database_default = lob.transaction_line_of_busin 
			WHERE IRSourceCode = 'OBOX'
			AND rev.end_date = '12/31/9999'
			AND tt.end_date = '12/31/9999'
			AND tins.end_date = '12/31/9999'
			AND tp.END_DATE = '12/31/9999' 
			AND tp.BE_ID LIKE 'RI_%'
			AND alloc.end_date = '12/31/9999'
			AND lob.end_date = '12/31/9999'
			OPTION (MAXDOP 8);
			
			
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

