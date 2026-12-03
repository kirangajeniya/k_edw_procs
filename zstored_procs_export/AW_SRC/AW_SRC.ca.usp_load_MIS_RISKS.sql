-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_MIS_RISKS


CREATE PROCEDURE ca.[usp_load_MIS_RISKS]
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
    FROM    ca.MIS_RISKS t
            INNER JOIN ca.STG_MIS_RISKS s ON s.MRI_POLICY_REFERENCE = t.MRI_POLICY_REFERENCE

    INSERT  INTO ca.MIS_RISKS
            ( MRI_POLICY_REFERENCE
, MRI_COVERAGE_PART_REFERENCE
, MRI_RISK_REFERENCE
, MRI_REVISION_NUMBER
, MRI_RISK_UNIT_NUMBER
, MRI_RISK_UNIT_TYPE
, MRI_RISK_UNIT_SUB_TYPE
, MRI_ENDORSEMENT_STATUS
, MRI_FULL_TERM_FACTOR
, MRI_TRANSACTION_FACTOR
, MRI_ANNUAL_PREMIUM
, MRI_FULL_TERM_PREMIUM
, MRI_TRANSACTION_PREMIUM
, MRI_TAX_DESCRIPTION
, MRI_COMMISSIONABLE_PREMIUM
, MRI_CLASS
, MRI_ZIP
, MRI_COUNTY
, MRI_TERRITORY
, MRI_RISK_STATE
, MRI_TAX_CODE
, MRI_STANDARD_INDUSTRY_CODE
, MRI_RATING_PLAN
, MRI_RATING_PLAN_TYPE
, MRI_MUNICIPAL_CODE
, MRI_CITY_CODE
, MRI_PROGRAM_DESC
, MRI_TERRITORY_DESCRIPTION
, MRI_COUNTY_DESCRIPTION
, MRI_CITY_DESCRIPTION
, MRI_MUNICIPAL_DESCRIPTION
, MRI_AUDIT_PERIOD
, MRI_RISK_LOCATION_CODE
, MRI_RISK_LOCATION_CODE_DESC
, MRI_TELEPHONE_NUMBER
, MRI_EMAIL_ADDRESS
, MRI_RETROACTIVE_DATE
, MRI_CLAIMS_MADE_YEAR
, MRI_EXT_REPORTING_PERIOD
, MRI_LOCATION_CODE
, MRI_NY_FREE_TRADE_ZONE_IND
, MRI_COMP_RATE_GROUP
, MRI_DEFENSE_OUTSIDE_LIMIT
, MRI_NYFTZ_CLASS_CODE
, MRI_NYFTZ_CLASS_NUMBER
, MRI_NYFTZ_CLASS_DESCRIPTION
, MRI_DRG_IND
, MRI_IRS_IND
, MRI_GEO_REF_ID
, MRI_OPERATION_TYPE
, MRI_OPERATION_TYPE_DESCRIPTION
, MRI_DATE_CREATED
, MRI_DATE_MODIFIED
, MRI_RETRO_CODE
, MRI_RETRO_FACTOR
            )
            SELECT  MRI_POLICY_REFERENCE
, MRI_COVERAGE_PART_REFERENCE
, MRI_RISK_REFERENCE
, MRI_REVISION_NUMBER
, MRI_RISK_UNIT_NUMBER
, MRI_RISK_UNIT_TYPE
, MRI_RISK_UNIT_SUB_TYPE
, MRI_ENDORSEMENT_STATUS
, MRI_FULL_TERM_FACTOR
, MRI_TRANSACTION_FACTOR
, MRI_ANNUAL_PREMIUM
, MRI_FULL_TERM_PREMIUM
, MRI_TRANSACTION_PREMIUM
, MRI_TAX_DESCRIPTION
, MRI_COMMISSIONABLE_PREMIUM
, MRI_CLASS
, MRI_ZIP
, MRI_COUNTY
, MRI_TERRITORY
, MRI_RISK_STATE
, MRI_TAX_CODE
, MRI_STANDARD_INDUSTRY_CODE
, MRI_RATING_PLAN
, MRI_RATING_PLAN_TYPE
, MRI_MUNICIPAL_CODE
, MRI_CITY_CODE
, MRI_PROGRAM_DESC
, MRI_TERRITORY_DESCRIPTION
, MRI_COUNTY_DESCRIPTION
, MRI_CITY_DESCRIPTION
, MRI_MUNICIPAL_DESCRIPTION
, MRI_AUDIT_PERIOD
, MRI_RISK_LOCATION_CODE
, MRI_RISK_LOCATION_CODE_DESC
, MRI_TELEPHONE_NUMBER
, MRI_EMAIL_ADDRESS
, MRI_RETROACTIVE_DATE
, MRI_CLAIMS_MADE_YEAR
, MRI_EXT_REPORTING_PERIOD
, MRI_LOCATION_CODE
, MRI_NY_FREE_TRADE_ZONE_IND
, MRI_COMP_RATE_GROUP
, MRI_DEFENSE_OUTSIDE_LIMIT
, MRI_NYFTZ_CLASS_CODE
, MRI_NYFTZ_CLASS_NUMBER
, MRI_NYFTZ_CLASS_DESCRIPTION
, MRI_DRG_IND
, MRI_IRS_IND
, MRI_GEO_REF_ID
, MRI_OPERATION_TYPE
, MRI_OPERATION_TYPE_DESCRIPTION
, MRI_DATE_CREATED
, MRI_DATE_MODIFIED
, MRI_RETRO_CODE
, MRI_RETRO_FACTOR
            FROM ca.STG_MIS_RISKS 	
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