-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_fac_line_slip

CREATE PROC tirs.load_fac_line_slip

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.fac_line_slip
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
SET @v_process_name = 'load_fac_line_slip'
SET @v_source_name = 'AW_STG.tirs.fac_line_slip'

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

MERGE AW_SRC.tirs.fac_line_slip AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.fac_line_slip s1 INNER JOIN 
		( SELECT slip_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.fac_line_slip
		 GROUP BY slip_key ) s2 
		 ON s1.slip_key = s2.slip_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.slip_key = S.slip_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.slip_key = S.slip_key , T.acc_with = S.acc_with , T.clr_key = S.clr_key , T.construct_key = S.construct_key , T.dec_no = S.dec_no , T.floors_key = S.floors_key 
, T.naics_key = S.naics_key , T.sec2 = S.sec2 , T.sprinkler_key = S.sprinkler_key , T.touch_id = S.touch_id , T.trty_key = S.trty_key 
, T.effective_dt = S.effective_dt , T.touch_dt = S.touch_dt , T.eml_amt = S.eml_amt , T.estim_prem_amt = S.estim_prem_amt , T.lmt_amt = S.lmt_amt , T.trc_eml_amt = S.trc_eml_amt , T.trc_pct_of_whole = S.trc_pct_of_whole , T.cover_txt = S.cover_txt , T.full_name = S.full_name 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(slip_key , acc_with , clr_key , construct_key , dec_no , floors_key 
, naics_key , sec2 , sprinkler_key , touch_id , trty_key 
, effective_dt , touch_dt , eml_amt , estim_prem_amt , lmt_amt , trc_eml_amt , trc_pct_of_whole , cover_txt , full_name )
	VALUES
		(S.slip_key , S.acc_with , S.clr_key , S.construct_key , S.dec_no , S.floors_key 
, S.naics_key , S.sec2 , S.sprinkler_key , S.touch_id , S.trty_key 
, S.effective_dt , S.touch_dt , S.eml_amt , S.estim_prem_amt , S.lmt_amt , S.trc_eml_amt , S.trc_pct_of_whole , S.cover_txt , S.full_name ) ;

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
