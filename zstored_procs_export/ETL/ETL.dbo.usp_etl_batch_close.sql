-- Database: ETL
-- Schema: dbo
-- Procedure: usp_etl_batch_close


CREATE PROCEDURE [dbo].[usp_etl_batch_close]
@ps_parameter VARCHAR(100) 
AS
BEGIN
	
	DECLARE @vbi_batch_key BIGINT
	DECLARE @batch_open_count INT

	SELECT @vbi_batch_key = batch_key
	FROM ETL.dbo.etl_batch
	WHERE batch_end_date IS NULL 
			AND parameter = @ps_parameter  
			  

	SET @batch_open_count = @@ROWCOUNT

	BEGIN TRY
		
		IF @batch_open_count = 1
			BEGIN
				UPDATE ETL.dbo.etl_batch
				SET batch_end_date = CURRENT_TIMESTAMP
				WHERE batch_key = @vbi_batch_key
				AND batch_end_date IS NULL
				AND parameter = @ps_parameter                
			END
		ELSE IF @batch_open_count = 0
			BEGIN
				RAISERROR ('No open batch.', -- Message text.
							16, -- Severity.
							1 -- State.
				);
			END
		ELSE
			BEGIN	
				RAISERROR ('More than one batch open.', -- Message text.
							16, -- Severity.
							1 -- State.
				);
			END
				
	END TRY
	BEGIN CATCH
		EXEC etl.dbo.insert_error_log @process_name = '[dbo].[usp_etl_batch_close]'
			, @user_message = 'Unable to close batch.'
			, @status = 0
			, @remedy = 'Contact DB-DW'
			, @called_from_catch_block = 1
	END CATCH		
END

