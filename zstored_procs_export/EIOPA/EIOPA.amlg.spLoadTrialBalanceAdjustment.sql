-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadTrialBalanceAdjustment


CREATE PROCEDURE [amlg].[spLoadTrialBalanceAdjustment]
	(
		@vchJurisdictionCode VARCHAR(255),
		@intAuditKey INT,
		@intDateKey INT,
		@bitMaintainHistory BIT = 1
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
	**		2021-04-01  Colin Daley         SD-145060: As part of automating adjustment upload, use latest set of data from staging tables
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
		@vdt_data_datetime = CONVERT(DATETIME,CONVERT(VARCHAR(8),@intDateKey),112)

BEGIN TRY 
	BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		DECLARE @TodayDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), GETDATE(), 112)),
				@DataSourceKey INT,
				@intUSDKey INT,
				@intSunPeriod INT = @intDateKey/10000*1000+(@intDateKey%10000)/100, --nasty reformat
				@stgTrialBalanceAdjustmentEtlLogId int = (SELECT ISNULL(MAX(stg.[EtlLogId]),0) FROM stg.TrialBalanceAdjustment stg WHERE stg.[JurisdictionCode] = @vchJurisdictionCode)


		IF @intAuditKey IS NULL
		BEGIN
			EXECUTE [amlg].[spGenerateAuditInfo] @vchAuditType = 'Regular Load', @intEtlLogId=0, @intAuditKey=@intAuditKey OUTPUT
		END

		EXEC [amlg].[spLoadTrialBalanceAdjustmentDummyDimensions] @vchJurisdictionCode,	@intAuditKey

		SELECT	@DataSourceKey = [DataSourceKey]
		FROM	[amlg].[dimDataSource]
		WHERE	[DataSourceName] = 'Trial Balance Adjustment'

		--TB Adjustments are not ascribed a currency (we don't reconcile at currency level anyway) so let's assume USD for simplicity
		SELECT	@intUSDKey = [CurrencyKey]
		FROM	[amlg].[dimCurrency]
		WHERE	[IsCurrent] = 1
		AND		[CurrencyCode] = 'USD'

		SELECT	@intDateKey [AccountingDateKey],
				1.0 [d_c]
		INTO	#at
		UNION
		SELECT	rvdt.[DateKey] [AccountingDateKey],
				-1 [d_c]
		FROM	[amlg].[dimDate] accdt
		JOIN	[amlg].[dimDate] rvdt ON accdt.[MonthPeriodEnd] = rvdt.[Date]
		WHERE	accdt.[DateKey] = @intDateKey

		SELECT	@intAuditKey [InsertAuditKey],
				@DataSourceKey [DataSourceKey],
				ISNULL(tba.[AdjustmentDescription], '') [src_Code],
				uwy.[YearKey],
				@intUSDKey [OriginalCurrencyKey],
				lc.[LedgerCodeKey],
				la.[LedgerAccountKey],
				at.[AccountingDateKey],
				@TodayDateKey [EdwDateKey],
				tba.[AmountUSD] * at.d_c [AmountOrig],
				tba.[AmountUSD] * at.d_c [AmountUSD]
		INTO	#tmpTrialBalanceAdjustment
		FROM	[stg].[TrialBalanceAdjustment] tba
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[IsCurrent] = 1 AND jur.[JurisdictionCode] = tba.[JurisdictionCode]
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[HashValue] = CONVERT(VARCHAR(36), HASHBYTES('SHA1',
																'Trial Balance Adjustment|' +
																tba.[L01] + '|' +
																tba.[L03] + '|' +
																tba.[L06] + '|' +
																ISNULL([UnderwritingYear], '') COLLATE DATABASE_DEFAULT + '|' +
																ISNULL(CONVERT(VARCHAR(255), jur.JurisdictionKey), '') 
																))
		JOIN	[amlg].[dimLedgerAccount] la ON la.[LedgerAccountCode] = tba.[LedgerAccountCode] AND la.[IsCurrent] = 1
		--JOIN	[amlg].[dimDate] prd ON CONVERT(INT, [Period] + '01') = prd.[Date]
		JOIN	[amlg].[dimYear] uwy ON CONVERT(INT, [UnderwritingYear]) = uwy.[Year]
		CROSS JOIN #at at
		WHERE	tba.[JurisdictionCode] = @vchJurisdictionCode
		AND		tba.[Period] = @intSunPeriod
		AND		tba.EtlLogId = @stgTrialBalanceAdjustmentEtlLogId

		IF @bitMaintainHistory = 1 
		BEGIN
			INSERT INTO #tmpTrialBalanceAdjustment WITH (TABLOCK)
			( 
				[InsertAuditKey],
				[DataSourceKey],
				[src_Code],
				[YearKey],
				[OriginalCurrencyKey],
				[LedgerCodeKey],
				[LedgerAccountKey],
				[AccountingDateKey],
				[EdwDateKey],
				[AmountOrig],
				[AmountUSD]
			)
			SELECT 
				@intAuditKey, 
				lt.[DataSourceKey],
				lt.[src_Code],
				lt.[YearKey],
				lt.[OriginalCurrencyKey],
				lt.[LedgerCodeKey],
				lt.[LedgerAccountKey],
				lt.[AccountingDateKey],
				@TodayDateKey [EdwDateKey],
				lt.[AmountOrig] *-1,
				lt.[AmountUSD] *-1
			FROM	[amlg].[fctLedgerTransaction] lt
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = lt.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			JOIN	#at at ON at.[AccountingDateKey] = lt.[AccountingDateKey]
			WHERE	lt.[DataSourceKey] = @DataSourceKey
		END
		ELSE
		BEGIN
			DELETE	lt
			FROM	[amlg].[fctLedgerTransaction] lt
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = lt.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			JOIN	#at at ON at.[AccountingDateKey] = lt.[AccountingDateKey]
			WHERE	lt.[DataSourceKey] = @DataSourceKey
		END

		INSERT INTO [amlg].[fctLedgerTransaction] WITH (TABLOCK)
		(  
			[InsertAuditKey],
			[DataSourceKey],
			[src_Code],
			[YearKey],
			[OriginalCurrencyKey],
			[LedgerCodeKey],
			[LedgerAccountKey],
			[AccountingDateKey],
			[EdwDateKey],
			[AmountOrig],
			[AmountUSD]
		)
		SELECT	[InsertAuditKey],
				[DataSourceKey],
				[src_Code],
				[YearKey],
				[OriginalCurrencyKey],
				[LedgerCodeKey],
				[LedgerAccountKey],
				[AccountingDateKey],
				[EdwDateKey],
				SUM([AmountOrig]) [AmountOrig],
				SUM([AmountUSD]) [AmountUSD]
		FROM #tmpTrialBalanceAdjustment
		GROUP BY [InsertAuditKey],
				[DataSourceKey],
				[src_Code],
				[YearKey],
				[OriginalCurrencyKey],
				[LedgerCodeKey],
				[LedgerAccountKey],
				[AccountingDateKey],
				[EdwDateKey]
		HAVING	SUM([AmountOrig]) != 0
			OR	SUM([AmountUSD]) != 0
			
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
		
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
			@pn_max_external_event_id  = @vn_max_event_id,
			@ps_parameter = @vchJurisdictionCode			
						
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
        @pn_max_processed_event_id = @vn_max_event_id,
		@ps_parameter = @vchJurisdictionCode
            
	/*Log error in error_log table */

    EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'

	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	

