-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_trty_ceded_factor

CREATE PROC tirs.load_trty_ceded_factor

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.trty_ceded_factor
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
SET @v_process_name = 'load_trty_ceded_factor'
SET @v_source_name = 'AW_STG.tirs.trty_ceded_factor'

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

MERGE AW_SRC.tirs.trty_ceded_factor AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.trty_ceded_factor s1 INNER JOIN 
		( SELECT ceded_factor_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.trty_ceded_factor
		 GROUP BY ceded_factor_key ) s2 
		 ON s1.ceded_factor_key = s2.ceded_factor_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.ceded_factor_key = S.ceded_factor_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.ceded_factor_key = S.ceded_factor_key , T.annuities_reserv_f = S.annuities_reserv_f , T.brokerage_f = S.brokerage_f , T.comm_f = S.comm_f , T.cash_loss_adv_am_f = S.cash_loss_adv_am_f , T.cash_loss_refund_f = S.cash_loss_refund_f , T.zur_cont_fund_f = S.zur_cont_fund_f , T.zur_iocr_f = S.zur_iocr_f , T.touch_id = S.touch_id , T.trty_key = S.trty_key , T.unearned_prem_f = S.unearned_prem_f , T.xch_diff_f = S.xch_diff_f , T.xpns_amt_f = S.xpns_amt_f , T.zur_ibnr_f = S.zur_ibnr_f 
, T.rpt_ibnr_f = S.rpt_ibnr_f , T.rpt_lae_f = S.rpt_lae_f , T.sldg_comm_amt_f = S.sldg_comm_amt_f 
, T.tax_nonrefund_f = S.tax_nonrefund_f , T.tax_on_prem_f = S.tax_on_prem_f , T.tax_refund_f = S.tax_refund_f , T.port_loss_out_am_f = S.port_loss_out_am_f , T.port_prem_in_amt_f = S.port_prem_in_amt_f , T.port_prem_out_am_f = S.port_prem_out_am_f , T.prem_wr_f = S.prem_wr_f , T.prov_comm_amt_f = S.prov_comm_amt_f , T.return_prem_f = S.return_prem_f , T.os_lae_f = S.os_lae_f , T.os_losses_f = S.os_losses_f , T.other_return_pre_f = S.other_return_pre_f , T.overrider_comm_a_f = S.overrider_comm_a_f , T.pft_comm_pd_f = S.pft_comm_pd_f 
, T.port_loss_in_amt_f = S.port_loss_in_amt_f , T.lae_f = S.lae_f 
, T.loss_pd_f = S.loss_pd_f , T.loss_refund_f = S.loss_refund_f , T.math_reserve_f = S.math_reserve_f , T.no_clm_rebate_f = S.no_clm_rebate_f , T.no_clm_rebate_rs_f = S.no_clm_rebate_rs_f , T.funds_rel_prem_f = S.funds_rel_prem_f , T.funds_wth_loss_f = S.funds_wth_loss_f , T.funds_wth_prem_f = S.funds_wth_prem_f , T.gross_prem_f = S.gross_prem_f , T.int_funds_gross_f = S.int_funds_gross_f , T.int_funds_wth_f = S.int_funds_wth_f , T.dac_assets_f = S.dac_assets_f , T.def_prem_rel_f = S.def_prem_rel_f , T.def_prem_wth_f = S.def_prem_wth_f 
, T.deferred_comm_am_f = S.deferred_comm_am_f , T.fire_prevent_fun_f = S.fire_prevent_fun_f , T.funds_rel_loss_f = S.funds_rel_loss_f , T.touch_dt = S.touch_dt , T.ceded_acct_curr = S.ceded_acct_curr 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(ceded_factor_key , annuities_reserv_f , brokerage_f , comm_f , cash_loss_adv_am_f , cash_loss_refund_f , zur_cont_fund_f , zur_iocr_f , touch_id , trty_key , unearned_prem_f , xch_diff_f , xpns_amt_f , zur_ibnr_f 
, rpt_ibnr_f , rpt_lae_f , sldg_comm_amt_f 
, tax_nonrefund_f , tax_on_prem_f , tax_refund_f , port_loss_out_am_f , port_prem_in_amt_f , port_prem_out_am_f , prem_wr_f , prov_comm_amt_f , return_prem_f , os_lae_f , os_losses_f , other_return_pre_f , overrider_comm_a_f , pft_comm_pd_f 
, port_loss_in_amt_f , lae_f 
, loss_pd_f , loss_refund_f , math_reserve_f , no_clm_rebate_f , no_clm_rebate_rs_f , funds_rel_prem_f , funds_wth_loss_f , funds_wth_prem_f , gross_prem_f , int_funds_gross_f , int_funds_wth_f , dac_assets_f , def_prem_rel_f , def_prem_wth_f 
, deferred_comm_am_f , fire_prevent_fun_f , funds_rel_loss_f , touch_dt , ceded_acct_curr )
	VALUES
		(S.ceded_factor_key , S.annuities_reserv_f , S.brokerage_f , S.comm_f , S.cash_loss_adv_am_f , S.cash_loss_refund_f , S.zur_cont_fund_f , S.zur_iocr_f , S.touch_id , S.trty_key , S.unearned_prem_f , S.xch_diff_f , S.xpns_amt_f , S.zur_ibnr_f 
, S.rpt_ibnr_f , S.rpt_lae_f , S.sldg_comm_amt_f 
, S.tax_nonrefund_f , S.tax_on_prem_f , S.tax_refund_f , S.port_loss_out_am_f , S.port_prem_in_amt_f , S.port_prem_out_am_f , S.prem_wr_f , S.prov_comm_amt_f , S.return_prem_f , S.os_lae_f , S.os_losses_f , S.other_return_pre_f , S.overrider_comm_a_f , S.pft_comm_pd_f 
, S.port_loss_in_amt_f , S.lae_f 
, S.loss_pd_f , S.loss_refund_f , S.math_reserve_f , S.no_clm_rebate_f , S.no_clm_rebate_rs_f , S.funds_rel_prem_f , S.funds_wth_loss_f , S.funds_wth_prem_f , S.gross_prem_f , S.int_funds_gross_f , S.int_funds_wth_f , S.dac_assets_f , S.def_prem_rel_f , S.def_prem_wth_f 
, S.deferred_comm_am_f , S.fire_prevent_fun_f , S.funds_rel_loss_f , S.touch_dt , S.ceded_acct_curr ) ;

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
