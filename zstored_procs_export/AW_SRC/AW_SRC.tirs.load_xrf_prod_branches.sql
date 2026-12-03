-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_xrf_prod_branches

CREATE PROC tirs.load_xrf_prod_branches

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.xrf_prod_branches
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
SET @v_process_name = 'load_xrf_prod_branches'
SET @v_source_name = 'AW_STG.tirs.xrf_prod_branches'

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

MERGE AW_SRC.tirs.xrf_prod_branches AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.xrf_prod_branches s1 INNER JOIN 
		( SELECT prod_br_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.xrf_prod_branches
		 GROUP BY prod_br_key ) s2 
		 ON s1.prod_br_key = s2.prod_br_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.prod_br_key = S.prod_br_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.prod_br_key = S.prod_br_key , T.country_cd = S.country_cd , T.prod_key = S.prod_key , T.stop_pymt_cd = S.stop_pymt_cd , T.touch_id = S.touch_id , T.touch_dt = S.touch_dt 
, T.addr_1 = S.addr_1 , T.addr_2 = S.addr_2 , T.addr_3 = S.addr_3 , T.br_no = S.br_no , T.city = S.city , T.comments = S.comments , T.stop_pymt_flg = S.stop_pymt_flg , T.telephone = S.telephone , T.telex_no = S.telex_no , T.sun_vend_no_wire = S.sun_vend_no_wire , T.zip_cd = S.zip_cd , T.email = S.email , T.fax_no = S.fax_no 
, T.macola_vendor_no = S.macola_vendor_no , T.prod_no = S.prod_no , T.state = S.state , T.status_flg = S.status_flg 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(prod_br_key , country_cd , prod_key , stop_pymt_cd , touch_id , touch_dt 
, addr_1 , addr_2 , addr_3 , br_no , city , comments , stop_pymt_flg , telephone , telex_no , sun_vend_no_wire , zip_cd , email , fax_no 
, macola_vendor_no , prod_no , state , status_flg )
	VALUES
		(S.prod_br_key , S.country_cd , S.prod_key , S.stop_pymt_cd , S.touch_id , S.touch_dt 
, S.addr_1 , S.addr_2 , S.addr_3 , S.br_no , S.city , S.comments , S.stop_pymt_flg , S.telephone , S.telex_no , S.sun_vend_no_wire , S.zip_cd , S.email , S.fax_no 
, S.macola_vendor_no , S.prod_no , S.state , S.status_flg ) ;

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
