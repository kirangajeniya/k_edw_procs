-- Database: EDW_Staging
-- Schema: premium_sg
-- Procedure: usp_load_u_a


CREATE PROCEDURE premium_sg.usp_load_u_a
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
			
			--stage no of days
			DECLARE @days_tostage INT 
			SELECT @days_tostage = bc.control_value_int  
			FROM EDW_PREPROD.edw2.build_control AS bc 
			WHERE bc.control_name = 'premium_days_to_stage'


			TRUNCATE TABLE EDW_Staging.premium_sg.u_a

			INSERT INTO EDW_Staging.premium_sg.u_a
								(
									 u_a_code
									,u_a_name
									,u_a_first_name
									,u_a_last_name
								)
			SELECT DISTINCT
									 login_id
									,premium_user_name
									,'Uncoded'
									,'Uncoded'
			FROM 
							[DM_DataStandard].[premium].[LoginUserMap] AS LUM WITH (NOLOCK)
				INNER JOIN  AW_SRC.premium_singapore.uwm100 u ON u.usrid = LUM.premium_user_id
			WHERE u.releas = 1
			AND ISNULL(u.deleted_flag,0) = 0
			AND u.trndat >= '2015-04-01'
			AND EXISTS (SELECT 1 FROM EDW_Staging.premium_sg.policy_postacquisition AS pa WITH (NOLOCK) WHERE pa.policy=u.policy and pa.rencnt = u.rencnt) 
			--code for labuan 
						
			INSERT INTO EDW_Staging.premium_sg.u_a
								(
									 u_a_code
									,u_a_name
									,u_a_first_name
									,u_a_last_name
								)
			SELECT DISTINCT
									 login_id
									,premium_user_name
									,'Uncoded'
									,'Uncoded'
			FROM 
							[DM_DataStandard].[premium].[LoginUserMap] AS LUM WITH (NOLOCK)
				INNER JOIN  AW_SRC.premium_labuan.uwm100 u ON u.usrid = LUM.premium_user_id
			WHERE u.releas = 1
			AND ISNULL(u.deleted_flag,0) = 0
			AND u.trndat >= '2015-04-01'
			AND NOT EXISTS (SELECT 1 FROM EDW_Staging.premium_sg.u_a sg WHERE sg.u_a_code = lum.login_id )
			AND U.trndat >= DATEADD(day,-@days_tostage, GETDATE())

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
