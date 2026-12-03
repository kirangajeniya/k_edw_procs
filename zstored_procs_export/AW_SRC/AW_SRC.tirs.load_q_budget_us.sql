-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_q_budget_us

CREATE PROC tirs.load_q_budget_us

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.q_budget_us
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
SET @v_process_name = 'load_q_budget_us'
SET @v_source_name = 'AW_STG.tirs.q_budget_us'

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

MERGE AW_SRC.tirs.q_budget_us AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.q_budget_us s1 INNER JOIN 
		( SELECT reg_dt , assumed_ceded_flg , division_nm , rpt_ofc_cd , trty_or_fac_flg  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.q_budget_us
		 GROUP BY reg_dt , assumed_ceded_flg , division_nm , rpt_ofc_cd , trty_or_fac_flg ) s2 
		 ON s1.reg_dt = s2.reg_dt AND s1.assumed_ceded_flg = s2.assumed_ceded_flg AND s1.division_nm = s2.division_nm AND s1.rpt_ofc_cd = s2.rpt_ofc_cd AND s1.trty_or_fac_flg = s2.trty_or_fac_flg AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.reg_dt = S.reg_dt AND T.assumed_ceded_flg = S.assumed_ceded_flg AND T.division_nm = S.division_nm AND T.rpt_ofc_cd = S.rpt_ofc_cd AND T.trty_or_fac_flg = S.trty_or_fac_flg)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.reg_dt = S.reg_dt , T.touch_dt = S.touch_dt , T.budget_amt = S.budget_amt , T.assumed_ceded_flg = S.assumed_ceded_flg , T.division_nm = S.division_nm , T.rpt_ofc_cd = S.rpt_ofc_cd , T.rpt_ofc_nm = S.rpt_ofc_nm , T.trty_or_fac_flg = S.trty_or_fac_flg 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(reg_dt , touch_dt , budget_amt , assumed_ceded_flg , division_nm , rpt_ofc_cd , rpt_ofc_nm , trty_or_fac_flg )
	VALUES
		(S.reg_dt , S.touch_dt , S.budget_amt , S.assumed_ceded_flg , S.division_nm , S.rpt_ofc_cd , S.rpt_ofc_nm , S.trty_or_fac_flg ) ;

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
