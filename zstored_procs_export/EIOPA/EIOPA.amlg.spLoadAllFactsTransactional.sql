-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadAllFactsTransactional


CREATE PROCEDURE [amlg].[spLoadAllFactsTransactional]
	(
		@vchJurisdictionCode VARCHAR(255) = NULL,
		@intAuditKey INT = NULL,
		@intEtlLogId INT = 0,
		@dtPeriodStart DATETIME,
		@dtPeriodEnd DATETIME,
		@bitMaintainHistory BIT = 1
	)
AS

DECLARE @vs_process_name VARCHAR(100) ,
    @vn_last_processed_event_id BIGINT ,
    @vn_max_event_id BIGINT ,
    @vdt_process_start_datetime DATETIME ,
    @vdt_process_end_datetime DATETIME ,
    @vdt_data_datetime DATETIME ,
    @vn_rows_processed BIGINT ,
    @vs_user_message VARCHAR(8000) ,
    @vn_error INT ,
    @vn_error_severity INT ,
    @vn_error_state INT ,
    @vs_object_name VARCHAR(50) 

SELECT	@vn_error = 0,
		@vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID),
		@vn_rows_processed = 0,
		@vdt_process_start_datetime = CURRENT_TIMESTAMP,
		@vdt_data_datetime = @dtPeriodEnd

BEGIN TRY 
	--BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		IF @intAuditKey IS NULL
		BEGIN
			EXECUTE [amlg].[spGenerateAuditInfo]    @vchAuditType= 'Regular Load', @intEtlLogId=@intEtlLogId, @intAuditKey=@intAuditKey OUTPUT
		END

		IF NOT @intAuditKey IS NULL
		BEGIN
			EXEC [amlg].[spLoadExchangeRate]		@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd, @bitMaintainHistory=@bitMaintainHistory
	
			IF NOT @vchJurisdictionCode IS NULL
			BEGIN
				-- build bridging tables
				EXEC [amlg].[spLoadBrdgeRiskSplit]	@vchJurisdictionCode=@vchJurisdictionCode,	@intAuditKey=@intAuditKey

				-- build facts
				EXEC [amlg].[spLoadUnderwriting]	@vchJurisdictionCode=@vchJurisdictionCode,	@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd, @bitMaintainHistory=@bitMaintainHistory
				EXEC [amlg].[spLoadEarnings]		@vchJurisdictionCode=@vchJurisdictionCode,	@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd, @bitMaintainHistory=@bitMaintainHistory
				EXEC [amlg].[spLoadClaim]			@vchJurisdictionCode=@vchJurisdictionCode,	@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd, @bitMaintainHistory=@bitMaintainHistory
				EXEC [amlg].[spLoadIBNR]			@vchJurisdictionCode=@vchJurisdictionCode,	@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd, @bitMaintainHistory=@bitMaintainHistory
			END
		END

		--------------------------------------------------------------------------------------------
		/*Gather info for etl_controller*/
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
		SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
											@vn_max_event_id)                                                      

		/*Update etl_controller:*/
                       
		EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
			@pn_rows_processed = @vn_rows_processed,
			@pdt_data_datetime = @vdt_data_datetime,
			@pdt_process_start_datetime = @vdt_process_start_datetime,
			@pdt_process_end_datetime = @vdt_process_end_datetime,
			@pn_error_number = @vn_error, @ps_comment = NULL,
			@pn_max_processed_event_id = @vn_max_event_id,
			@ps_parameter = @vchJurisdictionCode
							
	--COMMIT TRANSACTION
  
END TRY

BEGIN CATCH
        
    /*IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END
	*/
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
	SET @vs_user_message = ERROR_MESSAGE();
    SET @vn_error_severity = ERROR_SEVERITY();
    SET @vn_error_state = ERROR_STATE();
                
	/*Update etl_controller:*/
    EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_data_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
        @pn_max_processed_event_id = @vn_max_event_id,
		@ps_parameter = @vchJurisdictionCode
            
	/*Log error in error_log table */
    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'
			
	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH
