-- Database: AW_SRC
-- Schema: tirs
-- Procedure: load_trty_life_acturial

CREATE PROC tirs.load_trty_life_acturial

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Loads AW_SRC.tirs.trty_life_acturial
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
SET @v_process_name = 'load_trty_life_acturial'
SET @v_source_name = 'AW_STG.tirs.trty_life_acturial'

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

MERGE AW_SRC.tirs.trty_life_acturial AS T
	USING
	( SELECT s1.* 
		FROM AW_STG.tirs.trty_life_acturial s1 INNER JOIN 
		( SELECT trty_key  , MAX(touch_dt) as touch_dt FROM AW_STG.tirs.trty_life_acturial
		 GROUP BY trty_key ) s2 
		 ON s1.trty_key = s2.trty_key AND s1.touch_dt = s2.touch_dt
		) AS S 
ON (T.trty_key = S.trty_key)
WHEN MATCHED AND T.touch_dt != S.touch_dt
THEN UPDATE
	SET 
T.trty_key = S.trty_key , T.lapse_rate_years = S.lapse_rate_years , T.touch_id = S.touch_id , T.touch_dt = S.touch_dt , T.interest_rate_p = S.interest_rate_p , T.interest_rate_s = S.interest_rate_s , T.interest_rate_r = S.interest_rate_r , T.risk_disc_rate_p = S.risk_disc_rate_p , T.risk_disc_rate_s = S.risk_disc_rate_s , T.risk_disc_rate_r = S.risk_disc_rate_r , T.profit_loading_p = S.profit_loading_p , T.profit_loading_s = S.profit_loading_s 
, T.profit_loading_r = S.profit_loading_r , T.irr_p = S.irr_p , T.financing_amount = S.financing_amount , T.expenses_pct_p = S.expenses_pct_p , T.expenses_pct_s = S.expenses_pct_s , T.expenses_pct_r = S.expenses_pct_r , T.expenses_fixed_p = S.expenses_fixed_p , T.expenses_fixed_s = S.expenses_fixed_s , T.expenses_fixed_r = S.expenses_fixed_r , T.dread_adjust_a_r = S.dread_adjust_a_r , T.dread_adjust_k_r = S.dread_adjust_k_r , T.dread_adjust_b_r = S.dread_adjust_b_r , T.dread_sel_disc_p = S.dread_sel_disc_p , T.dread_sel_disc_s = S.dread_sel_disc_s 
, T.dread_sel_disc_r = S.dread_sel_disc_r , T.dread_adjust_a_p = S.dread_adjust_a_p 
, T.dread_adjust_k_p = S.dread_adjust_k_p , T.dread_adjust_b_p = S.dread_adjust_b_p , T.dread_adjust_a_s = S.dread_adjust_a_s , T.dread_adjust_k_s = S.dread_adjust_k_s , T.dread_adjust_b_s = S.dread_adjust_b_s , T.mobid_adjust_a_r = S.mobid_adjust_a_r , T.mobid_adjust_k_r = S.mobid_adjust_k_r , T.mobid_adjust_b_r = S.mobid_adjust_b_r , T.mobid_sel_disc_p = S.mobid_sel_disc_p , T.mobid_sel_disc_s = S.mobid_sel_disc_s , T.mobid_sel_disc_r = S.mobid_sel_disc_r , T.mobid_adjust_a_p = S.mobid_adjust_a_p , T.mobid_adjust_k_p = S.mobid_adjust_k_p , T.mobid_adjust_b_p = S.mobid_adjust_b_p , T.mobid_adjust_a_s = S.mobid_adjust_a_s , T.mobid_adjust_k_s = S.mobid_adjust_k_s , T.mobid_adjust_b_s = S.mobid_adjust_b_s 
, T.mort_adjust_a_r = S.mort_adjust_a_r , T.mort_adjust_k_r = S.mort_adjust_k_r , T.mort_adjust_b_r = S.mort_adjust_b_r , T.mort_sel_disc_p = S.mort_sel_disc_p , T.mort_sel_disc_s = S.mort_sel_disc_s 
, T.mort_sel_disc_r = S.mort_sel_disc_r , T.mort_adjust_a_p = S.mort_adjust_a_p 
, T.mort_adjust_k_p = S.mort_adjust_k_p , T.mort_adjust_b_p = S.mort_adjust_b_p , T.mort_adjust_a_s = S.mort_adjust_a_s , T.mort_adjust_k_s = S.mort_adjust_k_s , T.mort_adjust_b_s = S.mort_adjust_b_s , T.financing_rate_p = S.financing_rate_p , T.financing_rate_s = S.financing_rate_s , T.financing_rate_r = S.financing_rate_r 
, T.inflation_p = S.inflation_p , T.inflation_s = S.inflation_s , T.inflation_r = S.inflation_r , T.financing_text_p = S.financing_text_p , T.financing_text_s = S.financing_text_s , T.financing_text_r = S.financing_text_r , T.mort_table_p = S.mort_table_p , T.mort_table_s = S.mort_table_s , T.mort_table_r = S.mort_table_r , T.financing_curr_cd = S.financing_curr_cd , T.mobid_table_p = S.mobid_table_p , T.mobid_table_s = S.mobid_table_s , T.mobid_table_r = S.mobid_table_r , T.dread_disease_p = S.dread_disease_p , T.dread_disease_s = S.dread_disease_s , T.dread_disease_r = S.dread_disease_r 
WHEN NOT MATCHED BY TARGET 
THEN 
	INSERT 
		(trty_key , lapse_rate_years , touch_id , touch_dt , interest_rate_p , interest_rate_s , interest_rate_r , risk_disc_rate_p , risk_disc_rate_s , risk_disc_rate_r , profit_loading_p , profit_loading_s 
, profit_loading_r , irr_p , financing_amount , expenses_pct_p , expenses_pct_s , expenses_pct_r , expenses_fixed_p , expenses_fixed_s , expenses_fixed_r , dread_adjust_a_r , dread_adjust_k_r , dread_adjust_b_r , dread_sel_disc_p , dread_sel_disc_s 
, dread_sel_disc_r , dread_adjust_a_p 
, dread_adjust_k_p , dread_adjust_b_p , dread_adjust_a_s , dread_adjust_k_s , dread_adjust_b_s , mobid_adjust_a_r , mobid_adjust_k_r , mobid_adjust_b_r , mobid_sel_disc_p , mobid_sel_disc_s , mobid_sel_disc_r , mobid_adjust_a_p , mobid_adjust_k_p , mobid_adjust_b_p , mobid_adjust_a_s , mobid_adjust_k_s , mobid_adjust_b_s 
, mort_adjust_a_r , mort_adjust_k_r , mort_adjust_b_r , mort_sel_disc_p , mort_sel_disc_s 
, mort_sel_disc_r , mort_adjust_a_p 
, mort_adjust_k_p , mort_adjust_b_p , mort_adjust_a_s , mort_adjust_k_s , mort_adjust_b_s , financing_rate_p , financing_rate_s , financing_rate_r 
, inflation_p , inflation_s , inflation_r , financing_text_p , financing_text_s , financing_text_r , mort_table_p , mort_table_s , mort_table_r , financing_curr_cd , mobid_table_p , mobid_table_s , mobid_table_r , dread_disease_p , dread_disease_s , dread_disease_r )
	VALUES
		(S.trty_key , S.lapse_rate_years , S.touch_id , S.touch_dt , S.interest_rate_p , S.interest_rate_s , S.interest_rate_r , S.risk_disc_rate_p , S.risk_disc_rate_s , S.risk_disc_rate_r , S.profit_loading_p , S.profit_loading_s 
, S.profit_loading_r , S.irr_p , S.financing_amount , S.expenses_pct_p , S.expenses_pct_s , S.expenses_pct_r , S.expenses_fixed_p , S.expenses_fixed_s , S.expenses_fixed_r , S.dread_adjust_a_r , S.dread_adjust_k_r , S.dread_adjust_b_r , S.dread_sel_disc_p , S.dread_sel_disc_s 
, S.dread_sel_disc_r , S.dread_adjust_a_p 
, S.dread_adjust_k_p , S.dread_adjust_b_p , S.dread_adjust_a_s , S.dread_adjust_k_s , S.dread_adjust_b_s , S.mobid_adjust_a_r , S.mobid_adjust_k_r , S.mobid_adjust_b_r , S.mobid_sel_disc_p , S.mobid_sel_disc_s , S.mobid_sel_disc_r , S.mobid_adjust_a_p , S.mobid_adjust_k_p , S.mobid_adjust_b_p , S.mobid_adjust_a_s , S.mobid_adjust_k_s , S.mobid_adjust_b_s 
, S.mort_adjust_a_r , S.mort_adjust_k_r , S.mort_adjust_b_r , S.mort_sel_disc_p , S.mort_sel_disc_s 
, S.mort_sel_disc_r , S.mort_adjust_a_p 
, S.mort_adjust_k_p , S.mort_adjust_b_p , S.mort_adjust_a_s , S.mort_adjust_k_s , S.mort_adjust_b_s , S.financing_rate_p , S.financing_rate_s , S.financing_rate_r 
, S.inflation_p , S.inflation_s , S.inflation_r , S.financing_text_p , S.financing_text_s , S.financing_text_r , S.mort_table_p , S.mort_table_s , S.mort_table_r , S.financing_curr_cd , S.mobid_table_p , S.mobid_table_s , S.mobid_table_r , S.dread_disease_p , S.dread_disease_s , S.dread_disease_r ) ;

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
