-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_MAP_AAO_BROKER_TYPE


 
CREATE  PROCEDURE [dbo].[usp_load_MAP_AAO_BROKER_TYPE]
AS
			                      
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
	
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
        @v_object_name VARCHAR(50),
		@v_last_good_build_date DATETIME;

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP; 	
	
	/*SELECT @v_last_good_build_date = control_value_date FROM edw2.build_control WHERE control_name ='_edw date' AND  is_active = 1*/
    
	BEGIN

        BEGIN TRY 

            BEGIN TRANSACTION; 

			--delete and reload the EDW2 based data
			--there is a separate proc in the EDW1 that deletes and reloads the Genius AAO broker data

			DELETE FROM EDW_PREPROD.dbo.MAP_AAO_BROKER_TYPE
			WHERE LEFT(CompanyCode,3) in ('FSG','FHK','PSG','PHK','PLB');
        
			INSERT  INTO EDW_PREPROD.dbo.MAP_AAO_BROKER_TYPE
			( CompanyCode ,
			  CompanyName ,
			  BrokerTypeCode ,
			  BrokerType
			)
			SELECT  brkr_cd AS Companycode ,
					be_name AS Company_name ,
					CASE WHEN ISNULL(broker_type_code,'Uncoded') = 'Uncoded' THEN '' ELSE broker_type_code END AS BrokerTypeCode,
					ISNULL(broker_type,'Uncoded') AS BrokerType
			FROM    EDW_PREPROD.cognos.att_brkr
			WHERE	
					LEFT(brkr_cd, 3) IN ('FSG','FHK','PSG','PHK','PLB')
					AND end_date = '9999-12-31' ;

		/*Gather info for etl_controller*/
            SET @v_last_processed_event_id = SCOPE_IDENTITY();
            SET @v_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id);                                                      

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id;	
							
            COMMIT TRANSACTION;
  
        END TRY


        BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message = 'Error: Loading dbo.usp_load_MAP_AAO_BROKER_TYPE tables failed';
                
		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id;
            
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team';
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state );

        END CATCH;

    END;
	

