-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_att_schdl_company



--SELECT * FROM edw_preprod.dbo.att_schdl_company t

 
CREATE  PROCEDURE dbo.usp_load_att_schdl_company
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

            MERGE dbo.att_schdl_company t
            USING
                ( SELECT    old_be_id AS be_id ,
                            [start_date] ,
                            [end_date] ,
                            [be_name] ,
                            SCHDL_COMPANY_CD,
                            --SCHDL_COUNTRY,
                            --SCHDL_STATE,
                            SCHDL_ADDR_1,
                            SCHDL_ADDR_2,
                            SCHDL_ADDR_3,
                            SCHDL_CITY,
                            SCHDL_NAIC,
                            SCHDL_PARENT_KEY,
                            SCHDL_PROD_KEY,
                            SCHDL_PROD_NBR,
                            SCHDL_STATUS_FLG,
                            SCHDL_TAX_ID,
                            SCHDL_PHONE,
                            SCHDL_ZIP,
                            old_be_id
                  FROM      cognos.att_schdl_company
                  WHERE     end_date = '12-31-9999'-- AND source_key > 1
                ) AS s
            ON t.BE_ID = s.old_be_id 
            WHEN MATCHED AND s.START_DATE >= @v_last_good_build_date 
                AND (t.BE_ID LIKE 'D%' or t.BE_ID LIKE 'P%') THEN
                UPDATE SET
                         START_DATE = s.START_DATE ,
                         END_DATE = s.END_DATE ,
                         BE_NAME = s.BE_NAME ,
                         SCHDL_COMPANY_CD = s.SCHDL_COMPANY_CD,
                         --SCHDL_COUNTRY = s.SCHDL_COUNTRY,
                         --SCHDL_STATE = s.SCHDL_STATE,
                         SCHDL_ADDR_1 = s.SCHDL_ADDR_1,
                         SCHDL_ADDR_2 = s.SCHDL_ADDR_2,
                         SCHDL_ADDR_3 = s.SCHDL_ADDR_3,
                         SCHDL_CITY = s.SCHDL_CITY,
                         SCHDL_NAIC = s.SCHDL_NAIC,
                         SCHDL_PARENT_KEY = s.SCHDL_PARENT_KEY,
                         SCHDL_PROD_KEY = s.SCHDL_PROD_KEY,
                         SCHDL_PROD_NBR = s.SCHDL_PROD_NBR,
                         SCHDL_STATUS_FLG = s.SCHDL_STATUS_FLG,
                         SCHDL_TAX_ID = s.SCHDL_TAX_ID,
                         SCHDL_PHONE = s.SCHDL_PHONE,
                         SCHDL_ZIP = s.SCHDL_ZIP

            WHEN NOT MATCHED THEN
                INSERT ( BE_ID ,
                         START_DATE ,
                         END_DATE ,
                         BE_NAME ,
                         SCHDL_COMPANY_CD,
                         --SCHDL_COUNTRY,
                         --SCHDL_STATE,
                         SCHDL_ADDR_1,
                         SCHDL_ADDR_2,
                         SCHDL_ADDR_3,
                         SCHDL_CITY,
                         SCHDL_NAIC,
                         SCHDL_PARENT_KEY,
                         SCHDL_PROD_KEY,
                         SCHDL_PROD_NBR,
                         SCHDL_STATUS_FLG,
                         SCHDL_TAX_ID,
                         SCHDL_PHONE,
                         SCHDL_ZIP
                       )
                VALUES ( s.be_id ,
                         s.START_DATE ,
                         s.END_DATE ,
                         s.BE_NAME ,
                         s.SCHDL_COMPANY_CD,
                         --s.SCHDL_COUNTRY,
                         --s.SCHDL_STATE,
                         s.SCHDL_ADDR_1,
                         s.SCHDL_ADDR_2,
                         s.SCHDL_ADDR_3,
                         s.SCHDL_CITY,
                         s.SCHDL_NAIC,
                         s.SCHDL_PARENT_KEY,
                         s.SCHDL_PROD_KEY,
                         s.SCHDL_PROD_NBR,
                         s.SCHDL_STATUS_FLG,
                         s.SCHDL_TAX_ID,
                         s.SCHDL_PHONE,
                         s.SCHDL_ZIP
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

            SET @v_user_message = 'Error: Loading dbo.att_schdl_company failed';
                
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
	
