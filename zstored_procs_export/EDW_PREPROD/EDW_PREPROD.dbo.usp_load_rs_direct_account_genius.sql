-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_account_genius


CREATE  PROC [dbo].[usp_load_rs_direct_account_genius]
AS
    SET NOCOUNT ON;  
    SET XACT_ABORT ON;  
  
    DECLARE @vs_process_name VARCHAR(100) , -- sproc/process doing the work  
        @vn_last_processed_event_id BIGINT ,
        @vn_max_processed_event_id BIGINT ,
        @vn_max_external_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME , -- run start time  
        @vdt_process_end_datetime DATETIME , -- run end time  
        @vn_rows_processed BIGINT , -- rows inserted  
        @vdt_data_datetime DATETIME , -- data processed up to  
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT;   
  
    SET @vn_error = 0;  
    SET @vs_process_name = 'dbo.usp_load_rs_direct_account_genius';   
  
    SET @vn_rows_processed = 0;  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;  
  
    SELECT  @vn_max_processed_event_id = max_processed_event_id
    FROM    ETL.dbo.etl_controller
    WHERE   process_name = @vs_process_name;  
	
    BEGIN TRY  

        BEGIN TRANSACTION;  
  
 --       DECLARE @vdt_partition_date DATETIME;
 --       SELECT  @vdt_partition_date = current_partition_date
 --       FROM    EDW_PREPROD.dbo.partition_manager
 --       WHERE   table_name = 'ALL';

 --       TRUNCATE TABLE EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT_IN;

 --/*Insert into RSDA_IN, other sources data that was already existing in RSDA table*/
 --        INSERT INTO EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT_IN 
 --           SELECT * FROM EDW_PREPROD.whsusr.RS_DIRECT_ACCOUNT WHERE source_key IN (5,6,7,8,9,10,11,18,17) 
 --           AND accounting_period_date>=(SELECT current_partition_date FROM EDW_PREPROD.dbo.partition_manager);


