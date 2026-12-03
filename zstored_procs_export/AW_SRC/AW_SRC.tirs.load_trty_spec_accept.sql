-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_trty_spec_accept

CREATE PROC tirs.load_trty_spec_accept

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.trty_spec_accept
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
SET @v_process_name = 'load_trty_spec_accept'
SET @v_source_name = 'AW_STG.tirs.trty_spec_accept'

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

MERGE AW_SRC.tirs.trty_spec_accept AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.trty_spec_accept s1 INNER JOIN 
		( SELECT spec_accept_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.trty_spec_accept
		 GROUP BY spec_accept_key ) s2 
		 ON s1.spec_accept_key = s2.spec_accept_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.spec_accept_key = S.spec_accept_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.spec_accept_key = S.spec_accept_key , T.trty_key = S.trty_key 
, T.touch_id = S.touch_id , T.pol_to_dt = S.pol_to_dt , T.pol_from_dt = S.pol_from_dt , T.spec_accept_dt = S.spec_accept_dt , T.touch_dt = S.touch_dt , T.pol_lmt = S.pol_lmt , T.acct_nm = S.acct_nm , T.bound_flg = S.bound_flg , T.comment_flg = S.comment_flg , T.location = S.location 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(spec_accept_key , trty_key 
, touch_id , pol_to_dt , pol_from_dt , spec_accept_dt , touch_dt , pol_lmt , acct_nm , bound_flg , comment_flg , location )
	VALUES
		(S.spec_accept_key , S.trty_key 
, S.touch_id , S.pol_to_dt , S.pol_from_dt , S.spec_accept_dt , S.touch_dt , S.pol_lmt , S.acct_nm , S.bound_flg , S.comment_flg , S.location ) ;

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
