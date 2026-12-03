-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_trty_ll_recap

CREATE PROC tirs.load_trty_ll_recap

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.trty_ll_recap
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
SET @v_process_name = 'load_trty_ll_recap'
SET @v_source_name = 'AW_STG.tirs.trty_ll_recap'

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

MERGE AW_SRC.tirs.trty_ll_recap AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.trty_ll_recap s1 INNER JOIN 
		( SELECT trty_key , section_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.trty_ll_recap
		 GROUP BY trty_key , section_key ) s2 
		 ON s1.trty_key = s2.trty_key AND s1.section_key = s2.section_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.trty_key = S.trty_key AND T.section_key = S.section_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.trty_key = S.trty_key , T.section_key = S.section_key , T.touch_id = S.touch_id , T.touch_dt = S.touch_dt , T.aggr_lmt_amt_100 = S.aggr_lmt_amt_100 , T.aggr_lmt_amt_trc = S.aggr_lmt_amt_trc , T.annl_aggr_lmt_100 = S.annl_aggr_lmt_100 , T.annl_aggr_lmt_trc = S.annl_aggr_lmt_trc , T.cap_lrat_amt_100 = S.cap_lrat_amt_100 , T.cap_lrat_amt_trc = S.cap_lrat_amt_trc , T.occ_lmt_amt_100 = S.occ_lmt_amt_100 
, T.occ_lmt_amt_trc = S.occ_lmt_amt_trc , T.base_curr_cd = S.base_curr_cd 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(trty_key , section_key , touch_id , touch_dt , aggr_lmt_amt_100 , aggr_lmt_amt_trc , annl_aggr_lmt_100 , annl_aggr_lmt_trc , cap_lrat_amt_100 , cap_lrat_amt_trc , occ_lmt_amt_100 
, occ_lmt_amt_trc , base_curr_cd )
	VALUES
		(S.trty_key , S.section_key , S.touch_id , S.touch_dt , S.aggr_lmt_amt_100 , S.aggr_lmt_amt_trc , S.annl_aggr_lmt_100 , S.annl_aggr_lmt_trc , S.cap_lrat_amt_100 , S.cap_lrat_amt_trc , S.occ_lmt_amt_100 
, S.occ_lmt_amt_trc , S.base_curr_cd ) ;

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
