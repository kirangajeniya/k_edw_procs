-- Database: AW_SRC
-- Schema: ebao
-- Procedure: usp_load_claim_t_dd_busi_object


--exec aw_Src.ebao.usp_load_claim_t_dd_busi_object

CREATE PROCEDURE ebao.usp_load_claim_t_dd_busi_object

AS 

	/*****************************************************************************
	**		Name:	ebao.usp_load_claim_t_dd_busi_object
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_claim_t_dd_busi_object_merge_output'))  
      DROP TABLE ##temp_claim_t_dd_busi_object_merge_output
    
    CREATE TABLE ##temp_claim_t_dd_busi_object_merge_output 
	(
	MergeAction           VARCHAR (10)   NULL,
	[object_id] [numeric](19, 0) NOT NULL,
	[name] [nvarchar](200) NOT NULL,
	[description] [nvarchar](max) NULL,
	[code] [nvarchar](100) NOT NULL,
	[model_id] [numeric](19, 0) NULL,
	[is_abstract] [nvarchar](1) NULL,
	[business_code] [nvarchar](100) NULL,
	[context_id] [numeric](19, 0) NULL,
	[class_id] [numeric](19, 0) NULL,
	[super_object_id] [numeric](19, 0) NULL,
	[dynamic_fields] [nvarchar](max) NULL,
	[object_reference_id] [numeric](19, 0) NULL,
	[insert_by] [numeric](19, 0) NOT NULL,
	[update_by] [numeric](19, 0) NOT NULL,
	[insert_time] [datetime2](6) NULL,
	[update_time] [datetime2](6) NULL,
	[record_usage] [numeric](1, 0) NOT NULL,
	[delete_when_no_linked_child] [nvarchar](1) NULL,
	[scope_ids] [nvarchar](max) NULL,
	[dynamic_object_resolver_bean] [nvarchar](max) NULL,
	[is_dynamic] [nvarchar](1) NULL,
	[module_id] [numeric](19, 0) NOT NULL,
	[business_key] [nvarchar](255) NULL,
	[region_source] [tinyint] NOT NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			MERGE aw_src.ebao.claim_t_dd_busi_object target
            USING 
            ( SELECT 
				[object_id],
				[name],
				[description],
				[code],
				[model_id],
				[is_abstract],
				[business_code],
				[context_id],
				[class_id],
				[super_object_id],
				[dynamic_fields],
				[object_reference_id],
				[insert_by],
				[update_by],
				[insert_time],
				[update_time],
				[record_usage],
				[delete_when_no_linked_child],
				[scope_ids],
				[dynamic_object_resolver_bean],
				[is_dynamic],
				[module_id],
				[business_key],
				[region_source]

              FROM aw_stg.ebao.claim_t_dd_busi_object_Latest
			  --FROM aw_src.ebao.claim_t_dd_busi_object_Source
            ) src
            ON ( target.[object_id] = src.[object_id] and target.[region_source] = src.[region_source])
            WHEN NOT MATCHED 
              THEN INSERT ( [object_id],	[name],	[description],	[code],	[model_id],	[is_abstract],	[business_code],	[context_id],	[class_id],	[super_object_id],	[dynamic_fields],	[object_reference_id],	[insert_by],	[update_by],	[insert_time],	[update_time],	[record_usage],	[delete_when_no_linked_child],	[scope_ids],	[dynamic_object_resolver_bean],	[is_dynamic],	[module_id],	[business_key],	[region_source]
			        )
             VALUES ( src.[object_id],	src.[name],	src.[description],	src.[code],	src.[model_id],	src.[is_abstract],	src.[business_code],	src.[context_id],	src.[class_id],	src.[super_object_id],	src.[dynamic_fields],	src.[object_reference_id],	src.[insert_by],	src.[update_by],	src.[insert_time],	src.[update_time],	src.[record_usage],	src.[delete_when_no_linked_child],	src.[scope_ids],	src.[dynamic_object_resolver_bean],	src.[is_dynamic],	src.[module_id],	src.[business_key],	src.[region_source]
              )
            WHEN MATCHED
              THEN UPDATE SET
				target.[object_id] = src.[object_id],
				target.[name] = src.[name],
				target.[description] = src.[description],
				target.[code] = src.[code],
				target.[model_id] = src.[model_id],
				target.[is_abstract] = src.[is_abstract],
				target.[business_code] = src.[business_code],
				target.[context_id] = src.[context_id],
				target.[class_id] = src.[class_id],
				target.[super_object_id] = src.[super_object_id],
				target.[dynamic_fields] = src.[dynamic_fields],
				target.[object_reference_id] = src.[object_reference_id],
				target.[insert_by] = src.[insert_by],
				target.[update_by] = src.[update_by],
				target.[insert_time] = src.[insert_time],
				target.[update_time] = src.[update_time],
				target.[record_usage] = src.[record_usage],
				target.[delete_when_no_linked_child] = src.[delete_when_no_linked_child],
				target.[scope_ids] = src.[scope_ids],
				target.[dynamic_object_resolver_bean] = src.[dynamic_object_resolver_bean],
				target.[is_dynamic] = src.[is_dynamic],
				target.[module_id] = src.[module_id],
				target.[business_key] = src.[business_key],
				target.[region_source] = src.[region_source]

            OUTPUT $Action Action_Out, src.[object_id],	src.[name],	src.[description],	src.[code],	src.[model_id],	src.[is_abstract],	src.[business_code],	src.[context_id],	src.[class_id],	src.[super_object_id],	src.[dynamic_fields],	src.[object_reference_id],	src.[insert_by],	src.[update_by],	src.[insert_time],	src.[update_time],	src.[record_usage],	src.[delete_when_no_linked_child],	src.[scope_ids],	src.[dynamic_object_resolver_bean],	src.[is_dynamic],	src.[module_id],	src.[business_key],	src.[region_source]
            INTO ##temp_claim_t_dd_busi_object_merge_output;
 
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
                      
