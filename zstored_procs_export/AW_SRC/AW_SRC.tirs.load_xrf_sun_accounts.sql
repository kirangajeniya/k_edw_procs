-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_xrf_sun_accounts

CREATE PROC tirs.load_xrf_sun_accounts

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.xrf_sun_accounts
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
SET @v_process_name = 'load_xrf_sun_accounts'
SET @v_source_name = 'AW_STG.tirs.xrf_sun_accounts'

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

MERGE AW_SRC.tirs.xrf_sun_accounts AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.xrf_sun_accounts s1 INNER JOIN 
		( SELECT sun_accounts_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.xrf_sun_accounts
		 GROUP BY sun_accounts_key ) s2 
		 ON s1.sun_accounts_key = s2.sun_accounts_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.sun_accounts_key = S.sun_accounts_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.sun_accounts_key = S.sun_accounts_key , T.brokerage_f = S.brokerage_f , T.comm_f = S.comm_f 
, T.cash_loss_adv_am_f = S.cash_loss_adv_am_f , T.cash_loss_refund_f = S.cash_loss_refund_f , T.def_prem_rel_f = S.def_prem_rel_f , T.touch_id = S.touch_id , T.sldg_comm_amt_f = S.sldg_comm_amt_f , T.tax_nonrefund_f = S.tax_nonrefund_f , T.tax_on_prem_f = S.tax_on_prem_f 
, T.tax_refund_f = S.tax_refund_f , T.xch_diff_f = S.xch_diff_f , T.xpns_amt_f = S.xpns_amt_f , T.port_loss_out_amt_f = S.port_loss_out_amt_f , T.port_prem_in_amt_f = S.port_prem_in_amt_f , T.port_prem_out_amt_f = S.port_prem_out_amt_f , T.prem_wr_f = S.prem_wr_f , T.prov_comm_amt_f = S.prov_comm_amt_f , T.return_prem_f = S.return_prem_f , T.loss_refund_f = S.loss_refund_f , T.no_clm_rebate_f = S.no_clm_rebate_f , T.other_return_pre_f = S.other_return_pre_f , T.overrider_comm_a_f = S.overrider_comm_a_f , T.pft_comm_pd_f = S.pft_comm_pd_f 
, T.port_loss_in_amt_f = S.port_loss_in_amt_f , T.funds_wth_prem_f = S.funds_wth_prem_f 
, T.gross_prem_f = S.gross_prem_f , T.int_funds_gross_f = S.int_funds_gross_f , T.int_funds_wth_f = S.int_funds_wth_f , T.lae_f = S.lae_f , T.loss_pd_f = S.loss_pd_f , T.def_prem_wth_f = S.def_prem_wth_f , T.deferred_comm_amt_f = S.deferred_comm_amt_f , T.fire_prevent_fun_f = S.fire_prevent_fun_f , T.funds_rel_loss_f = S.funds_rel_loss_f , T.funds_rel_prem_f = S.funds_rel_prem_f , T.funds_wth_loss_f = S.funds_wth_loss_f , T.touch_dt = S.touch_dt , T.account_desc = S.account_desc , T.account_number = S.account_number , T.aig_flg = S.aig_flg , T.assumed_ceded_flg = S.assumed_ceded_flg , T.credit_debit_flg = S.credit_debit_flg , T.rpt_ofc_cd = S.rpt_ofc_cd , T.trty_or_fac_flg = S.trty_or_fac_flg 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(sun_accounts_key , brokerage_f , comm_f 
, cash_loss_adv_am_f , cash_loss_refund_f , def_prem_rel_f , touch_id , sldg_comm_amt_f , tax_nonrefund_f , tax_on_prem_f 
, tax_refund_f , xch_diff_f , xpns_amt_f , port_loss_out_amt_f , port_prem_in_amt_f , port_prem_out_amt_f , prem_wr_f , prov_comm_amt_f , return_prem_f , loss_refund_f , no_clm_rebate_f , other_return_pre_f , overrider_comm_a_f , pft_comm_pd_f 
, port_loss_in_amt_f , funds_wth_prem_f 
, gross_prem_f , int_funds_gross_f , int_funds_wth_f , lae_f , loss_pd_f , def_prem_wth_f , deferred_comm_amt_f , fire_prevent_fun_f , funds_rel_loss_f , funds_rel_prem_f , funds_wth_loss_f , touch_dt , account_desc , account_number , aig_flg , assumed_ceded_flg , credit_debit_flg , rpt_ofc_cd , trty_or_fac_flg )
	VALUES
		(S.sun_accounts_key , S.brokerage_f , S.comm_f 
, S.cash_loss_adv_am_f , S.cash_loss_refund_f , S.def_prem_rel_f , S.touch_id , S.sldg_comm_amt_f , S.tax_nonrefund_f , S.tax_on_prem_f 
, S.tax_refund_f , S.xch_diff_f , S.xpns_amt_f , S.port_loss_out_amt_f , S.port_prem_in_amt_f , S.port_prem_out_amt_f , S.prem_wr_f , S.prov_comm_amt_f , S.return_prem_f , S.loss_refund_f , S.no_clm_rebate_f , S.other_return_pre_f , S.overrider_comm_a_f , S.pft_comm_pd_f 
, S.port_loss_in_amt_f , S.funds_wth_prem_f 
, S.gross_prem_f , S.int_funds_gross_f , S.int_funds_wth_f , S.lae_f , S.loss_pd_f , S.def_prem_wth_f , S.deferred_comm_amt_f , S.fire_prevent_fun_f , S.funds_rel_loss_f , S.funds_rel_prem_f , S.funds_wth_loss_f , S.touch_dt , S.account_desc , S.account_number , S.aig_flg , S.assumed_ceded_flg , S.credit_debit_flg , S.rpt_ofc_cd , S.trty_or_fac_flg ) ;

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
