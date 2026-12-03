-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadManualAdjustmentsUnderwriting


CREATE PROCEDURE amlg.spLoadManualAdjustmentsUnderwriting
	(
		@vchJurisdictionCode VARCHAR(255) = NULL,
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
	**		2019-11-06  Colin Daley			EDW-3612 Adding TPA Fees	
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
		@vdt_data_datetime = @dtPeriodEnd

BEGIN TRY 
	BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		DECLARE @StartDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), @dtPeriodStart, 112)),
				@EndDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), @dtPeriodEnd, 112)),
				@TodayDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), GETDATE(), 112)),
				@DataSourceKey INT = 6,
				@stgManualAdjustmentEtlLogId int = (SELECT ISNULL(MAX(stg.[EtlLogId]),0) FROM stg.ManualAdjustment stg WHERE stg.[JurisdictionCode] = @vchJurisdictionCode)

		SELECT	@intAuditKey InsertAuditKey,
				@DataSourceKey DataSourceKey,
				ma.[AdjustmentDescription] [src_Code],
				ma.InternalCessionPercent,
				ma.[UnderwritingYear] [YearKey],
				ccyOrig.[CurrencyKey] AS [OriginalCurrencyKey],
				sc.[SolvencyClassKey],
				accdt.DateKey [AccountingDateKey],
				@TodayDateKey [EdwDateKey],
				19000100 [SettlementDueDateKey],
				prt.[ParticipantKey],
				loc.[LocationKey] [SolvencyLocationKey],
				loc.[LocationKey] [SCRLocationKey],
				ISNULL([rcc].[RiskCodeKey],-1) AS [RiskCodeKey],
			
				CONVERT(DECIMAL(18,4), (ma.[GrossWrittenPremiumUSD]/xr.[ExchangeRate])*at.d_c) [GrossWrittenPremiumOrig],
				CONVERT(DECIMAL(18,4), (ma.[BrokerageUSD]/xr.[ExchangeRate])*at.d_c) [BrokerageOrig],	
				CONVERT(DECIMAL(18,4), (ma.[CommissionUSD]/xr.[ExchangeRate])*at.d_c) [CommissionOrig],	
				CONVERT(DECIMAL(18,4), (ma.[TaxUSD]/xr.[ExchangeRate])*at.d_c) [TaxOrig],
				CONVERT(DECIMAL(18,4), (ma.[MiscellaneousExpensesUSD]/xr.[ExchangeRate])*at.d_c) [MiscellaneousExpensesOrig],
				CONVERT(DECIMAL(18,4), ma.[GrossWrittenPremiumUSD]*at.d_c) [GrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), ma.[ExternalCedeGrossWrittenPremiumUSD]*at.d_c) [ExternalCedeGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), ma.[InternalCedeGrossWrittenPremiumUSD]*at.d_c) [InternalCedeGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), ma.[BrokerageUSD]*at.d_c) [BrokerageUSD],	
				CONVERT(DECIMAL(18,4), ma.[CommissionUSD]*at.d_c) [CommissionUSD],	
				CONVERT(DECIMAL(18,4), ma.[ExternalCedeBrokerageUSD]*at.d_c) [ExternalCedeBrokerageUSD],
				CONVERT(DECIMAL(18,4), ma.[ExternalCedeCommissionUSD]*at.d_c) [ExternalCedeCommissionUSD],
				CONVERT(DECIMAL(18,4), ma.[InternalCedeCedingCommissionUSD]*at.d_c) [InternalCedeCedingCommissionUSD],
				CONVERT(DECIMAL(18,4), ma.[ICPCedingCommissionIncomeUSD]*at.d_c) [ICPCedingCommissionIncomeUSD],
				CONVERT(DECIMAL(18,4), ma.[TaxUSD]*at.d_c) [TaxUSD],
				CONVERT(DECIMAL(18,4), ma.[ExternalCedeTaxUSD]*at.d_c) [ExternalCedeTaxUSD],
				CONVERT(DECIMAL(18,4), ma.[MiscellaneousExpensesUSD]*at.d_c) [MiscellaneousExpensesUSD],
				CONVERT(DECIMAL(18,4), ma.[TPAFeesUSD]*at.d_c) [TPAFeesUSD],
				CONVERT(DECIMAL(18,4), ma.[InternalCedeTPAFeesUSD]*at.d_c) [InternalCedeTPAFeesUSD],
				pcHashValue = CONVERT(VARCHAR(36), HASHBYTES('SHA1',
														'Manual Adjustment|' +
														ISNULL(CONVERT(VARCHAR(255), loc.[LocationKey]), '') + '|' +
														ISNULL(CONVERT(VARCHAR(255), ma.[InceptionDate], 112), '')
															)),
				lcHashValue = CONVERT(VARCHAR(36), HASHBYTES('SHA1',
														'Manual Adjustment|' +
														ma.[L01]+ '|' +
														ma.[L03]+ '|' +
														ISNULL(CONVERT(VARCHAR(255), ldg.JurisdictionKey), '') 
														)),
				orgHashValue = CONVERT(VARCHAR(36), HASHBYTES('SHA1',
														'Manual Adjustment|'
														+ ISNULL(ma.[ProductGroup], '') + '|' +
														+ ISNULL(ma.[ActuarialLOB], '') 
														))
		INTO	#tmpMA
		FROM	[stg].[ManualAdjustment] ma
		JOIN	
		(
			SELECT 'Reverse' AS AdjType, 0 AS PeriodShift, 1.0 AS d_c
			UNION ALL
			SELECT 'Reverse' AS AdjType, 1 AS PeriodShift, -1.0 AS d_c
			UNION ALL
			SELECT 'Static' AS AdjType, 0 AS PeriodShift, 1.0 AS d_c
		) at ON at.AdjType = ma.[ReversingStatic]
		JOIN	[amlg].[dimDate] accdt ON DATEADD(month, at.PeriodShift, CONVERT(DATETIME, [Period] + '/01')) = accdt.[Date] 
		JOIN	[amlg].[dimLedger] ldg ON ma.[L01] = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
		JOIN	[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN	[amlg].[dimLocation] loc ON loc.[Location] = ma.[SolvencyLocation] AND loc.[IsCurrent] = 1
		JOIN	[amlg].[dimSolvencyClass] sc ON sc.[src_Code] = ma.[SolvencyClassCode] AND sc.[IsCurrent] = 1
		JOIN	[amlg].[dimParticipant] prt ON prt.ParticipantCode = ma.[ParticipantCode] AND prt.[IsCurrent] = 1
		JOIN	[amlg].[dimDate] prd ON CONVERT(DATETIME, [Period] + '/01') = prd.[Date] 
		JOIN	[amlg].[dimCurrency] ccyOrig ON ccyOrig.[CurrencyCode] = ma.[OriginalCurrency] AND ccyOrig.[IsCurrent] = 1
		JOIN	[amlg].[fctExchangeRate] xr ON xr.[CurrencyKey] = ccyOrig.[CurrencyKey]
											AND xr.[AccountingDateKey] = prd.[DateKey]
		LEFT JOIN [amlg].[dimRiskCode] rcc on ma.[RiskCode] = rcc.[RiskCode] AND rcc.[IsCurrent] = 1
		WHERE ma.[JurisdictionCode] = @vchJurisdictionCode 
		AND accdt.[DateKey] BETWEEN @StartDateKey AND @EndDateKey
		AND ma.EtlLogId = @stgManualAdjustmentEtlLogId
		AND NOT 
			(
				ISNULL(ma.[GrossWrittenPremiumUSD],0) = 0
			AND	ISNULL(ma.[BrokerageUSD],0) = 0	
			AND	ISNULL(ma.[CommissionUSD],0) = 0
			AND	ISNULL(ma.[TaxUSD],0) = 0
			AND	ISNULL(ma.[MiscellaneousExpensesUSD],0) = 0
			AND	ISNULL(ma.[ExternalCedeGrossWrittenPremiumUSD],0) = 0
			AND	ISNULL(ma.[InternalCedeGrossWrittenPremiumUSD],0) = 0
			AND	ISNULL(ma.[ExternalCedeBrokerageUSD],0) = 0
			AND	ISNULL(ma.[ExternalCedeCommissionUSD],0) = 0
			AND	ISNULL(ma.[InternalCedeCedingCommissionUSD],0) = 0
			AND	ISNULL(ma.[ICPCedingCommissionIncomeUSD],0) = 0
			AND	ISNULL(ma.[ExternalCedeTaxUSD],0) = 0
			AND ISNULL(ma.[TPAFeesUSD],0) = 0
			AND ISNULL(ma.[InternalCedeTPAFeesUSD],0)= 0
			)

	
		SELECT	ma.*,
				pc.[PolicyContractKey],
				org.OrganisationKey,
				lc.LedgerCodeKey
		INTO	#tmpUW
		FROM	#tmpMA ma
		JOIN	[amlg].[dimPolicyContract] pc ON pc.[HashValue] = ma.[pcHashValue] AND pc.[IsCurrent] = 1
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[HashValue] = ma.[lcHashValue]
		JOIN	[amlg].[dimOrganisation] org ON org.[HashValue] = ma.[orgHashValue]


		IF @bitMaintainHistory = 1 
		BEGIN
			INSERT INTO #tmpUW WITH (TABLOCK)
			( 
				[InsertAuditKey],
				[DataSourceKey],
				[src_Code],
				[PolicyContractKey],
				[YearKey],
				[OriginalCurrencyKey],
				[OrganisationKey],
				[LedgerCodeKey],
				[SolvencyClassKey],
				[AccountingDateKey],
				[EdwDateKey],
				[SettlementDueDateKey],
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[RiskCodeKey],
				[InternalCessionPercent],
				[GrossWrittenPremiumOrig],
				[BrokerageOrig],
				[CommissionOrig],
				[TaxOrig],
				[MiscellaneousExpensesOrig],
				[GrossWrittenPremiumUSD],
				[ExternalCedeGrossWrittenPremiumUSD],
				[InternalCedeGrossWrittenPremiumUSD],
				[BrokerageUSD],
				[CommissionUSD],
				[ExternalCedeBrokerageUSD],
				[ExternalCedeCommissionUSD],	
				[InternalCedeCedingCommissionUSD],
				[ICPCedingCommissionIncomeUSD],
				[TaxUSD],
				[ExternalCedeTaxUSD],
				[MiscellaneousExpensesUSD],
				[TPAFeesUSD],
				[InternalCedeTPAFeesUSD]
			)
			SELECT 
				@intAuditKey [InsertAuditKey],
				uw.[DataSourceKey],
				uw.[src_Code],
				uw.[PolicyContractKey],
				uw.[YearKey],
				uw.[OriginalCurrencyKey],
				uw.[OrganisationKey],
				uw.[LedgerCodeKey],
				uw.[SolvencyClassKey],
				uw.[AccountingDateKey],
				@TodayDateKey [EdwDateKey], 
				uw.[SettlementDueDateKey],
				uw.[ParticipantKey],
				uw.[SolvencyLocationKey],
				uw.[SCRLocationKey],
				uw.[RiskCodeKey],
				uw.[InternalCessionPercent],
				[GrossWrittenPremiumOrig] *-1,
				[BrokerageOrig] *-1,
				[CommissionOrig] *-1,
				[TaxOrig] *-1,
				[MiscellaneousExpensesOrig] *-1,
				[GrossWrittenPremiumUSD] *-1,
				[ExternalCedeGrossWrittenPremiumUSD] *-1,
				[InternalCedeGrossWrittenPremiumUSD] *-1,
				[BrokerageUSD] *-1,
				[CommissionUSD] *-1,
				[ExternalCedeBrokerageUSD] *-1,
				[ExternalCedeCommissionUSD] *-1,		
				[InternalCedeCedingCommissionUSD] *-1,
				[ICPCedingCommissionIncomeUSD] *-1,
				[TaxUSD] *-1,
				[ExternalCedeTaxUSD] *-1,
				[MiscellaneousExpensesUSD] *-1,
				[TPAFeesUSD] *-1,
				[InternalCedeTPAFeesUSD] * -1
			FROM	[amlg].[fctUnderwriting] uw
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = uw.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			WHERE	uw.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
			AND		uw.[DataSourceKey] = @DataSourceKey
		END
		ELSE
		BEGIN
			DELETE	uw
			FROM	[amlg].[fctUnderwriting] uw
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = uw.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			WHERE	uw.[AccountingDateKey] BETWEEN @StartDateKey AND @EndDateKey
			AND		uw.[DataSourceKey] = @DataSourceKey
		END

		INSERT INTO [amlg].[fctUnderwriting] WITH (TABLOCK)
			( 
				[InsertAuditKey],
				[DataSourceKey],
				[src_Code],
				[PolicyContractKey],
				[YearKey],
				[OriginalCurrencyKey],
				[OrganisationKey],
				[LedgerCodeKey],
				[SolvencyClassKey],
				[AccountingDateKey],
				[EdwDateKey],
				[SettlementDueDateKey],
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[RiskCodeKey],
				[InternalCessionPercent],
				[GrossWrittenPremiumOrig],
				[BrokerageOrig],
				[CommissionOrig],
				[TaxOrig],
				[MiscellaneousExpensesOrig],
				[AcquisitionCostOrig],
				[NetWrittenPremiumOrig],
				[GrossWrittenPremiumUSD],
				[NetWrittenPremiumUSD],
				[ExternalCedeGrossWrittenPremiumUSD],
				[InternalCedeGrossWrittenPremiumUSD],
				[BrokerageUSD],
				[CommissionUSD],
				[ExternalCedeBrokerageUSD],
				[ExternalCedeCommissionUSD],
				[InternalCedeCedingCommissionUSD],
				[ICPCedingCommissionIncomeUSD],
				[TaxUSD],
				[ExternalCedeTaxUSD],
				[MiscellaneousExpensesUSD],
				[AcquisitionCostUSD],
				[ExternalCedeAcquisitionCostUSD],
				[InternalCedeAcquisitionCostUSD],
				[TPAFeesUSD],
				[InternalCedeTPAFeesUSD]
			)
		SELECT 
			[InsertAuditKey],
			[DataSourceKey],
			[src_Code],
			[PolicyContractKey],
			[YearKey],
			[OriginalCurrencyKey],
			[OrganisationKey],
			[LedgerCodeKey],
			[SolvencyClassKey],
			[AccountingDateKey],
			[EdwDateKey],
			[SettlementDueDateKey],
			[ParticipantKey],
			[SolvencyLocationKey],
			[SCRLocationKey],
			[RiskCodeKey],
			[InternalCessionPercent],
			SUM([GrossWrittenPremiumOrig]) [GrossWrittenPremiumOrig],
			SUM([BrokerageOrig]) [BrokerageOrig],
			SUM([CommissionOrig]) [CommissionOrig],
			SUM([TaxOrig]) [TaxOrig],
			SUM([MiscellaneousExpensesOrig]) [MiscellaneousExpensesOrig],
			ISNULL(SUM([BrokerageOrig]),0)+ISNULL(SUM([CommissionOrig]),0)+ISNULL(SUM([MiscellaneousExpensesOrig]),0)+ISNULL(SUM([TaxOrig]),0) [AcquisitionCostOrig],
			ISNULL(SUM([GrossWrittenPremiumOrig]),0)+ISNULL(SUM([BrokerageOrig]),0)+ISNULL(SUM([CommissionOrig]),0)+ISNULL(SUM([MiscellaneousExpensesOrig]),0)+ISNULL(SUM([TaxOrig]),0) [NetWrittenPremiumOrig],
			SUM([GrossWrittenPremiumUSD]) [GrossWrittenPremiumUSD],
			ISNULL(SUM([GrossWrittenPremiumUSD]),0)+ISNULL(SUM([BrokerageUSD]),0)+ISNULL(SUM([CommissionUSD]),0)+ISNULL(SUM([MiscellaneousExpensesUSD]),0)+ISNULL(SUM([TaxUSD]),0) [NetWrittenPremiumUSD],
			SUM([ExternalCedeGrossWrittenPremiumUSD]) [ExternalCedeGrossWrittenPremiumUSD],
			SUM([InternalCedeGrossWrittenPremiumUSD]) [InternalCedeGrossWrittenPremiumUSD],
			SUM([BrokerageUSD]) [BrokerageUSD],
			SUM([CommissionUSD]) [CommissionUSD],
			SUM([ExternalCedeBrokerageUSD]) [ExternalCedeBrokerageUSD],
			SUM([ExternalCedeCommissionUSD]) [ExternalCedeCommissionUSD],
			SUM([InternalCedeCedingCommissionUSD]) [InternalCedeCedingCommissionUSD],
			SUM([ICPCedingCommissionIncomeUSD]) [ICPCedingCommissionIncomeUSD],
			SUM([TaxUSD]) [TaxUSD],
			SUM([ExternalCedeTaxUSD]) [ExternalCedeTaxUSD],
			SUM([MiscellaneousExpensesUSD]) [MiscellaneousExpensesUSD],
			ISNULL(SUM([BrokerageUSD]),0)+ISNULL(SUM([CommissionUSD]),0)+ISNULL(SUM([MiscellaneousExpensesUSD]),0)+ISNULL(SUM([TaxUSD]),0) [AcquisitionCostUSD],
			ISNULL(SUM([ExternalCedeBrokerageUSD]),0)+ISNULL(SUM([ExternalCedeCommissionUSD]),0) [ExternalCedeAcquisitionCostUSD],
			ISNULL(SUM([InternalCedeCedingCommissionUSD]),0)+ISNULL(SUM([ICPCedingCommissionIncomeUSD]),0) [InternalCedeAcquisitionCostUSD],
			SUM([TPAFeesUSD]) [TPAFeesUSD],
			SUM([InternalCedeTPAFeesUSD]) [InternalCedeTPAFeesUSD]
		FROM #tmpUW
		GROUP BY 
			[InsertAuditKey],
			[DataSourceKey],
			[src_Code],
			[PolicyContractKey],
			[YearKey],
			[OriginalCurrencyKey],
			[OrganisationKey],
			[LedgerCodeKey],
			[SolvencyClassKey],
			[AccountingDateKey],
			[EdwDateKey],
			[SettlementDueDateKey],
			[ParticipantKey],
			[SolvencyLocationKey],
			[SCRLocationKey],
			[RiskCodeKey],
			[InternalCessionPercent]
		HAVING SUM([GrossWrittenPremiumOrig]) != 0
			OR SUM([GrossWrittenPremiumUSD]) != 0
			OR SUM([ExternalCedeGrossWrittenPremiumUSD]) != 0
			OR SUM([InternalCedeGrossWrittenPremiumUSD]) != 0
			OR SUM([BrokerageOrig]) != 0
			OR SUM([CommissionOrig]) != 0
			OR SUM([BrokerageUSD]) != 0
			OR SUM([CommissionUSD]) != 0
			OR SUM([ExternalCedeBrokerageUSD]) != 0
			OR SUM([ExternalCedeCommissionUSD]) != 0
			OR SUM([InternalCedeCedingCommissionUSD]) != 0
			OR SUM([ICPCedingCommissionIncomeUSD]) != 0
			OR SUM([TaxOrig]) != 0
			OR SUM([TaxUSD]) != 0
			OR SUM([ExternalCedeTaxUSD]) != 0
			OR SUM([MiscellaneousExpensesOrig]) != 0
		OR SUM([MiscellaneousExpensesUSD]) != 0
		OR SUM([TPAFeesUSD]) !=0
		OR SUM([InternalCedeTPAFeesUSD]) !=0
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		DROP TABLE #tmpUW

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

