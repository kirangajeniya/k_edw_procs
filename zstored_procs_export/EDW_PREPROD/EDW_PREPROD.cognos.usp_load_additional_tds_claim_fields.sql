-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_additional_tds_claim_fields


CREATE PROCEDURE cognos.usp_load_additional_tds_claim_fields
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

		/*delete any junk records where edw_audit_number is null*/
			 DELETE FROM EDW_PREPROD.cognos.additional_tds_claim_fields WHERE edw_audit_number IS NULL
		
		/*retrospectic updates for the new fields*/

			/*only update if it's required..*/

				--voucher_number
				IF EXISTS (SELECT 1 FROM EDW_PREPROD.cognos.additional_tds_claim_fields WHERE voucher_number IS NULL)
				BEGIN
						UPDATE
							t								
						SET 
							t.voucher_number = s.voucher_number
						FROM 
							EDW_PREPROD.cognos.additional_tds_claim_fields AS t 
							INNER JOIN EDW_Staging.FGEN.additional_tds_claims_fields AS s WITH (NOLOCK) 
								ON t.edw_audit_number = s.edw_audit_number  COLLATE DATABASE_DEFAULT AND 
								t.hash_byte_audit_number = s.hash_byte_audit_number COLLATE DATABASE_DEFAULT
						WHERE
							t.voucher_number IS NULL
				END
				
				--cheque_number
				IF EXISTS (SELECT 1 FROM EDW_PREPROD.cognos.additional_tds_claim_fields WHERE cheque_number IS NULL)
				BEGIN
						UPDATE
							t								
						SET 
							t.cheque_number = s.cheque_number
						FROM 
							EDW_PREPROD.cognos.additional_tds_claim_fields AS t 
							INNER JOIN EDW_Staging.FGEN.additional_tds_claims_fields AS s WITH (NOLOCK) 
								ON t.edw_audit_number = s.edw_audit_number  COLLATE DATABASE_DEFAULT AND 
								t.hash_byte_audit_number = s.hash_byte_audit_number  COLLATE DATABASE_DEFAULT
						WHERE
							t.cheque_number IS NULL
				END

			 INSERT INTO EDW_PREPROD.cognos.additional_tds_claim_fields
            (
                [edw_audit_number],
				[hash_byte_audit_number],
				[client_reference_number],
				[account_number],				
				[payment_type],
				[delivery_method],
				[movement_number],
				[movement_type],
				[payment_category],
				[voucher_number],
				[cheque_number],
				[source_key],
				[datetime_inserted]
            )
            SELECT 
				[edw_audit_number],
                [hash_byte_audit_number],
                [client_reference_number],                
				[account_number],				
				[payment_type],
				[delivery_method],
				[movement_number],
				[movement_type],
				[payment_category],
				[voucher_number],
				[cheque_number],
				[source_key],
				GETDATE() AS [datetime_inserted]
            FROM 
				EDW_Staging.FGEN.additional_tds_claims_fields WITH (NOLOCK)
            WHERE
				hash_byte_audit_number NOT IN
                    (
                        SELECT 
							hash_byte_audit_number
                        FROM 
							EDW_PREPROD.cognos.additional_tds_claim_fields
                        WHERE 
							source_key IN (9,10)
					) 
				AND edw_audit_number IS NOT NULL 

		SET @vn_rows_processed = @@ROWCOUNT;           
		
		/*Gather info for etl_controller*/		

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