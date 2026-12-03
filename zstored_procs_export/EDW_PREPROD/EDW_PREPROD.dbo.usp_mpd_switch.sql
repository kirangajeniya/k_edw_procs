-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_mpd_switch


CREATE PROCEDURE dbo.usp_mpd_switch @source VARCHAR(50) 
AS 

    SET NOCOUNT ON
	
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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 


	             IF @source = 'OPENBOX'
                    BEGIN
                        BEGIN TRANSACTION;
                        IF EXISTS ( SELECT  1
                                    FROM    [EDW_PREPROD].[dbo].[STAGING_MAP_POLICY_DIRECT_OPENBOX_OUT] )
                            BEGIN
                                TRUNCATE TABLE [EDW_PREPROD].[dbo].[STAGING_MAP_POLICY_DIRECT_OPENBOX_OUT];
                            END;
				--- SWICH OUT FROM MPD
                        ALTER TABLE [EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] SWITCH PARTITION 4 TO [EDW_PREPROD].[dbo].[STAGING_MAP_POLICY_DIRECT_OPENBOX_OUT];
                      --Swichin to MPD
					   
                       ALTER TABLE [EDW_PREPROD].[dbo].[staging_MAP_POLICY_DIRECT_OPENBOX]  SWITCH  TO  [EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT]  PARTITION 4;
  
                        COMMIT TRANSACTION;
                    END;


			  IF @source = 'GENIUS'
                    BEGIN

                        --ALTER TABLE [dbo].staging_MAP_POLICY_DIRECT_GENIUS DROP CONSTRAINT CHK_staging_MAP_POLICY_DIRECT_GENIUS_PARTITION_2;
                        --ALTER TABLE [dbo].staging_MAP_POLICY_DIRECT_GENIUS  WITH CHECK ADD CONSTRAINT CHK_staging_MAP_POLICY_DIRECT_GENIUS_PARTITION_2 CHECK  ([policy_source]>'DRAGON' AND [policy_source]<='GENIUS');
                        --ALTER TABLE [dbo].staging_MAP_POLICY_DIRECT_GENIUS CHECK CONSTRAINT CHK_staging_MAP_POLICY_DIRECT_GENIUS_PARTITION_2;

                        BEGIN TRANSACTION;
                        IF EXISTS ( SELECT   1
                                   FROM     [EDW_PREPROD].[dbo].[staging_MAP_POLICY_DIRECT_GENIUS_OUT] )
                        BEGIN
                            TRUNCATE TABLE [EDW_PREPROD].[dbo].[staging_MAP_POLICY_DIRECT_GENIUS_OUT];
                        END;
						--- SWICH OUT FROM MPD
                       ALTER TABLE [EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] SWITCH PARTITION 3 TO [EDW_PREPROD].[dbo].[staging_MAP_POLICY_DIRECT_GENIUS_OUT];
  
                       --Swichin to MPD
					   
                       ALTER TABLE [EDW_PREPROD].[dbo].[staging_MAP_POLICY_DIRECT_GENIUS]  SWITCH  TO  [EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT]  PARTITION 3;
  
                       COMMIT TRANSACTION;
                    END;
						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	


