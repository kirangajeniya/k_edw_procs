-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_fac_endorsements

CREATE PROC tirs.load_fac_endorsements

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.fac_endorsements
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
SET @v_process_name = 'load_fac_endorsements'
SET @v_source_name = 'AW_STG.tirs.fac_endorsements'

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

MERGE AW_SRC.tirs.fac_endorsements AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.fac_endorsements s1 INNER JOIN 
		( SELECT endt_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.fac_endorsements
		 GROUP BY endt_key ) s2 
		 ON s1.endt_key = s2.endt_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.endt_key = S.endt_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.endt_key = S.endt_key , T.status_cd = S.status_cd , T.touch_id = S.touch_id , T.trty_key = S.trty_key , T.due_dt = S.due_dt , T.effective_dt = S.effective_dt , T.expiration_dt = S.expiration_dt , T.touch_dt = S.touch_dt , T.prem_amt = S.prem_amt 
, T.book_flg = S.book_flg , T.ceding_co_endt_no = S.ceding_co_endt_no , T.curr_cd = S.curr_cd , T.endt_no = S.endt_no , T.internal_flg = S.internal_flg , T.prem_flg = S.prem_flg 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(endt_key , status_cd , touch_id , trty_key , due_dt , effective_dt , expiration_dt , touch_dt , prem_amt 
, book_flg , ceding_co_endt_no , curr_cd , endt_no , internal_flg , prem_flg )
	VALUES
		(S.endt_key , S.status_cd , S.touch_id , S.trty_key , S.due_dt , S.effective_dt , S.expiration_dt , S.touch_dt , S.prem_amt 
, S.book_flg , S.ceding_co_endt_no , S.curr_cd , S.endt_no , S.internal_flg , S.prem_flg ) ;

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
