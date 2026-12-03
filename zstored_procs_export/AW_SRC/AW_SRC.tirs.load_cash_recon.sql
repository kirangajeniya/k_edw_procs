-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_cash_recon

CREATE PROC tirs.load_cash_recon

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.cash_recon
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
SET @v_process_name = 'load_cash_recon'
SET @v_source_name = 'AW_STG.tirs.cash_recon'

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

MERGE AW_SRC.tirs.cash_recon AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.cash_recon s1 INNER JOIN 
		( SELECT recon_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.cash_recon
		 GROUP BY recon_key ) s2 
		 ON s1.recon_key = s2.recon_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.recon_key = S.recon_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.recon_key = S.recon_key , T.brkr_key = S.brkr_key , T.cash_curr_key = S.cash_curr_key , T.cash_rd_key = S.cash_rd_key , T.ceding_co_br_key = S.ceding_co_br_key 
, T.ceding_co_key = S.ceding_co_key , T.old_recon_no = S.old_recon_no , T.create_id = S.create_id , T.partner_key = S.partner_key , T.policy_key = S.policy_key , T.remark_no = S.remark_no 
, T.trty_no = S.trty_no , T.touch_id = S.touch_id , T.applied_period = S.applied_period , T.bad_debt_reg_dt = S.bad_debt_reg_dt , T.create_dt = S.create_dt , T.touch_dt = S.touch_dt , T.partner_period = S.partner_period , T.applied_amt = S.applied_amt , T.applied_amt_gross = S.applied_amt_gross , T.tot_recons = S.tot_recons , T.writeoff_amt = S.writeoff_amt , T.auto_match_flg = S.auto_match_flg , T.invoice_no = S.invoice_no , T.lirma_ref_no = S.lirma_ref_no , T.recon_type_cd = S.recon_type_cd , T.trty_ref_old = S.trty_ref_old , T.und_yr = S.und_yr , T.old_partner_key = S.old_partner_key 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(recon_key , brkr_key , cash_curr_key , cash_rd_key , ceding_co_br_key 
, ceding_co_key , old_recon_no , create_id , partner_key , policy_key , remark_no 
, trty_no , touch_id , applied_period , bad_debt_reg_dt , create_dt , touch_dt , partner_period , applied_amt , applied_amt_gross , tot_recons , writeoff_amt , auto_match_flg , invoice_no , lirma_ref_no , recon_type_cd , trty_ref_old , und_yr , old_partner_key )
	VALUES
		(S.recon_key , S.brkr_key , S.cash_curr_key , S.cash_rd_key , S.ceding_co_br_key 
, S.ceding_co_key , S.old_recon_no , S.create_id , S.partner_key , S.policy_key , S.remark_no 
, S.trty_no , S.touch_id , S.applied_period , S.bad_debt_reg_dt , S.create_dt , S.touch_dt , S.partner_period , S.applied_amt , S.applied_amt_gross , S.tot_recons , S.writeoff_amt , S.auto_match_flg , S.invoice_no , S.lirma_ref_no , S.recon_type_cd , S.trty_ref_old , S.und_yr , S.old_partner_key ) ;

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
