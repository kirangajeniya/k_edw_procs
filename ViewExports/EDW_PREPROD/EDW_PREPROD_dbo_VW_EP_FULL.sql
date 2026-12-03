create view VW_EP_FULL as (
SELECT     
earn.PolicyNumber AS [Policy Number], 
earn.GrossRIFlag AS [Gross RI Code], 
ATT_GROSS_RI.BE_NAME AS [Gross RI], 
earn.AccountingPeriod AS AccountingPeriod, 
earn.AccountingDate AS [Accounting Period Date], 
earn.CancellationExpiryDate AS CancellationExpiryDate, earn.OriginalCurrencyCode AS OriginalCurrencyCode, 
earn.BranchNameCode AS BranchNameCode, 
earn.BranchName AS Branch, 
convert(decimal(20,2),SUM(earn.EarnedPremUSD) + SUM(earn.EarnedPremAdjUSD)) AS [Earned Premium (USD)], 
convert(decimal(20,2),SUM(earn.EarnedPremOrig) + SUM(earn.EarnedPremAdjOrig)) AS [Earned Premium (Original)], 
convert(decimal(20,2),SUM(earn.EarnedCededPremUSD) + SUM(earn.EarnedCededPremAdjUSD)) AS [Earned Ceded Premium (USD)], 
convert(decimal(20,2),SUM(earn.EarnedCededPremOrig) + SUM(earn.EarnedCededPremAdjOrig)) AS [Earned Ceded Premium (Original)], pol.INCEPT__1 AS [Inception Date], 
pol.PLCY_STAT_NAME AS [Policy Status], 
pol.ASSRD_NAME AS [Assured Name], 
pol.ASSRD_CTRY AS [Assured Country], 
pol.ASSRD_REG AS [Assured Region], 
pol.ASSRD_ST AS [Assured State], 
pol.UW_NAME AS [Underwriter Name], 
pol.EXP__1 AS [Expiry Date], 
pol.PLCY_PROD_GRP_NAME AS [Product Group Name], 
pol.PLCY_PROD_DEPT_NAME AS [Product Department Name], 
pol.PLCY_PROD_SECT_NAME AS [Section Name], 
sd.OCC_LIMIT AS [Occurrence Limit (USD)], 
sd.OCC_PART_OF AS [Occurrence Part Of (USD)], 
sd.OCC_ATTACH AS [Occurrence Attachment (USD)], 
SUM(RS.PREMIUMUSD) AS [Premium (USD)], 
SUM(RS.CEDEDPREMIUMUSD) AS [Ceded Premium (USD)], 
SUM(RS.NETPREMIUMUSD) AS [Net Premium (USD)], 
SUM(RS.CEDEDNETPREMIUMUSD) AS [Ceded Net Premium (USD)], 
pol.PLCY_PUC_NAME AS PUC, 
pol.PLCY_PUC_CD AS [PUC Code], 
SUM(RS.CEDING_COMMISSION_USD) AS [Ceding Commission (USD)], 
SUM(RS.BROKERAGEUSD) AS [Brokerage (USD)], 
SUM(RS.CEDED_BROKERAGE_USD) AS [Ceded Brokerage (USD)], 
SUM(RS.COMMISSIONUSD) AS [Commission (USD)], 
SUM(RS.CEDED_COMMISSION_USD) AS [Ceded Commission (USD)], 
SUM(RS.ACQUISITION_COST_USD) AS [Acquisition Cost (USD)], 
SUM(RS.CEDED_ACQUISITION_COST_US) AS [Ceded Acquisition Cost (USD)], 
pol.PLCY_COV_TYPE_CD AS [Policy Coverage Type Code], 
pol.PLCY_COV_TYPE_NAME AS [Policy Coverage Type], 
pol.ASSR_RPII_FLG AS [Assured RPII Flag], 
pol.REASSURED_RPII_FLAG AS [Reassured RPII Flag], 
pol.BRKR_RPII_FLG AS [Broker RPII Flag], 
pol.BRKR_CD AS [Broker Code]
FROM         MAP_POLICY pol INNER JOIN
                      WHSUSR.RS_DIRECT_UNDERWRITING RS ON pol.BE_ID = RS.DIRECT_MSTR_PLCY_OID INNER JOIN
                      ATT_GROSS_RI ON RS.GROSS_RI_OID = ATT_GROSS_RI.BE_ID INNER JOIN
                      ATT_TXN_BRCH ON RS.TXN_BRCH_OID = ATT_TXN_BRCH.BE_ID INNER JOIN
                      MAP_TIME ON RS.ACCOUNTING_PERIOD_MONTH__ = MAP_TIME.BE_ID INNER JOIN
                      EDW_Staging.dbo.TBL_TDS_EP_LedgerEarnings_Monthly earn ON MAP_TIME.YEAR_CODE + '/' + REPLICATE('0', 
                      2 - LEN(MAP_TIME.MONTH_OF_YEAR_CODE)) 
                      + MAP_TIME.MONTH_OF_YEAR_CODE COLLATE SQL_Latin1_General_CP1_CI_AS = earn.AccountingPeriod AND 
                      pol.PLCY_NBR COLLATE SQL_Latin1_General_CP1_CI_AS = earn.PolicyNumber AND 
                      ATT_GROSS_RI.GROSS_RI_CD COLLATE SQL_Latin1_General_CP1_CI_AS = earn.GrossRIFlag AND 
                      ATT_TXN_BRCH.BE_NAME COLLATE SQL_Latin1_General_CP1_CI_AS = earn.BranchName INNER JOIN
                      ATT_PLCY_SECT_DET sd ON pol.PLCY_SECT_DET = sd.BE_ID
WHERE     (pol.START_DATE <= GETDATE()) AND (pol.END_DATE > GETDATE()) AND (sd.START_DATE <= GETDATE()) AND (sd.END_DATE > GETDATE())
GROUP BY earn.AccountingPeriod, earn.PolicyNumber, earn.GrossRIFlag, earn.OriginalCurrencyCode, earn.BranchNameCode, earn.BranchName, 
                      earn.AccountingDate, earn.CancellationExpiryDate, pol.INCEPT__1, pol.PLCY_STAT_NAME, pol.ASSRD_NAME, pol.ASSRD_CTRY, pol.ASSRD_REG, 
                      pol.ASSRD_ST, pol.UW_NAME, pol.EXP__1, pol.PLCY_PROD_GRP_NAME, pol.PLCY_PROD_DEPT_NAME, pol.PLCY_PROD_SECT_NAME, 
                      sd.OCC_LIMIT, sd.OCC_PART_OF, sd.OCC_ATTACH, pol.PLCY_PUC_NAME, pol.PLCY_PUC_CD, pol.PLCY_COV_TYPE_CD, pol.ASSR_RPII_FLG, 
                      pol.REASSURED_RPII_FLAG, pol.BRKR_RPII_FLG, pol.BRKR_CD, ATT_GROSS_RI.BE_NAME, pol.PLCY_COV_TYPE_NAME
)


