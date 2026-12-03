-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_trty_slide_comm

CREATE PROC tirs.load_trty_slide_comm

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.trty_slide_comm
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
SET @v_process_name = 'load_trty_slide_comm'
SET @v_source_name = 'AW_STG.tirs.trty_slide_comm'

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

MERGE AW_SRC.tirs.trty_slide_comm AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.trty_slide_comm s1 INNER JOIN 
		( SELECT sldg_comm_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.trty_slide_comm
		 GROUP BY sldg_comm_key ) s2 
		 ON s1.sldg_comm_key = s2.sldg_comm_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.sldg_comm_key = S.sldg_comm_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.sldg_comm_key = S.sldg_comm_key , T.acq_key = S.acq_key , T.credit_carry_fwd = S.credit_carry_fwd , T.deficit_carry_fwd = S.deficit_carry_fwd , T.sldg_no = S.sldg_no , T.trty_key = S.trty_key , T.touch_id = S.touch_id , T.sldg_first_adj_dt = S.sldg_first_adj_dt , T.sldg_final_adj_dt = S.sldg_final_adj_dt , T.touch_dt = S.touch_dt 
, T.credit_attach_pt = S.credit_attach_pt , T.deficit_attach_pt = S.deficit_attach_pt , T.sldg_comm1_pct = S.sldg_comm1_pct , T.sldg_comm2_pct = S.sldg_comm2_pct 
, T.sldg_comm3_pct = S.sldg_comm3_pct , T.sldg_lrat1 = S.sldg_lrat1 , T.ibnr_factor_42 = S.ibnr_factor_42 , T.ibnr_factor_6 = S.ibnr_factor_6 , T.ibnr_factor_12 = S.ibnr_factor_12 , T.ibnr_factor_18 = S.ibnr_factor_18 , T.ibnr_factor_24 = S.ibnr_factor_24 , T.ibnr_factor_30 = S.ibnr_factor_30 , T.ibnr_factor_36 = S.ibnr_factor_36 , T.sldg_prov_comm = S.sldg_prov_comm , T.sldg_pivot1_comm = S.sldg_pivot1_comm , T.sldg_pivot2_comm = S.sldg_pivot2_comm , T.sldg_pivot1_lrat = S.sldg_pivot1_lrat , T.sldg_pivot2_lrat = S.sldg_pivot2_lrat , T.ibnr_factor_0 = S.ibnr_factor_0 , T.sldg_lrat2 = S.sldg_lrat2 , T.sldg_lrat3 = S.sldg_lrat3 , T.sldg_max_comm = S.sldg_max_comm , T.sldg_max_lrat = S.sldg_max_lrat , T.sldg_min_comm = S.sldg_min_comm , T.sldg_min_lrat = S.sldg_min_lrat 
, T.comm_type_flg = S.comm_type_flg , T.sldg_adj_freq_cd = S.sldg_adj_freq_cd , T.sldg_prem_basis_cd = S.sldg_prem_basis_cd 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(sldg_comm_key , acq_key , credit_carry_fwd , deficit_carry_fwd , sldg_no , trty_key , touch_id , sldg_first_adj_dt , sldg_final_adj_dt , touch_dt 
, credit_attach_pt , deficit_attach_pt , sldg_comm1_pct , sldg_comm2_pct 
, sldg_comm3_pct , sldg_lrat1 , ibnr_factor_42 , ibnr_factor_6 , ibnr_factor_12 , ibnr_factor_18 , ibnr_factor_24 , ibnr_factor_30 , ibnr_factor_36 , sldg_prov_comm , sldg_pivot1_comm , sldg_pivot2_comm , sldg_pivot1_lrat , sldg_pivot2_lrat , ibnr_factor_0 , sldg_lrat2 , sldg_lrat3 , sldg_max_comm , sldg_max_lrat , sldg_min_comm , sldg_min_lrat 
, comm_type_flg , sldg_adj_freq_cd , sldg_prem_basis_cd )
	VALUES
		(S.sldg_comm_key , S.acq_key , S.credit_carry_fwd , S.deficit_carry_fwd , S.sldg_no , S.trty_key , S.touch_id , S.sldg_first_adj_dt , S.sldg_final_adj_dt , S.touch_dt 
, S.credit_attach_pt , S.deficit_attach_pt , S.sldg_comm1_pct , S.sldg_comm2_pct 
, S.sldg_comm3_pct , S.sldg_lrat1 , S.ibnr_factor_42 , S.ibnr_factor_6 , S.ibnr_factor_12 , S.ibnr_factor_18 , S.ibnr_factor_24 , S.ibnr_factor_30 , S.ibnr_factor_36 , S.sldg_prov_comm , S.sldg_pivot1_comm , S.sldg_pivot2_comm , S.sldg_pivot1_lrat , S.sldg_pivot2_lrat , S.ibnr_factor_0 , S.sldg_lrat2 , S.sldg_lrat3 , S.sldg_max_comm , S.sldg_max_lrat , S.sldg_min_comm , S.sldg_min_lrat 
, S.comm_type_flg , S.sldg_adj_freq_cd , S.sldg_prem_basis_cd ) ;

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
