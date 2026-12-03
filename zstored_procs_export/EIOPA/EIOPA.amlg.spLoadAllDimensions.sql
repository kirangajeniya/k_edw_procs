-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadAllDimensions


CREATE PROCEDURE [amlg].[spLoadAllDimensions]
	(
		@vchJurisdictionCode VARCHAR(255) = NULL,
		@intAuditKey INT = NULL,
		@intEtlLogId INT = 0,
		@dtPeriodStart DATETIME,
		@dtPeriodEnd DATETIME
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

		SET XACT_ABORT ON

		IF @intAuditKey IS NULL
		BEGIN
			EXECUTE [amlg].[spGenerateAuditInfo]    @vchAuditType = 'Regular Load', @intEtlLogId=@intEtlLogId, @intAuditKey=@intAuditKey OUTPUT
		END


		IF NOT @intAuditKey IS NULL
		BEGIN
			--Split into chunks of dependant running order
			EXEC [amlg].[spLoadParticipant]											@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd
			EXEC [amlg].[spLoadCurrency]											@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd
			EXEC [amlg].[spLoadSolvencyRegion]										@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd
			EXEC [amlg].[spLoadJurisdiction]										@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd
			EXEC [amlg].[spLoadLineOfBusiness]										@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd
			EXEC [amlg].[spLoadMeasureType]											@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd
			EXEC [amlg].[spLoadSolvencyClass]										@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd
			EXEC [amlg].[spLoadRiskCode]											@intAuditKey=@intAuditKey

			EXEC [amlg].[spLoadCountry]												@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd
			EXEC [amlg].[spLoadLedger]												@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd
			EXEC [amlg].[spLoadLocation]											@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd
			EXEC [amlg].[spLoadEdwLineOfBusiness]									@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd
			EXEC [amlg].[spLoadLedgerAccount]										@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd
	
			EXEC [amlg].[spLoadAccountingTreatment]									@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd
			EXEC [amlg].[spLoadBranch]												@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd
			EXEC [amlg].[spLoadInsurer]												@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd
	
			EXEC [amlg].[spLoadMaterialCurrency]									@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd

			IF NOT @vchJurisdictionCode IS NULL
			BEGIN
				EXEC [amlg].[spLoadOrganisation]		@vchJurisdictionCode=@vchJurisdictionCode,	@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd
				EXEC [amlg].[spLoadEdwLedgerCode]		@vchJurisdictionCode=@vchJurisdictionCode,	@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd
				EXEC [amlg].[spLoadClaimDetail]			@vchJurisdictionCode=@vchJurisdictionCode,	@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd
				EXEC [amlg].[spLoadPolicyContract]		@vchJurisdictionCode=@vchJurisdictionCode,	@intAuditKey=@intAuditKey, @dtPeriodStart=@dtPeriodStart, @dtPeriodEnd=@dtPeriodEnd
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
