

CREATE  VIEW  [dbo].[vw_SUNGL_Premium_Tax_DAC_V6]  
AS  
/**********************************************************************************  
**     Name: dbo.vw_SUNGL_Premium_Tax_DAC  
**     Desc:   This Calculates the Premium Tax DAC from Earnings               
**                 
**                        
**                                
**  
**     Date:         Author:              Description:  
**     ----------    ------------         -------------------------------------  
**     03/29/2010   CJ                    Initial Version  
**     03/24/2011   VB                    Updated the Join to DM_DataStandard.SunGL.ASLOBMap aslobmap to map to EdwASLOBCode  
**     07/06/2011   VB                    Removed [Policy Number] from the View as it is not being used.  
**     07/13/2011   VB                    Added Other Amount Column using "earn.[Earned Premium (Original)]"  
**     07/14/2011   VB                    Updated the table vw_SUNGL_Premium_Tax_DAC to new table in Accounting Database.  
**     07/20/2011   VB                    Changed from Drop/Create View to Alter View.  
**     04/17/2012   TP                    Change view to use the earnings from the dragon_gross_earnings_detail table,  
**                                        only calculate dac on direct business or GAIC insurer, and change join to tax rate table  
**                                        to get the rate at the time when the premium tax was calculated to get the proper dac amount.  
**     05/18/2012   VB                    Changed US Business Type to use BUSINESSTYPECODE from V_EDW_TRANSACTIONS_FULL_WITH_CDC and Line of Business to use TXN_PROD_DEPT_CD  
**     08/29/2012   TP                    Change view to use AW_EDW.legacy.darwin_earned_premiums table instead of dragon_gross_earnings as that table was eliminated  
**     10/02/2012   VB                    Changed the Mapping to BranchMap table to use EDWBranchCode as Mapping Column instead of BranchCD. This is to take care of DNA/LONDON issue.  
**     05/09/2013   VB                    Added AWW Logic  
**     09/24/2013   VB                    Due to Performance issue, moved AWW logic to SSIS pacakge and added Policy Number to below View  
**    11/25/2013    DZ                    Excluding Canada Data  
**    05/12/2014    DZ                    Changed the Join Condition to use Accounting Period rather than ADJ Accouting Period  
**     03/09/2015   DP                    Changed the Line_of_Business column for Canada Energy Split  
**     09/15/2015   PM                    Updated to include the L Codes, MBu & Reporting Currs
**     10/8/2018    TP                    Update view for Vault
**     11/21/2024   SG					          Updated logic to get ASLOB wise taxrates.
**********************************************************************************/   

SELECT  
                       SUBSTRING(earn.AdjAccountPeriod, 1, 4) + '0' + SUBSTRING(earn.AdjAccountPeriod, 6, 2) COLLATE SQL_Latin1_General_CP1_CI_AS AS Accounting_Period,  
                       CONVERT(VARCHAR(10), UPPER(earn.TRANSACTION_INSURER_CODE)) COLLATE SQL_Latin1_General_CP1_CI_AS AS SourceLegalEntity,   
                      legal.LegalEntityCode AS LegalEntity, 'DRAGON' AS PolicySource, CAST(earn.FINPRODGROUP AS VARCHAR(25)) COLLATE SQL_Latin1_General_CP1_CI_AS  
                       AS FinProdGroupCd, UPPER(earn.OriginalCurrencyCode) COLLATE SQL_Latin1_General_CP1_CI_AS AS OriginalCurrencyCode,   
                      CONVERT(VARCHAR(15), UPPER(EARN.RISK_LOC_ST_CD)) COLLATE SQL_Latin1_General_CP1_CI_AS AS PolicyState,   
                      UPPER(busmap.BusinessTypeCode) AS BusinessType, UPPER(lobmap.LineOfBusinessCode) AS Line_Of_Business, CONVERT(VARCHAR(10),   
                      earn.Branch) COLLATE SQL_Latin1_General_CP1_CI_AS AS EarnBranchCode, UPPER(branchmap.BranchCode) AS BranchCD,   
                      UPPER(riskmap.EdwRiskTypeCode) AS AssumedDirect, UPPER(aslobmap.ASLOBCode) AS ASLOB, CONVERT(varchar(4), YEAR(GETDATE()))   
                      + RIGHT('00' + CONVERT(varchar(2), MONTH(GETDATE())), 2) + RIGHT('00' + CONVERT(varchar(2), DAY(GETDATE())), 2) AS TransactionDate,   
                      CONVERT(VARCHAR(15), EARN.RISK_LOC_ST_CD) COLLATE SQL_Latin1_General_CP1_CI_AS AS StateCode, earn.TaxRate,   
                      SUM(CAST(earn.GWPUSD AS decimal(15, 2))) AS Premium, SUM(CAST(earn.ITDEarnedPremUSD AS decimal(15, 2))) AS EarnedPremium,   
                      SUM(CAST(earn.GWPUSD AS decimal(15, 2)) - CAST(earn.ITDEarnedPremUSD AS decimal(15, 2))) AS UnearnedPremium,   
                      SUM(CAST(earn.DACPremTaxUSD AS decimal(15, 2))) * - 1 AS Amount, SUM(CAST(earn.DACPremTaxOrig AS decimal(15, 2))) * - 1 AS OtherAmount,POLICY_NUMBER  ,
                                              MBU,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,GD1,RPTCURR1,RPTCURR2

               
