Create View VW_TDS_EP_LedgerEarnings_Monthly
as
SELECT     
PolicyMasterNumber + PolicyMasterSequence + SectionSequence + SectionDetailSequence AS SectionDetailCode, 
PolicyNumber,
GrossRIFlag AS GrossRIFlag, 
AccountingPeriod AS AccountingPeriod, 
OriginalCurrencyCode AS OriginalCurrencyCode, 
CAST(CAST(YEAR(AccountingDate) AS char(4))+ '-' + CAST(MONTH(AccountingDate) AS char(2)) + '-01' AS datetime) AS AccountingDate, 
MAX(CancellationExpiryDate) AS CancellationExpiryDate, 
SUM(EarnedPremUSD) AS EarnedPremUSD, 
SUM(EarnedPremOrig) AS EarnedPremOrig
FROM         STG_TDS_EP_LedgerEarnings
GROUP BY PolicyMasterNumber + PolicyMasterSequence + SectionSequence + SectionDetailSequence,PolicyNumber,GrossRIFlag, AccountingPeriod, OriginalCurrencyCode, 
                      CAST(CAST(YEAR(AccountingDate) AS char(4)) + '-' + CAST(MONTH(AccountingDate) AS char(2)) + '-01' AS datetime)



