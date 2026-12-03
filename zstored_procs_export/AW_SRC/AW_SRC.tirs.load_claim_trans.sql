-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_claim_trans

CREATE PROC tirs.load_claim_trans

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.claim_trans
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
SET @v_process_name = 'load_claim_trans'
SET @v_source_name = 'AW_STG.tirs.claim_trans'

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

MERGE AW_SRC.tirs.claim_trans AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.claim_trans s1 INNER JOIN 
		( SELECT trans_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.claim_trans
		 GROUP BY trans_key ) s2 
		 ON s1.trans_key = s2.trans_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.trans_key = S.trans_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.acct_yr = S.acct_yr , T.ceded_trty_key = S.ceded_trty_key , T.clm_key = S.clm_key , T.clm_no_old = S.clm_no_old , T.cms_policy_no = S.cms_policy_no 
, T.create_id = S.create_id , T.lob_key = S.lob_key , T.gl_journal_type = S.gl_journal_type , T.offset_trans_no = S.offset_trans_no , T.recon_key = S.recon_key , T.settl_adj_trans_no = S.settl_adj_trans_no , T.touch_id = S.touch_id 
, T.trans_cd = S.trans_cd , T.trans_key = S.trans_key , T.bad_debt_reg_dt = S.bad_debt_reg_dt , T.cedent_as_at_dt = S.cedent_as_at_dt , T.entry_dt = S.entry_dt , T.entry_tm = S.entry_tm , T.pymt_rqst_dt = S.pymt_rqst_dt , T.reg_dt = S.reg_dt , T.stmt_create_dt = S.stmt_create_dt , T.touch_dt = S.touch_dt , T.gl_export_dt = S.gl_export_dt 
, T.brokerage = S.brokerage , T.curnt_xch_base_rt = S.curnt_xch_base_rt , T.curnt_xch_us_rt = S.curnt_xch_us_rt , T.delta_ac_rsrvs = S.delta_ac_rsrvs , T.delta_rsrvs = S.delta_rsrvs , T.indmnty_amt = S.indmnty_amt , T.xpns_amt = S.xpns_amt , T.delta_lae_rsrv_fgu = S.delta_lae_rsrv_fgu , T.delta_lae_rsrvs = S.delta_lae_rsrvs , T.delta_rsrvs_fgu = S.delta_rsrvs_fgu , T.indmnty_amt_fgu = S.indmnty_amt_fgu , T.xpns_amt_fgu = S.xpns_amt_fgu , T.lmt_xch_rt = S.lmt_xch_rt , T.reinstmt_amt = S.reinstmt_amt , T.rpt_ofc_xch_rt = S.rpt_ofc_xch_rt , T.settl_amt = S.settl_amt , T.tax_on_prem = S.tax_on_prem , T.trc_xpns = S.trc_xpns , T.assumed_ceded_flg = S.assumed_ceded_flg , T.bad_debt_flg = S.bad_debt_flg , T.curr_cd = S.curr_cd , T.invoice_no = S.invoice_no 
, T.late_pymt_txt = S.late_pymt_txt , T.lirma_seq_ref = S.lirma_seq_ref , T.gl_export_flg = S.gl_export_flg , T.pymt_type_cd = S.pymt_type_cd , T.reinstmt_due_flg = S.reinstmt_due_flg , T.rpt_ofc_cd = S.rpt_ofc_cd 
, T.rpt_ofc_curr_cd = S.rpt_ofc_curr_cd , T.settl_curr_cd = S.settl_curr_cd , T.system_source_txt = S.system_source_txt , T.trans_no = S.trans_no 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(acct_yr , ceded_trty_key , clm_key , clm_no_old , cms_policy_no 
, create_id , lob_key , gl_journal_type , offset_trans_no , recon_key , settl_adj_trans_no , touch_id 
, trans_cd , trans_key , bad_debt_reg_dt , cedent_as_at_dt , entry_dt , entry_tm , pymt_rqst_dt , reg_dt , stmt_create_dt , touch_dt , gl_export_dt 
, brokerage , curnt_xch_base_rt , curnt_xch_us_rt , delta_ac_rsrvs , delta_rsrvs , indmnty_amt , xpns_amt , delta_lae_rsrv_fgu , delta_lae_rsrvs , delta_rsrvs_fgu , indmnty_amt_fgu , xpns_amt_fgu , lmt_xch_rt , reinstmt_amt , rpt_ofc_xch_rt , settl_amt , tax_on_prem , trc_xpns , assumed_ceded_flg , bad_debt_flg , curr_cd , invoice_no 
, late_pymt_txt , lirma_seq_ref , gl_export_flg , pymt_type_cd , reinstmt_due_flg , rpt_ofc_cd 
, rpt_ofc_curr_cd , settl_curr_cd , system_source_txt , trans_no )
	VALUES
		(S.acct_yr , S.ceded_trty_key , S.clm_key , S.clm_no_old , S.cms_policy_no 
, S.create_id , S.lob_key , S.gl_journal_type , S.offset_trans_no , S.recon_key , S.settl_adj_trans_no , S.touch_id 
, S.trans_cd , S.trans_key , S.bad_debt_reg_dt , S.cedent_as_at_dt , S.entry_dt , S.entry_tm , S.pymt_rqst_dt , S.reg_dt , S.stmt_create_dt , S.touch_dt , S.gl_export_dt 
, S.brokerage , S.curnt_xch_base_rt , S.curnt_xch_us_rt , S.delta_ac_rsrvs , S.delta_rsrvs , S.indmnty_amt , S.xpns_amt , S.delta_lae_rsrv_fgu , S.delta_lae_rsrvs , S.delta_rsrvs_fgu , S.indmnty_amt_fgu , S.xpns_amt_fgu , S.lmt_xch_rt , S.reinstmt_amt , S.rpt_ofc_xch_rt , S.settl_amt , S.tax_on_prem , S.trc_xpns , S.assumed_ceded_flg , S.bad_debt_flg , S.curr_cd , S.invoice_no 
, S.late_pymt_txt , S.lirma_seq_ref , S.gl_export_flg , S.pymt_type_cd , S.reinstmt_due_flg , S.rpt_ofc_cd 
, S.rpt_ofc_curr_cd , S.settl_curr_cd , S.system_source_txt , S.trans_no ) ;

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
