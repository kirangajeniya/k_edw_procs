-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_MIS_COVERAGES_CA


CREATE PROCEDURE ca.[usp_load_MIS_COVERAGES_CA]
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

    DELETE  t
    FROM    ca.MIS_COVERAGES_CA t
            INNER JOIN ca.STG_MIS_COVERAGES_CA s ON s.MCO_CA_POLICY_REFERENCE = t.MCO_CA_POLICY_REFERENCE

    INSERT  INTO ca.MIS_COVERAGES_CA
            ( MCO_CA_POLICY_REFERENCE ,
              MCO_CA_COVERAGE_PART_REFERENCE ,
              MCO_CA_RISK_REFERENCE ,
              MCO_CA_COVERAGE_REFERENCE ,
              MCO_CA_AGE_GROUP ,
              MCO_CA_PRICE_BRACKET ,
              MCO_CA_ZONE_RATING_CODE ,
              MCO_CA_LIMIT_ID ,
              MCO_CA_BI_CSL_LIMIT_CODE ,
              MCO_CA_PD_LIMIT_CODE ,
              MCO_CA_AGGREGATE_LIMIT_CODE ,
              MCO_CA_MISC_LIMIT_CODE ,
              MCO_CA_EACH_PERSON_LIMIT ,
              MCO_CA_EACH_ACCIDENT_LIMIT ,
              MCO_CA_PROPERTY_DAMAGE_LIMIT ,
              MCO_CA_AGGREGATE_LIMIT ,
              MCO_CA_MISCELLANEOUS_LIMIT ,
              MCO_CA_VALUE_PER_RATING_UNIT ,
              MCO_CA_WORKLOSS_LIMIT ,
              MCO_CA_COVERED_BY_WORKCOMP ,
              MCO_CA_OPERATED_BY_EMPLOYEE ,
              MCO_CA_ADDED_PIP_LIMIT ,
              MCO_CA_FORM_ID ,
              MCO_CA_STATED_AMOUNT_ID ,
              MCO_CA_TOTAL_NUMBER_OF_UNITS ,
              MCO_CA_STACKING_INDICATOR ,
              MCO_CA_NO_FAULT_INDICATOR ,
              MCO_CA_PERIL_DESCRIPTION ,
              MCO_CA_COST_OF_HIRE ,
              MCO_CA_NUMBER_OF_EMPLOYEES ,
              MCO_CA_NUMBER_OF_DAYS ,
              MCO_CA_UNDERINSURED_PD_IND ,
              MCO_CA_COVER_INDIVIDUAL_EMPL ,
              MCO_CA_NUMBER_OF_PARTNERS ,
              MCO_CA_ANTI_THEFT_DEVICE_CODE ,
              MCO_CA_TOTAL_RATING_UNITS ,
              MCO_CA_LIAB_MAN_FTR ,
              MCO_CA_PHY_DAM_MAN_FTR ,
              MCO_CA_NUMBER_OF_PLATES ,
              MCO_CA_AUXILLARY_FACTOR ,
              MCO_CA_SECONDARY_RATING_FACTOR ,
              MCO_CA_FLEET_FACTOR ,
              MCO_CA_LIAB_DED_TYPE ,
              MCO_CA_CONS_COMP_DEF_EACH_SUIT ,
              MCO_CA_CONS_COMP_DEF_AGGREGATE ,
              MCO_CA_ONE_YR_PRIOR_ACTS_LIMIT ,
              MCO_CA_YEAR_OPT ,
              MCO_CA_EMP_BEN_LIAB_PCT ,
              MCO_CA_ENDORSEMENT_IND ,
              MCO_CA_CHILD_TRAN_PREMIUM ,
              MCO_CA_CHILD_REPORT_COVERAGE 
            )
            SELECT  MCO_CA_POLICY_REFERENCE ,
                    MCO_CA_COVERAGE_PART_REFERENCE ,
                    MCO_CA_RISK_REFERENCE ,
                    MCO_CA_COVERAGE_REFERENCE ,
                    MCO_CA_AGE_GROUP ,
                    MCO_CA_PRICE_BRACKET ,
                    MCO_CA_ZONE_RATING_CODE ,
                    MCO_CA_LIMIT_ID ,
                    MCO_CA_BI_CSL_LIMIT_CODE ,
                    MCO_CA_PD_LIMIT_CODE ,
                    MCO_CA_AGGREGATE_LIMIT_CODE ,
                    MCO_CA_MISC_LIMIT_CODE ,
                    MCO_CA_EACH_PERSON_LIMIT ,
                    MCO_CA_EACH_ACCIDENT_LIMIT ,
                    MCO_CA_PROPERTY_DAMAGE_LIMIT ,
                    MCO_CA_AGGREGATE_LIMIT ,
                    MCO_CA_MISCELLANEOUS_LIMIT ,
                    MCO_CA_VALUE_PER_RATING_UNIT ,
                    MCO_CA_WORKLOSS_LIMIT ,
                    MCO_CA_COVERED_BY_WORKCOMP ,
                    MCO_CA_OPERATED_BY_EMPLOYEE ,
                    MCO_CA_ADDED_PIP_LIMIT ,
                    MCO_CA_FORM_ID ,
                    MCO_CA_STATED_AMOUNT_ID ,
                    MCO_CA_TOTAL_NUMBER_OF_UNITS ,
                    MCO_CA_STACKING_INDICATOR ,
                    MCO_CA_NO_FAULT_INDICATOR ,
                    MCO_CA_PERIL_DESCRIPTION ,
                    MCO_CA_COST_OF_HIRE ,
                    MCO_CA_NUMBER_OF_EMPLOYEES ,
                    MCO_CA_NUMBER_OF_DAYS ,
                    MCO_CA_UNDERINSURED_PD_IND ,
                    MCO_CA_COVER_INDIVIDUAL_EMPL ,
                    MCO_CA_NUMBER_OF_PARTNERS ,
                    MCO_CA_ANTI_THEFT_DEVICE_CODE ,
                    MCO_CA_TOTAL_RATING_UNITS ,
                    MCO_CA_LIAB_MAN_FTR ,
                    MCO_CA_PHY_DAM_MAN_FTR ,
                    MCO_CA_NUMBER_OF_PLATES ,
                    MCO_CA_AUXILLARY_FACTOR ,
                    MCO_CA_SECONDARY_RATING_FACTOR ,
                    MCO_CA_FLEET_FACTOR ,
                    MCO_CA_LIAB_DED_TYPE ,
                    MCO_CA_CONS_COMP_DEF_EACH_SUIT ,
                    MCO_CA_CONS_COMP_DEF_AGGREGATE ,
                    MCO_CA_ONE_YR_PRIOR_ACTS_LIMIT ,
                    MCO_CA_YEAR_OPT ,
                    MCO_CA_EMP_BEN_LIAB_PCT ,
                    MCO_CA_ENDORSEMENT_IND ,
                    MCO_CA_CHILD_TRAN_PREMIUM ,
                    MCO_CA_CHILD_REPORT_COVERAGE 
            FROM    ca.STG_MIS_COVERAGES_CA 	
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