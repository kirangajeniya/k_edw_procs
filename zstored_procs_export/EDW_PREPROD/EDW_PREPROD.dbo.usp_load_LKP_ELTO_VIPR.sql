-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LKP_ELTO_VIPR



CREATE PROCEDURE [dbo].[usp_load_LKP_ELTO_VIPR]
AS


/*****************************************************************************
	**		Name:	dbo.usp_load_LKP_ELTO_VIPR
	**		Desc:	This proc loads data into EDW_PREPROD.dbo.LKP_ELTO_VIPR from source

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
        @vs_object_name VARCHAR(50)
		

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY

    BEGIN TRANSACTION;
	
IF OBJECT_ID('tempdb..#duplicatepolicy') IS NOT NULL
DROP TABLE #duplicatepolicy
IF OBJECT_ID('tempdb..#finalvalidpolicy') IS NOT NULL
DROP TABLE #finalvalidpolicy
SELECT * INTO #duplicatepolicy
FROM (
SELECT 	
CASE WHEN cnt>1 
AND vipr_precom.Bordereaux_Period = vipr_precom.maxboarddt AND vipr_precom.maxcntbx=1
THEN 1 END Max_Bordereaux_Period,
CASE WHEN cnt>1 
	AND vipr_precom.uploadid = vipr_precom.maxuplid AND vipr_precom.maxcntupid=1
	THEN 1 END Max_Upload_id,
CASE WHEN cnt>1 
	AND vipr_precom.Upload_Date = vipr_precom.maxupldate AND vipr_precom.maxcntupl=1
	THEN 1 END Max_Upload_Date,
	*
FROM 
(
SELECT count(1) OVER (PARTITION BY vipr_precom.Internal_Reference,vipr_precom.Certificate_Ref,vipr_precom.Insured_Full_Name_or_Company_Name,vipr_precom.Risk_Inception_Date) AS cnt,
COUNT(1)OVER(PARTITION BY Internal_Reference,vipr_precom.Certificate_Ref,vipr_precom.Insured_Full_Name_or_Company_Name,vipr_precom.Risk_Inception_Date,vipr_precom.Bordereaux_Period)maxcntbx,
	   COUNT(1)OVER(PARTITION BY Internal_Reference,vipr_precom.Certificate_Ref,vipr_precom.Insured_Full_Name_or_Company_Name,vipr_precom.Risk_Inception_Date,Upload_Date)maxcntupl,
	   COUNT(1)OVER(PARTITION BY Internal_Reference,vipr_precom.Certificate_Ref,vipr_precom.Insured_Full_Name_or_Company_Name,vipr_precom.Risk_Inception_Date,vipr_precom.uploadid)maxcntupid,
* FROM 
(
SELECT    DISTINCT vipr_precom.Upload_Date,vipr_precom.Bordereaux_Period,uploadid,
       vipr_precom.Internal_Reference AS 'Internal_Reference',
       vipr_precom.certificate_ref ,
       vipr_precom.Insured_Full_Name_or_Company_Name ,
       vipr_precom.Risk_Inception_Date ,
	   SUM(Gross_Premium_Paid_This_Time) OVER (PARTITION BY vipr_precom.Internal_Reference,vipr_precom.Certificate_Ref,vipr_precom.Insured_Full_Name_or_Company_Name,vipr_precom.Risk_Inception_Date) AS aggregatepremium,
	   max(Bordereaux_Period) OVER (PARTITION BY vipr_precom.Internal_Reference,vipr_precom.Certificate_Ref,vipr_precom.Insured_Full_Name_or_Company_Name,vipr_precom.Risk_Inception_Date) AS maxboarddt,
	   max(vipr_precom.Upload_Date) OVER (PARTITION BY vipr_precom.Internal_Reference,vipr_precom.Certificate_Ref,vipr_precom.Insured_Full_Name_or_Company_Name,vipr_precom.Risk_Inception_Date) AS maxupldate,
	   max(vipr_precom.uploadid) OVER (PARTITION BY vipr_precom.Internal_Reference,vipr_precom.Certificate_Ref,vipr_precom.Insured_Full_Name_or_Company_Name,vipr_precom.Risk_Inception_Date) AS maxuplid,
 	   CONVERT(VARCHAR(32),HASHBYTES('MD5',UPPER(CONCAT(vipr_precom.Internal_Reference,vipr_precom.Certificate_Ref,vipr_precom.Insured_Full_Name_or_Company_Name,vipr_precom.Risk_Inception_Date))),2)uniquekey,
	   Risk_Expiry_Date ,
	     CASE WHEN ISNULL(Location_of_Risk_Address,'') <> ''
	   THEN CONCAT(Location_of_Risk_Address,' ',Location_of_Risk_Postcode_or_Zip_Code)
	   ELSE 
	   CONCAT(Insured_Address,' ',Insured_Postcode_or_Zip_Code) END  AS 'SuppliedFullAddress',
	    CASE WHEN ISNULL(Location_of_Risk_Country,'') <> ''
	   THEN Location_of_Risk_Country
	   ELSE 
	  Insured_Country END  AS 'Country',
       ERN_Required ,
	   CASE WHEN ISNULL(ERN_Required,'') = ''   THEN
	   ''
	   WHEN ERN_Required = 'Not Provided' THEN
       'NP'
	   ELSE
       ERN_required 
END AS Assured_ERNRequired,
       ERN_Reference ,
       Risk_Code,
       Deductible_Amount,
	   Insured_Country,
       Line_type
	   FROM edw_preprod.dbo.VIPR_Bordereaux_Premium_Combined AS vipr_precom
WHERE Risk_Code = 'W3' --AND Insured_Country IS null
)vipr_precom
)vipr_precom
)vipr_precom 

SELECT * INTO #finalvalidpolicy FROM #duplicatepolicy WHERE 1=2 

INSERT INTO #finalvalidpolicy
SELECT * FROM #duplicatepolicy a WHERE cnt = 1

INSERT INTO #finalvalidpolicy
SELECT * FROM #duplicatepolicy a WHERE cnt > 1 and Max_Bordereaux_Period=1
AND NOT EXISTS(SELECT 1 FROM #finalvalidpolicy b WHERE a.uniquekey=b.uniquekey)

INSERT INTO #finalvalidpolicy
SELECT * FROM #duplicatepolicy a WHERE cnt > 1 and a.Max_Upload_id=1
AND NOT EXISTS(SELECT 1 FROM #finalvalidpolicy b WHERE a.uniquekey=b.uniquekey)

INSERT INTO #finalvalidpolicy
SELECT * FROM #duplicatepolicy a WHERE cnt > 1 and a.Max_Upload_Date=1
AND NOT EXISTS(SELECT 1 FROM #finalvalidpolicy b WHERE a.uniquekey=b.uniquekey)

TRUNCATE TABLE [EDW_PREPROD].[dbo].[LKP_ELTO_VIPR]

    INSERT INTO [EDW_PREPROD].[dbo].[LKP_ELTO_VIPR]
    (
        [PolicyReference],
        [Broker_Reference_Number],
        PolicyName,
        Cover_StartDate,
        Cover_EndDate,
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
		LocationID
    )
SELECT Internal_Reference AS PolicyReference,Certificate_Ref AS Broker_Reference_Number,
'' AS PolicyName,
Risk_Inception_Date AS Cover_StartDate,Risk_Expiry_Date AS Cover_EndDate,
'P' AS PolicyType, 
Insured_Full_Name_or_Company_Name AS AssuredName,
--ERN_required,
CASE WHEN Assured_ERNRequired = 'Y'
THEN 'N' 
WHEN Assured_ERNRequired = 'N'
THEN 'Y'
WHEN Assured_ERNRequired = 'NP'
THEN 'NP'
ELSE '' END AS Assured_ERNExempt,
ERN_Reference AS Assured_EmployeeNumber,
   '' as SubsidiaryName,
    '' as    Subsidiary_ERNExempt,
      '' as  Subsidiary_EmployeeNumber,
     '' as   SubsidiaryAddress,
   	 SuppliedFullAddress AS AssuredAddress,
	-- country,
	 --aggregatepremium,
	 Risk_Code  AS LOB,
	 '' AS AgreementType,
	        '' as Primary_Excess,
       '' as Lead_Follow,
       '' as Reinsurance,
       Deductible_Amount as Attachment,
       Line_Type as status,
        '' AS CancellationDate,
		Country,
       20 AS policysource,
	   '' LineNumber,
	   '' LocationID
FROM #finalvalidpolicy
WHERE Assured_ERNRequired  in ('','Y','N','NP') AND ISNULL(LEN(ERN_Reference),0) <=25
  --AND (ISNULL(Country,'') = '' or  Country = 'GB')
AND aggregatepremium <> 0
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
