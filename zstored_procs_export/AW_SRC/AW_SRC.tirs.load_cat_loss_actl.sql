-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_cat_loss_actl

CREATE PROC tirs.load_cat_loss_actl

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.cat_loss_actl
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
SET @v_process_name = 'load_cat_loss_actl'
SET @v_source_name = 'AW_STG.tirs.cat_loss_actl'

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

MERGE AW_SRC.tirs.cat_loss_actl AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.cat_loss_actl s1 INNER JOIN 
		( SELECT cat_loss_actl_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.cat_loss_actl
		 GROUP BY cat_loss_actl_key ) s2 
		 ON s1.cat_loss_actl_key = s2.cat_loss_actl_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.cat_loss_actl_key = S.cat_loss_actl_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.cat_loss_actl_key = S.cat_loss_actl_key , T.cat_key = S.cat_key , T.clm_key = S.clm_key , T.trty_key = S.trty_key , T.touch_id = S.touch_id , T.cedent_as_at_dt = S.cedent_as_at_dt , T.reg_dt = S.reg_dt , T.touch_dt = S.touch_dt , T.os_losses = S.os_losses , T.loss_pd = S.loss_pd , T.curr_cd = S.curr_cd , T.trty_ref_old = S.trty_ref_old 

WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(cat_loss_actl_key , cat_key , clm_key , trty_key , touch_id , cedent_as_at_dt , reg_dt , touch_dt , os_losses , loss_pd , curr_cd , trty_ref_old 
)
	VALUES
		(S.cat_loss_actl_key , S.cat_key , S.clm_key , S.trty_key , S.touch_id , S.cedent_as_at_dt , S.reg_dt , S.touch_dt , S.os_losses , S.loss_pd , S.curr_cd , S.trty_ref_old 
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
