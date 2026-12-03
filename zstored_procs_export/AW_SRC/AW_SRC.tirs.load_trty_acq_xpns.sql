-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_trty_acq_xpns

CREATE PROC tirs.load_trty_acq_xpns

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.trty_acq_xpns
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
SET @v_process_name = 'load_trty_acq_xpns'
SET @v_source_name = 'AW_STG.tirs.trty_acq_xpns'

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

MERGE AW_SRC.tirs.trty_acq_xpns AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.trty_acq_xpns s1 INNER JOIN 
		( SELECT acq_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.trty_acq_xpns
		 GROUP BY acq_key ) s2 
		 ON s1.acq_key = s2.acq_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.acq_key = S.acq_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.acq_key = S.acq_key , T.brkr_base_cd = S.brkr_base_cd , T.life_comm_years = S.life_comm_years , T.ovr_base_cd = S.ovr_base_cd , T.psa_brkr_base_cd = S.psa_brkr_base_cd , T.section_key = S.section_key 
, T.trty_key = S.trty_key , T.touch_id = S.touch_id , T.no_clm_rebate_dt = S.no_clm_rebate_dt , T.touch_dt = S.touch_dt , T.brkr_fee_amt = S.brkr_fee_amt , T.brkr_pct = S.brkr_pct , T.ced_comm_xceed_pct = S.ced_comm_xceed_pct , T.ced_comm_flat_pct = S.ced_comm_flat_pct , T.no_clm_rebate = S.no_clm_rebate , T.ovr_pct = S.ovr_pct , T.prem_tax_pct = S.prem_tax_pct , T.psa_brkr_pct = S.psa_brkr_pct , T.survey_fee_pct = S.survey_fee_pct , T.brkr_fee_curr_cd = S.brkr_fee_curr_cd , T.ced_comm_xceed_flg = S.ced_comm_xceed_flg , T.data_pft_comm_flg = S.data_pft_comm_flg , T.data_sldg_ced_flg = S.data_sldg_ced_flg 
, T.data_sldg_brkr_flg = S.data_sldg_brkr_flg , T.delete_flg = S.delete_flg , T.survey_flg = S.survey_flg 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(acq_key , brkr_base_cd , life_comm_years , ovr_base_cd , psa_brkr_base_cd , section_key 
, trty_key , touch_id , no_clm_rebate_dt , touch_dt , brkr_fee_amt , brkr_pct , ced_comm_xceed_pct , ced_comm_flat_pct , no_clm_rebate , ovr_pct , prem_tax_pct , psa_brkr_pct , survey_fee_pct , brkr_fee_curr_cd , ced_comm_xceed_flg , data_pft_comm_flg , data_sldg_ced_flg 
, data_sldg_brkr_flg , delete_flg , survey_flg )
	VALUES
		(S.acq_key , S.brkr_base_cd , S.life_comm_years , S.ovr_base_cd , S.psa_brkr_base_cd , S.section_key 
, S.trty_key , S.touch_id , S.no_clm_rebate_dt , S.touch_dt , S.brkr_fee_amt , S.brkr_pct , S.ced_comm_xceed_pct , S.ced_comm_flat_pct , S.no_clm_rebate , S.ovr_pct , S.prem_tax_pct , S.psa_brkr_pct , S.survey_fee_pct , S.brkr_fee_curr_cd , S.ced_comm_xceed_flg , S.data_pft_comm_flg , S.data_sldg_ced_flg 
, S.data_sldg_brkr_flg , S.delete_flg , S.survey_flg ) ;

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
