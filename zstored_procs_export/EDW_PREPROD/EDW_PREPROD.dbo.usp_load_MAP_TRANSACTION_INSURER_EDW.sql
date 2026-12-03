-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_MAP_TRANSACTION_INSURER_EDW


CREATE PROCEDURE [dbo].[usp_load_MAP_TRANSACTION_INSURER_EDW]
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
        @v_object_name VARCHAR(50) ,
		@v_last_good_build_date DATETIME;

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP
	
	SELECT @v_last_good_build_date = control_value_date FROM edw2.build_control WHERE control_name ='_edw date' AND  is_active = 1
   
   BEGIN
        BEGIN TRY 
			BEGIN TRANSACTION 


		Merge dbo.MAP_TRANSACTION_INSURER_EDW t Using
			(SELECT  old_be_id ,
				start_date ,
				end_date ,
				old_be_id AS transaction_insurer ,
				be_name AS transaction_insurer_name ,
				transaction_insurer_code
				FROM cognos.att_transaction_insurer
				WHERE end_date = '9999-12-31'
				AND START_DATE>=@v_last_good_build_date-2) s
				ON t.be_id=s.Old_Be_ID

		WHEN MATCHED 
			THEN
			Update
			Set 
			start_date=s.start_date ,
			end_date=s.end_date ,
			transaction_insurer=s.transaction_insurer,
			transaction_insurer_name = s.transaction_insurer_name,
			transaction_insurer_code=s.transaction_insurer_code

		WHEN NOT MATCHED THEN

				INSERT 
				( BE_ID ,
				START_DATE ,
				END_DATE ,
				TRANSACTION_INSURER ,
				TRANSACTION_INSURER_NAME ,
				TRANSACTION_INSURER_CODE
				)
				Values
				(Old_be_ID,
				start_date ,
				end_date ,
				old_be_id,
				transaction_insurer_name,
				transaction_insurer_code);

		delete from [EDW_PREPROD].[dbo].MAP_TRANSACTION_INSURER_EDW where be_id in (
				select be_id from [EDW_PREPROD].[dbo].MAP_TRANSACTION_INSURER_EDW edw
				where edw.transaction_insurer_code in (
				SELECT 
					   transaction_insurer_code 
				  FROM [EDW_PREPROD].[dbo].MAP_TRANSACTION_INSURER_EDW
				  where end_date = '12/31/9999' and transaction_insurer_code <> 'NOOID'
				  group by transaction_insurer_code 
				  having count(*) > 1) and edw.be_id like 'P%'
				  and exists (select 1 from [EDW_PREPROD].[dbo].MAP_TRANSACTION_INSURER_EDW x where x.transaction_insurer_code = edw.transaction_insurer_code and x.be_id not like 'P%'))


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

            SET @v_user_message = 'Error: Loading dbo.ATT tables failed'
                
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

