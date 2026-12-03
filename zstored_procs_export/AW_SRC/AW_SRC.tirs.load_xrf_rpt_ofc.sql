-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_xrf_rpt_ofc

CREATE PROC tirs.load_xrf_rpt_ofc

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.xrf_rpt_ofc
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
SET @v_process_name = 'load_xrf_rpt_ofc'
SET @v_source_name = 'AW_STG.tirs.xrf_rpt_ofc'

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

MERGE AW_SRC.tirs.xrf_rpt_ofc AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.xrf_rpt_ofc s1 INNER JOIN 
		( SELECT rpt_ofc_cd  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.xrf_rpt_ofc
		 GROUP BY rpt_ofc_cd ) s2 
		 ON s1.rpt_ofc_cd = s2.rpt_ofc_cd AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.rpt_ofc_cd = S.rpt_ofc_cd)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.touch_id = S.touch_id , T.touch_dt = S.touch_dt , T.rpt_ofc_cd = S.rpt_ofc_cd , T.rpt_ofc_group = S.rpt_ofc_group , T.rpt_ofc_nm = S.rpt_ofc_nm , T.rpt_ofc_sched_flg = S.rpt_ofc_sched_flg , T.rpt_ofc_curr_cd = S.rpt_ofc_curr_cd , T.status_flg = S.status_flg , T.rpt_ofc_phone_no = S.rpt_ofc_phone_no , T.rpt_ofc_fax_no = S.rpt_ofc_fax_no , T.co_full_nm = S.co_full_nm , T.co_short_nm = S.co_short_nm , T.logo_filename = S.logo_filename , T.auto_book_flg = S.auto_book_flg 
, T.trty_or_fac_flg = S.trty_or_fac_flg , T.rpt_ofc_addr = S.rpt_ofc_addr 
, T.rpt_ofc_city = S.rpt_ofc_city , T.rpt_ofc_state = S.rpt_ofc_state , T.rpt_ofc_zip = S.rpt_ofc_zip , T.rpt_ofc_country = S.rpt_ofc_country 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(touch_id , touch_dt , rpt_ofc_cd , rpt_ofc_group , rpt_ofc_nm , rpt_ofc_sched_flg , rpt_ofc_curr_cd , status_flg , rpt_ofc_phone_no , rpt_ofc_fax_no , co_full_nm , co_short_nm , logo_filename , auto_book_flg 
, trty_or_fac_flg , rpt_ofc_addr 
, rpt_ofc_city , rpt_ofc_state , rpt_ofc_zip , rpt_ofc_country )
	VALUES
		(S.touch_id , S.touch_dt , S.rpt_ofc_cd , S.rpt_ofc_group , S.rpt_ofc_nm , S.rpt_ofc_sched_flg , S.rpt_ofc_curr_cd , S.status_flg , S.rpt_ofc_phone_no , S.rpt_ofc_fax_no , S.co_full_nm , S.co_short_nm , S.logo_filename , S.auto_book_flg 
, S.trty_or_fac_flg , S.rpt_ofc_addr 
, S.rpt_ofc_city , S.rpt_ofc_state , S.rpt_ofc_zip , S.rpt_ofc_country ) ;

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
