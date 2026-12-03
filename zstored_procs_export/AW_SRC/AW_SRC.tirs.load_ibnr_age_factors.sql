-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_ibnr_age_factors

CREATE PROC tirs.load_ibnr_age_factors

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.ibnr_age_factors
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
SET @v_process_name = 'load_ibnr_age_factors'
SET @v_source_name = 'AW_STG.tirs.ibnr_age_factors'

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

MERGE AW_SRC.tirs.ibnr_age_factors AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.ibnr_age_factors s1 INNER JOIN 
		( SELECT cnty_subdept_key , age  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.ibnr_age_factors
		 GROUP BY cnty_subdept_key , age ) s2 
		 ON s1.cnty_subdept_key = s2.cnty_subdept_key AND s1.age = s2.age AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.cnty_subdept_key = S.cnty_subdept_key AND T.age = S.age)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.cnty_subdept_key = S.cnty_subdept_key , T.age = S.age , T.touch_id = S.touch_id , T.touch_dt = S.touch_dt , T.earned_prem_qs = S.earned_prem_qs , T.earned_prem_xol = S.earned_prem_xol , T.ibnr_qs = S.ibnr_qs , T.ibnr_xol = S.ibnr_xol , T.prem_qs = S.prem_qs , T.prem_xol = S.prem_xol , T.unpaid_qs = S.unpaid_qs , T.unpaid_xol = S.unpaid_xol 
, T.earned_prem_fac = S.earned_prem_fac , T.ibnr_fac = S.ibnr_fac , T.prem_fac = S.prem_fac , T.unpaid_fac = S.unpaid_fac 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(cnty_subdept_key , age , touch_id , touch_dt , earned_prem_qs , earned_prem_xol , ibnr_qs , ibnr_xol , prem_qs , prem_xol , unpaid_qs , unpaid_xol 
, earned_prem_fac , ibnr_fac , prem_fac , unpaid_fac )
	VALUES
		(S.cnty_subdept_key , S.age , S.touch_id , S.touch_dt , S.earned_prem_qs , S.earned_prem_xol , S.ibnr_qs , S.ibnr_xol , S.prem_qs , S.prem_xol , S.unpaid_qs , S.unpaid_xol 
, S.earned_prem_fac , S.ibnr_fac , S.prem_fac , S.unpaid_fac ) ;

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
