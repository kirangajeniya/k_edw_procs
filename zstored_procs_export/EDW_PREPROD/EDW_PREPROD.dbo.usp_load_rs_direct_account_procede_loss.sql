-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_account_procede_loss


CREATE PROCEDURE [dbo].[usp_load_rs_direct_account_procede_loss]
AS
	/*****************************************************************************
	**		Name:	dbo.usp_load_rs_direct_account_procede_loss
	**		Desc:	
	**		Tables: 
	**
	**		Date:		Author:				Description:
	**		----------	------------		---------------------------------------
	**		?           ?               Initial verstion
  **    08/21/2017	Robert Mc Gonigle Added source_key.
	**	                                AccuRev #3928, Jira #: SD-10884, CCB #: 9099		
	**      2024/11/06  V.Savchuk           Using of _IN tables removed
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
			SELECT DISTINCT AuditNumber 
			FROM [EDW_PREPROD].[WHSUSR].[RS_DIRECT_ACCOUNT] RDA
			WHERE 
				RDA.accounting_period_date >= @vdt_partition_datetime
				AND RDA.AuditNumber LIKE 'TRIP-%' 
		)
		SELECT 
			AUDIT_NBR 
			INTO #missingAudit
		FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING RDU
		WHERE 
			accounting_period_date >= @vdt_partition_datetime
			AND AUDIT_NBR LIKE 'TRIP-%' 
			AND NOT EXISTS (SELECT TOP 1 * FROM CTE WHERE CTE.AuditNumber = RDU.AUDIT_NBR)
		OPTION (RECOMPILE)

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
       accounting_period_date,
       source_key)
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
                        [POLICY_SOURCE] = CASE TCPR.IRSourceCode
                                    WHEN 'OBOX' THEN 'OPENBOX'
									WHEN 'FIRSTG' THEN 'FIRSTGEN'
                                    ELSE TCPR.IRSourceCode
                                  END ,
                        [TRANSACTIONICP] = TRX.[TRANSACTIONICP] ,
                        [TRANSACTIONICPFLAG] = TRX.[TRANSACTIONICPFLAG] ,
						pymnt_typ_id = '11826249',
                        CLAIMTRANSACTIONFXRATE = CAST(TCPR.CLAIMTRANSACTIONFXRATE AS DECIMAL(38,
                                                              15)),
						TRX.is_procede,
						TRX.accounting_period_date,
						TRX.source_key
                FROM    [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] TRX
                        JOIN EDW_Staging.Procede.TDS_CLAIM_PROCEDE_RI TCPR ON TCPR.TRANSACTION_ID = TRX.TRANSACTION_REFERENCE COLLATE DATABASE_DEFAULT
                        JOIN EDW_PREPROD.dbo.ATT_TXN_BRCH br ON TRX.TXN_BRCH_OID = br.BE_ID
                                                              AND br.END_DATE = '9999-12-31 00:00:00.000'
                        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_ACCT_BRCH acctbr ON CASE
                                                              WHEN br.TXN_BRCH_CD = 'AUS'
                                                              THEN 'AUSTRAL'
                                                              ELSE br.TXN_BRCH_CD
                                                              END = acctbr.ACCT_BRCH_CD
                                                              AND acctbr.END_DATE = '9999-12-31 00:00:00.000'
                WHERE   TRX.accounting_period_date >= @vdt_partition_datetime
						AND TRX.AUDIT_NBR LIKE 'TRIP-%' 
                        AND TRX.AUDIT_NBR IN
						(
							SELECT AUDIT_NBR FROM #missingAudit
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


