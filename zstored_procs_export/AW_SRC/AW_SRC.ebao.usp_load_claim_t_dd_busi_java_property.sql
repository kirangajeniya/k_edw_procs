-- Database: AW_SRC
-- Schema: ebao
-- Procedure: usp_load_claim_t_dd_busi_java_property


--exec aw_Src.ebao.usp_load_claim_t_dd_busi_java_property

CREATE PROCEDURE ebao.usp_load_claim_t_dd_busi_java_property

AS 

	/*****************************************************************************
	**		Name:	ebao.usp_load_claim_t_dd_busi_java_property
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_claim_t_dd_busi_java_property_merge_output'))  
      DROP TABLE ##temp_claim_t_dd_busi_java_property_merge_output
    
    CREATE TABLE ##temp_claim_t_dd_busi_java_property_merge_output 
	(
	MergeAction           VARCHAR (10)   NULL,
	[property_id] [numeric](19, 0) NOT NULL,
	[name] [nvarchar](100) NULL,
	[description] [nvarchar](500) NULL,
	[class_id] [numeric](19, 0) NULL,
	[java_type] [numeric](19, 0) NULL,
	[alias] [nvarchar](250) NULL,
	[insert_by] [numeric](19, 0) NOT NULL,
	[update_by] [numeric](19, 0) NOT NULL,
	[insert_time] [datetime2](6) NULL,
	[update_time] [datetime2](6) NULL,
	[record_usage] [numeric](1, 0) NOT NULL,
	[table_name] [nvarchar](30) NULL,
	[column_name] [nvarchar](60) NULL,
	[business_key] [nvarchar](255) NULL,
	[field_length] [numeric](10, 0) NULL,
	[field_precision] [numeric](2, 0) NULL,
	[field_scale] [numeric](2, 0) NULL,
	[field_comments] [nvarchar](max) NULL,
	[region_source] [tinyint] NOT NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			MERGE aw_src.ebao.claim_t_dd_busi_java_property target
            USING 
            ( SELECT 
				[property_id],
				[name],
				[description],
				[class_id],
				[java_type],
				[alias],
				[insert_by],
				[update_by],
				[insert_time],
				[update_time],
				[record_usage],
				[table_name],
				[column_name],
				[business_key],
				[field_length],
				[field_precision],
				[field_scale],
				[field_comments],
				[region_source]

              FROM aw_stg.ebao.claim_t_dd_busi_java_property_Latest
			  --FROM aw_src.ebao.claim_t_dd_busi_java_property_Source
            ) src
            ON ( target.[property_id] = src.[property_id] and target.[region_source] = src.[region_source])
            WHEN NOT MATCHED 
              THEN INSERT ( [property_id],	[name],	[description],	[class_id],	[java_type],	[alias],	[insert_by],	[update_by],	[insert_time],	[update_time],	[record_usage],	[table_name],	[column_name],	[business_key],	[field_length],	[field_precision],	[field_scale],	[field_comments],	[region_source]
			        )
             VALUES ( src.[property_id],	src.[name],	src.[description],	src.[class_id],	src.[java_type],	src.[alias],	src.[insert_by],	src.[update_by],	src.[insert_time],	src.[update_time],	src.[record_usage],	src.[table_name],	src.[column_name],	src.[business_key],	src.[field_length],	src.[field_precision],	src.[field_scale],	src.[field_comments],	src.[region_source]
              )
            WHEN MATCHED
              THEN UPDATE SET
				target.[property_id] = src.[property_id],
				target.[name] = src.[name],
				target.[description] = src.[description],
				target.[class_id] = src.[class_id],
				target.[java_type] = src.[java_type],
				target.[alias] = src.[alias],
				target.[insert_by] = src.[insert_by],
				target.[update_by] = src.[update_by],
				target.[insert_time] = src.[insert_time],
				target.[update_time] = src.[update_time],
				target.[record_usage] = src.[record_usage],
				target.[table_name] = src.[table_name],
				target.[column_name] = src.[column_name],
				target.[business_key] = src.[business_key],
				target.[field_length] = src.[field_length],
				target.[field_precision] = src.[field_precision],
				target.[field_scale] = src.[field_scale],
				target.[field_comments] = src.[field_comments],
				target.[region_source] = src.[region_source]

            OUTPUT $Action Action_Out, src.[property_id],	src.[name],	src.[description],	src.[class_id],	src.[java_type],	src.[alias],	src.[insert_by],	src.[update_by],	src.[insert_time],	src.[update_time],	src.[record_usage],	src.[table_name],	src.[column_name],	src.[business_key],	src.[field_length],	src.[field_precision],	src.[field_scale],	src.[field_comments],	src.[region_source]
            INTO ##temp_claim_t_dd_busi_java_property_merge_output;
 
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
                      
