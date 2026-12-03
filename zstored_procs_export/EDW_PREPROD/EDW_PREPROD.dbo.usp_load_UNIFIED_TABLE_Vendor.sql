-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_UNIFIED_TABLE_Vendor


CREATE PROCEDURE [dbo].[usp_load_UNIFIED_TABLE_Vendor]
AS

/*****************************************************************************
**  Name:	dbo.usp_load_UNIFIED_TABLE_Vendor
**  Desc:	This proc loads Payee data for SUN Source Systems into
**			EDW_PREPROD.dbo.[dbo].[UNIFIED_TABLE_DETAIL_TEMP].

 -----------------   ---------------------------------------
**   Author              Description
**	-----------------   ---------------------------------------
**	Mayur Rathi			Initial Version.
						Indiviual queries are created to insert data into unified detail temp table.
															
*****************************************************************************/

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



INSERT INTO dbo.unified_table_detail_temp 
		(
		[SourceSystem],
        EntityDescription,
		[Name],
		[Code],
		[Address1],
		[Address2],
		[Address3],
		[Address4],
		[Address5],
		City,
		[State],
		[Country],
		[PostalCode], 
		[PolicyNumber]
        
		)
	SELECT DISTINCT
		'SUN' as SourceSystem,
		'Vendor' as EntityDescription,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', '')))  AS [Name],
		'ASC_' + '' + LTRIM(RTRIM(REPLACE([ADDR_CODE], ',', '')))  AS Code,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', '')))  AS [Address1],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', '')))  AS [Address2],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', '')))  AS [Address3],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', '')))  AS [Address4],
		''  AS [Address5],
		LTRIM(RTRIM(REPLACE([TOWN_CITY], ',', ''))) as City,
		LTRIM(RTRIM(REPLACE([STATE], ',', '')))   AS [State],
		LTRIM(RTRIM(REPLACE([COUNTRY], ',', '')))   AS [Country],
		LTRIM(RTRIM(REPLACE([POST_CODE], ',', '')))   AS [PostalCode], 
		'UNCODED' as PolicyNumber
	FROM [AW_SRC].[sun].[ASC_ADDR]
	-- 15 days delta after initial full load
	WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	UNION
		SELECT DISTINCT
		'SUN' as SourceSystem,
		'Vendor' as EntityDescription,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', '')))   AS [Name],
		'AUC_' + LTRIM(RTRIM(REPLACE([ADDR_CODE], ',', '')))   AS Code,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', '')))   AS [Address1],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', '')))   AS [Address2],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', '')))   AS [Address3],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_5] , ',', '')))  AS [Address4],
		''  AS [Address5],
		LTRIM(RTRIM(REPLACE([TOWN_CITY], ',', '')))  as City,
		LTRIM(RTRIM(REPLACE([STATE], ',', '')))   AS [State],
		LTRIM(RTRIM(REPLACE([COUNTRY], ',', '')))   AS [Country],
		LTRIM(RTRIM(REPLACE([POST_CODE], ',', '')))   AS [PostalCode],
		'UNCODED' as PolicyNumber
	FROM [AW_SRC].[sun].[AUC_ADDR]
	-- 15 days delta after initial full load
	WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	UNION
	SELECT DISTINCT
		'SUN' as SourceSystem,
		'Vendor' as EntityDescription,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', '')))  AS [Name],
		'BDA_' + LTRIM(RTRIM(REPLACE([ADDR_CODE], ',', '')))  AS Code,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', '')))  AS [Address1],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', '')))  AS [Address2],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', '')))  AS [Address3],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', '')))  AS [Address4],
		''  AS [Address5],
		LTRIM(RTRIM(REPLACE([TOWN_CITY], ',', ''))) as City,
		LTRIM(RTRIM(REPLACE([STATE], ',', '')))  AS [State],
		LTRIM(RTRIM(REPLACE([COUNTRY], ',', '')))  AS [Country],
		LTRIM(RTRIM(REPLACE([POST_CODE], ',', '')))  AS [PostalCode], 
		'UNCODED' as PolicyNumber
	FROM [AW_SRC].[sun].[BDA_ADDR]
	-- 15 days delta after initial full load
	WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	UNION
	SELECT DISTINCT
		'SUN' as SourceSystem,
		'Vendor' as EntityDescription,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', '')))  AS [Name],
		'BHC_' + LTRIM(RTRIM(REPLACE([ADDR_CODE], ',', '')))  AS Code,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', '')))  AS [Address1],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', '')))  AS [Address2],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', '')))  AS [Address3],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', '')))  AS [Address4],
		''  AS [Address5],
		LTRIM(RTRIM(REPLACE([TOWN_CITY], ',', ''))) as City,
		LTRIM(RTRIM(REPLACE([STATE], ',', '')))  AS [State],
		LTRIM(RTRIM(REPLACE([COUNTRY], ',', '')))  AS [Country],
		LTRIM(RTRIM(REPLACE([POST_CODE], ',', '')))  AS [PostalCode], 
		'UNCODED' as PolicyNumber
	FROM [AW_SRC].[sun].[BHC_ADDR]
	-- 15 days delta after initial full load
	WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	UNION
	SELECT DISTINCT
		'SUN' as SourceSystem,
		'Vendor' as EntityDescription,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_1] , ',', '')))  AS [Name],
		'EUC_' + LTRIM(RTRIM(REPLACE([ADDR_CODE], ',', '')))   AS Code,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', '')))  AS [Address1],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', '')))   AS [Address2],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', '')))   AS [Address3],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_5] , ',', '')))  AS [Address4],
		''  AS [Address5],
		LTRIM(RTRIM(REPLACE([TOWN_CITY], ',', '')))  as City,
		LTRIM(RTRIM(REPLACE([STATE] , ',', '')))  AS [State],
		LTRIM(RTRIM(REPLACE([COUNTRY] , ',', '')))  AS [Country],
		LTRIM(RTRIM(REPLACE([POST_CODE] , ',', '')))  AS [PostalCode],  
		'UNCODED' as PolicyNumber
	FROM [AW_SRC].[sun].[EUC_ADDR]
	-- 15 days delta after initial full load
	WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	UNION
	SELECT DISTINCT
		'SUN' as SourceSystem,
		'Vendor' as EntityDescription,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', '')))  AS [Name],
		'IHC_' + LTRIM(RTRIM(REPLACE([ADDR_CODE], ',', '')))  AS Code,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', '')))  AS [Address1],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', '')))  AS [Address2],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', '')))  AS [Address3],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', '')))  AS [Address4],
		''  AS [Address5],
		LTRIM(RTRIM(REPLACE([TOWN_CITY], ',', ''))) as City,
		LTRIM(RTRIM(REPLACE([STATE], ',', '')))  AS [State],
		LTRIM(RTRIM(REPLACE([COUNTRY] , ',', ''))) AS [Country],
		LTRIM(RTRIM(REPLACE([POST_CODE], ',', '')))  AS [PostalCode],  
		'UNCODED' as PolicyNumber
	FROM [AW_SRC].[sun].[IHC_ADDR]
	-- 15 days delta after initial full load
	WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	UNION
	SELECT DISTINCT
		'SUN' as SourceSystem,
		'Vendor' as EntityDescription,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', '')))  AS [Name],
		'LYC_' + LTRIM(RTRIM(REPLACE([ADDR_CODE], ',', '')))  AS Code,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', '')))  AS [Address1],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_3] , ',', ''))) AS [Address2],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_4] , ',', ''))) AS [Address3],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_5] , ',', ''))) AS [Address4],
		''  AS [Address5],
		LTRIM(RTRIM(REPLACE([TOWN_CITY], ',', ''))) as City,
		LTRIM(RTRIM(REPLACE([STATE], ',', '')))  AS [State],
		LTRIM(RTRIM(REPLACE([COUNTRY] , ',', ''))) AS [Country],
		LTRIM(RTRIM(REPLACE([POST_CODE] , ',', ''))) AS [PostalCode],  
		'UNCODED' as PolicyNumber
	FROM [AW_SRC].[sun].[LYC_ADDR]
	-- 15 days delta after initial full load
	WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	UNION
	SELECT DISTINCT
		'SUN' as SourceSystem,
		'Vendor' as EntityDescription,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_1] , ',', ''))) AS [Name],
		'NRC_' +LTRIM(RTRIM(REPLACE( [ADDR_CODE], ',', '')))  AS Code,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', '')))  AS [Address1],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', '')))  AS [Address2],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', '')))  AS [Address3],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', '')))  AS [Address4],
		''  AS [Address5],
		LTRIM(RTRIM(REPLACE([TOWN_CITY], ',', ''))) as City,
		LTRIM(RTRIM(REPLACE([STATE], ',', '')))  AS [State],
		LTRIM(RTRIM(REPLACE([COUNTRY], ',', '')))  AS [Country],
		LTRIM(RTRIM(REPLACE([POST_CODE], ',', '')))  AS [PostalCode],  
		'UNCODED' as PolicyNumber
	FROM [AW_SRC].[sun].[NRC_ADDR]
	-- 15 days delta after initial full load
	WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	UNION
	SELECT DISTINCT
		'SUN' as SourceSystem,
		'Vendor' as EntityDescription,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', '')))  AS [Name],
		'SWC_' + LTRIM(RTRIM(REPLACE([ADDR_CODE], ',', '')))  AS Code,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', '')))  AS [Address1],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', '')))  AS [Address2],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', '')))  AS [Address3],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', '')))  AS [Address4],
		''  AS [Address5],
		LTRIM(RTRIM(REPLACE([TOWN_CITY], ',', ''))) as City,
		LTRIM(RTRIM(REPLACE([STATE] , ',', ''))) AS [State],
		LTRIM(RTRIM(REPLACE([COUNTRY], ',', '')))  AS [Country],
		LTRIM(RTRIM(REPLACE([POST_CODE], ',', '')))  AS [PostalCode],  
		'UNCODED' as PolicyNumber
	FROM [AW_SRC].[sun].[SWC_ADDR]
	-- 15 days delta after initial full load
	WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15 
	UNION
	SELECT DISTINCT
		'SUN' as SourceSystem,
		'Vendor' as EntityDescription,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', '')))  AS [Name],
		'UDN_' + LTRIM(RTRIM(REPLACE([ADDR_CODE], ',', '')))  AS Code,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', '')))  AS [Address1],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', '')))  AS [Address2],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', '')))  AS [Address3],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', '')))  AS [Address4],
		''  AS [Address5],
		LTRIM(RTRIM(REPLACE([TOWN_CITY], ',', ''))) as City,
		LTRIM(RTRIM(REPLACE([STATE], ',', '')))  AS [State],
		LTRIM(RTRIM(REPLACE([COUNTRY] , ',', ''))) AS [Country],
		LTRIM(RTRIM(REPLACE([POST_CODE] , ',', ''))) AS [PostalCode],  
		'UNCODED' as PolicyNumber
	FROM [AW_SRC].[sun].[UDN_ADDR]
	-- 15 days delta after initial full load
	WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	UNION
	SELECT DISTINCT
		'SUN' as SourceSystem,
		'Vendor' as EntityDescription,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', '')))  AS [Name],
		'USC_' + LTRIM(RTRIM(REPLACE([ADDR_CODE], ',', '')))  AS Code,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', '')))  AS [Address1],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', '')))  AS [Address2],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', '')))  AS [Address3],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', '')))  AS [Address4],
		''  AS [Address5],
		LTRIM(RTRIM(REPLACE([TOWN_CITY], ',', ''))) as City,
		LTRIM(RTRIM(REPLACE([STATE], ',', '')))  AS [State],
		LTRIM(RTRIM(REPLACE([COUNTRY], ',', '')))  AS [Country],
		LTRIM(RTRIM(REPLACE([POST_CODE], ',', '')))  AS [PostalCode],  
		'UNCODED' as PolicyNumber
	FROM [AW_SRC].[sun].[USC_ADDR]
	-- 15 days delta after initial full load
	WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	UNION
	SELECT DISTINCT
		'SUN' as SourceSystem,
		'Vendor' as EntityDescription,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', '')))  AS [Name],
		'UVC_' + LTRIM(RTRIM(REPLACE([ADDR_CODE], ',', '')))  AS Code,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', '')))  AS [Address1],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', '')))  AS [Address2],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', '')))  AS [Address3],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', '')))  AS [Address4],
		''  AS [Address5],
		LTRIM(RTRIM(REPLACE([TOWN_CITY], ',', ''))) as City,
		LTRIM(RTRIM(REPLACE([STATE], ',', '')))  AS [State],
		LTRIM(RTRIM(REPLACE([COUNTRY], ',', '')))  AS [Country],
		LTRIM(RTRIM(REPLACE([POST_CODE], ',', '')))  AS [PostalCode],  
		'UNCODED' as PolicyNumber
	FROM [AW_SRC].[sun].[UVC_ADDR]
	-- 15 days delta after initial full load
	WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	UNION
	SELECT DISTINCT
		'SUN' as SourceSystem,
		'Vendor' as EntityDescription,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', '')))  AS [Name],
		'AHC_' + LTRIM(RTRIM(REPLACE([ADDR_CODE], ',', '')))  AS Code,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_2], ',', '')))  AS [Address1],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', '')))  AS [Address2],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', '')))  AS [Address3],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', '')))  AS [Address4],
		''  AS [Address5],
		LTRIM(RTRIM(REPLACE([TOWN_CITY], ',', ''))) as City,
		LTRIM(RTRIM(REPLACE([STATE], ',', '')))  AS [State],
		LTRIM(RTRIM(REPLACE([COUNTRY], ',', '')))  AS [Country],
		LTRIM(RTRIM(REPLACE([POST_CODE] , ',', ''))) AS [PostalCode],  
		'UNCODED' as PolicyNumber
	FROM [AW_SRC].[sun].[AHC_ADDR]
	-- 15 days delta after initial full load
	WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	UNION
	SELECT DISTINCT
		'SUN' as SourceSystem,
		'Vendor' as EntityDescription,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_1], ',', '')))  AS [Name],
		'APC_' + LTRIM(RTRIM(REPLACE([ADDR_CODE], ',', '')))  AS Code,
		LTRIM(RTRIM(REPLACE([ADDR_LINE_2] , ',', ''))) AS [Address1],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_3], ',', '')))  AS [Address2],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_4], ',', '')))  AS [Address3],
		LTRIM(RTRIM(REPLACE([ADDR_LINE_5], ',', '')))  AS [Address4],
		''  AS [Address5],
		LTRIM(RTRIM(REPLACE([TOWN_CITY], ',', ''))) as City,
		LTRIM(RTRIM(REPLACE([STATE], ',', '')))  AS [State],
		LTRIM(RTRIM(REPLACE([COUNTRY], ',', '')))  AS [Country],
		LTRIM(RTRIM(REPLACE([POST_CODE] , ',', ''))) AS [PostalCode],  
		'UNCODED' as PolicyNumber
	FROM [AW_SRC].[sun].[APC_ADDR]
	-- 15 days delta after initial full load
	WHERE [LAST_CHANGE_DATETIME] > GETDATE()-15
	;

-------------------------------------------------------------------------------------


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

