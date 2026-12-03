-- Database: AW_SRC
-- Schema: socotra
-- Procedure: usp_update_events_processed


CREATE PROCEDURE socotra.usp_update_events_processed (
@is_processed AS INT,
@policylocator AS VARCHAR(50)
)
AS 
BEGIN
		IF(@is_processed = 1)
		BEGIN
				UPDATE AW_SRC.socotra.eventStream
				SET is_processed = 1,
					get_price = NULL,
					processed_datetime = GETDATE()
				WHERE locatorValue = @policylocator
		END

		IF(@is_processed = 0)
		BEGIN
				UPDATE	AW_SRC.socotra.eventStream
				SET		get_price = 0
				WHERE	get_price = 1
						AND locatorValue = @policylocator;
		END
END
