-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadEarnings


CREATE PROCEDURE [amlg].[spLoadEarnings]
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
	--BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		DECLARE @PeriodStartDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), @dtPeriodStart, 112)),
				@PeriodEndDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), @dtPeriodEnd, 112)),
				@TodayDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), GETDATE(), 112)),
				@DataSourceKey INT = 1
				
		TRUNCATE TABLE [tmpdb].[Earnings]
		TRUNCATE TABLE [tmpdb].[EarningsSource]

		INSERT INTO [tmpdb].[EarningsSource]
			(
				[PolicyContract_src_Code],
				[OriginalCurrency_src_Code],
				[LedgerCode_HashValue],
				[solvency_II_regulatory_key],
				[RiskLocation_src_Code],
				[AccountingDate_src_Code],
				[Participant_src_Code],
				[InternalCessionPercent],
				[EarnedGrossWrittenPremiumOrig],
				[UnearnedGrossWrittenPremiumOrig],
				[IncurredAcquisitionCostOrig],
				[DeferredAcquisitionCostOrig],
				[EarnedNetWrittenPremiumOrig],
				[UnearnedNetWrittenPremiumOrig],
				[ExternalCedeUnearnedGrossWrittenPremiumOrig],
				[InternalCedeUnearnedGrossWrittenPremiumOrig],
				[ExternalCedeDeferredAcquisitionCostOrig],
				[InternalCedeDeferredAcquisitionCostOrig],
				[DeferredAcquisitionCostCedingCommissionOrig],
				[DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
				[EarnedGrossWrittenPremiumUSD],
				[UnearnedGrossWrittenPremiumUSD],
				[IncurredAcquisitionCostUSD],
				[DeferredAcquisitionCostUSD],
				[EarnedNetWrittenPremiumUSD],
				[UnearnedNetWrittenPremiumUSD],
				[ExternalCedeEarnedGrossWrittenPremiumUSD],
				[ExternalCedeUnearnedGrossWrittenPremiumUSD],
				[InternalCedeEarnedGrossWrittenPremiumUSD],
				[InternalCedeUnearnedGrossWrittenPremiumUSD],
				[ExternalCedeIncurredAcquisitionCostUSD],
				[ExternalCedeDeferredAcquisitionCostUSD],
				[DeferredAcquisitionCostCedingCommissionUSD],
				[IncurredAcquisitionCostCedingCommissionUSD],
				[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
				[IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
			)
		SELECT	
			CONVERT(VARCHAR(255), ISNULL(mp.[BE_ID], '$NOOID')) COLLATE DATABASE_DEFAULT [PolicyContract_src_Code],
			CONVERT(VARCHAR(255), curk.[BE_ID]) COLLATE DATABASE_DEFAULT [OriginalCurrency_src_Code],
			CONVERT(VARCHAR(36), HASHBYTES('SHA1',
						ISNULL([L01], '') + '|' +
						ISNULL([L02], '') + '|' +
						ISNULL([L03], '') + '|' +
						ISNULL([L04], '') + '|' +
						ISNULL([L05], '') + '|' +
						ISNULL([L06], '') + '|' +
						ISNULL([L07], '') + '|' +
						ISNULL([L08], '') + '|' +
						ISNULL([L09], '') + '|' +
						ISNULL([L10], '') + '|' +
						ISNULL(CONVERT(VARCHAR(255), ldg.JurisdictionKey), '') 
							)) [LedgerCode_HashValue],
			[solvency_II_regulatory_key],
			CONVERT(VARCHAR(255), ISNULL(epgp.[RiskLocationCountry], mp.RISK_LOC_CTRY_NAME)) COLLATE DATABASE_DEFAULT [RiskLocation_src_Code],	
			CONVERT(VARCHAR(255), mt.BE_ID) COLLATE DATABASE_DEFAULT [AccountingDate_src_Code],	
			CONVERT(VARCHAR(255), epgp.[Participant Code]) COLLATE DATABASE_DEFAULT [Participant_src_Code],	
			CONVERT(DECIMAL(18,8), epgp.[TransactionICP]) [InternalCessionPercent],
			CONVERT(DECIMAL(18,4), epgp.[Earned Premium (Original)]) [EarnedGrossWrittenPremiumOrig],
			CONVERT(DECIMAL(18,4), -(ISNULL(epgp.[Premium (Original)],0)-ISNULL(epgp.[Earned Premium (Original)],0))) [UnearnedGrossWrittenPremiumOrig],
			CONVERT(DECIMAL(18,4), epgp.[Earned Acquisition Cost (Original)]) [IncurredAcquisitionCostOrig],
			CONVERT(DECIMAL(18,4), -(ISNULL(epgp.[Acquisition Cost (Original)],0)-ISNULL(epgp.[Earned Acquisition Cost (Original)],0))) [DeferredAcquisitionCostOrig],
			CONVERT(DECIMAL(18,4), (ISNULL(epgp.[Earned Premium (Original)],0) - ISNULL(epgp.[Earned Acquisition Cost (Original)],0))) [EarnedNetWrittenPremiumOrig],
			CONVERT(DECIMAL(18,4), (-(ISNULL(epgp.[Premium (Original)],0)-ISNULL(epgp.[Earned Premium (Original)],0)) + (ISNULL(epgp.[Acquisition Cost (Original)],0)-ISNULL(epgp.[Earned Acquisition Cost (Original)],0)))) [UnearnedNetWrittenPremiumOrig],
			CONVERT(DECIMAL(18,4),-(ISNULL(epgp.[Ceded Premium (Original)],0) - ISNULL(epgp.[Earned Ceded Premium (Original)],0))) [ExternalCedeUnearnedGrossWrittenPremiumOrig],
			CONVERT(DECIMAL(18,4), (ISNULL(epgp.[Premium (Original)],0)-ISNULL(epgp.[Earned Premium (Original)],0) + ISNULL(epgp.[Ceded Premium (Original)],0) - ISNULL(epgp.[Earned Ceded Premium (Original)],0)) * [TransactionICP]) [InternalCedeUnearnedGrossWrittenPremiumOrig],
			CONVERT(DECIMAL(18,4), -(ISNULL(epgp.[Ceded Acquisition Cost (Original)],0) - ISNULL(epgp.[Earned Ceded Acquisition Cost (Original)],0)) ) [ExternalCedeDeferredAcquisitionCostOrig],
			CONVERT(DECIMAL(18,4), ((ISNULL(epgp.[Acquisition Cost (Original)],0) - ISNULL(epgp.[Earned Acquisition Cost (Original)],0)) + (ISNULL(epgp.[Ceded Acquisition Cost (Original)],0) - ISNULL(epgp.[Earned Ceded Acquisition Cost (Original)],0))) * epgp.[TransactionICP] ) [InternalCedeDeferredAcquisitionCostOrig],
			CONVERT(DECIMAL(18,4), ((ISNULL(epgp.[Ceded Acquisition Cost (Original)],0) - ISNULL(epgp.[Earned Ceded Acquisition Cost (Original)],0))* [TransactionICP])) [DeferredAcquisitionCostCedingCommissionOrig],
			CONVERT(DECIMAL(18,4), ((ISNULL(epgp.[Premium (Original)],0) - ISNULL(epgp.[Earned Premium (Original)],0)) * epgp.[TransactionICP] * icp.CommissionICP)) [DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
			CONVERT(DECIMAL(18,4), epgp.[Earned Premium (USD)]) [EarnedGrossWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4), -(ISNULL(epgp.[Premium (USD)],0) - ISNULL(epgp.[Earned Premium (USD)],0))) [UnearnedGrossWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4), epgp.[Earned Acquisition Cost (USD)]) [IncurredAcquisitionCostUSD],
			CONVERT(DECIMAL(18,4), -(ISNULL(epgp.[Acquisition Cost (USD)],0) - ISNULL(epgp.[Earned Acquisition Cost (USD)],0))) [DeferredAcquisitionCostUSD],
			CONVERT(DECIMAL(18,4), (ISNULL(epgp.[Earned Premium (USD)],0) - ISNULL(epgp.[Earned Acquisition Cost (USD)],0))) [EarnedNetWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4), (-(ISNULL(epgp.[Premium (USD)],0) - ISNULL(epgp.[Earned Premium (USD)],0)) + (ISNULL(epgp.[Acquisition Cost (USD)],0) - ISNULL(epgp.[Earned Acquisition Cost (USD)],0)))) [UnearnedNetWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4), epgp.[Earned Ceded Premium (USD)]) [ExternalCedeEarnedGrossWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4), -(ISNULL(epgp.[Ceded Premium (USD)],0) - ISNULL(epgp.[Earned Ceded Premium (USD)],0))) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4), -(ISNULL(epgp.[Earned Premium (USD)],0) + ISNULL(epgp.[Earned Ceded Premium (USD)],0)) * epgp.[TransactionICP]) [InternalCedeEarnedGrossWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4), (ISNULL(epgp.[Premium (USD)],0)-ISNULL(epgp.[Earned Premium (USD)],0) + ISNULL(epgp.[Ceded Premium (USD)],0) - ISNULL(epgp.[Earned Ceded Premium (USD)],0)) * epgp.[TransactionICP]) [InternalCedeUnearnedGrossWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4), epgp.[Earned Ceded Acquisition Cost (USD)]) [ExternalCedeIncurredAcquisitionCostUSD],
			CONVERT(DECIMAL(18,4), -(ISNULL(epgp.[Ceded Acquisition Cost (USD)],0) - ISNULL(epgp.[Earned Ceded Acquisition Cost (USD)],0)) ) [ExternalCedeDeferredAcquisitionCostUSD],
			CONVERT(DECIMAL(18,4), ((ISNULL(epgp.[Ceded Acquisition Cost (USD)],0) - ISNULL(epgp.[Earned Ceded Acquisition Cost (USD)],0))* epgp.[TransactionICP])) [DeferredAcquisitionCostCedingCommissionUSD],
			CONVERT(DECIMAL(18,4), -((ISNULL(epgp.[Earned Ceded Acquisition Cost (USD)],0))* epgp.[TransactionICP])) [IncurredAcquisitionCostCedingCommissionUSD],
			CONVERT(DECIMAL(18,4), -((ISNULL(epgp.[Premium (USD)],0) - ISNULL(epgp.[Earned Premium (USD)],0)) * [TransactionICP] * icp.CommissionICP)) [DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
			CONVERT(DECIMAL(18,4), ((ISNULL(epgp.[Earned Premium (USD)],0)) * [TransactionICP] * icp.CommissionICP)) [IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
		FROM [EARNINGS].[dbo].[tbl_ep_gp] epgp
		JOIN [EIOPA].[amlg].[dimLedger] ldg ON epgp.[L01] COLLATE DATABASE_DEFAULT = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
		JOIN [EIOPA].[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN [EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] mp ON mp.PLCY_SECT = '$NOOID' AND mp.[PLCY_NBR] COLLATE LATIN1_GENERAL_CI_AS = epgp.[Policy Number] COLLATE LATIN1_GENERAL_CI_AS AND mp.END_DATE = '9999-12-31' 
		JOIN [EDW_PREPROD].[dbo].[ATT_PLCY_EDW] ap ON ap.MSTR_PLCY_CD = mp.MSTR_PLCY_CD
		LEFT JOIN [EDW_PREPROD].[dbo].[MAP_ORIGINAL_CURRENCY_KAL] curk ON epgp.OriginalCurrencyCode COLLATE LATIN1_GENERAL_CI_AS = curk.ORIG_CURR_CD --=cur.ORIG_CURR_CD 
		LEFT JOIN [EDW_PREPROD].[dbo].[MAP_TIME] mt ON epgp.[Accounting Period Date] = mt.K2PERIOD_OF_TIME AND NOT mt.[DAY_] = '$NOOID'  
		CROSS APPLY [EDW_PREPROD].[dbo].[GET_COMMISSION_ICP] (mp.INSRD_CD, ap.[POLICY_SOURCE], mp.RISK_LOC_CTRY_NAME, mp.UW__1, CONVERT(DATETIME, mp.INCEPT__1)) icp
		WHERE epgp.[Accounting Period Date] BETWEEN @dtPeriodStart AND @dtPeriodEnd

		INSERT INTO [tmpdb].[EarningsSource]
			(
				[PolicyContract_src_Code],
				[OriginalCurrency_src_Code],
				[LedgerCode_HashValue],
				[solvency_II_regulatory_key],
				[RiskLocation_src_Code],
				[AccountingDate_src_Code],
				[Participant_src_Code],
				[InternalCessionPercent],
				[EarnedGrossWrittenPremiumOrig],
				[UnearnedGrossWrittenPremiumOrig],
				[IncurredAcquisitionCostOrig],
				[DeferredAcquisitionCostOrig],
				[EarnedNetWrittenPremiumOrig],
				[UnearnedNetWrittenPremiumOrig],
				[ExternalCedeUnearnedGrossWrittenPremiumOrig],
				[InternalCedeUnearnedGrossWrittenPremiumOrig],
				[ExternalCedeDeferredAcquisitionCostOrig],
				[InternalCedeDeferredAcquisitionCostOrig],
				[DeferredAcquisitionCostCedingCommissionOrig],
				[DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
				[EarnedGrossWrittenPremiumUSD],
				[UnearnedGrossWrittenPremiumUSD],
				[IncurredAcquisitionCostUSD],
				[DeferredAcquisitionCostUSD],
				[EarnedNetWrittenPremiumUSD],
				[UnearnedNetWrittenPremiumUSD],
				[ExternalCedeEarnedGrossWrittenPremiumUSD],
				[ExternalCedeUnearnedGrossWrittenPremiumUSD],
				[InternalCedeEarnedGrossWrittenPremiumUSD],
				[InternalCedeUnearnedGrossWrittenPremiumUSD],
				[ExternalCedeIncurredAcquisitionCostUSD],
				[ExternalCedeDeferredAcquisitionCostUSD],
				[DeferredAcquisitionCostCedingCommissionUSD],
				[IncurredAcquisitionCostCedingCommissionUSD],
				[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
				[IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
			)
		SELECT
			CONVERT(VARCHAR(255), mc.BE_ID) COLLATE DATABASE_DEFAULT [PolicyContract_src_Code],
			CONVERT(VARCHAR(255), curk.[BE_ID]) COLLATE DATABASE_DEFAULT [OriginalCurrency_src_Code],
			CONVERT(VARCHAR(36), HASHBYTES('SHA1',
						ISNULL([L01], '') + '|' +
						ISNULL([L02], '') + '|' +
						ISNULL([L03], '') + '|' +
						ISNULL([L04], '') + '|' +
						ISNULL([L05], '') + '|' +
						ISNULL([L06], '') + '|' +
						ISNULL([L07], '') + '|' +
						ISNULL([L08], '') + '|' +
						ISNULL([L09], '') + '|' +
						ISNULL([L10], '') + '|' +
						ISNULL(CONVERT(VARCHAR(255), ldg.JurisdictionKey), '') 
							)) [LedgerCode_HashValue],
			[solvency_II_regulatory_key],
			CONVERT(VARCHAR(255), mc.EXPOS_TERR_NAME) COLLATE DATABASE_DEFAULT [RiskLocation_src_Code],		
			CONVERT(VARCHAR(255), mt.BE_ID) COLLATE DATABASE_DEFAULT [AccountingDate_src_Code],	
			CONVERT(VARCHAR(255), 'NULL') COLLATE DATABASE_DEFAULT [Participant_src_Code],
			CONVERT(DECIMAL(18,8), mc.[PremiumICP]) [InternalCessionPercent],
			CONVERT(DECIMAL(18,4), (ISNULL(tuw.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES], 0) - ISNULL(tuw.[SUMMABLE_UEPR], 0))) [EarnedGrossWrittenPremiumOrig],
			CONVERT(DECIMAL(18,4), -tuw.[SUMMABLE_UEPR]) [UnearnedGrossWrittenPremiumOrig],
			CONVERT(DECIMAL(18,4), -((ISNULL(tuw.[SUMMABLE_Brokerage], 0)+ISNULL(tuw.[SUMMABLE_Commission], 0)+ISNULL(tuw.[SUMMABLE_tax_nonrefund], 0)+ISNULL(tuw.[SUMMABLE_tax_on_prem], 0)+ISNULL(tuw.[SUMMABLE_Tax_refund], 0))-ISNULL(tuw.[SUMMABLE_DAC],0))) [IncurredAcquisitionCostOrig],
			CONVERT(DECIMAL(18,4), tuw.[SUMMABLE_DAC]) [DeferredAcquisitionCostOrig],
			CONVERT(DECIMAL(18,4),  (ISNULL(tuw.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES], 0) - ISNULL(tuw.[SUMMABLE_UEPR], 0)) - ((ISNULL(tuw.[SUMMABLE_Brokerage], 0)+ISNULL(tuw.[SUMMABLE_Commission], 0)+ISNULL(tuw.[SUMMABLE_tax_nonrefund], 0)+ISNULL(tuw.[SUMMABLE_tax_on_prem], 0)+ISNULL(tuw.[SUMMABLE_Tax_refund], 0))-ISNULL(tuw.[SUMMABLE_DAC], 0))) [EarnedNetWrittenPremiumOrig],
			CONVERT(DECIMAL(18,4), -ISNULL(tuw.[SUMMABLE_UEPR], 0) + ISNULL(tuw.[SUMMABLE_DAC], 0)) [UnearnedNetWrittenPremiumOrig],
			CONVERT(DECIMAL(18,4), (tuw.[SUMMABLE_CEDED_UEPR])) [ExternalCedeUnearnedGrossWrittenPremiumOrig],
			CONVERT(DECIMAL(18,4), -(-ISNULL(tuw.[SUMMABLE_UEPR], 0)+ISNULL(tuw.[SUMMABLE_CEDED_UEPR], 0))* mc.[premiumICP]) [InternalCedeUnearnedGrossWrittenPremiumOrig],
			CONVERT(DECIMAL(18,4), -(tuw.[SUMMABLE_CEDED_DAC])) [ExternalCedeDeferredAcquisitionCostOrig],
			CONVERT(DECIMAL(18,4), -((ISNULL(tuw.[SUMMABLE_CEDED_UEPR], 0) - ISNULL(tuw.[SUMMABLE_CEDED_DAC], 0)) * mc.[premiumICP] )) [InternalCedeDeferredAcquisitionCostOrig],
			CONVERT(DECIMAL(18,4), -(tuw.[SUMMABLE_CEDED_DAC])*mc.[PremiumICP]) [DeferredAcquisitionCostCedingCommissionOrig],
			CONVERT(DECIMAL(18,4), -tuw.[SUMMABLE_UEPR] * mc.[premiumICP] * icp.[CommissionICP]) [DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
			CONVERT(DECIMAL(18,4), (ISNULL(tuw.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0)-ISNULL(tuw.[SUMMABLE_UEPR_USD],0))) [EarnedGrossWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4), -tuw.[SUMMABLE_UEPR_USD]) [UnearnedGrossWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4), -((ISNULL(tuw.[SUMMABLE_Brokerage_USD], 0)+ISNULL(tuw.[SUMMABLE_Commission_USD], 0)+ISNULL(tuw.[SUMMABLE_tax_nonrefund_USD], 0)+ISNULL(tuw.[SUMMABLE_tax_on_prem_USD], 0)+ISNULL(tuw.[SUMMABLE_Tax_refund_USD], 0))-ISNULL(tuw.[SUMMABLE_DAC_USD], 0))) [IncurredAcquisitionCostUSD],
			CONVERT(DECIMAL(18,4), tuw.[SUMMABLE_DAC_USD]) [DeferredAcquisitionCostUSD],	
			CONVERT(DECIMAL(18,4), (ISNULL(tuw.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD], 0)-ISNULL(tuw.[SUMMABLE_UEPR_USD], 0)) - ((ISNULL(tuw.[SUMMABLE_Brokerage_USD], 0)+ISNULL(tuw.[SUMMABLE_Commission_USD], 0)+ISNULL(tuw.[SUMMABLE_tax_nonrefund_USD], 0)+ISNULL(tuw.[SUMMABLE_tax_on_prem_USD], 0)+ISNULL(tuw.[SUMMABLE_Tax_refund_USD], 0))-ISNULL(tuw.[SUMMABLE_DAC_USD], 0))) [EarnedNetWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4), -ISNULL(tuw.[SUMMABLE_UEPR_USD], 0) + ISNULL(tuw.[SUMMABLE_DAC_USD], 0)) [UnearnedNetWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4), -(ISNULL(tuw.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD], 0)-ISNULL(tuw.[SUMMABLE_CEDED_UEPR_USD], 0))) [ExternalCedeEarnedGrossWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4), (tuw.[SUMMABLE_CEDED_UEPR_USD])) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4), -((ISNULL(tuw.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD], 0)-ISNULL(tuw.[SUMMABLE_UEPR_USD], 0) - (ISNULL(tuw.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD], 0)-ISNULL(tuw.[SUMMABLE_CEDED_UEPR_USD], 0)))* mc.[premiumICP])) [InternalCedeEarnedGrossWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4), -(-ISNULL(tuw.[SUMMABLE_UEPR_USD], 0)+ISNULL(tuw.[SUMMABLE_CEDED_UEPR_USD], 0))* mc.[premiumICP]) [InternalCedeUnearnedGrossWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4), ((ISNULL([SUMMABLE_CEDED_Brokerage_USD], 0)+ISNULL([SUMMABLE_CEDED_Commission_USD], 0) + ISNULL([SUMMABLE_CEDED_tax_nonrefund_USD], 0) + ISNULL([SUMMABLE_CEDED_tax_on_prem_USD], 0) + ISNULL([SUMMABLE_CEDED_Tax_refund_USD], 0)) - ISNULL(tuw.[SUMMABLE_CEDED_DAC_USD], 0))) [ExternalCedeIncurredAcquisitionCostUSD],
			CONVERT(DECIMAL(18,4), -(tuw.[SUMMABLE_CEDED_DAC_USD])) [ExternalCedeDeferredAcquisitionCostUSD],
			CONVERT(DECIMAL(18,4), -(tuw.[SUMMABLE_CEDED_DAC_USD])*mc.[PremiumICP]) [DeferredAcquisitionCostCedingCommissionUSD],
			CONVERT(DECIMAL(18,4), ((ISNULL([SUMMABLE_CEDED_Brokerage_USD], 0)+ISNULL([SUMMABLE_CEDED_Commission_USD], 0) + ISNULL([SUMMABLE_CEDED_tax_nonrefund_USD], 0) + ISNULL([SUMMABLE_CEDED_tax_on_prem_USD], 0) + ISNULL([SUMMABLE_CEDED_Tax_refund_USD], 0)) - ISNULL(tuw.[SUMMABLE_CEDED_DAC_USD], 0))*mc.[PremiumICP]) [IncurredAcquisitionCostCedingCommissionUSD],
			CONVERT(DECIMAL(18,4), -tuw.[SUMMABLE_UEPR_USD] * mc.[premiumICP] * icp.[CommissionICP]) [DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
			CONVERT(DECIMAL(18,4), (ISNULL(tuw.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0)-ISNULL(tuw.[SUMMABLE_UEPR_USD],0)) * mc.[premiumICP] * icp.[CommissionICP]) [IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
		FROM [EDW_PREPROD].[dbo].[RS_TIRS_UNDERWRITING] tuw
		JOIN [EIOPA].[amlg].[dimLedger] ldg ON tuw.[L01] COLLATE DATABASE_DEFAULT = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
		JOIN [EIOPA].[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN [EDW_PREPROD].[dbo].[MAP_CONTRACT_EDW] mc ON tuw.CONTRACT_NBR = mc.CONTRACT_NBR AND mc.CNTRCT_SEC = '$NOOID' AND mc.END_DATE = '9999-12-31' AND NOT mc.BE_ID = '-9999'
		LEFT JOIN [EDW_PREPROD].[dbo].[MAP_TIME] mt ON tuw.reg_date = mt.K2PERIOD_OF_TIME AND NOT mt.[DAY_] = '$NOOID' 
		LEFT JOIN [SRC_TIRS_DB].[dbo].[xrf_curr_names] tcurr ON tcurr.curr_cd COLLATE SQL_Latin1_General_CP1_CI_AS = tuw.TIRS_ORIG_CURR_CD 
		LEFT JOIN [EDW_PREPROD].[dbo].[MAP_ORIGINAL_CURRENCY_KAL] curk ON ISNULL(tcurr.curr_iso_cd COLLATE SQL_Latin1_General_CP1_CI_AS, tuw.TIRS_ORIG_CURR_CD) = curk.ORIG_CURR_CD 
		LEFT JOIN [DM_DataStandard].[tirs].[LegalEntity] le ON tuw.[RPT_OFC_NM] = le.[rpt_ofc_nm] AND tuw.[Source] = 'TIRS'
		CROSS APPLY [EDW_PREPROD].[dbo].[GET_COMMISSION_ICP](IIF(tuw.[Source]='Openbox','AWAL',le.[insurercode]), mc.[PLCY_SRC],  mc.EXPOS_TERR_NAME,  mc.UNDERWRITING_YEAR, mc.EFF_DT) icp
		WHERE tuw.reg_date BETWEEN @dtPeriodStart AND @dtPeriodEnd

		UPDATE STATISTICS [tmpdb].[EarningsSource]

		INSERT INTO [tmpdb].[Earnings] WITH (TABLOCK)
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
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[RiskCodeKey],
				[InternalCessionPercent],
				[EarnedGrossWrittenPremiumOrig],
				[UnearnedGrossWrittenPremiumOrig],
				[IncurredAcquisitionCostOrig],
				[DeferredAcquisitionCostOrig],
				[EarnedNetWrittenPremiumOrig],
				[UnearnedNetWrittenPremiumOrig],
				[ExternalCedeUnearnedGrossWrittenPremiumOrig],
				[InternalCedeUnearnedGrossWrittenPremiumOrig],
				[ExternalCedeDeferredAcquisitionCostOrig],
				[InternalCedeDeferredAcquisitionCostOrig],
				[DeferredAcquisitionCostCedingCommissionOrig],
				[DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
				[EarnedGrossWrittenPremiumUSD],
				[UnearnedGrossWrittenPremiumUSD],
				[IncurredAcquisitionCostUSD],
				[DeferredAcquisitionCostUSD],
				[EarnedNetWrittenPremiumUSD],
				[UnearnedNetWrittenPremiumUSD],
				[ExternalCedeEarnedGrossWrittenPremiumUSD],
				[ExternalCedeUnearnedGrossWrittenPremiumUSD],
				[InternalCedeEarnedGrossWrittenPremiumUSD],
				[InternalCedeUnearnedGrossWrittenPremiumUSD],
				[ExternalCedeIncurredAcquisitionCostUSD],
				[ExternalCedeDeferredAcquisitionCostUSD],
				[InternalCedeIncurredAcquisitionCostUSD],
				[InternalCedeDeferredAcquisitionCostUSD],
				[DeferredAcquisitionCostCedingCommissionUSD],
				[IncurredAcquisitionCostCedingCommissionUSD],
				[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
				[IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
			)
		SELECT	@intAuditKey [InsertAuditKey],
				@DataSourceKey [DataSourceKey],
				ISNULL(pc.[PolicyContractKey], -1) [PolicyContractKey],
				ISNULL(pc.[UnderwritingYearKey], -1) [YearKey],
				ISNULL(cur.[CurrencyKey], -1) [OriginalCurrencyKey],
				ISNULL(pc.[OrganisationKey], -1) [OrganisationKey],
				lc.[LedgerCodeKey],
				ISNULL(sc.SolvencyClassKey, -1) [SolvencyClassKey],
				ISNULL(accdt.[DateKey], 19000100) [AccountingDateKey],
				@TodayDateKey [EdwDateKey],
				ISNULL(part.[ParticipantKey], -1) [ParticipantKey],
				COALESCE(	NULLIF(CASE WHEN sc.[SolvencyClassGroup] = 'Direct' AND sc.[IsLocalisedRisk] = 1 THEN ISNULL(rloc.[LocationKey], pc.[RiskLocationKey]) END,-1),
								NULLIF(CASE WHEN sc.[SolvencyClassGroup] = 'Direct' AND sc.[IsLocalisedRisk] = 1 THEN pc.[AssuredLocationKey] END,-1),
								NULLIF(CASE WHEN sc.[SolvencyClassGroup] = 'RI' THEN pc.[AssuredLocationKey] END,-1),
								br.LocationKey
							 )	[SolvencyLocationKey],
				COALESCE(	NULLIF(CASE WHEN rcnt.[SolvencyRegionKey] < 1 THEN -1 ELSE pc.[RiskLocationKey] END,-1),
							NULLIF(CASE WHEN acnt.[SolvencyRegionKey] < 1 THEN -1 ELSE pc.[AssuredLocationKey] END,-1),
							br.LocationKey
						 ) 	[SCRLocationKey],
				ISNULL([risksplits].[RiskCodeKey],-1) AS [RiskCodeKey],
				src.[InternalCessionPercent],

				src.[EarnedGrossWrittenPremiumOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [EarnedGrossWrittenPremiumOrig],
				src.[UnearnedGrossWrittenPremiumOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [UnearnedGrossWrittenPremiumOrig],
				src.[IncurredAcquisitionCostOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [IncurredAcquisitionCostOrig],
				src.[DeferredAcquisitionCostOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [DeferredAcquisitionCostOrig],
				src.[EarnedNetWrittenPremiumOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [EarnedNetWrittenPremiumOrig],
				src.[UnearnedNetWrittenPremiumOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [UnearnedNetWrittenPremiumOrig],
				src.[ExternalCedeUnearnedGrossWrittenPremiumOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeUnearnedGrossWrittenPremiumOrig],
				src.[InternalCedeUnearnedGrossWrittenPremiumOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [InternalCedeUnearnedGrossWrittenPremiumOrig],
				src.[ExternalCedeDeferredAcquisitionCostOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeDeferredAcquisitionCostOrig],
				src.[InternalCedeDeferredAcquisitionCostOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [InternalCedeDeferredAcquisitionCostOrig],
				src.[DeferredAcquisitionCostCedingCommissionOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [DeferredAcquisitionCostCedingCommissionOrig],
				src.[DeferredAcquisitionCostICPCedingCommissionIncomeOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
				src.[EarnedGrossWrittenPremiumUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [EarnedGrossWrittenPremiumUSD],
				src.[UnearnedGrossWrittenPremiumUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [UnearnedGrossWrittenPremiumUSD],
				src.[IncurredAcquisitionCostUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [IncurredAcquisitionCostUSD],
				src.[DeferredAcquisitionCostUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [DeferredAcquisitionCostUSD],
				src.[EarnedNetWrittenPremiumUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [EarnedNetWrittenPremiumUSD],
				src.[UnearnedNetWrittenPremiumUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [UnearnedNetWrittenPremiumUSD],
				src.[ExternalCedeEarnedGrossWrittenPremiumUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeEarnedGrossWrittenPremiumUSD],
				src.[ExternalCedeUnearnedGrossWrittenPremiumUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeUnearnedGrossWrittenPremiumUSD],
				src.[InternalCedeEarnedGrossWrittenPremiumUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [InternalCedeEarnedGrossWrittenPremiumUSD],
				src.[InternalCedeUnearnedGrossWrittenPremiumUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [InternalCedeUnearnedGrossWrittenPremiumUSD],
				src.[ExternalCedeIncurredAcquisitionCostUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeIncurredAcquisitionCostUSD],
				src.[ExternalCedeDeferredAcquisitionCostUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeDeferredAcquisitionCostUSD],
				(ISNULL(src.[IncurredAcquisitionCostCedingCommissionUSD],0) + ISNULL([IncurredAcquisitionCostICPCedingCommissionIncomeUSD],0)) * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [InternalCedeIncurredAcquisitionCostUSD],
				(ISNULL(src.[DeferredAcquisitionCostCedingCommissionUSD],0) + ISNULL([DeferredAcquisitionCostICPCedingCommissionIncomeUSD],0)) * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [InternalCedeDeferredAcquisitionCostUSD],
				src.[DeferredAcquisitionCostCedingCommissionUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [DeferredAcquisitionCostCedingCommissionUSD],
				src.[IncurredAcquisitionCostCedingCommissionUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [IncurredAcquisitionCostCedingCommissionUSD],
				src.[DeferredAcquisitionCostICPCedingCommissionIncomeUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
				src.[IncurredAcquisitionCostICPCedingCommissionIncomeUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
				
		FROM	[tmpdb].[EarningsSource] src
		JOIN	[amlg].[dimPolicyContract] pc ON pc.[src_Code] = src.[PolicyContract_src_Code] AND pc.[IsCurrent] = 1
		LEFT JOIN	[amlg].[dimLocation] rloc ON rloc.[Location] = src.[RiskLocation_src_Code] AND rloc.[IsCurrent] = 1
		LEFT JOIN	[amlg].[dimCountry] rcnt ON rloc.[CountryKey] = rcnt.[CountryKey]
		JOIN	[amlg].[dimLocation] aloc ON aloc.[LocationKey] = pc.[AssuredLocationKey]
		JOIN	[amlg].[dimCountry] acnt ON aloc.[CountryKey] = acnt.[CountryKey]
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[HashValue] = src.[LedgerCode_HashValue]
		JOIN	[amlg].[dimOrganisation] org ON pc.[OrganisationKey] = org.[OrganisationKey]
		JOIN	[amlg].[dimBranch] br ON br.[BranchKey] = org.[IssuingBranchKey]
		LEFT JOIN [amlg].[dimCurrency] cur ON  cur.[src_Code] = src.[OriginalCurrency_src_Code] AND cur.IsCurrent = 1
		LEFT JOIN [amlg].[dimDate] accdt ON  accdt.[src_Code] = src.[AccountingDate_src_Code]
		LEFT JOIN [amlg].[dimParticipant] part ON  part.[src_Code] = src.[Participant_src_Code] AND part.IsCurrent = 1
		LEFT JOIN [EDW_PREPROD].[dbo].[solvency_II_regulatory_lookup] s2 ON s2.[solvency_II_regulatory_key] = src.[solvency_II_regulatory_key]
		LEFT JOIN [amlg].[brdgeRiskSplit] risksplits ON pc.PolicyContractKey = risksplits.PolicyContractKey
		LEFT JOIN [amlg].[dimSolvencyClass] sc ON	(@vchJurisdictionCode = 'Lloyds' AND sc.[SolvencyClassKey] = ISNULL([risksplits].[SolvencyClassKey],-1) )
												OR	(@vchJurisdictionCode != 'Lloyds' AND s2.[EIOPA_(AWAC_Europe_-_Solvency_II_Lines_of_business)] COLLATE DATABASE_DEFAULT = sc.[SolvencyClass] AND sc.[IsCurrent] = 1)

		UPDATE STATISTICS [tmpdb].[Earnings]

		IF @bitMaintainHistory = 1 
		BEGIN
			INSERT INTO [tmpdb].[Earnings] WITH (TABLOCK)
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
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[RiskCodeKey],
				[InternalCessionPercent],
				[EarnedGrossWrittenPremiumOrig],
				[UnearnedGrossWrittenPremiumOrig],
				[IncurredAcquisitionCostOrig],
				[DeferredAcquisitionCostOrig],
				[EarnedNetWrittenPremiumOrig],
				[UnearnedNetWrittenPremiumOrig],
				[ExternalCedeUnearnedGrossWrittenPremiumOrig],
				[InternalCedeUnearnedGrossWrittenPremiumOrig],
				[ExternalCedeDeferredAcquisitionCostOrig],
				[InternalCedeDeferredAcquisitionCostOrig],
				[DeferredAcquisitionCostCedingCommissionOrig],
				[DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
				[EarnedGrossWrittenPremiumUSD],
				[UnearnedGrossWrittenPremiumUSD],
				[IncurredAcquisitionCostUSD],
				[DeferredAcquisitionCostUSD],
				[EarnedNetWrittenPremiumUSD],
				[UnearnedNetWrittenPremiumUSD],
				[ExternalCedeEarnedGrossWrittenPremiumUSD],
				[ExternalCedeUnearnedGrossWrittenPremiumUSD],
				[InternalCedeEarnedGrossWrittenPremiumUSD],
				[InternalCedeUnearnedGrossWrittenPremiumUSD],
				[ExternalCedeIncurredAcquisitionCostUSD],
				[ExternalCedeDeferredAcquisitionCostUSD],
				[InternalCedeIncurredAcquisitionCostUSD],
				[InternalCedeDeferredAcquisitionCostUSD],
				[DeferredAcquisitionCostCedingCommissionUSD],
				[IncurredAcquisitionCostCedingCommissionUSD],
				[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
				[IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
			)
			SELECT 
				@intAuditKey [InsertAuditKey],
				earn.[DataSourceKey],
				earn.[PolicyContractKey],
				earn.[YearKey],
				earn.[OriginalCurrencyKey],
				earn.[OrganisationKey],
				earn.[LedgerCodeKey],
				earn.[SolvencyClassKey],
				earn.[AccountingDateKey],
				@TodayDateKey,
				earn.[ParticipantKey],
				earn.[SolvencyLocationKey],
				earn.[SCRLocationKey],
				earn.[RiskCodeKey],
				earn.[InternalCessionPercent],
				SUM([EarnedGrossWrittenPremiumOrig]) * -1 AS [EarnedGrossWrittenPremiumOrig],
				SUM([UnearnedGrossWrittenPremiumOrig]) * -1 AS [UnearnedGrossWrittenPremiumOrig],
				SUM([IncurredAcquisitionCostOrig]) * -1 AS [IncurredAcquisitionCostOrig],
				SUM([DeferredAcquisitionCostOrig]) * -1 AS [DeferredAcquisitionCostOrig],
				SUM([EarnedNetWrittenPremiumOrig]) * -1 AS [EarnedNetWrittenPremiumOrig],
				SUM([UnearnedNetWrittenPremiumOrig]) * -1 AS [UnearnedNetWrittenPremiumOrig],
				SUM([ExternalCedeUnearnedGrossWrittenPremiumOrig]) * -1 AS [ExternalCedeUnearnedGrossWrittenPremiumOrig],
				SUM([InternalCedeUnearnedGrossWrittenPremiumOrig]) * -1 AS [InternalCedeUnearnedGrossWrittenPremiumOrig],
				SUM([ExternalCedeDeferredAcquisitionCostOrig]) * -1 AS [ExternalCedeDeferredAcquisitionCostOrig],
				SUM([InternalCedeDeferredAcquisitionCostOrig]) * -1 AS [InternalCedeDeferredAcquisitionCostOrig],
				SUM([DeferredAcquisitionCostCedingCommissionOrig]) * -1 AS [DeferredAcquisitionCostCedingCommissionOrig],
				SUM([DeferredAcquisitionCostICPCedingCommissionIncomeOrig]) * -1 AS [DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
				SUM([EarnedGrossWrittenPremiumUSD]) * -1 AS [EarnedGrossWrittenPremiumUSD],
				SUM([UnearnedGrossWrittenPremiumUSD]) * -1 AS [UnearnedGrossWrittenPremiumUSD],
				SUM([IncurredAcquisitionCostUSD]) * -1 AS [IncurredAcquisitionCostUSD],
				SUM([DeferredAcquisitionCostUSD]) * -1 AS [DeferredAcquisitionCostUSD],
				SUM([EarnedNetWrittenPremiumUSD]) * -1 AS [EarnedNetWrittenPremiumUSD],
				SUM([UnearnedNetWrittenPremiumUSD]) * -1 AS [UnearnedNetWrittenPremiumUSD],
				SUM([ExternalCedeEarnedGrossWrittenPremiumUSD]) * -1 AS [ExternalCedeEarnedGrossWrittenPremiumUSD],
				SUM([ExternalCedeUnearnedGrossWrittenPremiumUSD]) * -1 AS [ExternalCedeUnearnedGrossWrittenPremiumUSD],
				SUM([InternalCedeEarnedGrossWrittenPremiumUSD]) * -1 AS [InternalCedeEarnedGrossWrittenPremiumUSD],
				SUM([InternalCedeUnearnedGrossWrittenPremiumUSD]) * -1 AS [InternalCedeUnearnedGrossWrittenPremiumUSD],
				SUM([ExternalCedeIncurredAcquisitionCostUSD]) * -1 AS [ExternalCedeIncurredAcquisitionCostUSD],
				SUM([ExternalCedeDeferredAcquisitionCostUSD]) * -1 AS [ExternalCedeDeferredAcquisitionCostUSD],
				SUM([InternalCedeIncurredAcquisitionCostUSD]) * -1 AS [InternalCedeIncurredAcquisitionCostUSD],
				SUM([InternalCedeDeferredAcquisitionCostUSD]) * -1 AS [InternalCedeDeferredAcquisitionCostUSD],
				SUM([DeferredAcquisitionCostCedingCommissionUSD]) * -1 AS [DeferredAcquisitionCostCedingCommissionUSD],
				SUM([IncurredAcquisitionCostCedingCommissionUSD]) * -1 AS [IncurredAcquisitionCostCedingCommissionUSD],
				SUM([DeferredAcquisitionCostICPCedingCommissionIncomeUSD]) * -1 AS [DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
				SUM([IncurredAcquisitionCostICPCedingCommissionIncomeUSD]) * -1 AS [IncurredAcquisitionCostICPCedingCommissionIncomeUSD]

			FROM	[amlg].[fctEarnings] earn
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = earn.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			WHERE	[AccountingDateKey] BETWEEN @PeriodStartDateKey AND @PeriodEndDateKey
			AND		[DataSourceKey] = @DataSourceKey
			GROUP BY [earn].[DataSourceKey],
					 [earn].[PolicyContractKey],
					 [earn].[YearKey],
					 [earn].[OriginalCurrencyKey],
					 [earn].[OrganisationKey],
					 [earn].[LedgerCodeKey],
					 [earn].[SolvencyClassKey],
					 [earn].[AccountingDateKey],
					 [earn].[ParticipantKey],
					 [earn].[SolvencyLocationKey],
					 [earn].[SCRLocationKey],
					 [earn].[RiskCodeKey],
					 [earn].[InternalCessionPercent]
		END
		ELSE
		BEGIN
			DELETE	earn
			FROM	[amlg].[fctEarnings] earn
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = earn.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			WHERE	[AccountingDateKey] BETWEEN @PeriodStartDateKey AND @PeriodEndDateKey
			AND		[DataSourceKey] = @DataSourceKey
		END

		INSERT INTO [amlg].[fctEarnings] WITH (TABLOCK)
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
			[ParticipantKey],
			[SolvencyLocationKey],
			[SCRLocationKey],
			[RiskCodeKey],
			[InternalCessionPercent],
			[EarnedGrossWrittenPremiumOrig],
			[UnearnedGrossWrittenPremiumOrig],
			[IncurredAcquisitionCostOrig],
			[DeferredAcquisitionCostOrig],
			[EarnedNetWrittenPremiumOrig],
			[UnearnedNetWrittenPremiumOrig],
			[ExternalCedeUnearnedGrossWrittenPremiumOrig],
			[InternalCedeUnearnedGrossWrittenPremiumOrig],
			[ExternalCedeDeferredAcquisitionCostOrig],
			[InternalCedeDeferredAcquisitionCostOrig],
			[DeferredAcquisitionCostCedingCommissionOrig],
			[DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
			[EarnedGrossWrittenPremiumUSD],
			[UnearnedGrossWrittenPremiumUSD],
			[IncurredAcquisitionCostUSD],
			[DeferredAcquisitionCostUSD],
			[EarnedNetWrittenPremiumUSD],
			[UnearnedNetWrittenPremiumUSD],
			[ExternalCedeEarnedGrossWrittenPremiumUSD],
			[ExternalCedeUnearnedGrossWrittenPremiumUSD],
			[InternalCedeEarnedGrossWrittenPremiumUSD],
			[InternalCedeUnearnedGrossWrittenPremiumUSD],
			[ExternalCedeIncurredAcquisitionCostUSD],
			[ExternalCedeDeferredAcquisitionCostUSD],
			[InternalCedeIncurredAcquisitionCostUSD],
			[InternalCedeDeferredAcquisitionCostUSD],
			[DeferredAcquisitionCostCedingCommissionUSD],
			[IncurredAcquisitionCostCedingCommissionUSD],
			[DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
			[IncurredAcquisitionCostICPCedingCommissionIncomeUSD]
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
			[ParticipantKey],
			[SolvencyLocationKey],
			[SCRLocationKey],
			[RiskCodeKey],
			[InternalCessionPercent],
			SUM([EarnedGrossWrittenPremiumOrig]) [EarnedGrossWrittenPremiumOrig],
			SUM([UnearnedGrossWrittenPremiumOrig]) [UnearnedGrossWrittenPremiumOrig],
			SUM([IncurredAcquisitionCostOrig]) [IncurredAcquisitionCostOrig],
			SUM([DeferredAcquisitionCostOrig]) [DeferredAcquisitionCostOrig],
			SUM([EarnedNetWrittenPremiumOrig]) [EarnedNetWrittenPremiumOrig],
			SUM([UnearnedNetWrittenPremiumOrig]) [UnearnedNetWrittenPremiumOrig],
			SUM([ExternalCedeUnearnedGrossWrittenPremiumOrig]) [ExternalCedeUnearnedGrossWrittenPremiumOrig],
			SUM([InternalCedeUnearnedGrossWrittenPremiumOrig]) [InternalCedeUnearnedGrossWrittenPremiumOrig],
			SUM([ExternalCedeDeferredAcquisitionCostOrig]) [ExternalCedeDeferredAcquisitionCostOrig],
			SUM([InternalCedeDeferredAcquisitionCostOrig]) [InternalCedeDeferredAcquisitionCostOrig],
			SUM([DeferredAcquisitionCostCedingCommissionOrig]) [DeferredAcquisitionCostCedingCommissionOrig],
			SUM([DeferredAcquisitionCostICPCedingCommissionIncomeOrig]) [DeferredAcquisitionCostICPCedingCommissionIncomeOrig],
			SUM([EarnedGrossWrittenPremiumUSD]) [EarnedGrossWrittenPremiumUSD],
			SUM([UnearnedGrossWrittenPremiumUSD]) [UnearnedGrossWrittenPremiumUSD],
			SUM([IncurredAcquisitionCostUSD]) [IncurredAcquisitionCostUSD],
			SUM([DeferredAcquisitionCostUSD]) [DeferredAcquisitionCostUSD],
			SUM([EarnedNetWrittenPremiumUSD]) [EarnedNetWrittenPremiumUSD],
			SUM([UnearnedNetWrittenPremiumUSD]) [UnearnedNetWrittenPremiumUSD],
			SUM([ExternalCedeEarnedGrossWrittenPremiumUSD]) [ExternalCedeEarnedGrossWrittenPremiumUSD],
			SUM([ExternalCedeUnearnedGrossWrittenPremiumUSD]) [ExternalCedeUnearnedGrossWrittenPremiumUSD],
			SUM([InternalCedeEarnedGrossWrittenPremiumUSD]) [InternalCedeEarnedGrossWrittenPremiumUSD],
			SUM([InternalCedeUnearnedGrossWrittenPremiumUSD]) [InternalCedeUnearnedGrossWrittenPremiumUSD],
			SUM([ExternalCedeIncurredAcquisitionCostUSD]) [ExternalCedeIncurredAcquisitionCostUSD],
			SUM([ExternalCedeDeferredAcquisitionCostUSD]) [ExternalCedeDeferredAcquisitionCostUSD],
			SUM([InternalCedeIncurredAcquisitionCostUSD]) [InternalCedeIncurredAcquisitionCostUSD],
			SUM([InternalCedeDeferredAcquisitionCostUSD]) [InternalCedeDeferredAcquisitionCostUSD],
			SUM([DeferredAcquisitionCostCedingCommissionUSD]) [DeferredAcquisitionCostCedingCommissionUSD],
			SUM([IncurredAcquisitionCostCedingCommissionUSD]) [DeferredAcquisitionCostCedingCommissionUSD],
			SUM([DeferredAcquisitionCostICPCedingCommissionIncomeUSD]) [DeferredAcquisitionCostICPCedingCommissionIncomeUSD],
			SUM([IncurredAcquisitionCostICPCedingCommissionIncomeUSD]) [DeferredAcquisitionCostICPCedingCommissionIncomeUSD]
		FROM [tmpdb].[Earnings]
		GROUP BY 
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
			[SCRLocationKey],
			[RiskCodeKey],
			[InternalCessionPercent]
		HAVING ABS(SUM([EarnedGrossWrittenPremiumOrig])) >= 0.01
			OR ABS(SUM([UnearnedGrossWrittenPremiumOrig])) >= 0.01
			OR ABS(SUM([IncurredAcquisitionCostOrig])) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostOrig])) >= 0.01
			OR ABS(SUM([EarnedNetWrittenPremiumOrig])) >= 0.01
			OR ABS(SUM([UnearnedNetWrittenPremiumOrig])) >= 0.01
			OR ABS(SUM([ExternalCedeUnearnedGrossWrittenPremiumOrig])) >= 0.01
			OR ABS(SUM([InternalCedeUnearnedGrossWrittenPremiumOrig])) >= 0.01
			OR ABS(SUM([ExternalCedeDeferredAcquisitionCostOrig])) >= 0.01
			OR ABS(SUM([InternalCedeDeferredAcquisitionCostOrig])) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostCedingCommissionOrig])) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostICPCedingCommissionIncomeOrig])) >= 0.01
			OR ABS(SUM([EarnedGrossWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([UnearnedGrossWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([IncurredAcquisitionCostUSD])) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostUSD])) >= 0.01
			OR ABS(SUM([EarnedNetWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([UnearnedNetWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([ExternalCedeEarnedGrossWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([ExternalCedeUnearnedGrossWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([InternalCedeEarnedGrossWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([InternalCedeUnearnedGrossWrittenPremiumUSD])) >= 0.01
			OR ABS(SUM([ExternalCedeIncurredAcquisitionCostUSD])) >= 0.01
			OR ABS(SUM([ExternalCedeDeferredAcquisitionCostUSD])) >= 0.01
			OR ABS(SUM([InternalCedeIncurredAcquisitionCostUSD])) >= 0.01
			OR ABS(SUM([InternalCedeDeferredAcquisitionCostUSD])) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostCedingCommissionUSD])) >= 0.01
			OR ABS(SUM([IncurredAcquisitionCostCedingCommissionUSD])) >= 0.01
			OR ABS(SUM([DeferredAcquisitionCostICPCedingCommissionIncomeUSD])) >= 0.01
			OR ABS(SUM([IncurredAcquisitionCostICPCedingCommissionIncomeUSD])) >= 0.01
	
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		UPDATE STATISTICS [amlg].[fctEarnings]
				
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
						
    --COMMIT TRANSACTION 

END TRY

BEGIN CATCH
        
    /*IF @@TRANCOUNT > 0 
        BEGIN
            ROLLBACK TRANSACTION ;
        END
	*/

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

