-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_fac_eng_uep_detail

CREATE PROC tirs.load_fac_eng_uep_detail

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.fac_eng_uep_detail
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
SET @v_process_name = 'load_fac_eng_uep_detail'
SET @v_source_name = 'AW_STG.tirs.fac_eng_uep_detail'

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

MERGE AW_SRC.tirs.fac_eng_uep_detail AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.fac_eng_uep_detail s1 INNER JOIN 
		( SELECT fac_eng_uep_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.fac_eng_uep_detail
		 GROUP BY fac_eng_uep_key ) s2 
		 ON s1.fac_eng_uep_key = s2.fac_eng_uep_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.fac_eng_uep_key = S.fac_eng_uep_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.fac_eng_uep_key = S.fac_eng_uep_key , T.alop_period = S.alop_period , T.construct_period = S.construct_period , T.maintenance_period = S.maintenance_period 
, T.mb_cover_period = S.mb_cover_period , T.mlop_period = S.mlop_period , T.testing_period = S.testing_period , T.touch_id = S.touch_id , T.trty_key = S.trty_key , T.touch_dt = S.touch_dt , T.alop_pct = S.alop_pct , T.ceded_pct = S.ceded_pct , T.construct_pct = S.construct_pct , T.cpe_pct = S.cpe_pct , T.maintenance_pct = S.maintenance_pct , T.mb_cover_pct = S.mb_cover_pct , T.mlop_pct = S.mlop_pct , T.net_written_prem = S.net_written_prem , T.testing_pct = S.testing_pct , T.tpl_pct = S.tpl_pct 
, T.earnings_type = S.earnings_type 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(fac_eng_uep_key , alop_period , construct_period , maintenance_period 
, mb_cover_period , mlop_period , testing_period , touch_id , trty_key , touch_dt , alop_pct , ceded_pct , construct_pct , cpe_pct , maintenance_pct , mb_cover_pct , mlop_pct , net_written_prem , testing_pct , tpl_pct 
, earnings_type )
	VALUES
		(S.fac_eng_uep_key , S.alop_period , S.construct_period , S.maintenance_period 
, S.mb_cover_period , S.mlop_period , S.testing_period , S.touch_id , S.trty_key , S.touch_dt , S.alop_pct , S.ceded_pct , S.construct_pct , S.cpe_pct , S.maintenance_pct , S.mb_cover_pct , S.mlop_pct , S.net_written_prem , S.testing_pct , S.tpl_pct 
, S.earnings_type ) ;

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
