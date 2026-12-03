-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_trty_pft_comm

CREATE PROC tirs.load_trty_pft_comm

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.trty_pft_comm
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
SET @v_process_name = 'load_trty_pft_comm'
SET @v_source_name = 'AW_STG.tirs.trty_pft_comm'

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

MERGE AW_SRC.tirs.trty_pft_comm AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.trty_pft_comm s1 INNER JOIN 
		( SELECT pft_comm_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.trty_pft_comm
		 GROUP BY pft_comm_key ) s2 
		 ON s1.pft_comm_key = s2.pft_comm_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.pft_comm_key = S.pft_comm_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.pft_comm_key = S.pft_comm_key , T.acq_key = S.acq_key , T.carry_fwd_cr_idx = S.carry_fwd_cr_idx , T.carry_fwd_dr_idx = S.carry_fwd_dr_idx , T.mgt_xpns1_base_cd = S.mgt_xpns1_base_cd , T.mgt_xpns2_base_cd = S.mgt_xpns2_base_cd , T.mgt_xpns3_base_cd = S.mgt_xpns3_base_cd , T.mgt_xpns4_base_cd = S.mgt_xpns4_base_cd , T.trty_key = S.trty_key , T.touch_id = S.touch_id , T.pft_beg_block_dt = S.pft_beg_block_dt , T.pft_end_block_dt = S.pft_end_block_dt 
, T.pft_first_adj_dt = S.pft_first_adj_dt , T.pft_final_adj_dt = S.pft_final_adj_dt , T.touch_dt = S.touch_dt , T.mgt_xpns1_pct = S.mgt_xpns1_pct , T.mgt_xpns2_pct = S.mgt_xpns2_pct , T.mgt_xpns3_pct = S.mgt_xpns3_pct 
, T.mgt_xpns4_pct = S.mgt_xpns4_pct , T.pft_comm1_pct = S.pft_comm1_pct , T.pft_comm2_pct = S.pft_comm2_pct , T.pft_comm3_pct = S.pft_comm3_pct , T.pft_comm4_pct = S.pft_comm4_pct , T.pft_adj_freq_cd = S.pft_adj_freq_cd , T.pft_comm_type_flg = S.pft_comm_type_flg 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(pft_comm_key , acq_key , carry_fwd_cr_idx , carry_fwd_dr_idx , mgt_xpns1_base_cd , mgt_xpns2_base_cd , mgt_xpns3_base_cd , mgt_xpns4_base_cd , trty_key , touch_id , pft_beg_block_dt , pft_end_block_dt 
, pft_first_adj_dt , pft_final_adj_dt , touch_dt , mgt_xpns1_pct , mgt_xpns2_pct , mgt_xpns3_pct 
, mgt_xpns4_pct , pft_comm1_pct , pft_comm2_pct , pft_comm3_pct , pft_comm4_pct , pft_adj_freq_cd , pft_comm_type_flg )
	VALUES
		(S.pft_comm_key , S.acq_key , S.carry_fwd_cr_idx , S.carry_fwd_dr_idx , S.mgt_xpns1_base_cd , S.mgt_xpns2_base_cd , S.mgt_xpns3_base_cd , S.mgt_xpns4_base_cd , S.trty_key , S.touch_id , S.pft_beg_block_dt , S.pft_end_block_dt 
, S.pft_first_adj_dt , S.pft_final_adj_dt , S.touch_dt , S.mgt_xpns1_pct , S.mgt_xpns2_pct , S.mgt_xpns3_pct 
, S.mgt_xpns4_pct , S.pft_comm1_pct , S.pft_comm2_pct , S.pft_comm3_pct , S.pft_comm4_pct , S.pft_adj_freq_cd , S.pft_comm_type_flg ) ;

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