FROM      (SELECT     a.DARWIN_TRX_ID, a.RISK_LOC_ST_CD, a.TRANSACTION_INSURER_CODE, a.AdjAccountPeriod, a.FINPRODGROUP, a.Branch,   
                                              a.OriginalCurrencyCode, a.BusinessType, a.Line_Of_Business, a.AssumedDirect, a.ASLOB,  ISNULL( sctr.TaxRate,  sctr1.TaxRate) AS TaxRate , sum(a.GWPUSD) AS GWPUSD,   
                                              sum(a.ITDEarnedPremUSD) AS ITDEarnedPremUSD, round(sum(a.GWPUSD - a.ITDEarnedPremUSD) * ISNULL( sctr.TaxRate,  sctr1.TaxRate), 2) AS DACPremTaxUSD,   
                                              round(sum(a.GWPOrig - a.ITDEarnedPremOrig) * ISNULL( sctr.TaxRate,  sctr1.TaxRate), 2) AS DACPremTaxOrig,POLICY_NUMBER  ,
                                              MBU,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,GD1,RPTCURR1,RPTCURR2
                                                 
                       FROM                  (SELECT     TDS.DARWIN_TRX_ID, TDS.COVERAGE, ASSRD.TRANSACTION_ASSURED_NAME AS policy_account,   
                                                                      MAP_POLICY.PLCY_NBR AS POLICY_NUMBER, MAP_POLICY.RISK_LOC_ST_CD,   
                                                                      TRX_INSURER.TRANSACTION_INSURER_CODE, MAP_POLICY.PROD_CD AS Product,   
                                                                      Convert(Varchar(4),Year(TDS.accounting_period_date )) + '/' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(TDS.accounting_period_date )),2)) AS AdjAccountPeriod, 
                                                                      TDS.EARNINGS_START_DATE AS TrxEff,   
                                                                      TDS.EARNINGS_END_DATE AS PolExp, TDS.FINPRODGROUP, MAP_TRX_BRCH.TXN_BRCH_CD AS Branch,   
                                                                      CONVERT(VARCHAR(10), MAP_ORIG_CURRENCY.ORIG_CURR_CD) AS OriginalCurrencyCode,   
                                                                      CASE WHEN TDS.BUSINESSTYPECODE = 'B' THEN 'Brokerage' WHEN TDS.BUSINESSTYPECODE = 'S' THEN 'Specialty' ELSE NULL END AS BusinessType,  
                   Convert(Varchar(30),RTRIM(UPPER(CASE WHEN TDS.TXN_PROD_DEPT_CD = 'P1' THEN LOB.TRANSACTION_LINE_OF_BUSIN ELSE TDS.TXN_PROD_DEPT_CD END))) as  Line_Of_Business   
                                                                      --TDS.TXN_PROD_DEPT_CD AS Line_Of_Business/*,MAP_POLICY.PLCY_PROD_DEPT_CD as Line_Of_Business*/ ,   
                                                                      ,MAP_POLICY.ASSMD_DIRECT_NAME AS AssumedDirect, CONVERT(VARCHAR(10), TRANSACTION_ASLOB_NAME) AS ASLOB,   
                                                                      TDS.PREMIUMUSD AS GWPUSD, TDS.PREMIUM AS GWPOrig, isnull  
                                                                          ((SELECT     sum(earned_prem_usd)  
                                                                              FROM         AW_EDW.dbo.dragon_gross_earnings_detail ep  
                                                                              WHERE     ep.darwin_trx_id = TDS.DARWIN_TRX_ID AND ep.coverage_code = TDS.COVERAGE COLLATE database_default  ),  --and ep.accounting_period <= '2016/01' ),   
                                                                      0) AS ITDEarnedPremUSD, isnull  
                                                                          ((SELECT     sum(earned_prem_orig)  
                                                                              FROM         AW_EDW.dbo.dragon_gross_earnings_detail ep  
                                                                              WHERE     ep.darwin_trx_id = TDS.DARWIN_TRX_ID AND ep.coverage_code = TDS.COVERAGE COLLATE database_default ),  -- and ep.accounting_period <= '2016/01' ),   
                                                                      0) AS ITDEarnedPremOrig  
                                                                          ,
                                              MBU,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,GD1,RPTCURR1,RPTCURR2, MAP_TRANSACTION_ASLOB_EDW.TRANSACTION_ASLOB_CODE
                                               FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING TDS   
                   INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY ON TDS.DIRECT_MSTR_PLCY_OID = MAP_POLICY.BE_ID   
             INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED_EDW ASSRD ON TDS.TRANSACTION_ASSURED_OID = ASSRD.BE_ID AND ASSRD.END_DATE = '12/31/9999'   
             INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW MAP_TRANSACTION_ASLOB_EDW ON TDS.TRANSACTION_ASLOB_OID = MAP_TRANSACTION_ASLOB_EDW.BE_ID AND MAP_TRANSACTION_ASLOB_EDW.END_DATE = '12/31/9999'   
             INNER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON TDS.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID AND MAP_TRX_BRCH.END_DATE = '12/31/9999'   
             INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIG_CURRENCY ON TDS.ORIG_ORIG_CURR_OID = MAP_ORIG_CURRENCY.BE_ID AND MAP_ORIG_CURRENCY.END_DATE = '12/31/9999'   
             INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TRX_INSURER ON TDS.TRANSACTION_INSURER_OID = TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE = '12/31/9999'   
             LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW LOB on LOB.BE_ID = TDS.TRANSACTION_LOB_OID  
                                               WHERE  TDS.source_key = 3 and 
                                                           Convert(Varchar(4),Year(TDS.accounting_period_date )) + '/' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(TDS.accounting_period_date )),2)) --= '2014011'
                                                           
                                                                 <=  
                                                                          (SELECT   max(accounting_period)  --top 1 '2016/01'   --
                                                                            FROM AW_EDW.legacy.darwin_earned_premiums  
                                                                            where ri_policy_section_detail_code = 'Not classified at this level')  COLLATE database_default   
                                                      AND CONVERT(varchar(4), year(TDS.EARNINGS_END_DATE)) + '/' + CASE WHEN month(TDS.EARNINGS_END_DATE) < 10 THEN '0' ELSE '' END + CONVERT(varchar(2), month(TDS.EARNINGS_END_DATE))   
                                                                 >  
                                                                          (SELECT  max(accounting_period)  -- top 1 '2016/01' 
                                                                            FROM AW_EDW.legacy.darwin_earned_premiums  
                                                                            where ri_policy_section_detail_code = 'Not classified at this level') AND TDS.PREMIUMUSD <> 0   
                                                      AND (TRX_INSURER.TRANSACTION_INSURER_CODE = 'GAIC' OR (TRX_INSURER.TRANSACTION_INSURER_CODE <> 'GAIC' AND MAP_POLICY.ASSMD_DIRECT_NAME = 'Direct'))  
                                                      And MAP_POLICY.RISK_LOC_CTRY_NAME <>'CANADA' /* Excluding Canada Data, added by david */  
                                                
                                              )   
                                              a LEFT OUTER JOIN  
            Accounting.admin.StateCarrierTaxRate sctr   
              ON /* Get State Tax Rate*/ sctr.statecode = a.RISK_LOC_ST_CD COLLATE database_default   
             AND sctr.EDWLegalEntityCode = a.TRANSACTION_INSURER_CODE COLLATE database_default 
			 AND sctr.ASLOB = a.TRANSACTION_ASLOB_CODE COLLATE database_default 
             AND sctr.EntryDate =  
                  (SELECT     max(z.EntryDate)  
                   FROM          Accounting.admin.StateCarrierTaxRate z  
                   WHERE      z.statecode = a.RISK_LOC_ST_CD COLLATE database_default   
				   AND       z.ASLOB = a.TRANSACTION_ASLOB_CODE COLLATE database_default
                   AND     z.EDWLegalEntityCode = a.TRANSACTION_INSURER_CODE COLLATE database_default   
                   AND CONVERT(varchar(4),year(z.EntryDate)) + '/' + CASE WHEN month(z.EntryDate) < 10 THEN '0' ELSE '' END + CONVERT(varchar(2),month(z.EntryDate)) <= a.AdjAccountPeriod  
                   )  

            LEFT OUTER JOIN  
            Accounting.admin.StateCarrierTaxRate sctr1   
              ON /* Get State Tax Rate*/ sctr1.statecode = a.RISK_LOC_ST_CD COLLATE database_default   
             AND sctr1.EDWLegalEntityCode = a.TRANSACTION_INSURER_CODE COLLATE database_default 
			 AND sctr1.ASLOB = 'ALL' COLLATE database_default 
             AND sctr1.EntryDate =  
                  (SELECT     max(z.EntryDate)  
                   FROM          Accounting.admin.StateCarrierTaxRate z  
                   WHERE      z.statecode = a.RISK_LOC_ST_CD COLLATE database_default   
				   AND       z.ASLOB = 'ALL' COLLATE database_default
                   AND     z.EDWLegalEntityCode = a.TRANSACTION_INSURER_CODE COLLATE database_default   
                   AND CONVERT(varchar(4),year(z.EntryDate)) + '/' + CASE WHEN month(z.EntryDate) < 10 THEN '0' ELSE '' END + CONVERT(varchar(2),month(z.EntryDate)) <= a.AdjAccountPeriod  
                   )  
           WHERE    ISNULL(ISNULL(sctr.TaxRate, sctr1.TaxRate),0) <> 0
           GROUP BY a.DARWIN_TRX_ID, a.policy_account, a.POLICY_NUMBER, a.RISK_LOC_ST_CD, a.TRANSACTION_INSURER_CODE, a. Product,   
                                              a.FINPRODGROUP, a.Branch, a.BusinessType, a.Line_Of_Business, a.AssumedDirect, a.ASLOB, a.OriginalCurrencyCode, a.TrxEff,   
                                              a.AdjAccountPeriod, a.PolExp, ISNULL(sctr.TaxRate, sctr1.TaxRate)   ,
                                              MBU,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,GD1,RPTCURR1,RPTCURR2, TRANSACTION_ASLOB_CODE
                           ) AS earn   
                           LEFT OUTER JOIN  
        DM_DataStandard.SunGL.ASLOBMap AS aslobmap   
         ON earn.ASLOB COLLATE database_default = aslobmap.EdwASLOBCode   
         AND aslobmap.Active = 1   
         LEFT OUTER JOIN  
        DM_DataStandard.SunGL.LineOfBusinessMap AS lobmap   
         ON earn.Line_Of_Business COLLATE database_default = lobmap.EdwLineOfBusinessCode COLLATE database_default   
         AND lobmap.Active = 1   
         LEFT OUTER JOIN DM_DataStandard.SunGL.BusinessTypeMap AS busmap   
         ON earn.BusinessType COLLATE database_default = busmap.EdwBusinessTypeCode COLLATE database_default   
         AND busmap.Active = 1   
         LEFT OUTER JOIN DM_DataStandard.SunGL.BranchMap AS branchmap   
         ON earn.Branch COLLATE database_default = branchmap.EdwBranchCode   
         AND busmap.EdwBusinessTypeCode = branchmap.EdwBusinessType AND branchmap.Active = 1   
         LEFT OUTER JOIN DM_DataStandard.SunGL.RiskTypeMap AS riskmap   
         ON earn.AssumedDirect COLLATE database_default = riskmap.EdwRiskTypeCode   
         AND riskmap.Active = 1   
         LEFT OUTER JOIN DM_DataStandard.SunGL.LegalEntityMap AS legal   
         ON earn.TRANSACTION_INSURER_CODE COLLATE database_default = legal.EdwLegalEntityCode  
