-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_xrf_fac_wording

CREATE PROC tirs.load_xrf_fac_wording

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.xrf_fac_wording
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
SET @v_process_name = 'load_xrf_fac_wording'
SET @v_source_name = 'AW_STG.tirs.xrf_fac_wording'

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

MERGE AW_SRC.tirs.xrf_fac_wording AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.xrf_fac_wording s1 INNER JOIN 
		( SELECT wording_cd  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.xrf_fac_wording
		 GROUP BY wording_cd ) s2 
		 ON s1.wording_cd = s2.wording_cd AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.wording_cd = S.wording_cd)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.wording_cd = S.wording_cd , T.touch_id = S.touch_id , T.touch_dt = S.touch_dt 
, T.wording_txt = S.wording_txt , T.ceding_ret_flg = S.ceding_ret_flg , T.pct_flg = S.pct_flg , T.pol_limits_flg = S.pol_limits_flg , T.pro_cas_flg = S.pro_cas_flg , T.reinsur_acc_flg = S.reinsur_acc_flg , T.status_flg = S.status_flg 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(wording_cd , touch_id , touch_dt 
, wording_txt , ceding_ret_flg , pct_flg , pol_limits_flg , pro_cas_flg , reinsur_acc_flg , status_flg )
	VALUES
		(S.wording_cd , S.touch_id , S.touch_dt 
, S.wording_txt , S.ceding_ret_flg , S.pct_flg , S.pol_limits_flg , S.pro_cas_flg , S.reinsur_acc_flg , S.status_flg ) ;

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
