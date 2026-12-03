 

CREATE VIEW  [dbo].[V_RS_TIRS_UNDERWRITING]
AS
with ISOCurrency
AS (
    SELECT ISOCurrencyCode,
        CurrencyName
    FROM (
        SELECT ISOCurrencyCode = etr.TIRS_CURRENCY_CODE,
            CurrencyName = etr.CURRENCY_NAME,
            MostRecent = ROW_NUMBER() OVER (
                PARTITION BY etr.TIRS_CURRENCY_CODE ORDER BY etr.K1PERIOD_OF_TIME DESC
            )
        FROM EDW_PREPROD.dbo.EDW_TIRS_ROE etr
        WHERE TIRS_CURRENCY_CODE LIKE '[A-Z]%'
    ) x
    WHERE x.MostRecent = 1
)
SELECT [TREATY_NBR] = CAST(CASE WHEN dac.PLCY_SRC = 'OPENBOX' THEN 'OB' WHEN dac.PLCY_SRC = 'TIRS' OR (ISNUMERIC(dac.CONTRACT_NBR) = 1 AND LEN(dac.CONTRACT_NBR) = 9) THEN LEFT(dac.CONTRACT_NBR, 5) END AS VARCHAR(5)),
    [UNDERWRITING_YEAR] = CAST(CASE WHEN dac.PLCY_SRC = 'OPENBOX' then da.L10 else dac.UNDERWRITING_YEAR end AS VARCHAR(4)),
    [CONTRACT_NBR] = CAST(dac.Contract_NBR AS VARCHAR(20)),
    [TIRS_ORIG_CURR_CD] = CAST(CASE WHEN dac.PLCY_SRC = 'OPENBOX' THEN odac.ISOCurrencyCode ELSE odac.TIRS_CURR_CD END AS VARCHAR(10)),
    [TIRS_ORIG_CURR_NAME] = CAST(CASE WHEN dac.PLCY_SRC = 'OPENBOX' THEN obc.CurrencyName ELSE odac.TIRS_CURR_NAME END AS VARCHAR(255)),
    [lob_name] = CAST(CASE WHEN dac.PLCY_SRC = 'OPENBOX' THEN 'N/A'  ELSE dalob.LineOfBusinessName END AS VARCHAR(255)),
    [reg_date] = CAST(dap.AccountingPeriodDate AS DATETIME),
    [aslob] = CAST(da.ASLOB AS VARCHAR(20)),
    [CLMS_PROCSS_CLM_DEPT] = CAST(da.CLMS_PROCSS_CLM_DEPT AS VARCHAR(5)),
    [TIRS_UW_ASSM_CEDED_NAME] = CAST(ISNULL(uw.TIRS_UW_ASSM_CEDED_NAME, 'N/A') AS VARCHAR(10)),
    [SUMMABLE_WRTN_PREM_ALL_DOC_TYPES] = CAST(uw.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES] AS MONEY),
    [SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD] = CAST(uw.[SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD] AS MONEY),
    [SUMMABLE_WRTN_PREM_No_Claims_Rebate] = CAST(uw.[SUMMABLE_WRTN_PREM_No_Claims_Rebate] AS MONEY),
    [SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD] = CAST(uw.[SUMMABLE_WRTN_PREM_No_Claims_Rebate_USD] AS MONEY),
    [SUMMABLE_WRTN_PREM_Reinstatement_Premium] = CAST(uw.[SUMMABLE_WRTN_PREM_Reinstatement_Premium] AS MONEY),
    [SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD] = CAST(uw.[SUMMABLE_WRTN_PREM_Reinstatement_Premium_USD] AS MONEY),
    [SUMMABLE_UEPR] = CAST(uw.[SUMMABLE_UEPR] AS MONEY),
    [SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES] = CAST(uw.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES] AS MONEY),
    [SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD] = CAST(uw.[SUMMABLE_CEDED_WRTN_PREM_ALL_DOC_TYPES_USD] AS MONEY),
    [SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate] = CAST(uw.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate] AS MONEY),
    [SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD] = CAST(uw.[SUMMABLE_CEDED_WRTN_PREM_No_Claims_Rebate_USD] AS MONEY),
    [SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium] = CAST(uw.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium] AS MONEY),
    [SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD] = CAST(uw.[SUMMABLE_CEDED_WRTN_PREM_Reinstatement_Premium_USD] AS MONEY),
    [SUMMABLE_CEDED_UEPR] = CAST(uw.[SUMMABLE_CEDED_UEPR] AS MONEY),
    [Blended_Rate] = CONVERT(DECIMAL(18, 12), NULL),
    [SUMMABLE_UEPR_USD] = CAST(uw.[SUMMABLE_UEPR_USD] AS MONEY),
    [SUMMABLE_CEDED_UEPR_USD] = CAST(uw.[SUMMABLE_CEDED_UEPR_USD] AS MONEY),
    [Source] = CAST(dac.PLCY_SRC AS VARCHAR(20)),
    [MATCH_SOURCE_FLAG] = CONVERT(BIT, 1),
    [SUMMABLE_DAC_USD] = CAST(uw.[SUMMABLE_DAC_USD] AS MONEY),
    [SUMMABLE_CEDED_DAC_USD] = CAST(uw.[SUMMABLE_CEDED_DAC_USD] AS MONEY),
    [AdjustmentType] = CAST(COALESCE(NULLIF(dat.AdjustmentType, 'Uncoded'), 'N/A') AS VARCHAR(250)),
    [FINANCIAL_LOB] = CAST(da.FINANCIAL_LOB AS VARCHAR(10)),
    [T8_CODE] = CAST(da.T8_CODE AS VARCHAR(20)),
    [T9_CODE] = CAST(da.T9_CODE AS CHAR(1)),
    [SUMMABLE_Brokerage] = CAST(uw.[SUMMABLE_Brokerage] AS MONEY),
    [SUMMABLE_Brokerage_USD] = CAST(uw.[SUMMABLE_Brokerage_USD] AS MONEY),
    [SUMMABLE_Commission] = CAST(uw.[SUMMABLE_Commission] AS MONEY),
    [SUMMABLE_Commission_USD] = CAST(uw.[SUMMABLE_Commission_USD] AS MONEY),
    [SUMMABLE_tax_nonrefund] = CAST(uw.[SUMMABLE_tax_nonrefund] AS MONEY),
    [SUMMABLE_tax_nonrefund_USD] = CAST(uw.[SUMMABLE_tax_nonrefund_USD] AS MONEY),
    [SUMMABLE_tax_on_prem] = CAST(uw.[SUMMABLE_tax_on_prem] AS MONEY),
    [SUMMABLE_tax_on_prem_USD] = CAST(uw.[SUMMABLE_tax_on_prem_USD] AS MONEY),
    [SUMMABLE_Tax_refund] = CAST(uw.[SUMMABLE_Tax_refund] AS MONEY),
    [SUMMABLE_Tax_refund_USD] = CAST(uw.[SUMMABLE_Tax_refund_USD] AS MONEY),
    [SUMMABLE_CEDED_Brokerage] = CAST(uw.[SUMMABLE_CEDED_Brokerage] AS MONEY),
    [SUMMABLE_CEDED_Brokerage_USD] = CAST(uw.[SUMMABLE_CEDED_Brokerage_USD] AS MONEY),
    [SUMMABLE_CEDED_Commission] = CAST(uw.[SUMMABLE_CEDED_Commission] AS MONEY),
    [SUMMABLE_CEDED_Commission_USD] = CAST(uw.[SUMMABLE_CEDED_Commission_USD] AS MONEY),
    [SUMMABLE_CEDED_tax_nonrefund] = CAST(uw.[SUMMABLE_CEDED_tax_nonrefund] AS MONEY),
    [SUMMABLE_CEDED_tax_nonrefund_USD] = CAST(uw.[SUMMABLE_CEDED_tax_nonrefund_USD] AS MONEY),
    [SUMMABLE_CEDED_tax_on_prem] = CAST(uw.[SUMMABLE_CEDED_tax_on_prem] AS MONEY),
    [SUMMABLE_CEDED_tax_on_prem_USD] = CAST(uw.[SUMMABLE_CEDED_tax_on_prem_USD] AS MONEY),
    [SUMMABLE_CEDED_Tax_refund] = CAST(uw.[SUMMABLE_CEDED_Tax_refund] AS MONEY),
    [SUMMABLE_CEDED_Tax_refund_USD] = CAST(uw.[SUMMABLE_CEDED_Tax_refund_USD] AS MONEY),
    [ID] = CAST(uw.[ID] AS INT),
    [Unmatched_Fields] = CONVERT(VARCHAR(MAX), ''),
    [solvency_II_regulatory_key] = CAST(dalob.solvency_II_regulatory_key AS INT),
    [SUMMABLE_DAC] = CAST(uw.[SUMMABLE_DAC] AS MONEY),
    [SUMMABLE_CEDED_DAC] = CAST(uw.[SUMMABLE_CEDED_DAC] AS MONEY),
    [SUMMABLE_Profit_Commission_Paid] = CAST(uw.[SUMMABLE_Profit_Commission_Paid] AS MONEY),
    [SUMMABLE_Profit_Commission_Paid_USD] = CAST(uw.[SUMMABLE_Profit_Commission_Paid_USD] AS MONEY),
    [SUMMABLE_CEDED_Profit_Commission_Paid] = CAST(uw.[SUMMABLE_CEDED_Profit_Commission_Paid] AS MONEY),
    [SUMMABLE_CEDED_Profit_Commission_Paid_USD] = CAST(uw.[SUMMABLE_CEDED_Profit_Commission_Paid_USD] AS MONEY),
    [SUMMABLE_Sliding_Scale_Commission] = CAST(uw.[SUMMABLE_Sliding_Scale_Commission] AS MONEY),
    [SUMMABLE_Sliding_Scale_Commission_USD] = CAST(uw.[SUMMABLE_Sliding_Scale_Commission_USD] AS MONEY),
    [SUMMABLE_CEDED_Sliding_Scale_Commission] = CAST(uw.[SUMMABLE_CEDED_Sliding_Scale_Commission] AS MONEY),
    [SUMMABLE_CEDED_Sliding_Scale_Commission_USD] = CAST(uw.[SUMMABLE_CEDED_Sliding_Scale_Commission_USD] AS MONEY),
    [SUMMABLE_Overrider_Commission] = CAST(uw.[SUMMABLE_Overrider_Commission] AS MONEY),
    [SUMMABLE_Overrider_Commission_USD] = CAST(uw.[SUMMABLE_Overrider_Commission_USD] AS MONEY),
    [SUMMABLE_CEDED_Overrider_Commission] = CAST(uw.[SUMMABLE_CEDED_Overrider_Commission] AS MONEY),
    [SUMMABLE_CEDED_Overrider_Commission_USD] = CAST(uw.[SUMMABLE_CEDED_Overrider_Commission_USD] AS MONEY),
    [SUMMABLE_Provisional_Commission] = CAST(uw.[SUMMABLE_Provisional_Commission] AS MONEY),
    [SUMMABLE_Provisional_Commission_USD] = CAST(uw.[SUMMABLE_Provisional_Commission_USD] AS MONEY),
    [SUMMABLE_CEDED_Provisional_Commission] = CAST(uw.[SUMMABLE_CEDED_Provisional_Commission] AS MONEY),
    [SUMMABLE_CEDED_Provisional_Commission_USD] = CAST(uw.[SUMMABLE_CEDED_Provisional_Commission_USD] AS MONEY),
    [SUMMABLE_Deferred_Commission] = CAST(uw.[SUMMABLE_Deferred_Commission] AS MONEY),
    [SUMMABLE_Deferred_Commission_USD] = CAST(uw.[SUMMABLE_Deferred_Commission_USD] AS MONEY),
    [SUMMABLE_CEDED_Deferred_Commission] = CAST(uw.[SUMMABLE_CEDED_Deferred_Commission] AS MONEY),
    [SUMMABLE_CEDED_Deferred_Commission_USD] = CAST(uw.[SUMMABLE_CEDED_Deferred_Commission_USD] AS MONEY),
    [SUMMABLE_int_funds_gross] = CAST(uw.[SUMMABLE_int_funds_gross] AS MONEY),
    [SUMMABLE_int_funds_gross_USD] = CAST(uw.[SUMMABLE_int_funds_gross_USD] AS MONEY),
    [SUMMABLE_CEDED_int_funds_gross] = CAST(uw.[SUMMABLE_CEDED_int_funds_gross] AS MONEY),
    [SUMMABLE_CEDED_int_funds_gross_USD] = CAST(uw.[SUMMABLE_CEDED_int_funds_gross_USD] AS MONEY),
    [SUMMABLE_int_funds_wth] = CAST(uw.[SUMMABLE_int_funds_wth] AS MONEY),
    [SUMMABLE_int_funds_wth_USD] = CAST(uw.[SUMMABLE_int_funds_wth_USD] AS MONEY),
    [SUMMABLE_CEDED_int_funds_wth] = CAST(uw.[SUMMABLE_CEDED_int_funds_wth] AS MONEY),
    [SUMMABLE_CEDED_int_funds_wth_USD] = CAST(uw.[SUMMABLE_CEDED_int_funds_wth_USD] AS MONEY),
    [SUMMABLE_fire_prevent_fund] = CAST(uw.[SUMMABLE_fire_prevent_fund] AS MONEY),
    [SUMMABLE_fire_prevent_fund_USD] = CAST(uw.[SUMMABLE_fire_prevent_fund_USD] AS MONEY),
    [SUMMABLE_CEDED_fire_prevent_fund] = CAST(uw.[SUMMABLE_CEDED_fire_prevent_fund] AS MONEY),
    [SUMMABLE_CEDED_fire_prevent_fund_USD] = CAST(uw.[SUMMABLE_CEDED_fire_prevent_fund_USD] AS MONEY),
    [SUMMABLE_xch_diff] = CAST(uw.[SUMMABLE_xch_diff] AS MONEY),
    [SUMMABLE_xch_diff_USD] = CAST(uw.[SUMMABLE_xch_diff_USD] AS MONEY),
    [SUMMABLE_CEDED_xch_diff] = CAST(uw.[SUMMABLE_CEDED_xch_diff] AS MONEY),
    [SUMMABLE_CEDED_xch_diff_USD] = CAST(uw.[SUMMABLE_CEDED_xch_diff_USD] AS MONEY),
    [InsurerCode] = CAST(da.InsurerCode AS VARCHAR(10)),
    [CEDED_CONTRACT_NBR] = CAST(NULLIF(cdac.CONTRACT_NBR, 'N/A') AS VARCHAR(25)),
    [T7_CODE] = CAST(COALESCE(da.T7_CODE, '') AS VARCHAR(20)),
    [MBU] = CAST(da.MBU AS CHAR(3)),
    [L01] = CAST(da.L01 AS CHAR(3)),
    [L02] = CAST(da.L02 AS CHAR(3)),
    [L03] = CAST(da.L03 AS VARCHAR(7)),
    [L04] = CAST('' AS VARCHAR(9)),
    [L05] = CAST(NULL AS VARCHAR(8)),
    [L06] = CAST(da.L06 AS CHAR(4)),
    [L07] = CAST(da.L07 AS VARCHAR(15)),
    [L08] = CAST(NULL AS VARCHAR(15)),
    [L09] = CAST(NULL AS VARCHAR(15)),
    [L10] = CAST(COALESCE(da.L10, '') AS VARCHAR(10)),
    [GD1] = CAST(da.GD1 AS VARCHAR(10)),
    [RPTCURR1] = CAST(odaerr1.ExchangeRate AS DECIMAL(38,15)),
    [RPTCURR1_CD] = CAST(COALESCE(da.RPTCURR1_CD, '') AS CHAR(3)),
    [RPTCURR2] = CAST(odaerr2.ExchangeRate AS DECIMAL(38,15)),
    [RPTCURR2_CD] = CAST(COALESCE(da.RPTCURR2_CD, '') AS CHAR(3)),
    [RPT_OFC_NM] = CAST(da.RPT_OFF_NAME AS VARCHAR(100)),
    [ICP_CEDED_FLG] = CAST(da.ICP_CEDED_FLG AS CHAR(1)),
    [actuariallob] = CAST(da.ActuarialLob AS VARCHAR(100)),
    [SUMMABLE_NO_CLM_RBT] = CAST(uw.[SUMMABLE_NO_CLM_RBT] AS MONEY),
    [SUMMABLE_NO_CLM_RBT_USD] = CAST(uw.[SUMMABLE_NO_CLM_RBT_USD] AS MONEY),
    [SUMMABLE_CEDED_NO_CLM_RBT] = CAST(uw.[SUMMABLE_CEDED_NO_CLM_RBT] AS MONEY),
    [SUMMABLE_CEDED_NO_CLM_RBT_USD] = CAST(uw.[SUMMABLE_CEDED_NO_CLM_RBT_USD] AS MONEY),
    [topside_reg_date] = CAST(CASE WHEN dac.PLCY_SRC = 'TIRS' AND uw.Actual_DimAccountingPeriodID != uw.Intended_DimAccountingPeriodID THEN idap.AccountingPeriodDate END AS DATETIME),
    [SUMMABLE_UEPR_RPT_CURR1] = CAST(uw.[SUMMABLE_UEPR_RPT_CURR1] AS MONEY),
    [SUMMABLE_UEPR_RPT_CURR2] = CAST(uw.[SUMMABLE_UEPR_RPT_CURR2] AS MONEY),
    [SUMMABLE_DAC_RPT_CURR1] = CAST(uw.[SUMMABLE_DAC_RPT_CURR1] AS MONEY),
    [SUMMABLE_DAC_RPT_CURR2] = CAST(uw.[SUMMABLE_DAC_RPT_CURR2] AS MONEY),
    [SUMMABLE_funds_withheld_premium] = CAST(uw.[SUMMABLE_funds_withheld_premium] AS MONEY),
    [SUMMABLE_funds_withheld_premium_USD] = CAST(uw.[SUMMABLE_funds_withheld_premium_USD] AS MONEY),
    [SUMMABLE_funds_released_premium] = CAST(uw.[SUMMABLE_funds_released_premium] AS MONEY),
    [SUMMABLE_funds_released_premium_USD] = CAST(uw.[SUMMABLE_funds_released_premium_USD] AS MONEY),
    --[SUMMABLE_funds_released_losses] = CAST(uw.[SUMMABLE_FUNDS_RELEASED_LOSSES] AS MONEY),
    --[SUMMABLE_funds_released_losses_USD] = CAST(uw.[SUMMABLE_FUNDS_RELEASED_LOSSES_USD] AS MONEY),
    [SUMMABLE_funds_withheld_losses] = CAST(uw.[SUMMABLE_funds_withheld_losses] AS MONEY),
    [SUMMABLE_funds_withheld_losses_USD] = CAST(uw.[SUMMABLE_funds_withheld_losses_USD] AS MONEY),
    [SUMMABLE_deferred_withheld] = CAST(uw.[SUMMABLE_deferred_withheld] AS MONEY),
    [SUMMABLE_deferred_withheld_USD] = CAST(uw.[SUMMABLE_deferred_withheld_USD] AS MONEY),
    [SUMMABLE_deferred_released] = CAST(uw.[SUMMABLE_deferred_released] AS MONEY),
    [SUMMABLE_deferred_released_USD] = CAST(uw.[SUMMABLE_deferred_released_USD] AS MONEY),
    [SUMMABLE_CEDED_funds_withheld_premium] = CAST(uw.[SUMMABLE_CEDED_funds_withheld_premium] AS MONEY),
    [SUMMABLE_CEDED_funds_withheld_premium_USD] = CAST(uw.[SUMMABLE_CEDED_funds_withheld_premium_USD] AS MONEY),
    [SUMMABLE_CEDED_funds_released_premium] = CAST(uw.[SUMMABLE_CEDED_funds_released_premium] AS MONEY),
    [SUMMABLE_CEDED_funds_released_premium_USD] = CAST(uw.[SUMMABLE_CEDED_funds_released_premium_USD] AS MONEY),
    [SUMMABLE_CEDED_funds_withheld_losses] = CAST(uw.[SUMMABLE_CEDED_funds_withheld_losses] AS MONEY),
    [SUMMABLE_CEDED_funds_withheld_losses_USD] = CAST(uw.[SUMMABLE_CEDED_funds_withheld_losses_USD] AS MONEY),
    [SUMMABLE_CEDED_deferred_withheld] = CAST(uw.[SUMMABLE_CEDED_deferred_withheld] AS MONEY),
    [SUMMABLE_CEDED_deferred_withheld_USD] = CAST(uw.[SUMMABLE_CEDED_deferred_withheld_USD] AS MONEY),
    [SUMMABLE_CEDED_deferred_released] = CAST(uw.[SUMMABLE_CEDED_deferred_released] AS MONEY),
    [SUMMABLE_CEDED_deferred_released_USD] = CAST(uw.[SUMMABLE_CEDED_deferred_released_USD] AS MONEY)
