-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadSubLedgerTransaction


CREATE PROCEDURE [amlg].[spLoadSubLedgerTransaction]
	(
		@vchJurisdictionCode VARCHAR(255),
		@intAuditKey INT,
		@dtPeriodStart DATETIME,
		@dtPeriodEnd DATETIME,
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

		DECLARE @PeriodStartDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), @dtPeriodStart, 112)),
				@PeriodEndDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), @dtPeriodEnd, 112)),
				@PeriodStartDate VARCHAR(255) = CONVERT(VARCHAR(255), YEAR(@dtPeriodStart)) + '0' + SUBSTRING(CONVERT(VARCHAR(255), @dtPeriodStart, 112), 5,2),
				@PeriodEndDate VARCHAR(255) = CONVERT(VARCHAR(255), YEAR(@dtPeriodEnd)) + '0' + SUBSTRING(CONVERT(VARCHAR(255), @dtPeriodEnd, 112), 5,2),
				@TodayDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), GETDATE(), 112)),
				@DataSourceKey INT = 5

		DECLARE	@MaxSLTDate DATETIME

		SELECT	@MaxSLTDate = CONVERT(DATETIME, LEFT(MAX(Period),4) + '-' + SUBSTRING(CONVERT(CHAR(7), MAX(Period)),6,2) + '-01')
		FROM	[Accounting].[dbo].[SubLedger_V6]

		IF @dtPeriodEnd > @MaxSLTDate
		BEGIN
			 SET @dtPeriodEnd = @MaxSLTDate
		END

		IF NOT @dtPeriodStart > @dtPeriodEnd
		BEGIN

			SELECT	@intAuditKey [InsertAuditKey],
					@DataSourceKey [DataSourceKey],
					slt.[SubLedgerID] [src_Code],
					ISNULL(yr.[YearKey], -1) [YearKey],
					ISNULL(pc.[PolicyContractKey], -1) [PolicyContractKey],
					ISNULL(cur.[CurrencyKey], -1) [OriginalCurrencyKey],
					ISNULL(lc.[LedgerCodeKey], -1) [LedgerCodeKey],
					ISNULL(at.[AccountingTreatmentKey], -1) [AccountingTreatmentKey],
					ISNULL(accdt.[DateKey], -1) [AccountingDateKey],
					@TodayDateKey [EdwDateKey],
					CONVERT(DECIMAL(18, 4), slt.[OtherAmount] * at.[Multiplier] * itd.d_c) * [la].[SubledgerMultiplier] [AmountOrig],
					CONVERT(DECIMAL(18, 4), slt.[Amount] * at.[Multiplier] * itd.d_c) * [la].[SubledgerMultiplier] [AmountUSD]
			INTO	#tmpSubLedgerTransaction
			FROM	
			(
			SELECT [L_01],[L_02],[L_03],[L_04],[L_05],[L_06],[L_07],[L_08],[L_09],[L_10],AccountCode,AccountingTreatmentID,Policy_Number,ConversionCode,PERIOD,SubLedgerID,
			 [OtherAmount],
			 [Amount]
			FROM 
			[Accounting].[dbo].[SubLedger_V6] 
			UNION ALL
			SELECT [L_01],[L_02],[L_03],[L_04],[L_05],[L_06],[L_07],[L_08],[L_09],[L_10],AccountCode,AccountingTreatmentID,Policy_Number,ConversionCode,PERIOD,SubLedgerID,
			 [OtherAmount],
			 [Amount]
			FROM 
			[Accounting].AT.[SubLedger] 
			) slt
			JOIN	[amlg].[dimLedger] ldg ON ldg.[LedgerCode] = ISNULL(RTRIM(slt.[L_01]), 'NULL') AND ldg.IsCurrent = 1
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = ldg.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[HashValue] = CONVERT(VARCHAR(36), HASHBYTES('SHA1',
																	ISNULL(CONVERT(VARCHAR(255), [L_01]), '') + '|' +
																	ISNULL(CONVERT(VARCHAR(255), [L_02]), '') + '|' +
																	ISNULL(CONVERT(VARCHAR(255), [L_03]), '') + '|' +
																	ISNULL(CONVERT(VARCHAR(255), [L_04]), '') + '|' +
																	ISNULL(CONVERT(VARCHAR(255), [L_05]), '') + '|' +
																	ISNULL(CONVERT(VARCHAR(255), [L_06]), '') + '|' +
																	ISNULL(CONVERT(VARCHAR(255), [L_07]), '') + '|' +
																	ISNULL(CONVERT(VARCHAR(255), [L_08]), '') + '|' +
																	ISNULL(CONVERT(VARCHAR(255), [L_09]), '') + '|' +
																	ISNULL(CONVERT(VARCHAR(255), [L_10]), '') + '|' +
																	ISNULL(CONVERT(VARCHAR(255), ldg.JurisdictionKey), '') 
																		))
			JOIN	[amlg].[dimLedgerAccount] la ON la.[LedgerAccountCode] = ISNULL(RTRIM(slt.[AccountCode]), 'NULL') AND la.IsCurrent = 1
			JOIN	[amlg].[dimAccountingTreatment] at ON at.[LedgerAccountKey] = la.[LedgerAccountKey] AND at.[AccountingTreatmentId] = ISNULL(slt.[AccountingTreatmentID], -1) AND at.IsCurrent = 1
			JOIN	
					(
						SELECT 'B' [LedgerAccountType], 0 AS PeriodShift, 1.0 AS d_c
						UNION ALL
						SELECT 'B' [LedgerAccountType], 1 AS PeriodShift, -1.0 AS d_c
						UNION ALL
						SELECT 'P' [LedgerAccountType], 0 AS PeriodShift, 1.0 AS d_c
					) itd ON itd.[LedgerAccountType] = la.[LedgerAccountType] 
			LEFT JOIN	[amlg].[dimPolicyContract] pc ON pc.[PolicyNumber] = slt.[Policy_Number] AND pc.[MasterPolicy] = 1 AND pc.[IsCurrent] = 1
			LEFT JOIN	[amlg].[dimYear] yr ON CONVERT(VARCHAR(255), yr.[Year]) = ISNULL(LEFT(slt.[L_10],4), '-1')
			LEFT JOIN	[amlg].[dimCurrency] cur ON cur.[CurrencyCode] = ISNULL(RTRIM(slt.[ConversionCode]), 'NULL') AND cur.IsCurrent = 1
			LEFT JOIN	[amlg].[dimDate] accdt ON  accdt.[Date] = DATEADD(month, itd.PeriodShift, DATEFROMPARTS(slt.[PERIOD] / 1000, slt.[PERIOD] % 100,1))
	
			WHERE	Period BETWEEN @PeriodStartDate AND @PeriodEndDate


			IF @bitMaintainHistory = 1 
			BEGIN
				INSERT INTO #tmpSubLedgerTransaction WITH (TABLOCK)
				( 
					[InsertAuditKey],
					[DataSourceKey],
					[src_Code],
					[YearKey],
					[PolicyContractKey],
					[OriginalCurrencyKey],
					[LedgerCodeKey],
					[AccountingTreatmentKey],
					[AccountingDateKey],
					[EdwDateKey],
					[AmountOrig],
					[AmountUSD]
				)
				SELECT 
					@intAuditKey, 
					slt.[DataSourceKey],
					slt.[src_Code],
					slt.[YearKey],
					slt.[PolicyContractKey],
					slt.[OriginalCurrencyKey],
					slt.[LedgerCodeKey],
					slt.[AccountingTreatmentKey],
					slt.[AccountingDateKey],
					@TodayDateKey,
					slt.[AmountOrig] *-1,
					slt.[AmountUSD] *-1
				FROM	[amlg].[fctSubLedgerTransaction] slt
				JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = slt.[LedgerCodeKey]
				JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
				WHERE	[AccountingDateKey] BETWEEN @PeriodStartDateKey AND @PeriodEndDateKey
			END
			ELSE
			BEGIN
				DELETE	slt
				FROM	[amlg].[fctSubLedgerTransaction] slt
				JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = slt.[LedgerCodeKey]
				JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
				WHERE	[AccountingDateKey] BETWEEN @PeriodStartDateKey AND @PeriodEndDateKey
			END

			INSERT INTO [amlg].[fctSubLedgerTransaction] WITH (TABLOCK)
			(  
				[InsertAuditKey],
				[DataSourceKey],
				[src_Code],
				[YearKey],
				[PolicyContractKey],
				[OriginalCurrencyKey],
				[LedgerCodeKey],
				[AccountingTreatmentKey],
				[AccountingDateKey],
				[EdwDateKey],
				[AmountOrig],
				[AmountUSD]
			)
			SELECT	[InsertAuditKey],
					[DataSourceKey],
					[src_Code],
					[YearKey],
					[PolicyContractKey],
					[OriginalCurrencyKey],
					[LedgerCodeKey],
					[AccountingTreatmentKey],
					[AccountingDateKey],
					[EdwDateKey],
					SUM([AmountOrig]) [AmountOrig],
					SUM([AmountUSD]) [AmountUSD]
			FROM #tmpSubLedgerTransaction
			GROUP BY [InsertAuditKey],
					[DataSourceKey],
					[src_Code],
					[YearKey],
					[PolicyContractKey],
					[OriginalCurrencyKey],
					[LedgerCodeKey],
					[AccountingTreatmentKey],
					[AccountingDateKey],
					[EdwDateKey]
			HAVING	SUM([AmountOrig]) != 0
				OR	SUM([AmountUSD]) != 0
				
			SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
		END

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

