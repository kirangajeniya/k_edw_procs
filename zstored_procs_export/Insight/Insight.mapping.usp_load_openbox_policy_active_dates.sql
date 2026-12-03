-- Database: Insight
-- Schema: mapping
-- Procedure: usp_load_openbox_policy_active_dates


CREATE PROCEDURE [mapping].[usp_load_openbox_policy_active_dates]

AS 

    SET NOCOUNT ON
    SET ANSI_WARNINGS ON 
	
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
		@v_work_to_do bit = 0,
		@v_batch_key int ,
		@last_run_time datetime 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT @v_work_to_do = work_to_do , @v_data_datetime = data_datetime FROm etl.dbo.check_dependencies(@v_process_name, 'OPENBOX')

	EXEC etl.dbo.get_batch_key @v_process_name, 'OPENBOX', @ps_batch_key = @v_batch_key OUTPUT

	--IF (@v_work_to_do = 1)
	BEGIN

    BEGIN TRY 

        BEGIN TRANSACTION 
	
        UPDATE  insight.mapping.policies
        SET     active_date = x.activedate
        FROM   insight.mapping.policies p
                INNER JOIN ( SELECT PS.lPolicyKey ,
                                    MIN(ast.dtTransition) AS ActiveDate
                             FROM   aw_src.openbox_insight.PolicySection PS
                                    INNER JOIN aw_src.openbox_insight.AuditStateTransitions ast ON ast.lEntityKey = 614
                                                              AND ast.lInstanceKey = ps.lOriginalPolicySectionKey
                                    INNER JOIN aw_src.openbox_insight.EntityStateMembers esm ON esm.lEntityStateMemberKey = ast.lEntityStatememberKey
                             WHERE  esm.sEntityStateMember = 'Written'
                             GROUP BY PS.lPolicyKey
                           ) AS x ON lpolicykey = external_key
        WHERE   active_date IS NULL
                AND p.insert_batch_key >= @v_batch_key 
						
							
		--UPDATE insight.mapping.policies SET hash_value = SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
		--															 ( CAST(ISNULL(source_key,
		--															  0) AS VARCHAR(10))
		--															  + CAST(ISNULL(policy_key,
		--															  0) AS VARCHAR(10))
		--															  + CAST(ISNULL(external_key,
		--															  0) AS VARCHAR(10))
		--															  + CAST(ISNULL(policy_name,
		--															  0) AS VARCHAR(10))
		--															  + CAST(ISNULL(policy_reference,
		--															  0) AS VARCHAR(10))
		--															  + CAST(ISNULL(UMR,
		--															  0) AS VARCHAR(17))
		--															  + CAST(ISNULL(branch_mapping_key,
		--															  0) AS VARCHAR(10))
		--															  + CAST(ISNULL(policy_type_mapping_key,
		--															  0) AS VARCHAR(10))
		--															  + CAST(ISNULL(policy_status_mapping_key,
		--															  0) AS VARCHAR(10))
		--															  + CAST(ISNULL(inception_date,
		--															  '1900-01-01') AS VARCHAR(10))
		--															  + CAST(ISNULL(expiry_date,
		--															  '1900-01-01') AS VARCHAR(10))
		--															  + CAST(ISNULL(written_date,
		--															  '1900-01-01') AS VARCHAR(10))
		--															  + CAST(ISNULL(bound_date,
		--															  '1900-01-01') AS VARCHAR(10))
		--															  + CAST(ISNULL(underwriting_year,
		--															  0) AS VARCHAR(4))
		--															  + CAST(ISNULL(assured_mapping_key,
		--															  0) AS VARCHAR(10))
		--															  + CAST(ISNULL(business_type_key,
		--															  0) AS VARCHAR(10))
		--															  + CAST(ISNULL(reassured_mapping_key,
		--															  0) AS VARCHAR(10))
		--															  + CAST(ISNULL(broker_mapping_key,
		--															  0) AS VARCHAR(10))
		--															  + CAST(ISNULL(form_mapping_key,
		--															  0) AS VARCHAR(10))
		--															  + CAST(ISNULL(term_mapping_key,
		--															  0) AS VARCHAR(10))
		--															  + CAST(ISNULL(primary_leader_key,
		--															  0) AS VARCHAR(10))
		--															  + CAST(ISNULL(secondary_leader_key,
		--															  0) AS VARCHAR(10)) ))),
		--					  3, 32) 
										
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
		                                        

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @v_max_event_id,
            @ps_parameter = 'OPENBOX'										
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading mapping.openbox_underwriting_transactions (reversals) between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = NULL,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id,
            @ps_parameter = 'OPENBOX'				
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/* Log failed batch group to [ETL].[dbo].[etl_group_batches] */
		EXEC [ETL].[dbo].[etl_batch_close] 
			@ps_process_name = @v_process_name
			,@ps_group_name = NULL, @ps_batch_group_name = NULL
			
		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	
  
  END 

