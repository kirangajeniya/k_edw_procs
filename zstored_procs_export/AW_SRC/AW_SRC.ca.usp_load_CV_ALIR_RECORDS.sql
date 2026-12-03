-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_CV_ALIR_RECORDS


CREATE PROCEDURE [ca].[usp_load_CV_ALIR_RECORDS]
    (
      @startDate DATE = NULL ,
	  @endDate DATE = NULL
    )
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

	SET NOCOUNT ON;
	--DECLARE @startDate DATE = '2017-07-24' ,
	--  @endDate DATE = '2017-07-24' 
	DECLARE @strStartDate VARCHAR(8)
	DECLARE @strEndDate VARCHAR(8)
	DECLARE @intCvAlirFileId INT
	DECLARE @intCvAlirRecordCount INT

	IF @startDate IS NULL
    BEGIN 
        SET  @startDate = CAST(GETDATE()-1 AS DATE)
    END 

	IF @endDate IS NULL
		BEGIN 
			SET @endDate = CAST(GETDATE()-1 AS DATE)
		END 

	SET @strStartDate = CONVERT(NVARCHAR(8), @startDate, 112)
	SET @strEndDate = CONVERT(NVARCHAR(8), @endDate, 112)

	SELECT @intCvAlirFileId = COALESCE(MAX(AW_FILE_ID) + 1, 1) FROM  ca.CV_ALIR_RECORDS
	
INSERT INTO ca.CV_ALIR_RECORDS(
	  AW_FILE_ID ,
	  RECORD_ORDER ,
      COVERALL_MODIFIED_DATE ,
      RECORD_TYPE  ,
      ENTITY_REFERENCE ,
      VEHICLE_NO ,
      VIN  ,
      REC )

SELECT @intCvAlirFileId
	   , record_order
       , coverall_modified_date AS coverall_modified_date
       , record_type
       , entity_reference
       , vehicle_no
       , vin
       , RIGHT('000000000' + CAST((ROW_NUMBER() OVER(ORDER BY entity_reference
       , vehicle_no
       , record_order ASC)) AS VARCHAR(9)), 9) + rec
FROM (
                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                      
	SELECT DISTINCT	record_order
		, coverall_modified_date
		, record_type
		, entity_reference
		, vehicle_no
		, vin
		, REPLACE(REPLACE(rec,'AAAAAAAA',@strStartDate), 'BBBBBBBB', @strEndDate) AS rec
	FROM verisk.[cv_alir_efhr]
	
	UNION

	SELECT  DISTINCT *
	FROM    verisk.[cv_alir_polr]
	WHERE   (CAST(DATE_MODIFIED AS DATE)) BETWEEN @startDate AND @endDate
	
	UNION


	SELECT  DISTINCT *
	FROM    verisk.[cv_alir_prop]
	WHERE   entity_reference IN (SELECT  DISTINCT ENTITY_REFERENCE
													FROM    verisk.[cv_alir_polr]
													WHERE   (CAST(DATE_MODIFIED AS DATE)) BETWEEN @startDate AND @endDate)
													
	UNION
		
	SELECT  DISTINCT *
	FROM    verisk.[cv_alir_prp1]
	WHERE   entity_reference IN (SELECT  DISTINCT ENTITY_REFERENCE
													FROM    verisk.[cv_alir_polr]
													WHERE   (CAST(DATE_MODIFIED AS DATE)) BETWEEN @startDate AND @endDate)
		
	UNION

	SELECT  DISTINCT *
	FROM    verisk.[cv_alir_subj]
	WHERE   entity_reference IN (SELECT  DISTINCT ENTITY_REFERENCE
													FROM    verisk.[cv_alir_polr]
													WHERE   (CAST(DATE_MODIFIED AS DATE)) BETWEEN @startDate AND @endDate)
													
) alir

ORDER BY entity_reference
       , vehicle_no
       , record_order

SELECT @intCvAlirRecordCount = COUNT(*)+1 FROM ca.CV_ALIR_RECORDS WHERE AW_FILE_ID = @intCvAlirFileId

INSERT INTO ca.CV_ALIR_RECORDS(
	  AW_FILE_ID ,
	  RECORD_ORDER ,
      COVERALL_MODIFIED_DATE ,
      RECORD_TYPE  ,
      ENTITY_REFERENCE ,
      VEHICLE_NO ,
      VIN  ,
      REC )
SELECT 	@intCvAlirFileId
		, record_order
		, coverall_modified_date
		, record_type
		, entity_reference
		, vehicle_no
		, vin
		, RIGHT('000000000' + CAST(@intCvAlirRecordCount + 1 AS VARCHAR(9)),9) + REPLACE(rec, 'EFTR000000000', 'EFTR'+ RIGHT('000000000' + CAST(CASE WHEN @intCvAlirRecordCount > 1 THEN @intCvAlirRecordCount-2 ELSE 0 END AS VARCHAR(9)),9))
	FROM verisk.[cv_alir_eftr]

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
