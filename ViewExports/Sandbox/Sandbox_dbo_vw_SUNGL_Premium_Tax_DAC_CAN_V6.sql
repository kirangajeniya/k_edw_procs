



CREATE  VIEW [dbo].[vw_SUNGL_Premium_Tax_DAC_CAN_V6]
AS
/**********************************************************************************
**     Name: dbo.vw_SUNGL_Premium_Tax_DAC_CAN
**     Desc:   This Calculates the Premium Tax DAC from Earnings             
**               
**                      
**                              
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**	   11/25/2013   DZ                    Based on logic from vw_SUNGL_Premium_Tax_DAC, but only including Canada Data
**	   05/12/2014   DZ                    Changed the Join Condition to use Accounting Period rather than ADJ Accouting Period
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
                      SUM(CAST(earn.DACPremTaxUSD AS decimal(15, 2))) * - 1 AS Amount, SUM(CAST(earn.DACPremTaxOrig AS decimal(15, 2))) * - 1 AS OtherAmount,POLICY_NUMBER
                      ,                                              MBU,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,GD1,  
					  SUM(CAST(earn.RPTCURR1 AS decimal(15, 2))) * - 1 AS RPTCURR1,  SUM(CAST(earn.RPTCURR2 AS decimal(15, 2))) * - 1 AS RPTCURR2
FROM				  (SELECT     a.DARWIN_TRX_ID, a.RISK_LOC_ST_CD, a.TRANSACTION_INSURER_CODE, a.AdjAccountPeriod, a.FINPRODGROUP, a.Branch, 
                                              a.OriginalCurrencyCode, a.BusinessType, a.Line_Of_Business, a.AssumedDirect, a.ASLOB, 
                                              -- sctr.TaxRate,
                                              ISNULL( sctr1.TaxRate,  sctr2.TaxRate) as TaxRate /* find canad tax rate base province cd and lob or only province code*/,
                                              sum(a.GWPUSD) AS GWPUSD, 
                                              sum(a.ITDEarnedPremUSD) AS ITDEarnedPremUSD, 
                                              round(sum(a.GWPUSD - a.ITDEarnedPremUSD) * ISNULL( sctr1.TaxRate,  sctr2.TaxRate), 2) AS DACPremTaxUSD, /* use canad tax rate*/
                                              round(sum(a.GWPOrig - a.ITDEarnedPremOrig) * ISNULL( sctr1.TaxRate,  sctr2.TaxRate), 2) AS DACPremTaxOrig,POLICY_NUMBER /* use canad tax rate*/
                                              ,
											  round(sum(RPTCURR1 - a.ITDEarnedPremOrig_RPT1) * ISNULL( sctr1.TaxRate,  sctr2.TaxRate), 2) AS RPTCURR1,
											  round(sum(RPTCURR2 - a.ITDEarnedPremOrig_RPT2) * ISNULL( sctr1.TaxRate,  sctr2.TaxRate), 2) AS RPTCURR2,
                                              MBU,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,GD1 /*, RPTCURR1, RPTCURR2 */
                       FROM                  (SELECT     TDS.DARWIN_TRX_ID, TDS.COVERAGE, ASSRD.TRANSACTION_ASSURED_NAME AS policy_account, 
                                                                      MAP_POLICY.PLCY_NBR AS POLICY_NUMBER, can_map.Province_CD as RISK_LOC_ST_CD /* Get standard canada province code*/ , 
                                                                      TRX_INSURER.TRANSACTION_INSURER_CODE, MAP_POLICY.PROD_CD AS Product, 
                                                                      Convert(Varchar(4),Year(TDS.accounting_period_date )) + '/' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(TDS.accounting_period_date )),2)) AS AdjAccountPeriod
                                                                      , TDS.EARNINGS_START_DATE AS TrxEff, 
                                                                      TDS.EARNINGS_END_DATE AS PolExp, TDS.FINPRODGROUP, MAP_TRX_BRCH.TXN_BRCH_CD AS Branch, 
                                                                      CONVERT(VARCHAR(10), MAP_ORIG_CURRENCY.ORIG_CURR_CD) AS OriginalCurrencyCode, 
                                                                      /*ATT_PLCY.US_BUSINESS_TYPE as BusinessType*/ CASE WHEN STG_TRAN.BUSINESSTYPECODE = 'B' THEN 'Brokerage' WHEN
                                                                       STG_TRAN.BUSINESSTYPECODE = 'S' THEN 'Specialty' ELSE NULL END AS BusinessType, 
                                                                      --TDS.TXN_PROD_DEPT_CD AS Line_Of_Business/*,MAP_POLICY.PLCY_PROD_DEPT_CD as Line_Of_Business*/ , 
																	  Convert(Varchar(30),RTRIM(UPPER(CASE WHEN TDS.TXN_PROD_DEPT_CD = 'P1' THEN LOB.TRANSACTION_LINE_OF_BUSIN ELSE TDS.TXN_PROD_DEPT_CD END))) as  Line_Of_Business 
                                                                      ,MAP_POLICY.ASSMD_DIRECT_NAME AS AssumedDirect, CONVERT(VARCHAR(10), mta.TRANSACTION_ASLOB_NAME) AS ASLOB, 
                                                                      TDS.PREMIUMUSD AS GWPUSD, TDS.PREMIUM AS GWPOrig, isnull
                                                                          ((SELECT     sum(earned_prem_usd)
                                                                              FROM         AW_EDW.dbo.dragon_gross_earnings_detail ep
                                                                              WHERE     ep.darwin_trx_id = TDS.DARWIN_TRX_ID AND ep.coverage_code = TDS.COVERAGE COLLATE database_default ), --  and accounting_period <= '2016/01'  ), 
                                                                      0) AS ITDEarnedPremUSD, isnull
                                                                          ((SELECT     sum(earned_prem_orig)
                                                                              FROM         AW_EDW.dbo.dragon_gross_earnings_detail ep
                                                                              WHERE     ep.darwin_trx_id = TDS.DARWIN_TRX_ID AND ep.coverage_code = TDS.COVERAGE COLLATE database_default  ), --and accounting_period <= '2016/01'  ), 
                                                                      0) AS ITDEarnedPremOrig
																	  , isnull
                                                                          ((SELECT     sum(earned_Prem_RPTCURR1)
                                                                              FROM         AW_EDW.dbo.dragon_gross_earnings_detail ep
                                                                              WHERE     ep.darwin_trx_id = TDS.DARWIN_TRX_ID AND ep.coverage_code = TDS.COVERAGE COLLATE database_default  ), --and accounting_period <= '2016/01'  ), 
                                                                      0) AS ITDEarnedPremOrig_RPT1, 
																	  isnull
                                                                          ((SELECT     sum(earned_Prem_RPTCURR2)
                                                                              FROM         AW_EDW.dbo.dragon_gross_earnings_detail ep
                                                                              WHERE     ep.darwin_trx_id = TDS.DARWIN_TRX_ID AND ep.coverage_code = TDS.COVERAGE COLLATE database_default  ), --and accounting_period <= '2016/01'  ), 
                                                                      0) AS ITDEarnedPremOrig_RPT2
                                                                      ,MTA.TRANSACTION_ASLOB_CODE ,
                                              MBU,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,GD1,isnull(TDS.PREMIUM*RPTCURR1,0.00) RPTCURR1,isnull(TDS.PREMIUM*RPTCURR2,0.00) RPTCURR2
                                               FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING TDS 
													INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY ON TDS.DIRECT_MSTR_PLCY_OID = MAP_POLICY.BE_ID 
													INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED_EDW ASSRD ON TDS.TRANSACTION_ASSURED_OID = ASSRD.BE_ID AND ASSRD.END_DATE = '12/31/9999' 
