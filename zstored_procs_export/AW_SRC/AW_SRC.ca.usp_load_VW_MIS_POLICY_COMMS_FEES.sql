-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_VW_MIS_POLICY_COMMS_FEES


CREATE PROCEDURE ca.[usp_load_VW_MIS_POLICY_COMMS_FEES]
AS	
	/*****************************************************************************
	**		Name:	 
	**		Desc:	
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		?			?					Initial Version
	-- EDW-2363-coverall-gl-refresh-extract-components
	--COV-94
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

    INSERT  INTO ca.VW_MIS_POLICY_COMMS_FEES
            ( MPM_ID ,
              MPM_TYPE ,
              MPM_POLICY_REFERENCE ,
              MPM_PRODUCER_CODE ,
              MPM_COMM_PLAN_ID ,
              MPM_COMM_PLAN_NAME ,
              MPM_COMM_PLAN_DESC ,
              MPM_COMM_PLAN_COMM ,
              MPM_IS_COMM_PLAN_PERCENT ,
              MPM_COMM_PLAN_ADJUSTMENT ,
              MPM_COMMISSION ,
              MPM_ADJUSTED_COMMISSION ,
              MPM_NET_COMMISSION ,
              MPM_IS_COMM_PLAN_TIRED ,
              MPM_SUB_POLICY_REFERENCE ,
              MPM_COMM_AVG_PERCENTAGE ,
              MPM_DATE_CREATED ,
              MPM_USER_CREATED ,
              MPM_DATE_MODIFIED ,
              MPM_USER_MODIFIED ,
              MPM_AUDIT_FLAG
            )
            SELECT  MPM_ID ,
                    MPM_TYPE ,
                    MPM_POLICY_REFERENCE ,
                    MPM_PRODUCER_CODE ,
                    MPM_COMM_PLAN_ID ,
                    MPM_COMM_PLAN_NAME ,
                    MPM_COMM_PLAN_DESC ,
                    MPM_COMM_PLAN_COMM ,
                    MPM_IS_COMM_PLAN_PERCENT ,
                    MPM_COMM_PLAN_ADJUSTMENT ,
                    MPM_COMMISSION ,
                    MPM_ADJUSTED_COMMISSION ,
                    MPM_NET_COMMISSION ,
                    MPM_IS_COMM_PLAN_TIRED ,
                    MPM_SUB_POLICY_REFERENCE ,
                    MPM_COMM_AVG_PERCENTAGE ,
                    MPM_DATE_CREATED ,
                    MPM_USER_CREATED ,
                    MPM_DATE_MODIFIED ,
                    MPM_USER_MODIFIED ,
                    MPM_AUDIT_FLAG
            FROM    (
MERGE ca.VW_MIS_POLICY_COMMS_FEES t
USING ca.STG_VW_MIS_POLICY_COMMS_FEES s
ON ( t.MPM_ID = s.MPM_ID 
	AND t.AW_IS_CURRENT = 1)
WHEN NOT MATCHED THEN
    INSERT ( MPM_ID ,
             MPM_TYPE ,
             MPM_POLICY_REFERENCE ,
             MPM_PRODUCER_CODE ,
             MPM_COMM_PLAN_ID ,
             MPM_COMM_PLAN_NAME ,
             MPM_COMM_PLAN_DESC ,
             MPM_COMM_PLAN_COMM ,
             MPM_IS_COMM_PLAN_PERCENT ,
             MPM_COMM_PLAN_ADJUSTMENT ,
             MPM_COMMISSION ,
             MPM_ADJUSTED_COMMISSION ,
             MPM_NET_COMMISSION ,
             MPM_IS_COMM_PLAN_TIRED ,
             MPM_SUB_POLICY_REFERENCE ,
             MPM_COMM_AVG_PERCENTAGE ,
             MPM_DATE_CREATED ,
             MPM_USER_CREATED ,
             MPM_DATE_MODIFIED ,
             MPM_USER_MODIFIED ,
             MPM_AUDIT_FLAG
           )
    VALUES ( s.MPM_ID ,
             s.MPM_TYPE ,
             s.MPM_POLICY_REFERENCE ,
             s.MPM_PRODUCER_CODE ,
             s.MPM_COMM_PLAN_ID ,
             s.MPM_COMM_PLAN_NAME ,
             s.MPM_COMM_PLAN_DESC ,
             s.MPM_COMM_PLAN_COMM ,
             s.MPM_IS_COMM_PLAN_PERCENT ,
             s.MPM_COMM_PLAN_ADJUSTMENT ,
             s.MPM_COMMISSION ,
             s.MPM_ADJUSTED_COMMISSION ,
             s.MPM_NET_COMMISSION ,
             s.MPM_IS_COMM_PLAN_TIRED ,
             s.MPM_SUB_POLICY_REFERENCE ,
             s.MPM_COMM_AVG_PERCENTAGE ,
             s.MPM_DATE_CREATED ,
             s.MPM_USER_CREATED ,
             s.MPM_DATE_MODIFIED ,
             s.MPM_USER_MODIFIED ,
             s.MPM_AUDIT_FLAG
           )
WHEN MATCHED AND s.MPM_DATE_MODIFIED > t.MPM_DATE_MODIFIED THEN
    UPDATE SET t.AW_IS_CURRENT = 0 ,
               t.AW_MODIFIED_DATETIME = GETDATE()
OUTPUT
    $Action Action_Out ,
    s.MPM_ID ,
    s.MPM_TYPE ,
    s.MPM_POLICY_REFERENCE ,
    s.MPM_PRODUCER_CODE ,
    s.MPM_COMM_PLAN_ID ,
    s.MPM_COMM_PLAN_NAME ,
    s.MPM_COMM_PLAN_DESC ,
    s.MPM_COMM_PLAN_COMM ,
    s.MPM_IS_COMM_PLAN_PERCENT ,
    s.MPM_COMM_PLAN_ADJUSTMENT ,
    s.MPM_COMMISSION ,
    s.MPM_ADJUSTED_COMMISSION ,
    s.MPM_NET_COMMISSION ,
    s.MPM_IS_COMM_PLAN_TIRED ,
    s.MPM_SUB_POLICY_REFERENCE ,
    s.MPM_COMM_AVG_PERCENTAGE ,
    s.MPM_DATE_CREATED ,
    s.MPM_USER_CREATED ,
    s.MPM_DATE_MODIFIED ,
    s.MPM_USER_MODIFIED ,
    s.MPM_AUDIT_FLAG) AS MERGE_OUT
            WHERE   MERGE_OUT.Action_Out = 'UPDATE';

--SELECT t.name
--	, ', s.' + c.name
--FROM sys.schemas s
--	INNER JOIN sys.tables t ON t.schema_id = s.schema_id
--	INNER JOIN sys.columns c ON c.object_id = t.object_id
--WHERE t.name = 'STG_VW_MIS_POLICY_COMMS_FEES'	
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