/*
update [EDW_PREPROD].[dbo].[TDS_ACCOUNT]
        set [ACCOUNTING_DAY] = '132597',
            [ACCOUNTING_PERIOD_MONTH] = '63457',
            [REPORTING_DAY] = '132597'
        WHERE [AuditNumber] in ('3819726',
        '3819727',
        '3819728',
        '3819729',
        '3819742',
        '3819743',
        '3819744',
        '3819745',
        '3819937',
        '3819938')
*/


      --  INSERT  INTO EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT_IN
      --          ( CEDED_MSTR_PLCY_OID ,
      --            DIRECT_MSTR_PLCY_OID ,
      --            ACCT_MSTR_OID ,
      --            ACCOUNTED_FROM_DAY__OID ,
      --            ACCOUNTED_TO_DAY__OID ,
      --            ACCOUNTING_DAY__OID ,
      --            ACCOUNTING_PERIOD_MONTH__ ,
      --            ALLOC_STATUS_OID ,
      --            ENTRY_DATE_DAY__OID ,
      --            GROSS_RI_OID ,
      --            JRNL_OID ,
      --            ORIG_ORIG_CURR_OID ,
      --            PART_OID ,
      --            REPORTING_DAY__OID ,
      --            TRANSACTION_DATE_DAY__OID ,
      --            SETTLEMENT_ORIG_CURR_OID ,
      --            PAYEE_OID ,
      --            TXN_ORIGIN_OID ,
      --            TXN_TYPE_OID ,
      --            TRANSACTION_ASSURED_OID ,
      --            TXN_BRCH_OID ,
      --            TRANSACTION_BROKER_OID ,
      --            TRANSACTION_INSURER_OID ,
      --            NARRATIVE_OID ,
      --            TRANSACTION_LOB_OID ,
      --            TRANSACTION_ASLOB_OID ,
      --            PREALLOCATION_GROUP_OID ,
      --            TRANSACTION_DATE ,
      --            TRANSACTION_REFERENCE ,
      --            TRANS_REF1 ,
      --            TRANS_REF2 ,
      --            AuditNumber ,
      --            StatsLedgerSeq ,
      --            StatsHeaderSeq ,
      --            StatsPostingSeq ,
      --            SettlementDue_DT ,
      --            TransDesc ,
      --            WRITE_OFF_AMT_USD ,
      --            CLSD_AMT_ORIG ,
      --            CLSD_AMT_USD ,
      --            SETTLE_EXC_DIFF_USD ,
      --            TOT_ALLOC_AMT_ORIG ,
      --            TOT_ALLOC_AMT_USD ,
      --            TOT_UNALLOCATED_ORIG ,
      --            TOT_UNALLOCATED_USD ,
      --            WRITE_OFF_AMT_ORIG ,
      --            WRITEOFFAMTSETT,
				  --accounting_period_date,
				  ----[Created_AllocNumber] ,
				  --source_key
			   -- )
      --          SELECT  K0.CEDED_MSTR_PLCY_OID AS CEDED_MSTR_PLCY_OID ,
      --                  K0.DIRECT_MSTR_PLCY_OID AS DIRECT_MSTR_PLCY_OID ,
      --                  K0.ACCT_MSTR_OID AS ACCT_MSTR_OID ,
      --                  K0.ACCOUNTED_FROM_DAY__OID AS ACCOUNTED_FROM_DAY__OID ,
      --                  K0.ACCOUNTED_TO_DAY__OID AS ACCOUNTED_TO_DAY__OID ,
      --                  K0.ACCOUNTING_DAY__OID AS ACCOUNTING_DAY__OID ,
      --                  K0.ACCOUNTING_PERIOD_MONTH__ AS ACCOUNTING_PERIOD_MONTH__ ,
      --                  K0.ALLOC_STATUS_OID AS ALLOC_STATUS_OID ,
      --                  K0.ENTRY_DATE_DAY__OID AS ENTRY_DATE_DAY__OID ,
      --                  K0.GROSS_RI_OID AS GROSS_RI_OID ,
      --                  K0.JRNL_OID AS JRNL_OID ,
      --                  K0.ORIG_ORIG_CURR_OID AS ORIG_ORIG_CURR_OID ,
      --                  K0.PART_OID AS PART_OID ,
      --                  K0.REPORTING_DAY__OID AS REPORTING_DAY__OID ,
      --                  K0.TRANSACTION_DATE_DAY__OID AS TRANSACTION_DATE_DAY__OID ,
      --                  K0.SETTLEMENT_ORIG_CURR_OID AS SETTLEMENT_ORIG_CURR_OID ,
      --                  K0.PAYEE_OID AS PAYEE_OID ,
      --                  K0.TXN_ORIGIN_OID AS TXN_ORIGIN_OID ,
      --                  K0.TXN_TYPE_OID AS TXN_TYPE_OID ,
      --                  K0.TRANSACTION_ASSURED_OID AS TRANSACTION_ASSURED_OID ,
      --                  K0.TXN_BRCH_OID AS TXN_BRCH_OID ,
      --                  K0.TRANSACTION_BROKER_OID AS TRANSACTION_BROKER_OID ,
      --                  K0.TRANSACTION_INSURER_OID AS TRANSACTION_INSURER_OID ,
      --                  K0.NARRATIVE_OID AS NARRATIVE_OID ,
      --                  K0.TRANSACTION_LOB_OID AS TRANSACTION_LOB_OID ,
      --                  K0.TRANSACTION_ASLOB_OID AS TRANSACTION_ASLOB_OID ,
      --                  K0.PREALLOCATION_GROUP_OID AS PREALLOCATION_GROUP_OID ,
      --                  K0.TRANSACTION_DATE AS TRANSACTION_DATE ,
      --                  K0.TRANSACTION_REFERENCE AS TRANSACTION_REFERENCE ,
      --                  K0.TRANS_REF1 AS TRANS_REF1 ,
      --                  K0.TRANS_REF2 AS TRANS_REF2 ,
      --                  K0.AuditNumber AS AuditNumber ,
      --                  K0.StatsLedgerSeq AS StatsLedgerSeq ,
      --                  K0.StatsHeaderSeq AS StatsHeaderSeq ,
      --                  K0.StatsPostingSeq AS StatsPostingSeq ,
      --                  K0.SettlementDue_DT AS SettlementDue_DT ,
      --                  K0.TransDesc AS TransDesc ,
      --                  SUM(K0.WRITE_OFF_AMT_USD) AS WRITE_OFF_AMT_USD ,
      --                  SUM(K0.CLSD_AMT_ORIG) AS CLSD_AMT_ORIG ,
      --                  SUM(K0.CLSD_AMT_USD) AS CLSD_AMT_USD ,
      --                  SUM(K0.SETTLE_EXC_DIFF_USD) AS SETTLE_EXC_DIFF_USD ,
      --                  SUM(K0.TOT_ALLOC_AMT_ORIG) AS TOT_ALLOC_AMT_ORIG ,
      --                  SUM(K0.TOT_ALLOC_AMT_USD) AS TOT_ALLOC_AMT_USD ,
      --                  ISNULL(SUM(K0.CLSD_AMT_ORIG), 0)
      --                  - ISNULL(SUM(K0.TOT_ALLOC_AMT_ORIG), 0)
      --                  - ISNULL(SUM(K0.WRITE_OFF_AMT_ORIG), 0) AS TOT_UNALLOCATED_ORIG ,
      --                  ISNULL(SUM(K0.CLSD_AMT_USD), 0)
      --                  - ISNULL(SUM(K0.TOT_ALLOC_AMT_USD), 0)
      --                  - ISNULL(SUM(K0.WRITE_OFF_AMT_USD), 0)
      --                  - ISNULL(SUM(K0.SETTLE_EXC_DIFF_USD), 0) AS TOT_UNALLOCATED_USD ,
      --                  SUM(K0.WRITE_OFF_AMT_ORIG) AS WRITE_OFF_AMT_ORIG ,
      --                  SUM(K0.WRITEOFFAMTSETT) AS WRITEOFFAMTSETT,
						--accounting_period_date,
						----Created_AllocNumber,
						--source_key
						
      --          FROM    ( SELECT    ISNULL(CASE K1.MSTR_PLCY_3
      --                                       WHEN '$NOOID' THEN NULL
      --                                       ELSE K1.MSTR_PLCY_3
      --                                     END,
      --                                     ISNULL(CASE K1.MSTR_PLCY_2
      --                                              WHEN '$NOOID' THEN NULL
      --                                              ELSE K1.MSTR_PLCY_2
      --                                            END,
      --                                            ISNULL(CASE K1.MSTR_PLCY_1
      --                                                     WHEN '$NOOID'
      --                                                     THEN NULL
      --                                                     ELSE K1.MSTR_PLCY_1
      --                                                   END, K1.MSTR_PLCY))) AS CEDED_MSTR_PLCY_OID ,
      --                              ISNULL(CASE K2.MSTR_PLCY_3
      --                                       WHEN '$NOOID' THEN NULL
      --                                       ELSE K2.MSTR_PLCY_3
      --                                     END,
      --                                     ISNULL(CASE K2.MSTR_PLCY_2
      --                                              WHEN '$NOOID' THEN NULL
      --                                              ELSE K2.MSTR_PLCY_2
      --                                            END,
      --                                            ISNULL(CASE K2.MSTR_PLCY_1
      --                                                     WHEN '$NOOID'
      --                                                     THEN NULL
      --                                                     ELSE K2.MSTR_PLCY_1
      --                                                   END, K2.MSTR_PLCY))) AS DIRECT_MSTR_PLCY_OID ,
      --                              K0.ACCOUNT_MASTER AS ACCT_MSTR_OID ,
      --                              K0.ACCOUNTED_FROM_DAY AS ACCOUNTED_FROM_DAY__OID ,
      --                              K0.ACCOUNTED_TO_DAY AS ACCOUNTED_TO_DAY__OID ,
      --                              K0.ACCOUNTING_DAY AS ACCOUNTING_DAY__OID ,
      --                              K0.ACCOUNTING_PERIOD_MONTH AS ACCOUNTING_PERIOD_MONTH__ ,
      --                              K0.ALLOCATION_STATUS AS ALLOC_STATUS_OID ,
      --                              K0.ENTRY_DATE_DAY AS ENTRY_DATE_DAY__OID ,
      --                              K0.GROSS_RI AS GROSS_RI_OID ,
      --                              K0.JOURNAL_TYPE AS JRNL_OID ,
      --                              K0.ORIG_ORIGINAL_CURRENCY AS ORIG_ORIG_CURR_OID ,
      --                              K0.PARTICIPANT AS PART_OID ,
      --                              K0.REPORTING_DAY AS REPORTING_DAY__OID ,
      --                              K0.TRANSACTION_DATE_DAY AS TRANSACTION_DATE_DAY__OID ,
      --                              K0.SETTLEMENT_ORIGINAL_CURRE1 AS SETTLEMENT_ORIG_CURR_OID ,
      --                              K0.PAYEE AS PAYEE_OID ,
      --                              K0.TRANSACTION_ORIGIN AS TXN_ORIGIN_OID ,
      --                              K0.TRANSACTION_TYPE AS TXN_TYPE_OID ,
      --                              K0.TRANSACTION_ASSURED AS TRANSACTION_ASSURED_OID ,
      --                              K0.TRANSACTION_BRANCH AS TXN_BRCH_OID ,
      --                              K0.TRANSACTION_BROKER AS TRANSACTION_BROKER_OID ,
      --                              K0.TRANSACTION_INSURER AS TRANSACTION_INSURER_OID ,
      --                              K0.NARRATIVE AS NARRATIVE_OID ,
      --                              K0.TRANSACTION_LINE_OF_BUSIN AS TRANSACTION_LOB_OID ,
      --                              K0.TRANSACTION_ASLOB AS TRANSACTION_ASLOB_OID ,
      --                              K0.PREALLOCATION_GROUP AS PREALLOCATION_GROUP_OID ,
      --                              K0.TRANSACTION_DATE AS TRANSACTION_DATE ,
      --                              K0.TRANSACTION_REF AS TRANSACTION_REFERENCE ,
      --                              K0.TRANS_REF1 AS TRANS_REF1 ,
      --                              K0.TRANS_REF2 AS TRANS_REF2 ,
      --                              K0.AuditNumber AS AuditNumber ,
      --                              K0.StatsLedgerSeq AS StatsLedgerSeq ,
      --                              K0.StatsHeaderSeq AS StatsHeaderSeq ,
      --                              K0.StatsPostingSeq AS StatsPostingSeq ,
      --                              K0.SettlementDue_DT AS SettlementDue_DT ,
      --                              K0.TransDesc AS TransDesc ,
      --                              SUM(K0.WRITEOFFAMTUSD) AS WRITE_OFF_AMT_USD ,
      --                              SUM(K0.CLOSEDAMTORIG) AS CLSD_AMT_ORIG ,
      --                              SUM(K0.CLOSEDAMTUSD) AS CLSD_AMT_USD ,
      --                              SUM(K0.SETTLEEXCDIFFUSD) AS SETTLE_EXC_DIFF_USD ,
      --                              SUM(K0.TOTALLOCAMTORIG) AS TOT_ALLOC_AMT_ORIG ,
      --                              SUM(K0.TOTALLOCAMTUSD) AS TOT_ALLOC_AMT_USD ,
      --                              SUM(K0.WRITEOFFAMTORIG) AS WRITE_OFF_AMT_ORIG ,
      --                              SUM(K0.WRITEOFFAMTSETT) AS WRITEOFFAMTSETT,
						--			mtap.K1PERIOD_OF_TIME AS accounting_period_date,
						--			--K0.[Created_AllocNumber] AS Created_AllocNumber,
						--			2 AS source_key -- genius
      --                    FROM      EDW_PREPROD.dbo.TDS_ACCOUNT AS K0
      --                              JOIN EDW_PREPROD.dbo.MAP_POLICY AS K1 ON K0.CEDED_MASTER_POLICY = K1.BE_ID
      --                              JOIN EDW_PREPROD.dbo.MAP_POLICY AS K2 ON K0.DIRECT_MASTER_POLICY = K2.BE_ID
						--			JOIN EDW_PREPROD..MAP_TIME mtap ON k0.ACCOUNTING_PERIOD_MONTH = mtap.BE_ID
      --                    WHERE     K0.AD_ID = '638552'
      --                              AND K1.START_DATE <= GETDATE()
      --                              AND K1.END_DATE > GETDATE()
      --                              AND K2.START_DATE <= GETDATE()
      --                              AND K2.END_DATE > GETDATE()
						--			AND mtap.K1PERIOD_OF_TIME >= @vdt_partition_date
      --                    GROUP BY  ISNULL(CASE K1.MSTR_PLCY_3
      --                                       WHEN '$NOOID' THEN NULL
      --                                       ELSE K1.MSTR_PLCY_3
      --                                     END,
      --                                     ISNULL(CASE K1.MSTR_PLCY_2
      --                                              WHEN '$NOOID' THEN NULL
      --                                              ELSE K1.MSTR_PLCY_2
      --                                            END,
      --                                            ISNULL(CASE K1.MSTR_PLCY_1
      --                                                     WHEN '$NOOID'
      --                                                     THEN NULL
      --                                                     ELSE K1.MSTR_PLCY_1
      --                                                   END, K1.MSTR_PLCY))) ,
      --                              ISNULL(CASE K2.MSTR_PLCY_3
      --                                       WHEN '$NOOID' THEN NULL
      --                                       ELSE K2.MSTR_PLCY_3
      --                                     END,
      --                                     ISNULL(CASE K2.MSTR_PLCY_2
      --                                              WHEN '$NOOID' THEN NULL
      --                                              ELSE K2.MSTR_PLCY_2
      --                                            END,
      --                                            ISNULL(CASE K2.MSTR_PLCY_1
      --                                                     WHEN '$NOOID'
      --                                                     THEN NULL
      --                                                     ELSE K2.MSTR_PLCY_1
      --                                                   END, K2.MSTR_PLCY))) ,
      --                              K0.ACCOUNT_MASTER ,
      --                              K0.ACCOUNTED_FROM_DAY ,
      --                              K0.ACCOUNTED_TO_DAY ,
      --                              K0.ACCOUNTING_DAY ,
      --                              K0.ACCOUNTING_PERIOD_MONTH ,
      --                              K0.ALLOCATION_STATUS ,
      --                              K0.ENTRY_DATE_DAY ,
      --                              K0.GROSS_RI ,
      --                              K0.JOURNAL_TYPE ,
      --                              K0.ORIG_ORIGINAL_CURRENCY ,
      --                              K0.PARTICIPANT ,
      --                              K0.REPORTING_DAY ,
      --                              K0.TRANSACTION_DATE_DAY ,
      --                              K0.SETTLEMENT_ORIGINAL_CURRE1 ,
      --                              K0.PAYEE ,
      --                              K0.TRANSACTION_ORIGIN ,
      --                              K0.TRANSACTION_TYPE ,
      --                              K0.TRANSACTION_ASSURED ,
      --                              K0.TRANSACTION_BRANCH ,
      --                              K0.TRANSACTION_BROKER ,
      --                              K0.TRANSACTION_INSURER ,
      --                              K0.NARRATIVE ,
      --                              K0.TRANSACTION_LINE_OF_BUSIN ,
      --                              K0.TRANSACTION_ASLOB ,
      --                              K0.PREALLOCATION_GROUP ,
      --                              K0.TRANSACTION_DATE ,
      --                              K0.TRANSACTION_REF ,
      --                              K0.TRANS_REF1 ,
      --                              K0.TRANS_REF2 ,
      --                              K0.AuditNumber ,
      --                              K0.StatsLedgerSeq ,
      --                              K0.StatsHeaderSeq ,
      --                              K0.StatsPostingSeq ,
      --                              K0.SettlementDue_DT ,
      --                              K0.TransDesc,
						--			mtap.K1PERIOD_OF_TIME
						--		    --K0.[Created_AllocNumber]

      --                  ) K0
      --          GROUP BY K0.CEDED_MSTR_PLCY_OID ,
      --                  K0.DIRECT_MSTR_PLCY_OID ,
      --                  K0.ACCT_MSTR_OID ,
      --                  K0.ACCOUNTED_FROM_DAY__OID ,
      --                  K0.ACCOUNTED_TO_DAY__OID ,
      --                  K0.ACCOUNTING_DAY__OID ,
      --                  K0.ACCOUNTING_PERIOD_MONTH__ ,
      --                  K0.ALLOC_STATUS_OID ,
      --                  K0.ENTRY_DATE_DAY__OID ,
      --                  K0.GROSS_RI_OID ,
      --                  K0.JRNL_OID ,
      --                  K0.ORIG_ORIG_CURR_OID ,
      --                  K0.PART_OID ,
      --                  K0.REPORTING_DAY__OID ,
      --                  K0.TRANSACTION_DATE_DAY__OID ,
      --                  K0.SETTLEMENT_ORIG_CURR_OID ,
      --                  K0.PAYEE_OID ,
      --                  K0.TXN_ORIGIN_OID ,
      --                  K0.TXN_TYPE_OID ,
      --                  K0.TRANSACTION_ASSURED_OID ,
      --                  K0.TXN_BRCH_OID ,
      --                  K0.TRANSACTION_BROKER_OID ,
      --                  K0.TRANSACTION_INSURER_OID ,
      --                  K0.NARRATIVE_OID ,
      --                  K0.TRANSACTION_LOB_OID ,
      --                  K0.TRANSACTION_ASLOB_OID ,
      --                  K0.PREALLOCATION_GROUP_OID ,
      --                  K0.TRANSACTION_DATE ,
      --                  K0.TRANSACTION_REFERENCE ,
      --                  K0.TRANS_REF1 ,
      --                  K0.TRANS_REF2 ,
      --                  K0.AuditNumber ,
      --                  K0.StatsLedgerSeq ,
      --                  K0.StatsHeaderSeq ,
      --                  K0.StatsPostingSeq ,
      --                  K0.SettlementDue_DT ,
      --                  K0.TransDesc,
						--k0.accounting_period_date,
						----K0.[Created_AllocNumber],
						--source_key
      --  OPTION  ( MAXDOP 8 );

 /*Collect values for the etl_contoller:*/  
        SET @vn_rows_processed = ROWCOUNT_BIG();  
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();  


 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;  
	    
        SET @vn_max_external_event_id = ETL.dbo.get_day_key(GETDATE() - 1);
	    
        SET @vdt_data_datetime = ETL.dbo.get_sql_date(@vn_max_external_event_id);
  
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pn_max_external_event_id = @vn_max_external_event_id,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_processed_event_id;    

        COMMIT TRANSACTION;  
		
        
    END TRY  
    BEGIN CATCH  
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;  
  
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;  
        SET @vn_error = ERROR_NUMBER();  
        SET @vn_error_severity = ERROR_SEVERITY();  
        SET @vn_error_state = ERROR_STATE();  
  
        SET @vs_user_message = 'Error: Loading ' + @vs_process_name
            + ' data between event range '
            + ISNULL(CAST(@vn_max_processed_event_id AS VARCHAR), '0')
            + ' and ' + ISNULL(CAST(GETDATE() AS VARCHAR), 'NULL') + ' .';  
  
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_processed_event_id;  
  
 /*Log the error into the error_log table */  
        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @user_message = @vs_user_message, @status = 0,
            @remedy = 'Contact DB-DW';  
  
 /*Still need to raise the Error back to SQL Agent*/  
        SET @vs_user_message = @vs_user_message + ERROR_MESSAGE();  
        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );  
  
    END CATCH;  