left outer JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASSURED ASSRD1 ON TDS.TRANSACTION_ASSURED_OID = ASSRD1.BE_ID AND ASSRD1.END_DATE = '12/31/9999' 
													INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB MAP_TRANSACTION_ASLOB ON TDS.TRANSACTION_ASLOB_OID = MAP_TRANSACTION_ASLOB.BE_ID AND MAP_TRANSACTION_ASLOB.END_DATE = '12/31/9999' 
													INNER JOIN EDW_PREPROD.dbo.MAP_TRX_BRCH MAP_TRX_BRCH ON TDS.TXN_BRCH_OID = MAP_TRX_BRCH.BE_ID AND MAP_TRX_BRCH.END_DATE = '12/31/9999' 
--													INNER JOIN EDW_PREPROD.dbo.MAP_TIME ADJ_ACCT_PERIOD ON TDS.ACCOUNTING_PERIOD_MONTH__ = ADJ_ACCT_PERIOD.BE_ID AND ADJ_ACCT_PERIOD.END_DATE = '12/31/9999' 
													INNER JOIN EDW_PREPROD.dbo.MAP_ORIGINAL_CURRENCY MAP_ORIG_CURRENCY ON TDS.ORIG_ORIG_CURR_OID = MAP_ORIG_CURRENCY.BE_ID AND MAP_ORIG_CURRENCY.END_DATE = '12/31/9999' 
													INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_INSURER_EDW TRX_INSURER ON TDS.TRANSACTION_INSURER_OID = TRX_INSURER.BE_ID AND TRX_INSURER.END_DATE = '12/31/9999' 
													INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT_PLCY ON MAP_POLICY.MSTR_PLCY_CD = ATT_PLCY.MSTR_PLCY_CD AND ATT_PLCY.END_DATE = '12/31/9999' AND ATT_PLCY.POLICY_SOURCE = 'DRAGON' 
													INNER JOIN [SRC_DRW_DB].[dbo].V_EDW_TRANSACTIONS_FULL_WITH_CDC STG_TRAN /* Get Transaction Level data*/ ON STG_TRAN.DARWIN_TRX_ID = RTRIM(TDS.TRANS_REF2) COLLATE Latin1_General_CI_AI AND TDS.COVERAGE = STG_TRAN.COVERAGE COLLATE Latin1_General_CI_AI
                                                    INNER JOIN EDW_PREPROD.dbo.MAP_TRANSACTION_ASLOB MTA on MTA.BE_ID = TDS.TRANSACTION_ASLOB_OID AND MTA.END_DATE ='12/31/9999'
                                                    /* Get standard canada province code*/
                                                    Inner join DM_DataStandard.SunGL.CanadaProvinceMap can_map on MAP_POLICY.RISK_LOC_ST_CD = can_map.EDWLocationCode COLLATE Latin1_General_CI_AI
                                                    Left Outer Join EDW_PREPROD.dbo.MAP_TRANSACTION_LOB_EDW LOB on LOB.BE_ID = TDS.TRANSACTION_LOB_OID         
                                               WHERE      --replace(ADJ_ACCT_PERIOD.MONTH_CODE, 'M', '/') 
											   ASSRD1.BE_ID is null and 
														Convert(Varchar(4),Year(TDS.accounting_period_date )) + '/' + Convert(Varchar(2),RIGHT('0' + Convert(Varchar(2),Month(TDS.accounting_period_date )),2)) --= '2014011'
                                                                 <=
                                                                          (SELECT  max(accounting_period) --top 1 '2016/01'  --
                                                                            FROM AW_EDW.legacy.darwin_earned_premiums
                                                                            where ri_policy_section_detail_code = 'Not classified at this level') COLLATE database_default 
                                                      AND CONVERT(varchar(4), year(TDS.EARNINGS_END_DATE)) + '/' + CASE WHEN month(TDS.EARNINGS_END_DATE) < 10 THEN '0' ELSE '' END + CONVERT(varchar(2), month(TDS.EARNINGS_END_DATE)) 
                                                                 >
                                                                          (SELECT    max(accounting_period) --top 1 '2016/01' --
                                                                            FROM AW_EDW.legacy.darwin_earned_premiums
                                                                            where ri_policy_section_detail_code = 'Not classified at this level') AND TDS.PREMIUMUSD <> 0 
                                                      AND (TRX_INSURER.TRANSACTION_INSURER_CODE = 'GAIC' OR (TRX_INSURER.TRANSACTION_INSURER_CODE <> 'GAIC' AND MAP_POLICY.ASSMD_DIRECT_NAME = 'Direct'))
                                                      And MAP_POLICY.RISK_LOC_CTRY_NAME = 'CANADA' /* Only including Canada Data, added by david */
                                              
                                              ) 
                                              a 
                                              
                                              LEFT OUTER JOIN Accounting.admin.CanadaProvinceTaxRate sctr1 
																		 ON /* Get State Tax Rate*/ 
																		 sctr1.ProvinceCode = a.RISK_LOC_ST_CD COLLATE database_default 
																		AND sctr1.ASLOB = a.TRANSACTION_ASLOB_CODE COLLATE database_default 
																	   AND sctr1.EntryDate  	   
											   = (select max(z.EntryDate) from Accounting.admin.CanadaProvinceTaxRate z
													 where z.ProvinceCode = a.RISK_LOC_ST_CD collate database_default and
															z.ASLOB = a.TRANSACTION_ASLOB_CODE COLLATE database_default and
														   convert(varchar(4),year(z.EntryDate)) + '/' + case when month(z.EntryDate) < 10 then '0' else '' end + convert(varchar(2),month(z.EntryDate)) <= a.AdjAccountPeriod)
														   
												LEFT OUTER JOIN Accounting.admin.CanadaProvinceTaxRate sctr2
																							 ON /* Get State Tax Rate*/ 
																							 sctr2.ProvinceCode = a.RISK_LOC_ST_CD COLLATE database_default 
																							AND sctr2.ASLOB = 'ALL'
																						   AND sctr2.EntryDate  	   
																   = (select max(z.EntryDate) from Accounting.admin.CanadaProvinceTaxRate z
																		 where z.ProvinceCode = a.RISK_LOC_ST_CD collate database_default and
																				z.ASLOB = 'ALL' and
																			   convert(varchar(4),year(z.EntryDate)) + '/' + case when month(z.EntryDate) < 10 then '0' else '' end + convert(varchar(2),month(z.EntryDate)) <= a.AdjAccountPeriod)									   
													
                                            WHERE      isNull(isnull(sctr1.TaxRate, sctr2.TaxRate),0) <> 0
											GROUP BY a.DARWIN_TRX_ID, a.policy_account, a.POLICY_NUMBER, a.RISK_LOC_ST_CD, a.TRANSACTION_INSURER_CODE, a. Product, 
                                              a.FINPRODGROUP, a.Branch, a.BusinessType, a.Line_Of_Business, a.AssumedDirect, a.ASLOB, a.OriginalCurrencyCode, a.TrxEff, 
                                              a.AdjAccountPeriod, a.PolExp, isnull(sctr1.TaxRate, sctr2.TaxRate)
                                              ,
                                              MBU,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,GD1 /*,RPTCURR1,RPTCURR2*/
                           ) AS earn 
                           LEFT OUTER JOIN DM_DataStandard.SunGL.ASLOBMap AS aslobmap ON earn.ASLOB COLLATE database_default = aslobmap.EdwASLOBCode AND aslobmap.Active = 1 
						   LEFT OUTER JOIN DM_DataStandard.SunGL.LineOfBusinessMap AS lobmap ON earn.Line_Of_Business COLLATE database_default = lobmap.EdwLineOfBusinessCode COLLATE database_default 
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
GROUP BY	earn.AdjAccountPeriod, legal.LegalEntityCode, earn.TRANSACTION_INSURER_CODE, earn.RISK_LOC_ST_CD, branchmap.BranchCode, 
                      earn.Branch, earn.OriginalCurrencyCode, earn.FINPRODGROUP, riskmap.EdwRiskTypeCode, busmap.BusinessTypeCode, 
                      lobmap.LineOfBusinessCode, aslobmap.ASLOBCode, earn.TaxRate,POLICY_NUMBER
                      ,
                                              MBU,L01,L02,L03,L04,L05,L06,L07,L08,L09,L10,GD1,RPTCURR1,RPTCURR2
HAVING      sum(earn.DACPremTaxUSD) <> 0


















