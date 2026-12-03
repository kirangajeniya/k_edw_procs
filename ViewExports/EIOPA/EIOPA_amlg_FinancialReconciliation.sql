
CREATE VIEW [amlg].[FinancialReconciliation]
AS

SELECT	[DataSourceKey],
		unpvt.[InsertAuditKey],
		[PolicyContractKey],
		[YearKey],
		-1 [ClaimDetailKey],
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
		[MeasureTypeKey],
		[AmountUSD],
		[gwp]
FROM (
		SELECT
			[DataSourceKey],
			[InsertAuditKey],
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
			[GrossWrittenPremiumUSD] gwp,
		
			[GrossWrittenPremiumUSD],
			[ExternalCedeGrossWrittenPremiumUSD],
			[InternalCedeGrossWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4),ISNULL([BrokerageUSD],0)+ISNULL([CommissionUSD],0)) [BrokerageAndCommissionUSD],
			CONVERT(DECIMAL(18,4),ISNULL([ExternalCedeBrokerageUSD],0)+ISNULL([ExternalCedeCommissionUSD],0)+ISNULL([CedingCommissionUSD],0)) [ExternalCedeBrokerageAndCommissionUSD],
			CONVERT(DECIMAL(18,4),ISNULL([InternalCedeCedingCommissionUSD],0) + ISNULL([ICPCedingCommissionIncomeUSD],0)) [InternalCedeBrokerageAndCommissionUSD],
			[TaxUSD],
			[ExternalCedeTaxUSD],
			[MiscellaneousExpensesUSD]

	  FROM [amlg].[fctUnderwriting]
     )  AS DataSource
  
	UNPIVOT ( [AmountUSD] FOR measure_type IN (
			[GrossWrittenPremiumUSD]
			,[ExternalCedeGrossWrittenPremiumUSD]
			,[InternalCedeGrossWrittenPremiumUSD]
			,[BrokerageAndCommissionUSD]
			,[ExternalCedeBrokerageAndCommissionUSD]
			,[InternalCedeBrokerageAndCommissionUSD]
			,[TaxUSD]
			,[ExternalCedeTaxUSD]
			,[MiscellaneousExpensesUSD]
      )) AS unpvt 
	JOIN [amlg].[dimMeasureType] mt ON mt.[src_Code] = unpvt.measure_type AND mt.IsCurrent = 1
	WHERE [AmountUSD] != 0 

UNION ALL

SELECT	[DataSourceKey],
		unpvt.[InsertAuditKey],
		[PolicyContractKey],
		[YearKey],
		[ClaimDetailKey],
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
		[MeasureTypeKey],
		[AmountUSD],
		CONVERT(DECIMAL(19,8), 0) [gwp]
FROM (
		SELECT
			[DataSourceKey],
			[InsertAuditKey],
			[PolicyContractKey],
			[YearKey],
			[ClaimDetailKey],
			[OriginalCurrencyKey],
			[OrganisationKey],
			[LedgerCodeKey],
			[SolvencyClassKey],
			[AccountingDateKey],
			[EdwDateKey],
			-1 [SettlementDueDateKey],
			[ParticipantKey],
			[SolvencyLocationKey],
			[SCRLocationKey],
			[RiskCodeKey],
			[InternalCessionPercent],
			[ClaimsPaidExcLAEUSD],
			[LAEPaidUSD],
			[ExternalCedeClaimsPaidExcLAEUSD],
			[ExternalCedeLAEPaidUSD],
			[InternalCedeClaimsPaidExcLAEUSD],
			[InternalCedeLAEPaidUSD],
			[OutstandingClaimsExcLAEUSD],
			[OutstandingLAEUSD],
			[ExternalCedeOutstandingClaimsExcLAEUSD],
			[ExternalCedeOutstandingLAEUSD],
			[InternalCedeOutstandingClaimsExcLAEUSD],
			[InternalCedeOutstandingLAEUSD],
			[ClaimsHandlingChargeUSD],
			[ClaimsHandlingChargeOrig],

			/*Convert in Cube*/
			[OutstandingClaimsExcLAEOrig] [OutstandingClaimsExcLAECurrentUSD],
			[OutstandingLAEOrig] [OutstandingLAECurrentUSD],
			[ExternalCedeOutstandingClaimsExcLAEOrig] [ExternalCedeOutstandingClaimsExcLAECurrentUSD],
			[ExternalCedeOutstandingLAEOrig] [ExternalCedeOutstandingLAECurrentUSD]
			
		FROM [amlg].[fctClaim]
     )  AS DataSource
  
  UNPIVOT ( [AmountUSD] FOR measure_type IN (
			[ClaimsPaidExcLAEUSD],
			[LAEPaidUSD],
			[ExternalCedeClaimsPaidExcLAEUSD],
			[ExternalCedeLAEPaidUSD],
			[InternalCedeClaimsPaidExcLAEUSD],
			[InternalCedeLAEPaidUSD],
			[OutstandingClaimsExcLAEUSD],
			[OutstandingLAEUSD],
			[ExternalCedeOutstandingClaimsExcLAEUSD],
			[ExternalCedeOutstandingLAEUSD],
			[InternalCedeOutstandingClaimsExcLAEUSD],
			[InternalCedeOutstandingLAEUSD],
			[ClaimsHandlingChargeUSD],
			[ClaimsHandlingChargeOrig],
			
			[OutstandingClaimsExcLAECurrentUSD],
			[OutstandingLAECurrentUSD],
			[ExternalCedeOutstandingClaimsExcLAECurrentUSD],
			[ExternalCedeOutstandingLAECurrentUSD]


      )) AS unpvt 
