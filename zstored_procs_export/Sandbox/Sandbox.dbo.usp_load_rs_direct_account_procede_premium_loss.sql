-- Database: Sandbox
-- Schema: dbo
-- Procedure: usp_load_rs_direct_account_procede_premium_loss



CREATE PROCEDURE [dbo].[usp_load_rs_direct_account_procede_premium_loss]
AS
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

	
	--	DELETE FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT_IN  WHERE AuditNumber LIKE 'TRI-%'

		--SELECT * INTO Sandbox..before_premium FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_IN

		INSERT INTO EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT (CEDED_MSTR_PLCY_OID ,
       DIRECT_MSTR_PLCY_OID ,
       ACCT_MSTR_OID ,
       ACCOUNTED_FROM_DAY__OID ,
       ACCOUNTED_TO_DAY__OID ,
       ACCOUNTING_DAY__OID ,
       ACCOUNTING_PERIOD_MONTH__ ,
       ALLOC_STATUS_OID ,
       ENTRY_DATE_DAY__OID ,
       GROSS_RI_OID ,
       JRNL_OID ,
       ORIG_ORIG_CURR_OID ,
       PART_OID ,
       REPORTING_DAY__OID ,
       TRANSACTION_DATE_DAY__OID ,
       SETTLEMENT_ORIG_CURR_OID ,
       PAYEE_OID ,
       TXN_ORIGIN_OID ,
       TXN_TYPE_OID ,
       TRANSACTION_ASSURED_OID ,
       TXN_BRCH_OID ,
       TRANSACTION_BROKER_OID ,
       TRANSACTION_INSURER_OID ,
       NARRATIVE_OID ,
       TRANSACTION_LOB_OID ,
       TRANSACTION_ASLOB_OID ,
       PREALLOCATION_GROUP_OID ,
       TRANSACTION_DATE ,
       TRANSACTION_REFERENCE ,
       TRANS_REF1 ,
       TRANS_REF2 ,
       AuditNumber ,
       StatsLedgerSeq ,
       StatsHeaderSeq ,
       StatsPostingSeq ,
       SettlementDue_DT ,
       TransDesc ,
       WRITE_OFF_AMT_USD ,
       CLSD_AMT_ORIG ,
       CLSD_AMT_USD ,
       SETTLE_EXC_DIFF_USD ,
       TOT_ALLOC_AMT_ORIG ,
       TOT_ALLOC_AMT_USD ,
       TOT_UNALLOCATED_ORIG ,
       TOT_UNALLOCATED_USD ,
       WRITE_OFF_AMT_ORIG ,
       WRITEOFFAMTSETT ,
       POLICY_SOURCE ,
       TRANSACTIONICP ,
       TRANSACTIONICPFLAG ,
       [TRANSACTION_FXRATE],
       is_procede ,
       accounting_period_date)
        
		SELECT  [CEDED_MSTR_PLCY_OID] = CONVERT(VARCHAR(30), [CEDED_MSTR_PLCY_OID]) ,
                [DIRECT_MSTR_PLCY_OID] = CONVERT(VARCHAR(30), [DIRECT_MSTR_PLCY_OID]) ,

                [ACCT_MSTR_OID] = CAST (CASE TRANSACTION_BROKER_OID
                                          WHEN '22963066' THEN [PART_OID]
                                          ELSE TRANSACTION_BROKER_OID + 'BR'
                                        END + ISNULL(acctbr.ACCT_BRCH_CD, '') AS VARCHAR(25)) ,
                [ACCOUNTED_FROM_DAY__OID] = [ACCOUNTED_FROM_DAY__OID] ,
                [ACCOUNTED_TO_DAY__OID] = [ACCOUNTED_TO_DAY__OID] ,
                [ACCOUNTING_DAY__OID] = [ACCOUNTING_DAY__OID] ,
                [ACCOUNTING_PERIOD_MONTH__] = [ACCOUNTING_PERIOD_MONTH__] ,
                [ALLOC_STATUS_OID] = [ALLOC_STATUS_OID] ,
                [ENTRY_DATE_DAY__OID] = [ENTRY_DATE_DAY__OID] ,
                [GROSS_RI_OID] = [GROSS_RI_OID] ,
                [JRNL_OID] = [JRNL_OID] ,
                [ORIG_ORIG_CURR_OID] = [ORIG_ORIG_CURR_OID] ,
                [PART_OID] = CONVERT(VARCHAR(10), [PART_OID]) ,
                [REPORTING_DAY__OID] = [REPORTING_DAY__OID] ,
                [TRANSACTION_DATE_DAY__OID] = [TRANSACTION_DATE_DAY__OID] ,
                [SETTLEMENT_ORIG_CURR_OID] = TDS.[SETTLEMENT_ORIG_CURR_OID] ,
                [PAYEE_OID] = [PAYEE_OID] , --06/14/2012
                [TXN_ORIGIN_OID] = '$NOOID' ,
                [TXN_TYPE_OID] = [TXN_TYPE_OID] ,
                [TRANSACTION_ASSURED_OID] = [TRANSACTION_ASSURED_OID] ,
                [TXN_BRCH_OID] = [TXN_BRCH_OID] ,
                [TRANSACTION_BROKER_OID] = [TRANSACTION_BROKER_OID] ,
                [TRANSACTION_INSURER_OID] = [TRANSACTION_INSURER_OID] ,
                [NARRATIVE_OID] = [NARRATIVE_OID] ,
                [TRANSACTION_LOB_OID] = [TRANSACTION_LOB_OID] ,
                [TRANSACTION_ASLOB_OID] = [TRANSACTION_ASLOB_OID] ,
                [PREALLOCATION_GROUP_OID] = [PREALLOCATION_GROUP_OID] ,
                [TRANSACTION_DATE] = TRX.[TRANSACTION_DATE] ,
                [TRANSACTION_REFERENCE] = [TRANSACTION_REFERENCE] ,
                [TRANS_REF1] = TDS.CededContractLayerCode ,
                [TRANS_REF2] = CASE TDS.[IRSourceCode]
                                 WHEN 'OBOX' THEN TRX.[TRANS_REF1]
                                 ELSE TRX.[TRANS_REF2]
                               END ,
                [AuditNumber] = TRX.AUDIT_NBR ,
                [StatsLedgerSeq] = TRX.[StatsLedgerSeq] ,
                [StatsHeaderSeq] = TRX.[STATSHEADERSEQ] ,
                [StatsPostingSeq] = TRX.[StatsPostingSeq] ,
                [SettlementDue_DT] = TRX.[SETTL_DUE_DT] ,
                [TransDesc] = TRX.[TRANS_DESC] ,
                [WRITE_OFF_AMT_USD] = 0.00 ,
                [CLSD_AMT_ORIG] = TRX.[TRANSACTION_AMOUNT]
                - [UnallocatedTranAmount] ,
                [CLSD_AMT_USD] = TRX.[TRANSACTION_AMOUNT__USD_]
                - [UnallocatedTranAmountUSD] ,
                [SETTLE_EXC_DIFF_USD] = 0.00 ,
                [TOT_ALLOC_AMT_ORIG] = TRX.[TRANSACTION_AMOUNT]
                - [UnallocatedTranAmount] ,
                [TOT_ALLOC_AMT_USD] = TRX.[TRANSACTION_AMOUNT__USD_]
                - [UnallocatedTranAmountUSD] ,
                [TOT_UNALLOCATED_ORIG] = [UnallocatedTranAmount] ,
                [TOT_UNALLOCATED_USD] = [UnallocatedTranAmountUSD] ,
                [WRITE_OFF_AMT_ORIG] = 0.00 ,
                [WRITEOFFAMTSETT] = 0.00 ,
                [POLICY_SOURCE] = CASE TDS.[IRSourceCode]
                                    WHEN 'OBOX' THEN 'OPENBOX'
                                    ELSE TDS.[IRSourceCode]
                                  END ,
                [TRANSACTIONICP] = TRX.[TRANSACTIONICP] ,
                [TRANSACTIONICPFLAG] = TRX.[TRANSACTIONICPFLAG] ,
                [TRANSACTION_FXRATE] = TDS.[FINANCIALS_EXCHANGE_RATE],
				is_procede = TRX.is_procede,
				accounting_period_date = TRX.accounting_period_date
		FROM    [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] TRX
                JOIN Sandbox.[Procede].[TDS_DIRECT_UNDERWRITING_PROCEDE_RI] TDS ON TRX.AUDIT_NBR = TDS.AUDIT_NBR collate SQL_Latin1_General_CP1_CI_AS
                JOIN EDW_PREPROD.dbo.ATT_TXN_BRCH br ON TRX.TXN_BRCH_OID = br.BE_ID collate SQL_Latin1_General_CP1_CI_AS
                                                        AND br.END_DATE = '9999-12-31 00:00:00.000'
                LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_ACCT_BRCH acctbr ON CASE
                                                              WHEN br.TXN_BRCH_CD = 'AUS'
                                                              THEN 'AUSTRAL'
                                                              ELSE br.TXN_BRCH_CD
                                                              END = acctbr.ACCT_BRCH_CD
                                                              AND acctbr.END_DATE = '9999-12-31 00:00:00.000'
        WHERE   TRX.AUDIT_NBR LIKE 'TRI%'
			
			
			
			--losses
			    INSERT  INTO EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT
