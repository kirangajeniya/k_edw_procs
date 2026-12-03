-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_claim

CREATE PROC tirs.load_claim

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.claim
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
SET @v_process_name = 'load_claim'
SET @v_source_name = 'AW_STG.tirs.claim'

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

MERGE AW_SRC.tirs.claim AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.claim s1 INNER JOIN 
		( SELECT clm_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.claim
		 GROUP BY clm_key ) s2 
		 ON s1.clm_key = s2.clm_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.clm_key = S.clm_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.clm_key = S.clm_key , T.alae_cd = S.alae_cd , T.claim_no_old = S.claim_no_old , T.clm_final_disp_cd = S.clm_final_disp_cd , T.clm_policy_cd = S.clm_policy_cd , T.country_cd = S.country_cd , T.cms_issue_office = S.cms_issue_office , T.disputed_reason_cd = S.disputed_reason_cd , T.disputed_resoln_cd = S.disputed_resoln_cd , T.payee_br_key = S.payee_br_key , T.plaintiff_age = S.plaintiff_age , T.trc_event_code = S.trc_event_code , T.trial_yr = S.trial_yr 
, T.trty_key = S.trty_key , T.cms_id = S.cms_id , T.cms_manager = S.cms_manager , T.cms_issue_co = S.cms_issue_co , T.nature_cd = S.nature_cd , T.occ_no = S.occ_no , T.parent_clm_key = S.parent_clm_key , T.section_key = S.section_key , T.state_cd = S.state_cd , T.touch_id = S.touch_id , T.county_cd = S.county_cd , T.create_id = S.create_id , T.examiner = S.examiner , T.injury_cd = S.injury_cd , T.liab_assess_cd = S.liab_assess_cd , T.lob_key = S.lob_key , T.ced_close_dt = S.ced_close_dt , T.create_dt = S.create_dt , T.loss_dt = S.loss_dt , T.pol_frm_dt = S.pol_frm_dt , T.pol_to_dt = S.pol_to_dt , T.rpt_dt = S.rpt_dt , T.touch_dt = S.touch_dt , T.disputed_dt = S.disputed_dt 
, T.ced_settl_amt = S.ced_settl_amt , T.gross_settl_amt = S.gross_settl_amt , T.disputed_amt = S.disputed_amt , T.disputed_resol_amt = S.disputed_resol_amt , T.recovery_amt = S.recovery_amt 
, T.brkr_clm_ref = S.brkr_clm_ref , T.ced_clm_ref = S.ced_clm_ref , T.city_nm = S.city_nm , T.claim_type_cd = S.claim_type_cd , T.claimant = S.claimant 
, T.insured = S.insured 
, T.zip_cd = S.zip_cd , T.trty_ref_old = S.trty_ref_old , T.has_polno_changed = S.has_polno_changed , T.disputed_status = S.disputed_status , T.disputed_type = S.disputed_type , T.curr_cd = S.curr_cd , T.underline_pol_lmt = S.underline_pol_lmt , T.loc = S.loc , T.reinstate_txt = S.reinstate_txt 
, T.rpt_ofc_cd = S.rpt_ofc_cd , T.status_flg = S.status_flg , T.system_source_txt = S.system_source_txt , T.trty_or_fac_flg = S.trty_or_fac_flg 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(clm_key , alae_cd , claim_no_old , clm_final_disp_cd , clm_policy_cd , country_cd , cms_issue_office , disputed_reason_cd , disputed_resoln_cd , payee_br_key , plaintiff_age , trc_event_code , trial_yr 
, trty_key , cms_id , cms_manager , cms_issue_co , nature_cd , occ_no , parent_clm_key , section_key , state_cd , touch_id , county_cd , create_id , examiner , injury_cd , liab_assess_cd , lob_key , ced_close_dt , create_dt , loss_dt , pol_frm_dt , pol_to_dt , rpt_dt , touch_dt , disputed_dt 
, ced_settl_amt , gross_settl_amt , disputed_amt , disputed_resol_amt , recovery_amt 
, brkr_clm_ref , ced_clm_ref , city_nm , claim_type_cd , claimant 
, insured 
, zip_cd , trty_ref_old , has_polno_changed , disputed_status , disputed_type , curr_cd , underline_pol_lmt , loc , reinstate_txt 
, rpt_ofc_cd , status_flg , system_source_txt , trty_or_fac_flg )
	VALUES
		(S.clm_key , S.alae_cd , S.claim_no_old , S.clm_final_disp_cd , S.clm_policy_cd , S.country_cd , S.cms_issue_office , S.disputed_reason_cd , S.disputed_resoln_cd , S.payee_br_key , S.plaintiff_age , S.trc_event_code , S.trial_yr 
, S.trty_key , S.cms_id , S.cms_manager , S.cms_issue_co , S.nature_cd , S.occ_no , S.parent_clm_key , S.section_key , S.state_cd , S.touch_id , S.county_cd , S.create_id , S.examiner , S.injury_cd , S.liab_assess_cd , S.lob_key , S.ced_close_dt , S.create_dt , S.loss_dt , S.pol_frm_dt , S.pol_to_dt , S.rpt_dt , S.touch_dt , S.disputed_dt 
, S.ced_settl_amt , S.gross_settl_amt , S.disputed_amt , S.disputed_resol_amt , S.recovery_amt 
, S.brkr_clm_ref , S.ced_clm_ref , S.city_nm , S.claim_type_cd , S.claimant 
, S.insured 
, S.zip_cd , S.trty_ref_old , S.has_polno_changed , S.disputed_status , S.disputed_type , S.curr_cd , S.underline_pol_lmt , S.loc , S.reinstate_txt 
, S.rpt_ofc_cd , S.status_flg , S.system_source_txt , S.trty_or_fac_flg ) ;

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