JOIN [amlg].[dimMeasureType] mt ON mt.[src_Code] = unpvt.measure_type AND mt.IsCurrent = 1
WHERE [AmountUSD] != 0 

UNION ALL

SELECT	[DataSourceKey],
		unpvt.[InsertAuditKey],
		[PolicyContractKey],
		[YearKey],
		-1 [ClaimDetailKey],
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
		[MeasureTypeKey],
		[AmountUSD],
		CONVERT(DECIMAL(19,8), 0) [gwp] 
FROM (
		SELECT
			[DataSourceKey],
			[InsertAuditKey],
			[PolicyContractKey],
			[YearKey],
			[OriginalCurrencyKey],
			[OrganisationKey],
			[LedgerCodeKey],
			[SolvencyClassKey],
			[AccountingDateKey],
			[EdwDateKey],
			-1 [SettlementDueDateKey],
			[ParticipantKey],
			[SolvencyLocationKey],
			[SCRLocationKey],
			[RiskCodeKey],
			[InternalCessionPercent],
		
			[UnearnedGrossWrittenPremiumUSD],
			[ExternalCedeUnearnedGrossWrittenPremiumUSD],
            [InternalCedeUnearnedGrossWrittenPremiumUSD],
			[DeferredAcquisitionCostUSD],
			[ExternalCedeDeferredAcquisitionCostUSD],
			CONVERT(DECIMAL(18,4), ISNULL([DeferredAcquisitionCostICPCedingCommissionIncomeUSD],0)+ISNULL([DeferredAcquisitionCostCedingCommissionUSD],0)) [InternalCedeDeferredAcquisitionCostUSD],
			/*Convert in Cube*/
			[UnearnedGrossWrittenPremiumOrig] [UnearnedGrossWrittenPremiumCurrentUSD],
			[ExternalCedeUnearnedGrossWrittenPremiumOrig] [ExternalCedeUnearnedGrossWrittenPremiumCurrentUSD],
			[DeferredAcquisitionCostOrig] [DeferredAcquisitionCostCurrentUSD],
			[ExternalCedeDeferredAcquisitionCostOrig] [ExternalCedeDeferredAcquisitionCostCurrentUSD]

	  FROM [amlg].[fctEarnings]
     )  AS DataSource
  
  UNPIVOT ( [AmountUSD] FOR measure_type IN (
			[UnearnedGrossWrittenPremiumUSD],
			[ExternalCedeUnearnedGrossWrittenPremiumUSD],
            [InternalCedeUnearnedGrossWrittenPremiumUSD],
			[DeferredAcquisitionCostUSD],
			[ExternalCedeDeferredAcquisitionCostUSD],
			[InternalCedeDeferredAcquisitionCostUSD],

			[UnearnedGrossWrittenPremiumCurrentUSD],
			[ExternalCedeUnearnedGrossWrittenPremiumCurrentUSD],
			[DeferredAcquisitionCostCurrentUSD],
			[ExternalCedeDeferredAcquisitionCostCurrentUSD]
      )) AS unpvt 
JOIN [amlg].[dimMeasureType] mt ON mt.[src_Code] = unpvt.measure_type AND mt.IsCurrent = 1
WHERE [AmountUSD] != 0 

UNION ALL

SELECT	[DataSourceKey],
		unpvt.[InsertAuditKey],
		[PolicyContractKey],
		[YearKey],
		-1 [ClaimDetailKey],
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
		[MeasureTypeKey],
		[AmountUSD],
		CONVERT(DECIMAL(19,8), 0) [gwp]   
FROM (
		SELECT
			[DataSourceKey],
			[InsertAuditKey],
			[PolicyContractKey],
			[YearKey],
			[OriginalCurrencyKey],
			[OrganisationKey],
			[LedgerCodeKey],
			[SolvencyClassKey],
			[AccountingDateKey],
			[EdwDateKey],
			-1 [SettlementDueDateKey],
			[ParticipantKey],
			[SolvencyLocationKey],
			[SCRLocationKey],
			[RiskCodeKey],
			[InternalCessionPercent],
		
			[GrossIBNRUSD],
			[ExternalCedeIBNRUSD],
			[InternalCedeIBNRUSD],
			[ULAEReserveUSD],
			[InternalCedeULAEReserveUSD],
			/*Convert in Cube*/
			[GrossIBNROrig] [GrossIBNRCurrentUSD],
			[ExternalCedeIBNROrig] [ExternalCedeIBNRCurrentUSD],
			[ULAEReserveOrig] [ULAEReserveCurrentUSD]

	  FROM [amlg].[fctIBNR]
     )  AS DataSource
  
  UNPIVOT ( [AmountUSD] FOR measure_type IN (
			[GrossIBNRUSD],
			[ExternalCedeIBNRUSD], 
			[InternalCedeIBNRUSD],
			[ULAEReserveUSD],
			[InternalCedeULAEReserveUSD],
			/*Convert in Cube*/
			[GrossIBNRCurrentUSD],
			[ExternalCedeIBNRCurrentUSD],
			[ULAEReserveCurrentUSD]
      )) AS unpvt 
JOIN [amlg].[dimMeasureType] mt ON mt.[src_Code] = unpvt.measure_type AND mt.IsCurrent = 1
WHERE [AmountUSD] != 0 
