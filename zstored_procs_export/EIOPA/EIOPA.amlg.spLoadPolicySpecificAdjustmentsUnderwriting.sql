-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadPolicySpecificAdjustmentsUnderwriting


CREATE PROCEDURE [amlg].[spLoadPolicySpecificAdjustmentsUnderwriting]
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
				@DataSourceKey INT = 2

		SELECT	@intAuditKey [InsertAuditKey],
				@DataSourceKey [DataSourceKey],
				psa.[Adjustment Description] [src_Code],
				edw.[PolicyContractKey],
				edw.[YearKey],
				edw.[OriginalCurrencyKey],
				edw.[OrganisationKey],
				edw.[LedgerCodeKey],
				edw.[SolvencyClassKey],
				accdt.[DateKey] [AccountingDateKey],
				edw.[EdwDateKey],
				edw.[SettlementDueDateKey],
				edw.[ParticipantKey],
				edw.[SolvencyLocationKey],
				edw.[SCRLocationKey],
		
				CONVERT(DECIMAL(18,4), psa.[GrossWrittenPremiumUSD]*at.d_c*(edw.[GrossWrittenPremiumUSD]/NULLIF(edw_agg.[GrossWrittenPremiumUSD],0))) [GrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), psa.[ExternalCedeGrossWrittenPremiumUSD]*at.d_c*(edw.[ExternalCedeGrossWrittenPremiumUSD]/NULLIF(edw_agg.[ExternalCedeGrossWrittenPremiumUSD],0))) [ExternalCedeGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), psa.[InternalCedeGrossWrittenPremiumUSD]*at.d_c*(edw.[InternalCedeGrossWrittenPremiumUSD]/NULLIF(edw_agg.[InternalCedeGrossWrittenPremiumUSD],0))) [InternalCedeGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), psa.[BrokerageUSD]*at.d_c*(edw.[BrokerageUSD]/NULLIF(edw_agg.[BrokerageUSD],0))) [BrokerageUSD],	
				CONVERT(DECIMAL(18,4), psa.[CommissionUSD]*at.d_c*(edw.[CommissionUSD]/NULLIF(edw_agg.[CommissionUSD],0))) [CommissionUSD],	
				CONVERT(DECIMAL(18,4), psa.[ExternalCedeBrokerageUSD]*at.d_c*(edw.[ExternalCedeBrokerageUSD]/NULLIF(edw_agg.[ExternalCedeBrokerageUSD],0))) [ExternalCedeBrokerageUSD],
				CONVERT(DECIMAL(18,4), psa.[ExternalCedeCommissionUSD]*at.d_c*(edw.[ExternalCedeCommissionUSD]/NULLIF(edw_agg.[ExternalCedeCommissionUSD],0))) [ExternalCedeCommissionUSD],
				CONVERT(DECIMAL(18,4), psa.[InternalCedeCedingCommissionUSD]*at.d_c*(edw.[InternalCedeCedingCommissionUSD]/NULLIF(edw_agg.[InternalCedeCedingCommissionUSD],0))) [InternalCedeCedingCommissionUSD],
				CONVERT(DECIMAL(18,4), psa.[ICPCedingCommissionIncomeUSD]*at.d_c*(edw.[ICPCedingCommissionIncomeUSD]/NULLIF(edw_agg.[ICPCedingCommissionIncomeUSD],0))) [ICPCedingCommissionIncomeUSD],
				CONVERT(DECIMAL(18,4), psa.[TaxUSD]*at.d_c*(edw.[TaxUSD]/NULLIF(edw_agg.[TaxUSD],0))) [TaxUSD],
				CONVERT(DECIMAL(18,4), psa.[ExternalCedeTaxUSD]*at.d_c*(edw.[ExternalCedeTaxUSD]/NULLIF(edw_agg.[ExternalCedeTaxUSD],0))) [ExternalCedeTaxUSD],
				CONVERT(DECIMAL(18,4), psa.[MiscellaneousExpensesUSD]*at.d_c*(edw.[MiscellaneousExpensesUSD]/NULLIF(edw_agg.[MiscellaneousExpensesUSD],0))) [MiscellaneousExpensesUSD]
		INTO	#tmpUW
		FROM	stg.PolicySpecificAdjustment psa
		JOIN	
		(
			SELECT 'Reverse' AS AdjType, 0 AS PeriodShift, 1.0 AS d_c
			UNION ALL
			SELECT 'Reverse' AS AdjType, 1 AS PeriodShift, -1.0 AS d_c
			UNION ALL
			SELECT 'Static' AS AdjType, 0 AS PeriodShift, 1.0 AS d_c
		) at ON at.AdjType = psa.[Reversing Static]
		JOIN [amlg].[dimDate] accdt ON DATEADD(month, at.PeriodShift, CONVERT(DATETIME, [Period] + '/01')) = accdt.[Date] 
		JOIN
		(	
			SELECT		pc.[PolicyNumber],
						SUM(uw.[GrossWrittenPremiumUSD]) [GrossWrittenPremiumUSD],
						SUM(uw.[ExternalCedeGrossWrittenPremiumUSD]) [ExternalCedeGrossWrittenPremiumUSD],
						SUM(uw.[InternalCedeGrossWrittenPremiumUSD]) [InternalCedeGrossWrittenPremiumUSD],
						SUM(uw.[BrokerageUSD]) [BrokerageUSD],
						SUM(uw.[CommissionUSD]) [CommissionUSD],
						SUM(uw.[ExternalCedeBrokerageUSD]) [ExternalCedeBrokerageUSD],
						SUM(uw.[ExternalCedeCommissionUSD]) [ExternalCedeCommissionUSD],
						SUM(uw.[InternalCedeCedingCommissionUSD]) [InternalCedeCedingCommissionUSD],
						SUM(uw.[ICPCedingCommissionIncomeUSD]) [ICPCedingCommissionIncomeUSD],
						SUM(uw.[TaxUSD]) [TaxUSD],
						SUM(uw.[ExternalCedeTaxUSD]) [ExternalCedeTaxUSD],
						SUM(uw.[MiscellaneousExpensesUSD]) [MiscellaneousExpensesUSD]
			FROM		[amlg].[fctUnderwriting] uw
			JOIN		[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = uw.[LedgerCodeKey]
			JOIN		[amlg].[dimJurisdiction] jur ON lc.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			JOIN		[amlg].[dimPolicyContract] pc ON pc.[PolicyContractKey] = uw.[PolicyContractKey]
			JOIN		[amlg].[dimDataSource] ds ON ds.DataSourceKey = uw.DataSourceKey AND ds.[DataSourceName] = 'EDW'
			GROUP BY	pc.[PolicyNumber]				
			) edw_agg ON edw_agg.[PolicyNumber] = psa.[Policy Number]
				
		JOIN
		(	
			SELECT		pc.[PolicyNumber],
						uw.[EdwDateKey],
						uw.[PolicyContractKey],
						uw.[YearKey],
						uw.[OriginalCurrencyKey],
						uw.[OrganisationKey],
						uw.[LedgerCodeKey],
						uw.[SolvencyClassKey],
						uw.[SettlementDueDateKey],
						uw.[ParticipantKey],
						uw.[SolvencyLocationKey],
						uw.[SCRLocationKey],
						SUM(uw.[GrossWrittenPremiumUSD]) [GrossWrittenPremiumUSD],
						SUM(uw.[ExternalCedeGrossWrittenPremiumUSD]) [ExternalCedeGrossWrittenPremiumUSD],
						SUM(uw.[InternalCedeGrossWrittenPremiumUSD]) [InternalCedeGrossWrittenPremiumUSD],
						SUM(uw.[BrokerageUSD]) [BrokerageUSD],
						SUM(uw.[CommissionUSD]) [CommissionUSD],
						SUM(uw.[ExternalCedeBrokerageUSD]) [ExternalCedeBrokerageUSD],
						SUM(uw.[ExternalCedeCommissionUSD]) [ExternalCedeCommissionUSD],
						SUM(uw.[InternalCedeCedingCommissionUSD]) [InternalCedeCedingCommissionUSD],
						SUM(uw.[ICPCedingCommissionIncomeUSD]) [ICPCedingCommissionIncomeUSD],
						SUM(uw.[TaxUSD]) [TaxUSD],
						SUM(uw.[ExternalCedeTaxUSD]) [ExternalCedeTaxUSD],
						SUM(uw.[MiscellaneousExpensesUSD]) [MiscellaneousExpensesUSD]
			FROM		[amlg].[fctUnderwriting] uw
			JOIN		[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = uw.[LedgerCodeKey]
			JOIN		[amlg].[dimJurisdiction] jur ON lc.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			JOIN		[amlg].[dimPolicyContract] pc ON pc.[PolicyContractKey] = uw.[PolicyContractKey]
			JOIN		[amlg].[dimDataSource] ds ON ds.DataSourceKey = uw.DataSourceKey AND ds.[DataSourceName] = 'EDW'
			GROUP BY	pc.[PolicyNumber],
						uw.[EdwDateKey],
						uw.[PolicyContractKey],
						uw.[YearKey],
						uw.[OriginalCurrencyKey],
						uw.[OrganisationKey],
						uw.[LedgerCodeKey],
						uw.[SolvencyClassKey],
						uw.[SettlementDueDateKey],
						uw.[ParticipantKey],
						uw.[SolvencyLocationKey],
						uw.[SCRLocationKey]
		) edw ON edw.[PolicyNumber] = psa.[Policy Number]
		WHERE	psa.[JurisdictionCode] = @vchJurisdictionCode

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
				[MiscellaneousExpensesUSD]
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
				uw.[EdwDateKey],
				uw.[SettlementDueDateKey],
				uw.[ParticipantKey],
				uw.[SolvencyLocationKey],
				uw.[SCRLocationKey],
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
				[MiscellaneousExpensesUSD] *-1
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
				[AcquisitionCostUSD]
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
			SUM([GrossWrittenPremiumUSD]) [GrossWrittenPremiumUSD],
			ISNULL(SUM([GrossWrittenPremiumUSD]),0)-ISNULL(SUM([BrokerageUSD]),0)-ISNULL(SUM([CommissionUSD]),0)-ISNULL(SUM([MiscellaneousExpensesUSD]),0)-ISNULL(SUM([TaxUSD]),0) [NetWrittenPremiumUSD],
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
			ISNULL(SUM([BrokerageUSD]),0)+ISNULL(SUM([CommissionUSD]),0)+ISNULL(SUM([MiscellaneousExpensesUSD]),0)+ISNULL(SUM([TaxUSD]),0) [AcquisitionCostUSD]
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
			[SCRLocationKey]
		HAVING SUM([GrossWrittenPremiumUSD]) != 0
			OR SUM([ExternalCedeGrossWrittenPremiumUSD]) != 0
			OR SUM([InternalCedeGrossWrittenPremiumUSD]) != 0
			OR SUM([BrokerageUSD]) != 0
			OR SUM([CommissionUSD]) != 0
			OR SUM([ExternalCedeBrokerageUSD]) != 0
			OR SUM([ExternalCedeCommissionUSD]) != 0
			OR SUM([InternalCedeCedingCommissionUSD]) != 0
			OR SUM([ICPCedingCommissionIncomeUSD]) != 0
			OR SUM([TaxUSD]) != 0
			OR SUM([ExternalCedeTaxUSD]) != 0
			OR SUM([MiscellaneousExpensesUSD]) != 0
		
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

