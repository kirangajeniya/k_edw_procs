-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_fpps_property_info

CREATE PROC tirs.load_fpps_property_info

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.fpps_property_info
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
SET @v_process_name = 'load_fpps_property_info'
SET @v_source_name = 'AW_STG.tirs.fpps_property_info'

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

MERGE AW_SRC.tirs.fpps_property_info AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.fpps_property_info s1 INNER JOIN 
		( SELECT fpps_property_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.fpps_property_info
		 GROUP BY fpps_property_key ) s2 
		 ON s1.fpps_property_key = s2.fpps_property_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.fpps_property_key = S.fpps_property_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.fpps_property_key = S.fpps_property_key , T.fpps_peril_cd = S.fpps_peril_cd , T.peril_num = S.peril_num , T.section_key = S.section_key , T.touch_id = S.touch_id , T.trty_key = S.trty_key 
, T.touch_dt = S.touch_dt , T.peril_deductible = S.peril_deductible , T.peril_tiv = S.peril_tiv , T.deduct_pct = S.deduct_pct , T.max_deduct_amt = S.max_deduct_amt , T.sublimit_amt = S.sublimit_amt , T.peril_prem_amt = S.peril_prem_amt , T.estimated_loss = S.estimated_loss , T.standard_deviation = S.standard_deviation , T.peril_in_balance = S.peril_in_balance 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(fpps_property_key , fpps_peril_cd , peril_num , section_key , touch_id , trty_key 
, touch_dt , peril_deductible , peril_tiv , deduct_pct , max_deduct_amt , sublimit_amt , peril_prem_amt , estimated_loss , standard_deviation , peril_in_balance )
	VALUES
		(S.fpps_property_key , S.fpps_peril_cd , S.peril_num , S.section_key , S.touch_id , S.trty_key 
, S.touch_dt , S.peril_deductible , S.peril_tiv , S.deduct_pct , S.max_deduct_amt , S.sublimit_amt , S.peril_prem_amt , S.estimated_loss , S.standard_deviation , S.peril_in_balance ) ;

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
