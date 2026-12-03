-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadAccountingTreatment


CREATE PROCEDURE [amlg].[spLoadAccountingTreatment]
	(
		@intAuditKey INT,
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
	BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		INSERT INTO [amlg].[dimAccountingTreatment]
		(
			[InsertAuditKey],
			[IsCurrent],
			[src_Code],
			[AccountingTreatmentId],
			[AccountingTreatmentName],
			[SubjectArea],
			[Multiplier],
			[LedgerAccountKey],
			[HashValue]
		)
		SELECT	@intAuditKey,
				1,
				src.[src_Code],
				src.[AccountingTreatmentId],
				src.[AccountingTreatmentName],
				src.[SubjectArea],
				src.[Multiplier],
				src.[LedgerAccountKey],
				src.[HashValue]
		FROM
		(	
			SELECT	CONVERT(VARCHAR(255), stg.[AccountingTreatmentId]) + '|' + stg.[LedgerAccountCode] [src_Code],
					stg.[AccountingTreatmentId],
					stg.[AccountingTreatmentName],
					stg.[SubjectArea],
					stg.[Multiplier],
					ISNULL(la.[LedgerAccountKey], -1) [LedgerAccountKey],
					CONVERT(VARCHAR(36), HASHBYTES('SHA1',
							CONVERT(VARCHAR(255), stg.[AccountingTreatmentId]) + '|' +
							stg.[AccountingTreatmentName] + '|' +
							stg.[SubjectArea]+ '|' +
							CONVERT(VARCHAR(255), stg.[Multiplier]) + '|' +
							CONVERT(VARCHAR(255), ISNULL(la.[LedgerAccountKey], -1))
						)) [HashValue]
			FROM
			(		
				SELECT DISTINCT 
						ISNULL(at.[AccountingTreatmentId], -1) [AccountingTreatmentId],
						CONVERT(VARCHAR(255), ISNULL(at.[Treatment], '')) [AccountingTreatmentName],
						CONVERT(VARCHAR(255), ISNULL(at.[SubjectArea], '')) [SubjectArea],
						ISNULL(CONVERT(DECIMAL(2,1), atc.[Multiplier]), 1.0) [Multiplier],
						CONVERT(VARCHAR(255), ISNULL(atc.[AccountCode], '')) [LedgerAccountCode]
				FROM [Accounting].[admin].[AccountingTreatmentControl_V6] atc
				JOIN [Accounting].[admin].[AccountingTreatment_V6] at ON at.[AccountingTreatmentID] = atc.[AccountingTreatmentID] 

				UNION

				SELECT DISTINCT 
						ISNULL(at.[AccountingTreatmentId], -1) [AccountingTreatmentId],
						CONVERT(VARCHAR(255), ISNULL(at.[Treatment], '')) [AccountingTreatmentName],
						CONVERT(VARCHAR(255), ISNULL(at.[SubjectArea], '')) [SubjectArea],
						ISNULL(CONVERT(DECIMAL(2,1), atc.[Multiplier]), 1.0) [Multiplier],
						CONVERT(VARCHAR(255), ISNULL(atc.[AccountCode], '')) [LedgerAccountCode]
				FROM [Accounting].[AT].[AccountingTreatmentControl] atc
				JOIN [Accounting].[AT].[AccountingTreatment] at ON at.[AccountingTreatmentID] = atc.[AccountingTreatmentID] 
			) stg
			LEFT JOIN	[amlg].[dimLedgerAccount] la ON stg.[LedgerAccountCode] = la.src_Code AND la.IsCurrent = 1
		) src
		WHERE NOT EXISTS
		(
			SELECT	1
			FROM	[amlg].[dimAccountingTreatment] trg
			WHERE	trg.[src_Code] = src.[src_Code]
			AND		trg.[HashValue] = src.[HashValue]
			AND		trg.IsCurrent = 1
		)
		
		SET @vn_rows_processed = @@ROWCOUNT

		UPDATE	old
		SET		IsCurrent = 0,
				UpdateAuditKey = @intAuditKey
		FROM	[amlg].[dimAccountingTreatment] old
		JOIN	[amlg].[dimAccountingTreatment] new ON old.[src_Code] = new.[src_Code] AND new.[InsertAuditKey] = @intAuditKey AND NOT old.[InsertAuditKey] = @intAuditKey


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
			@pn_max_processed_event_id = @vn_max_event_id
							
	COMMIT TRANSACTION
  
END TRY

BEGIN CATCH
        
    IF @@TRANCOUNT > 0
        BEGIN
            ROLLBACK TRANSACTION;
        END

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
        @pn_max_processed_event_id = @vn_max_event_id
            
	/*Log error in error_log table */
    EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'
			
	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH
