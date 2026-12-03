-- Database: AW_SRC
-- Schema: ebao
-- Procedure: usp_load_claim_t_dd_busi_object_relation


--exec aw_Src.ebao.usp_load_claim_t_dd_busi_object_relation

CREATE PROCEDURE ebao.usp_load_claim_t_dd_busi_object_relation

AS 

	/*****************************************************************************
	**		Name:	ebao.usp_load_claim_t_dd_busi_object_relation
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_claim_t_dd_busi_object_relation_merge_output'))  
      DROP TABLE ##temp_claim_t_dd_busi_object_relation_merge_output
    
    CREATE TABLE ##temp_claim_t_dd_busi_object_relation_merge_output 
	(
	MergeAction           VARCHAR (10)   NULL,
	[relation_id] [numeric](19, 0) NOT NULL,
	[object_id] [numeric](19, 0) NOT NULL,
	[parent_object_id] [numeric](19, 0) NOT NULL,
	[relation_type] [numeric](5, 0) NULL,
	[is_auto_generate_child] [nvarchar](1) NULL,
	[dynamic_fields] [nvarchar](max) NULL,
	[insert_by] [numeric](19, 0) NOT NULL,
	[update_by] [numeric](19, 0) NOT NULL,
	[insert_time] [datetime2](6) NULL,
	[update_time] [datetime2](6) NULL,
	[record_usage] [numeric](1, 0) NOT NULL,
	[min_occurrence] [numeric](19, 0) NULL,
	[max_occurrence] [numeric](19, 0) NULL,
	[max_occurrence_expression] [nvarchar](max) NULL,
	[min_occurrence_expression] [nvarchar](max) NULL,
	[model_relation_name] [nvarchar](200) NULL,
	[region_source] [tinyint] NOT NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			MERGE aw_src.ebao.claim_t_dd_busi_object_relation target
            USING 
            ( SELECT 
				[relation_id],
				[object_id],
				[parent_object_id],
				[relation_type],
				[is_auto_generate_child],
				[dynamic_fields],
				[insert_by],
				[update_by],
				[insert_time],
				[update_time],
				[record_usage],
				[min_occurrence],
				[max_occurrence],
				[max_occurrence_expression],
				[min_occurrence_expression],
				[model_relation_name],
				[region_source]

              FROM aw_stg.ebao.claim_t_dd_busi_object_relation_Latest
			  --FROM aw_src.ebao.claim_t_dd_busi_object_relation_Source
            ) src
            ON ( target.[relation_id] = src.[relation_id] and target.[region_source] = src.[region_source])
            WHEN NOT MATCHED 
              THEN INSERT ( [relation_id],	[object_id],	[parent_object_id],	[relation_type],	[is_auto_generate_child],	[dynamic_fields],	[insert_by],	[update_by],	[insert_time],	[update_time],	[record_usage],	[min_occurrence],	[max_occurrence],	[max_occurrence_expression],	[min_occurrence_expression],	[model_relation_name],	[region_source]
			        )
             VALUES ( src.[relation_id],	src.[object_id],	src.[parent_object_id],	src.[relation_type],	src.[is_auto_generate_child],	src.[dynamic_fields],	src.[insert_by],	src.[update_by],	src.[insert_time],	src.[update_time],	src.[record_usage],	src.[min_occurrence],	src.[max_occurrence],	src.[max_occurrence_expression],	src.[min_occurrence_expression],	src.[model_relation_name],	src.[region_source]
              )
            WHEN MATCHED
              THEN UPDATE SET
				target.[relation_id] = src.[relation_id],
				target.[object_id] = src.[object_id],
				target.[parent_object_id] = src.[parent_object_id],
				target.[relation_type] = src.[relation_type],
				target.[is_auto_generate_child] = src.[is_auto_generate_child],
				target.[dynamic_fields] = src.[dynamic_fields],
				target.[insert_by] = src.[insert_by],
				target.[update_by] = src.[update_by],
				target.[insert_time] = src.[insert_time],
				target.[update_time] = src.[update_time],
				target.[record_usage] = src.[record_usage],
				target.[min_occurrence] = src.[min_occurrence],
				target.[max_occurrence] = src.[max_occurrence],
				target.[max_occurrence_expression] = src.[max_occurrence_expression],
				target.[min_occurrence_expression] = src.[min_occurrence_expression],
				target.[model_relation_name] = src.[model_relation_name],
				target.[region_source] = src.[region_source]

            OUTPUT $Action Action_Out, src.[relation_id],	src.[object_id],	src.[parent_object_id],	src.[relation_type],	src.[is_auto_generate_child],	src.[dynamic_fields],	src.[insert_by],	src.[update_by],	src.[insert_time],	src.[update_time],	src.[record_usage],	src.[min_occurrence],	src.[max_occurrence],	src.[max_occurrence_expression],	src.[min_occurrence_expression],	src.[model_relation_name],	src.[region_source]
            INTO ##temp_claim_t_dd_busi_object_relation_merge_output;
 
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
                      
