

 

CREATE VIEW [dbo].[vw_TirsOB_accrual_transactions] AS
WITH Parameters AS (
    -- 📊 Parameters CTE
    SELECT 
        CreatedDateLimit = MAX(fu.CreatedDate),
        AccountingPeriodDateLimit = MAX(dap.AccountingPeriodDate)
    FROM EDW_PREPROD.assumed.FactUnderwriting fu
        INNER JOIN EDW_PREPROD.assumed.DimContract dc ON dc.DimContractID = fu.DimContractID
        INNER JOIN EDW_PREPROD.assumed.DimAccountingPeriod dap ON dap.DimAccountingPeriodID = fu.Actual_DimAccountingPeriodID
    WHERE dap.AccountingPeriodDate = '2026-06-01'  -- 🚀 Change this for Go Live
        AND dc.PLCY_SRC = 'TIRS'
),
MigrationIdentity AS (
    -- 🔄 Migration Identity CTE
    SELECT 
        MigrationCreatedDate = MIN(CreatedDate)
    FROM EDW_PREPROD.assumed.FactUnderwriting fu
),
  MainData  AS (
    -- 📋 Main Data CTE
    SELECT 
        -- **Core Policy Information**
        policy_number = dc.CONTRACT_NBR,
        ceded_policy_number = cdc.CONTRACT_NBR,
        participant_code = dp.Participant_Key,
        original_currency_code = odcur.ISOCurrencyCode,
        
        -- **Accounting Codes**
        L01 = da.L01,
        L02 = da.L02,
        L03 = da.L03,
        L04 = '',
        revenue_code = dm.RevenueCode,
        
        -- **Transaction Details**
        transaction_amount_orig = fu.Amount,
        claim_section_code = '',
        due_date = ddd.Date,
        txn_reference = dd.doc_key,
        measure_code = dm.MeasureCode,
        
        -- **Date Information**
        accounting_from_date = dfd.Date,
        accounting_to_date = dtd.Date,
        
        -- **Business Information**
        line_of_business = dlob.LineOfBusinessName,
        invoice_number = dd.their_reference,
        payment_authorized_date = dd.AuthorisedDate,
        authorizer_name = dd.Authoriser,
        txn_reference2 = bcbdb.BRKR_COMPANY_CD,
        
        -- **EDW Model Tracking**
        EDWModelID = fu.FactUnderwritingID,
        ReversalOfEDWModelID = fu.ReversalOfFactUnderwritingID,
        CreatedInEDWModel = fu.CreatedDate,
        MigratedFromOldEDWModel = CASE 
            WHEN mi.MigrationCreatedDate IS NOT NULL THEN 'Yes' 
            ELSE 'No' 
        END,
        TransactionState = CASE 
            WHEN rfu.FactUnderwritingID IS NOT NULL THEN 'Reversed'
            WHEN fu.ReversalOfFactUnderwritingID IS NOT NULL THEN 'Reversal'
            ELSE 'Current'
        END,
        
        -- **Transaction Information**
        TransactionType = dtt.TransactionType,
        
        -- **Additional Fields**
        fu.SourceSystemKey,
        CONTRACT_NBR = dc.CONTRACT_NBR,
        CEDED_CONTRACT_NBR = cdc.CONTRACT_NBR,
        TIRSreg_date = idap.AccountingPeriodDate,
        GLAccountingPeriod = dap.AccountingPeriodDate,
        
        -- **Dimension Attributes**
        da.ActuarialLob,
        da.RPT_OFF_NAME,
        da.InsurerCode,
        da.FINANCIAL_LOB,
        da.T7_CODE,
        da.T8_CODE,
        da.T9_CODE,
        da.CLMS_PROCSS_CLM_DEPT,
        da.ICP_CEDED_FLG,
        da.MBU,
        da.L06,
        da.L07,
        da.L10,
        da.GD1,
        da.ASLOB,
        
        dtt.TransactionTypeCode,
        TransactionCategory = dtt.Category,
        dat.AdjustmentType,
        
        -- **Currency Information**
        OriginalCurrency = odcur.ISOCurrencyCode,
        ReportingCurrency1 = da.RPTCURR1_CD,
        ReportingCurrency1ExchangeRate = der1.ExchangeRate,
        ReportingCurrency2 = da.RPTCURR2_CD,
        ReportingCurrency2ExchangeRate = der2.ExchangeRate,
        
        -- **Participant & Document Details**
        dp.Participant,
        DueDate = ddd.Date,
        FromDate = dfd.Date,
        ToDate = dtd.Date,
        DocumentNo = dd.doc_key,
        dd.invoice_no,
        dd.brkr_ref,
        dd.their_reference,
        dd.Authoriser,
        dd.AuthorisedDate,
        BillingCompany = db.BILL_COMPANY_NAME,
        
        -- **Measure & Amount Information**
        dm.MeasureCode,
        dm.Business,
        dm.CurrencyType,
        dm.RevenueCode,
        fu.Amount,
        fu.AmountUSD

    FROM Parameters prm
        INNER JOIN EDW_PREPROD.assumed.FactUnderwriting fu ON fu.CreatedDate <= prm.CreatedDateLimit
        LEFT JOIN EDW_PREPROD.assumed.FactUnderwriting rfu ON rfu.ReversalOfFactUnderwritingID = fu.FactUnderwritingID 
            AND rfu.CreatedDate <= prm.CreatedDateLimit
        LEFT JOIN MigrationIdentity mi ON mi.MigrationCreatedDate = fu.CreatedDate
        
        -- **Contract Joins**
        INNER JOIN EDW_PREPROD.assumed.DimContract dc ON dc.DimContractID = fu.DimContractID
        INNER JOIN EDW_PREPROD.assumed.DimContract cdc ON cdc.DimContractID = fu.Ceded_DimContractID
        
        -- **Dimension Joins**
        INNER JOIN EDW_PREPROD.assumed.DimLineOfBusiness dlob ON dlob.DimLineOfBusinessID = fu.DimLineOfBusinessID
        INNER JOIN EDW_PREPROD.assumed.DimMeasure dm ON dm.DimMeasureID = fu.DimMeasureID
        INNER JOIN EDW_PREPROD.assumed.DimAccountingPeriod dap ON dap.DimAccountingPeriodID = fu.Actual_DimAccountingPeriodID
        INNER JOIN EDW_PREPROD.assumed.DimAccountingPeriod idap ON idap.DimAccountingPeriodID = fu.Intended_DimAccountingPeriodID
        INNER JOIN EDW_PREPROD.assumed.DimAccounting da ON da.DimAccountingID = fu.DimAccountingID
        INNER JOIN EDW_PREPROD.assumed.DimTransactionType dtt ON dtt.DimTransactionTypeID = fu.DimTransactionTypeID
        INNER JOIN EDW_PREPROD.assumed.DimAdjustmentType dat ON dat.DimAdjustmentTypeID = fu.DimAdjustmentTypeID
        
        -- **Currency & Exchange Rate Joins**
        INNER JOIN EDW_PREPROD.assumed.DimCurrency odcur ON odcur.DimCurrencyID = fu.Orig_DimCurrencyID
        INNER JOIN EDW_PREPROD.assumed.DimExchangeRate der1 ON der1.DimExchangeRateID = fu.OrigRpt1_DimExchangeRateID
        INNER JOIN EDW_PREPROD.assumed.DimExchangeRate der2 ON der2.DimExchangeRateID = fu.OrigRpt2_DimExchangeRateID
        
        -- **Participant & Date Joins**
        INNER JOIN EDW_PREPROD.assumed.DimParticipant dp ON dp.DimParticipantID = fu.DimParticipantID
        INNER JOIN EDW_PREPROD.assumed.DimDate dfd ON dfd.DimDateID = fu.DimFromDateID
        INNER JOIN EDW_PREPROD.assumed.DimDate dtd ON dtd.DimDateID = fu.DimToDateID
        INNER JOIN EDW_PREPROD.assumed.DimDate ddd ON ddd.DimDateID = fu.DimDueDateID
        
        -- **Document & Billing Joins**
        INNER JOIN  EDW_PREPROD.assumed.DimDocument dd ON dd.DimDocumentID = fu.DimDocumentID
        INNER JOIN EDW_PREPROD.assumed.DimBilling db ON db.DimBillingID = fu.DimBillingID
        
        -- **Broker Bridge Join**
        LEFT JOIN (
            EDW_PREPROD.assumed.BridgeContractBroker bcb
            INNER JOIN EDW_PREPROD.assumed.DimContract bcbdc ON bcbdc.DimContractID = bcb.DimContractID
            INNER JOIN EDW_PREPROD.assumed.DimParticipant bcbdp ON bcbdp.DimParticipantID = bcb.DimParticipantID
            INNER JOIN EDW_PREPROD.assumed.DimBroker bcbdb ON bcbdb.DimBrokerID = bcb.DimBrokerID
        ) ON bcb.EndDate = '9999-12-31'
            AND bcbdc.CONTRACT_NBR = cdc.CONTRACT_NBR
            AND bcbdp.Participant_Key = dp.Participant_Key

    WHERE dc.PLCY_SRC = 'TIRS' 
        AND dtt.TransactionType = 'Accrual'
        AND cdc.ASSUMED_CEDED_FLG = 'C'
)
-- 📊 Final Select for View
SELECT 
    policy_number,
    ceded_policy_number,
    participant_code,
    original_currency_code,
    L01,
    L02,
    L03,
    L04,
    revenue_code,
    transaction_amount_orig,
    claim_section_code,
    due_date,
    txn_reference,
    measure_code,
    accounting_from_date,
    accounting_to_date,
    line_of_business,
    invoice_number,
    payment_authorized_date,
    authorizer_name,
    txn_reference2,
    -- Additional fields available in view
    EDWModelID,
    TransactionState,
    TransactionType,
    OriginalCurrency,
    Amount,
    AmountUSD
FROM MainData
WHERE TransactionState = 'Current' 
    AND TransactionType = 'Accrual';