GROUP BY earn.AdjAccountPeriod, legal.LegalEntityCode, earn.TRANSACTION_INSURER_CODE, earn.RISK_LOC_ST_CD, branchmap.BranchCode,   
                      earn.Branch, earn.OriginalCurrencyCode, earn.FINPRODGROUP, riskmap.EdwRiskTypeCode, busmap.BusinessTypeCode,   
                      lobmap.LineOfBusinessCode, aslobmap.ASLOBCode, earn.TaxRate,POLICY_NUMBER   ,
                                              MBU,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,GD1,RPTCURR1,RPTCURR2
HAVING      sum(earn.DACPremTaxUSD) <> 0  
  
union all

SELECT  
                       SUBSTRING(earn.AdjAccountPeriod, 1, 4) + '0' + SUBSTRING(earn.AdjAccountPeriod, 6, 2) COLLATE SQL_Latin1_General_CP1_CI_AS AS Accounting_Period,  
                       CONVERT(VARCHAR(10), UPPER(earn.TRANSACTION_INSURER_CODE)) COLLATE SQL_Latin1_General_CP1_CI_AS AS SourceLegalEntity,   
                      legal.LegalEntityCode AS LegalEntity, 'VAULT' AS PolicySource, CAST(earn.FINPRODGROUP AS VARCHAR(25)) COLLATE SQL_Latin1_General_CP1_CI_AS  
                       AS FinProdGroupCd, UPPER(earn.OriginalCurrencyCode) COLLATE SQL_Latin1_General_CP1_CI_AS AS OriginalCurrencyCode,   
                      CONVERT(VARCHAR(15), UPPER(EARN.RISK_LOC_ST_CD)) COLLATE SQL_Latin1_General_CP1_CI_AS AS PolicyState,   
                      UPPER(busmap.BusinessTypeCode) AS BusinessType, UPPER(lobmap.LineOfBusinessCode) AS Line_Of_Business, CONVERT(VARCHAR(10),   
                      earn.Branch) COLLATE SQL_Latin1_General_CP1_CI_AS AS EarnBranchCode, UPPER(branchmap.BranchCode) AS BranchCD,   
                      UPPER(riskmap.EdwRiskTypeCode) AS AssumedDirect, UPPER(aslobmap.ASLOBCode) AS ASLOB, CONVERT(varchar(4), YEAR(GETDATE()))   
                      + RIGHT('00' + CONVERT(varchar(2), MONTH(GETDATE())), 2) + RIGHT('00' + CONVERT(varchar(2), DAY(GETDATE())), 2) AS TransactionDate,   
                      CONVERT(VARCHAR(15), EARN.RISK_LOC_ST_CD) COLLATE SQL_Latin1_General_CP1_CI_AS AS StateCode, earn.TaxRate,   
                      SUM(CAST(earn.GWPUSD AS decimal(15, 2))) AS Premium, SUM(CAST(earn.ITDEarnedPremUSD AS decimal(15, 2))) AS EarnedPremium,   
                      SUM(CAST(earn.GWPUSD AS decimal(15, 2)) - CAST(earn.ITDEarnedPremUSD AS decimal(15, 2))) AS UnearnedPremium,   
                      SUM(CAST(earn.DACPremTaxUSD AS decimal(15, 2))) * - 1 AS Amount, SUM(CAST(earn.DACPremTaxOrig AS decimal(15, 2))) * - 1 AS OtherAmount,POLICY_NUMBER  ,
                                              MBU,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,GD1,RPTCURR1,RPTCURR2
                         
