-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_Load_OFAC_Reconciliation


CREATE PROCEDURE [dbo].[usp_Load_OFAC_Reconciliation] 
AS

	/*****************************************************************************
	**		Name:	 [ca].[usp_Load_OFAC_Reconciliation]
	**		Desc:	This proc loads entities which fail reconciliation to tables for further analysis
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2021-08-04	Colin Daley			Initial Version. Adding to ETL Controller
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

DECLARE @quarterstartdate DATE = CONVERT(DATE,DATEADD(qq, DATEDIFF(qq, 0, GETDATE()) - 1, 0))-- First day of last quarter
, @quarterenddate DATE = DATEADD(dd, -1, DATEADD(qq, DATEDIFF(qq, 0, GETDATE()), 0))-- Last day of last quarter

/*
-- get stats for report
-- total deactivated in compliance link
select count(*) 
from [dbo].[OFAC_Reconciliation_Deactivated]

-- total deactivated in OFAC table for quarter
SELECT count(*) 
FROM EDW_PREPROD.dbo.OFAC_UNION ofac 
WHERE ofac.[IsActive] = 0 AND ofac.IsCurrent = 1
AND cast(modifydatetime as date)  BETWEEN @quarterstartdate AND @quarterenddate
*/

-- active rec
TRUNCATE TABLE [dbo].[OFAC_Reconciliation_Failed];


UPDATE STATISTICS dbo.OFAC_Reconciliation_Deactivated;
UPDATE STATISTICS dbo.OFAC_Reconciliation_Active;
UPDATE STATISTICS dbo.OFAC_UNION;
UPDATE STATISTICS [dbo].[OFAC_Reconciliation_Failed];

-- Pull all currently active EDW producers for the quarter and load into temp table where no match is found against the producer files from Compliance Link
-- this is the SELECT statement from the SSIS pacakge. Any changes to the package should be added here also.
INSERT INTO [dbo].[OFAC_Reconciliation_Failed]
SELECT DISTINCT 
	mins.CompanyLegalName,
	ofac.CompanyCode,
	mins.AddressLine1,
	mins.AddressLine2,
	mins.AddressLine3,
	mins.AddressLine4,
	mins.AddressLine5,
	mins.City,
	mins.State,
	mins.Country,
	mins.ZipCode,
	mins.System,
	ofac.createdatetime,
	ofac.modifydatetime,
	'Active' AS Rec_Type
FROM EDW_PREPROD.dbo.OFAC_UNION ofac
INNER JOIN ( --we only want to push the inital version of a company
			SELECT	RANK() OVER (PARTITION BY CompanyCode ORDER BY CreateDatetime)	Rank_version,
				CompanyLegalName,
				CompanyCode,
				AddressLine1,
				AddressLine2,
				AddressLine3,
				AddressLine4,
				AddressLine5,
				City,
				State,
				Country,
				ZipCode,
				System
			FROM EDW_PREPROD.dbo.OFAC_UNION
			) mins ON ofac.CompanyCode = mins.CompanyCode AND mins.Rank_version = 1
-- some fuzzy lookups required to compliance link output as compliance link -> Excel process is imperfect (dropping characters, adding special characters, losing everything after the comma, etc.)
LEFT JOIN [dbo].[OFAC_Reconciliation_Active] rec 
ON CONVERT(VARCHAR(200),REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(ofac.CompanyCode, '-',''), ' ',''), '.',''), '_',''), ',',''), '"',''), '''',''))  = CONVERT(VARCHAR(200),REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(rec.[Unique Customer Id], '-',''), ' ',''), '.',''), '_',''), ',',''), '"',''), '''',''))  collate database_default 
-- increasingly fuzzy... eg. VTA,459 drops comma in excel from compliance link
LEFT JOIN [dbo].[OFAC_Reconciliation_Active] rec1
ON CONVERT(VARCHAR(200),REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(CASE WHEN ofac.CompanyCode LIKE '%,%' THEN left(ofac.CompanyCode, charindex(',', ofac.CompanyCode) - 1) ELSE ofac.CompanyCode END, '-',''), ' ',''), '.',''), '_',''), ',',''), '"',''), '''',''))  = CONVERT(VARCHAR(200),REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(rec1.[Unique Customer Id], '-',''), ' ',''), '.',''), '_',''), ',',''), '"',''), '''',''))  collate database_default 
WHERE 1=1 
AND ofac.[IsActive] = 1
AND ofac.IsCurrent = 1
AND	ofac.[System] NOT IN ('SUN_OLD_CODES','firstgen','AORTA-Gravity Claims','AORTA-International') -- excluded as they are redundant / deprecated systems
AND CAST(modifydatetime as date) BETWEEN @quarterstartdate AND @quarterenddate
AND rec.[Unique Customer Id] IS NULL  
AND rec1.[Unique Customer Id] IS NULL
;

