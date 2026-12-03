-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_acct_byline

CREATE PROC tirs.load_acct_byline

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.acct_byline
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
SET @v_process_name = 'load_acct_byline'
SET @v_source_name = 'AW_STG.tirs.acct_byline'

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

MERGE AW_SRC.tirs.acct_byline AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.acct_byline s1 INNER JOIN 
		( SELECT byline_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.acct_byline
		 GROUP BY byline_key ) s2 
		 ON s1.byline_key = s2.byline_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.byline_key = S.byline_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.byline_key = S.byline_key , T.doc_key = S.doc_key 
, T.doc_no = S.doc_no , T.pr_cls_cd = S.pr_cls_cd , T.puc_cd = S.puc_cd , T.set_cashloss_h_key = S.set_cashloss_h_key 
, T.set_fundprem_r_key = S.set_fundprem_r_key , T.touch_id = S.touch_id , T.set_cashloss_r_key = S.set_cashloss_r_key , T.set_defprem_h_key = S.set_defprem_h_key , T.set_defprem_r_key = S.set_defprem_r_key , T.set_fundloss_h_key = S.set_fundloss_h_key , T.set_fundloss_r_key = S.set_fundloss_r_key , T.set_fundprem_h_key = S.set_fundprem_h_key , T.touch_dt = S.touch_dt , T.brokerage = S.brokerage , T.cash_loss_adv_amt = S.cash_loss_adv_amt , T.cash_loss_refund = S.cash_loss_refund , T.comm = S.comm , T.dac_assets = S.dac_assets , T.def_prem_rel = S.def_prem_rel , T.zur_ibnr = S.zur_ibnr , T.zur_cont_fund = S.zur_cont_fund , T.math_reserve = S.math_reserve , T.annuities_reserve = S.annuities_reserve , T.zur_iocr = S.zur_iocr , T.int_funds_gross = S.int_funds_gross , T.tax_on_prem = S.tax_on_prem , T.tax_refund = S.tax_refund , T.unearned_prem = S.unearned_prem , T.xch_diff = S.xch_diff , T.xpns_amt = S.xpns_amt , T.prov_comm_amt = S.prov_comm_amt , T.return_prem = S.return_prem , T.rpt_ibnr = S.rpt_ibnr , T.rpt_lae = S.rpt_lae , T.sldg_comm_amt = S.sldg_comm_amt , T.tax_nonrefund = S.tax_nonrefund 
, T.pft_comm_pd = S.pft_comm_pd , T.port_loss_in_amt = S.port_loss_in_amt , T.port_loss_out_amt = S.port_loss_out_amt 
, T.port_prem_in_amt = S.port_prem_in_amt , T.port_prem_out_amt = S.port_prem_out_amt , T.prem_wr = S.prem_wr , T.no_clm_rebate = S.no_clm_rebate , T.no_clm_rebate_rsrv = S.no_clm_rebate_rsrv , T.os_lae = S.os_lae , T.os_losses = S.os_losses , T.overrider_comm_amt = S.overrider_comm_amt , T.other_return_prem = S.other_return_prem , T.funds_wth_prem = S.funds_wth_prem , T.gross_prem = S.gross_prem , T.int_funds_wth = S.int_funds_wth , T.lae = S.lae , T.loss_pd = S.loss_pd 
, T.loss_refund = S.loss_refund , T.def_prem_wth = S.def_prem_wth , T.deferred_comm_amt = S.deferred_comm_amt , T.fire_prevent_fund = S.fire_prevent_fund , T.funds_rel_loss = S.funds_rel_loss , T.funds_rel_prem = S.funds_rel_prem , T.funds_wth_loss = S.funds_wth_loss , T.system_source_txt = S.system_source_txt , T.trty_ref_old = S.trty_ref_old , T.trty_or_fac_flg = S.trty_or_fac_flg 

WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(byline_key , doc_key 
, doc_no , pr_cls_cd , puc_cd , set_cashloss_h_key 
, set_fundprem_r_key , touch_id , set_cashloss_r_key , set_defprem_h_key , set_defprem_r_key , set_fundloss_h_key , set_fundloss_r_key , set_fundprem_h_key , touch_dt , brokerage , cash_loss_adv_amt , cash_loss_refund , comm , dac_assets , def_prem_rel , zur_ibnr , zur_cont_fund , math_reserve , annuities_reserve , zur_iocr , int_funds_gross , tax_on_prem , tax_refund , unearned_prem , xch_diff , xpns_amt , prov_comm_amt , return_prem , rpt_ibnr , rpt_lae , sldg_comm_amt , tax_nonrefund 
, pft_comm_pd , port_loss_in_amt , port_loss_out_amt 
, port_prem_in_amt , port_prem_out_amt , prem_wr , no_clm_rebate , no_clm_rebate_rsrv , os_lae , os_losses , overrider_comm_amt , other_return_prem , funds_wth_prem , gross_prem , int_funds_wth , lae , loss_pd 
, loss_refund , def_prem_wth , deferred_comm_amt , fire_prevent_fund , funds_rel_loss , funds_rel_prem , funds_wth_loss , system_source_txt , trty_ref_old , trty_or_fac_flg 
)
	VALUES
		(S.byline_key , S.doc_key 
, S.doc_no , S.pr_cls_cd , S.puc_cd , S.set_cashloss_h_key 
, S.set_fundprem_r_key , S.touch_id , S.set_cashloss_r_key , S.set_defprem_h_key , S.set_defprem_r_key , S.set_fundloss_h_key , S.set_fundloss_r_key , S.set_fundprem_h_key , S.touch_dt , S.brokerage , S.cash_loss_adv_amt , S.cash_loss_refund , S.comm , S.dac_assets , S.def_prem_rel , S.zur_ibnr , S.zur_cont_fund , S.math_reserve , S.annuities_reserve , S.zur_iocr , S.int_funds_gross , S.tax_on_prem , S.tax_refund , S.unearned_prem , S.xch_diff , S.xpns_amt , S.prov_comm_amt , S.return_prem , S.rpt_ibnr , S.rpt_lae , S.sldg_comm_amt , S.tax_nonrefund 
, S.pft_comm_pd , S.port_loss_in_amt , S.port_loss_out_amt 
, S.port_prem_in_amt , S.port_prem_out_amt , S.prem_wr , S.no_clm_rebate , S.no_clm_rebate_rsrv , S.os_lae , S.os_losses , S.overrider_comm_amt , S.other_return_prem , S.funds_wth_prem , S.gross_prem , S.int_funds_wth , S.lae , S.loss_pd 
, S.loss_refund , S.def_prem_wth , S.deferred_comm_amt , S.fire_prevent_fund , S.funds_rel_loss , S.funds_rel_prem , S.funds_wth_loss , S.system_source_txt , S.trty_ref_old , S.trty_or_fac_flg 
) ;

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
