-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_CA_ALIR_RECORDS


CREATE PROCEDURE [ca].[usp_load_CA_ALIR_RECORDS]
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

        DECLARE @max_import_id BIGINT
        DECLARE @record_count INT
        DECLARE @batch_group_id INT
        DECLARE @cvalirfile_id INT
        DECLARE @recordsToProcess INT

        SELECT  @batch_group_id = CONVERT(INT, CONVERT(VARCHAR, DATEADD(DAY,
                                                              -1, GETDATE()), 112))

        SELECT  @cvalirfile_id = COALESCE(MAX(FILE_ID), 0) + 1
        FROM    AW_SRC.ca.CA_ALIR_RECORDS

	-- Insert the header record
        INSERT  INTO ca.CA_ALIR_RECORDS
                ( BATCH_ID ,
                  FILE_ID ,
                  RECORD_ORDER ,
                  DATE_MODIFIED ,
                  RECORD_TYPE ,
                  ENTITY_REFERENCE ,
                  VEHICLE_NO ,
                  VIN ,
                  RECORD_DATA
                )
                SELECT  @batch_group_id ,
                        @cvalirfile_id ,
                        record_order ,
                        DATE_MODIFIED ,
                        record_type ,
                        entity_reference ,
                        vehicle_no ,
                        vin ,
                        RECORD_DATA
                FROM    ca.VW_CV_ALIR_EFHR

	-- Insert the content
        INSERT  INTO ca.CA_ALIR_RECORDS
                ( BATCH_ID ,
                  FILE_ID ,
                  RECORD_ORDER ,
                  DATE_MODIFIED ,
                  BOOKING_DATE ,
                  RECORD_TYPE ,
                  ENTITY_REFERENCE ,
                  VEHICLE_NO ,
                  VIN ,
                  RECORD_DATA
                )
                SELECT  @batch_group_id ,
                        @cvalirfile_id ,
          						  cv_alir.RECORD_ORDER ,
          						  cv_alir.DATE_MODIFIED ,
                        cv_alir.BOOKING_DATE ,
          						  cv_alir.RECORD_TYPE ,
          						  cv_alir.ENTITY_REFERENCE ,
          						  cv_alir.VEHICLE_NO ,
          						  cv_alir.VIN ,
          						  cv_alir.RECORD_DATA
                FROM    (
            						  -- POLR

            						  SELECT    RECORD_ORDER,DATE_MODIFIED,BOOKING_DATE,RECORD_TYPE,ENTITY_REFERENCE,VEHICLE_NO,VIN,RECORD_DATA
                                      FROM      ca.VW_CV_ALIR_POLR
                                      WHERE     CONVERT(VARCHAR(10), BOOKING_DATE, 112) = CONVERT(VARCHAR(10), GETDATE()
                                                - 1, 112)
                                      UNION

            							SELECT  RECORD_ORDER,DATE_MODIFIED,BOOKING_DATE,RECORD_TYPE,ENTITY_REFERENCE,VEHICLE_NO,VIN,RECORD_DATA
            							FROM    ca.VW_CV_ALIR_POLR polr
            							WHERE   polr.ENTITY_REFERENCE IN (
            									SELECT  PREV_ENTITY_REFERENCE
            									FROM    ca.VW_LOOKUP_COVERALL_CHANGING_NAICS chgNaic
                              WHERE   CONVERT(VARCHAR(10), BOOKING_DATE, 112) = CONVERT(VARCHAR(10), GETDATE() - 1, 112)
                              AND     RIGHT(ENTITY_REFERENCE,3) = '000'
                              AND     chgNaic.BOOKING_DATE IS NOT NULL)

            						  UNION

                          -- PROP

                          SELECT    RECORD_ORDER,DATE_MODIFIED,BOOKING_DATE,RECORD_TYPE,ENTITY_REFERENCE,VEHICLE_NO,VIN,RECORD_DATA
                          FROM      ca.VW_CV_ALIR_PROP
                          WHERE     CONVERT(VARCHAR(10), BOOKING_DATE, 112) = CONVERT(VARCHAR(10), GETDATE()
                                    - 1, 112)

            						  UNION

            						  SELECT    RECORD_ORDER,DATE_MODIFIED,BOOKING_DATE,RECORD_TYPE,ENTITY_REFERENCE,VEHICLE_NO,VIN,RECORD_DATA
                                      FROM      ca.VW_CV_ALIR_PROP
                                      WHERE     ENTITY_REFERENCE IN (
            									SELECT  PREV_ENTITY_REFERENCE
            									FROM    ca.VW_LOOKUP_COVERALL_CHANGING_NAICS chgNaic
            									WHERE   CONVERT(VARCHAR(10), BOOKING_DATE, 112) = CONVERT(VARCHAR(10), GETDATE() - 1, 112)
                              AND     RIGHT(ENTITY_REFERENCE,3) = '000'
                              AND     chgNaic.BOOKING_DATE IS NOT NULL)

            						  UNION

                          -- PRP1

                          SELECT    RECORD_ORDER,DATE_MODIFIED,BOOKING_DATE,RECORD_TYPE,ENTITY_REFERENCE,VEHICLE_NO,VIN,RECORD_DATA
                          FROM      ca.VW_CV_ALIR_PRP1
                          WHERE     CONVERT(VARCHAR(10), BOOKING_DATE, 112) = CONVERT(VARCHAR(10), GETDATE()
                                    - 1, 112)

                          UNION

            						  SELECT    RECORD_ORDER,DATE_MODIFIED,BOOKING_DATE,RECORD_TYPE,ENTITY_REFERENCE,VEHICLE_NO,VIN,RECORD_DATA
                                      FROM      ca.VW_CV_ALIR_PRP1
                                      WHERE    ENTITY_REFERENCE IN (
            									SELECT  PREV_ENTITY_REFERENCE
            									FROM    ca.VW_LOOKUP_COVERALL_CHANGING_NAICS chgNaic
                              WHERE   CONVERT(VARCHAR(10), BOOKING_DATE, 112) = CONVERT(VARCHAR(10), GETDATE() - 1, 112)
                              AND     RIGHT(ENTITY_REFERENCE,3) = '000'
                              AND     chgNaic.BOOKING_DATE IS NOT NULL)

            						  UNION

						  -- SUBJ

                          SELECT    RECORD_ORDER,DATE_MODIFIED,BOOKING_DATE,RECORD_TYPE,ENTITY_REFERENCE,VEHICLE_NO,VIN,RECORD_DATA
                          FROM      ca.VW_CV_ALIR_SUBJ
                          WHERE     CONVERT(VARCHAR(10), BOOKING_DATE, 112) = CONVERT(VARCHAR(10), GETDATE()
                                    - 1, 112)

            						  UNION

            						  SELECT    RECORD_ORDER,DATE_MODIFIED,BOOKING_DATE,RECORD_TYPE,ENTITY_REFERENCE,VEHICLE_NO,VIN,RECORD_DATA
                                      FROM      ca.VW_CV_ALIR_SUBJ
                                      WHERE    ENTITY_REFERENCE IN (
            									SELECT  PREV_ENTITY_REFERENCE
            									FROM    ca.VW_LOOKUP_COVERALL_CHANGING_NAICS chgNaic
                              WHERE   CONVERT(VARCHAR(10), BOOKING_DATE, 112) = CONVERT(VARCHAR(10), GETDATE() - 1, 112)
                              AND     RIGHT(ENTITY_REFERENCE,3) = '000'
                              AND     chgNaic.BOOKING_DATE IS NOT NULL)

                        ) AS cv_alir
              INNER JOIN (

              	SELECT	p1.ENTITY_REFERENCE
              			, pols.DISPLAY_POLICY_NUMBER
              			, pols.RENEWAL_COUNTER
              			, pols.REVISION_NUMBER
              			, pols.TRANSACTION_CODE
              	FROM (

                  -- Max revision changed previous day
              		SELECT DISPLAY_POLICY_NUMBER
              			, RENEWAL_COUNTER
              			, MAX(REVISION_NUMBER) AS REVISION_NUMBER
              			, TRANSACTION_CODE
              		FROM ca.RT_MIS_QUOTE_POLICIES pol
              		WHERE pol.PRODUCT_CODE = 'CA'
              		AND ENTITY_TYPE = 'POLICY'
              		AND BOOKING_DATE IS NOT NULL
              		AND CONVERT(VARCHAR(10), pol.BOOKING_DATE, 112) = CONVERT(VARCHAR(10), GETDATE() - 1, 112)
              		GROUP BY DISPLAY_POLICY_NUMBER
              			, RENEWAL_COUNTER
              			, TRANSACTION_CODE

              		UNION

                  -- NB or RW created previous day
              		SELECT DISPLAY_POLICY_NUMBER
              			, RENEWAL_COUNTER
              			, REVISION_NUMBER
              			, TRANSACTION_CODE
              		FROM ca.RT_MIS_QUOTE_POLICIES pol
              		WHERE pol.PRODUCT_CODE = 'CA'
              		AND ENTITY_TYPE = 'POLICY'
              		AND BOOKING_DATE IS NOT NULL
              		AND CONVERT(VARCHAR(10), pol.BOOKING_DATE, 112) = CONVERT(VARCHAR(10), GETDATE() - 1, 112)
              		AND REVISION_NUMBER = 0

              		UNION

              		SELECT DISPLAY_POLICY_NUMBER
              			, RENEWAL_COUNTER
              			, REVISION_NUMBER
              			, TRANSACTION_CODE
              		FROM ca.RT_MIS_QUOTE_POLICIES pol
              		WHERE ENTITY_REFERENCE IN (
              			SELECT	RENEWAL_OF_NUMBER
              			FROM	ca.RT_MIS_QUOTE_POLICIES
              			WHERE	PRODUCT_CODE = 'CA'
              			AND		ENTITY_TYPE = 'POLICY'
              			AND		BOOKING_DATE IS NOT NULL
              			AND CONVERT(VARCHAR(10), BOOKING_DATE, 112) = CONVERT(VARCHAR(10), GETDATE() - 1, 112)
              		)
              		and pol.BOOKING_DATE IS NOT NULL

              ) pols
              INNER JOIN AW_SRC.ca.RT_MIS_QUOTE_POLICIES p1 ON pols.DISPLAY_POLICY_NUMBER = p1.DISPLAY_POLICY_NUMBER
              												AND pols.RENEWAL_COUNTER = p1.RENEWAL_COUNTER
              												AND pols.REVISION_NUMBER = p1.REVISION_NUMBER
              												AND pols.TRANSACTION_CODE = p1.TRANSACTION_CODE

            ) pols ON cv_alir.ENTITY_REFERENCE = pols.ENTITY_REFERENCE

                WHERE   RECORD_DATA IS NOT NULL
                ORDER BY SUBSTRING(CV_ALIR.entity_reference, 15, 4) ASC ,
                        CV_ALIR.entity_reference ASC ,
                        CV_ALIR.vehicle_no ASC ,
                        CV_ALIR.record_order ASC

        SELECT  @record_count = COUNT(*)
        FROM    ca.CA_ALIR_RECORDS
        WHERE   record_order != 0
                AND BATCH_ID = @batch_group_id
                AND FILE_ID = @cvalirfile_id

	-- Insert the footer record
	-- Record count does not include header and footer records
        INSERT  INTO ca.CA_ALIR_RECORDS
                ( BATCH_ID ,
                  FILE_ID ,
                  RECORD_ORDER ,
                  DATE_MODIFIED ,
                  RECORD_TYPE ,
                  ENTITY_REFERENCE ,
                  VEHICLE_NO ,
                  VIN ,
                  RECORD_DATA
                )
                SELECT  @batch_group_id ,
                        @cvalirfile_id ,
                        RECORD_ORDER ,
                  DATE_MODIFIED ,
                  RECORD_TYPE ,
                  ENTITY_REFERENCE ,
                  VEHICLE_NO ,
                  VIN ,
                        REPLACE(RECORD_DATA, 'EFTR000000000',
                                'EFTR' + REPLICATE('0',
                                                   9
                                                   - LEN(CONVERT(NVARCHAR(9), @record_count)))
                                + CONVERT(NVARCHAR(9), @record_count))
                FROM    ca.VW_CV_ALIR_EFTR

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
