-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_rs_post_switch_update


CREATE PROCEDURE [dbo].[usp_rs_post_switch_update]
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


			-- RSDU
			UPDATE  rs
			SET     ALLOC_STATUS_OID = zse5.ALLOCATION_STATUS ,
					TOT_ALLOC_AMT_ORIG = zse5.TOT_ALLOC_AMT_ORIG ,
					TOT_ALLOC_AMT_USD = zse5.TOT_ALLOC_AMT_USD ,
					TOT_UNALLOCATED_ORIG = zse5.TOT_UNALLOCATED_ORIG ,
					TOT_UNALLOCATED_USD = zse5.TOT_UNALLOCATED_USD ,
					CLSD_AMT_ORIG = zse5.CLSD_AMT_ORIG ,
					CLSD_AMT_USD = zse5.CLSD_AMT_USD ,
					WRITE_OFF_AMT_ORIG = zse5.WRITEOFF_AMT_ORIG ,
					WRITEOFFAMTSETT = zse5.WRITEOFF_AMT_SETT ,
					WRITE_OFF_AMT_USD = zse5.WRITEOFF_AMT_USD ,
					SETTLE_EXC_DIFF_USD = zse5.SETTLE_EXC_DIFF_USD
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
					INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = rs.DIRECT_MSTR_PLCY_OID
					INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW attp ON attp.MSTR_PLCY_CD = mpd.MSTR_PLCY_CD
					INNER JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS ax ON ax.BE_ID = rs.ALLOC_STATUS_OID
																	  AND ax.END_DATE = '12/31/9999'
					INNER JOIN ( SELECT DISTINCT
										AUDIT_NBR E5TAQV ,
										ALLOCATION_STATUS ,
										ax.ALLOC_CD E5TARI ,
										STATSHEADERSEQ ,
										StatsSecSeq ,
										StatsAmtSeq ,
										StatsPostingSeq ,
										TOT_ALLOC_AMT_ORIG ,
										TOT_ALLOC_AMT_USD ,
										TOT_UNALLOCATED_ORIG ,
										TOT_UNALLOCATED_USD ,
										CLOSED_AMT_ORIG CLSD_AMT_ORIG ,
										CLOSED_AMT_USD CLSD_AMT_USD ,
										WRITEOFF_AMT_ORIG ,
										WRITEOFF_AMT_SETT ,
										WRITEOFF_AMT_USD ,
										SETTLE_EXC_DIFF_USD
								 FROM   EDW_PREPROD.dbo.TDS_DIRECT_UNDERWRITING tds
										INNER JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS ax ON ax.BE_ID = tds.ALLOCATION_STATUS
																		  AND ax.END_DATE = '12/31/9999'
							   ) zse5 ON zse5.E5TAQV = AUDIT_NBR
										 AND zse5.STATSHEADERSEQ = rs.STATSHEADERSEQ
										 AND zse5.StatsSecSeq = rs.StatsSecSeq
										 AND zse5.StatsAmtSeq = rs.StatsAmtSeq
										 AND zse5.StatsPostingSeq = rs.StatsPostingSeq
					LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS ax1 ON ax1.ALLOC_CD = zse5.E5TARI
																		  AND ax.END_DATE = '12/31/9999'
			WHERE   1 = 1
					AND attp.POLICY_SOURCE = 'Genius'
					AND ax.ALLOC_CD <> zse5.E5TARI;

			-- RSDA
			UPDATE  rs
			SET     ALLOC_STATUS_OID = tds.ALLOCATION_STATUS ,
					TOT_ALLOC_AMT_ORIG = tds.TOTALLOCAMTORIG ,
					TOT_ALLOC_AMT_USD = tds.TOTALLOCAMTUSD ,
					CLSD_AMT_ORIG = tds.CLOSEDAMTORIG ,
					CLSD_AMT_USD = tds.CLOSEDAMTUSD ,
					WRITE_OFF_AMT_ORIG = WRITEOFFAMTORIG ,
					WRITEOFFAMTSETT = tds.WRITEOFFAMTSETT ,
					WRITE_OFF_AMT_USD = tds.WRITEOFFAMTUSD ,
					SETTLE_EXC_DIFF_USD = tds.SETTLEEXCDIFFUSD ,
					TOT_UNALLOCATED_ORIG = tds.TOT_UNALLOCATED_ORIG ,
					TOT_UNALLOCATED_USD = tds.TOT_UNALLOCATED_USD
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT rs
					INNER JOIN ( SELECT DISTINCT
										AuditNumber ,
										StatsHeaderSeq ,
										StatsPostingSeq ,
										StatsLedgerSeq ,
										ALLOCATION_STATUS ,
										TOTALLOCAMTORIG ,
										TOTALLOCAMTUSD ,
										CLOSEDAMTORIG ,
										CLOSEDAMTUSD ,
										WRITEOFFAMTORIG ,
										WRITEOFFAMTSETT ,
										WRITEOFFAMTUSD ,
										SETTLEEXCDIFFUSD ,
										ISNULL(CLOSEDAMTORIG, 0) - ISNULL(TOTALLOCAMTORIG,
																		  0)
										- ISNULL(WRITEOFFAMTORIG, 0) AS TOT_UNALLOCATED_ORIG ,
										ISNULL(CLOSEDAMTUSD, 0) - ISNULL(TOTALLOCAMTUSD, 0)
										- ISNULL(WRITEOFFAMTUSD, 0)
										- ISNULL(SETTLEEXCDIFFUSD, 0) AS TOT_UNALLOCATED_USD
								 FROM   EDW_PREPROD.dbo.TDS_ACCOUNT tds
							   ) tds ON tds.AuditNumber = rs.AuditNumber
										AND tds.StatsHeaderSeq = rs.StatsHeaderSeq
										AND tds.StatsPostingSeq = rs.StatsPostingSeq
										AND tds.StatsLedgerSeq = rs.StatsLedgerSeq
			WHERE   1 = 1
					AND rs.ALLOC_STATUS_OID <> tds.ALLOCATION_STATUS
					OR rs.TOT_UNALLOCATED_ORIG <> tds.TOT_UNALLOCATED_ORIG;


	-- RSDA - update settlementDue_DT
			UPDATE  rs
			SET      SettlementDue_DT = tds.SettlementDue_DT
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT rs
					INNER JOIN ( SELECT DISTINCT
										AuditNumber ,
										StatsHeaderSeq ,
										StatsPostingSeq ,
										StatsLedgerSeq ,
									     tds.SettlementDue_DT
								 FROM   EDW_PREPROD.dbo.TDS_ACCOUNT tds
							   ) tds ON tds.AuditNumber = rs.AuditNumber
										AND tds.StatsHeaderSeq = rs.StatsHeaderSeq
										AND tds.StatsPostingSeq = rs.StatsPostingSeq
										AND tds.StatsLedgerSeq = rs.StatsLedgerSeq
			WHERE   1 = 1
					AND rs.SettlementDue_DT <> tds.SettlementDue_DT;


			-- update rs direct account from tds
			UPDATE  rs
			SET     ALLOC_STATUS_OID = tds.ALLOCATION_STATUS ,
					TOT_ALLOC_AMT_ORIG = tds.TOTALLOCAMTORIG ,
					TOT_ALLOC_AMT_USD = tds.TOTALLOCAMTUSD ,
					CLSD_AMT_ORIG = tds.CLOSEDAMTORIG ,
					CLSD_AMT_USD = tds.CLOSEDAMTUSD ,
					WRITE_OFF_AMT_ORIG = WRITEOFFAMTORIG ,
					WRITEOFFAMTSETT = tds.WRITEOFFAMTSETT ,
					WRITE_OFF_AMT_USD = tds.WRITEOFFAMTUSD ,
					SETTLE_EXC_DIFF_USD = tds.SETTLEEXCDIFFUSD ,
					TOT_UNALLOCATED_ORIG = tds.TOT_UNALLOCATED_ORIG ,
					TOT_UNALLOCATED_USD = tds.TOT_UNALLOCATED_USD
			FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT rs
					INNER JOIN ( SELECT DISTINCT
										AuditNbr AS AuditNumber ,
										StatsHeaderSeq ,
										StatsPostingSeq ,
										StatsLedgerSeq ,
										ALLOC_STATUS_OID AS ALLOCATION_STATUS ,
										TOT_ALLOC_AMT_ORIG AS TOTALLOCAMTORIG ,
										TOT_ALLOC_AMT_USD AS TOTALLOCAMTUSD ,
										CLSD_AMT_ORIG AS CLOSEDAMTORIG ,
										CLSD_AMT_USD AS CLOSEDAMTUSD ,
										WRITE_OFF_AMT_ORIG AS WRITEOFFAMTORIG ,
										WRITEOFFAMTSETT AS WRITEOFFAMTSETT ,
										WRITE_OFF_AMT_USD AS WRITEOFFAMTUSD ,
										SETTLE_EXC_DIFF_USD AS SETTLEEXCDIFFUSD ,
										ISNULL(CLSD_AMT_ORIG, 0)
										- ISNULL(TOT_ALLOC_AMT_ORIG, 0)
										- ISNULL(WRITE_OFF_AMT_ORIG, 0) AS TOT_UNALLOCATED_ORIG ,
										ISNULL(CLSD_AMT_USD, 0) - ISNULL(TOT_ALLOC_AMT_USD,
																		 0)
										- ISNULL(WRITE_OFF_AMT_USD, 0)
										- ISNULL(SETTLE_EXC_DIFF_USD, 0) AS TOT_UNALLOCATED_USD
								 FROM   EDW_Staging.dbo.TDS_ACCOUNT_DRW tds
							   ) tds ON tds.AuditNumber = rs.AuditNumber COLLATE DATABASE_DEFAULT
										AND tds.StatsHeaderSeq = rs.StatsHeaderSeq  COLLATE DATABASE_DEFAULT
										AND tds.StatsPostingSeq = rs.StatsPostingSeq  COLLATE DATABASE_DEFAULT
										AND tds.StatsLedgerSeq = rs.StatsLedgerSeq  COLLATE DATABASE_DEFAULT
			WHERE   1 = 1
					AND rs.ALLOC_STATUS_OID <> tds.ALLOCATION_STATUS;

						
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


