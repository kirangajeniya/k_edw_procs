-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_xrf_prod_names

CREATE PROC tirs.load_xrf_prod_names

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.xrf_prod_names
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
SET @v_process_name = 'load_xrf_prod_names'
SET @v_source_name = 'AW_STG.tirs.xrf_prod_names'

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

MERGE AW_SRC.tirs.xrf_prod_names AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.xrf_prod_names s1 INNER JOIN 
		( SELECT prod_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.xrf_prod_names
		 GROUP BY prod_key ) s2 
		 ON s1.prod_key = s2.prod_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.prod_key = S.prod_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.prod_key = S.prod_key , T.create_id = S.create_id , T.insolvency_cd = S.insolvency_cd , T.parent_key = S.parent_key , T.touch_id = S.touch_id , T.create_dt = S.create_dt , T.touch_dt = S.touch_dt , T.aig_flg = S.aig_flg , T.auth_flg = S.auth_flg , T.brkr_pseudonym = S.brkr_pseudonym , T.tax_id = S.tax_id , T.full_nm = S.full_nm , T.naic_no = S.naic_no 
, T.umr_brkr_cd = S.umr_brkr_cd 
, T.us_flg = S.us_flg , T.priority_cd = S.priority_cd , T.prod_comments = S.prod_comments , T.prod_no = S.prod_no , T.proper_nm = S.proper_nm , T.trty_or_fac_flg = S.trty_or_fac_flg , T.type_cd = S.type_cd 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(prod_key , create_id , insolvency_cd , parent_key , touch_id , create_dt , touch_dt , aig_flg , auth_flg , brkr_pseudonym , tax_id , full_nm , naic_no 
, umr_brkr_cd 
, us_flg , priority_cd , prod_comments , prod_no , proper_nm , trty_or_fac_flg , type_cd )
	VALUES
		(S.prod_key , S.create_id , S.insolvency_cd , S.parent_key , S.touch_id , S.create_dt , S.touch_dt , S.aig_flg , S.auth_flg , S.brkr_pseudonym , S.tax_id , S.full_nm , S.naic_no 
, S.umr_brkr_cd 
, S.us_flg , S.priority_cd , S.prod_comments , S.prod_no , S.proper_nm , S.trty_or_fac_flg , S.type_cd ) ;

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
