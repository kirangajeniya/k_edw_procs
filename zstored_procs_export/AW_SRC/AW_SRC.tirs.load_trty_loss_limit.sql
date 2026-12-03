-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_trty_loss_limit

CREATE PROC tirs.load_trty_loss_limit

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.trty_loss_limit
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
SET @v_process_name = 'load_trty_loss_limit'
SET @v_source_name = 'AW_STG.tirs.trty_loss_limit'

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

MERGE AW_SRC.tirs.trty_loss_limit AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.trty_loss_limit s1 INNER JOIN 
		( SELECT loss_lmt_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.trty_loss_limit
		 GROUP BY loss_lmt_key ) s2 
		 ON s1.loss_lmt_key = s2.loss_lmt_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.loss_lmt_key = S.loss_lmt_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.loss_lmt_key = S.loss_lmt_key , T.aggr_lmt_cd = S.aggr_lmt_cd , T.annl_aggr_lmt_cd = S.annl_aggr_lmt_cd , T.cap_lrat_cd = S.cap_lrat_cd , T.occ_lmt_cd = S.occ_lmt_cd , T.section_key = S.section_key , T.trty_key = S.trty_key , T.warranty_risk_cd = S.warranty_risk_cd 
, T.warranty_risk_no = S.warranty_risk_no , T.touch_id = S.touch_id , T.index_type = S.index_type , T.touch_dt = S.touch_dt , T.index_dt = S.index_dt , T.aggr_lmt_amt = S.aggr_lmt_amt , T.aggr_lmt_pct = S.aggr_lmt_pct , T.annl_aggr_lmt_amt = S.annl_aggr_lmt_amt , T.annl_aggr_lmt_pct = S.annl_aggr_lmt_pct , T.cap_lrat_amt = S.cap_lrat_amt 
, T.cap_lrat_pct = S.cap_lrat_pct , T.xpl_amt = S.xpl_amt , T.xpl_annl_aggr_amt = S.xpl_annl_aggr_amt , T.xpl_pct = S.xpl_pct , T.index_no = S.index_no , T.occ_lmt_amt = S.occ_lmt_amt , T.occ_lmt_pct = S.occ_lmt_pct , T.part_cedco_takeback_pct = S.part_cedco_takeback_pct , T.part_lrat_beg = S.part_lrat_beg , T.part_lrat_end = S.part_lrat_end , T.warranty_indust = S.warranty_indust , T.eco_annl_aggr_amt = S.eco_annl_aggr_amt 
, T.eco_pct = S.eco_pct , T.franchise_est_amt = S.franchise_est_amt , T.franchise_max_amt = S.franchise_max_amt , T.franchise_min_amt = S.franchise_min_amt , T.margin_pct = S.margin_pct , T.cedco_takeback_pct = S.cedco_takeback_pct , T.corr_lrat_beg = S.corr_lrat_beg , T.corr_lrat_end = S.corr_lrat_end , T.corr_xch_rt_beg = S.corr_xch_rt_beg , T.corr_xch_rt_end = S.corr_xch_rt_end , T.eco_amt = S.eco_amt , T.aggr_lmt_flg = S.aggr_lmt_flg , T.annl_aggr_lmt_flg = S.annl_aggr_lmt_flg , T.cap_lrat_flg = S.cap_lrat_flg , T.eco_in_lmt_flg = S.eco_in_lmt_flg , T.idx_txt = S.idx_txt , T.occ_lmt_flg = S.occ_lmt_flg 
, T.trty_ref_old = S.trty_ref_old , T.warranty_curr_cd = S.warranty_curr_cd , T.xpl_in_lmt_flg = S.xpl_in_lmt_flg , T.index_nm = S.index_nm , T.index_curr = S.index_curr 

WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(loss_lmt_key , aggr_lmt_cd , annl_aggr_lmt_cd , cap_lrat_cd , occ_lmt_cd , section_key , trty_key , warranty_risk_cd 
, warranty_risk_no , touch_id , index_type , touch_dt , index_dt , aggr_lmt_amt , aggr_lmt_pct , annl_aggr_lmt_amt , annl_aggr_lmt_pct , cap_lrat_amt 
, cap_lrat_pct , xpl_amt , xpl_annl_aggr_amt , xpl_pct , index_no , occ_lmt_amt , occ_lmt_pct , part_cedco_takeback_pct , part_lrat_beg , part_lrat_end , warranty_indust , eco_annl_aggr_amt 
, eco_pct , franchise_est_amt , franchise_max_amt , franchise_min_amt , margin_pct , cedco_takeback_pct , corr_lrat_beg , corr_lrat_end , corr_xch_rt_beg , corr_xch_rt_end , eco_amt , aggr_lmt_flg , annl_aggr_lmt_flg , cap_lrat_flg , eco_in_lmt_flg , idx_txt , occ_lmt_flg 
, trty_ref_old , warranty_curr_cd , xpl_in_lmt_flg , index_nm , index_curr 
)
	VALUES
		(S.loss_lmt_key , S.aggr_lmt_cd , S.annl_aggr_lmt_cd , S.cap_lrat_cd , S.occ_lmt_cd , S.section_key , S.trty_key , S.warranty_risk_cd 
, S.warranty_risk_no , S.touch_id , S.index_type , S.touch_dt , S.index_dt , S.aggr_lmt_amt , S.aggr_lmt_pct , S.annl_aggr_lmt_amt , S.annl_aggr_lmt_pct , S.cap_lrat_amt 
, S.cap_lrat_pct , S.xpl_amt , S.xpl_annl_aggr_amt , S.xpl_pct , S.index_no , S.occ_lmt_amt , S.occ_lmt_pct , S.part_cedco_takeback_pct , S.part_lrat_beg , S.part_lrat_end , S.warranty_indust , S.eco_annl_aggr_amt 
, S.eco_pct , S.franchise_est_amt , S.franchise_max_amt , S.franchise_min_amt , S.margin_pct , S.cedco_takeback_pct , S.corr_lrat_beg , S.corr_lrat_end , S.corr_xch_rt_beg , S.corr_xch_rt_end , S.eco_amt , S.aggr_lmt_flg , S.annl_aggr_lmt_flg , S.cap_lrat_flg , S.eco_in_lmt_flg , S.idx_txt , S.occ_lmt_flg 
, S.trty_ref_old , S.warranty_curr_cd , S.xpl_in_lmt_flg , S.index_nm , S.index_curr 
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
