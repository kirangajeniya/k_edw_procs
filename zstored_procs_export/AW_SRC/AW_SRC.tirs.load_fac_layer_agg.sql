-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_fac_layer_agg

CREATE PROC tirs.load_fac_layer_agg

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.fac_layer_agg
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
SET @v_process_name = 'load_fac_layer_agg'
SET @v_source_name = 'AW_STG.tirs.fac_layer_agg'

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

MERGE AW_SRC.tirs.fac_layer_agg AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.fac_layer_agg s1 INNER JOIN 
		( SELECT layer_aggr_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.fac_layer_agg
		 GROUP BY layer_aggr_key ) s2 
		 ON s1.layer_aggr_key = s2.layer_aggr_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.layer_aggr_key = S.layer_aggr_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.layer_aggr_key = S.layer_aggr_key , T.section_key = S.section_key 
, T.touch_id = S.touch_id , T.trty_key = S.trty_key , T.touch_dt = S.touch_dt , T.ced_agg_amt = S.ced_agg_amt , T.ced_prod_amt = S.ced_prod_amt , T.lay_part1_agg_amt = S.lay_part1_agg_amt , T.lay_part1_prod_amt = S.lay_part1_prod_amt , T.lay_part2_agg_amt = S.lay_part2_agg_amt , T.lay_part2_prod_amt = S.lay_part2_prod_amt , T.lay_xs_agg_amt = S.lay_xs_agg_amt , T.lay_xs_prod_amt = S.lay_xs_prod_amt , T.trc_agg_amt = S.trc_agg_amt , T.trc_prod_amt = S.trc_prod_amt , T.delete_flg = S.delete_flg 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(layer_aggr_key , section_key 
, touch_id , trty_key , touch_dt , ced_agg_amt , ced_prod_amt , lay_part1_agg_amt , lay_part1_prod_amt , lay_part2_agg_amt , lay_part2_prod_amt , lay_xs_agg_amt , lay_xs_prod_amt , trc_agg_amt , trc_prod_amt , delete_flg )
	VALUES
		(S.layer_aggr_key , S.section_key 
, S.touch_id , S.trty_key , S.touch_dt , S.ced_agg_amt , S.ced_prod_amt , S.lay_part1_agg_amt , S.lay_part1_prod_amt , S.lay_part2_agg_amt , S.lay_part2_prod_amt , S.lay_xs_agg_amt , S.lay_xs_prod_amt , S.trc_agg_amt , S.trc_prod_amt , S.delete_flg ) ;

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
