-- Database: AW_STG
-- Schema: steadfast
-- Procedure: usp_update_policy_defaults


CREATE PROCEDURE steadfast.usp_update_policy_defaults
AS
SET NOCOUNT ON;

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

    UPDATE AW_STG.steadfast.policy
    SET AWAC_Percent_Share = ISNULL(AWAC_Percent_Share, 100.00),
        ReasonCode = ISNULL(ReasonCode, '-9999'),
        CancellationTermsCode = ISNULL(CancellationTermsCode, '30'),
        PolicyFormCode = ISNULL(PolicyFormCode, '-9999'),
        BranchCode = ISNULL(BranchCode, 'AUS'),
        InwardOutwardCode = ISNULL(InwardOutwardCode, '1'),
        PolicyTypeCode = ISNULL(PolicyTypeCode, 'CAS'),
		ProductCode = ISNULL(ProductCode, 'SFCM'),
        LOBCode = ISNULL(LOBCode, 'CM'),
        DEPT_CD = ISNULL(DEPT_CD, 'CMOT'),
        NewRenewalCode = ISNULL(NewRenewalCode, '1'),
        InstallmentFrequencyCode = ISNULL(InstallmentFrequencyCode, 'A'),
        PolicyRecordTypeCode = ISNULL(PolicyRecordTypeCode, '1'),
        CountryOfOriginCode = ISNULL(CountryOfOriginCode, 'AUSTR'),
        NoOfInstallmentsCode = ISNULL(NoOfInstallmentsCode, '1'),
        Employee_UnderwriterCode = ISNULL(Employee_UnderwriterCode, '-9999'),
        Employee_UACode = ISNULL(Employee_UACode, '-9999'),
        Company_ReAssuredCode = ISNULL(Company_ReAssuredCode, '-9999'),
        Company_RSCBrokerCode = ISNULL(Company_RSCBrokerCode, '-9999'),
        Company_OriginatingBrokerCode = ISNULL(Company_OriginatingBrokerCode, '-9999'),
        BrokerContact_OrigBrokerCode = ISNULL(BrokerContact_OrigBrokerCode, '-9999'),
        CompanyCaptiveCode = ISNULL(CompanyCaptiveCode, '-9999'),
        PLCY_ASSMD_DIRECT_CD = ISNULL(PLCY_ASSMD_DIRECT_CD, 'D'),
        SKELETON_CD = ISNULL(SKELETON_CD, '-9999'),
        AUTH_CD = ISNULL(AUTH_CD, '-9999'),
        PUCCode = ISNULL(PUCCode, '-9999'),
        HQ_State = ISNULL(HQ_State, '-9999'),
        HQ_Country = ISNULL(HQ_Country, '-9999'),
        HQ_Region = ISNULL(HQ_Region, '-9999'),
        USBusType = ISNULL(USBusType, 'International'),
        USBusTypeFlag = ISNULL(USBusTypeFlag, 'I'),
        SIF_OIF = ISNULL(SIF_OIF, '-9999'),
        BrokerContact_BrokerCode = ISNULL(BrokerContact_BrokerCode, '-9999'),
        PolicyCoverageTypeCode = ISNULL(PolicyCoverageTypeCode, 'CM'),
        AdmittedFlag = ISNULL(AdmittedFlag, '-9999'),
        PolicyStatusCode = ISNULL(PolicyStatusCode, '-9999'),
        PolicyInternalStatusCode = ISNULL(PolicyInternalStatusCode, '-9999'),
        MasterEndorsementEndDate = PolicyExpiryDate,
        Kalido_TransactionDateTime = PolicyInceptionDate,--this value is not stored to edw2 table
        PolicyName = PolicyCode,
        Company_InsuredCode = ISNULL(Company_InsuredCode ,'AWOZ'),
        PLCY_RENEW_BUS_CD = ISNULL(PLCY_RENEW_BUS_CD ,'N'),
        LineOfBusinessCode = ISNULL(LineOfBusinessCode ,'CM');


    SET @vn_rows_processed = ROWCOUNT_BIG();


    /*Gather info for etl_controller*/

    SET @vn_last_processed_event_id = SCOPE_IDENTITY();
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
    SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

    SELECT @vdt_data_datetime =
    (
        SELECT sql_date FROM ETL.dbo.day WHERE today = 1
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

    SET @vs_user_message
        = 'Error: Loading table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
          + CAST(@vn_max_event_id AS VARCHAR) + '.';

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

    RAISERROR(@vs_user_message, @vn_error_severity, @vn_error_state);

END CATCH;


