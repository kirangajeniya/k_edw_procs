-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_RS_direct_account_alloc_genius_edw_2


CREATE PROCEDURE [dbo].[usp_load_RS_direct_account_alloc_genius_edw_2]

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

    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
        
    SET @vn_rows_processed = 0;  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;  
  
    SELECT  @vn_max_processed_event_id = max_processed_event_id
    FROM    ETL.dbo.etl_controller
    WHERE   process_name = @vs_process_name;  

    BEGIN TRY  
        BEGIN TRANSACTION;  

		--list the new audit numbers to load into RS--
		--SELECT DISTINCT TDS.audit_number
  --      INTO #missing_rs_audit_numbers
  --      FROM 
		--	EDW_PREPROD.edw2.TDS_Account_Allocation TDS 
		--	LEFT OUTER JOIN EDW_PREPROD.WHSUSR.RS_Direct_Account_Alloc RSDA ON 
		--		TDS.audit_number COLLATE DATABASE_DEFAULT =RSDA.audit_number 
		--		AND RSDA.auditnumber NOT LIKE 'TLRI%'
  --      WHERE 
  --          TDS.INSERT_DATETIME > GETDATE() - 14 
		--	AND RSDA.SOURCE_KEY IS NULL

  --      CREATE UNIQUE NONCLUSTERED INDEX audit_number_temp
  --      ON #missing_rs_audit_numbers (audit_number);

		SELECT AuditNumber,
		CAST(CAST(TDS.StatsLedgerSeq AS VARCHAR(25))+'/'+ CAST(TDS.StatsPostingAmtSeq AS VARCHAR(10)) AS VARCHAR(35))  AS ExistingStatLedgerSeq
		INTO #ExistingStatLedgerSeq
		FROM EDW_STAGING.Genius.[TDS_Account_Allocation] STG
			 JOIN EDW_PREPROD.edw2.TDS_ACCOUNT_ALLOCATION TDS 
				ON STG.StatsLedgerSeq = TDS.StatsLedgerSeq AND STG.StatsPostingAmtSeq = TDS.StatsPostingAmtSeq;	

		--SELECT Alloc.* --COUNT(*) 
		DELETE Alloc
		FROM EDW_PREPROD.WHSUSR.RS_Direct_Account_Alloc Alloc WHERE AuditNumber IN (
				SELECT AuditNumber FROM #ExistingStatLedgerSeq
		);

        INSERT  INTO EDW_PREPROD.WHSUSR.RS_Direct_Account_Alloc
                ( ALLOC_BAL_LEVEL_OID ,
                  ACCNT_PERIOD_MONTH_OID ,
                  ALLOCATION_DAY__OID ,
                  ALLOC_MTHD_OID ,
                  ALLOC_SESS_STS_OID ,
                  ALLOC_SRC_OID ,
                  ENT_USR_OID ,
                  ENTRY_DATE_DAY__OID ,
                  GROSS_RI_OID ,
                  ORIG_ORIG_CURR_OID ,
                  PAID_AMT_OID ,
                  SETT_COMP_OID ,
                  SETTLEMENT_ORIG_CURR_OID ,
                  TRANSACTION_DATE ,
                  TRANSACTION_REFERENCE ,
                  StatsLedgerSeq ,
                  StatsPostingAmtSeq ,
                  AllocationNumber ,
                  AllocationReversable ,
                  NARRATIVEGROUPCODE ,
                  ReversalAllocationNumber ,
                  AuditNumber ,
                  AccountToBaseRate ,
                  ACCOUNTTOBASEOPERATOR ,
                  ORIGINALTOBASERATE ,
                  ORIGINALTOBASEOPERATOR ,
                  SettlementToBaseRate ,
                  SettlementToBaseOperator ,
                  SETTLE_EXC_DIFF_USD ,
                  ALLOC_AMT_ORIG ,
                  ALLOC_AMT_SETT ,
                  ALLOC_AMT_USD ,
                  ENDING_BAL_ORIG ,
                  ENDING_BAL_SETT ,
                  ENDING_BAL_USD ,
                  OPEN_AMT_ORIG ,
                  OPEN_AMT_SETT ,
                  OPEN_AMT_USD ,
                  REC_AMT_ORIG ,
                  REC_AMT_SETT ,
                  REC_AMT_USD,
				  AUDIT_NUMBER,
				  SOURCE_KEY
			    )
                SELECT  K0.ALLOC_BAL_LEVEL_OID AS ALLOC_BAL_LEVEL_OID ,
                        K0.ACCNT_PERIOD_MONTH_OID AS ACCNT_PERIOD_MONTH_OID ,
                        K0.ALLOCATION_DAY__OID AS ALLOCATION_DAY__OID ,
                        K0.ALLOC_MTHD_OID AS ALLOC_MTHD_OID ,
                        K0.ALLOC_SESS_STS_OID AS ALLOC_SESS_STS_OID ,
                        K0.ALLOC_SRC_OID AS ALLOC_SRC_OID ,
                        K0.ENT_USR_OID AS ENT_USR_OID ,
                        K0.ENTRY_DATE_DAY__OID AS ENTRY_DATE_DAY__OID ,
                        K0.GROSS_RI_OID AS GROSS_RI_OID ,
                        K0.ORIG_ORIG_CURR_OID AS ORIG_ORIG_CURR_OID ,
                        K0.PAID_AMT_OID AS PAID_AMT_OID ,
                        K0.SETT_COMP_OID AS SETT_COMP_OID ,
                        K0.SETTLEMENT_ORIG_CURR_OID AS SETTLEMENT_ORIG_CURR_OID ,
                        K0.TRANSACTION_DATE AS TRANSACTION_DATE ,
                        K0.TRANSACTION_REFERENCE AS TRANSACTION_REFERENCE ,
                        K0.StatsLedgerSeq AS StatsLedgerSeq ,
                        K0.StatsPostingAmtSeq AS StatsPostingAmtSeq ,
                        K0.AllocationNumber AS AllocationNumber ,
                        K0.AllocationReversable AS AllocationReversable ,
                        K0.NARRATIVEGROUPCODE AS NARRATIVEGROUPCODE ,
                        K0.ReversalAllocationNumber AS ReversalAllocationNumber ,
                        K0.AuditNumber AS AuditNumber ,
                        K0.AccountToBaseRate AS AccountToBaseRate ,
                        K0.ACCOUNTTOBASEOPERATOR AS ACCOUNTTOBASEOPERATOR ,
                        K0.ORIGINALTOBASERATE AS ORIGINALTOBASERATE ,
                        K0.ORIGINALTOBASEOPERATOR AS ORIGINALTOBASEOPERATOR ,
                        K0.SettlementToBaseRate AS SettlementToBaseRate ,
                        K0.SettlementToBaseOperator AS SettlementToBaseOperator ,
                        SUM(K0.SETTLE_EXC_DIFF_USD) AS SETTLE_EXC_DIFF_USD ,
                        SUM(K0.ALLOC_AMT_ORIG) AS ALLOC_AMT_ORIG ,
                        SUM(K0.ALLOC_AMT_SETT) AS ALLOC_AMT_SETT ,
                        SUM(K0.ALLOC_AMT_USD) AS ALLOC_AMT_USD ,
                        ISNULL(SUM(K0.OPEN_AMT_ORIG), 0)
                        + ISNULL(SUM(K0.ALLOC_AMT_ORIG), 0) AS ENDING_BAL_ORIG ,
                        ISNULL(SUM(K0.OPEN_AMT_SETT), 0)
                        + ISNULL(SUM(K0.ALLOC_AMT_SETT), 0) AS ENDING_BAL_SETT ,
                        ISNULL(SUM(K0.OPEN_AMT_USD), 0)
                        + ISNULL(SUM(K0.ALLOC_AMT_USD), 0)
                        + ISNULL(SUM(K0.SETTLE_EXC_DIFF_USD), 0) AS ENDING_BAL_USD ,
                        SUM(K0.OPEN_AMT_ORIG) AS OPEN_AMT_ORIG ,
                        SUM(K0.OPEN_AMT_SETT) AS OPEN_AMT_SETT ,
                        SUM(K0.OPEN_AMT_USD) AS OPEN_AMT_USD ,
                        ISNULL(SUM(K0.OPEN_AMT_ORIG), 0)
                        - ISNULL(SUM(K0.ALLOC_AMT_ORIG), 0) AS REC_AMT_ORIG ,
                        ISNULL(SUM(K0.OPEN_AMT_SETT), 0)
                        - ISNULL(SUM(K0.ALLOC_AMT_SETT), 0) AS REC_AMT_SETT ,
                        ISNULL(SUM(K0.OPEN_AMT_USD), 0)
                        - ISNULL(SUM(K0.ALLOC_AMT_USD), 0) AS REC_AMT_USD,
						K0.AUDIT_NUMBER,
						K0.SOURCE_KEY
                FROM    ( SELECT    K0.ALLOCATION_BALANCE_LEVEL AS ALLOC_BAL_LEVEL_OID ,
                                    K0.ACCOUNTING_PERIOD_MONTH AS ACCNT_PERIOD_MONTH_OID ,
                                    K0.ALLOCATION_DAY AS ALLOCATION_DAY__OID ,
                                    K0.ALLOCATION_METHOD AS ALLOC_MTHD_OID ,
                                    K0.ALLOCATION_SESSION_STATUS AS ALLOC_SESS_STS_OID ,
                                    K0.ALLOCATION_SOURCE AS ALLOC_SRC_OID ,
                                    K0.ENTRY_USER AS ENT_USR_OID ,
                                    K0.ENTRY_DATE_DAY AS ENTRY_DATE_DAY__OID ,
                                    K0.GROSS_RI AS GROSS_RI_OID ,
                                    K0.ORIG_ORIGINAL_CURRENCY AS ORIG_ORIG_CURR_OID ,
                                    K0.PAID_AMOUNT AS PAID_AMT_OID ,
                                    K0.SETTLEMENT_COMPANY AS SETT_COMP_OID ,
                                    K0.SETTLEMENT_ORIGINAL_CURRE1 AS SETTLEMENT_ORIG_CURR_OID ,
                                    K0.TRANSACTION_DATE AS TRANSACTION_DATE ,
                                    K0.TRANSACTION_REF AS TRANSACTION_REFERENCE ,
                                    K0.StatsLedgerSeq AS StatsLedgerSeq ,
                                    K0.StatsPostingAmtSeq AS StatsPostingAmtSeq ,
                                    K0.AllocationNumber AS AllocationNumber ,
                                    K0.AllocationReversable AS AllocationReversable ,
                                    K0.NARRATIVEGROUPCODE AS NARRATIVEGROUPCODE ,
                                    K0.ReversalAllocationNumber AS ReversalAllocationNumber ,
                                    K0.AuditNumber AS AuditNumber ,
                                    K0.AccountToBaseRate AS AccountToBaseRate ,
                                    K0.ACCOUNTTOBASEOPERATOR AS ACCOUNTTOBASEOPERATOR ,
                                    K0.ORIGINALTOBASERATE AS ORIGINALTOBASERATE ,
                                    K0.ORIGINALTOBASEOPERATOR AS ORIGINALTOBASEOPERATOR ,
                                    K0.SettlementToBaseRate AS SettlementToBaseRate ,
                                    K0.SettlementToBaseOperator AS SettlementToBaseOperator ,
                                    SUM(K0.SETTLEEXCDIFFUSD) AS SETTLE_EXC_DIFF_USD ,
                                    SUM(K0.ALLOCATEDAMTORIG) AS ALLOC_AMT_ORIG ,
                                    SUM(K0.ALLOCATEDAMTSETT) AS ALLOC_AMT_SETT ,
                                    SUM(K0.ALLOCATEDAMTUSD) AS ALLOC_AMT_USD ,
                                    SUM(K0.OPENAMTORIG) AS OPEN_AMT_ORIG ,
                                    SUM(K0.OPENAMTSETT) AS OPEN_AMT_SETT ,
                                    SUM(K0.OPENAMTUSD) AS OPEN_AMT_USD,
									K0.AUDIT_NUMBER,
									2 AS SOURCE_KEY
                          FROM      EDW_PREPROD.edw2.TDS_ACCOUNT_ALLOCATION AS K0
						  WHERE     
						 -- 	K0.audit_number IN
							--(
							--	SELECT audit_number FROM #missing_rs_audit_numbers
							--)
							--CAST(CAST(K0.StatsLedgerSeq AS VARCHAR(25))+'/'+ CAST(K0.StatsPostingAmtSeq AS VARCHAR(10)) AS VARCHAR(35)) IN (
							--	SELECT ExistingStatLedgerSeq FROM #ExistingStatLedgerSeq )
							K0.AuditNumber IN (
								SELECT AuditNumber FROM #ExistingStatLedgerSeq )
                          GROUP BY  K0.ALLOCATION_BALANCE_LEVEL ,
                                    K0.ACCOUNTING_PERIOD_MONTH ,
                                    K0.ALLOCATION_DAY ,
                                    K0.ALLOCATION_METHOD ,
                                    K0.ALLOCATION_SESSION_STATUS ,
                                    K0.ALLOCATION_SOURCE ,
                                    K0.ENTRY_USER ,
                                    K0.ENTRY_DATE_DAY ,
                                    K0.GROSS_RI ,
                                    K0.ORIG_ORIGINAL_CURRENCY ,
                                    K0.PAID_AMOUNT ,
                                    K0.SETTLEMENT_COMPANY ,
                                    K0.SETTLEMENT_ORIGINAL_CURRE1 ,
                                    K0.TRANSACTION_DATE ,
                                    K0.TRANSACTION_REF ,
                                    K0.StatsLedgerSeq ,
                                    K0.StatsPostingAmtSeq ,
                                    K0.AllocationNumber ,
                                    K0.AllocationReversable ,
                                    K0.NARRATIVEGROUPCODE ,
                                    K0.ReversalAllocationNumber ,
                                    K0.AuditNumber ,
                                    K0.AccountToBaseRate ,
                                    K0.ACCOUNTTOBASEOPERATOR ,
                                    K0.ORIGINALTOBASERATE ,
                                    K0.ORIGINALTOBASEOPERATOR ,
                                    K0.SettlementToBaseRate ,
                                    K0.SettlementToBaseOperator,
									K0.AUDIT_NUMBER
                        ) K0
                GROUP BY K0.ALLOC_BAL_LEVEL_OID ,
                        K0.ACCNT_PERIOD_MONTH_OID ,
                        K0.ALLOCATION_DAY__OID ,
                        K0.ALLOC_MTHD_OID ,
                        K0.ALLOC_SESS_STS_OID ,
                        K0.ALLOC_SRC_OID ,
                        K0.ENT_USR_OID ,
                        K0.ENTRY_DATE_DAY__OID ,
                        K0.GROSS_RI_OID ,
                        K0.ORIG_ORIG_CURR_OID ,
                        K0.PAID_AMT_OID ,
                        K0.SETT_COMP_OID ,
                        K0.SETTLEMENT_ORIG_CURR_OID ,
                        K0.TRANSACTION_DATE ,
                        K0.TRANSACTION_REFERENCE ,
                        K0.StatsLedgerSeq ,
                        K0.StatsPostingAmtSeq ,
                        K0.AllocationNumber ,
                        K0.AllocationReversable ,
                        K0.NARRATIVEGROUPCODE ,
                        K0.ReversalAllocationNumber ,
                        K0.AuditNumber ,
                        K0.AccountToBaseRate ,
                        K0.ACCOUNTTOBASEOPERATOR ,
                        K0.ORIGINALTOBASERATE ,
                        K0.ORIGINALTOBASEOPERATOR ,
                        K0.SettlementToBaseRate ,
                        K0.SettlementToBaseOperator,
						K0.AUDIT_NUMBER,
						K0.SOURCE_KEY
        OPTION  ( MAXDOP 8 );

		DROP TABLE #ExistingStatLedgerSeq;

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