(CEDED_MSTR_PLCY_OID ,
       DIRECT_MSTR_PLCY_OID ,
       ACCT_MSTR_OID ,
       ACCOUNTED_FROM_DAY__OID ,
       ACCOUNTED_TO_DAY__OID ,
       ACCOUNTING_DAY__OID ,
       ACCOUNTING_PERIOD_MONTH__ ,
       ALLOC_STATUS_OID ,
       ENTRY_DATE_DAY__OID ,
       GROSS_RI_OID ,
       JRNL_OID ,
       ORIG_ORIG_CURR_OID ,
       PART_OID ,
       REPORTING_DAY__OID ,
       TRANSACTION_DATE_DAY__OID ,
       SETTLEMENT_ORIG_CURR_OID ,
       PAYEE_OID ,
       TXN_ORIGIN_OID ,
       TXN_TYPE_OID ,
       TRANSACTION_ASSURED_OID ,
       TXN_BRCH_OID ,
       TRANSACTION_BROKER_OID ,
       TRANSACTION_INSURER_OID ,
       NARRATIVE_OID ,
       TRANSACTION_LOB_OID ,
       TRANSACTION_ASLOB_OID ,
       PREALLOCATION_GROUP_OID ,
       TRANSACTION_DATE ,
       TRANSACTION_REFERENCE ,
       TRANS_REF1 ,
       TRANS_REF2 ,
       AuditNumber ,
       StatsLedgerSeq ,
       StatsHeaderSeq ,
       StatsPostingSeq ,
       SettlementDue_DT ,
       TransDesc ,
       WRITE_OFF_AMT_USD ,
       CLSD_AMT_ORIG ,
       CLSD_AMT_USD ,
       SETTLE_EXC_DIFF_USD ,
       TOT_ALLOC_AMT_ORIG ,
       TOT_ALLOC_AMT_USD ,
       TOT_UNALLOCATED_ORIG ,
       TOT_UNALLOCATED_USD ,
       WRITE_OFF_AMT_ORIG ,
       WRITEOFFAMTSETT ,
       POLICY_SOURCE ,
       TRANSACTIONICP ,
       TRANSACTIONICPFLAG ,
	   pymnt_typ_id ,
       TRANSACTION_FXRATE ,
       is_procede ,
       accounting_period_date)
                SELECT  [CEDED_MSTR_PLCY_OID] = CONVERT(VARCHAR(30), [CEDED_MSTR_PLCY_OID]) ,
                        [DIRECT_MSTR_PLCY_OID] = [DIRECT_MSTR_PLCY_OID] ,

 --04/11/2013 Account Master with Branch
                        [ACCT_MSTR_OID] = CAST (CASE TRANSACTION_BROKER_OID
                                                  WHEN '22963066'
                                                  THEN [PART_OID]
                                                  ELSE TRANSACTION_BROKER_OID
                                                       + 'BR'
                                                END
                        + ISNULL(acctbr.ACCT_BRCH_CD, '') AS VARCHAR(25)) ,
                        [ACCOUNTED_FROM_DAY__OID] = [ACCOUNTED_FROM_DAY__OID] ,
                        [ACCOUNTED_TO_DAY__OID] = [ACCOUNTED_TO_DAY__OID] ,
                        [ACCOUNTING_DAY__OID] = [ACCOUNTING_DAY__OID] ,
                        [ACCOUNTING_PERIOD_MONTH__] = [ACCOUNTING_PERIOD_MONTH__] ,
                        [ALLOC_STATUS_OID] = [ALLOC_STATUS_OID] ,
                        [ENTRY_DATE_DAY__OID] = [ENTRY_DATE_DAY__OID] ,
                        [GROSS_RI_OID] = [GROSS_RI_OID] ,
                        [JRNL_OID] = [JRNL_OID] ,
                        [ORIG_ORIG_CURR_OID] = [ORIG_ORIG_CURR_OID] ,
                        [PART_OID] = CONVERT(VARCHAR(10), [PART_OID]) ,
                        [REPORTING_DAY__OID] = [REPORTING_DAY__OID] ,
                        [TRANSACTION_DATE_DAY__OID] = [TRANSACTION_DATE_DAY__OID] ,
                        [SETTLEMENT_ORIG_CURR_OID] = [SETTLEMENT_ORIG_CURR_OID] ,
                        [PAYEE_OID] = [PAYEE_OID] , --06/14/12
                        [TXN_ORIGIN_OID] = '$NOOID' ,
                        [TXN_TYPE_OID] = [TXN_TYPE_OID] ,
                        [TRANSACTION_ASSURED_OID] = [TRANSACTION_ASSURED_OID] ,
                        [TXN_BRCH_OID] = [TXN_BRCH_OID] ,
                        [TRANSACTION_BROKER_OID] = [TRANSACTION_BROKER_OID] ,
                        [TRANSACTION_INSURER_OID] = [TRANSACTION_INSURER_OID] ,
                        [NARRATIVE_OID] = [NARRATIVE_OID] ,
                        [TRANSACTION_LOB_OID] = [TRANSACTION_LOB_OID] ,
                        [TRANSACTION_ASLOB_OID] = [TRANSACTION_ASLOB_OID] ,
                        [PREALLOCATION_GROUP_OID] = [PREALLOCATION_GROUP_OID] ,
                        [TRANSACTION_DATE] = TRX.[TRANSACTION_DATE] ,
                        [TRANSACTION_REFERENCE] = [TRANSACTION_REFERENCE] ,
                        [TRANS_REF1] = TCPR.ContractLayerCode ,
                        [TRANS_REF2] = TRX.[TRANS_REF2] ,
                        [AuditNumber] = TRX.AUDIT_NBR ,
                        [StatsLedgerSeq] = TRX.[StatsLedgerSeq] ,
                        [StatsHeaderSeq] = TRX.[STATSHEADERSEQ] ,
                        [StatsPostingSeq] = TRX.[StatsPostingSeq] ,
                        [SettlementDue_DT] = TRX.[SETTL_DUE_DT] ,
                        [TransDesc] = TRX.[TRANS_DESC] ,
                        [WRITE_OFF_AMT_USD] = 0.00 ,
                        [CLSD_AMT_ORIG] = TRX.[CLSD_AMT_ORIG] , --04/10/2014
                        [CLSD_AMT_USD] = TRX.[CLSD_AMT_USD] , --04/10/2014
                        [SETTLE_EXC_DIFF_USD] = 0.00 ,
                        [TOT_ALLOC_AMT_ORIG] = TRX.[TOT_ALLOC_AMT_ORIG] , --04/10/2014
                        [TOT_ALLOC_AMT_USD] = TRX.[TOT_ALLOC_AMT_USD] , --04/10/2014
                        [TOT_UNALLOCATED_ORIG] = [TOT_UNALLOCATED_ORIG] , --04/10/2014
                        [TOT_UNALLOCATED_USD] = [TOT_UNALLOCATED_USD] , --04/10/2014
                        [WRITE_OFF_AMT_ORIG] = 0.00 ,
                        [WRITEOFFAMTSETT] = 0.00 ,
                        [POLICY_SOURCE] = TCPR.IRSourceCode ,
                        [TRANSACTIONICP] = TRX.[TRANSACTIONICP] ,
                        [TRANSACTIONICPFLAG] = TRX.[TRANSACTIONICPFLAG] ,
						pymnt_typ_id = '11826249',
                        CLAIMTRANSACTIONFXRATE = CAST(TCPR.CLAIMTRANSACTIONFXRATE AS DECIMAL(38,
                                                              15)),
						TRX.is_procede,
						TRX.accounting_period_date
                FROM    [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] TRX
                        JOIN SandBox.Procede.TDS_CLAIM_PROCEDE_RI TCPR ON TCPR.TRANSACTION_ID = TRX.TRANSACTION_REFERENCE COLLATE DATABASE_DEFAULT
                        JOIN EDW_PREPROD.dbo.ATT_TXN_BRCH br ON TRX.TXN_BRCH_OID = br.BE_ID collate SQL_Latin1_General_CP1_CI_AS
                                                              AND br.END_DATE = '9999-12-31 00:00:00.000'
                        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_ACCT_BRCH acctbr ON CASE
                                                              WHEN br.TXN_BRCH_CD = 'AUS'
                                                              THEN 'AUSTRAL'
                                                              ELSE br.TXN_BRCH_CD
                                                              END = acctbr.ACCT_BRCH_CD
                                                              AND acctbr.END_DATE = '9999-12-31 00:00:00.000'
                WHERE   TRX.AUDIT_NBR LIKE 'TRIP-%' 
    			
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


