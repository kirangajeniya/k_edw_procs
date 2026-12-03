-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_trty_section

CREATE PROC tirs.load_trty_section

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.trty_section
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
SET @v_process_name = 'load_trty_section'
SET @v_source_name = 'AW_STG.tirs.trty_section'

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

MERGE AW_SRC.tirs.trty_section AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.trty_section s1 INNER JOIN 
		( SELECT section_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.trty_section
		 GROUP BY section_key ) s2 
		 ON s1.section_key = s2.section_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.section_key = S.section_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.section_key = S.section_key , T.alae_cd = S.alae_cd , T.attachment_cd = S.attachment_cd , T.basis_place_cd = S.basis_place_cd , T.cm_extension_mo = S.cm_extension_mo , T.cm_trig_cd = S.cm_trig_cd , T.sunrise_policy_cd = S.sunrise_policy_cd 
, T.sunset_clause_cd = S.sunset_clause_cd , T.sunset_mo = S.sunset_mo , T.touch_id = S.touch_id , T.trty_key = S.trty_key , T.trty_type_cd = S.trty_type_cd , T.loss_period_cd = S.loss_period_cd , T.pol_avg_mo = S.pol_avg_mo , T.pol_max_mo = S.pol_max_mo , T.prem_rt_basis_cd = S.prem_rt_basis_cd 
, T.section_no = S.section_no , T.sir_ded_cd = S.sir_ded_cd , T.coverage_cd = S.coverage_cd , T.date_on_cd = S.date_on_cd 
, T.extended_avg_mo = S.extended_avg_mo , T.extended_max_mo = S.extended_max_mo , T.layer_cd = S.layer_cd , T.loss_basis_cd = S.loss_basis_cd , T.bond_incept_dt = S.bond_incept_dt , T.cm_retro_dt = S.cm_retro_dt , T.common_expir_dt = S.common_expir_dt , T.common_incept_dt = S.common_incept_dt , T.pol_avg_retro_dt = S.pol_avg_retro_dt , T.pol_max_retro_dt = S.pol_max_retro_dt , T.swing_end_block_dt = S.swing_end_block_dt , T.swing_first_due_dt = S.swing_first_due_dt , T.touch_dt = S.touch_dt , T.prem_adj_dt = S.prem_adj_dt , T.prem_adj_dt_final = S.prem_adj_dt_final , T.sunrise_incept_dt = S.sunrise_incept_dt , T.sunrise_loss_dt = S.sunrise_loss_dt , T.sunrise_term_dt = S.sunrise_term_dt , T.swing_beg_block_dt = S.swing_beg_block_dt , T.actual_sign_ln_pct = S.actual_sign_ln_pct , T.cm_max_pol_lmt = S.cm_max_pol_lmt , T.cm_prem_pct = S.cm_prem_pct 
, T.cm_rsrv_trig_amt = S.cm_rsrv_trig_amt , T.co_ins_factor_pct = S.co_ins_factor_pct , T.discov_thresh_amt = S.discov_thresh_amt , T.swing_other_pct = S.swing_other_pct , T.swing_prov_pct = S.swing_prov_pct , T.trc_gross_pct = S.trc_gross_pct , T.alae_pct = S.alae_pct , T.reluctance_factor = S.reluctance_factor , T.standard_deviation = S.standard_deviation , T.swing_adj_base_pct = S.swing_adj_base_pct , T.swing_max_pct = S.swing_max_pct , T.swing_min_pct = S.swing_min_pct , T.estimated_loss = S.estimated_loss , T.loss_load_plus = S.loss_load_plus , T.loss_load_times = S.loss_load_times , T.max_no_of_lines = S.max_no_of_lines 
, T.occ_max_pol_lmt = S.occ_max_pol_lmt , T.occ_prem_pct = S.occ_prem_pct , T.bond_incept_flg = S.bond_incept_flg , T.co_ins_factor_flg = S.co_ins_factor_flg , T.co_ins_factor_prem = S.co_ins_factor_prem , T.prem_adj_freq_cd = S.prem_adj_freq_cd , T.program_nm = S.program_nm , T.qualify_loss_txt = S.qualify_loss_txt , T.swing_freq_cd = S.swing_freq_cd , T.swing_method_cd = S.swing_method_cd 
, T.trty_ref_old = S.trty_ref_old , T.delete_flg = S.delete_flg 

WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(section_key , alae_cd , attachment_cd , basis_place_cd , cm_extension_mo , cm_trig_cd , sunrise_policy_cd 
, sunset_clause_cd , sunset_mo , touch_id , trty_key , trty_type_cd , loss_period_cd , pol_avg_mo , pol_max_mo , prem_rt_basis_cd 
, section_no , sir_ded_cd , coverage_cd , date_on_cd 
, extended_avg_mo , extended_max_mo , layer_cd , loss_basis_cd , bond_incept_dt , cm_retro_dt , common_expir_dt , common_incept_dt , pol_avg_retro_dt , pol_max_retro_dt , swing_end_block_dt , swing_first_due_dt , touch_dt , prem_adj_dt , prem_adj_dt_final , sunrise_incept_dt , sunrise_loss_dt , sunrise_term_dt , swing_beg_block_dt , actual_sign_ln_pct , cm_max_pol_lmt , cm_prem_pct 
, cm_rsrv_trig_amt , co_ins_factor_pct , discov_thresh_amt , swing_other_pct , swing_prov_pct , trc_gross_pct , alae_pct , reluctance_factor , standard_deviation , swing_adj_base_pct , swing_max_pct , swing_min_pct , estimated_loss , loss_load_plus , loss_load_times , max_no_of_lines 
, occ_max_pol_lmt , occ_prem_pct , bond_incept_flg , co_ins_factor_flg , co_ins_factor_prem , prem_adj_freq_cd , program_nm , qualify_loss_txt , swing_freq_cd , swing_method_cd 
, trty_ref_old , delete_flg 
)
	VALUES
		(S.section_key , S.alae_cd , S.attachment_cd , S.basis_place_cd , S.cm_extension_mo , S.cm_trig_cd , S.sunrise_policy_cd 
, S.sunset_clause_cd , S.sunset_mo , S.touch_id , S.trty_key , S.trty_type_cd , S.loss_period_cd , S.pol_avg_mo , S.pol_max_mo , S.prem_rt_basis_cd 
, S.section_no , S.sir_ded_cd , S.coverage_cd , S.date_on_cd 
, S.extended_avg_mo , S.extended_max_mo , S.layer_cd , S.loss_basis_cd , S.bond_incept_dt , S.cm_retro_dt , S.common_expir_dt , S.common_incept_dt , S.pol_avg_retro_dt , S.pol_max_retro_dt , S.swing_end_block_dt , S.swing_first_due_dt , S.touch_dt , S.prem_adj_dt , S.prem_adj_dt_final , S.sunrise_incept_dt , S.sunrise_loss_dt , S.sunrise_term_dt , S.swing_beg_block_dt , S.actual_sign_ln_pct , S.cm_max_pol_lmt , S.cm_prem_pct 
, S.cm_rsrv_trig_amt , S.co_ins_factor_pct , S.discov_thresh_amt , S.swing_other_pct , S.swing_prov_pct , S.trc_gross_pct , S.alae_pct , S.reluctance_factor , S.standard_deviation , S.swing_adj_base_pct , S.swing_max_pct , S.swing_min_pct , S.estimated_loss , S.loss_load_plus , S.loss_load_times , S.max_no_of_lines 
, S.occ_max_pol_lmt , S.occ_prem_pct , S.bond_incept_flg , S.co_ins_factor_flg , S.co_ins_factor_prem , S.prem_adj_freq_cd , S.program_nm , S.qualify_loss_txt , S.swing_freq_cd , S.swing_method_cd 
, S.trty_ref_old , S.delete_flg 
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
