-- Database: EIOPA
-- Schema: amlg
-- Procedure: spSnapshotBoundButNotIncepted


CREATE PROCEDURE [amlg].[spSnapshotBoundButNotIncepted]
	(
		@vchJurisdictionCode VARCHAR(255) = NULL,
		@intDateKey INT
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
	**		2020-11-20  Colin Daley			EDW-6344: for lloyds change GWP estimate to ITD basis & book BBNI to two YOA
	**		2021-04-01  Colin Daley         SD-145060: As part of automating adjustment upload, use latest set of data from staging tables
	**		2021-05-13	Colin Daley			SD-148853: Apply BBNI so it goes back max one year, depending on the processing quarter
	**		2022-05-25	ststeedman			SD-192178: Add L01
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

		DECLARE @intPreviousVersion INT,
				@intAuditKey INT,
				@intBBNIAdjustment SMALLINT,
				@stgBoundButNotInceptedEtlLogId INT = (SELECT ISNULL(MAX(stg.[EtlLogId]),0) FROM stg.BoundButNotIncepted stg WHERE stg.[JurisdictionCode] = @vchJurisdictionCode)

		EXECUTE [amlg].[spGenerateAuditInfo] @vchAuditType = 'Regular Load', @intEtlLogId=0, @intAuditKey=@intAuditKey OUTPUT

		SELECT	@intPreviousVersion = MAX(snap.[InsertAuditKey])
		FROM	[amlg].[snapBoundButNotIncepted] snap
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = snap.[LedgerCodeKey]
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN	[amlg].[dimAudit] aud ON snap.[InsertAuditKey] = aud.[AuditKey]
		WHERE	snap.[AccountingDateKey] = @intDateKey
		AND		aud.[IsLatest] = 1
		AND NOT snap.[DataSourceKey] = 12
		

		SELECT	@intBBNIAdjustment = [DataSourceKey]
		FROM	[amlg].[dimDataSource]
		WHERE	[DataSourceName] = 'BBNI Adjustment'

		DECLARE @dtPeriodEnd DATETIME,
				@BBNIMonthCode VARCHAR(255),
				@vchPeriod VARCHAR(255),
				@inceptionDateStart DATE,
				@inceptionDateEnd DATE,
				@currentPeriod CHAR(7),
				@intDateKeyQtr SMALLINT,
				@intDateKeyYear INT

		SELECT	@inceptionDateStart = DATEADD(DAY,1,DATEADD(YEAR,-1,[Date])), -- start of the next period of the prior year
				@inceptionDateEnd = DATEADD(DAY,5,DATEADD(YEAR,-1,[Date])), -- 5 days into next period of the prior year
				@currentPeriod = REPLACE([MonthCode], 'M', '/')
		FROM	[amlg].[dimDate]
		WHERE	[DateKey] = @intDateKey

		SELECT	@BBNIMonthCode = [MonthCode]
		FROM	[amlg].[dimDate]
		WHERE	[Date] = @inceptionDateStart

		SELECT @intDateKeyQtr = DATEPART(QUARTER,CONVERT(DATETIME,CONVERT(VARCHAR(8),@intDateKey),112))
		SELECT @intDateKeyYear = DATEPART(YEAR,CONVERT(DATETIME,CONVERT(VARCHAR(8),@intDateKey),112))

		/*
		insert records from fctUnderwriting
		*/

		TRUNCATE TABLE [tmpdb].[BoundButNotIncepted]

		INSERT INTO [tmpdb].[BoundButNotIncepted]
			(
				[L01],
				[L03],
				[InsertAuditKey],
				[DataSourceKey],
				[PolicyContractKey],
				[YearKey] ,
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
				[BrokerageUSD],
				[CommissionUSD],
				[TaxUSD],
				[MiscellaneousExpensesUSD],
				[AcquisitionCostUSD],
				[NetWrittenPremiumUSD],
				[ExternalCedeGrossWrittenPremiumUSD],
				[InternalCedeGrossWrittenPremiumUSD],
				[ExternalCedeBrokerageUSD],
				[ExternalCedeCommissionUSD],
				[ExternalCedeTaxUSD],
				[ExternalCedeMiscellaneousExpensesUSD],
				[ExternalCedeAcquisitionCostUSD],
				[InternalCedeAcquisitionCostUSD],
				[CedingCommissionUSD],
				[InternalCedeCedingCommissionUSD],
				[ICPCedingCommissionIncomeUSD],
				[LossAdjustmentExpensesOrig],
				[LossAdjustmentExpensesUSD]
			)
		SELECT  
				/* Only needed for temp table*/
				lc.[L01],
				lc.[L03],

				/* Fields to be inserted into final table*/
				[InsertAuditKey] = @intAuditKey,
				uw.[DataSourceKey],
				uw.[PolicyContractKey],
				-- For  QTR 1-3: IF YEARKEY + 1 < CURRENT YEAR -1, SET TO CURRENT YEAR -1
				CASE WHEN @vchJurisdictionCode = 'LLOYDS' AND @intDateKeyQtr BETWEEN 1 AND 3 AND [YearKey] + 1 < @intDateKeyYear - 1 
						 THEN @intDateKeyYear - 1
				-- For QTR 4: IF YEARKEY +1 < CURRENT YEAR, SET TO CURRENT YEAR 
					 WHEN @vchJurisdictionCode = 'LLOYDS' AND @intDateKeyQtr = 4 AND [YearKey] + 1 < @intDateKeyYear 
						 THEN @intDateKeyYear
				-- @vchJurisdictionCode = 'EIOPA'
					ELSE [YearKey]+1
				END AS [Yearkey], 
				uw.[OriginalCurrencyKey],
				uw.[OrganisationKey],
				uw.[LedgerCodeKey],
				uw.[SolvencyClassKey],
				@intDateKey [AccountingDateKey],
				uw.[EdwDateKey],
				uw.[SettlementDueDateKey],
				uw.[ParticipantKey],
				uw.[SolvencyLocationKey],
				uw.[SCRLocationKey],
				uw.[RiskCodeKey],
				uw.[InternalCessionPercent],

				GrossWrittenPremiumOrig = SUM(uw.[GrossWrittenPremiumOrig]),
				BrokerageOrig = SUM(uw.[BrokerageOrig]),
				CommissionOrig = SUM(uw.[CommissionOrig]),
				TaxOrig = SUM(uw.[TaxOrig]),
				MiscellaneousExpensesOrig = SUM(uw.[MiscellaneousExpensesOrig]),
				AcquisitionCostOrig = SUM(uw.[AcquisitionCostOrig]),
				NetWrittenPremiumOrig = SUM(uw.[NetWrittenPremiumOrig]),
				GrossWrittenPremiumUSD = SUM(uw.[GrossWrittenPremiumUSD]),
				BrokerageUSD = SUM(uw.[BrokerageUSD]),
				CommissionUSD = SUM(uw.[CommissionUSD]),
				TaxUSD = SUM(uw.[TaxUSD]),
				MiscellaneousExpensesUSD = SUM(uw.[MiscellaneousExpensesUSD]),
				AcquisitionCostUSD = SUM(uw.[AcquisitionCostUSD]),
				NetWrittenPremiumUSD = SUM(uw.[NetWrittenPremiumUSD]),
				ExternalCedeGrossWrittenPremiumUSD = SUM(uw.[ExternalCedeGrossWrittenPremiumUSD]),
				InternalCedeGrossWrittenPremiumUSD = SUM(uw.[InternalCedeGrossWrittenPremiumUSD]),
				ExternalCedeBrokerageUSD = SUM(uw.[ExternalCedeBrokerageUSD]),
				ExternalCedeCommissionUSD = SUM(uw.[ExternalCedeCommissionUSD]),
				ExternalCedeTaxUSD = SUM(uw.[ExternalCedeTaxUSD]),
				ExternalCedeMiscellaneousExpensesUSD = SUM(uw.[ExternalCedeMiscellaneousExpensesUSD]),
				ExternalCedeAcquisitionCostUSD = SUM(uw.[ExternalCedeAcquisitionCostUSD]),
				InternalCedeAcquisitionCostUSD = SUM(uw.[InternalCedeAcquisitionCostUSD]),
				CedingCommissionUSD = SUM(uw.[CedingCommissionUSD]),
				InternalCedeCedingCommissionUSD = SUM(uw.[InternalCedeCedingCommissionUSD]),
				ICPCedingCommissionIncomeUSD = SUM(uw.[ICPCedingCommissionIncomeUSD]),
				LossAdjustmentExpensesOrig = SUM(uw.[LossAdjustmentExpensesOrig]),
				LossAdjustmentExpensesUSD = SUM(uw.[LossAdjustmentExpensesUSD])
		FROM	[amlg].[fctUnderwriting] uw
		JOIN	[amlg].[dimPolicyContract] pc ON uw.[PolicyContractKey] = pc.[PolicyContractKey]
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = uw.[LedgerCodeKey]
		JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN	[amlg].[dimDate] dt ON dt.[DateKey] = uw.[AccountingDateKey]
		WHERE	NOT pc.[InceptionDate] = '1753-01-01'
		--AND		NOT	pc.[PolicySource] = 'TIRS' Filter on TIRS removed as per CCB 9675
		AND		pc.[InceptionDate] BETWEEN @inceptionDateStart AND @inceptionDateEnd -- first 5 days of the previous years next period - e.g. period = 201706 then 1st-5th of July 2016
		
		--EDW-6344: where lloyds, calculate from inception. eiopa only uses one month.AND (@vchJurisdictionCode = 'LLOYDS'
		AND	(@vchJurisdictionCode = 'LLOYDS' 
			 AND uw.AccountingDateKey <= @intDateKey
				OR (dt.[MonthCode] = @BBNIMonthCode -- next period of prior year e.g. if period = 201706 then 201607
					AND @vchJurisdictionCode = 'EIOPA')
					)

		GROUP BY 
				lc.[L01],
				lc.[L03],
				uw.[DataSourceKey],
				uw.[PolicyContractKey],
				uw.[YearKey],
				uw.[OriginalCurrencyKey],
				uw.[OrganisationKey],
				uw.[LedgerCodeKey],
				uw.[SolvencyClassKey],
				dt.[DateKey],
				uw.[EdwDateKey],
				uw.[SettlementDueDateKey],
				uw.[ParticipantKey],
				uw.[SolvencyLocationKey],
				uw.[SCRLocationKey],
				uw.[RiskCodeKey],
				uw.[InternalCessionPercent]

		UPDATE STATISTICS [tmpdb].[BoundButNotIncepted]

		/*
		Add adjustments applied so that the percentage or absoulte value is applied on top of the existing figure

		e.g. 
		GWP = 100, Adjustment = 10%, Final Result = (100 * 0.1) + 100 = 110
		GWP = 100, Adjustment = -10%, Final Result = (100 * -0.1) + 100 = 90


		*/
		INSERT INTO [tmpdb].[BoundButNotIncepted]
		(
			[L01],
			[L03],
			[InsertAuditKey],
			[DataSourceKey],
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
			[BrokerageUSD],
			[CommissionUSD],
			[TaxUSD],
			[MiscellaneousExpensesUSD],
			[AcquisitionCostUSD],
			[NetWrittenPremiumUSD],
			[ExternalCedeGrossWrittenPremiumUSD],
			[InternalCedeGrossWrittenPremiumUSD],
			[ExternalCedeBrokerageUSD],
			[ExternalCedeCommissionUSD],
			[ExternalCedeTaxUSD],
			[ExternalCedeMiscellaneousExpensesUSD],
			[ExternalCedeAcquisitionCostUSD],
			[InternalCedeAcquisitionCostUSD],
			[CedingCommissionUSD],
			[InternalCedeCedingCommissionUSD],
			[ICPCedingCommissionIncomeUSD],
			[LossAdjustmentExpensesOrig],
			[LossAdjustmentExpensesUSD]
		)
		SELECT
				bbni.[L01],
				bbni.[L03],
				bbni.[InsertAuditKey],
				@intBBNIAdjustment,
				bbni.[PolicyContractKey],
				bbni.[YearKey],
				bbni.[OriginalCurrencyKey],
				bbni.[OrganisationKey],
				bbni.[LedgerCodeKey],
				bbni.[SolvencyClassKey],
				bbni.[AccountingDateKey],
				bbni.[EdwDateKey],
				bbni.[SettlementDueDateKey],
				bbni.[ParticipantKey],
				bbni.[SolvencyLocationKey],
				bbni.[SCRLocationKey],
				bbni.[RiskCodeKey],
				bbni.[InternalCessionPercent],

				[GrossWrittenPremiumOrig] = bbni.[GrossWrittenPremiumOrig] * adjust.[PercentageAdjustment],
				[BrokerageOrig] = bbni.[BrokerageOrig] * adjust.[PercentageAdjustment],
				[CommissionOrig] = bbni.[CommissionOrig] * adjust.[PercentageAdjustment],
				[TaxOrig] = bbni.[TaxOrig] * adjust.[PercentageAdjustment],
				[MiscellaneousExpensesOrig] = bbni.[MiscellaneousExpensesOrig] * adjust.[PercentageAdjustment],
				[AcquisitionCostOrig] = bbni.[AcquisitionCostOrig] * adjust.[PercentageAdjustment],
				[NetWrittenPremiumOrig] = bbni.[NetWrittenPremiumOrig] * adjust.[PercentageAdjustment],
				[GrossWrittenPremiumUSD] = bbni.[GrossWrittenPremiumUSD] * adjust.[PercentageAdjustment],
				[BrokerageUSD] = bbni.[BrokerageUSD] * adjust.[PercentageAdjustment],
				[CommissionUSD] = bbni.[CommissionUSD] * adjust.[PercentageAdjustment],
				[TaxUSD] = bbni.[TaxUSD] * adjust.[PercentageAdjustment],
				[MiscellaneousExpensesUSD] = bbni.[MiscellaneousExpensesUSD] * adjust.[PercentageAdjustment],
				[AcquisitionCostUSD] = bbni.[AcquisitionCostUSD] * adjust.[PercentageAdjustment],
				[NetWrittenPremiumUSD] = bbni.[NetWrittenPremiumUSD] * adjust.[PercentageAdjustment],
				[ExternalCedeGrossWrittenPremiumUSD] = bbni.[ExternalCedeGrossWrittenPremiumUSD] * adjust.[PercentageAdjustment],
				[InternalCedeGrossWrittenPremiumUSD] = bbni.[InternalCedeGrossWrittenPremiumUSD] * adjust.[PercentageAdjustment],
				[ExternalCedeBrokerageUSD] = bbni.[ExternalCedeBrokerageUSD] * adjust.[PercentageAdjustment],
				[ExternalCedeCommissionUSD] = bbni.[ExternalCedeCommissionUSD] * adjust.[PercentageAdjustment],
				[ExternalCedeTaxUSD] = bbni.[ExternalCedeTaxUSD] * adjust.[PercentageAdjustment],
				[ExternalCedeMiscellaneousExpensesUSD] = bbni.[ExternalCedeMiscellaneousExpensesUSD] * adjust.[PercentageAdjustment],
				[ExternalCedeAcquisitionCostUSD] = bbni.[ExternalCedeAcquisitionCostUSD] * adjust.[PercentageAdjustment],
				[InternalCedeAcquisitionCostUSD] = bbni.[InternalCedeAcquisitionCostUSD] * adjust.[PercentageAdjustment],
				[CedingCommissionUSD] = bbni.[CedingCommissionUSD] * adjust.[PercentageAdjustment],
				[InternalCedeCedingCommissionUSD] = bbni.[InternalCedeCedingCommissionUSD] * adjust.[PercentageAdjustment],
				[ICPCedingCommissionIncomeUSD] = bbni.[ICPCedingCommissionIncomeUSD] * adjust.[PercentageAdjustment],
				[LossAdjustmentExpensesOrig] = bbni.[LossAdjustmentExpensesOrig] * adjust.[PercentageAdjustment],
				[LossAdjustmentExpensesUSD] = bbni.[LossAdjustmentExpensesUSD] * adjust.[PercentageAdjustment]

		FROM [tmpdb].[BoundButNotIncepted] bbni 
		JOIN [stg].[BoundButNotIncepted] adjust ON bbni.[L03] = adjust.[ClassOfBusiness] AND adjust.[Period] = @currentPeriod AND [JurisdictionCode] = @vchJurisdictionCode
			 AND bbni.[L01] = adjust.[L01]
			 AND adjust.EtlLogId = @stgBoundButNotInceptedEtlLogId
		WHERE NOT adjust.[PercentageAdjustment] = 0

		/*
		Insert final data
		*/

		INSERT INTO [amlg].[snapBoundButNotIncepted]
		(
			[InsertAuditKey],
			[DataSourceKey],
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
			[BrokerageUSD],
			[CommissionUSD],
			[TaxUSD],
			[MiscellaneousExpensesUSD],
			[AcquisitionCostUSD],
			[NetWrittenPremiumUSD],
			[ExternalCedeGrossWrittenPremiumUSD],
			[InternalCedeGrossWrittenPremiumUSD],
			[ExternalCedeBrokerageUSD],
			[ExternalCedeCommissionUSD],
			[ExternalCedeTaxUSD],
			[ExternalCedeMiscellaneousExpensesUSD],
			[ExternalCedeAcquisitionCostUSD],
			[InternalCedeAcquisitionCostUSD],
			[CedingCommissionUSD],
			[InternalCedeCedingCommissionUSD],
			[ICPCedingCommissionIncomeUSD],
			[LossAdjustmentExpensesOrig],
			[LossAdjustmentExpensesUSD]
		)
		SELECT 
			[InsertAuditKey],
			[DataSourceKey],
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
			[BrokerageUSD],
			[CommissionUSD],
			[TaxUSD],
			[MiscellaneousExpensesUSD],
			[AcquisitionCostUSD],
			[NetWrittenPremiumUSD],
			[ExternalCedeGrossWrittenPremiumUSD],
			[InternalCedeGrossWrittenPremiumUSD],
			[ExternalCedeBrokerageUSD],
			[ExternalCedeCommissionUSD],
			[ExternalCedeTaxUSD],
			[ExternalCedeMiscellaneousExpensesUSD],
			[ExternalCedeAcquisitionCostUSD],
			[InternalCedeAcquisitionCostUSD],
			[CedingCommissionUSD],
			[InternalCedeCedingCommissionUSD],
			[ICPCedingCommissionIncomeUSD],
			[LossAdjustmentExpensesOrig],
			[LossAdjustmentExpensesUSD]
		FROM [tmpdb].[BoundButNotIncepted]
		
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
		
		IF NOT @intPreviousVersion IS NULL
		BEGIN
			UPDATE	[amlg].[dimAudit]
			SET		[IsLatest] = 0
			WHERE	[AuditKey] = @intPreviousVersion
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
-- SD-145060