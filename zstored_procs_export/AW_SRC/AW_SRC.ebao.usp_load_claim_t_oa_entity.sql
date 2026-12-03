-- Database: AW_SRC
-- Schema: ebao
-- Procedure: usp_load_claim_t_oa_entity


--exec aw_Src.ebao.usp_load_claim_t_oa_entity

CREATE PROCEDURE ebao.usp_load_claim_t_oa_entity

AS 

	/*****************************************************************************
	**		Name:	ebao.usp_load_claim_t_oa_entity
	**		Desc:	MERGES AW_STG AAO delta data into AW_SRC tables.
 	******************************************************************************/

    SET NOCOUNT ON
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME = GetDate() ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)
    
    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP


	  -- Create a global (##) temporary table to hold the output of the merge
    IF EXISTS (SELECT *  
         FROM   TEMPDB.DBO.SYSOBJECTS  
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_claim_t_oa_entity_merge_output'))  
      DROP TABLE ##temp_claim_t_oa_entity_merge_output
    
    CREATE TABLE ##temp_claim_t_oa_entity_merge_output 
	(
	MergeAction           VARCHAR (10)   NULL,
	[entity_id] [numeric](19, 0) NOT NULL,
	[oa_type] [numeric](1, 0) NOT NULL,
	[oa_sub_type] [numeric](1, 0) NOT NULL,
	[title_] [nvarchar](200) NULL,
	[description_] [nvarchar](max) NULL,
	[creator_] [numeric](19, 0) NOT NULL,
	[create_date] [datetime2](6) NULL,
	[last_modifier] [numeric](19, 0) NULL,
	[last_modification_date] [datetime2](6) NULL,
	[completion_date] [datetime2](6) NULL,
	[assignee_] [numeric](19, 0) NULL,
	[owner_] [numeric](19, 0) NULL,
	[process_instance_id] [numeric](19, 0) NULL,
	[due_date] [datetime2](6) NULL,
	[status_] [numeric](19, 0) NOT NULL,
	[priority_] [numeric](1, 0) NULL,
	[context_] [nvarchar](max) NULL,
	[oa_entity_params] [nvarchar](max) NULL,
	[insert_by] [numeric](19, 0) NOT NULL,
	[update_by] [numeric](19, 0) NOT NULL,
	[insert_time] [datetime2](6) NULL,
	[update_time] [datetime2](6) NULL,
	[record_usage] [numeric](1, 0) NOT NULL,
	[region_source] [tinyint] NOT NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			MERGE aw_src.ebao.claim_t_oa_entity target
            USING 
            ( SELECT 
				[entity_id],
				[oa_type],
				[oa_sub_type],
				[title_],
				[description_],
				[creator_],
				[create_date],
				[last_modifier],
				[last_modification_date],
				[completion_date],
				[assignee_],
				[owner_],
				[process_instance_id],
				[due_date],
				[status_],
				[priority_],
				[context_],
				[oa_entity_params],
				[insert_by],
				[update_by],
				[insert_time],
				[update_time],
				[record_usage],
				[region_source]

              FROM aw_stg.ebao.claim_t_oa_entity_Latest
			  --FROM aw_src.ebao.claim_t_oa_entity_Source
            ) src
            ON ( target.[entity_id] = src.[entity_id] and target.[region_source] = src.[region_source])
            WHEN NOT MATCHED 
              THEN INSERT ( [entity_id],	[oa_type],	[oa_sub_type],	[title_],	[description_],	[creator_],	[create_date],	[last_modifier],	[last_modification_date],	[completion_date],	[assignee_],	[owner_],	[process_instance_id],	[due_date],	[status_],	[priority_],	[context_],	[oa_entity_params],	[insert_by],	[update_by],	[insert_time],	[update_time],	[record_usage],	[region_source]
			        )
             VALUES ( src.[entity_id],	src.[oa_type],	src.[oa_sub_type],	src.[title_],	src.[description_],	src.[creator_],	src.[create_date],	src.[last_modifier],	src.[last_modification_date],	src.[completion_date],	src.[assignee_],	src.[owner_],	src.[process_instance_id],	src.[due_date],	src.[status_],	src.[priority_],	src.[context_],	src.[oa_entity_params],	src.[insert_by],	src.[update_by],	src.[insert_time],	src.[update_time],	src.[record_usage],	src.[region_source]
              )
            WHEN MATCHED
              THEN UPDATE SET
				target.[entity_id] = src.[entity_id],
				target.[oa_type] = src.[oa_type],
				target.[oa_sub_type] = src.[oa_sub_type],
				target.[title_] = src.[title_],
				target.[description_] = src.[description_],
				target.[creator_] = src.[creator_],
				target.[create_date] = src.[create_date],
				target.[last_modifier] = src.[last_modifier],
				target.[last_modification_date] = src.[last_modification_date],
				target.[completion_date] = src.[completion_date],
				target.[assignee_] = src.[assignee_],
				target.[owner_] = src.[owner_],
				target.[process_instance_id] = src.[process_instance_id],
				target.[due_date] = src.[due_date],
				target.[status_] = src.[status_],
				target.[priority_] = src.[priority_],
				target.[context_] = src.[context_],
				target.[oa_entity_params] = src.[oa_entity_params],
				target.[insert_by] = src.[insert_by],
				target.[update_by] = src.[update_by],
				target.[insert_time] = src.[insert_time],
				target.[update_time] = src.[update_time],
				target.[record_usage] = src.[record_usage],
				target.[region_source] = src.[region_source]

            OUTPUT $Action Action_Out, src.[entity_id],	src.[oa_type],	src.[oa_sub_type],	src.[title_],	src.[description_],	src.[creator_],	src.[create_date],	src.[last_modifier],	src.[last_modification_date],	src.[completion_date],	src.[assignee_],	src.[owner_],	src.[process_instance_id],	src.[due_date],	src.[status_],	src.[priority_],	src.[context_],	src.[oa_entity_params],	src.[insert_by],	src.[update_by],	src.[insert_time],	src.[update_time],	src.[record_usage],	src.[region_source]
            INTO ##temp_claim_t_oa_entity_merge_output;
 
        /*Gather info for etl_controller*/
                
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )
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
        

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_process_start_datetime,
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
                      
