-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_trty_life_group

CREATE PROC tirs.load_trty_life_group

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.trty_life_group
*/

AS

SET NOCOUNT ON
SET XACT_ABORT ON

DECLARE @v_process_name VARCHAR(100) ,
@v_source_name VARCHAR(75) ,
@v_last_processed_event_id BIGINT ,
@v_max_event_id BIGINT ,
@v_checkpoint BIGINT ,
@v_process_start_datetime DATETIME ,
@v_process_end_datetime DATETIME ,
@v_rows_processed BIGINT ,
@v_data_datetime DATETIME ,
@v_user_message VARCHAR(8000) ,
@v_error INT ,
@v_error_severity INT ,
@v_error_state INT 

SET @v_error = 0
SET @v_process_name = 'load_trty_life_group'
SET @v_source_name = 'AW_STG.tirs.trty_life_group'

SET @v_rows_processed = 0
SET @v_process_start_datetime = CURRENT_TIMESTAMP

SELECT  @v_max_event_id = max_processed_event_id
FROM    etl.dbo.etl_controller
WHERE   process_name = @v_process_name

SELECT  @v_data_datetime = data_datetime
FROM    etl.dbo.etl_controller
WHERE   destination_table = @v_source_name

BEGIN TRY
BEGIN TRANSACTION

MERGE AW_SRC.tirs.trty_life_group AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.trty_life_group s1 INNER JOIN 
		( SELECT trty_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.trty_life_group
		 GROUP BY trty_key ) s2 
		 ON s1.trty_key = s2.trty_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.trty_key = S.trty_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.trty_key = S.trty_key , T.average_age = S.average_age , T.no_of_lives = S.no_of_lives , T.touch_id = S.touch_id , T.touch_dt = S.touch_dt , T.avg_sum_assured = S.avg_sum_assured , T.free_cover_limit = S.free_cover_limit , T.full_uw_limit = S.full_uw_limit , T.gross_rate_per_mil = S.gross_rate_per_mil , T.limited_uw_limit = S.limited_uw_limit , T.net_rate_per_mil = S.net_rate_per_mil , T.occupational_class = S.occupational_class 
, T.rating_cd = S.rating_cd 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(trty_key , average_age , no_of_lives , touch_id , touch_dt , avg_sum_assured , free_cover_limit , full_uw_limit , gross_rate_per_mil , limited_uw_limit , net_rate_per_mil , occupational_class 
, rating_cd )
	VALUES
		(S.trty_key , S.average_age , S.no_of_lives , S.touch_id , S.touch_dt , S.avg_sum_assured , S.free_cover_limit , S.full_uw_limit , S.gross_rate_per_mil , S.limited_uw_limit , S.net_rate_per_mil , S.occupational_class 
, S.rating_cd ) ;

/*Collect values for the etl_contoller:*/
SET @v_rows_processed = ROWCOUNT_BIG()
SET @v_last_processed_event_id = ISNULL(SCOPE_IDENTITY(),@v_last_processed_event_id )

SET @v_process_end_datetime = CURRENT_TIMESTAMP

SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
	@v_max_event_id)


/*Update etl_controller:*/
EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
	@pn_rows_processed = @v_rows_processed,
	@pdt_data_datetime = @v_data_datetime,
	@pdt_process_start_datetime = @v_process_start_datetime,
	@pdt_process_end_datetime = @v_process_end_datetime,
	@pn_error_number = @v_error, @ps_comment = NULL,
	@pn_max_processed_event_id = @v_max_event_id	

	COMMIT TRANSACTION
END TRY
BEGIN CATCH
	IF @@TRANCOUNT > 0
	ROLLBACK TRANSACTION ;

/*Update etl_controller:*/
	SET @v_process_end_datetime = CURRENT_TIMESTAMP
	SET @v_error = ERROR_NUMBER()
	SET @v_error_severity = ERROR_SEVERITY() ;
	SET @v_error_state = ERROR_STATE() ;

SET @v_user_message = 'Error: Loading '  + @v_process_name
	+ ' data between event range '
	+ ISNULL(CAST(@v_data_datetime AS VARCHAR), 'NULL') + ' and '
	+ ISNULL(CAST(@v_process_end_datetime AS VARCHAR), 'NULL') + ' .'

EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
	@pn_rows_processed = @v_rows_processed,
	@pdt_process_start_datetime = @v_process_start_datetime,
	@pdt_data_datetime = @v_data_datetime,
	@pdt_process_end_datetime = @v_process_end_datetime,
	@pn_error_number = @v_error, @ps_comment = @v_user_message,
	@pn_max_processed_event_id = @v_max_event_id

/*Log error in error_log table */
	EXEC etl.dbo.insert_error_log @v_process_name = @v_process_name,
		@user_message = @v_user_message, @status = 0,
		@remedy = 'Contact DB-DW'

/*Raise error to SQL Agent*/
	SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
	RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

END CATCH
