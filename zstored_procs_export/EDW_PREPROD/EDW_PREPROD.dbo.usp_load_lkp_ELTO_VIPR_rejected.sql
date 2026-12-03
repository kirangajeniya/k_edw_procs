-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_lkp_ELTO_VIPR_rejected



CREATE PROCEDURE [dbo].[usp_load_lkp_ELTO_VIPR_rejected]

AS

/*****************************************************************************
	**		Name:	elto.usp_load_lkp_ELTO_VIPR_rejected
	**		Desc:	This proc loads rejected data into [dbo].[LKP_ELTO_VIPR_RejectedRep] from source

******************************************************************************/

SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;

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

	TRUNCATE TABLE [EDW_PREPROD].[dbo].[LKP_ELTO_VIPR_RejectedRep];

    INSERT INTO [EDW_PREPROD].[dbo].[LKP_ELTO_VIPR_RejectedRep]
    (
        [PolicyReference],
        [Broker_Reference_Number],
        PolicyName,
        Cover_StartDate,
        Cover_EndDate,
        sCover_StartDate,
        sCover_EndDate,
        PolicyType,
        AssuredName,
        Assured_ERNExempt,
        Assured_EmployeeNumber,
        SubsidiaryName,
        Subsidiary_ERNExempt,
        Subsidiary_EmployeeNumber,
        SubsidiaryAddress,
        AssuredAddress,
        LOB,
        AgreementType,
        Primary_Excess,
        Lead_Follow,
        Reinsurance,
        Attachment,
        status,
        CancellationDate,
        country,
        policysource,
        LineNumber,
        LocationID,
        vipr_cnt,
        bordereaux_period,
        upload_date,
        uploadid
    )
    SELECT final.PolicyReference,
           final.Broker_Reference_Number,
           final.PolicyName,
           final.Cover_StartDate,
           final.Cover_EndDate,
           '1900-01-01' AS sCover_StartDate,
           '1900-01-01' AS sCover_EndDate,
           PolicyType,
           final.AssuredName,
           final.ERN_Required,
           ERN_Reference AS Assured_EmployeeNumber,
           '' AS SubsidiaryName,
           '' AS Subsidiary_ERNExempt,
           '' AS Subsidiary_EmployeeNumber,
           '' AS SubsidiaryAddress,
           SuppliedFullAddress AS AssuredAddress,
           LOB,
           '' AS AgreementType,
           '' AS Primary_Excess,
           '' AS Lead_Follow,
           '' AS Reinsurance,
           Attachment,
           status,
           '' AS CancellationDate,
           Country,
           'VIPR' AS policysource,
           '' LineNumber,
           '' LocationID,
           cnt,
           Bordereaux_Period,
           Upload_Date,
           uploadid
    FROM
    (
        SELECT COUNT(1) OVER (PARTITION BY PolicyReference,
                                           Broker_Reference_Number,
                                           AssuredName,
                                           Cover_StartDate,
                                           aaa.Bordereaux_Period,
                                           aaa.Upload_Date,
                                           aaa.uploadid
                             ) AS cnt,
               *
        FROM
        (
            SELECT DISTINCT
                   Internal_Reference AS PolicyReference,
                   Certificate_Ref AS Broker_Reference_Number,
                   '' AS PolicyName,
                   Risk_Inception_Date AS Cover_StartDate,
                   Risk_Expiry_Date AS Cover_EndDate,
                   'P' AS PolicyType,
                   Insured_Full_Name_or_Company_Name AS AssuredName,
                   --ERN_required,
                   ERN_Reference,
                   Risk_Code AS LOB,
                   Deductible_Amount AS Attachment,
                   Line_Type status,
                   'VIPR' AS policysource,
                   CASE
                       WHEN ISNULL(Location_of_Risk_Address, '') <> '' THEN
                           CONCAT(Location_of_Risk_Address, ' ', Location_of_Risk_Postcode_or_Zip_Code)
                       ELSE
                           CONCAT(Insured_Address, ' ', Insured_Postcode_or_Zip_Code)
                   END AS 'SuppliedFullAddress',
                   CASE
                       WHEN ISNULL(Location_of_Risk_Country, '') <> '' THEN
                           Location_of_Risk_Country
                       ELSE
                           Insured_Country
                   END AS 'Country',
                   ERN_Required,
                   Upload_Date,
                   uploadid,
                   Bordereaux_Period,
                   SUM(Gross_Premium_Paid_This_Time) OVER (PARTITION BY Internal_Reference,
                                                                        Certificate_Ref,
                                                                        Insured_Full_Name_or_Company_Name,
                                                                        Risk_Inception_Date
                                                          ) AS aggregatepremium
            FROM EDW_PREPROD.dbo.VIPR_Bordereaux_Premium_Combined
            WHERE Risk_Code = 'W3'
        ) AS aaa
    ) final
    WHERE  aggregatepremium <> 0 -- duplicate record rejected scenario


    /*Gather info for etl_controller*/

    SET @vn_rows_processed = ROWCOUNT_BIG();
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
