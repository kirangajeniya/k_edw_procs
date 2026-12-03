-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_RI_Tds_Direct_Underwriting_Drw


CREATE PROCEDURE SSIS.usp_DRW_RI_Tds_Direct_Underwriting_Drw
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_DRW_RI_Tds_Direct_Underwriting_Drw
	**		Desc:	add description here



			07/24/2009	rmotiani
			12/13/2012	TP				Add statistics
			1/2/13		rmm				template
			1/30/13		tap				performance tune
			2/13/13		tap				remove stat creation

	**
	**
	******************************************************************************/

    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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
		
			TRUNCATE TABLE EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING_DRW_RI

			INSERT INTO EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING_DRW_RI
			SELECT 
			[AD_ID]							= '19781661',
			[BATCH_ID]						= 'DRRI' + convert(varchar,getdate()-1,112),
			[TRANSACTION_ID]				= AuditNumber, --case when len(AuditNumber) > 10 then left(AuditNumber,'10') else Auditnumber end,
			[TRANSACTION_DATE]				= Time_TransactionDate,
			[TRANSACTION_REF]				= AuditNumber,
			[TRANSACTION_NOTE]				= NULL,
			[SUB_BATCH_ID]					= 'DRRI99999',
			[ORIGINAL_BROKER]				= '7085269', -- uncoded 
			[PAYEE]							= isnull(py.BE_ID,'7065194'),
			[DIRECT_MASTER_POLICY]			= CAST('DSD'  + Policycode + PolicyState as VARCHAR(30)),
			[ACCOUNTING_DAY]				= mt_acct.BE_ID,
			[PARTICIPANT]					= Participant_MinorParticipantCode, 
			[GROSS_RI]						= '486618' , -- RI
			[ACCUMULATION_SEQUENCE] 		= accseq.BE_ID,
			[PREMIUM_FLAG]					= case when premiumflag = 'Y' then '486793' else '7061474' end,
			[ORIG_ORIGINAL_CURRENCY]		= '7065046', -- USD
			[REVENUE_CODE]					= rev.BE_ID,
			[TRANSACTION_TYPE]				= tt.BE_ID,
			[JOURNAL_TYPE]					= jnl.BE_ID,
			[TRANSACTION_BRANCH]			= b.BE_ID,
			[TRANSACTION_AMOUNT]			= CAST(TransactionAmount as MONEY),
			[TRANSACTION_AMOUNT_UOM]		= '$M_100903',
			[TRANSACTION_AMOUNT__USD_]		= CAST(TransactionAmountUSD as MONEY),
			[TRANSACTION_AMOUNT__USD__UOM]	= '508706',
			[FINANCIALS_EXCHANGE_RATE]		= '1.000000000000000',
			[FINANCIALS_EXCHANGE_RATE_UOM]	= '$M_100903',
			[CEDED_PREMIUM_PERCENTAGE]		= CAST(CededPremiumPercentage as DECIMAL(38,15)) ,
			[CEDED_PREMIUM_PERCENTAGE_UOM]	= '$M_100903',
			[SHARE_OF_WHOLE_PERCENT]		=  CAST(CededPremiumPercentage as DECIMAL(38,15)),
			[SHARE_OF_WHOLE_PERCENT_UOM]	= '$M_100903',
			[CLAIM_SECTION]					= '10783162', -- uncoded
			[ACCOUNTING_PERIOD_MONTH]		= mt_acctperiod.month_, -- get month_ column so it returns the day = NOOID
			[REPORTING_DAY]					= mt_rpt.BE_ID,
			[TRANSACTION_DATE_DAY]			= mt_txn.BE_ID,
			[ACCOUNTED_FROM_DAY]			= mt_afrom.BE_ID,
			[ACCOUNTED_TO_DAY]				= mt_ato.BE_ID,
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
			[CEDED_MASTER_POLICY]			= cast('DRI_' + CededPolicyCode as VARCHAR(30)) , -- uncoded
			[TRANSACTION_INSURER]			= tins.BE_ID,
			[TRANSACTION_BROKER]			= tb.BE_ID,
			[TRANSACTION_ASSURED]			= isnull(tass.BE_ID,'22963056'),
			[NARRATIVE]						= '24010831',
			[ALLOCATION_STATUS]				= alloc.BE_ID,
			[CLOSED_AMT_ORIG]				= ClosedAmtOrig,
			[CLOSEDAMTORIG_UOM]				= '$M_100903',
			[CLOSED_AMT_USD]				= ClosedAmtAcct,
			[CLOSEDAMTUSD_UOM]				= '508706',
			[SETTLE_EXC_DIFF_USD]			= SettXDiffUSD,
			[SETTLEEXCDIFFUSD_UOM]			= '508706',
			[TOT_ALLOC_AMT_ORIG]			= TotAllocAmtOrig,
			[TOTALLOCAMTORIG_UOM]			= '$M_100903',
			[TOT_ALLOC_AMT_USD]				= TotAllocAmtUSD,
			[TOTALLOCAMTUSD_UOM]			= '508706',
			[WRITEOFF_AMT_ORIG]				= WriteOffOrig,
			[WRITEOFFAMTORIG_UOM]			= '$M_100903',
			[WRITEOFF_AMT_SETT]				= WriteOffSett,
			[WRITEOFFAMTSETT_UOM]			= '$M_100903',
			[WRITEOFF_AMT_USD]				= WriteOffUSD,
			[WRITEOFFAMTUSD_UOM]			= '508706',
			[TRANS_DESC]					= TransDesc,
			[TRANS_REF1]					= TransactionRef1,
			[TRANS_REF2]					= TransactionRef2,
			[SETTL_DUE_DT]					= SettlementDueDate ,
			[WOFF_SETTL_CURR]				= '7064814', -- Uncoded
			[TOT_UNALLOCATED_ORIG]			= TotUnallocAmtOrig,
			[TOT_UNALLOCATED_ORIG_UOM]		= '$M_100903',
			[TOT_UNALLOCATED_USD]			= TotUnallocAmtUSD,
			[TOT_UNALLOCATED_USD_UOM]		= '508706',
			[TRANSACTION_LOB]				= lob.BE_ID,
			[TRANSACTION_ASLOB]				= aslob.BE_ID,
			[PREALLOCATION_GROUP]			= '27907336', -- -9999
			[ADJ_ACCT_PERIOD_MONTH]			= mt_acctperiod.month_,
			TRANSACTIONICPFLAG				= ICP_Flag,
			TRANSACTIONICP					= ICP,
			FINPRODGROUP					= trx.finprodgroup,
			ReserveGroup					= trx.reservegroup,
			TXN_PROD_DEPT_CD				= trx.TXN_PROD_DEPT_CD,
			DARWIN_TRX_ID					= trx.DARWIN_TRX_ID,
			COVERAGE						= trx.COVERAGE,
			SUBJECTPREMIUM					= trx.SUBJECTPREMIUM
			from edw_staging.dbo.STG_TDS_Financials_DRW_RI trx
			left outer join
			EDW_PREPROD.dbo.att_payee py on py.payee_cd collate database_default = trx.payeecode and py.end_date = '12/31/9999'
			inner join
			EDW_PREPROD.dbo.map_time mt_acct on time_accountingdate collate database_default = mt_acct.DAY_CODE 
			inner join
			EDW_PREPROD.dbo.map_time mt_acctperiod on time_accountingperiod+'D01' collate database_default = mt_acctperiod.DAY_CODE
			inner join
			EDW_PREPROD.dbo.map_time mt_rpt on time_reportingdate collate database_default = mt_rpt.DAY_CODE
			inner join
			EDW_PREPROD.dbo.map_time mt_txn on time_GeniusTransactionDate collate database_default = mt_txn.DAY_CODE
			inner join
			EDW_PREPROD.dbo.map_time mt_afrom on time_AccountedFromDate collate database_default = mt_afrom.DAY_CODE
			inner join
			EDW_PREPROD.dbo.map_time mt_ato on time_AccountedToDate collate database_default = mt_ato.DAY_CODE
			inner join
			EDW_PREPROD.dbo.map_time mt_entry on time_EntryDate collate database_default = mt_entry.DAY_CODE
			inner join
			EDW_PREPROD.dbo.ATT_ACC_SEQ accseq on trx.accumulationsequence collate database_default = accseq.acc_seq_cd  and accseq.end_date = '12/31/9999'
			inner join 
			EDW_PREPROD.dbo.ATT_REV_CD rev on trx.revenuecode collate database_default = rev.rev_cd_cd and rev.end_date = '12/31/9999'
			inner join 
			EDW_PREPROD.dbo.ATT_TXN_TYPE tt on trx.transactiontypecode collate database_default = tt.txn_type_cd and tt.end_date = '12/31/9999'
			inner join 
			EDW_PREPROD.dbo.ATT_JRNL jnl on trx.journaltypecode collate database_default = jnl.jrnl_cd and jnl.end_date = '12/31/9999'
			inner join 
			EDW_PREPROD.dbo.ATT_TXN_BRCH b on trx.TransactionBranchCode collate database_default = b.txn_brch_cd and b.end_date = '12/31/9999'
			inner join 
			EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER tins on trx.transactioninsurercode collate database_default = tins.transaction_insurer_code and tins.end_date = '12/31/9999'
			inner join 
			EDW_PREPROD.dbo.ATT_TRANSACTION_BROKER tb on trx.transactionbrokercode collate database_default = tb.transaction_broker_code and tb.end_date = '12/31/9999'
			left outer join 
			EDW_PREPROD.dbo.ATT_TRANSACTION_ASSURED tass on trx.transactionassuredcode collate database_default = tass.transaction_assured_code and tass.end_date = '12/31/9999'
			inner join 
			EDW_PREPROD.dbo.ATT_ALLOC_STATUS alloc on trx.allocationstatus collate database_default = alloc.alloc_cd and alloc.end_date = '12/31/9999'
			inner join 
			EDW_PREPROD.dbo.ATT_TRANSACTION_LOB lob on trx.LineOfBusinessCode collate database_default = lob.transaction_line_of_busin and lob.end_date = '12/31/9999'
			inner join 
			EDW_PREPROD.dbo.ATT_TRANSACTION_ASLOB aslob on trx.transactionASLOB collate database_default = aslob.transaction_aslob_code and aslob.end_date = '12/31/9999'

		/*Gather info for etl_controller*/
			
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

        SET @vs_user_message = 'Error: Loading destination_table_name between '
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