FROM EDW_PREPROD.assumed.FactUnderwriting_aggrigation AS uw with (nolock)
INNER JOIN EDW_PREPROD.[assumed].DimContract dac
    ON dac.DimContractID = uw.DimContractID
INNER JOIN EDW_PREPROD.[assumed].DimContract cdac
    ON cdac.DimContractID = uw.Ceded_DimContractID
INNER JOIN EDW_PREPROD.[assumed].DimCurrency odac
    ON odac.DimCurrencyID = uw.Orig_DimCurrencyID
INNER JOIN EDW_PREPROD.[assumed].DimLineOfBusiness dalob
    ON dalob.DimLineOfBusinessID = uw.DimLineOfBusinessID
LEFT JOIN ISOCurrency obc
    ON obc.ISOCurrencyCode = odac.ISOCurrencyCode
INNER JOIN EDW_PREPROD.[assumed].DimAccounting da
    ON da.DimAccountingID = uw.DimAccountingID
INNER JOIN EDW_PREPROD.[assumed].DimAccountingPeriod dap
    ON dap.DimAccountingPeriodID = uw.Actual_DimAccountingPeriodID
INNER JOIN EDW_PREPROD.assumed.DimAccountingPeriod idap
    ON idap.DimAccountingPeriodID = uw.Intended_DimAccountingPeriodID
INNER JOIN EDW_PREPROD.[assumed].DimExchangeRate odaerr1
    ON odaerr1.DimExchangeRateID = uw.OrigRpt1_DimExchangeRateID
INNER JOIN EDW_PREPROD.[assumed].DimExchangeRate odaerr2
    ON odaerr2.DimExchangeRateID = uw.OrigRpt2_DimExchangeRateID
INNER JOIN EDW_PREPROD.[assumed].DimAdjustmentType dat
    ON dat.DimAdjustmentTypeID = uw.DimAdjustmentTypeID

