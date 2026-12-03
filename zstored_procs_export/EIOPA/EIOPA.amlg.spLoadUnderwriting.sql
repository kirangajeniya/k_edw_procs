-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadUnderwriting


CREATE PROCEDURE [amlg].[spLoadUnderwriting]
	(
		@vchJurisdictionCode VARCHAR(255),
		@intAuditKey INT,
		@dtPeriodStart DATETIME,
		@dtPeriodEnd DATETIME,
		@bitMaintainHistory BIT = 1
	)
AS

	/************************************************************************************************************************************************************
	**		Name:	[amlg].[spLoad*]
	**		Desc:	This proc loads data into
	**          EIOPA.amlg.*
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ----------------------------------------------------------------------------------------------------------------------
	**		2019-07-04	Max Hill			Adding to dbo.etl_controller
	**		2019-11-06  Colin Daley			EDW-3612 Adding TPA Fees	
	**		2020-06-17  Colin Daley			EDW-5062 Adding ISNULL check to SUMMABLE_BROKERAGE and adding SUMMABLE_BROKERAGE to NetWrittenPremium calculation 	
	**		2021-12-15  Colin Daley			SD-175410 exclude new MINIMUM CEDED NET PREMIUM source
	*************************************************************************************************************************************************************/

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
				@DataSourceKey INT = 1

		DECLARE @Today_src_Code VARCHAR(255)

		SELECT	@Today_src_Code = [src_Code] 
		FROM	[amlg].[dimDate] 
		WHERE	[DateKey ] = 19000100

		TRUNCATE TABLE [tmpdb].[UnderwritingDirectCommission]

		INSERT INTO [tmpdb].[UnderwritingDirectCommission]
			(
				[INSRD_CD],
				[POLICY_SOURCE],
				[RISK_LOC_CTRY_NAME],
				[UW__1],
				[INCEPT__1],
				[CommissionICP]
			)
		SELECT	mp.[INSRD_CD],
				mp.[POLICY_SOURCE],
				mp.[RISK_LOC_CTRY_NAME],
				mp.[UW__1],
				mp.[INCEPT__1],
				icp.[CommissionICP]
		FROM 
			(
				SELECT DISTINCT 
					mp.[INSRD_CD], 
					mp.[POLICY_SOURCE],
					mp.[RISK_LOC_CTRY_NAME],
					mp.[UW__1],
					mp.[INCEPT__1]
				FROM [EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] mp 
			) mp 
		CROSS APPLY [EDW_PREPROD].[dbo].[GET_COMMISSION_ICP] (mp.INSRD_CD, mp.[POLICY_SOURCE],mp.RISK_LOC_CTRY_NAME, mp.UW__1, CONVERT(DATETIME, mp.INCEPT__1)) icp

		UPDATE STATISTICS [tmpdb].[UnderwritingDirectCommission]

		TRUNCATE TABLE [tmpdb].[UnderwritingSource]
			
		INSERT INTO [tmpdb].[UnderwritingSource]
			(
				[src_Code]
				,[PolicyContract_src_Code]
				,[OriginalCurrency_src_Code]
				,[LedgerCode_HashValue]
				,[solvency_II_regulatory_key]
				,[AccountingDate_src_Code]
				,[SettlementDueDate_src_Code]
				,[EdwDate_src_Code]
				,[Participant_src_Code]
				,[InternalCessionPercent]
				,[CommissionICP]
				,[GrossWrittenPremiumOrig]
				,[BrokerageOrig]
				,[CommissionOrig]
				,[TaxOrig]
				,[MiscellaneousExpensesOrig]
				,[AcquisitionCostOrig]
				,[NetWrittenPremiumOrig]
				,[ReinstatementPremiumOrig]
				,[GrossWrittenPremiumUSD]
				,[BrokerageUSD]
				,[CommissionUSD]
				,[TaxUSD]
				,[MiscellaneousExpensesUSD]
				,[AcquisitionCostUSD]
				,[NetWrittenPremiumUSD]
				,[ReinstatementPremiumUSD]
				,[ExternalCedeGrossWrittenPremiumUSD]
				,[ExternalCedeBrokerageUSD]
				,[ExternalCedeCommissionUSD]
				,[ExternalCedeTaxUSD]
				,[ExternalCedeMiscellaneousExpensesUSD]
				,[ExternalCedeAcquisitionCostUSD]
				,[ExternalCedeReinstatementPremiumUSD]
				,[CedingCommissionUSD]
				,[LossAdjustmentExpensesOrig]
				,[LossAdjustmentExpensesUSD]
				,[CededLossAdjustmentExpensesOrig]
				,[CededLossAdjustmentExpensesUSD]
				,[TPAFeesUSD]
				,[TPAFeesOrig]
				,[InternalCedeTPAFeesUSD]
				,[InternalCedeTPAFeesOrig]
			)
		SELECT	
			CONVERT(VARCHAR(255), ISNULL(duw.[DIRECT_MSTR_PLCY_OID],'') +'|'+ 	COALESCE(duw.[STATSHEADERSEQ], duw.[AUDIT_NBR], '') +'|'+ ISNULL(CONVERT(VARCHAR(255),[StatsSecSeq]),'') +'|'+	ISNULL(CONVERT(VARCHAR(255),[StatsAmtSeq]),'')) COLLATE DATABASE_DEFAULT [src_Code],
			CONVERT(VARCHAR(255), duw.[DIRECT_MSTR_PLCY_OID]) COLLATE DATABASE_DEFAULT [PolicyContract_src_Code],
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
			CONVERT(VARCHAR(255), accdt.[BE_ID]) COLLATE DATABASE_DEFAULT [AccountingDate_src_Code],	
			CONVERT(VARCHAR(255), sdd.BE_ID) COLLATE DATABASE_DEFAULT [SettlementDueDate_src_Code],
			CONVERT(VARCHAR(255), duw.[ENTRY_DATE_DAY__OID]) COLLATE DATABASE_DEFAULT [EdwDate_src_Code],
			CONVERT(VARCHAR(255), part.PART_CD) COLLATE DATABASE_DEFAULT [Participant_src_Code],
			CONVERT(DECIMAL(18,8), duw.[TRANSACTIONICP]) [InternalCessionPercent],
			CONVERT(DECIMAL(18,8), icp.[CommissionICP]) [CommissionICP],

			CONVERT(DECIMAL(18,4), duw.[PREMIUM]) [GrossWrittenPremiumOrig],
			CONVERT(DECIMAL(18,4), duw.[BROKERAGE]) [BrokerageOrig],
			CONVERT(DECIMAL(18,4), duw.[COMMISION]) [CommissionOrig],
			CONVERT(DECIMAL(18,4),	CASE 
									WHEN (	ap.POLICY_SOURCE = 'GENIUS'
											AND	(
													(RC.REV_CD_GROUPING_CD ='1' OR RC.REV_CD_CD ='TAX')	AND RC.REV_CD_CD NOT IN ('FET', 'GBD', 'GCM', 'GSD', 'PRG','LIO', 'MGT','MDD', 'MDN', 'Not classified at this level') ) --Accounting Treatment 100520
												OR	(RC.REV_CD_CD ='FET') --Accounting Treatment 100521
										)
									THEN TRANSACTION_AMOUNT
									END) [TaxOrig],
			CONVERT(DECIMAL(18,4), duw.[MISC_EXP]) [MiscellaneousExpensesOrig],
			CONVERT(DECIMAL(18,4), duw.[ACQUISITIONCOST]) [AcquisitionCostOrig],
			CONVERT(DECIMAL(18,4), duw.[NETPREMIUM]) [NetWrittenPremiumOrig],
			CONVERT(DECIMAL(18,4), NULL) [ReinstatementPremiumOrig],
			CONVERT(DECIMAL(18,4), duw.[PREMIUMUSD]) [GrossWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4), duw.[BROKERAGEUSD]) [BrokerageUSD],
			CONVERT(DECIMAL(18,4), duw.[COMMISSIONUSD]) [CommissionUSD],
			CONVERT(DECIMAL(18,4),	CASE 
									WHEN (	ap.POLICY_SOURCE = 'GENIUS'
											AND	(
													(RC.REV_CD_GROUPING_CD ='1' OR RC.REV_CD_CD ='TAX')	AND RC.REV_CD_CD NOT IN ('FET', 'GBD', 'GCM', 'GSD', 'PRG','LIO', 'MGT','MDD', 'MDN', 'Not classified at this level') ) --Accounting Treatment 100520
												OR	(RC.REV_CD_CD ='FET') --Accounting Treatment 100521
										)
									THEN TRANSACTION_AMOUNT__USD_ 
									END) [TaxUSD],
			CONVERT(DECIMAL(18,4), duw.[MISC_EXP_USD]) [MiscellaneousExpensesUSD],
			CONVERT(DECIMAL(18,4), duw.[ACQUISITION_COST_USD]) [AcquisitionCostUSD],
			CONVERT(DECIMAL(18,4), duw.[NETPREMIUMUSD]) [NetWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4), NULL) [ReinstatementPremiumUSD],
			CONVERT(DECIMAL(18,4), duw.[CEDEDPREMIUMUSD]) [ExternalCedeGrossWrittenPremiumUSD],
			CONVERT(DECIMAL(18,4), duw.[CEDED_BROKERAGE_USD]) [ExternalCedeBrokerageUSD],
			CONVERT(DECIMAL(18,4), duw.[CEDED_COMMISSION_USD]) [ExternalCedeCommissionUSD],
			CONVERT(DECIMAL(18,4), ISNULL(duw.[CEDED_PREM_TAX_DED_USD],0) + ISNULL(duw.[CEDED_TAX_USD],0) + ISNULL(duw.[CEDED_INS_TAX_ADD_USD],0)) [ExternalCedeTaxUSD],
			CONVERT(DECIMAL(18,4), duw.[CEDED_MISC_EXP_USD]) [ExternalCedeMiscellaneousExpensesUSD],
			CONVERT(DECIMAL(18,4), duw.[CEDED_ACQUISITION_COST_US]) [ExternalCedeAcquisitionCostUSD],
			CONVERT(DECIMAL(18,4), NULL) [ExternalCedeReinstatementPremiumUSD],
			CONVERT(DECIMAL(18,4), duw.[CEDING_COMMISSION_USD]) [CedingCommissionUSD],
			CONVERT(DECIMAL(18,4), duw.[LAE]) [LossAdjustmentExpensesOrig],
			CONVERT(DECIMAL(18,4), duw.[LAE_USD]) [LossAdjustmentExpensesUSD],
			CONVERT(DECIMAL(18,4), duw.[CEDED_LAE]) [CededLossAdjustmentExpensesOrig],
			CONVERT(DECIMAL(18,4), duw.[CEDED_LAE_USD]) [CededLossAdjustmentExpensesUSD],
			/* EDW-3612 Adding TPA Fees */
			CONVERT(DECIMAL(18,4), CASE WHEN rc.REV_CD_CD = 'TPA' THEN TRANSACTION_AMOUNT__USD_
										ELSE 0.0
									END) AS [TPAFeesUSD], 
			CONVERT(DECIMAL(18,4), CASE WHEN rc.REV_CD_CD = 'TPA' THEN CONVERT(DECIMAL(18,4),TRANSACTION_AMOUNT)
										ELSE 0.0
									END) AS [TPAFeesOrig],
			CONVERT(DECIMAL(18,4), CASE WHEN rc.REV_CD_CD = 'TPA' THEN .85 * TRANSACTION_AMOUNT__USD_
										ELSE 0.0
									END) AS [InternalCedeTPAFeesUSD], 
			CONVERT(DECIMAL(18,4), CASE WHEN rc.REV_CD_CD = 'TPA' THEN .85 * CONVERT(DECIMAL(18,4),TRANSACTION_AMOUNT)
										ELSE 0.0
									END) AS [InternalCedeTPAFeesOrig]
		FROM [EDW_PREPROD].[WHSUSR].[RS_DIRECT_UNDERWRITING] duw
		JOIN [EIOPA].[amlg].[dimLedger] ldg ON duw.[L01] COLLATE DATABASE_DEFAULT = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
		JOIN [EIOPA].[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN [EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] mp ON mp.BE_ID = duw.DIRECT_MSTR_PLCY_OID AND mp.[END_DATE] = '9999-12-31'
		JOIN [EDW_PREPROD].[dbo].[ATT_PLCY_EDW] ap ON ap.MSTR_PLCY_CD = mp.MSTR_PLCY_CD
		JOIN [EDW_PREPROD].[dbo].[MAP_REVENUE_CODE] RC on RC.BE_ID = duw.REV_CD_OID AND RC.END_DATE = '9999-12-31'
		JOIN [EDW_PREPROD].[dbo].[MAP_TIME] accdt ON duw.[ADJ_ACCT_PERIOD_MONTH__OI] = accdt.[BE_ID] 
		LEFT JOIN [EDW_PREPROD].[dbo].[MAP_ORIGINAL_CURRENCY] cur ON cur.BE_ID = duw.[ORIG_ORIG_CURR_OID]
		LEFT JOIN [EDW_PREPROD].[dbo].[MAP_ORIGINAL_CURRENCY_KAL] curk ON cur.ORIG_CURR_CD = curk.ORIG_CURR_CD
		LEFT JOIN [EDW_PREPROD].[dbo].[MAP_TIME] sdd ON duw.[SETTL_DUE_DT] = sdd.K2PERIOD_OF_TIME 
		LEFT JOIN [EDW_PREPROD].[dbo].[MAP_PARTICIPANT_EDW] AS part ON part.BE_ID = duw.PART_OID AND @dtPeriodEnd BETWEEN mp.[START_DATE] AND part.[END_DATE] 
		LEFT JOIN [tmpdb].[UnderwritingDirectCommission] icp ON [icp].[INSRD_CD] = [mp].[INSRD_CD]
															AND [icp].[Policy_source] = [mp].[policy_source]
															AND [icp].[RISK_LOC_CTRY_NAME] = [mp].[RISK_LOC_CTRY_NAME]
															AND [icp].[UW__1] = [mp].[UW__1]
															AND [icp].[INCEPT__1] = [mp].[INCEPT__1]
		WHERE accdt.K1PERIOD_OF_TIME BETWEEN @dtPeriodStart AND @dtPeriodEnd
		AND duw.source_key <> 16 -- SD-175410
			
		INSERT INTO [tmpdb].[UnderwritingSource]
			(
				[src_Code]
				,[PolicyContract_src_Code]
				,[OriginalCurrency_src_Code]
				,[LedgerCode_HashValue]
				,[solvency_II_regulatory_key]
				,[AccountingDate_src_Code]
				,[SettlementDueDate_src_Code]
				,[EdwDate_src_Code]
				,[Participant_src_Code]
				,[InternalCessionPercent]
				,[CommissionICP]
				,[GrossWrittenPremiumOrig]
				,[BrokerageOrig]
				,[CommissionOrig]
				,[TaxOrig]
				,[MiscellaneousExpensesOrig]
				,[AcquisitionCostOrig]
				,[NetWrittenPremiumOrig]
				,[ReinstatementPremiumOrig]
				,[GrossWrittenPremiumUSD]
				,[BrokerageUSD]
				,[CommissionUSD]
				,[TaxUSD]
				,[MiscellaneousExpensesUSD]
				,[AcquisitionCostUSD]
				,[NetWrittenPremiumUSD]
				,[ReinstatementPremiumUSD]
				,[ExternalCedeGrossWrittenPremiumUSD]
				,[ExternalCedeBrokerageUSD]
				,[ExternalCedeCommissionUSD]
				,[ExternalCedeTaxUSD]
				,[ExternalCedeMiscellaneousExpensesUSD]
				,[ExternalCedeAcquisitionCostUSD]
				,[ExternalCedeReinstatementPremiumUSD]
				,[CedingCommissionUSD]
				,[LossAdjustmentExpensesOrig]
				,[LossAdjustmentExpensesUSD]
				,[CededLossAdjustmentExpensesOrig]
				,[CededLossAdjustmentExpensesUSD]				
				,[TPAFeesUSD]
				,[TPAFeesOrig]
				,[InternalCedeTPAFeesUSD]
				,[InternalCedeTPAFeesOrig]
			)
		 SELECT
				CONVERT(VARCHAR(255), tuw.ID) COLLATE DATABASE_DEFAULT [src_Code],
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
				CONVERT(VARCHAR(255), mt.BE_ID) COLLATE DATABASE_DEFAULT [AccountingDate_src_Code],	
				CONVERT(VARCHAR(255), mt.BE_ID) COLLATE DATABASE_DEFAULT [SettlementDueDate_src_Code],
				CONVERT(VARCHAR(255), mt.BE_ID) COLLATE DATABASE_DEFAULT [EdwDate_src_Code],
				CONVERT(VARCHAR(255), 'NULL') COLLATE DATABASE_DEFAULT [Participant_src_Code],
				/*
				For US companies 2018 and post, we need to apply 0% ICP for premium but not for earnings
				Rather than break the grain of rs_tirs_underwriting and separate out premium and earnings we can easily target premium since we load it and uepr as individual measure groups.
				Fixing rs_tirs_underwriting is a whole project unto itself to be tackled ASAP
				*/
				CONVERT(DECIMAL(18,8), CASE WHEN Year(tuw.[reg_date]) >= 2018 AND mc.[RPT_OFF_NAME] IN ('Miami','Miami Lloyds Coverholder','NY Fac','NY Treaty') THEN CONVERT(NUMERIC(18,8), 0) ELSE mc.[premiumICP] END) [InternalCessionPercent],
				CONVERT(DECIMAL(18,8), icp.[CommissionICP]) [CommissionICP],
				CONVERT(DECIMAL(18,4), (ISNULL(tuw.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],0)-ISNULL(tuw.[SUMMABLE_NO_CLM_RBT],0))) [GrossWrittenPremiumOrig],
				CONVERT(DECIMAL(18,4), -ISNULL(tuw.[SUMMABLE_Brokerage],0)) [BrokerageOrig],
				CONVERT(DECIMAL(18,4), -(ISNULL(tuw.[SUMMABLE_Commission],0)+ISNULL(tuw.[SUMMABLE_Overrider_Commission],0)+ISNULL(tuw.[SUMMABLE_Profit_Commission_Paid],0)+ISNULL(tuw.[SUMMABLE_Provisional_Commission],0)+ISNULL(tuw.[SUMMABLE_Sliding_Scale_Commission],0)+ISNULL(tuw.[SUMMABLE_Deferred_Commission],0))) [CommissionOrig],
				CONVERT(DECIMAL(18,4), -(ISNULL(tuw.[SUMMABLE_tax_nonrefund],0)+ISNULL(tuw.[SUMMABLE_tax_on_prem],0)+ISNULL(tuw.[SUMMABLE_Tax_refund],0))) [TaxOrig],
				CONVERT(DECIMAL(18,4), null) [MiscellaneousExpensesOrig],
				CONVERT(DECIMAL(18,4), -((ISNULL(tuw.[SUMMABLE_Commission],0)+ISNULL(tuw.[SUMMABLE_Overrider_Commission],0)+ISNULL(tuw.[SUMMABLE_Profit_Commission_Paid],0)+ISNULL(tuw.[SUMMABLE_Provisional_Commission],0)+ISNULL(tuw.[SUMMABLE_Sliding_Scale_Commission],0)+ISNULL(tuw.[SUMMABLE_Deferred_Commission],0) + (ISNULL(tuw.[SUMMABLE_tax_nonrefund],0)+ISNULL(tuw.[SUMMABLE_tax_on_prem],0)+ISNULL(tuw.[SUMMABLE_Tax_refund],0))))) [AcquisitionCostOrig],
				CONVERT(DECIMAL(18,4), (ISNULL(tuw.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES],0)-ISNULL(tuw.[SUMMABLE_NO_CLM_RBT],0))-(ISNULL(tuw.[SUMMABLE_Brokerage],0))-((ISNULL(tuw.[SUMMABLE_Commission],0)+ISNULL(tuw.[SUMMABLE_Overrider_Commission],0)+ISNULL(tuw.[SUMMABLE_Profit_Commission_Paid],0)+ISNULL(tuw.[SUMMABLE_Provisional_Commission],0)+ISNULL(tuw.[SUMMABLE_Sliding_Scale_Commission],0)+ISNULL(tuw.[SUMMABLE_Deferred_Commission],0) + (ISNULL(tuw.[SUMMABLE_tax_nonrefund],0)+ISNULL(tuw.[SUMMABLE_tax_on_prem],0)+ISNULL(tuw.[SUMMABLE_Tax_refund],0))))) [NetWrittenPremiumOrig],
				CONVERT(DECIMAL(18,4), [SUMMABLE_WRTN_PREM_Reinstatement_Premium]) [ReinstatementPremiumOrig],
				CONVERT(DECIMAL(18,4), (ISNULL(tuw.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0)-ISNULL(tuw.[SUMMABLE_NO_CLM_RBT_USD],0))) [GrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), -ISNULL(tuw.[SUMMABLE_Brokerage_USD],0)) [BrokerageUSD],
				CONVERT(DECIMAL(18,4), -(ISNULL(tuw.[SUMMABLE_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_Profit_Commission_Paid_USD],0)+ISNULL(tuw.[SUMMABLE_Sliding_Scale_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_Overrider_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_Provisional_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_Deferred_Commission_USD],0))) [CommissionUSD],
				CONVERT(DECIMAL(18,4), -(ISNULL(tuw.[SUMMABLE_tax_nonrefund_USD],0)+ISNULL(tuw.[SUMMABLE_tax_on_prem_USD],0)+ISNULL(tuw.[SUMMABLE_Tax_refund_USD],0))) [TaxUSD],
				CONVERT(DECIMAL(18,4), null) [MiscellaneousExpensesUSD],
				CONVERT(DECIMAL(18,4), -((ISNULL(tuw.[SUMMABLE_Brokerage_USD],0))+(ISNULL(tuw.[SUMMABLE_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_Profit_Commission_Paid_USD],0)+ISNULL(tuw.[SUMMABLE_Sliding_Scale_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_Overrider_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_Provisional_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_Deferred_Commission_USD],0))+(ISNULL(tuw.[SUMMABLE_tax_nonrefund_USD],0)+ISNULL(tuw.[SUMMABLE_tax_on_prem_USD],0)+ISNULL(tuw.[SUMMABLE_Tax_refund_USD],0)))) [AcquisitionCostUSD],
				CONVERT(DECIMAL(18,4), (ISNULL(tuw.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD],0)-ISNULL(tuw.[SUMMABLE_NO_CLM_RBT_USD],0))-(ISNULL(tuw.[SUMMABLE_Brokerage_USD],0)+(ISNULL(tuw.[SUMMABLE_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_Profit_Commission_Paid_USD],0)+ISNULL(tuw.[SUMMABLE_Sliding_Scale_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_Overrider_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_Provisional_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_Deferred_Commission_USD],0))+(ISNULL(tuw.[SUMMABLE_tax_nonrefund_USD],0)+ISNULL(tuw.[SUMMABLE_tax_on_prem_USD],0)+ISNULL(tuw.[SUMMABLE_Tax_refund_USD],0)))) [NetWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), [SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD]) [ReinstatementPremiumUSD],
				CONVERT(DECIMAL(18,4), -(ISNULL(tuw.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD],0)-ISNULL(tuw.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD],0))) [ExternalCedeGrossWrittenPremiumUSD],
				CONVERT(DECIMAL(18,4), ISNULL(tuw.[SUMMABLE_CEDED_Brokerage_USD],0)) [ExternalCedeBrokerageUSD],
				CONVERT(DECIMAL(18,4), (ISNULL(tuw.[SUMMABLE_CEDED_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_CEDED_Profit_Commission_Paid_USD],0)+ISNULL(tuw.[SUMMABLE_CEDED_Sliding_Scale_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_CEDED_Overrider_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_CEDED_Provisional_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_CEDED_Deferred_Commission_USD],0))) [ExternalCedeCommissionUSD],
				CONVERT(DECIMAL(18,4), (ISNULL(tuw.[SUMMABLE_CEDED_tax_nonrefund_USD],0)+ISNULL(tuw.[SUMMABLE_CEDED_tax_on_prem_USD],0)+ISNULL(tuw.[SUMMABLE_CEDED_Tax_refund_USD],0))) [ExternalCedeTaxUSD],
				CONVERT(DECIMAL(18,4), null) [ExternalCedeMiscellaneousExpensesUSD],
				CONVERT(DECIMAL(18,4), (ISNULL(tuw.[SUMMABLE_CEDED_Brokerage_USD],0))+(ISNULL(tuw.[SUMMABLE_CEDED_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_CEDED_Profit_Commission_Paid_USD],0)+ISNULL(tuw.[SUMMABLE_CEDED_Sliding_Scale_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_CEDED_Overrider_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_CEDED_Provisional_Commission_USD],0)+ISNULL(tuw.[SUMMABLE_CEDED_Deferred_Commission_USD],0))+(ISNULL(tuw.[SUMMABLE_CEDED_tax_nonrefund_USD],0)+ISNULL(tuw.[SUMMABLE_CEDED_tax_on_prem_USD],0)+ISNULL(tuw.[SUMMABLE_CEDED_Tax_refund_USD],0))) [ExternalCedeAcquisitionCostUSD],
				CONVERT(DECIMAL(18,4), -[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD]) [ExternalCedeReinstatementPremiumUSD],
				CONVERT(DECIMAL(18,4), null) [CedingCommissionUSD],
				CONVERT(DECIMAL(18,4), null) [LossAdjustmentExpensesOrig],
				CONVERT(DECIMAL(18,4), null) [LossAdjustmentExpensesUSD],
				CONVERT(DECIMAL(18,4), null) [CededLossAdjustmentExpensesOrig],
				CONVERT(DECIMAL(18,4), null) [CededLossAdjustmentExpensesUSD],
				CONVERT(DECIMAL(18,4), null) [TPAFeesUSD],
				CONVERT(DECIMAL(18,4), null) [TPAFeesOrig],
				CONVERT(DECIMAL(18,4), null) [InternalCedeTPAFeesUSD],
				CONVERT(DECIMAL(18,4), null) [InternalCedeTPAFeesOrig]
			FROM [EDW_PREPROD].[dbo].[RS_TIRS_UNDERWRITING] tuw
			JOIN [EIOPA].[amlg].[dimLedger] ldg ON tuw.[L01] COLLATE DATABASE_DEFAULT = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
			JOIN [EIOPA].[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			JOIN [EDW_PREPROD].[dbo].[MAP_CONTRACT_EDW] mc ON tuw.[CONTRACT_NBR] = mc.CONTRACT_NBR AND mc.[CNTRCT_SEC] = '$NOOID' AND mc.[END_DATE] = '9999-12-31' AND NOT mc.[BE_ID] = '-9999'
			LEFT JOIN [EDW_PREPROD].[dbo].[MAP_TIME] mt ON tuw.[reg_date] = mt.[K2PERIOD_OF_TIME] AND NOT mt.[DAY_] = '$NOOID' 
			LEFT JOIN [SRC_TIRS_DB].[dbo].[xrf_curr_names] tcurr ON tcurr.curr_cd COLLATE SQL_Latin1_General_CP1_CI_AS = tuw.TIRS_ORIG_CURR_CD 
			LEFT JOIN [EDW_PREPROD].[dbo].[MAP_ORIGINAL_CURRENCY_KAL] curk ON ISNULL(tcurr.curr_iso_cd COLLATE SQL_Latin1_General_CP1_CI_AS, tuw.TIRS_ORIG_CURR_CD) = curk.ORIG_CURR_CD
			LEFT JOIN [DM_DataStandard].[tirs].[LegalEntity] le ON tuw.[RPT_OFC_NM] = le.[rpt_ofc_nm] AND tuw.[Source] = 'TIRS'
			CROSS APPLY [EDW_PREPROD].[dbo].[GET_COMMISSION_ICP](IIF(tuw.[Source]='Openbox','AWAL',le.[insurercode]), mc.[PLCY_SRC],  mc.EXPOS_TERR_NAME,  mc.UNDERWRITING_YEAR, mc.EFF_DT) icp
			WHERE tuw.reg_date BETWEEN @dtPeriodStart AND @dtPeriodEnd

			UPDATE STATISTICS [tmpdb].[UnderwritingSource]

			-- main query
			TRUNCATE TABLE [tmpdb].[Underwriting]

			INSERT INTO [tmpdb].[Underwriting] WITH (TABLOCK)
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
					[ReinstatementPremiumOrig],
					[GrossWrittenPremiumUSD],
					[BrokerageUSD],
					[CommissionUSD],
					[TaxUSD],
					[MiscellaneousExpensesUSD],
					[AcquisitionCostUSD],
					[NetWrittenPremiumUSD],
					[ReinstatementPremiumUSD],
					[ExternalCedeGrossWrittenPremiumUSD],
					[InternalCedeGrossWrittenPremiumUSD],
					[ExternalCedeBrokerageUSD],
					[ExternalCedeCommissionUSD],
					[ExternalCedeTaxUSD],
					[ExternalCedeMiscellaneousExpensesUSD],
					[ExternalCedeAcquisitionCostUSD],
					[InternalCedeAcquisitionCostUSD],
					[ExternalCedeReinstatementPremiumUSD],
					[InternalCedeReinstatementPremiumUSD],
					[CedingCommissionUSD],
					[InternalCedeCedingCommissionUSD],
					[ICPCedingCommissionIncomeUSD],
					[LossAdjustmentExpensesOrig],
					[LossAdjustmentExpensesUSD],
					[CededLossAdjustmentExpensesOrig],
					[CededLossAdjustmentExpensesUSD],
					[TPAFeesUSD],
					[TPAFeesOrig],
					[InternalCedeTPAFeesUSD],
					[InternalCedeTPAFeesOrig]
				)
			SELECT	@intAuditKey [InsertAuditKey],
				@DataSourceKey [DataSourceKey],
				src.[src_Code],
				ISNULL(pc.[PolicyContractKey], -1) [PolicyContractKey],
				ISNULL(pc.[UnderwritingYearKey], -1) [YearKey],
				ISNULL(cur.[CurrencyKey], -1) [OriginalCurrencyKey],
				ISNULL(pc.[OrganisationKey], -1) [OrganisationKey],
				lc.[LedgerCodeKey],
				CASE 
					WHEN @vchJurisdictionCode = 'Lloyds' THEN ISNULL([risksplits].[SolvencyClassKey],-1) -- use mop and risk code split to get the key
					ELSE ISNULL(sc.SolvencyClassKey, CASE WHEN s2.[EIOPA_(AWAC_Europe_-_Solvency_II_Lines_of_business)] IS NULL THEN -1 ELSE 0 END) 
				END [SolvencyClassKey],
				ISNULL(accdt.[DateKey], 19000100) [AccountingDateKey],
				ISNULL(edwdt.[DateKey], 19000100) [EdwDateKey],
				ISNULL(sdddt.[DateKey], 19000100) [SettlementDueDateKey],
				ISNULL(part.[ParticipantKey], -1) [ParticipantKey],
				CASE
					WHEN @vchJurisdictionCode = 'Lloyds' THEN ISNULL([risksplits].[SolvencyLocationKey],-1) -- use mop and risk code split to get the key
				ELSE 
				COALESCE(	NULLIF(CASE WHEN sc.[SolvencyClassGroup] = 'Direct' AND sc.[IsLocalisedRisk] = 1 THEN pc.[RiskLocationKey] END,-1),
							NULLIF(CASE WHEN sc.[SolvencyClassGroup] = 'Direct' AND sc.[IsLocalisedRisk] = 1 THEN pc.[AssuredLocationKey] END,-1),
							NULLIF(CASE WHEN sc.[SolvencyClassGroup] = 'RI' THEN pc.[AssuredLocationKey] END,-1),
							br.LocationKey
						 )
				END		  
						 [SolvencyLocationKey],
				COALESCE(	NULLIF(CASE WHEN rcnt.[SolvencyRegionKey] < 1 THEN -1 ELSE pc.[RiskLocationKey] END,-1),
							NULLIF(CASE WHEN acnt.[SolvencyRegionKey] < 1 THEN -1 ELSE pc.[AssuredLocationKey] END,-1),
							br.LocationKey
						 ) 	[SCRLocationKey],
				ISNULL([risksplits].[RiskCodeKey],-1) AS [RiskCodeKey],
				src.[InternalCessionPercent],

				src.[GrossWrittenPremiumOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [GrossWrittenPremiumOrig],
				src.[BrokerageOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [BrokerageOrig],
				src.[CommissionOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [CommissionOrig],
				src.[TaxOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [TaxOrig],
				src.[MiscellaneousExpensesOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [MiscellaneousExpensesOrig],
				src.[AcquisitionCostOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [AcquisitionCostOrig],
				src.[NetWrittenPremiumOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [NetWrittenPremiumOrig],
				src.[ReinstatementPremiumOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ReinstatementPremiumOrig],
				src.[GrossWrittenPremiumUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [GrossWrittenPremiumUSD],
				src.[BrokerageUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [BrokerageUSD],
				src.[CommissionUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [CommissionUSD],
				src.[TaxUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [TaxUSD],
				src.[MiscellaneousExpensesUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [MiscellaneousExpensesUSD],
				src.[AcquisitionCostUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [AcquisitionCostUSD],
				src.[NetWrittenPremiumUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [NetWrittenPremiumUSD],
				src.[ReinstatementPremiumUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ReinstatementPremiumUSD],
				src.[ExternalCedeGrossWrittenPremiumUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeGrossWrittenPremiumUSD],
				(ISNULL(src.[GrossWrittenPremiumUSD],0)+ISNULL(src.[ExternalCedeGrossWrittenPremiumUSD],0)) * -src.[InternalCessionPercent] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [InternalCedeGrossWrittenPremiumUSD],
				src.[ExternalCedeBrokerageUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeBrokerageUSD],
				src.[ExternalCedeCommissionUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeCommissionUSD],
				src.[ExternalCedeTaxUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeTaxUSD],
				src.[ExternalCedeMiscellaneousExpensesUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeMiscellaneousExpensesUSD],
				src.[ExternalCedeAcquisitionCostUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeAcquisitionCostUSD],
				(ISNULL(src.[AcquisitionCostUSD],0)+ISNULL(src.[ExternalCedeAcquisitionCostUSD],0)) * -src.[InternalCessionPercent] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [InternalCedeAcquisitionCostUSD],
				src.[ExternalCedeReinstatementPremiumUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeReinstatementPremiumUSD],
				(ISNULL(src.[ReinstatementPremiumUSD],0)+ISNULL(src.[ExternalCedeReinstatementPremiumUSD],0)) * -src.[InternalCessionPercent] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [InternalCedeReinstatementPremiumUSD],
				src.[CedingCommissionUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [CedingCommissionUSD],
				src.[CedingCommissionUSD] * -src.[InternalCessionPercent] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [InternalCedeCedingCommissionUSD],
				src.[GrossWrittenPremiumUSD] * src.[InternalCessionPercent] * src.[CommissionICP] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ICPCedingCommissionIncomeUSD],
				src.[LossAdjustmentExpensesOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [LossAdjustmentExpensesOrig],
				src.[LossAdjustmentExpensesUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [LossAdjustmentExpensesUSD],
				src.[CededLossAdjustmentExpensesOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [CededLossAdjustmentExpensesOrig],
				src.[CededLossAdjustmentExpensesUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [CededLossAdjustmentExpensesUSD],
				src.[TPAFeesUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [TPAFeesUSD],
				src.[TPAFeesOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [TPAFeesOrig],
				src.[InternalCedeTPAFeesUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [InternalCedeTPAFeesUSD],
				src.[InternalCedeTPAFeesOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [InternalCedeTPAFeesOrig]
		FROM	[tmpdb].[UnderwritingSource] src
		JOIN	[amlg].[dimPolicyContract] pc ON pc.[src_Code] = src.[PolicyContract_src_Code] AND pc.IsCurrent = 1
		JOIN	[amlg].[dimLocation] rloc ON rloc.[LocationKey] = pc.[RiskLocationKey]
		JOIN	[amlg].[dimCountry] rcnt ON rloc.[CountryKey] = rcnt.[CountryKey]
		JOIN	[amlg].[dimLocation] aloc ON aloc.[LocationKey] = pc.[AssuredLocationKey]
		JOIN	[amlg].[dimCountry] acnt ON aloc.[CountryKey] = acnt.[CountryKey]
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[HashValue] = src.[LedgerCode_HashValue]
		JOIN	[amlg].[dimOrganisation] org ON pc.[OrganisationKey] = org.[OrganisationKey]
		JOIN	[amlg].[dimBranch] br ON br.[BranchKey] = org.[IssuingBranchKey]
		LEFT JOIN [amlg].[dimCurrency] cur ON  cur.[src_Code] = src.[OriginalCurrency_src_Code] AND cur.IsCurrent = 1
		LEFT JOIN [amlg].[dimDate] accdt ON  accdt.[src_Code] = src.[AccountingDate_src_Code]
		LEFT JOIN [amlg].[dimDate] edwdt ON  edwdt.[src_Code] = src.[EdwDate_src_Code]
		LEFT JOIN [amlg].[dimDate] sdddt ON  sdddt.[src_Code] = src.[SettlementDueDate_src_Code]
		LEFT JOIN [amlg].[dimParticipant] part ON  part.[src_Code] = src.[Participant_src_Code] AND part.IsCurrent = 1
		LEFT JOIN [EDW_PREPROD].[dbo].[solvency_II_regulatory_lookup] s2 ON s2.[solvency_II_regulatory_key] = src.[solvency_II_regulatory_key]
		LEFT JOIN [EIOPA].[amlg].[dimSolvencyClass] sc ON s2.[EIOPA_(AWAC_Europe_-_Solvency_II_Lines_of_business)] COLLATE DATABASE_DEFAULT = sc.[SolvencyClass] AND sc.[IsCurrent] = 1
		LEFT JOIN [amlg].[brdgeRiskSplit] risksplits on pc.PolicyContractKey = risksplits.PolicyContractKey
		
		UPDATE STATISTICS [tmpdb].[Underwriting]
/*
		Generate movement data
		*/
		IF @bitMaintainHistory = 1 
		BEGIN
			INSERT INTO [tmpdb].[Underwriting] WITH (TABLOCK)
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
				[ReinstatementPremiumOrig],
				[GrossWrittenPremiumUSD],
				[BrokerageUSD],
				[CommissionUSD],
				[TaxUSD],
				[MiscellaneousExpensesUSD],
				[AcquisitionCostUSD],
				[NetWrittenPremiumUSD],
				[ReinstatementPremiumUSD],
				[ExternalCedeGrossWrittenPremiumUSD],
				[InternalCedeGrossWrittenPremiumUSD],
				[ExternalCedeBrokerageUSD],
				[ExternalCedeCommissionUSD],
				[ExternalCedeTaxUSD],
				[ExternalCedeMiscellaneousExpensesUSD],
				[ExternalCedeAcquisitionCostUSD],
				[InternalCedeAcquisitionCostUSD],
				[ExternalCedeReinstatementPremiumUSD],
				[InternalCedeReinstatementPremiumUSD],
				[CedingCommissionUSD],
				[InternalCedeCedingCommissionUSD],
				[ICPCedingCommissionIncomeUSD],
				[LossAdjustmentExpensesOrig],
				[LossAdjustmentExpensesUSD],
				[CededLossAdjustmentExpensesOrig],
				[CededLossAdjustmentExpensesUSD],
				[TPAFeesUSD],
				[TPAFeesOrig],
				[InternalCedeTPAFeesUSD],
				[InternalCedeTPAFeesOrig]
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
				uw.[RiskCodeKey],
				uw.[InternalCessionPercent],
				SUM([GrossWrittenPremiumOrig]) *-1,
				SUM([BrokerageOrig]) *-1,
				SUM([CommissionOrig]) *-1,
				SUM([TaxOrig]) *-1,
				SUM([MiscellaneousExpensesOrig]) *-1,
				SUM([AcquisitionCostOrig]) *-1,
				SUM([NetWrittenPremiumOrig]) *-1,
				SUM([ReinstatementPremiumOrig]) *-1,
				SUM([GrossWrittenPremiumUSD]) *-1,
				SUM([BrokerageUSD]) *-1,
				SUM([CommissionUSD]) *-1,
				SUM([TaxUSD]) *-1,
				SUM([MiscellaneousExpensesUSD]) *-1,
				SUM([AcquisitionCostUSD]) *-1,
				SUM([NetWrittenPremiumUSD]) *-1,
				SUM([ReinstatementPremiumUSD]) *-1,
				SUM([ExternalCedeGrossWrittenPremiumUSD]) *-1,
				SUM([InternalCedeGrossWrittenPremiumUSD]) *-1,
				SUM([ExternalCedeBrokerageUSD]) *-1,
				SUM([ExternalCedeCommissionUSD]) *-1,
				SUM([ExternalCedeTaxUSD]) *-1,
				SUM([ExternalCedeMiscellaneousExpensesUSD]) *-1,
				SUM([ExternalCedeAcquisitionCostUSD]) *-1,
				SUM([InternalCedeAcquisitionCostUSD]) *-1,
				SUM([ExternalCedeReinstatementPremiumUSD]) *-1,
				SUM([InternalCedeReinstatementPremiumUSD]) *-1,
				SUM([CedingCommissionUSD]) *-1,
				SUM([InternalCedeCedingCommissionUSD]) *-1,
				SUM([ICPCedingCommissionIncomeUSD]) *-1,
				SUM([LossAdjustmentExpensesOrig]) *-1,
				SUM([LossAdjustmentExpensesUSD]) *-1,
				SUM([CededLossAdjustmentExpensesOrig])*-1,
				SUM([CededLossAdjustmentExpensesUSD])*-1,
				SUM([TPAFeesUSD])*-1,
				SUM([TPAFeesOrig])*-1,
				SUM([InternalCedeTPAFeesUSD])*-1,
				SUM([InternalCedeTPAFeesOrig])*-1
			FROM	[amlg].[fctUnderwriting] uw
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = uw.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			WHERE	[AccountingDateKey] BETWEEN @PeriodStartDateKey AND @PeriodEndDateKey
			AND		[DataSourceKey] = @DataSourceKey
			GROUP BY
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
				uw.[RiskCodeKey],
				uw.[InternalCessionPercent]
		END
		ELSE
		BEGIN
			DELETE	uw
			FROM	[amlg].[fctUnderwriting] uw
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = uw.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			WHERE	[AccountingDateKey] BETWEEN @PeriodStartDateKey AND @PeriodEndDateKey
			AND		[DataSourceKey] = @DataSourceKey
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
			[ReinstatementPremiumOrig],
			[GrossWrittenPremiumUSD],
			[BrokerageUSD],
			[CommissionUSD],
			[TaxUSD],
			[MiscellaneousExpensesUSD],
			[AcquisitionCostUSD],
			[NetWrittenPremiumUSD],
			[ReinstatementPremiumUSD],
			[ExternalCedeGrossWrittenPremiumUSD],
			[InternalCedeGrossWrittenPremiumUSD],
			[ExternalCedeBrokerageUSD],
			[ExternalCedeCommissionUSD],
			[ExternalCedeTaxUSD],
			[ExternalCedeMiscellaneousExpensesUSD],
			[ExternalCedeAcquisitionCostUSD],
			[InternalCedeAcquisitionCostUSD],
			[ExternalCedeReinstatementPremiumUSD],
			[InternalCedeReinstatementPremiumUSD],
			[CedingCommissionUSD],
			[InternalCedeCedingCommissionUSD],
			[ICPCedingCommissionIncomeUSD],
			[LossAdjustmentExpensesOrig],
			[LossAdjustmentExpensesUSD],
			[CededLossAdjustmentExpensesOrig],
			[CededLossAdjustmentExpensesUSD],
			[TPAFeesUSD],
			[TPAFeesOrig],
			[InternalCedeTPAFeesUSD],
			[InternalCedeTPAFeesOrig]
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
			SUM([AcquisitionCostOrig]) [AcquisitionCostOrig],
			SUM([NetWrittenPremiumOrig]) [NetWrittenPremiumOrig],
			SUM([ReinstatementPremiumOrig]) [ReinstatementPremiumOrig],
			SUM([GrossWrittenPremiumUSD]) [GrossWrittenPremiumUSD],
			SUM([BrokerageUSD]) [BrokerageUSD],
			SUM([CommissionUSD]) [CommissionUSD],
			SUM([TaxUSD]) [TaxUSD],
			SUM([MiscellaneousExpensesUSD]) [MiscellaneousExpensesUSD],
			SUM([AcquisitionCostUSD]) [AcquisitionCostUSD],
			SUM([NetWrittenPremiumUSD]) [NetWrittenPremiumUSD],
			SUM([ReinstatementPremiumUSD]) [ReinstatementPremiumUSD],
			SUM([ExternalCedeGrossWrittenPremiumUSD]) [ExternalCedeGrossWrittenPremiumUSD],
			SUM([InternalCedeGrossWrittenPremiumUSD]) [InternalCedeGrossWrittenPremiumUSD],
			SUM([ExternalCedeBrokerageUSD]) [ExternalCedeBrokerageUSD],
			SUM([ExternalCedeCommissionUSD]) [ExternalCedeCommissionUSD],
			SUM([ExternalCedeTaxUSD]) [ExternalCedeTaxUSD],
			SUM([ExternalCedeMiscellaneousExpensesUSD]) [ExternalCedeMiscellaneousExpensesUSD],
			SUM([ExternalCedeAcquisitionCostUSD]) [ExternalCedeAcquisitionCostUSD],
			SUM([InternalCedeAcquisitionCostUSD]) [InternalCedeAcquisitionCostUSD],
			SUM([ExternalCedeReinstatementPremiumUSD]) [ExternalCedeReinstatementPremiumUSD],
			SUM([InternalCedeReinstatementPremiumUSD]) [InternalCedeReinstatementPremiumUSD],
			SUM([CedingCommissionUSD]) [CedingCommissionUSD],
			SUM([InternalCedeCedingCommissionUSD]) [InternalCedeCedingCommissionUSD],
			SUM([ICPCedingCommissionIncomeUSD]) [ICPCedingCommissionIncomeUSD],
			SUM([LossAdjustmentExpensesOrig]) [LossAdjustmentExpensesOrig],
			SUM([LossAdjustmentExpensesUSD]) [LossAdjustmentExpensesUSD],
			SUM([CededLossAdjustmentExpensesOrig]) [CededLossAdjustmentExpensesOrig],
			SUM([CededLossAdjustmentExpensesUSD]) [CededLossAdjustmentExpensesUSD],
			SUM([TPAFeesUSD]) [TPAFeesUSD],
			SUM([TPAFeesOrig]) [TPAFeesOrig],
			SUM([InternalCedeTPAFeesUSD]) [InternalCedeTPAFeesUSD],
			SUM([InternalCedeTPAFeesOrig]) [InternalCedeTPAFeesOrig]
		FROM [tmpdb].[Underwriting]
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
			OR SUM([BrokerageOrig]) != 0
			OR SUM([CommissionOrig]) != 0
			OR SUM([TaxOrig]) != 0
			OR SUM([MiscellaneousExpensesOrig]) != 0
			OR SUM([AcquisitionCostOrig]) != 0
			OR SUM([NetWrittenPremiumOrig]) != 0
			OR SUM([ReinstatementPremiumOrig]) != 0
			OR SUM([GrossWrittenPremiumUSD]) != 0
			OR SUM([BrokerageUSD]) != 0
			OR SUM([CommissionUSD]) != 0
			OR SUM([TaxUSD]) != 0
			OR SUM([MiscellaneousExpensesUSD]) != 0
			OR SUM([AcquisitionCostUSD]) != 0
			OR SUM([NetWrittenPremiumUSD]) != 0
			OR SUM([ReinstatementPremiumUSD]) != 0
			OR SUM([ExternalCedeGrossWrittenPremiumUSD]) != 0
			OR SUM([InternalCedeGrossWrittenPremiumUSD]) != 0
			OR SUM([ExternalCedeBrokerageUSD]) != 0
			OR SUM([ExternalCedeCommissionUSD]) != 0
			OR SUM([ExternalCedeTaxUSD]) != 0
			OR SUM([ExternalCedeMiscellaneousExpensesUSD]) != 0
			OR SUM([ExternalCedeAcquisitionCostUSD]) != 0
			OR SUM([InternalCedeAcquisitionCostUSD]) != 0
			OR SUM([ExternalCedeReinstatementPremiumUSD]) != 0
			OR SUM([InternalCedeReinstatementPremiumUSD]) != 0
			OR SUM([CedingCommissionUSD]) != 0
			OR SUM([InternalCedeCedingCommissionUSD]) != 0
			OR SUM([ICPCedingCommissionIncomeUSD]) != 0
			OR SUM([LossAdjustmentExpensesOrig]) != 0
			OR SUM([LossAdjustmentExpensesUSD]) != 0
			OR SUM([CededLossAdjustmentExpensesOrig]) != 0
			OR SUM([CededLossAdjustmentExpensesUSD]) != 0
			OR SUM([TPAFeesUSD]) != 0
			OR SUM([TPAFeesOrig]) != 0
			
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		UPDATE STATISTICS [amlg].[fctUnderwriting]
		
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

