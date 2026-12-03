
CREATE VIEW [dbo].[vw_Audit_Premium_To_EDW_UW_Ceded_SG_LB]
AS

WITH	
AW_SRC_Data AS
(
SELECT  
        SUM(pdco_t + pdfa_t + pdst_t + pdty_t + pdqs_t) AS Premium_Orig,
        SUM(CASE WHEN c.curbil = 'USD' THEN (pdco_t + pdfa_t + pdst_t + pdty_t + pdqs_t)
				 WHEN c.curbil = 'SGD' THEN (pdco_t + pdfa_t + pdst_t + pdty_t + pdqs_t) * 1 * cy.ExchangeRate
				 WHEN c.curbil = p.curbil AND c.curbil != 'SGD' THEN (pdco_t + pdfa_t + pdst_t + pdty_t + pdqs_t) * CAST(p.curate * cy.ExchangeRate AS DECIMAL(15,8))
				 ELSE (pdco_t + pdfa_t + pdst_t + pdty_t + pdqs_t) * CAST(p.curate * cy.ExchangeRate AS DECIMAL(15,8)) END) AS Premium_USD,

		SUM(cofa_t + cost_t + coco_t + coqs_t + coty_t) AS Commission_Orig,
        SUM(CASE WHEN c.curbil = 'USD' THEN (cofa_t + cost_t + coco_t + coqs_t + coty_t)
				 WHEN c.curbil = 'SGD' THEN (cofa_t + cost_t + coco_t + coqs_t + coty_t) * 1 * cy.ExchangeRate
				 WHEN c.curbil = p.curbil AND c.curbil != 'SGD' THEN (cofa_t + cost_t + coco_t + coqs_t + coty_t) * CAST(p.curate * cy.ExchangeRate AS DECIMAL(15,8))
				 ELSE (cofa_t + cost_t + coco_t + coqs_t + coty_t) * CAST(p.curate * cy.ExchangeRate AS DECIMAL(15,8)) END) AS Commission_USD ,
		5 AS source_key
FROM    AW_SRC.premium_singapore.uwm100 p
		INNER JOIN AW_SRC.premium_singapore.uwm200 c ON c.policy = p.policy AND c.rencnt = p.rencnt AND c.endcnt = p.endcnt
        --LEFT JOIN AW_SRC.premium_singapore.uwd200 r ON r.policy = c.policy AND r.rencnt = c.rencnt AND r.endcnt = c.endcnt AND c.csftq = r.csftq AND c.rico = r.rico
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES cy ON cy.CurrencyCode = 'SGD' AND REPLACE(LEFT(CAST(p.trndat AS VARCHAR(10)),7),'-','/') = cy.JoinMonth COLLATE DATABASE_DEFAULT
WHERE	p.branch = 'SB'
		AND ISNULL(p.deleted_flag,0) != 1
		AND ISNULL(c.deleted_flag,0) != 1   
		--AND ISNULL(r.deleted_flag,0) != 1
		AND p.releas = 1

UNION ALL	

SELECT  
        SUM(pdco_t + pdfa_t + pdst_t + pdty_t + pdqs_t) AS Premium_Orig,
        SUM(CASE WHEN c.curbil = 'USD' THEN (pdco_t + pdfa_t + pdst_t + pdty_t + pdqs_t)
				 WHEN c.curbil = p.curbil AND c.curbil != 'USD' THEN (pdco_t + pdfa_t + pdst_t + pdty_t + pdqs_t) * CAST(p.curate * cy.ExchangeRate AS DECIMAL(15,8))
				 ELSE (pdco_t + pdfa_t + pdst_t + pdty_t + pdqs_t) * CAST(p.curate * cy.ExchangeRate AS DECIMAL(15,8)) END) AS Premium_USD,

		SUM(cofa_t + cost_t + coco_t + coqs_t + coty_t) AS Commission_Orig,
        SUM(CASE WHEN c.curbil = 'USD' THEN (cofa_t + cost_t + coco_t + coqs_t + coty_t)
				 WHEN c.curbil = p.curbil AND c.curbil != 'USD' THEN (cofa_t + cost_t + coco_t + coqs_t + coty_t) * CAST(p.curate * cy.ExchangeRate AS DECIMAL(15,8))
				 ELSE (cofa_t + cost_t + coco_t + coqs_t + coty_t) * CAST(p.curate * cy.ExchangeRate AS DECIMAL(15,8)) END) AS Commission_USD ,
		6 AS source_key
FROM    AW_SRC.premium_labuan.uwm100 p
		INNER JOIN AW_SRC.premium_labuan.uwm200 c ON c.policy = p.policy AND c.rencnt = p.rencnt AND c.endcnt = p.endcnt
        --LEFT JOIN AW_SRC.premium_labuan.uwd200 r ON r.policy = c.policy AND r.rencnt = c.rencnt AND r.endcnt = c.endcnt AND c.csftq = r.csftq AND c.rico = r.rico
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES cy ON cy.CurrencyCode = 'USD' AND REPLACE(LEFT(CAST(p.trndat AS VARCHAR(10)),7),'-','/') = cy.JoinMonth COLLATE DATABASE_DEFAULT
WHERE	p.branch = 'LB'
		AND ISNULL(p.deleted_flag,0) != 1
		AND ISNULL(c.deleted_flag,0) != 1   
		--AND ISNULL(r.deleted_flag,0) != 1
		AND p.releas = 1
),


EDW_Preprod_Data AS
(
SELECT  rs.source_key,
        SUM(rs.CEDEDPREMIUM) AS Premium_Orig,
        SUM(rs.CEDEDPREMIUMUSD) AS Premium_USD,
        SUM(rs.CEDING_COMMISSION) AS Commission_Orig,
        SUM(rs.CEDING_COMMISSION_USD) AS Commission_USD
FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING rs
WHERE
        rs.source_key IN (5,6)
GROUP BY
        rs.source_key
)

SELECT	a.source_key,

		a.Premium_Orig,
		a.Premium_USD,
		a.Commission_Orig,
		a.Commission_USD,

		e.Premium_Orig AS Premium_Orig_EDW,
		e.Premium_USD AS Premium_USD_EDW,
		e.Commission_Orig AS Commission_Orig_EDW,
		e.Commission_USD AS Commission_USD_EDW,

		a.Premium_Orig - e.Premium_Orig AS diff_Premium_Orig ,
		a.Premium_USD - e.Premium_USD AS diff_Premium_USD ,
		a.Commission_Orig - e.Commission_Orig AS diff_Commission_Orig ,
		a.Commission_USD - e.Commission_USD AS diff_Commission_USD
FROM
AW_SRC_Data a
LEFT JOIN EDW_Preprod_Data e ON a.source_key = e.source_key


