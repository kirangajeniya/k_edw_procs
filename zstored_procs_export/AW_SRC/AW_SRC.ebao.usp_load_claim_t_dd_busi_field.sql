-- Database: AW_SRC
-- Schema: ebao
-- Procedure: usp_load_claim_t_dd_busi_field


--exec aw_Src.ebao.usp_load_claim_t_dd_busi_field

CREATE PROCEDURE ebao.usp_load_claim_t_dd_busi_field

AS 

	/*****************************************************************************
	**		Name:	ebao.usp_load_claim_t_dd_busi_field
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_claim_t_dd_busi_field_merge_output'))  
      DROP TABLE ##temp_claim_t_dd_busi_field_merge_output
    
    CREATE TABLE ##temp_claim_t_dd_busi_field_merge_output 
	(
	MergeAction           VARCHAR (10)   NULL,
	[field_id] [numeric](19, 0) NOT NULL,
	[name] [nvarchar](100) NOT NULL,
	[label_] [nvarchar](255) NULL,
	[description] [nvarchar](500) NULL,
	[alias] [nvarchar](250) NULL,
	[field_type] [numeric](19, 0) NULL,
	[dynamic_fields] [nvarchar](4000) NULL,
	[insert_by] [numeric](19, 0) NOT NULL,
	[update_by] [numeric](19, 0) NOT NULL,
	[insert_time] [datetime2](6) NULL,
	[update_time] [datetime2](6) NULL,
	[record_usage] [numeric](1, 0) NOT NULL,
	[is_acord] [nvarchar](1) NULL,
	[acord_path] [nvarchar](1000) NULL,
	[acord_field] [nvarchar](1000) NULL,
	[region_source] [tinyint] NOT NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			MERGE aw_src.ebao.claim_t_dd_busi_field target
            USING 
            ( SELECT 
				[field_id],
				[name],
				[label_],
				[description],
				[alias],
				[field_type],
				[dynamic_fields],
				[insert_by],
				[update_by],
				[insert_time],
				[update_time],
				[record_usage],
				[is_acord],
				[acord_path],
				[acord_field],
				[region_source]

              FROM aw_stg.ebao.claim_t_dd_busi_field_Latest
			  --FROM aw_src.ebao.claim_t_dd_busi_field_Source
            ) src
            ON ( target.[field_id] = src.[field_id] and target.[region_source] = src.[region_source])
            WHEN NOT MATCHED 
              THEN INSERT ( [field_id],	[name],	[label_],	[description],	[alias],	[field_type],	[dynamic_fields],	[insert_by],	[update_by],	[insert_time],	[update_time],	[record_usage],	[is_acord],	[acord_path],	[acord_field],	[region_source]
			        )
             VALUES ( src.[field_id],	src.[name],	src.[label_],	src.[description],	src.[alias],	src.[field_type],	src.[dynamic_fields],	src.[insert_by],	src.[update_by],	src.[insert_time],	src.[update_time],	src.[record_usage],	src.[is_acord],	src.[acord_path],	src.[acord_field],	src.[region_source]
              )
            WHEN MATCHED
              THEN UPDATE SET
				target.[field_id] = src.[field_id],
				target.[name] = src.[name],
				target.[label_] = src.[label_],
				target.[description] = src.[description],
				target.[alias] = src.[alias],
				target.[field_type] = src.[field_type],
				target.[dynamic_fields] = src.[dynamic_fields],
				target.[insert_by] = src.[insert_by],
				target.[update_by] = src.[update_by],
				target.[insert_time] = src.[insert_time],
				target.[update_time] = src.[update_time],
				target.[record_usage] = src.[record_usage],
				target.[is_acord] = src.[is_acord],
				target.[acord_path] = src.[acord_path],
				target.[acord_field] = src.[acord_field],
				target.[region_source] = src.[region_source]

            OUTPUT $Action Action_Out, src.[field_id],	src.[name],	src.[label_],	src.[description],	src.[alias],	src.[field_type],	src.[dynamic_fields],	src.[insert_by],	src.[update_by],	src.[insert_time],	src.[update_time],	src.[record_usage],	src.[is_acord],	src.[acord_path],	src.[acord_field],	src.[region_source]
            INTO ##temp_claim_t_dd_busi_field_merge_output;
 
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
                      
