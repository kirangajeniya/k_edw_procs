-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_acct_doc

CREATE PROC tirs.load_acct_doc

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.acct_doc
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
SET @v_process_name = 'load_acct_doc'
SET @v_source_name = 'AW_STG.tirs.acct_doc'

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

MERGE AW_SRC.tirs.acct_doc AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.acct_doc s1 INNER JOIN 
		( SELECT doc_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.acct_doc
		 GROUP BY doc_key ) s2 
		 ON s1.doc_key = s2.doc_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.doc_key = S.doc_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.acct_from_dt = S.acct_from_dt , T.acct_to_dt = S.acct_to_dt , T.active_dt = S.active_dt , T.bad_debt_reg_dt = S.bad_debt_reg_dt , T.balance_dt = S.balance_dt , T.create_dt = S.create_dt , T.due_dt = S.due_dt , T.receive_dt = S.receive_dt , T.reg_dt = S.reg_dt , T.perm_dt = S.perm_dt , T.touch_dt = S.touch_dt , T.acct_yr = S.acct_yr , T.cash_oper_id = S.cash_oper_id , T.ceded_cert_key = S.ceded_cert_key , T.ceded_trty_key = S.ceded_trty_key , T.doc_key = S.doc_key , T.doc_no = S.doc_no , T.perm_id = S.perm_id , T.create_id = S.create_id 
, T.offset_doc_key = S.offset_doc_key , T.recon_key = S.recon_key , T.sub_acct = S.sub_acct , T.touch_id = S.touch_id 
, T.trty_key = S.trty_key , T.trty_no = S.trty_no , T.factor = S.factor 
, T.net_bal_amt = S.net_bal_amt , T.net_bal_us = S.net_bal_us , T.rpt_ofc_xch_rt = S.rpt_ofc_xch_rt , T.settl_bal = S.settl_bal , T.unpaid_amt = S.unpaid_amt , T.unpaid_amt_us = S.unpaid_amt_us , T.xch_rt = S.xch_rt , T.brkr_ref = S.brkr_ref , T.cash_appl_no = S.cash_appl_no 
, T.curr_cd = S.curr_cd , T.doc_type_cd = S.doc_type_cd , T.invoice_no = S.invoice_no , T.rpt_ofc_cd = S.rpt_ofc_cd 
, T.rpt_ofc_curr_cd = S.rpt_ofc_curr_cd , T.system_source_txt = S.system_source_txt , T.task_no = S.task_no , T.und_yr = S.und_yr , T.assumed_ceded_flg = S.assumed_ceded_flg , T.bad_debt_flg = S.bad_debt_flg , T.lirma_rec_flg = S.lirma_rec_flg , T.settl_curr_cd = S.settl_curr_cd , T.status_flg = S.status_flg , T.trty_or_fac_flg = S.trty_or_fac_flg , T.trty_ref_old = S.trty_ref_old , T.auto_booked_flg = S.auto_booked_flg 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(acct_from_dt , acct_to_dt , active_dt , bad_debt_reg_dt , balance_dt , create_dt , due_dt , receive_dt , reg_dt , perm_dt , touch_dt , acct_yr , cash_oper_id , ceded_cert_key , ceded_trty_key , doc_key , doc_no , perm_id , create_id 
, offset_doc_key , recon_key , sub_acct , touch_id 
, trty_key , trty_no , factor 
, net_bal_amt , net_bal_us , rpt_ofc_xch_rt , settl_bal , unpaid_amt , unpaid_amt_us , xch_rt , brkr_ref , cash_appl_no 
, curr_cd , doc_type_cd , invoice_no , rpt_ofc_cd 
, rpt_ofc_curr_cd , system_source_txt , task_no , und_yr , assumed_ceded_flg , bad_debt_flg , lirma_rec_flg , settl_curr_cd , status_flg , trty_or_fac_flg , trty_ref_old , auto_booked_flg )
	VALUES
		(S.acct_from_dt , S.acct_to_dt , S.active_dt , S.bad_debt_reg_dt , S.balance_dt , S.create_dt , S.due_dt , S.receive_dt , S.reg_dt , S.perm_dt , S.touch_dt , S.acct_yr , S.cash_oper_id , S.ceded_cert_key , S.ceded_trty_key , S.doc_key , S.doc_no , S.perm_id , S.create_id 
, S.offset_doc_key , S.recon_key , S.sub_acct , S.touch_id 
, S.trty_key , S.trty_no , S.factor 
, S.net_bal_amt , S.net_bal_us , S.rpt_ofc_xch_rt , S.settl_bal , S.unpaid_amt , S.unpaid_amt_us , S.xch_rt , S.brkr_ref , S.cash_appl_no 
, S.curr_cd , S.doc_type_cd , S.invoice_no , S.rpt_ofc_cd 
, S.rpt_ofc_curr_cd , S.system_source_txt , S.task_no , S.und_yr , S.assumed_ceded_flg , S.bad_debt_flg , S.lirma_rec_flg , S.settl_curr_cd , S.status_flg , S.trty_or_fac_flg , S.trty_ref_old , S.auto_booked_flg ) ;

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
