-- Database: AW_SRC
-- Schema: ebao
-- Procedure: usp_load_address_t_pub_address


--exec aw_Src.ebao.usp_load_address_t_pub_address

CREATE PROCEDURE ebao.usp_load_address_t_pub_address

AS 

	/*****************************************************************************
	**		Name:	ebao.usp_load_address_t_pub_address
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
         WHERE  ID = OBJECT_ID('tempdb.dbo.##temp_address_t_pub_address_merge_output'))  
      DROP TABLE ##temp_address_t_pub_address_merge_output
    
    CREATE TABLE ##temp_address_t_pub_address_merge_output 
	(
	MergeAction           VARCHAR (10)   NULL,
	[address_id] [numeric](19, 0) NOT NULL,
	[address_type] [numeric](3, 0) NULL,
	[address_status] [numeric](3, 0) NULL,
	[is_primary_address] [nvarchar](1) NULL,
	[country] [nvarchar](100) NULL,
	[address_line_1] [nvarchar](500) NULL,
	[address_line_2] [nvarchar](500) NULL,
	[address_line_3] [nvarchar](500) NULL,
	[city] [nvarchar](100) NULL,
	[district] [nvarchar](100) NULL,
	[sub_district] [nvarchar](100) NULL,
	[county] [nvarchar](100) NULL,
	[state] [nvarchar](100) NULL,
	[post_code] [nvarchar](20) NULL,
	[refer_id] [numeric](19, 0) NULL,
	[full_address] [nvarchar](max) NULL,
	[insert_by] [numeric](19, 0) NULL,
	[update_by] [numeric](19, 0) NULL,
	[insert_time] [datetime2](6) NULL,
	[update_time] [datetime2](6) NULL,
	[business_object_id] [numeric](19, 0) NULL,
	[mailing_name] [nvarchar](100) NULL,
	[region_source] [tinyint] NOT NULL
    )

    BEGIN TRY
  
      BEGIN TRANSACTION 

			MERGE aw_src.ebao.address_t_pub_address target
            USING 
            ( SELECT 
				[address_id],
				[address_type],
				[address_status],
				[is_primary_address],
				[country],
				[address_line_1],
				[address_line_2],
				[address_line_3],
				[city],
				[district],
				[sub_district],
				[county],
				[state],
				[post_code],
				[refer_id],
				[full_address],
				[insert_by],
				[update_by],
				[insert_time],
				[update_time],
				[business_object_id],
				[mailing_name],
				[region_source] 
              FROM aw_stg.ebao.address_t_pub_address_Latest
			  --FROM aw_src.ebao.address_t_pub_address_Source
            ) src
            ON ( target.[address_id] = src.[address_id] and target.[region_source] = src.[region_source])
            WHEN NOT MATCHED 
              THEN INSERT ( [address_id],	[address_type],	[address_status],	[is_primary_address],	[country],	[address_line_1],	[address_line_2],	[address_line_3],	[city],	[district],	[sub_district],	[county],	[state],	[post_code],	[refer_id],	[full_address],	[insert_by],	[update_by],	[insert_time],	[update_time],	[business_object_id],	[mailing_name],	[region_source]
			        )
             VALUES ( src.[address_id],	src.[address_type],	src.[address_status],	src.[is_primary_address],	src.[country],	src.[address_line_1],	src.[address_line_2],	src.[address_line_3],	src.[city],	src.[district],	src.[sub_district],	src.[county],	src.[state],	src.[post_code],	src.[refer_id],	src.[full_address],	src.[insert_by],	src.[update_by],	src.[insert_time],	src.[update_time],	src.[business_object_id],	src.[mailing_name],	src.[region_source]
              )
            WHEN MATCHED
              THEN UPDATE SET
					target.[address_id] = src.[address_id],
					target.[address_type] = src.[address_type],
					target.[address_status] = src.[address_status],
					target.[is_primary_address] = src.[is_primary_address],
					target.[country] = src.[country],
					target.[address_line_1] = src.[address_line_1],
					target.[address_line_2] = src.[address_line_2],
					target.[address_line_3] = src.[address_line_3],
					target.[city] = src.[city],
					target.[district] = src.[district],
					target.[sub_district] = src.[sub_district],
					target.[county] = src.[county],
					target.[state] = src.[state],
					target.[post_code] = src.[post_code],
					target.[refer_id] = src.[refer_id],
					target.[full_address] = src.[full_address],
					target.[insert_by] = src.[insert_by],
					target.[update_by] = src.[update_by],
					target.[insert_time] = src.[insert_time],
					target.[update_time] = src.[update_time],
					target.[business_object_id] = src.[business_object_id],
					target.[mailing_name] = src.[mailing_name],
					target.[region_source] = src.[region_source]


            OUTPUT $Action Action_Out, src.[address_id],	src.[address_type],	src.[address_status],	src.[is_primary_address],	src.[country],	src.[address_line_1],	src.[address_line_2],	src.[address_line_3],	src.[city],	src.[district],	src.[sub_district],	src.[county],	src.[state],	src.[post_code],	src.[refer_id],	src.[full_address],	src.[insert_by],	src.[update_by],	src.[insert_time],	src.[update_time],	src.[business_object_id],	src.[mailing_name],	src.[region_source]
            INTO ##temp_address_t_pub_address_merge_output;
 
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
                      