FROM      (SELECT     a.AUDIT_NBR, a.RISK_LOC_ST_CD, a.TRANSACTION_INSURER_CODE, a.AdjAccountPeriod, a.FINPRODGROUP, a.Branch,   
                                              a.OriginalCurrencyCode, a.BusinessType, a.Line_Of_Business, a.AssumedDirect, a.ASLOB, ISNULL( sctr.TaxRate,  sctr1.TaxRate) AS TaxRate, sum(a.GWPUSD) AS GWPUSD,   
                                              sum(a.ITDEarnedPremUSD) AS ITDEarnedPremUSD, round(sum(a.GWPUSD - a.ITDEarnedPremUSD) * ISNULL( sctr.TaxRate,  sctr1.TaxRate), 2) AS DACPremTaxUSD,   
                                              round(sum(a.GWPOrig - a.ITDEarnedPremOrig) * ISNULL( sctr.TaxRate,  sctr1.TaxRate), 2) AS DACPremTaxOrig,POLICY_NUMBER  ,
                                              MBU,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,GD1,RPTCURR1,RPTCURR2
                                                 
                       FROM                  (SELECT     TDS.AUDIT_NBR, ASSRD.TRANSACTION_ASSURED_NAME AS policy_account,   
                                                                      MAP_POLICY.PLCY_NBR AS POLICY_NUMBER, MAP_POLICY.RISK_LOC_ST_CD,   
                                                                      TRX_INSURER.TRANSACTION_INSURER_CODE, MAP_POLICY.PROD_CD AS Product,   
                                                                      Convert(Varchar(4),Year(TDS.accounting_period_date )) + '/' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(TDS.accounting_period_date )),2)) AS AdjAccountPeriod, 
                                                                      TDS.EARNINGS_START_DATE AS TrxEff,   
                                                                      TDS.EARNINGS_END_DATE AS PolExp, TDS.FINPRODGROUP, MAP_TRX_BRCH.TXN_BRCH_CD AS Branch,   
                                                                      CONVERT(VARCHAR(10), MAP_ORIG_CURRENCY.ORIG_CURR_CD) AS OriginalCurrencyCode,   
                                                                      CASE WHEN TDS.BUSINESSTYPECODE = 'B' THEN 'Brokerage' WHEN TDS.BUSINESSTYPECODE = 'S' THEN 'Specialty' ELSE NULL END AS BusinessType,  
                   Convert(Varchar(30),RTRIM(UPPER(CASE WHEN TDS.TXN_PROD_DEPT_CD = 'P1' THEN LOB.TRANSACTION_LINE_OF_BUSIN ELSE TDS.TXN_PROD_DEPT_CD END))) as  Line_Of_Business   
                                                                      --TDS.TXN_PROD_DEPT_CD AS Line_Of_Business/*,MAP_POLICY.PLCY_PROD_DEPT_CD as Line_Of_Business*/ ,   
                                                                      ,MAP_POLICY.ASSMD_DIRECT_NAME AS AssumedDirect, CONVERT(VARCHAR(10), TRANSACTION_ASLOB_NAME) AS ASLOB,   
                                                                      TDS.PREMIUMUSD AS GWPUSD, TDS.PREMIUM AS GWPOrig, isnull  
                                                                          ((SELECT     sum(earned_prem_usd)  
                                                                              FROM         AW_EDW.dbo.vault_gross_earnings_detail ep  
                                                                              WHERE     ep.audit_number = TDS.AUDIT_NBR ),  --and ep.accounting_period <= '2016/01' ),   
                                                                      0) AS ITDEarnedPremUSD, isnull  
                                                                          ((SELECT     sum(earned_prem_orig)  
                                                                              FROM         AW_EDW.dbo.vault_gross_earnings_detail ep  
                                                                              WHERE     ep.audit_number = TDS.AUDIT_NBR ),  -- and ep.accounting_period <= '2016/01' ),   
                                                                      0) AS ITDEarnedPremOrig  
                                                                          ,
                                              MBU,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,GD1,RPTCURR1,RPTCURR2, MAP_TRANSACTION_ASLOB_EDW.TRANSACTION_ASLOB_CODE
                                               FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING TDS   
             INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY ON TDS.DIRECT_MSTR_PLCY_OID = MAP_POLICY.BE_ID   
             INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED_EDW ASSRD ON TDS.TRANSACTION_ASSURED_OID = ASSRD.BE_ID AND ASSRD.END_DATE = '12/31/9999'   
             INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB_EDW MAP_TRANSACTION_ASLOB_EDW ON TDS.TRANSACTION_ASLOB_OID = MAP_TRANSACTION_ASLOB_EDW.BE_ID AND MAP_TRANSACTION_ASLOB_EDW.END_DATE = '12/31/9999'   
             INNER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON TDS.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID AND MAP_TRX_BRCH.END_DATE = '12/31/9999'   
             INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIG_CURRENCY ON TDS.ORIG_ORIG_CURR_OID = MAP_ORIG_CURRENCY.BE_ID AND MAP_ORIG_CURRENCY.END_DATE = '12/31/9999'   
             INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TRX_INSURER ON TDS.TRANSACTION_INSURER_OID = TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE = '12/31/9999'   
             LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW LOB on LOB.BE_ID = TDS.TRANSACTION_LOB_OID  
                                               WHERE  TDS.source_key = 12 and 
                                                           Convert(Varchar(4),Year(TDS.accounting_period_date )) + '/' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(TDS.accounting_period_date )),2)) --= '2014011'
                                                           
                                                                 <=  
                                                                          (SELECT   max(AccountingPeriod)  --top 1 '2016/01'   --
                                                                            FROM AW_EDW.legacy.vault_earned_premiums  
                                                                            where ripolicysectiondetailcode = 'Not classified at this level')  COLLATE database_default   
                                                      AND CONVERT(varchar(4), year(TDS.EARNINGS_END_DATE)) + '/' + CASE WHEN month(TDS.EARNINGS_END_DATE) < 10 THEN '0' ELSE '' END + CONVERT(varchar(2), month(TDS.EARNINGS_END_DATE))   
                                                                 >  
                                                                          (SELECT  max(AccountingPeriod)  -- top 1 '2016/01' 
                                                                            FROM AW_EDW.legacy.vault_earned_premiums  
                                                                            where ripolicysectiondetailcode = 'Not classified at this level') AND TDS.PREMIUMUSD <> 0   
                                                      AND MAP_POLICY.ASSMD_DIRECT_NAME = 'Direct'
                                                      And MAP_POLICY.RISK_LOC_CTRY_NAME <>'CANADA' /* Excluding Canada Data, added by david */  
                                                
                                              )   
                                              a LEFT OUTER JOIN  
            Accounting.admin.StateCarrierTaxRate sctr   
              ON /* Get State Tax Rate*/ sctr.statecode = a.RISK_LOC_ST_CD COLLATE database_default   
             AND sctr.EDWLegalEntityCode = a.TRANSACTION_INSURER_CODE COLLATE database_default 
			 AND sctr.ASLOB = a.TRANSACTION_ASLOB_CODE COLLATE database_default 
             AND sctr.EntryDate =  
                  (SELECT     max(z.EntryDate)  
                   FROM          Accounting.admin.StateCarrierTaxRate z  
                   WHERE      z.statecode = a.RISK_LOC_ST_CD COLLATE database_default   
                   AND     z.EDWLegalEntityCode = a.TRANSACTION_INSURER_CODE COLLATE database_default
				   AND    z.ASLOB = a.TRANSACTION_ASLOB_CODE COLLATE database_default 
                   AND CONVERT(varchar(4),year(z.EntryDate)) + '/' + CASE WHEN month(z.EntryDate) < 10 THEN '0' ELSE '' END + CONVERT(varchar(2),month(z.EntryDate)) <= a.AdjAccountPeriod  
                   )  

           LEFT OUTER JOIN  
            Accounting.admin.StateCarrierTaxRate sctr1   
              ON /* Get State Tax Rate*/ sctr1.statecode = a.RISK_LOC_ST_CD COLLATE database_default   
             AND sctr1.EDWLegalEntityCode = a.TRANSACTION_INSURER_CODE COLLATE database_default   
			 AND sctr1.ASLOB = 'ALL'
             AND sctr1.EntryDate =  
                  (SELECT     max(z.EntryDate)  
                   FROM          Accounting.admin.StateCarrierTaxRate z  
                   WHERE      z.statecode = a.RISK_LOC_ST_CD COLLATE database_default   
                   AND     z.EDWLegalEntityCode = a.TRANSACTION_INSURER_CODE COLLATE database_default 
				   AND     z.ASLOB = 'ALL'
                   AND CONVERT(varchar(4),year(z.EntryDate)) + '/' + CASE WHEN month(z.EntryDate) < 10 THEN '0' ELSE '' END + CONVERT(varchar(2),month(z.EntryDate)) <= a.AdjAccountPeriod  
                   )   	   
		   WHERE     ISNULL(ISNULL(sctr.TaxRate, sctr1.TaxRate),0) <> 0  
           GROUP BY a.AUDIT_NBR, a.policy_account, a.POLICY_NUMBER, a.RISK_LOC_ST_CD, a.TRANSACTION_INSURER_CODE, a. Product,   
                                              a.FINPRODGROUP, a.Branch, a.BusinessType, a.Line_Of_Business, a.AssumedDirect, a.ASLOB, a.OriginalCurrencyCode, a.TrxEff,   
                                              a.AdjAccountPeriod, a.PolExp, ISNULL( sctr.TaxRate,  sctr1.TaxRate) ,
                                              MBU,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,GD1,RPTCURR1,RPTCURR2, TRANSACTION_ASLOB_CODE
                           ) AS earn   
                           LEFT OUTER JOIN  
        DM_DataStandard.SunGL.ASLOBMap AS aslobmap   
         ON earn.ASLOB COLLATE database_default = aslobmap.EdwASLOBCode   
         AND aslobmap.Active = 1   
         LEFT OUTER JOIN  
        DM_DataStandard.SunGL.LineOfBusinessMap AS lobmap   
         ON earn.Line_Of_Business COLLATE database_default = lobmap.EdwLineOfBusinessCode COLLATE database_default   
         AND lobmap.Active = 1   
         LEFT OUTER JOIN DM_DataStandard.SunGL.BusinessTypeMap AS busmap   
         ON earn.BusinessType COLLATE database_default = busmap.EdwBusinessTypeCode COLLATE database_default   
         AND busmap.Active = 1   
         LEFT OUTER JOIN DM_DataStandard.SunGL.BranchMap AS branchmap   
         ON earn.Branch COLLATE database_default = branchmap.EdwBranchCode   
         AND busmap.EdwBusinessTypeCode = branchmap.EdwBusinessType AND branchmap.Active = 1   
         LEFT OUTER JOIN DM_DataStandard.SunGL.RiskTypeMap AS riskmap   
         ON earn.AssumedDirect COLLATE database_default = riskmap.EdwRiskTypeCode   
         AND riskmap.Active = 1   
         LEFT OUTER JOIN DM_DataStandard.SunGL.LegalEntityMap AS legal   
         ON earn.TRANSACTION_INSURER_CODE COLLATE database_default = legal.EdwLegalEntityCode  
GROUP BY earn.AdjAccountPeriod, legal.LegalEntityCode, earn.TRANSACTION_INSURER_CODE, earn.RISK_LOC_ST_CD, branchmap.BranchCode,   
                      earn.Branch, earn.OriginalCurrencyCode, earn.FINPRODGROUP, riskmap.EdwRiskTypeCode, busmap.BusinessTypeCode,   
                      lobmap.LineOfBusinessCode, aslobmap.ASLOBCode, earn.TaxRate,POLICY_NUMBER   ,
                                              MBU,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,GD1,RPTCURR1,RPTCURR2
HAVING      sum(earn.DACPremTaxUSD) <> 0  


