-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_RT_MIS_EXP_RATING_DETAILS


CREATE PROCEDURE ca.[usp_load_RT_MIS_EXP_RATING_DETAILS]
AS	
	/*****************************************************************************
	**		Name:	 
	**		Desc:	
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		?			?					Initial Version
	**		2021-06-29	Colin Daley			Adding to ETL Controller
	**
	******************************************************************************/

SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SET NOCOUNT ON;

-- SET ANSI_WARNINGS OFF 
DECLARE @vs_process_name VARCHAR(100),
	@vn_last_processed_event_id BIGINT,
	@vn_max_event_id BIGINT,
	@vdt_process_start_datetime DATETIME,
	@vdt_process_end_datetime DATETIME,
	@vn_rows_processed BIGINT,
	@vdt_data_datetime DATETIME,
	@vs_user_message VARCHAR(8000),
	@vn_error INT,
	@vn_error_severity INT,
	@vn_error_state INT,
	@vs_object_name VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY
	BEGIN TRANSACTION;

    BEGIN
        DELETE  t
        FROM    ca.RT_MIS_EXP_RATING_DETAILS t
                INNER JOIN ca.STG_RT_MIS_EXP_RATING_DETAILS s ON s.ENTITY_REFERENCE = t.ENTITY_REFERENCE

        INSERT  INTO ca.RT_MIS_EXP_RATING_DETAILS
                ( GID ,
                  ENTITY_TYPE ,
                  ADD_ENTITY_TYPE ,
                  MOD_ENTITY_TYPE ,
                  DEL_ENTITY_TYPE ,
                  ENTITY_REFERENCE ,
                  FK_COLUMN_NAME ,
                  FK_COLUMN_VALUE ,
                  ADD_ENTITY_REFERENCE ,
                  MOD_ENTITY_REFERENCE ,
                  DEL_ENTITY_REFERENCE ,
                  ENTITY_STATUS ,
                  ENTITY_IS_LOCKED ,
                  ID ,
                  DATE_CREATED ,
                  USER_CREATED ,
                  DATE_MODIFIED ,
                  USER_MODIFIED ,
                  DATE_DELETED ,
                  AUDIT_FLAG ,
                  LIAB_EXP_RATING ,
                  PHY_DAM_EXP_RATING ,
                  GL_EXP_RATING ,
                  CRIME_EXP_RATING ,
                  FIDELITY_EXP_RATING ,
                  DES ,
                  HEADING_LIAB_EXP_RATING ,
                  EXPECTED_LOSS_RATIO ,
                  EXPECTED_LOSS_RAT_PREM_OPS ,
                  EXPECTED_LOSS_RAT_PRODUCTS ,
                  ANN_BASIC_LIMITS_COMP_PREM ,
                  EXPECTED_EXP_RATIO ,
                  MAXIMUM_SINGLE_LOSS ,
                  CREDIBILITY_FACTOR ,
                  ANN_LIMITS_COMP_LOSS_COST ,
                  TOT_COMP_SUBJ_LOSS_COST ,
                  TOT_LOSS ,
                  TOT_ADJ_FOR_LOSS ,
                  TOT_INCLUDABLE_LOSS ,
                  ADJ_EXPERIENCE_RATIO ,
                  EXPERIENCE_FACTOR ,
                  OVERRIDE_EXPERIENCE_FACTOR ,
                  OVERRIDE_REASON_TEXT ,
                  ANN_LMTS_COMP_LC_PREM_OPS ,
                  ANN_LMTS_COMP_LC_PROD ,
                  APPLY_EXP_VAR_FACTOR ,
                  ACTUAL_ELR_FOR_RISK ,
                  EXP_VAR_FACTOR ,
                  EXP_VALIDATION_MSG_LP ,
                  EXP_VALIDATION_MESSAGE ,
                  HEADING_EXP_RAT ,
                  NO_CLAIMS ,
                  SYS_CALC_EXPERIENCE_FTR ,
                  NUMBER_OF_LOSSES ,
                  LBL_EXPIRED_LOSSES ,
                  MSG_EXPIRED_LOSSES ,
                  LBL_MESSAGE ,
                  OVERIDE_EXP_FACTOR_CHKBX
                )
                SELECT  GID ,
                        ENTITY_TYPE ,
                        ADD_ENTITY_TYPE ,
                        MOD_ENTITY_TYPE ,
                        DEL_ENTITY_TYPE ,
                        ENTITY_REFERENCE ,
                        FK_COLUMN_NAME ,
                        FK_COLUMN_VALUE ,
                        ADD_ENTITY_REFERENCE ,
                        MOD_ENTITY_REFERENCE ,
                        DEL_ENTITY_REFERENCE ,
                        ENTITY_STATUS ,
                        ENTITY_IS_LOCKED ,
                        ID ,
                        DATE_CREATED ,
                        USER_CREATED ,
                        DATE_MODIFIED ,
                        USER_MODIFIED ,
                        DATE_DELETED ,
                        AUDIT_FLAG ,
                        LIAB_EXP_RATING ,
                        PHY_DAM_EXP_RATING ,
                        GL_EXP_RATING ,
                        CRIME_EXP_RATING ,
                        FIDELITY_EXP_RATING ,
                        DES ,
                        HEADING_LIAB_EXP_RATING ,
                        EXPECTED_LOSS_RATIO ,
                        EXPECTED_LOSS_RAT_PREM_OPS ,
                        EXPECTED_LOSS_RAT_PRODUCTS ,
                        ANN_BASIC_LIMITS_COMP_PREM ,
                        EXPECTED_EXP_RATIO ,
                        MAXIMUM_SINGLE_LOSS ,
                        CREDIBILITY_FACTOR ,
                        ANN_LIMITS_COMP_LOSS_COST ,
                        TOT_COMP_SUBJ_LOSS_COST ,
                        TOT_LOSS ,
                        TOT_ADJ_FOR_LOSS ,
                        TOT_INCLUDABLE_LOSS ,
                        ADJ_EXPERIENCE_RATIO ,
                        EXPERIENCE_FACTOR ,
                        OVERRIDE_EXPERIENCE_FACTOR ,
                        OVERRIDE_REASON_TEXT ,
                        ANN_LMTS_COMP_LC_PREM_OPS ,
                        ANN_LMTS_COMP_LC_PROD ,
                        APPLY_EXP_VAR_FACTOR ,
                        ACTUAL_ELR_FOR_RISK ,
                        EXP_VAR_FACTOR ,
                        EXP_VALIDATION_MSG_LP ,
                        EXP_VALIDATION_MESSAGE ,
                        HEADING_EXP_RAT ,
                        NO_CLAIMS ,
                        SYS_CALC_EXPERIENCE_FTR ,
                        NUMBER_OF_LOSSES ,
                        LBL_EXPIRED_LOSSES ,
                        MSG_EXPIRED_LOSSES ,
                        LBL_MESSAGE ,
                        OVERIDE_EXP_FACTOR_CHKBX
                FROM    ca.STG_RT_MIS_EXP_RATING_DETAILS

    END
		
	/*Gather info for etl_controller*/
	SET @vn_rows_processed = ROWCOUNT_BIG();
	SET @vn_last_processed_event_id = SCOPE_IDENTITY();
	SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

	SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

	SELECT @vdt_data_datetime = (
			SELECT sql_date
			FROM ETL.dbo.day
			WHERE today = 1
			);

	/*Update etl_controller:*/
	EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
		@pn_rows_processed = @vn_rows_processed,
		@pdt_data_datetime = @vdt_data_datetime,
		@pdt_process_start_datetime = @vdt_process_start_datetime,
		@pdt_process_end_datetime = @vdt_process_end_datetime,
		@pn_error_number = @vn_error,
		@ps_comment = NULL,
		@pn_max_processed_event_id = @vn_max_event_id;

	COMMIT TRANSACTION;
END TRY

BEGIN CATCH
	IF @@TRANCOUNT > 0
	BEGIN
		ROLLBACK TRANSACTION;
	END;

	SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
	SET @vs_user_message = 'Error: Loading destination_table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.';

	/*Update etl_controller:*/
	EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
		@pn_rows_processed = @vn_rows_processed,
		@pdt_process_start_datetime = @vdt_process_start_datetime,
		@pdt_data_datetime = @vdt_data_datetime,
		@pdt_process_end_datetime = @vdt_process_end_datetime,
		@pn_error_number = @vn_error,
		@ps_comment = @vs_user_message,
		@pn_max_processed_event_id = @vn_max_event_id;

	/*Log error in error_log table */
	EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
		@object_name = @vs_object_name,
		@user_message = @vs_user_message,
		@status = 0,
		@remedy = 'Contact EDW team';

	/*Raise error to SQL Agent*/
	SET @vs_user_message = ERROR_MESSAGE();
	SET @vn_error_severity = ERROR_SEVERITY();
	SET @vn_error_state = ERROR_STATE();

	RAISERROR (
			@vs_user_message,
			@vn_error_severity,
			@vn_error_state
			);
END CATCH; 