/*
SELECT * 
FROM [dbo].[OFAC_Reconciliation_Failed] 
WHERE Rec_Type = 'Active'
ORDER BY ModifyDatetime
GO 
*/

-- Pull all currently deactivated EDW producers for the quarter and load into temp table where no match is found against the producer files from Compliance Link
-- this is the SELECT statement from the SSIS pacakge. Any changes to the package should be added here also.
INSERT INTO [dbo].[OFAC_Reconciliation_Failed]
SELECT DISTINCT 
		ofac.CompanyLegalName,
		ofac.CompanyCode,
		ofac.AddressLine1,
		ofac.AddressLine2,
                                      -- Quick fix for bad data from SUN
	                  CASE WHEN ofac.CompanyCode IN('CL94732','USC_CL94732') THEN '11302 GLENBROOK CIR.' ELSE ofac.AddressLine3 END AS AddressLine3,
                                      -- Quick fix for bad data from SUN
	                  CASE WHEN ofac.CompanyCode IN ('USC_VEND801','VEND801') THEN 'SUITE 700 7089' ELSE ofac.AddressLine4 END AS AddressLine4,
		ofac.AddressLine5,
		ofac.City,
		ofac.State,
		ofac.Country,
		ofac.ZipCode,
		ofac.System,
	ofac.createdatetime,
	ofac.modifydatetime,
	'Deactivated' AS Rec_Type
FROM EDW_PREPROD.dbo.OFAC_UNION ofac
-- some fuzzy lookups required to compliance link output as compliance link -> Excel process is imperfect (dropping characters, adding special characters, losing everything after the comma, etc.)
LEFT JOIN [dbo].[OFAC_Reconciliation_Deactivated] rec 
ON CONVERT(VARCHAR(200),REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(ofac.CompanyCode, '-',''), ' ',''), '.',''), '_',''), ',',''), '"',''), '''',''))  = CONVERT(VARCHAR(200),REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(rec.[Unique Customer Id], '-',''), ' ',''), '.',''), '_',''), ',',''), '"',''), '''',''))  collate database_default 
-- increasingly fuzzy... eg. VTA,459 drops comma in excel from compliance link
LEFT JOIN [dbo].[OFAC_Reconciliation_Deactivated] rec1
ON CONVERT(VARCHAR(200),REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(CASE WHEN ofac.CompanyCode LIKE '%,%' THEN left(ofac.CompanyCode, charindex(',', ofac.CompanyCode) - 1) ELSE ofac.CompanyCode END, '-',''), ' ',''), '.',''), '_',''), ',',''), '"',''), '''',''))  = CONVERT(VARCHAR(200),REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(rec1.[Unique Customer Id], '-',''), ' ',''), '.',''), '_',''), ',',''), '"',''), '''',''))  collate database_default 
WHERE 1=1
-- identify deactivated codes
AND	ofac.[IsCurrent] = 1 AND	ofac.[IsActive] = 0
AND	ofac.[System] NOT IN ('SUN_OLD_CODES','firstgen','AORTA-Gravity Claims','AORTA-International') -- excluded as they are redundant / deprecated systems
AND cast(modifydatetime as date) BETWEEN @quarterstartdate AND @quarterenddate
AND rec.[Unique Customer Id] IS NULL  
AND rec1.[Unique Customer Id] IS NULL
;

-- Genius / Dragon entities which can be active and deactivated simultaneously
-- remove entities where the latest companycode version is active
DELETE FROM [dbo].[OFAC_Reconciliation_Failed] 
WHERE CompanyCode IN (
						SELECT deact.companycode 
						FROM EDW_PREPROD.DBO.OFAC_UNION deact 
						INNER JOIN EDW_PREPROD.DBO.OFAC_UNION act ON deact.CompanyCode = act.CompanyCode AND act.IsActive =1 AND act.IsCurrent =1
						AND deact.IsActive = 0 AND deact.IsCurrent = 1
						AND act.ModifyDatetime > deact.ModifyDatetime
					 )
AND Rec_Type = 'Deactivated' 
;

/*
SELECT * 
FROM [dbo].[OFAC_Reconciliation_Failed] 
WHERE Rec_Type = 'Deactivated'
ORDER BY ModifyDatetime
GO 
*/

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