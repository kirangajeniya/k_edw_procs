-- Database: ETL
-- Schema: dbo
-- Procedure: usp_insert_etl_controller_instance


CREATE PROCEDURE [dbo].[usp_insert_etl_controller_instance]
    @ps_process_name VARCHAR(100) ,  
    @pdt_data_datetime DATETIME ,  
    @pdt_process_start_datetime DATETIME ,  
    @pdt_process_end_datetime DATETIME ,  
    @pn_max_external_event_id BIGINT = NULL ,  
    @pn_rows_processed BIGINT ,  
    @pn_error_number INT ,  
    @ps_comment NVARCHAR(800) ,  
    @pn_max_processed_event_id BIGINT  ,
    @ps_parameter VARCHAR(50) = NULL ,
    @v_rows_processed INT

AS /*  
 * Name:  insert_etl_instance  
 * Author:  Kevin Broderick
 * Date:  2013-06-25  
 * Description: Create an instance etl process record
 * Revision:   
 */  
    BEGIN  
        SET nocount ON  
		
		-- etl_instance audit logging
		DECLARE @query NVARCHAR(MAX)
			, @vbi_batch_key INT
			, @vbi_etl_controller_key BIGINT
			, @vi_modified_records INT = 0
			, @vi_total_records INT = 0
			, @vi_total_active_records INT = 0
			, @vs_destination_database NVARCHAR(50)
			, @vs_destination_table NVARCHAR(75)
			, @vs_process_start_datetime NVARCHAR(100) = CONVERT(VARCHAR, @pdt_process_start_datetime, 121)
			, @vs_process_end_datetime NVARCHAR(100) = CONVERT(VARCHAR, @pdt_process_end_datetime, 121)
			
		DECLARE @vt_count TABLE(c INT) -- Inserting counts to prevent output
		
		-- Get etl_controller_key
		SELECT @vbi_etl_controller_key = etl_controller_key
			, @vs_destination_database = destination_database
			, @vs_destination_table = destination_table
			FROM ETL.dbo.etl_controller
			WHERE process_name = @ps_process_name
		
		-- Get batch_id
		EXEC [ETL].[dbo].[usp_etl_batch_get_id] 
			@vbi_batch_key OUTPUT
		
		-- Insert total record count and total active record count for EDW tables
		IF @vs_destination_database = 'AW_EDW'
		BEGIN
		
			-- total
			SET @query = 'SELECT COUNT(*) FROM ' + @vs_destination_database + '.' + @vs_destination_table 	
			--EXEC sp_executesql @query, 	N'@vi_total_records int output', @vi_total_records OUTPUT
			INSERT INTO @vt_count EXEC sp_executesql @query
			SELECT @vi_total_records = c FROM @vt_count
			DELETE FROM @vt_count
			
			-- total active
			SET @query = 'SELECT COUNT(*) FROM ' + @vs_destination_database + '.' + @vs_destination_table
				+ ' WHERE modify_datetime IS NULL'
			--EXEC sp_executesql @query, 	N'@vi_total_active_records int output', @vi_total_active_records OUTPUT
			INSERT INTO @vt_count EXEC sp_executesql @query
			SELECT @vi_total_active_records = c FROM @vt_count
			DELETE FROM @vt_count
			
			-- modified by this process
			SET @query = 'SELECT COUNT(*) FROM ' + @vs_destination_database + '.' + @vs_destination_table
				+ ' WHERE modify_datetime IS NOT NULL AND modify_datetime BETWEEN ''' 
				+ @vs_process_start_datetime + ''' AND ''' + @vs_process_end_datetime + ''''
			--EXEC sp_executesql @query, 	N'@vi_modified_records int output', @vi_modified_records OUTPUT					
			INSERT INTO @vt_count EXEC sp_executesql @query
			SELECT @vi_modified_records = c FROM @vt_count
			DELETE FROM @vt_count
			
		END
		
		INSERT INTO [ETL].[dbo].[etl_controller_instance]
           ([etl_controller_key]
           ,[batch_key]
           ,[data_datetime]
           --,[max_processed_event_id]
           ,[max_processed_external_event_id]
           ,[process_start_datetime]
           ,[process_end_datetime]
           ,[rows_processed]
           ,[rows_modified]
           ,[total_records]
           ,[total_active_records]
           ,[error_number]
           ,[comment])
		 VALUES
			   (@vbi_etl_controller_key
			   ,@vbi_batch_key
			   ,CURRENT_TIMESTAMP
			   --,<max_processed_event_id, bigint,>
			   ,@pn_max_external_event_id
			   ,@pdt_process_start_datetime
			   ,@pdt_process_end_datetime
			   ,@pn_rows_processed
			   ,0 -- TODO <rows_modified, bigint,>
			   ,@vi_total_records -- TODO <total_records, int,>
			   ,@vi_total_active_records -- TODO <total_active_records, int,>
			   ,@pn_error_number
			   ,@ps_comment)

		DECLARE @vbi_etl_ci_key  BIGINT = SCOPE_IDENTITY()

		DECLARE @vs_batch_key NVARCHAR(26) = CONVERT(NVARCHAR(26), @vbi_batch_key)
		DECLARE @vs_etl_ci_key NVARCHAR(26) = CONVERT(NVARCHAR(26), @vbi_etl_ci_key)

		-- testing update of batch key on AW_EDW.mapping.policies
		
		IF @ps_process_name = 'mapping.usp_load_policies_by_source'
		BEGIN
		
			SET @query = 'UPDATE ' + @vs_destination_database + '.' + @vs_destination_table
						+ ' SET insert_batch_key = ' + @vs_batch_key
						+ ' WHERE insert_batch_key IS NULL'
						+ ' AND modify_batch_key IS NULL'
						+ ' AND insert_datetime IS NOT NULL'
						+ ' AND modify_datetime IS NULL'
		
			EXEC sp_executesql @query

			SET @query = 'UPDATE ' + @vs_destination_database + '.' + @vs_destination_table
						+ ' SET modify_batch_key = ' + @vs_batch_key
						+ ' WHERE insert_batch_key IS NOT NULL'
						+ ' AND modify_batch_key IS NULL'
						+ ' AND insert_datetime IS NOT NULL'
						+ ' AND modify_datetime IS NOT NULL'
					
			EXEC sp_executesql @query
			
		END
		
		-- General Update
		
		IF @vs_destination_database = 'AW_EDW' AND SUBSTRING(@vs_destination_table,1,7) = 'mapping'
		BEGIN
			SET @query = 'UPDATE ' + @vs_destination_database + '.' + @vs_destination_table
						+ ' SET insert_etl_ci_key = ' + @vs_etl_ci_key
						+ ' WHERE insert_etl_ci_key IS NULL'
						+ ' AND modify_etl_ci_key IS NULL'
						+ ' AND insert_datetime IS NOT NULL'
						+ ' AND modify_datetime IS NULL'
		
			EXEC sp_executesql @query

			SET @query = 'UPDATE ' + @vs_destination_database + '.' + @vs_destination_table
						+ ' SET modify_etl_ci_key = ' + @vs_etl_ci_key
						+ ' WHERE insert_etl_ci_key IS NOT NULL'
						+ ' AND modify_etl_ci_key IS NULL'
						+ ' AND insert_datetime IS NOT NULL'
						+ ' AND modify_datetime IS NOT NULL'
					
			EXEC sp_executesql @query					
		END
			
    END  


