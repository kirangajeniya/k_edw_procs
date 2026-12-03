-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_Load_ALIR_RECORDS


CREATE PROCEDURE ca.usp_Load_ALIR_RECORDS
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

    SET NOCOUNT ON
    SET ANSI_WARNINGS ON 

    DECLARE @batchId INT = 0

    SELECT  @batchId = COALESCE(MAX(BATCH_ID), 0) + 1
    FROM    ca.ALIR_RECORDS

    INSERT  INTO AW_SRC.ca.ALIR_RECORDS
            ( [BATCH_ID] ,
              [RECORD_TYPE] ,
              [ENTITY_REFERENCE] ,
              [DATE_MODIFIED] ,
              [VEHICLE_NO] ,
              [VIN] ,
              [RECORD_DATA]
            )
            SELECT  @batchId ,
                    x.RECORD_TYPE ,
                    x.ENTITY_REFERENCE ,
                    x.DATE_MODIFIED ,
                    x.VEHICLE_NO ,
                    x.VIN ,
					REPLICATE('0', 9 - LEN(CONVERT(VARCHAR(30),x.r+1))) + CONVERT(VARCHAR(30),x.r+1) + x.RECORD_DATA
            FROM    ( SELECT    ROW_NUMBER() OVER ( ORDER BY s.ENTITY_REFERENCE, s.VEHICLE_NO , s.RECORD_TYPE , s.DATE_MODIFIED , s.VIN ) AS r ,
                                s.RECORD_TYPE ,
                                s.ENTITY_REFERENCE ,
                                s.DATE_MODIFIED ,
                                s.VEHICLE_NO ,
                                s.VIN ,
                                s.RECORD_DATA
                      FROM      ca.STG_ALIR_RECORDS s
                                LEFT JOIN ca.ALIR_RECORDS t ON t.ENTITY_REFERENCE = s.ENTITY_REFERENCE
                                                              AND t.DATE_MODIFIED = s.DATE_MODIFIED
                                                              AND t.RECORD_TYPE = s.RECORD_TYPE
                                                              AND t.VEHICLE_NO = s.VEHICLE_NO
                      WHERE     t.ID IS NULL
                    ) x
            ORDER BY r ASC

        INSERT  INTO AW_SRC.ca.ALIR_RECORDS
                ( [BATCH_ID] ,
                  [RECORD_TYPE] ,
                  [ENTITY_REFERENCE] ,
                  [DATE_MODIFIED] ,
                  [VEHICLE_NO] ,
                  [VIN] ,
                  [RECORD_DATA]
                )
                SELECT DISTINCT
                        @batchId ,
                        'EFHR' AS record_type ,
                        '' AS entity_reference ,
                        GETDATE() ,
                        0 ,
                        '' ,
                        '000000001' + 'EFHR' + 'CF01' + 'F' + 'F' + '   '
                        + CONVERT(NVARCHAR(8), GETDATE(), 112)
                        + REPLACE(CONVERT(NVARCHAR(8), GETDATE(), 108), ':',
                                  '') + 'VERI'
                        + CONVERT(NVARCHAR(8), COALESCE(MIN(DATE_MODIFIED), GETDATE()-1), 112)
                        + CONVERT(NVARCHAR(8), COALESCE(MAX(DATE_MODIFIED), GETDATE()-1), 112)
                        + REPLICATE(' ', 1089 - LEN('')) AS rec
                FROM    AW_SRC.ca.ALIR_RECORDS
                WHERE   BATCH_ID = @batchId
		
		INSERT  INTO AW_SRC.ca.ALIR_RECORDS
                ( [BATCH_ID] ,
                  [RECORD_TYPE] ,
                  [ENTITY_REFERENCE] ,
                  [DATE_MODIFIED] ,
                  [VEHICLE_NO] ,
                  [VIN] ,
                  [RECORD_DATA]
                )
        SELECT  @batchId ,
				'EFTR' AS record_type ,
                '' AS entity_reference ,
				GETDATE(),
                0 AS vehicle_no ,
                '' AS vin ,
                REPLICATE('0', 9 - LEN(CONVERT(VARCHAR(30),COUNT(*)+2))) + CONVERT(VARCHAR(30),COUNT(*)+2) + 'EFTR' + REPLICATE('0', 9 - LEN(CONVERT(VARCHAR(30),COUNT(*)))) + CONVERT(VARCHAR(30),COUNT(*)) + REPLICATE(' ',
                                                              1123 - LEN(''))
                + '' AS rec
		FROM    AW_SRC.ca.ALIR_RECORDS
                WHERE   BATCH_ID = @batchId
				AND record_type NOT IN ('EFHR', 'EFTR')
					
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
