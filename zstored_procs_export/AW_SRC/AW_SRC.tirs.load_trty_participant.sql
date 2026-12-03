-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_trty_participant

CREATE PROC tirs.load_trty_participant

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.trty_participant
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
SET @v_process_name = 'load_trty_participant'
SET @v_source_name = 'AW_STG.tirs.trty_participant'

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

MERGE AW_SRC.tirs.trty_participant AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.trty_participant s1 INNER JOIN 
		( SELECT trty_particip_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.trty_participant
		 GROUP BY trty_particip_key ) s2 
		 ON s1.trty_particip_key = s2.trty_particip_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.trty_particip_key = S.trty_particip_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.trty_particip_key = S.trty_particip_key , T.brkr_key = S.brkr_key , T.brkr_br_key = S.brkr_br_key , T.mga_key = S.mga_key , T.mga_br_key = S.mga_br_key , T.participant_key = S.participant_key , T.participant_br_key = S.participant_br_key 
, T.sub_brkr_key = S.sub_brkr_key , T.sub_brkr_br_key = S.sub_brkr_br_key , T.trty_key = S.trty_key , T.touch_id = S.touch_id , T.commuted_dt = S.commuted_dt , T.touch_dt = S.touch_dt , T.participant_pct = S.participant_pct , T.part_ovr_pct = S.part_ovr_pct , T.part_ovr_rein = S.part_ovr_rein , T.apply_fet_flg = S.apply_fet_flg , T.commuted_flg = S.commuted_flg , T.brkr_contact_nm = S.brkr_contact_nm , T.brkr_ref = S.brkr_ref , T.sub_contact_nm = S.sub_contact_nm , T.sub_brkr_ref = S.sub_brkr_ref 
, T.mga_contact_nm = S.mga_contact_nm , T.mga_ref = S.mga_ref , T.part_contact_nm = S.part_contact_nm , T.participant_ref = S.participant_ref , T.participant_rule = S.participant_rule 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(trty_particip_key , brkr_key , brkr_br_key , mga_key , mga_br_key , participant_key , participant_br_key 
, sub_brkr_key , sub_brkr_br_key , trty_key , touch_id , commuted_dt , touch_dt , participant_pct , part_ovr_pct , part_ovr_rein , apply_fet_flg , commuted_flg , brkr_contact_nm , brkr_ref , sub_contact_nm , sub_brkr_ref 
, mga_contact_nm , mga_ref , part_contact_nm , participant_ref , participant_rule )
	VALUES
		(S.trty_particip_key , S.brkr_key , S.brkr_br_key , S.mga_key , S.mga_br_key , S.participant_key , S.participant_br_key 
, S.sub_brkr_key , S.sub_brkr_br_key , S.trty_key , S.touch_id , S.commuted_dt , S.touch_dt , S.participant_pct , S.part_ovr_pct , S.part_ovr_rein , S.apply_fet_flg , S.commuted_flg , S.brkr_contact_nm , S.brkr_ref , S.sub_contact_nm , S.sub_brkr_ref 
, S.mga_contact_nm , S.mga_ref , S.part_contact_nm , S.participant_ref , S.participant_rule ) ;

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
