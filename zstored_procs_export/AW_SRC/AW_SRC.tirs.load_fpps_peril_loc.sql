-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_fpps_peril_loc

CREATE PROC tirs.load_fpps_peril_loc

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.fpps_peril_loc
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
SET @v_process_name = 'load_fpps_peril_loc'
SET @v_source_name = 'AW_STG.tirs.fpps_peril_loc'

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

MERGE AW_SRC.tirs.fpps_peril_loc AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.fpps_peril_loc s1 INNER JOIN 
		( SELECT location_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.fpps_peril_loc
		 GROUP BY location_key ) s2 
		 ON s1.location_key = s2.location_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.location_key = S.location_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.location_key = S.location_key , T.city_cd = S.city_cd , T.const_class_key = S.const_class_key , T.county_cd = S.county_cd , T.fpps_property_key = S.fpps_property_key 
, T.no_of_stories = S.no_of_stories , T.occup_class_key = S.occup_class_key , T.state_cd = S.state_cd , T.touch_id = S.touch_id , T.transfer_id = S.transfer_id , T.trty_key = S.trty_key 
, T.yr_built = S.yr_built , T.touch_dt = S.touch_dt , T.transfer_dt = S.transfer_dt , T.build_val_amt = S.build_val_amt , T.bus_inter_amt = S.bus_inter_amt , T.contents_val_amt = S.contents_val_amt , T.addr = S.addr , T.contact_nm = S.contact_nm , T.phone_no = S.phone_no , T.status = S.status , T.zip = S.zip 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(location_key , city_cd , const_class_key , county_cd , fpps_property_key 
, no_of_stories , occup_class_key , state_cd , touch_id , transfer_id , trty_key 
, yr_built , touch_dt , transfer_dt , build_val_amt , bus_inter_amt , contents_val_amt , addr , contact_nm , phone_no , status , zip )
	VALUES
		(S.location_key , S.city_cd , S.const_class_key , S.county_cd , S.fpps_property_key 
, S.no_of_stories , S.occup_class_key , S.state_cd , S.touch_id , S.transfer_id , S.trty_key 
, S.yr_built , S.touch_dt , S.transfer_dt , S.build_val_amt , S.bus_inter_amt , S.contents_val_amt , S.addr , S.contact_nm , S.phone_no , S.status , S.zip ) ;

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
