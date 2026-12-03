-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_trty_premium

CREATE PROC tirs.load_trty_premium

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.trty_premium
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
SET @v_process_name = 'load_trty_premium'
SET @v_source_name = 'AW_STG.tirs.trty_premium'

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

MERGE AW_SRC.tirs.trty_premium AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.trty_premium s1 INNER JOIN 
		( SELECT prem_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.trty_premium
		 GROUP BY prem_key ) s2 
		 ON s1.prem_key = s2.prem_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.prem_key = S.prem_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.prem_key = S.prem_key , T.section_key = S.section_key , T.trty_key = S.trty_key 
, T.touch_id = S.touch_id , T.touch_dt = S.touch_dt , T.deposit_prem_amt = S.deposit_prem_amt , T.estim_prem_amt = S.estim_prem_amt , T.flat_min_prem_amt = S.flat_min_prem_amt , T.gross_prem_amt = S.gross_prem_amt , T.subject_prem_amt = S.subject_prem_amt , T.xch_rt = S.xch_rt , T.xol_rt = S.xol_rt , T.accum_prem_flg = S.accum_prem_flg , T.curr_cd = S.curr_cd , T.trty_ref_old = S.trty_ref_old , T.delete_flg = S.delete_flg 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(prem_key , section_key , trty_key 
, touch_id , touch_dt , deposit_prem_amt , estim_prem_amt , flat_min_prem_amt , gross_prem_amt , subject_prem_amt , xch_rt , xol_rt , accum_prem_flg , curr_cd , trty_ref_old , delete_flg )
	VALUES
		(S.prem_key , S.section_key , S.trty_key 
, S.touch_id , S.touch_dt , S.deposit_prem_amt , S.estim_prem_amt , S.flat_min_prem_amt , S.gross_prem_amt , S.subject_prem_amt , S.xch_rt , S.xol_rt , S.accum_prem_flg , S.curr_cd , S.trty_ref_old , S.delete_flg ) ;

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
