-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_att_ledger


 
CREATE  PROCEDURE dbo.usp_load_att_ledger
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
	--SELECT control_value_date FROM edw2.build_control WHERE control_name ='ri_att_date' AND  is_active = 1
    
	BEGIN

        BEGIN TRY 
 

/******************************************************************************************************************************************************************/
            BEGIN TRANSACTION; 

            MERGE dbo.att_ledger t
            USING
                ( SELECT    old_be_id AS be_id ,
                            [start_date] ,
                            [end_date] ,
                            [be_name] ,
                            ledger_CD ,

	                          AMT,
	                          BOOK_DEPT,
	                          PYMNT_NBR,
	                          EXT_REF_NBR,
	                          PYMNT_JRNL_DT,
	                          REM,
	                          CASH_PRD,
	                          CTRD_ID,
	                          CRTD_DT,
	                          TIRS_CASH_TCH_ID,
	                          TIRS_CASH_TCH_DT,

                            old_be_id
                  FROM      cognos.att_ledger
                  WHERE     end_date = '12-31-9999'-- AND source_key > 1
				  --and OLD_BE_ID = '100023438'
                ) AS s
            ON t.BE_ID = s.old_be_id 
            WHEN MATCHED AND s.START_DATE >= @v_last_good_build_date 
                --AND (t.BE_ID LIKE 'D%' or t.BE_ID LIKE 'P%') 
				AND t.END_DATE = '12-31-9999'
                THEN
                UPDATE SET
                         START_DATE = s.START_DATE ,
                         END_DATE = s.END_DATE ,
                         BE_NAME = s.BE_NAME ,
                         ledger_CD = s.ledger_CD ,
                         AMT = s.AMT ,
	                       BOOK_DEPT = s.BOOK_DEPT ,
	                       PYMNT_NBR = s.PYMNT_NBR ,
	                       EXT_REF_NBR = s.EXT_REF_NBR ,
	                       PYMNT_JRNL_DT = s.PYMNT_JRNL_DT ,
	                       REM = s.REM ,
	                       CASH_PRD = s.CASH_PRD ,
	                       CTRD_ID = s.CTRD_ID ,
	                       CRTD_DT = s.CRTD_DT ,
	                       TIRS_CASH_TCH_ID = s.TIRS_CASH_TCH_ID ,
	                       TIRS_CASH_TCH_DT = s.TIRS_CASH_TCH_DT
            WHEN NOT MATCHED THEN
                INSERT ( BE_ID ,
                         START_DATE ,
                         END_DATE ,
                         BE_NAME ,
                         ledger_CD ,
                         AMT,
	                       BOOK_DEPT,
	                       PYMNT_NBR,
	                       EXT_REF_NBR,
	                       PYMNT_JRNL_DT,
	                       REM,
	                       CASH_PRD,
	                       CTRD_ID,
	                       CRTD_DT,
	                       TIRS_CASH_TCH_ID,
	                       TIRS_CASH_TCH_DT
                       )
                VALUES ( s.be_id ,
                         s.START_DATE ,
                         s.END_DATE ,
                         s.BE_NAME ,
                         s.ledger_CD ,
                         s.AMT,
	                       s.BOOK_DEPT,
	                       s.PYMNT_NBR,
	                       s.EXT_REF_NBR,
	                       s.PYMNT_JRNL_DT,
	                       s.REM,
	                       s.CASH_PRD,
	                       s.CTRD_ID,
	                       s.CRTD_DT,
	                       s.TIRS_CASH_TCH_ID,
	                       s.TIRS_CASH_TCH_DT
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

            SET @v_user_message = 'Error: Loading dbo.att_ledger failed';
                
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
	
