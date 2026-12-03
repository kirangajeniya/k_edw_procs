-- Database: ETL
-- Schema: dbo
-- Procedure: usp_etl_batch_get_id


CREATE PROCEDURE [dbo].[usp_etl_batch_get_id]
	@vbi_batch_key INT OUTPUT
AS
BEGIN

	DECLARE @batch_open_count BIGINT

	BEGIN TRY

		SELECT @vbi_batch_key = batch_key
		FROM ETL.dbo.etl_batch
		WHERE batch_end_date IS NULL

		SET @batch_open_count = @@ROWCOUNT

		IF @batch_open_count = 0
			BEGIN
				INSERT INTO ETL.dbo.etl_batch (batch_start_date) VALUES (CURRENT_TIMESTAMP)
				SET @vbi_batch_key = SCOPE_IDENTITY()
			END
		ELSE IF @batch_open_count != 1	
			BEGIN
				RAISERROR ('More than one batch open.', -- Message text.
							16, -- Severity.
							1 -- State.
				);
			END
		
	END TRY
	BEGIN CATCH
	
		EXEC etl.dbo.insert_error_log @process_name = '[dbo].[usp_etl_batch_get_id]'
			, @user_message = 'Unable to initialise or retrieve batch key.'
			, @status = 0
			, @remedy = 'Contact DB-DW'
			, @called_from_catch_block = 1
			
	END CATCH		
END

