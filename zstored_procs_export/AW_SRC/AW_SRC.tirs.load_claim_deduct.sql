-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_claim_deduct

CREATE PROC tirs.load_claim_deduct

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.claim_deduct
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
SET @v_process_name = 'load_claim_deduct'
SET @v_source_name = 'AW_STG.tirs.claim_deduct'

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

MERGE AW_SRC.tirs.claim_deduct AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.claim_deduct s1 INNER JOIN 
		( SELECT deduct_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.claim_deduct
		 GROUP BY deduct_key ) s2 
		 ON s1.deduct_key = s2.deduct_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.deduct_key = S.deduct_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.deduct_key = S.deduct_key , T.clm_key = S.clm_key , T.touch_id = S.touch_id , T.trty_key = S.trty_key , T.entry_dt = S.entry_dt , T.touch_dt = S.touch_dt , T.loss_dt = S.loss_dt , T.amount = S.amount , T.amount_os = S.amount_os , T.cedant_amount = S.cedant_amount , T.cedant_amount_os = S.cedant_amount_os 
, T.curr_cd = S.curr_cd , T.insured = S.insured 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(deduct_key , clm_key , touch_id , trty_key , entry_dt , touch_dt , loss_dt , amount , amount_os , cedant_amount , cedant_amount_os 
, curr_cd , insured )
	VALUES
		(S.deduct_key , S.clm_key , S.touch_id , S.trty_key , S.entry_dt , S.touch_dt , S.loss_dt , S.amount , S.amount_os , S.cedant_amount , S.cedant_amount_os 
, S.curr_cd , S.insured ) ;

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
