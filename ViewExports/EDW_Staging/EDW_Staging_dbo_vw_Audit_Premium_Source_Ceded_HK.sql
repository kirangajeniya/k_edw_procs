
CREATE VIEW [dbo].vw_Audit_Premium_Source_Ceded_HK
AS

WITH	
AW_SRC_Data AS
(
SELECT  SUM(pdco_t + pdfa_t + pdst_t + pdty_t + pdqs_t) AS Premium_Orig,
        SUM(CASE WHEN c.curbil = 'USD' THEN (pdco_t + pdfa_t + pdst_t + pdty_t + pdqs_t)
				 WHEN c.curbil = 'HKD' THEN (pdco_t + pdfa_t + pdst_t + pdty_t + pdqs_t) * 1 * cy.ExchangeRate
				 WHEN c.curbil = p.curbil AND c.curbil != 'HKD' THEN (pdco_t + pdfa_t + pdst_t + pdty_t + pdqs_t) * CAST(p.curate * cy.ExchangeRate AS DECIMAL(15,8))
				 ELSE (pdco_t + pdfa_t + pdst_t + pdty_t + pdqs_t) * CAST(p.curate * cy.ExchangeRate AS DECIMAL(15,8)) END) AS Premium_USD,

		SUM(cofa_t + cost_t + coco_t + coqs_t + coty_t) AS Commission_Orig,
        SUM(CASE WHEN c.curbil = 'USD' THEN (cofa_t + cost_t + coco_t + coqs_t + coty_t)
				 WHEN c.curbil = 'HKD' THEN (cofa_t + cost_t + coco_t + coqs_t + coty_t) * 1 * cy.ExchangeRate
				 WHEN c.curbil = p.curbil AND c.curbil != 'HKD' THEN (cofa_t + cost_t + coco_t + coqs_t + coty_t) * CAST(p.curate * cy.ExchangeRate AS DECIMAL(15,8))
				 ELSE (cofa_t + cost_t + coco_t + coqs_t + coty_t) * CAST(p.curate * cy.ExchangeRate AS DECIMAL(15,8)) END) AS Commission_USD ,
		7 as source_key
FROM    AW_SRC.premium_hongkong.uwm100 p
		INNER JOIN AW_SRC.premium_hongkong.uwm200 c ON c.policy = p.policy AND c.rencnt = p.rencnt AND c.endcnt = p.endcnt
        --LEFT JOIN AW_SRC.premium_hongkong.uwd200 r ON r.policy = c.policy AND r.rencnt = c.rencnt AND r.endcnt = c.endcnt AND c.csftq = r.csftq AND c.rico = r.rico
		LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES cy ON cy.CurrencyCode = 'HKD' AND REPLACE(LEFT(CAST(p.trndat AS VARCHAR(10)),7),'-','/') = cy.JoinMonth COLLATE DATABASE_DEFAULT
WHERE	p.branch in ('BR','KL','SU')
		AND ISNULL(p.deleted_flag,0) != 1
		AND ISNULL(c.deleted_flag,0) != 1   
		--AND ISNULL(r.deleted_flag,0) != 1
		AND p.releas = 1
		AND p.policy NOT IN (Select policy from AW_SRC.premium_hongkong.excluded_policies)
)
SELECT	a.source_key,

		a.Premium_Orig AS CededPremium_Orig,
		a.Premium_USD AS CededPremium_USD,
		a.Commission_Orig AS CededCommission_Orig,
		a.Commission_USD AS CededCommission_USD
FROM
AW_SRC_Data a


