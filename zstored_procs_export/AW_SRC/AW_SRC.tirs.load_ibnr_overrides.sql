-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_ibnr_overrides

CREATE PROC tirs.load_ibnr_overrides

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.ibnr_overrides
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
SET @v_process_name = 'load_ibnr_overrides'
SET @v_source_name = 'AW_STG.tirs.ibnr_overrides'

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

MERGE AW_SRC.tirs.ibnr_overrides AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.ibnr_overrides s1 INNER JOIN 
		( SELECT trty_key , reg_dt  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.ibnr_overrides
		 GROUP BY trty_key , reg_dt ) s2 
		 ON s1.trty_key = s2.trty_key AND s1.reg_dt = s2.reg_dt AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.trty_key = S.trty_key AND T.reg_dt = S.reg_dt)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.trty_key = S.trty_key , T.touch_id = S.touch_id , T.reg_dt = S.reg_dt , T.comments_dt = S.comments_dt , T.touch_dt = S.touch_dt , T.deficit_amt = S.deficit_amt , T.over_comm_rsrv = S.over_comm_rsrv , T.estim_lrat_pct = S.estim_lrat_pct , T.exp_loss_cost_amt = S.exp_loss_cost_amt , T.lrat_pct = S.lrat_pct , T.proj_prem_amt = S.proj_prem_amt , T.over_ncr_rsrv = S.over_ncr_rsrv , T.over_sldg_rsrv = S.over_sldg_rsrv 
, T.reinstmt_prem_amt = S.reinstmt_prem_amt , T.ultimate_prem_amt = S.ultimate_prem_amt , T.comments = S.comments , T.ultimate_prem_flg = S.ultimate_prem_flg , T.trty_or_fac_flg = S.trty_or_fac_flg 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(trty_key , touch_id , reg_dt , comments_dt , touch_dt , deficit_amt , over_comm_rsrv , estim_lrat_pct , exp_loss_cost_amt , lrat_pct , proj_prem_amt , over_ncr_rsrv , over_sldg_rsrv 
, reinstmt_prem_amt , ultimate_prem_amt , comments , ultimate_prem_flg , trty_or_fac_flg )
	VALUES
		(S.trty_key , S.touch_id , S.reg_dt , S.comments_dt , S.touch_dt , S.deficit_amt , S.over_comm_rsrv , S.estim_lrat_pct , S.exp_loss_cost_amt , S.lrat_pct , S.proj_prem_amt , S.over_ncr_rsrv , S.over_sldg_rsrv 
, S.reinstmt_prem_amt , S.ultimate_prem_amt , S.comments , S.ultimate_prem_flg , S.trty_or_fac_flg ) ;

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
