-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_delete_cashundo_premium

CREATE PROCEDURE [dbo].usp_delete_cashundo_premium (@p_source_key TINYINT)

/******************************************************************************************
Punna Reddy 10.12.2020   EDW-6531 EDW2 tds direct account load changes to detect changed rows and reload them for PREMIUM Source.
*******************************************************************************************/
AS
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50) 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN

        BEGIN TRY 
 

/******************************************************************************************************************************************************************/
		
		BEGIN TRANSACTION 		
		
			IF EXISTS ( SELECT  *
            FROM    tempdb.dbo.sysobjects
            WHERE   id = OBJECT_ID('tempdb.dbo.#delete_audit_numbers') )
			DROP TABLE #delete_audit_numbers;

			CREATE TABLE #delete_audit_numbers
			(
			AUDIT_NBR VARCHAR(20) NOT NULL
            );

		 DECLARE @accounting_period_date DATETIME;
        SELECT @accounting_period_date = current_partition_date
        FROM EDW_PREPROD.dbo.partition_manager
        WHERE table_name = 'ALL';


			IF @p_source_key IN (5)
			BEGIN
			INSERT INTO #delete_audit_numbers (AUDIT_NBR)
			SELECT rsda.AuditNumber
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT rsda
				LEFT JOIN EDW_Staging.premium_sg.tds_account AS ta
				ON  rsda.AuditNumber = ta.EDW_Audit_Number COLLATE DATABASE_DEFAULT
				AND ta.source_key = rsda.source_key
				WHERE rsda.source_key = @p_source_key
				AND ISNULL(rsda.is_procede,0) = 0
				AND ACCOUNTING_PERIOD_DATE  = @accounting_period_date
				AND ta.EDW_Audit_Number IS NULL;
			END
			IF @p_source_key IN (6)
			BEGIN
			INSERT INTO #delete_audit_numbers (AUDIT_NBR)
			SELECT rsda.AuditNumber
				FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT rsda
				LEFT JOIN EDW_Staging.premium_lb.tds_account AS ta
				ON  rsda.AuditNumber = ta.EDW_Audit_Number COLLATE DATABASE_DEFAULT
				AND ta.source_key = rsda.source_key
				WHERE rsda.source_key = @p_source_key
				AND ISNULL(rsda.is_procede,0) = 0
				AND ACCOUNTING_PERIOD_DATE  = @accounting_period_date
				AND ta.EDW_Audit_Number IS NULL;						
			END
			IF @p_source_key IN (7)
			BEGIN
			INSERT INTO #delete_audit_numbers (AUDIT_NBR)
			SELECT rsda.AuditNumber
				FROM EDW_PREPROD.WHSUSR.rs_direct_account rsda
				LEFT JOIN EDW_Staging.premium_hk.tds_account AS ta
				ON  rsda.AuditNumber = ta.EDW_Audit_Number COLLATE DATABASE_DEFAULT
				AND ta.source_key = rsda.source_key
				WHERE rsda.source_key = @p_source_key
				AND ISNULL(rsda.is_procede,0) = 0
				AND ACCOUNTING_PERIOD_DATE  = @accounting_period_date
				AND ta.EDW_Audit_Number IS NULL;							
			END
		   

		   IF EXISTS (SELECT dan.AUDIT_NBR FROM #delete_audit_numbers AS dan )
		   BEGIN 
			--delete those changes transactions from the tds & rs table
			UPDATE tda 
			SET tda.insert_datetime = '1900-01-01'
			FROM EDW_PREPROD.EDW2.TDS_DIRECT_ACCOUNT AS tda
			WHERE tda.source_key = @p_source_key
			AND tda.ACCOUNTING_PERIOD_DATE  =@accounting_period_date
			AND tda.AuditNumber  COLLATE DATABASE_DEFAULT  IN (SELECT dan.AUDIT_NBR FROM #delete_audit_numbers AS dan );

		   DELETE rsda FROM EDW_PREPROD.WHSUSR.RS_DIRECT_ACCOUNT rsda
			WHERE rsda.source_key = @p_source_key
			AND ISNULL(rsda.is_procede,0) = 0
			AND rsda.accounting_period_date   = @accounting_period_date
			AND rsda.AuditNumber  COLLATE DATABASE_DEFAULT  IN (SELECT dan.AUDIT_NBR FROM #delete_audit_numbers AS dan );					
		  END
/******************************************************************************************************************************************************************/

		/*Gather info for etl_controller*/
			SET @v_last_processed_event_id = SCOPE_IDENTITY()
            SET @v_process_end_datetime = CURRENT_TIMESTAMP
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id)                                                      

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id	
							
		COMMIT TRANSACTION
  
        END TRY


        BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END

            SET @v_process_end_datetime = CURRENT_TIMESTAMP

            SET @v_user_message = 'Error: Cash Undo Process'
                
		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team'
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

        END CATCH

    END
