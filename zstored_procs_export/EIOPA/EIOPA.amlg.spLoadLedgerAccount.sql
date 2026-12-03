-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadLedgerAccount


CREATE PROCEDURE [amlg].[spLoadLedgerAccount]
	(
		@intAuditKey INT,
		@dtPeriodStart DATETIME,
		@dtPeriodEnd DATETIME
	)
AS

	/*****************************************************************************
	**		Name:	[amlg].[spLoad*]
	**		Desc:	This proc loads data into
	**          EIOPA.amlg.*
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2019-07-04	Max Hill			Adding to dbo.etl_controller
	******************************************************************************/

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
	
SELECT	@vn_error = 0,
		@vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID),
		@vn_rows_processed = 0,
		@vdt_process_start_datetime = CURRENT_TIMESTAMP,
		@vdt_data_datetime = @dtPeriodEnd

BEGIN TRY 
	BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		SELECT	stg.[src_Code],
				stg.[LedgerAccountCode],
				stg.[LedgerAccountName],
				stg.[LedgerAccountType],
				stg.[IsTechnical],
				stg.[SubledgerMultiplier],
				ISNULL(mt.[MeasureTypeKey], -1) [MeasureTypeKey],
				CONVERT(VARCHAR(36), HASHBYTES('SHA1',
						ISNULL(stg.[src_Code], '') + '|' +
						ISNULL(stg.[LedgerAccountCode], '') + '|' +
						ISNULL(stg.[LedgerAccountName], '') + '|' +
						ISNULL(stg.[LedgerAccountType], '') + '|' +
						ISNULL(CONVERT(CHAR(1), stg.[IsTechnical]), '') + '|' +
						ISNULL(CONVERT(VARCHAR(255), mt.[MeasureTypeKey]), '-1')+ '|' +
						ISNULL(CONVERT(CHAR(2), stg.[SubledgerMultiplier]), '') 
					)) [HashValue]
			INTO	#stgLedgerCode
			FROM 
			(	
				SELECT	CONVERT(VARCHAR(255), [Code] ) [src_Code],
						CONVERT(VARCHAR(255), [Code] ) [LedgerAccountCode],
						CONVERT(VARCHAR(255), ISNULL([Name], 'NULL') ) [LedgerAccountName],
						CONVERT(VARCHAR(255), ISNULL([Type], 'NULL') ) [LedgerAccountType],
						CASE WHEN [Technical] = 'Y' THEN 1 ELSE 0 END IsTechnical,
						[Measure Type_Code],
						CONVERT(INT, ISNULL([Subledger Multiplier], 1)) [SubledgerMultiplier]
				FROM	MDS.mdm.Sun_Ledger_Code slc
				WHERE	(slc.EnterDateTime BETWEEN @dtPeriodStart AND @dtPeriodEnd
				OR		slc.LastChgDateTime BETWEEN @dtPeriodStart AND @dtPeriodEnd)
			) stg
			LEFT JOIN	[amlg].[dimMeasureType] mt ON stg.[Measure Type_Code] = mt.src_Code AND mt.IsCurrent = 1
	
		INSERT INTO [amlg].[dimLedgerAccount]
		(
			[InsertAuditKey],
			[IsCurrent],
			[src_Code],
			[LedgerAccountCode],
			[LedgerAccountName],
			[LedgerAccountType],
			[IsTechnical],
			[MeasureTypeKey],
			[SubledgerMultiplier],
			[HashValue]
		)
		SELECT	@intAuditKey,
				1,
				src.[src_Code],
				src.[LedgerAccountCode],
				src.[LedgerAccountName],
				src.[LedgerAccountType],
				src.[IsTechnical],
				src.[MeasureTypeKey],
				src.[SubledgerMultiplier],
				src.[HashValue]
		FROM
		(	
			SELECT	stg.[src_Code],
					stg.[LedgerAccountCode],
					stg.[LedgerAccountName],
					stg.[LedgerAccountType],
					stg.[IsTechnical],
					stg.[MeasureTypeKey],
					stg.[SubledgerMultiplier],
					CONVERT(VARCHAR(36), HASHBYTES('SHA1',
							ISNULL(stg.[src_Code], '') + '|' +
							ISNULL(stg.[LedgerAccountCode], '') + '|' +
							ISNULL(stg.[LedgerAccountName], '') + '|' +
							ISNULL(stg.[LedgerAccountType], '') + '|' +
							ISNULL(CONVERT(CHAR(1), stg.[IsTechnical]), '') + '|' +
							ISNULL(CONVERT(VARCHAR(255), stg.[MeasureTypeKey]), '-1') + '|' +
							ISNULL(CONVERT(CHAR(2), stg.[SubledgerMultiplier]), '') 
						)) [HashValue]
			FROM #stgLedgerCode stg
		) src
		WHERE NOT EXISTS
		(
			SELECT	1
			FROM	[amlg].[dimLedgerAccount] trg
			WHERE	trg.[src_Code] = src.[src_Code]
		)
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		UPDATE	old
		SET		old.[LedgerAccountName] = new.[LedgerAccountName],
				old.[LedgerAccountType] = new.[LedgerAccountType],
				old.[IsTechnical] = new.[IsTechnical],
				old.[MeasureTypeKey] = new.[MeasureTypeKey],
				old.[SubledgerMultiplier] = new.[SubledgerMultiplier],
				old.[HashValue] = new.[HashValue],
				old.[UpdateAuditKey] = @intAuditKey
		FROM	[amlg].[dimLedgerAccount] old
		JOIN	#stgLedgerCode new ON old.[src_Code] = new.[src_Code] 
		WHERE	old.[IsCurrent] = 1
		AND NOT old.[HashValue] = new.[HashValue]

		DROP TABLE #stgLedgerCode
		
		--------------------------------------------------------------------------------------------
		
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
		SELECT  @vn_max_event_id =  ETL.dbo.get_day_key(GETDATE()) --ISNULL(@vn_last_processed_event_id, @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
			@pn_rows_processed = @vn_rows_processed,
			@pdt_data_datetime = @vdt_data_datetime,
			@pdt_process_start_datetime = @vdt_process_start_datetime,
			@pdt_process_end_datetime = @vdt_process_end_datetime,
			@pn_error_number = @vn_error, @ps_comment = NULL,
			@pn_max_processed_event_id = @vn_max_event_id,
			@pn_max_external_event_id  = @vn_max_event_id	
						
    COMMIT TRANSACTION 

END TRY

BEGIN CATCH
        
    IF @@TRANCOUNT > 0 
        BEGIN
            ROLLBACK TRANSACTION ;
        END

    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
	SET @vs_user_message = ERROR_MESSAGE() ;
    SET @vn_error_severity = ERROR_SEVERITY() ;
    SET @vn_error_state = ERROR_STATE() ;

	/*Update etl_controller:*/

    EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_data_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
        @pn_max_processed_event_id = @vn_max_event_id
            
	/*Log error in error_log table */

    EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'

	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	

