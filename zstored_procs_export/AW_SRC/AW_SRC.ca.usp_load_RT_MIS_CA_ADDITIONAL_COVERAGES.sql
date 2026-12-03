-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_RT_MIS_CA_ADDITIONAL_COVERAGES


CREATE PROCEDURE ca.[usp_load_RT_MIS_CA_ADDITIONAL_COVERAGES]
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
        FROM    ca.RT_MIS_CA_ADDITIONAL_COVERAGES t
                INNER JOIN ca.STG_RT_MIS_CA_ADDITIONAL_COVERAGES s ON s.ENTITY_REFERENCE = t.ENTITY_REFERENCE

        INSERT  INTO ca.RT_MIS_CA_ADDITIONAL_COVERAGES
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
                  RISK_STATE ,
                  RISK_STATE_STAT_CODE ,
                  RISK_CITY_CODE ,
                  PRODUCT_CODE ,
                  LOB_CODE ,
                  ANNUAL_PREMIUM ,
                  TRANSACTION_PREMIUM ,
                  WRITTEN_PREMIUM ,
                  BALANCE_TO_MINIMUM ,
                  DEPOSIT_PREMIUM ,
                  FULL_TERM_PREMIUM ,
                  TRANS_PREM_NOT_SUB_TO_AUD ,
                  LOB_CA_ADDL_COV ,
                  NAMED_DRIVER_COLLISION ,
                  STATE_BRDEND ,
                  STATE_BROAD_PROD ,
                  DRIVE_AWAY_COLL ,
                  GARAGE_KEEPERS ,
                  FUNGI_BACT_LIAB ,
                  YEAR_2000_LIMITED ,
                  AUTO_BODY_MANU ,
                  DRIVE_AWAY_CONTRACTOR ,
                  DRIVE_OTHER_CAR ,
                  SUPP_BENEFITS ,
                  FELLOW_EMPLOYEE ,
                  FINANCIAL_RESP_FILING ,
                  HIRED_BORROW ,
                  LEASED_WORKERS ,
                  LIMITED_MEXICO ,
                  LOSS_OF_USE_EXP ,
                  NAMED_IND_BROAD_PIP ,
                  NON_OWNED_LIAB ,
                  FUN_DIR_MED_PAY ,
                  POLUTION_LIAB ,
                  REPOSSESSED_AUTO ,
                  REGISTRATION_PLATES ,
                  SILICIA_DUST_LIAB ,
                  TRAILER_INTERCHANGE ,
                  VEHICLE_FILING ,
                  COVERAGE_CODE ,
                  DES ,
                  RATING_FUNCTION ,
                  SEQ ,
                  RATING_FORMULA ,
                  MANUAL_PREMIUM ,
                  TYPE_OF_COVERAGE ,
                  SCHEDULE_MOD ,
                  EXPERIENCE_MOD ,
                  IS_SUB_TO_EXP_RATING ,
                  AUTOS_HELD_FOR_SALE ,
                  GARAGE_KEEPER_SND_REC ,
                  SUPP_SPOUSE_LIAB ,
                  LIAB_OF_MUNICIPLTY ,
                  MUNICIPAL_MUTUAL_AID ,
                  ATTY_FEE ,
                  RISK_TAX_CODE ,
                  RISK_COUNTY_CODE ,
                  COV_DISP_NAME ,
                  CA_EXCL_EXSS_HZRD ,
                  IS_PERSONAL_INJURY ,
                  COMPLETED_OPERATIONS ,
                  YEAR_2000_ENDORSEMENT ,
                  RENTAL_VEHICLE ,
                  LIMITED_POLL_LIAB ,
                  TRUCKERS_IIU_FORM_UIIE ,
                  BUS_AUTO_WRAP ,
                  MANUSCRIPT ,
                  ADDL_INS_WRAP ,
                  MOT_CARR_FILL ,
                  WAIVED_PREMIUM ,
                  WAIVE_INDICATOR ,
                  PREM_COM_RED_FACTOR ,
                  COMMISSIONABLE_PREMIUM ,
                  BROAD_FORM_COMP_OPE ,
                  AUTO_DLR_ERR_OMISSIONS ,
                  GARAGE_WTRCRFT_PHY_DAM ,
                  MULTIPLE_DED_COORDINAT ,
                  BRD_FORM_COPIED ,
                  GKPR_COPIED ,
                  BAWRAP_COPIED ,
                  PICKUP_DELIVERY ,
                  MISC_COVERAGE ,
                  OTH_THAN_COV_AUTO ,
                  PICKUP_DEL_COPIED ,
                  PRIOR_WAIVED_ADJUSTMENT ,
                  IS_COV_MANUALLY_RATED ,
                  COMM_ANNUAL_PREMIUM ,
                  COMM_FULL_TERM_PREM ,
                  IS_COV_PRORATED ,
                  EXTENDTTCA12_FEL ,
                  EXTENDTTCA12_LOSS ,
                  C_HEADING_ADDI_SCH ,
                  C_ADDI_NOTI_CANC ,
                  BUSINESS_INTERRUPTION ,
                  LIAB_BI_PD_LIMIT ,
                  COUNT ,
                  DISPLAY_NAME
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
                        RISK_STATE ,
                        RISK_STATE_STAT_CODE ,
                        RISK_CITY_CODE ,
                        PRODUCT_CODE ,
                        LOB_CODE ,
                        ANNUAL_PREMIUM ,
                        TRANSACTION_PREMIUM ,
                        WRITTEN_PREMIUM ,
                        BALANCE_TO_MINIMUM ,
                        DEPOSIT_PREMIUM ,
                        FULL_TERM_PREMIUM ,
                        TRANS_PREM_NOT_SUB_TO_AUD ,
                        LOB_CA_ADDL_COV ,
                        NAMED_DRIVER_COLLISION ,
                        STATE_BRDEND ,
                        STATE_BROAD_PROD ,
                        DRIVE_AWAY_COLL ,
                        GARAGE_KEEPERS ,
                        FUNGI_BACT_LIAB ,
                        YEAR_2000_LIMITED ,
                        AUTO_BODY_MANU ,
                        DRIVE_AWAY_CONTRACTOR ,
                        DRIVE_OTHER_CAR ,
                        SUPP_BENEFITS ,
                        FELLOW_EMPLOYEE ,
                        FINANCIAL_RESP_FILING ,
                        HIRED_BORROW ,
                        LEASED_WORKERS ,
                        LIMITED_MEXICO ,
                        LOSS_OF_USE_EXP ,
                        NAMED_IND_BROAD_PIP ,
                        NON_OWNED_LIAB ,
                        FUN_DIR_MED_PAY ,
                        POLUTION_LIAB ,
                        REPOSSESSED_AUTO ,
                        REGISTRATION_PLATES ,
                        SILICIA_DUST_LIAB ,
                        TRAILER_INTERCHANGE ,
                        VEHICLE_FILING ,
                        COVERAGE_CODE ,
                        DES ,
                        RATING_FUNCTION ,
                        SEQ ,
                        RATING_FORMULA ,
                        MANUAL_PREMIUM ,
                        TYPE_OF_COVERAGE ,
                        SCHEDULE_MOD ,
                        EXPERIENCE_MOD ,
                        IS_SUB_TO_EXP_RATING ,
                        AUTOS_HELD_FOR_SALE ,
                        GARAGE_KEEPER_SND_REC ,
                        SUPP_SPOUSE_LIAB ,
                        LIAB_OF_MUNICIPLTY ,
                        MUNICIPAL_MUTUAL_AID ,
                        ATTY_FEE ,
                        RISK_TAX_CODE ,
                        RISK_COUNTY_CODE ,
                        COV_DISP_NAME ,
                        CA_EXCL_EXSS_HZRD ,
                        IS_PERSONAL_INJURY ,
                        COMPLETED_OPERATIONS ,
                        YEAR_2000_ENDORSEMENT ,
                        RENTAL_VEHICLE ,
                        LIMITED_POLL_LIAB ,
                        TRUCKERS_IIU_FORM_UIIE ,
                        BUS_AUTO_WRAP ,
                        MANUSCRIPT ,
                        ADDL_INS_WRAP ,
                        MOT_CARR_FILL ,
                        WAIVED_PREMIUM ,
                        WAIVE_INDICATOR ,
                        PREM_COM_RED_FACTOR ,
                        COMMISSIONABLE_PREMIUM ,
                        BROAD_FORM_COMP_OPE ,
                        AUTO_DLR_ERR_OMISSIONS ,
                        GARAGE_WTRCRFT_PHY_DAM ,
                        MULTIPLE_DED_COORDINAT ,
                        BRD_FORM_COPIED ,
                        GKPR_COPIED ,
                        BAWRAP_COPIED ,
                        PICKUP_DELIVERY ,
                        MISC_COVERAGE ,
                        OTH_THAN_COV_AUTO ,
                        PICKUP_DEL_COPIED ,
                        PRIOR_WAIVED_ADJUSTMENT ,
                        IS_COV_MANUALLY_RATED ,
                        COMM_ANNUAL_PREMIUM ,
                        COMM_FULL_TERM_PREM ,
                        IS_COV_PRORATED ,
                        EXTENDTTCA12_FEL ,
                        EXTENDTTCA12_LOSS ,
                        C_HEADING_ADDI_SCH ,
                        C_ADDI_NOTI_CANC ,
                        BUSINESS_INTERRUPTION ,
                        LIAB_BI_PD_LIMIT ,
                        COUNT ,
                        DISPLAY_NAME
                FROM    ca.STG_RT_MIS_CA_ADDITIONAL_COVERAGES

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
