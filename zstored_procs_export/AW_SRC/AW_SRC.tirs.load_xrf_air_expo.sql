-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_xrf_air_expo

CREATE PROC tirs.load_xrf_air_expo

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.xrf_air_expo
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
SET @v_process_name = 'load_xrf_air_expo'
SET @v_source_name = 'AW_STG.tirs.xrf_air_expo'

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

MERGE AW_SRC.tirs.xrf_air_expo AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.xrf_air_expo s1 INNER JOIN 
		( SELECT expo_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.xrf_air_expo
		 GROUP BY expo_key ) s2 
		 ON s1.expo_key = s2.expo_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.expo_key = S.expo_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.expo_key = S.expo_key , T.airline_id = S.airline_id , T.expo_no_of_mo = S.expo_no_of_mo , T.touch_id = S.touch_id , T.expo_incept_dt = S.expo_incept_dt , T.reg_dt = S.reg_dt , T.touch_dt = S.touch_dt , T.comb_lmt = S.comb_lmt , T.comb_retention = S.comb_retention , T.hull_lmt = S.hull_lmt 
, T.hull_retention = S.hull_retention , T.liab_lmt = S.liab_lmt , T.liab_retention = S.liab_retention , T.comb_curr_cd = S.comb_curr_cd , T.coverage_type = S.coverage_type , T.hull_curr_cd = S.hull_curr_cd , T.liab_curr_cd = S.liab_curr_cd 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(expo_key , airline_id , expo_no_of_mo , touch_id , expo_incept_dt , reg_dt , touch_dt , comb_lmt , comb_retention , hull_lmt 
, hull_retention , liab_lmt , liab_retention , comb_curr_cd , coverage_type , hull_curr_cd , liab_curr_cd )
	VALUES
		(S.expo_key , S.airline_id , S.expo_no_of_mo , S.touch_id , S.expo_incept_dt , S.reg_dt , S.touch_dt , S.comb_lmt , S.comb_retention , S.hull_lmt 
, S.hull_retention , S.liab_lmt , S.liab_retention , S.comb_curr_cd , S.coverage_type , S.hull_curr_cd , S.liab_curr_cd ) ;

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
