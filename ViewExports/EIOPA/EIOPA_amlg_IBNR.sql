

CREATE VIEW [amlg].[IBNR]
AS

SELECT	[IBNRKey],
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
		[ParticipantKey],
		[SolvencyLocationKey],
		[RiskCodeKey],
		[GrossIBNRMajorLossUSD],
		[GrossIBNRExcMajorLossUSD],
		[GrossIBNRUSD],
		[ExternalCedeIBNRMajorLossUSD],
		[ExternalCedeIBNRExcMajorLossUSD],
		[ExternalCedeIBNRUSD],
		[InternalCedeIBNRMajorLossUSD],
		[InternalCedeIBNRExcMajorLossUSD],
		[InternalCedeIBNRUSD],
		[ULAEReserveUSD],
		[InternalCedeULAEReserveUSD],
		[InternalCessionPercent],
		[SCRLocationKey],
		[GrossIBNROrig],
		[ExternalCedeIBNROrig],
		[InternalCedeIBNROrig],
		[ULAEReserveOrig],
		[InternalCedeULAEReserveOrig],
		/*Current USD to be revalued in cube*/
		[GrossIBNROrig] [GrossIBNRCurrentUSD],
		[ExternalCedeIBNROrig] [ExternalCedeIBNRCurrentUSD],
		[ULAEReserveOrig] [ULAEReserveCurrentUSD]
		/*Current USD to be revalued in cube*/
  FROM [amlg].[fctIBNR]





