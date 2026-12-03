-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_load_STG_CBE_TRANSACTIONORIGIN_premium


CREATE PROCEDURE dbo.usp_load_STG_CBE_TRANSACTIONORIGIN_premium
AS 
​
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
​
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
​
    BEGIN TRY 
​
        BEGIN TRANSACTION 
​
--Singapore
 Insert into 
 EDW_Staging.dbo.STG_CBE_TRANSACTIONORIGIN
 (TRANS_ORGN_CD,TRANS_ORGN_NAME)
 Select distinct bs_cd+'_S', bs_des from AW_SRC.PREMIUM_SINGAPORE.xmm002 PS
 Where 
	1=1
 AND NOT EXISTS (Select distinct TRANS_ORGN_CD from Edw_staging.dbo.STG_CBE_TransactionOrigin TR
					where TR.TRANS_ORGN_CD=PS.BS_CD+'_S')

--Hongkong
 Insert into 
 EDW_Staging.dbo.STG_CBE_TRANSACTIONORIGIN
 (TRANS_ORGN_CD,TRANS_ORGN_NAME)
 Select distinct bs_cd+'_H', bs_des from AW_SRC.PREMIUM_HONGKONG.xmm002 PH
 Where 
	1=1
 AND NOT EXISTS (Select distinct TRANS_ORGN_CD from Edw_staging.dbo.STG_CBE_TransactionOrigin TR
					where TR.TRANS_ORGN_CD=PH.BS_CD+'_H')
						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    
​
		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 
​
    END TRY
​
    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END
​
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
​
        SET @vs_user_message = 'Error: Loading table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'
​
		/*Update etl_controller:*/
​
         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */
​
        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'
​
		/*Raise error to SQL Agent*/
​
        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;
​
        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
​
    END CATCH	
​
​
