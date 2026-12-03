-- Database: AW_STG
-- Schema: tirs
-- Procedure: stage_claim

CREATE PROC tirs.stage_claim

----------------------------------------------------------------------------
-- Author: 			N Reilly
-- Date: 		Mar 15 2011 
-- Description: 	Loads records into AW_STG.tirs.claim
-- Revision: 
----------------------------------------------------------------------------'

	AS

	SET NOCOUNT ON
	SET XACT_ABORT ON

	DECLARE @v_process_name VARCHAR(100) , -- sproc/process doing the work
	@v_source_name VARCHAR(75) , -- source of data
	@v_last_processed_audit_key BIGINT ,
	@v_max_audit_key BIGINT ,
	@v_max_external_event_id BIGINT,
	@v_checkpoint BIGINT ,
	@v_process_start_datetime DATETIME , -- run start time
	@v_process_end_datetime DATETIME , -- run end time
	@v_rows_processed BIGINT , -- rows inserted
	@v_data_datetime DATETIME , -- data processed up to
	@v_user_message VARCHAR(8000) ,
	@v_error INT ,
	@v_error_severity INT ,
	@v_error_state INT, 
	@qry varchar(MAX), 
	@v_from VARCHAR(21), 
	@v_to VARCHAR(21) 

	SET @v_error = 0
	SET @v_process_name = 'stage_claim'
	SET @v_source_name = 'claim'

	SET @v_rows_processed = 0
	SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT  @v_data_datetime = data_datetime,
	   @v_from = CONVERT(VARCHAR(19), data_datetime, 120),
	   @v_to = CONVERT(VARCHAR(19), GETDATE(), 120)
	FROM    etl.dbo.etl_controller
	WHERE   process_name = @v_process_name

BEGIN TRY
	BEGIN TRANSACTION

SET @qry = ''
SET @qry = 'select * from claim where touch_dt >= TO_DATE(''''' + @v_from + ''''', ''''%Y-%m-%d %H:%M:%S'''') and touch_dt < TO_DATE(''''' + @v_to + ''''', ''''%Y-%m-%d %H:%M:%S'''')'
SET @qry = ' from Openquery(TIRS,''' + @qry + ''')'
SET @qry = 	'INSERT INTO tirs.claim
		(
			clm_key , alae_cd , claim_no_old , clm_final_disp_cd , clm_policy_cd , country_cd , cms_issue_office , disputed_reason_cd , disputed_resoln_cd , payee_br_key , plaintiff_age , trc_event_code , trial_yr 
, trty_key , cms_id , cms_manager , cms_issue_co , nature_cd , occ_no , parent_clm_key , section_key , state_cd , touch_id , county_cd , create_id , examiner , injury_cd , liab_assess_cd , lob_key , ced_close_dt , create_dt , loss_dt , pol_frm_dt , pol_to_dt , rpt_dt , touch_dt , disputed_dt 
, ced_settl_amt , gross_settl_amt , disputed_amt , disputed_resol_amt , recovery_amt 
, brkr_clm_ref , ced_clm_ref , city_nm , claim_type_cd , claimant 
, insured 
, zip_cd , trty_ref_old , has_polno_changed , disputed_status , disputed_type , curr_cd , underline_pol_lmt , loc , reinstate_txt 
, rpt_ofc_cd , status_flg , system_source_txt , trty_or_fac_flg )
			SELECT clm_key , alae_cd , claim_no_old , clm_final_disp_cd , clm_policy_cd , country_cd , cms_issue_office , disputed_reason_cd , disputed_resoln_cd , payee_br_key , plaintiff_age , trc_event_code , trial_yr 
, trty_key , cms_id , cms_manager , cms_issue_co , nature_cd , occ_no , parent_clm_key , section_key , state_cd , touch_id , county_cd , create_id , examiner , injury_cd , liab_assess_cd , lob_key , ced_close_dt , create_dt , loss_dt , pol_frm_dt , pol_to_dt , rpt_dt , touch_dt , disputed_dt 
, ced_settl_amt , gross_settl_amt , disputed_amt , disputed_resol_amt , recovery_amt 
, brkr_clm_ref , ced_clm_ref , city_nm , claim_type_cd , claimant 
, insured 
, zip_cd , trty_ref_old , has_polno_changed , disputed_status , disputed_type , curr_cd , underline_pol_lmt , loc , reinstate_txt 
, rpt_ofc_cd , status_flg , system_source_txt , trty_or_fac_flg '	 + @qry
EXEC (@qry)
	/*Collect values for the etl_contoller:*/
	SET @v_rows_processed = ROWCOUNT_BIG()
	SET @v_last_processed_audit_key = SCOPE_IDENTITY()
	SET @v_max_audit_key = ISNULL(@v_last_processed_audit_key,@v_max_audit_key)

	/*Log the process to the etl_controller table:*/
	SET @v_process_end_datetime = CURRENT_TIMESTAMP
	SET @v_data_datetime = CAST(@v_to AS DATETIME)

	EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
		@pn_rows_processed = @v_rows_processed,
		@pn_max_external_event_id = @v_max_external_event_id,
		@pdt_data_datetime = @v_data_datetime,
		@pdt_process_start_datetime = @v_process_start_datetime,
		@pdt_process_end_datetime = @v_process_end_datetime,
		@pn_error_number = @v_error, @ps_comment = NULL,
	@pn_max_processed_event_id = @v_max_audit_key 

		COMMIT TRANSACTION
	END TRY
	BEGIN CATCH
		IF @@TRANCOUNT > 0
		ROLLBACK TRANSACTION ;

	/*Log the process to the etl_controller table:*/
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
		@pn_max_processed_event_id = @v_max_audit_key

	/*Log the error into the error_log table */
		EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
			@user_message = @v_user_message, @status = 0,
			@remedy = 'Contact DB-DW'

	/*Still need to raise the Error back to SQL Agent*/
		SET @v_user_message = @v_user_message + ERROR_MESSAGE() ;
		RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

	END CATCH
