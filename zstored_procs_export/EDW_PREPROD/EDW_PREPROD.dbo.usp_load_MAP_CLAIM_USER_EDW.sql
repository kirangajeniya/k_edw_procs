-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_MAP_CLAIM_USER_EDW


CREATE PROCEDURE [dbo].[usp_load_MAP_CLAIM_USER_EDW] AS 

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
        @vs_object_name VARCHAR(50),
		@v_last_good_build_date DATETIME;

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

	SELECT @v_last_good_build_date = control_value_date FROM edw2.build_control WHERE control_name ='_edw date' AND  is_active = 1

    BEGIN TRY 

        BEGIN TRANSACTION; 

		MERGE dbo.MAP_CLAIM_USER_EDW t USING
                ( SELECT    old_be_id AS [BE_ID] ,
                            [start_date] ,
                            [end_date] ,
                            old_be_id AS [CLM_USR] ,
                            be_name AS [CLM_USR_NAME],
                            [CLM_USR_CD],
							[OLD_BE_ID]							
                  FROM      cognos.[att_clm_usr] a
                  WHERE     end_date = '12/31/9999'
                  AND       START_DATE>=@v_last_good_build_date-2) as s
				On t.be_id=s.Old_Be_ID
			WHEN MATCHED THEN
			Update
			Set	
				START_DATE =s.start_date,
                END_DATE =s.end_date,
                [CLM_USR] =s.[CLM_USR],
                [CLM_USR_NAME]=s.[CLM_USR_NAME] ,
                [CLM_USR_CD] =s.[CLM_USR_CD]
		
			WHEN	NOT MATCHED 
			THEN		 
			INSERT  
					( BE_ID ,
					  START_DATE ,
					  END_DATE ,
					  [CLM_USR] ,
					  [CLM_USR_NAME] ,
					  [CLM_USR_CD]
					)
					Values
						   (BE_ID ,
							START_DATE ,
							END_DATE ,
							[CLM_USR] ,
							[CLM_USR_NAME] ,
							[CLM_USR_CD]);

		delete from [EDW_PREPROD].[dbo].MAP_CLAIM_USER_EDW where be_id in (
				select be_id from [EDW_PREPROD].[dbo].MAP_CLAIM_USER_EDW edw
				where edw.[CLM_USR_CD] in (
				SELECT 
					   [CLM_USR_CD] 
				  FROM [EDW_PREPROD].[dbo].MAP_CLAIM_USER_EDW
				  where end_date = '12/31/9999' and [CLM_USR_CD] <> 'NOOID'
				  group by [CLM_USR_CD] 
				  having count(*) > 1) and edw.be_id like 'P%'
				  and exists (select 1 from [EDW_PREPROD].[dbo].MAP_CLAIM_USER_EDW x where x.[CLM_USR_CD] = edw.[CLM_USR_CD] and x.be_id not like 'P%'))
										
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

        SET @vs_user_message = 'Error: Loading usp_load_MAP_CLAIM_USER_EDW '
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
	
