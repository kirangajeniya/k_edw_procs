-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_RISKMGT_KB


CREATE PROCEDURE dbo.usp_load_LOOKUP_RISKMGT_KB
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_RISKMGT_KB
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_RISKMGT_KB.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		01/28/2015	Robert Mc Gonigle  Initial version.
	**                                   Separated each table load out of
	**                                   EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   into individual stored procs in EDW_PREPROD.
	**                                   AccuRev 1210, INC0187529, CCB #4695.
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_RISKMGT_KB

        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_RISKMGT_KB
                ( PLCY_NBR ,
                  KB_SUBID ,
                  POLICY_NUMBER ,
                  POLICY_EFF_DATE ,
                  POLICY_EXP_DATE ,
                  TRX_EFF_DATE ,
                  TRX_PROCESSED_DATE ,
                  POLICY_RETRO_DATE ,
                  TRANSACTION_TYPE ,
                  VOID_IND ,
                  ENDORSEMENT_NUMBER ,
                  CANCEL_TYPE ,
                  END_CANCELLATION_DATE ,
                  END_REASON ,
                  KB_ACCOUNT_ID ,
                  INSURED_NAME ,
                  INSURED_ADDRESS_LINE_1 ,
                  INSURED_ADDRESS_LINE_2 ,
                  INSURED_ADDRESS_LINE_3 ,
                  INSURED_CITY ,
                  INSURED_STATE ,
                  INSURED_ZIP ,
                  INSURED_COUNTY ,
                  PL_PER_CLAIM_LIMIT ,
                  PL_AGGREGATE_LIMIT ,
                  PL_DEDUCTIBLE ,
                  PENDING_LITIGATION ,
                  ATTACHMENT_POINT ,
                  PRIOR_PENDING_LIT_DATE ,
                  GROSS_WRITTEN_PREMIUM ,
                  COMMISSION_PCT ,
                  COMMISSION_AMT ,
                  SURCHARGES ,
                  MISC_TAXES ,
                  MCARE_SURCHARGE ,
                  PATIENT_COMP_SURCHARGE ,
                  TRANSACTION_PREMIUM ,
                  CARRIER ,
                  PRODUCT_CODE ,
                  PROGRAM_CODE ,
                  PROGRAM_EFF_DATE ,
                  PROGRAM_EXP_DATE ,
                  TREATY_ALLOCATION_CODE ,
                  PRIMARY_EXCESS ,
                  STACKED_OVER_POLICY_# ,
                  STACKED_OVER_KB_SUBID ,
                  NUMBER_OF_FACILITIES ,
                  TYPE_OF_ORGANIZATION ,
                  PRODUCER_TYPE ,
                  ACCOUNT_NAICS ,
                  TOTAL_ASSETS ,
                  TOTAL_REVENUE ,
                  MARKET_CAP ,
                  IS_PUBLIC ,
                  NOT_FOR_PROFIT ,
                  DEFENSE_INSIDE_OUTSIDE ,
                  OCCURRENSE_CLAIMS_MADE ,
                  PREMIUM_FINANCED ,
                  AUDITABLE_POLICY ,
                  SURPLUS_LINES_TAX_AGENT_NAME ,
                  SURPLUS_LINES_TAX_AGENCY_NAME ,
                  SURPLUS_LINES_TAX_ADDRESS ,
                  SURPLUS_LINES_TAX_CITY ,
                  SURPLUS_LINES_TAX_STATE ,
                  SURPLUS_LINES_TAX_ZIP ,
                  SURPLUS_LINES_LICENSE_NUM ,
                  SURPLUS_LINES_NJ_TRX_NUM ,
                  SURPLUS_LINES_NH_EMP_NUM ,
                  OPTIONAL_ENDORSEMENT1 ,
                  OPTIONAL_ENDORSEMENT2 ,
                  OPTIONAL_ENDORSEMENT3 ,
                  OPTIONAL_ENDORSEMENT4 ,
                  OPTIONAL_ENDORSEMENT5 ,
                  OPTIONAL_ENDORSEMENT6 ,
                  OPTIONAL_ENDORSEMENT7 ,
                  OPTIONAL_ENDORSEMENT8 ,
                  OPTIONAL_ENDORSEMENT9 ,
                  OPTIONAL_ENDORSEMENT10 ,
                  RISK_MANAGER_CONTACT_NAME ,
                  RISK_MANAGER_EMAIL ,
                  RISK_MANAGER_PHONE ,
                  RISK_MANAGER_FAX ,
                  KB_UNDERWRITER_FNAME ,
                  KB_UNDERWRITER_LNAME ,
                  DARWIN_SUBMISSION_ID ,
                  DARWIN_ACCOUNT_ID ,
                  DRAGON_OBJECT_ID ,
                  TRANSACTION_ID ,
                  USER_SESSION_ID ,
                  TIMESTAMP ,
                  ACCOUNTING_MONTH ,
                  GL_PER_CLAIM_LIMIT ,
                  GL_AGG_LIMIT ,
                  GL_DEDUCTIBLE ,
                  EBL_PER_CLAIM_LIMIT ,
                  EBL_AGG_LIMIT ,
                  EBL_DEDUCTILBE ,
                  SEX_MISCOUNDUCT_PER_CLAIM_LMT ,
                  SEX_MISCOUNDUCT_AGG_LMT ,
                  SEX_MISCOUNDUCT_DED ,
                  DISCIPLINARY_AGG_LIMIT ,
                  DISCIPLINARY_DEDUCTIBLE ,
                  MEDICAL_PAYMENT_AGG_LIMIT ,
                  PROPERTY_DAMAGE_LIMIT ,
                  POLICY_AGG_LIMIT ,
                  TOT_BED_EQUIVALENTS ,
                  EL_ATTACH_PER_CLAIM_LMT ,
                  EL_ATTACH_AGG_LMT ,
                  AL_ATTACH_PER_CLAIM_LMT ,
                  AL_ATTACH_AGG_LMT ,
                  PROGRAM_RETAILER_NAME ,
                  PROGRAM_RETAILER_PHONE ,
                  PROGRAM_AGENCY_NAME
                )
                SELECT  mpd.PLCY_NBR ,
                        rm.KB_SUBID ,
                        rm.POLICY_NUMBER ,
                        rm.POLICY_EFF_DATE ,
                        rm.POLICY_EXP_DATE ,
                        rm.TRX_EFF_DATE ,
                        rm.TRX_PROCESSED_DATE ,
                        rm.POLICY_RETRO_DATE ,
                        rm.TRANSACTION_TYPE ,
                        rm.VOID_IND ,
                        rm.ENDORSEMENT_NUMBER ,
                        rm.CANCEL_TYPE ,
                        rm.END_CANCELLATION_DATE ,
                        rm.END_REASON ,
                        rm.KB_ACCOUNT_ID ,
                        rm.INSURED_NAME ,
                        rm.INSURED_ADDRESS_LINE_1 ,
                        rm.INSURED_ADDRESS_LINE_2 ,
                        rm.INSURED_ADDRESS_LINE_3 ,
                        rm.INSURED_CITY ,
                        rm.INSURED_STATE ,
                        rm.INSURED_ZIP ,
                        rm.INSURED_COUNTY ,
                        rm.PL_PER_CLAIM_LIMIT ,
                        rm.PL_AGGREGATE_LIMIT ,
                        rm.PL_DEDUCTIBLE ,
                        rm.PENDING_LITIGATION ,
                        rm.ATTACHMENT_POINT ,
                        rm.PRIOR_PENDING_LIT_DATE ,
                        rm.GROSS_WRITTEN_PREMIUM ,
                        rm.COMMISSION_PCT ,
                        rm.COMMISSION_AMT ,
                        rm.SURCHARGES ,
                        rm.MISC_TAXES ,
                        rm.MCARE_SURCHARGE ,
                        rm.PATIENT_COMP_SURCHARGE ,
                        rm.TRANSACTION_PREMIUM ,
                        rm.CARRIER ,
                        rm.PRODUCT_CODE ,
                        rm.PROGRAM_CODE ,
                        rm.PROGRAM_EFF_DATE ,
                        rm.PROGRAM_EXP_DATE ,
                        rm.TREATY_ALLOCATION_CODE ,
                        rm.PRIMARY_EXCESS ,
                        rm.STACKED_OVER_POLICY_# ,
                        rm.STACKED_OVER_KB_SUBID ,
                        rm.NUMBER_OF_FACILITIES ,
                        rm.TYPE_OF_ORGANIZATION ,
                        rm.PRODUCER_TYPE ,
                        rm.ACCOUNT_NAICS ,
                        rm.TOTAL_ASSETS ,
                        rm.TOTAL_REVENUE ,
                        rm.MARKET_CAP ,
                        rm.IS_PUBLIC ,
                        rm.NOT_FOR_PROFIT ,
                        rm.DEFENSE_INSIDE_OUTSIDE ,
                        rm.OCCURRENSE_CLAIMS_MADE ,
                        rm.PREMIUM_FINANCED ,
                        rm.AUDITABLE_POLICY ,
                        rm.SURPLUS_LINES_TAX_AGENT_NAME ,
                        rm.SURPLUS_LINES_TAX_AGENCY_NAME ,
                        rm.SURPLUS_LINES_TAX_ADDRESS ,
                        rm.SURPLUS_LINES_TAX_CITY ,
                        rm.SURPLUS_LINES_TAX_STATE ,
                        rm.SURPLUS_LINES_TAX_ZIP ,
                        rm.SURPLUS_LINES_LICENSE_NUM ,
                        rm.SURPLUS_LINES_NJ_TRX_NUM ,
                        rm.SURPLUS_LINES_NH_EMP_NUM ,
                        rm.OPTIONAL_ENDORSEMENT1 ,
                        rm.OPTIONAL_ENDORSEMENT2 ,
                        rm.OPTIONAL_ENDORSEMENT3 ,
                        rm.OPTIONAL_ENDORSEMENT4 ,
                        rm.OPTIONAL_ENDORSEMENT5 ,
                        rm.OPTIONAL_ENDORSEMENT6 ,
                        rm.OPTIONAL_ENDORSEMENT7 ,
                        rm.OPTIONAL_ENDORSEMENT8 ,
                        rm.OPTIONAL_ENDORSEMENT9 ,
                        rm.OPTIONAL_ENDORSEMENT10 ,
                        rm.RISK_MANAGER_CONTACT_NAME ,
                        rm.RISK_MANAGER_EMAIL ,
                        rm.RISK_MANAGER_PHONE ,
                        rm.RISK_MANAGER_FAX ,
                        rm.KB_UNDERWRITER_FNAME ,
                        rm.KB_UNDERWRITER_LNAME ,
                        rm.DARWIN_SUBMISSION_ID ,
                        rm.DARWIN_ACCOUNT_ID ,
                        rm.DRAGON_OBJECT_ID ,
                        rm.TRANSACTION_ID ,
                        rm.USER_SESSION_ID ,
                        rm.TIMESTAMP ,
                        rm.ACCOUNTING_MONTH ,
                        rm.GL_PER_CLAIM_LIMIT ,
                        rm.GL_AGG_LIMIT ,
                        rm.GL_DEDUCTIBLE ,
                        rm.EBL_PER_CLAIM_LIMIT ,
                        rm.EBL_AGG_LIMIT ,
                        rm.EBL_DEDUCTILBE ,
                        rm.SEX_MISCOUNDUCT_PER_CLAIM_LMT ,
                        rm.SEX_MISCOUNDUCT_AGG_LMT ,
                        rm.SEX_MISCOUNDUCT_DED ,
                        rm.DISCIPLINARY_AGG_LIMIT ,
                        rm.DISCIPLINARY_DEDUCTIBLE ,
                        rm.MEDICAL_PAYMENT_AGG_LIMIT ,
                        rm.PROPERTY_DAMAGE_LIMIT ,
                        rm.POLICY_AGG_LIMIT ,
                        rm.TOT_BED_EQUIVALENTS ,
                        rm.EL_ATTACH_PER_CLAIM_LMT ,
                        rm.EL_ATTACH_AGG_LMT ,
                        rm.AL_ATTACH_PER_CLAIM_LMT ,
                        rm.AL_ATTACH_AGG_LMT ,
                        rm.PROGRAM_RETAILER_NAME ,
                        rm.PROGRAM_RETAILER_PHONE ,
                        rm.PROGRAM_AGENCY_NAME
                FROM    SRC_DRW_DB.dbo.V_EDW_RISKMGT_KB rm
                        LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW mpd ON mpd.DR_SUBMISSIONID = CONVERT(VARCHAR(10), rm.DARWIN_SUBMISSION_ID) COLLATE database_default
            
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     etl.dbo.DAY
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

