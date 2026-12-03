-- Database: EDW_Staging
-- Schema: tirs
-- Procedure: usp_load_company


--exec [tirs].[usp_load_company]
--SELECT * FROM [tirs].[company] ORDER BY RoleCode,CompanyCode

CREATE PROCEDURE [tirs].[usp_load_company]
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
	
    TRUNCATE TABLE [tirs].[company]

    INSERT INTO [tirs].[company]
               ([CompanyCode]
               ,[CompanyName]
               ,[AddressLine1]
               ,[AddressLine2]
               ,[AddressLine3]
               ,[City]
               ,[NAIC]
               ,[ParentKey]
               ,[ProducerKey]
               ,[ProducerNumber]
               ,[StatusFlag]
               ,[TaxID]
               ,[PhoneNumber]
               ,[PostalCode]
               ,[RoleCode]
               ,[DomicileCountry]
               ,[DomicileState])
	SELECT 
	BILL_COMPANY_CD,
	BILL_COMPANY_NAME,
	BILL_ADDR_1,
	BILL_ADDR_2,
	BILL_ADDR_3,
	BILL_CITY,
	BILL_NAIC,
	BILL_PARENT_KEY,
	BILL_PROD_KEY,
	BILL_PROD_NBR,
	BILL_STATUS_FLG,
	BILL_TAX_ID,
	BILL_PHONE,
	BILL_ZIP,
	'Billing' AS RoleCode,
	BILL_COUNTRY,
	BILL_STATE
	FROM SRC_TIRS_DB.SSIS.vw_TIRS_UW_BillingCompany

	UNION ALL
	SELECT 
	CLM_TPA_COMPANY_CD,
	CLM_TPA_COMPANY_NAME,
	CLM_TPA_ADDR_1,
	CLM_TPA_ADDR_2,
	CLM_TPA_ADDR_3,
	CLM_TPA_CITY,
	CLM_TPA_NAIC,
	CLM_TPA_PARENT_KEY,
	CLM_TPA_PROD_KEY,
	CLM_TPA_PROD_NBR,
	CLM_TPA_STATUS_FLG,
	CLM_TPA_TAX_ID,
	CLM_TPA_PHONE,
	CLM_TPA_ZIP,
	'Claim TPA' AS RoleCode,
	CLM_TPA_COUNTRY,
	CLM_TPA_STATE
	FROM SRC_TIRS_DB.SSIS.vw_TIRS_UW_ClaimTPACompany

	UNION ALL
	SELECT 
	CEDNG_COMPANY_CD,
	CEDNG_COMPANY_NAME,
	CEDNG_ADDR_1,
	CEDNG_ADDR_2,
	CEDNG_ADDR_3,
	CEDNG_CITY,
	CEDNG_NAIC,
	CEDNG_PARENT_KEY,
	CEDNG_PROD_KEY,
	CEDNG_PROD_NBR,
	CEDNG_STATUS_FLG,
	CEDNG_TAX_ID,
	CEDNG_PHONE,
	CEDNG_ZIP,
	'Ceding' AS RoleCode,
	CEDNG_COUNTRY,
	-- CEDNG_STATE is updated where it's NA for following companies TE2-105
	CASE WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 30202 THEN 'Sidney'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 31223 THEN 'Queensland'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 31224 THEN 'NEW SOUTH WALES'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 30200 THEN 'Gaborone'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 29853 THEN 'BRASIL'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 29863 THEN 'BRASIL'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 30415 THEN 'Sao Paolo'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 31188 THEN 'GRAND CAYMAN'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 30236 THEN 'Guernsey'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 29941 THEN 'Shenzhen'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 29973 THEN 'Chengdu,Sichuan'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 30582 THEN 'D.C.'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 31151 THEN 'SAN SALVADOR'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 29852 THEN 'Surrey'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 30231 THEN 'Truro'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 23303 THEN 'Kopavogur'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 30086 THEN 'Mumbai'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 30041 THEN 'Tel Aviv'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 30184 THEN 'Seoul'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 30071 THEN 'Kuala Lumpur'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 29882 THEN 'FEDERAL DISTRICT OF MEXICO'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 30690 THEN 'MEXICO'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 29936 THEN 'Auckland'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 30172 THEN 'Hohola'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 29947 THEN 'Metro Manila'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 30183 THEN 'MANILA'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 31186 THEN 'ST VINCENT'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 30155 THEN 'Taipei City'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 30159 THEN 'Guernsey'
		WHEN CEDNG_STATE = 'NA' AND CEDNG_COMPANY_CD = 30224 THEN 'HaNoi Vietnam'
	ELSE CEDNG_STATE
	END AS CEDNG_STATE
	FROM SRC_TIRS_DB.SSIS.vw_TIRS_UW_CedingCompany

	UNION ALL
	SELECT 
	BRKR_COMPANY_CD,
	BRKR_COMPANY_NAME,
	BRKR_ADDR_1,
	BRKR_ADDR_2,
	BRKR_ADDR_3,
	BRKR_CITY,
	BRKR_NAIC,
	IIF(BRKR_PARENT_KEY = 20838, 2762, BRKR_PARENT_KEY) AS BRKR_PARENT_KEY, -- update from [SSIS].[usp_TIRS_PostCleanup] which is being deactivated
	BRKR_PROD_KEY,
	BRKR_PROD_NBR,
	BRKR_STATUS_FLG,
	BRKR_TAX_ID,
	BRKR_PHONE,
	BRKR_ZIP,
	'Broker' AS RoleCode,
	BRKR_COUNTRY,
	BRKR_STATE
	FROM SRC_TIRS_DB.SSIS.vw_TIRS_UW_BrokerCompany

	UNION ALL
	SELECT 
	SCHDL_COMPANY_CD,
	SCHDL_COMPANY_NAME,
	SCHDL_ADDR_1,
	SCHDL_ADDR_2,
	SCHDL_ADDR_3,
	SCHDL_CITY,
	SCHDL_NAIC,
	SCHDL_PARENT_KEY,
	SCHDL_PROD_KEY,
	SCHDL_PROD_NBR,
	SCHDL_STATUS_FLG,
	SCHDL_TAX_ID,
	SCHDL_PHONE,
	SCHDL_ZIP,
	'Schedule F' AS RoleCode,
	SCHDL_COUNTRY,
	SCHDL_STATE
	FROM SRC_TIRS_DB.SSIS.vw_TIRS_UW_ScheduleFCompany

	UNION ALL
	SELECT 
	MGA_COMPANY_CD,
	MGA_COMPANY_NAME,
	MGA_ADDR_1,
	MGA_ADDR_2,
	MGA_ADDR_3,
	MGA_CITY,
	MGA_NAIC,
	MGA_PARENT_KEY,
	MGA_PROD_KEY,
	MGA_PROD_NBR,
	MGA_STATUS_FLG,
	MGA_TAX_ID,
	MGA_PHONE,
	MGA_ZIP,
	'MGA' AS RoleCode,
	MGA_COUNTRY,
	MGA_STATE
	FROM SRC_TIRS_DB.SSIS.vw_TIRS_UW_MGACompany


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
