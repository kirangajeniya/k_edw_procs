-- Database: ETL
-- Schema: dbo
-- Procedure: usp_etl_batch_proc


CREATE PROCEDURE [dbo].[usp_etl_batch_proc]
	@vs_source_system NVARCHAR(15)
	, @vs_process_name VARCHAR(100)
AS
BEGIN

	DECLARE @vs_execstr NVARCHAR(200)
	DECLARE @vs_destination_database VARCHAR(100)
	DECLARE @vs_source_database VARCHAR(100)
	DECLARE @vs_parameter VARCHAR(100)
	DECLARE @vb_is_parameterized BIT
	DECLARE @vbi_batch_key BIGINT

	BEGIN TRY

		SELECT  @vs_destination_database = destination_database 
			, @vs_source_database = source_database
			, @vs_parameter = parameter
			, @vb_is_parameterized = is_parameterized
		FROM    ETL.dbo.etl_controller
		WHERE 1=1
		AND is_active = 1
		AND source_system = @vs_source_system
		AND process_name = @vs_process_name

		IF @vs_destination_database IS NOT NULL 
			AND @vs_source_database IS NOT NULL
			BEGIN

				-- Open a batch
				EXEC [ETL].[dbo].[usp_etl_batch_get_id] 
				   @vbi_batch_key OUTPUT
								
				SET @vs_execstr = @vs_destination_database + '.'+@vs_process_name
				IF @vb_is_parameterized = 1
					SET @vs_execstr = @vs_execstr + ' ' + @vs_parameter
				
				SELECT @vs_execstr
				PRINT @vs_execstr
				EXEC sp_executesql @vs_execstr

				-- Close the batch
				EXEC [ETL].[dbo].[usp_etl_batch_close] 
				
			END
		ELSE 
			BEGIN 
				RAISERROR ('ETL Controller record is invalid or does not exist.', -- Message text.
							16, -- Severity.
							1 -- State.
					);
			END

	END TRY
	BEGIN CATCH
	
		EXEC etl.dbo.insert_error_log @process_name = '[dbo].[usp_etl_batch_get_id]'
			, @user_message = 'Error executing proc as batch.'
			, @status = 0
			, @remedy = 'Contact DB-DW'
			, @called_from_catch_block = 1
	
	END CATCH		
END

