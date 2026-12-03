-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_account_procede_cash


CREATE PROCEDURE dbo.usp_load_rs_direct_account_procede_cash
AS
	/*****************************************************************************
	**		Name:	dbo.usp_load_rs_direct_account_procede_cash
	**		Desc:	
	**		Tables: 
	**
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**      2024/11/06  V.Savchuk           Using of _IN table(s) removed
	******************************************************************************/

    SET NOCOUNT ON;
	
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
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 

			DECLARE @vdt_partition_datetime DATETIME;
			SELECT  @vdt_partition_datetime = current_partition_date
			FROM    EDW_PREPROD..partition_manager
			WHERE   table_name = 'ALL';

			DROP TABLE IF EXISTS #missingAudit

			;WITH CTE AS
			(
				SELECT DISTINCT
					RDA.AuditNumber 
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT RDA
				WHERE 
					RDA.accounting_period_date >= @vdt_partition_datetime 
					AND RDA.is_procede = 1 
					AND RDA.AuditNumber LIKE 'TLRI-%'			
			)
			SELECT 
				AuditNumber = AuditNumber + '-' + [LedgerTranType] COLLATE DATABASE_DEFAULT
				INTO #missingAudit
			from [EDW_Staging].[Procede].TDS_TransactionLedger_Procede trx
			inner join
				EDW_PREPROD.dbo.map_time mt_acctfrom on [Time_AccountingFrom] collate database_default = mt_acctfrom.DAY_CODE 
			WHERE
				mt_acctfrom.K2PERIOD_OF_TIME >= @vdt_partition_datetime
				AND trx.DIRECT_MSTR_PLCY_OID IS NOT NULL
				AND NOT EXISTS (SELECT TOP 1 * FROM CTE WHERE CTE.AuditNumber COLLATE DATABASE_DEFAULT = trx.AuditNumber + '-' + trx.[LedgerTranType])
			OPTION (RECOMPILE)

        	INSERT INTO EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT (
			    CEDED_MSTR_PLCY_OID,
				DIRECT_MSTR_PLCY_OID,
				ACCT_MSTR_OID,
				ACCOUNTED_FROM_DAY__OID,
				ACCOUNTED_TO_DAY__OID,
				ACCOUNTING_DAY__OID	, 
				ACCOUNTING_PERIOD_MONTH__,
				ALLOC_STATUS_OID,
				ENTRY_DATE_DAY__OID, 
				GROSS_RI_OID, 
				JRNL_OID,
				ORIG_ORIG_CURR_OID, 
				PART_OID, 
				REPORTING_DAY__OID , 
				TRANSACTION_DATE_DAY__OID,
				TRANSACTION_DATE,
				SETTLEMENT_ORIG_CURR_OID, 
				PAYEE_OID, 
				TXN_ORIGIN_OID,
				TXN_TYPE_OID,
				TRANSACTION_ASSURED_OID,
				TXN_BRCH_OID,
				TRANSACTION_BROKER_OID	,
				TRANSACTION_INSURER_OID	,
				NARRATIVE_OID,
				TRANSACTION_LOB_OID,
				TRANSACTION_ASLOB_OID,
				PREALLOCATION_GROUP_OID	,
				TRANSACTION_REFERENCE,
				TRANS_REF1,
				TRANS_REF2,
				AuditNumber	,
				StatsLedgerSeq,
				STATSHEADERSEQ	,
				StatsPostingSeq	,
				SettlementDue_DT,
				TransDesc,
				[WRITE_OFF_AMT_USD] ,
				[CLSD_AMT_ORIG],
				[CLSD_AMT_USD],
				[SETTLE_EXC_DIFF_USD] ,
				[TOT_ALLOC_AMT_ORIG] ,
				[TOT_ALLOC_AMT_USD] ,
				[TOT_UNALLOCATED_ORIG],
				[TOT_UNALLOCATED_USD],
				[WRITE_OFF_AMT_ORIG],
				[WRITEOFFAMTSETT] ,
				[CLSD_AMT_SETT] ,
				[SETTLE_EXC_DIFF_SETT] ,
				[POLICY_SOURCE] ,
				[TRANSACTIONICPFLAG]  ,
				[TRANSACTIONICP]  ,
				PYMNT_TYP_ID ,
				[Bank_Acct_Desc],
				[SETTLEMENT_FXRATE]  ,
				[TRANSACTION_FXRATE],
				is_procede ,
				accounting_period_date ,
				source_key)
			SELECT 
				CEDED_MSTR_PLCY_OID		= trx.CEDED_MSTR_PLCY_OID,
				DIRECT_MSTR_PLCY_OID		= trx.DIRECT_MSTR_PLCY_OID,
				ACCT_MSTR_OID			= '7204009',--uncoded
				ACCOUNTED_FROM_DAY__OID	= mt_acctfrom.BE_ID,
				ACCOUNTED_TO_DAY__OID		= mt_acctto.BE_ID,
				ACCOUNTING_DAY__OID		= mt_acctto.BE_ID, --[Time_AccountingTo]
				ACCOUNTING_PERIOD_MONTH__	= mt_acctperiod.month_,
				ALLOC_STATUS_OID		= alloc.BE_ID,
				ENTRY_DATE_DAY__OID		= mt_entry.BE_ID, --ApprovedDate
				GROSS_RI_OID			= '486622', -- GROS
				JRNL_OID			= jnl.BE_ID,
				ORIG_ORIG_CURR_OID		= currency.BE_ID, 
				PART_OID			= '7061534', -- uncoded, 
				REPORTING_DAY__OID		=  IsNull(mt_issue.BE_ID, '63814') , --08/26/2013 populate with CashItem Issue Date
				TRANSACTION_DATE_DAY__OID	= mt_txn.BE_ID,
				TRANSACTION_DATE            = trx.TransactionDate,
				SETTLEMENT_ORIG_CURR_OID	= bank_ccy.BE_ID, 
				--PAYEE_OID			=  IsNull( payee.BE_ID,'7065194' ), 
				PAYEE_OID			=  IsNull(TRX.PayerPayeeOrgCode,'7065194' ), 
				TXN_ORIGIN_OID			= txnorigin.be_id,--new
				TXN_TYPE_OID			= tt.BE_ID,
				TRANSACTION_ASSURED_OID	= '22963056',-- Uncoded
				TXN_BRCH_OID			= TXN_BRCH_OID
				,TRANSACTION_BROKER_OID	= '22963066',--Uncoded  
				TRANSACTION_INSURER_OID	= ISNULL(tins.BE_ID,'22918111'),
				NARRATIVE_OID			= '24010831',
				TRANSACTION_LOB_OID		= TRANSACTION_LOB_OID,--9999
				TRANSACTION_ASLOB_OID	= TRANSACTION_ASLOB_OID,--not applicable
				PREALLOCATION_GROUP_OID	= '27907336',--not applicable
				TRANSACTION_REFERENCE	= CAST(AuditNumber+'-'+ [LedgerTranType]+ '~' +IsNull(PayerPayeeExternalReferenceNumber, 'N/A') + '~'   AS varchar(255)),
				TRANS_REF1			= TRANS_REF1,
				TRANS_REF2			= 'TL-PROCEDE'+'-'+ [LedgerTranType],
				AuditNumber			= CAST (AuditNumber+'-'+ [LedgerTranType]AS varchar(255)),
				StatsLedgerSeq		= CAST (AuditNumber+'-'+ [LedgerTranType] AS varchar(255)),
				STATSHEADERSEQ		= 0,
				StatsPostingSeq		= 0,
				SettlementDue_DT	= ApprovedDate,
				TransDesc			= [TranDesc],
				[WRITE_OFF_AMT_USD] = 0.00,
				[CLSD_AMT_ORIG]		= [AllocatedAmount],
				[CLSD_AMT_USD]		= [AllocatedAmountUSD],
				[SETTLE_EXC_DIFF_USD] = 0.00,
				[TOT_ALLOC_AMT_ORIG]  = [AllocatedAmount],
				[TOT_ALLOC_AMT_USD] = [AllocatedAmountUSD],
				[TOT_UNALLOCATED_ORIG] = 0.00,
				[TOT_UNALLOCATED_USD] = 0.00,
				[WRITE_OFF_AMT_ORIG] = 0.00,
				[WRITEOFFAMTSETT] = 0.00,
				[CLSD_AMT_SETT]=AppliedCashAmount ,
				[SETTLE_EXC_DIFF_SETT] = 0.00,
				[POLICY_SOURCE] = trx.[POLICY_SOURCE],
				[TRANSACTIONICPFLAG]   = trx.[TRANSACTIONICPFLAG]  ,
				[TRANSACTIONICP] = trx.[TRANSACTIONICP] ,
				PYMNT_TYP_ID = pymnt.BE_ID,
				[BankAccount] = [BankAccount],
				[SETTLEMENT_FXRATE]  = [ForeignExchangeRate_Cash],
				[TRANSACTION_FXRATE]  = [ForeignExchangeRate_Tran],
				1,
				mt_acctfrom.K2PERIOD_OF_TIME,
				trx.source_key
			from [EDW_Staging].[Procede].TDS_TransactionLedger_Procede trx
			inner join
				EDW_PREPROD.dbo.map_time mt_acctfrom on [Time_AccountingFrom] collate database_default = mt_acctfrom.DAY_CODE 
			inner join
				EDW_PREPROD.dbo.map_time mt_acctto on [Time_AccountingTo] collate database_default = mt_acctto.DAY_CODE 
			inner join
				EDW_PREPROD.dbo.map_time mt_acctperiod on time_accountingperiod+'D01' collate database_default = mt_acctperiod.DAY_CODE
			inner join
				EDW_PREPROD.dbo.map_time mt_txn on Time_TransactionDate collate database_default = mt_txn.DAY_CODE
			inner join
				EDW_PREPROD.dbo.map_time mt_entry on time_EntryDate collate database_default = mt_entry.DAY_CODE
			inner join 
				EDW_PREPROD.dbo.ATT_TXN_TYPE_EDW tt on trx.transactiontypecode collate database_default = tt.txn_type_cd and tt.end_date = '12/31/9999'
			inner join 
				EDW_PREPROD.dbo.ATT_JRNL jnl on trx.journaltypecode collate database_default = jnl.jrnl_cd and jnl.end_date = '12/31/9999'
			left outer join 
				EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW tins on trx.[InsurerCode] collate database_default = tins.transaction_insurer_code and tins.end_date = '12/31/9999'
			inner join 
				EDW_PREPROD.dbo.ATT_ALLOC_STATUS alloc on trx.allocationstatus collate database_default = alloc.alloc_cd and alloc.end_date = '12/31/9999'
			inner join
				--[EDW_PREPROD].[dbo].MAP_ORIGINAL_CURRENCY currency on trx.CurrencyCode collate database_default = currency.Old_Orig_curr_cd 
				[EDW_PREPROD].[dbo].vw_MAP_ORIGINAL_CURRENCY currency on trx.CurrencyCode collate database_default = currency.ISO_CODE
			inner join
					EDW_PREPROD.dbo.ATT_TXN_ORIGIN txnorigin on trx.Trans_Origin collate database_default = txnorigin.TXN_ORIGIN_CD and txnorigin.end_date = '12/31/9999'
			INNER JOIN 
					EDW_PREPROD.dbo.ATT_PYMNT_TYP_EDW pymnt ON CASE trx.PaymentMethodCode WHEN  '-9999'THEN trx.PaymentMethodCode ELSE LEFT(trx.PaymentMethodCode,1) END collate database_default = pymnt.PYMNT_TYP_CD and pymnt.end_date = '12/31/9999'
			left outer join
				--EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY bank_ccy on trx.BankAccountCurrencyCode collate database_default = bank_ccy.Old_Orig_curr_cd 
				[EDW_PREPROD].[dbo].vw_MAP_ORIGINAL_CURRENCY  bank_ccy  ON trx.BankAccountCurrencyCode = bank_ccy.ISO_CODE COLLATE DATABASE_DEFAULT
				--left outer join EDW_PREPROD.dbo.ATT_PAYEE_EDW payee ON TRX.[PayerPayeeOrgCode] collate database_default =  payee.Payee_CD and payee.BE_ID like 'RI%'
			left outer join
				EDW_PREPROD.dbo.map_time mt_issue on Time_CashItemIssueDate collate database_default = mt_issue.DAY_CODE
            WHERE  mt_acctfrom.K2PERIOD_OF_TIME >= @vdt_partition_datetime   
				AND CAST (AuditNumber+'-'+[LedgerTranType] AS varchar(255)) COLLATE database_default IN 
				(
					SELECT AuditNumber FROM #missingAudit
				)			

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;	

