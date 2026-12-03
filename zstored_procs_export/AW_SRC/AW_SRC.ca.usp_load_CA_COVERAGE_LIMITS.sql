-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_CA_COVERAGE_LIMITS



CREATE PROCEDURE [CA].[usp_load_CA_COVERAGE_LIMITS]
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

			;WITH cov AS (
				SELECT ENTITY_REFERENCE
					, BATCH_GROUP_ID
					, VEHICLE_NO		
					, CASE COVERAGE_CODE
						WHEN 'COLL' THEN 'COLL'
						WHEN 'LIAB' THEN 'CBSL'
						WHEN 'MEDPAY' THEN 'MPAY'
						WHEN 'OTC' THEN 'COMP'
						WHEN 'PIP' THEN 'BPIP'
						WHEN 'UM' THEN 'UMXX'
						WHEN 'UMPD' THEN 'UMPD'
						WHEN 'APIP' THEN 'XPIP'
						WHEN 'RENTAL-VEH' THEN 'RENT'
						WHEN 'RENTAL-VEH' THEN 'RENT'
						WHEN 'RENT-OTC' THEN 'RENT'
						WHEN 'RENT-COLL' THEN 'RENT'
						WHEN 'TOWING' THEN 'TOWL'
						WHEN 'TAPES' THEN 'OTHR'
						WHEN 'SOUND' THEN 'OTHR'
						WHEN 'GAP-COLL' THEN 'OTHR'
						WHEN 'UIM' THEN 'OTHR'
						ELSE 'OTHR'
					END AS COVERAGE_CODE
					, LIMIT
					, TRANSACTION_PREMIUM
				FROM AW_SRC.CA.VW_MIS_CA_ALL_COVERAGES
				WHERE 1 = 1
				AND BATCH_GROUP_ID = (SELECT MAX(BATCH_GROUP_ID)
										FROM AW_SRC.CA.VW_MIS_CA_ALL_COVERAGES)
				AND COVERAGE_CODE IN ('COLL', 'LIAB', 'OTC', 'PIP', 'RENT-COLL', 'RENT-OTC', 'TOWING', 'UIM', 'UM', 'UMPD', 'MEDPAY' )
				AND ENTITY_REFERENCE LIKE 'P%'

				UNION 

				SELECT ENTITY_REFERENCE
					, BATCH_GROUP_ID
					, VEHICLE_NO
					, CASE COVERAGE_CODE
						WHEN 'COLL' THEN 'COLL_DEDUCTIBLE'
						WHEN 'OTC' THEN 'OTC_DEDUCTIBLE'
						END AS COVERAGE_CODE
					, DEDUCTIBLE AS LIMIT
					, TRANSACTION_PREMIUM
				FROM AW_SRC.CA.VW_MIS_CA_ALL_COVERAGES
				WHERE 1 = 1
				AND BATCH_GROUP_ID = (SELECT MAX(BATCH_GROUP_ID)
										FROM AW_SRC.CA.VW_MIS_CA_ALL_COVERAGES)
				AND COVERAGE_CODE IN ('COLL', 'OTC')
				AND ENTITY_REFERENCE LIKE 'P%'
			)

			INSERT INTO AW_SRC.CA.CA_COVERAGE_LIMITS
				(ENTITY_REFERENCE , 
				   POLICY_NUMBER ,
				   RENEWAL_COUNTER ,
				   POLICY_VERSION ,
				   BATCH_GROUP_ID ,
				   VEHICLE_NO ,
				   COLL ,
				   CBSL ,
				   MPAY ,
				   COMP ,
				   BPIP ,
				   UMXX ,
				   UMPD ,
				   XPIP ,
				   RENT ,
				   TOWL ,
				   OTHR ,
				   COLL_DEDUCTIBLE ,
				   OTC_DEDUCTIBLE ,
				   TRANSACTION_PREMIUM)
			SELECT ENTITY_REFERENCE ,
				   POLICY_NUMBER ,
				   RENEWAL_COUNTER ,
				   POLICY_VERSION ,
				   BATCH_GROUP_ID ,
				   VEHICLE_NO ,
				   COLL ,
				   CBSL ,
				   MPAY ,
				   COMP ,
				   BPIP ,
				   UMXX ,
				   UMPD ,
				   XPIP ,
				   RENT ,
				   TOWL ,
				   OTHR ,
				   COLL_DEDUCTIBLE ,
				   OTC_DEDUCTIBLE ,
				   TRANSACTION_PREMIUM
			FROM (
			MERGE AW_SRC.CA.CA_COVERAGE_LIMITS AS t
				USING (SELECT ENTITY_REFERENCE
								, '6000' + SUBSTRING(ENTITY_REFERENCE,11,4) AS POLICY_NUMBER
								, SUBSTRING(ENTITY_REFERENCE,15,1) AS RENEWAL_COUNTER
								, SUBSTRING(ENTITY_REFERENCE,16,3) AS POLICY_VERSION
								, BATCH_GROUP_ID
								, VEHICLE_NO
								, [COLL] AS [COLL]
								, [CBSL] AS [CBSL]
								, [MPAY] AS [MPAY]
								, [COMP] AS [COMP]
								, [BPIP] AS [BPIP]
								, [UMXX] AS [UMXX]
								, [UMPD] AS [UMPD]
								, [XPIP] AS [XPIP]
								, [RENT] AS [RENT]
								, [TOWL] AS [TOWL]
								, [OTHR] AS [OTHR]
								, [COLL_DEDUCTIBLE] AS [COLL_DEDUCTIBLE]
								, [OTC_DEDUCTIBLE] AS [OTC_DEDUCTIBLE]
								, TRANSACTION_PREMIUM
							FROM 
							(SELECT ENTITY_REFERENCE
								, BATCH_GROUP_ID
								, VEHICLE_NO
								, COVERAGE_CODE
								, LIMIT
								, TRANSACTION_PREMIUM
							FROM cov) AS  x
							PIVOT (
								SUM(LIMIT) FOR COVERAGE_CODE IN ([COLL],[CBSL],[MPAY],[COMP],[BPIP],[UMXX],[UMPD],[XPIP],[RENT],[TOWL],[OTHR], [COLL_DEDUCTIBLE], [OTC_DEDUCTIBLE])
							) AS pvt) AS s
				ON t.POLICY_NUMBER = s.POLICY_NUMBER
					AND t.VEHICLE_NO = s.VEHICLE_NO
					AND t.TRANSACTION_PREMIUM = s.TRANSACTION_PREMIUM
					AND t.IS_CURRENT = 1
				WHEN MATCHED THEN
					UPDATE SET t.MODIFY_DATETIME = GETDATE()
						, IS_CURRENT = 0
				WHEN NOT MATCHED THEN 
					INSERT (ENTITY_REFERENCE ,
						   POLICY_NUMBER ,
						   RENEWAL_COUNTER ,
						   POLICY_VERSION ,
						   BATCH_GROUP_ID ,
						   VEHICLE_NO ,
						   COLL ,
						   CBSL ,
						   MPAY ,
						   COMP ,
						   BPIP ,
						   UMXX ,
						   UMPD ,
						   XPIP ,
						   RENT ,
						   TOWL ,
						   OTHR ,
						   COLL_DEDUCTIBLE ,
						   OTC_DEDUCTIBLE ,
						   TRANSACTION_PREMIUM)
					VALUES (s.ENTITY_REFERENCE ,
						   s.POLICY_NUMBER ,
						   s.RENEWAL_COUNTER ,
						   s.POLICY_VERSION ,
						   s.BATCH_GROUP_ID ,
						   s.VEHICLE_NO ,
						   s.COLL ,
						   s.CBSL ,
						   s.MPAY ,
						   s.COMP ,
						   s.BPIP ,
						   s.UMXX ,
						   s.UMPD ,
						   s.XPIP ,
						   s.RENT ,
						   s.TOWL ,
						   s.OTHR ,
						   s.COLL_DEDUCTIBLE ,
						   s.OTC_DEDUCTIBLE ,
						   s.TRANSACTION_PREMIUM)
					OUTPUT $Action ACTION_OUT ,
						s.ENTITY_REFERENCE ,
						s.POLICY_NUMBER ,
						s.RENEWAL_COUNTER ,
						s.POLICY_VERSION ,
						s.BATCH_GROUP_ID ,
						s.VEHICLE_NO ,
						s.COLL ,
						s.CBSL ,
						s.MPAY ,
						s.COMP ,
						s.BPIP ,
						s.UMXX ,
						s.UMPD ,
						s.XPIP ,
						s.RENT ,
						s.TOWL ,
						s.OTHR ,
						s.COLL_DEDUCTIBLE ,
						s.OTC_DEDUCTIBLE ,
						s.TRANSACTION_PREMIUM) AS MERGE_OUT
			WHERE   MERGE_OUT.Action_Out = 'UPDATE'
			
	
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
