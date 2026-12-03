-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_cash_rd

CREATE PROC tirs.load_cash_rd

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.cash_rd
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
SET @v_process_name = 'load_cash_rd'
SET @v_source_name = 'AW_STG.tirs.cash_rd'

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

MERGE AW_SRC.tirs.cash_rd AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.cash_rd s1 INNER JOIN 
		( SELECT cash_rd_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.cash_rd
		 GROUP BY cash_rd_key ) s2 
		 ON s1.cash_rd_key = s2.cash_rd_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.cash_rd_key = S.cash_rd_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.cash_rd_key = S.cash_rd_key , T.bill_co_br_key = S.bill_co_br_key , T.bill_co_key = S.bill_co_key , T.create_id = S.create_id , T.designation_key = S.designation_key , T.touch_id = S.touch_id , T.create_dt = S.create_dt , T.journal_dt = S.journal_dt , T.reg_dt = S.reg_dt , T.touch_dt = S.touch_dt 
, T.assumed_ceded_flg = S.assumed_ceded_flg , T.old_rd_no = S.old_rd_no , T.pymt_dept_flg = S.pymt_dept_flg 
, T.pymt_no = S.pymt_no , T.pymt_type_cd = S.pymt_type_cd , T.rd_flg = S.rd_flg , T.receipt_ref = S.receipt_ref , T.rpt_ofc_cd = S.rpt_ofc_cd , T.settl_amt = S.settl_amt , T.settl_curr_cd = S.settl_curr_cd , T.trty_or_fac_flg = S.trty_or_fac_flg 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(cash_rd_key , bill_co_br_key , bill_co_key , create_id , designation_key , touch_id , create_dt , journal_dt , reg_dt , touch_dt 
, assumed_ceded_flg , old_rd_no , pymt_dept_flg 
, pymt_no , pymt_type_cd , rd_flg , receipt_ref , rpt_ofc_cd , settl_amt , settl_curr_cd , trty_or_fac_flg )
	VALUES
		(S.cash_rd_key , S.bill_co_br_key , S.bill_co_key , S.create_id , S.designation_key , S.touch_id , S.create_dt , S.journal_dt , S.reg_dt , S.touch_dt 
, S.assumed_ceded_flg , S.old_rd_no , S.pymt_dept_flg 
, S.pymt_no , S.pymt_type_cd , S.rd_flg , S.receipt_ref , S.rpt_ofc_cd , S.settl_amt , S.settl_curr_cd , S.trty_or_fac_flg ) ;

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
