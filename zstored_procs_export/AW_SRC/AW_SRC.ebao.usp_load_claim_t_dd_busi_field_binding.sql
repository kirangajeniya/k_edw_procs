-- Database: AW_SRC
-- Schema: ebao
-- Procedure: usp_load_claim_t_dd_busi_field_binding


--exec aw_Src.ebao.usp_load_claim_t_dd_busi_field_binding

CREATE PROCEDURE ebao.usp_load_claim_t_dd_busi_field_binding

AS 

	/*****************************************************************************
	**		Name:	ebao.usp_load_claim_t_dd_busi_field_binding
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_claim_t_dd_busi_field_binding_merge_output'))  
      DROP TABLE ##temp_claim_t_dd_busi_field_binding_merge_output
    
    CREATE TABLE ##temp_claim_t_dd_busi_field_binding_merge_output 
	(
	MergeAction           VARCHAR (10)   NULL,
	[binding_id] [numeric](19, 0) NOT NULL,
	[field_id] [numeric](19, 0) NOT NULL,
	[object_id] [numeric](19, 0) NOT NULL,
	[tag_ids] [nvarchar](128) NULL,
	[dynamic_fields] [nvarchar](1000) NULL,
	[is_fixed] [nvarchar](1) NULL,
	[is_masked] [nvarchar](1) NULL,
	[is_encrypted] [nvarchar](1) NULL,
	[property_id] [numeric](19, 0) NULL,
	[code_table_id] [numeric](19, 0) NULL,
	[is_input] [nvarchar](1) NULL,
	[insert_by] [numeric](19, 0) NOT NULL,
	[update_by] [numeric](19, 0) NOT NULL,
	[insert_time] [datetime2](6) NULL,
	[update_time] [datetime2](6) NULL,
	[record_usage] [numeric](1, 0) NOT NULL,
	[is_formula] [nvarchar](1) NULL,
	[formula_text] [nvarchar](128) NULL,
	[scope_ids] [nvarchar](128) NULL,
	[help_text] [nvarchar](255) NULL,
	[is_technical] [nvarchar](1) NULL,
	[validation_rule] [nvarchar](1024) NULL,
	[mandatory_rule] [nvarchar](1024) NULL,
	[default_value_rule] [nvarchar](1024) NULL,
	[min_length] [numeric](19, 0) NULL,
	[max_length] [numeric](19, 0) NULL,
	[min_value] [numeric](20, 8) NULL,
	[max_value] [numeric](20, 8) NULL,
	[value_conflict_action] [numeric](5, 0) NULL,
	[precision] [numeric](2, 0) NULL,
	[is_unique] [nvarchar](1) NULL,
	[field_label] [nvarchar](200) NULL,
	[is_mandatory] [nvarchar](1) NULL,
	[default_value] [nvarchar](200) NULL,
	[value_copy_rule_group] [nvarchar](1000) NULL,
	[field_scale] [numeric](2, 0) NULL,
	[field_comments] [nvarchar](500) NULL,
	[condition_fields] [nvarchar](256) NULL,
	[acord_path] [nvarchar](255) NULL,
	[acord_field] [nvarchar](64) NULL,
	[value_list] [nvarchar](4000) NULL,
	[mask_rule] [nvarchar](100) NULL,
	[region_source] [tinyint] NOT NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			MERGE aw_src.ebao.claim_t_dd_busi_field_binding target
            USING 
            ( SELECT 
			    [binding_id],
				[field_id],
				[object_id],
				[tag_ids],
				[dynamic_fields],
				[is_fixed],
				[is_masked],
				[is_encrypted],
				[property_id],
				[code_table_id],
				[is_input],
				[insert_by],
				[update_by],
				[insert_time],
				[update_time],
				[record_usage],
				[is_formula],
				[formula_text],
				[scope_ids],
				[help_text],
				[is_technical],
				[validation_rule],
				[mandatory_rule],
				[default_value_rule],
				[min_length],
				[max_length],
				[min_value],
				[max_value],
				[value_conflict_action],
				[precision],
				[is_unique],
				[field_label],
				[is_mandatory],
				[default_value],
				[value_copy_rule_group],
				[field_scale],
				[field_comments],
				[condition_fields],
				[acord_path],
				[acord_field],
				[value_list],
				[mask_rule],
				[region_source]
              FROM aw_stg.ebao.claim_t_dd_busi_field_binding_Latest
			  --FROM aw_src.ebao.claim_t_dd_busi_field_binding_Source
            ) src
            ON ( target.[binding_id] = src.[binding_id] and target.[region_source] = src.[region_source])
            WHEN NOT MATCHED 
              THEN INSERT ( [binding_id],	[field_id],	[object_id],	[tag_ids],	[dynamic_fields],	[is_fixed],	[is_masked],	[is_encrypted],	[property_id],	[code_table_id],	[is_input],	[insert_by],	[update_by],	[insert_time],	[update_time],	[record_usage],	[is_formula],	[formula_text],	[scope_ids],	[help_text],	[is_technical],	[validation_rule],	[mandatory_rule],	[default_value_rule],	[min_length],	[max_length],	[min_value],	[max_value],	[value_conflict_action],	[precision],	[is_unique],	[field_label],	[is_mandatory],	[default_value],	[value_copy_rule_group],	[field_scale],	[field_comments],	[condition_fields],	[acord_path],	[acord_field],	[value_list],	[mask_rule],	[region_source]
			        )
             VALUES ( src.[binding_id],	src.[field_id],	src.[object_id],	src.[tag_ids],	src.[dynamic_fields],	src.[is_fixed],	src.[is_masked],	src.[is_encrypted],	src.[property_id],	src.[code_table_id],	src.[is_input],	src.[insert_by],	src.[update_by],	src.[insert_time],	src.[update_time],	src.[record_usage],	src.[is_formula],	src.[formula_text],	src.[scope_ids],	src.[help_text],	src.[is_technical],	src.[validation_rule],	src.[mandatory_rule],	src.[default_value_rule],	src.[min_length],	src.[max_length],	src.[min_value],	src.[max_value],	src.[value_conflict_action],	src.[precision],	src.[is_unique],	src.[field_label],	src.[is_mandatory],	src.[default_value],	src.[value_copy_rule_group],	src.[field_scale],	src.[field_comments],	src.[condition_fields],	src.[acord_path],	src.[acord_field],	src.[value_list],	src.[mask_rule],	src.[region_source]
              )
            WHEN MATCHED
              THEN UPDATE SET
				target.[binding_id] = src.[binding_id],
				target.[field_id] = src.[field_id],
				target.[object_id] = src.[object_id],
				target.[tag_ids] = src.[tag_ids],
				target.[dynamic_fields] = src.[dynamic_fields],
				target.[is_fixed] = src.[is_fixed],
				target.[is_masked] = src.[is_masked],
				target.[is_encrypted] = src.[is_encrypted],
				target.[property_id] = src.[property_id],
				target.[code_table_id] = src.[code_table_id],
				target.[is_input] = src.[is_input],
				target.[insert_by] = src.[insert_by],
				target.[update_by] = src.[update_by],
				target.[insert_time] = src.[insert_time],
				target.[update_time] = src.[update_time],
				target.[record_usage] = src.[record_usage],
				target.[is_formula] = src.[is_formula],
				target.[formula_text] = src.[formula_text],
				target.[scope_ids] = src.[scope_ids],
				target.[help_text] = src.[help_text],
				target.[is_technical] = src.[is_technical],
				target.[validation_rule] = src.[validation_rule],
				target.[mandatory_rule] = src.[mandatory_rule],
				target.[default_value_rule] = src.[default_value_rule],
				target.[min_length] = src.[min_length],
				target.[max_length] = src.[max_length],
				target.[min_value] = src.[min_value],
				target.[max_value] = src.[max_value],
				target.[value_conflict_action] = src.[value_conflict_action],
				target.[precision] = src.[precision],
				target.[is_unique] = src.[is_unique],
				target.[field_label] = src.[field_label],
				target.[is_mandatory] = src.[is_mandatory],
				target.[default_value] = src.[default_value],
				target.[value_copy_rule_group] = src.[value_copy_rule_group],
				target.[field_scale] = src.[field_scale],
				target.[field_comments] = src.[field_comments],
				target.[condition_fields] = src.[condition_fields],
				target.[acord_path] = src.[acord_path],
				target.[acord_field] = src.[acord_field],
				target.[value_list] = src.[value_list],
				target.[mask_rule] = src.[mask_rule],
				target.[region_source] = src.[region_source]



            OUTPUT $Action Action_Out, src.[binding_id],	src.[field_id],	src.[object_id],	src.[tag_ids],	src.[dynamic_fields],	src.[is_fixed],	src.[is_masked],	src.[is_encrypted],	src.[property_id],	src.[code_table_id],	src.[is_input],	src.[insert_by],	src.[update_by],	src.[insert_time],	src.[update_time],	src.[record_usage],	src.[is_formula],	src.[formula_text],	src.[scope_ids],	src.[help_text],	src.[is_technical],	src.[validation_rule],	src.[mandatory_rule],	src.[default_value_rule],	src.[min_length],	src.[max_length],	src.[min_value],	src.[max_value],	src.[value_conflict_action],	src.[precision],	src.[is_unique],	src.[field_label],	src.[is_mandatory],	src.[default_value],	src.[value_copy_rule_group],	src.[field_scale],	src.[field_comments],	src.[condition_fields],	src.[acord_path],	src.[acord_field],	src.[value_list],	src.[mask_rule],	src.[region_source]
            INTO ##temp_claim_t_dd_busi_field_binding_merge_output;
 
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
                      
