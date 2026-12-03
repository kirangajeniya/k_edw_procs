--RMG
CREATE VIEW [dbo].vw_Audit_Premium_To_EDW_UW_Gross_SG_LB
AS

WITH	
AW_SRC_Data AS
(
SELECT  SUM(CASE WHEN p.dir_ri = 1 THEN p.prem_t + p.com2_t	ELSE p.prem_t END) AS Premium_Orig,
        SUM(CASE WHEN p.dir_ri = 1 THEN p.com1_t + p.com3_t	+ com4_t ELSE p.com1_t + p.com2_t +p.com3_t + com4_t END) AS Commission_Orig,
		SUM((CASE WHEN p.dir_ri = 1 THEN p.prem_t + p.com2_t ELSE p.prem_t END) * (CASE WHEN p.curbil in ('SGD','USD') THEN 1 ELSE p.curate END)* (CASE WHEN p.curbil='USD' THEN 1 ELSE cy.ExchangeRate END) ) AS Premium_USD,
        SUM((CASE WHEN p.dir_ri = 1 THEN p.com1_t + p.com3_t + com4_t ELSE p.com1_t + p.com2_t +p.com3_t + com4_t END) * (CASE WHEN p.curbil in ('SGD','USD') THEN 1 ELSE p.curate END) * (CASE WHEN p.curbil='USD' THEN 1 ELSE cy.ExchangeRate END))  AS Commission_USD,
		5 AS source_key
FROM    
		AW_SRC.premium_singapore.uwm100 p
        --LEFT JOIN AW_SRC.premium_singapore.uwm120 r ON r.policy = p.policy AND r.rencnt = p.rencnt AND r.endcnt = p.endcnt
	    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES cy ON REPLACE(LEFT(ISNULL(p.trndat,p.entdat),7),'-','/')=cy.JoinMonth AND cy.CurrencyCode = 'SGD'
WHERE   p.branch = 'SB'
		AND ISNULL(p.deleted_flag,0) != 1
		--AND ISNULL(r.deleted_flag,0) != 1
		AND p.releas = 1
		
UNION ALL

SELECT  SUM(CASE WHEN p.dir_ri = 1 THEN p.prem_t + p.com2_t	ELSE p.prem_t END) AS Premium_Orig,
        SUM(CASE WHEN p.dir_ri = 1 THEN p.com1_t + p.com3_t	+ p.com4_t ELSE p.com1_t + p.com2_t +p.com3_t + p.com4_t END) AS Commission_Orig,
		SUM((CASE WHEN p.dir_ri = 1 THEN p.prem_t + p.com2_t ELSE p.prem_t END) * (CASE WHEN p.curbil = 'USD' THEN 1 ELSE p.curate END)* (CASE WHEN p.curbil='USD' THEN 1 ELSE cy.ExchangeRate END) ) AS Premium_USD,
        SUM((CASE WHEN p.dir_ri = 1 THEN p.com1_t + p.com3_t + p.com4_t ELSE p.com1_t + p.com2_t +p.com3_t + p.com4_t END) * (CASE WHEN p.curbil ='USD' THEN 1 ELSE p.curate END) * (CASE WHEN p.curbil='USD' THEN 1 ELSE cy.ExchangeRate END))  AS Commission_USD,
		6 AS source_key
FROM    
		AW_SRC.premium_labuan.uwm100 p
        --LEFT JOIN AW_SRC.premium_labuan.uwm120 r ON r.policy = p.policy AND r.rencnt = p.rencnt AND r.endcnt = p.endcnt
	    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES cy ON REPLACE(LEFT(ISNULL(p.trndat,p.entdat),7),'-','/')=cy.JoinMonth AND cy.CurrencyCode = 'USD'
WHERE   p.branch = 'LB'
		AND ISNULL(p.deleted_flag,0) != 1
		--AND ISNULL(r.deleted_flag,0) != 1
		AND p.releas = 1
),

EDW_PREPROD_Data AS
(
SELECT  source_key,
		SUM(PREMIUM) AS Premium_Orig ,
        SUM(PREMIUMUSD) AS Premium_USD ,
        SUM(COMMISION) AS Commission_Orig ,
        SUM(COMMISSIONUSD) AS Commission_USD
FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING WITH (NOLOCK)
WHERE	source_key IN (5,6)
GROUP BY
		source_key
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
LEFT JOIN EDW_PREPROD_Data e ON a.source_key = e.source_key

