-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_att_mga_company


 
CREATE  PROCEDURE dbo.usp_load_att_mga_company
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
	
	SELECT @v_last_good_build_date = control_value_date FROM edw2.build_control WHERE control_name ='ri_att_date' AND  is_active = 1
    
	BEGIN

        BEGIN TRY 
 
            BEGIN TRANSACTION; 

            MERGE dbo.att_mga_company t
            USING
                ( SELECT    old_be_id AS be_id ,
                            [start_date] ,
                            [end_date] ,
                            [be_name] ,
                            MGA_COMPANY_CD,
                            --MGA_COUNTRY,
                            --MGA_STATE,
                            MGA_ADDR_1,
                            MGA_ADDR_2,
                            MGA_ADDR_3,
                            MGA_CITY,
                            MGA_NAIC,
                            MGA_PARENT_KEY,
                            MGA_PROD_KEY,
                            MGA_PROD_NBR,
                            MGA_STATUS_FLG,
                            MGA_TAX_ID,
                            MGA_PHONE,
                            MGA_ZIP,
                            old_be_id
                  FROM      cognos.att_mga_company
                  WHERE     end_date = '12-31-9999'-- AND source_key > 1
                ) AS s
            ON t.BE_ID = s.old_be_id 
            WHEN MATCHED AND s.START_DATE >= @v_last_good_build_date 
                AND (t.BE_ID LIKE 'D%' or t.BE_ID LIKE 'P%') THEN
                UPDATE SET
                         START_DATE = s.START_DATE ,
                         END_DATE = s.END_DATE ,
                         BE_NAME = s.BE_NAME ,
                         MGA_COMPANY_CD = s.MGA_COMPANY_CD,
                         --MGA_COUNTRY = s.MGA_COUNTRY,
                         --MGA_STATE = s.MGA_STATE,
                         MGA_ADDR_1 = s.MGA_ADDR_1,
                         MGA_ADDR_2 = s.MGA_ADDR_2,
                         MGA_ADDR_3 = s.MGA_ADDR_3,
                         MGA_CITY = s.MGA_CITY,
                         MGA_NAIC = s.MGA_NAIC,
                         MGA_PARENT_KEY = s.MGA_PARENT_KEY,
                         MGA_PROD_KEY = s.MGA_PROD_KEY,
                         MGA_PROD_NBR = s.MGA_PROD_NBR,
                         MGA_STATUS_FLG = s.MGA_STATUS_FLG,
                         MGA_TAX_ID = s.MGA_TAX_ID,
                         MGA_PHONE = s.MGA_PHONE,
                         MGA_ZIP = s.MGA_ZIP

            WHEN NOT MATCHED THEN
                INSERT ( BE_ID ,
                         START_DATE ,
                         END_DATE ,
                         BE_NAME ,
                         MGA_COMPANY_CD,
                         --MGA_COUNTRY,
                         --MGA_STATE,
                         MGA_ADDR_1,
                         MGA_ADDR_2,
                         MGA_ADDR_3,
                         MGA_CITY,
                         MGA_NAIC,
                         MGA_PARENT_KEY,
                         MGA_PROD_KEY,
                         MGA_PROD_NBR,
                         MGA_STATUS_FLG,
                         MGA_TAX_ID,
                         MGA_PHONE,
                         MGA_ZIP
                       )
                VALUES ( s.be_id ,
                         s.START_DATE ,
                         s.END_DATE ,
                         s.BE_NAME ,
                         s.MGA_COMPANY_CD,
                         --s.MGA_COUNTRY,
                         --s.MGA_STATE,
                         s.MGA_ADDR_1,
                         s.MGA_ADDR_2,
                         s.MGA_ADDR_3,
                         s.MGA_CITY,
                         s.MGA_NAIC,
                         s.MGA_PARENT_KEY,
                         s.MGA_PROD_KEY,
                         s.MGA_PROD_NBR,
                         s.MGA_STATUS_FLG,
                         s.MGA_TAX_ID,
                         s.MGA_PHONE,
                         s.MGA_ZIP
                       );

        -- COMMIT TRANSACTION  -- being the last insert statement , it has been added after etl proc execution

/******************************************************************************************************************************************************************/
        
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

            SET @v_user_message = 'Error: Loading dbo.att_mga_company failed';
                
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
	
