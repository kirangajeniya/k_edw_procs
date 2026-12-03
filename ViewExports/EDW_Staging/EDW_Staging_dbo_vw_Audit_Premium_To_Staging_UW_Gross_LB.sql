
CREATE VIEW [dbo].vw_Audit_Premium_To_Staging_UW_Gross_LB
AS

WITH	
AW_SRC_Data AS
(
SELECT  p.poltyp AS ProductCode ,
        COUNT(DISTINCT p.policy + CAST(p.rencnt AS VARCHAR(3))) AS PolicyCount ,
        Sum(r.prem_r) AS Premium_Orig,
        Sum(CASE WHEN p.curbil = 'USD' THEN r.prem_r ELSE r.prem_r* p.curate *ex.ExchangeRate END ) AS Premium_USD,
        Sum((r.com1_r + r.com2_r + r.com3_r + com4_r)) AS Commission_Orig,
        Sum(CASE WHEN p.curbil = 'USD' THEN (r.com1_r + r.com2_r + r.com3_r + com4_r) ELSE  (r.com1_r + r.com2_r + r.com3_r + com4_r) * p.curate * ex.ExchangeRate END ) AS Commission_USD            
FROM    AW_SRC.premium_labuan.uwm100 p
        INNER JOIN    AW_SRC.premium_labuan.uwm120 r ON r.policy = p.policy
                                                           AND r.rencnt = p.rencnt
                                                           AND r.endcnt = p.endcnt
	    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES ex ON REPLACE(LEFT(ISNULL(p.trndat,p.entdat),7),'-','/')=ex.JoinMonth
                                                                    AND ex.CurrencyCode = 'USD'
WHERE   p.branch = 'LB'
GROUP BY
		p.poltyp),

EDW_Staging_Data AS
(
SELECT  p.ProductCode ,
        COUNT(DISTINCT p.PolicyCode) AS PolicyCount ,
        Sum(case WHEN t.TransDesc = 'Premium' THEN t.TransactionAmount ELSE NULL END) AS Premium_Orig,
        Sum(case WHEN t.TransDesc = 'Premium' THEN t.TransactionAmountUSD ELSE NULL END) AS Premium_USD,
        Sum(case WHEN t.TransDesc = 'Commission' THEN t.TransactionAmount ELSE NULL END) AS Commission_Orig,
        Sum(case WHEN t.TransDesc = 'Commission' THEN t.TransactionAmountUSD ELSE NULL END)    AS Commission_USD

FROM    EDW_Staging.dbo.STG_TDS_Financials_Premium t
        INNER JOIN EDW_Staging.dbo.STG_CBE_Policy_premium p ON p.PolicyCode = t.policy_code
WHERE
        t.source_key = 6 
        AND t.RIPolicyCoverageCode = '-9999'
GROUP BY
        p.ProductCode
)

SELECT	a.ProductCode ,
		a.PolicyCount,
		a.Premium_Orig,
		a.Premium_USD,
		a.Commission_Orig,
		a.Commission_USD,
		e.PolicyCount AS PolicyCount_EDW,
		e.Premium_Orig AS Premium_Orig_EDW,
		e.Premium_USD AS Premium_USD_EDW,
		e.Commission_Orig AS Commission_Orig_EDW,
		e.Commission_USD AS Commission_USD_EDW,
		a.PolicyCount - e.PolicyCount AS diff_PolicyCount ,
		a.Premium_Orig - e.Premium_Orig AS diff_Premium_Orig ,
		a.Premium_USD - e.Premium_USD AS diff_Premium_USD ,
		a.Commission_Orig - e.Commission_Orig AS diff_Commission_Orig ,
		a.Commission_USD - e.Commission_USD AS diff_Commission_USD
FROM
AW_SRC_Data a
LEFT JOIN EDW_Staging_Data e ON a.ProductCode = e.ProductCode


