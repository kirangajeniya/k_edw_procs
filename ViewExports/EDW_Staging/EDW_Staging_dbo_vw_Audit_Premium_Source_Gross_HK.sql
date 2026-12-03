--RMG
CREATE VIEW [dbo].vw_Audit_Premium_Source_Gross_HK
AS

WITH	
AW_SRC_Data AS
(
SELECT  SUM(CASE WHEN p.dir_ri = 1 THEN p.prem_t + p.com2_t	ELSE p.prem_t END) AS Premium_Orig,
        SUM(CASE WHEN p.dir_ri = 1 THEN p.com1_t + p.com3_t	+ p.com4_t ELSE p.com1_t + p.com2_t +p.com3_t + p.com4_t END) AS Commission_Orig,

		SUM((CASE WHEN p.dir_ri = 1 THEN p.prem_t + p.com2_t ELSE p.prem_t END) * (CASE WHEN p.curbil in ('HKD','USD') THEN 1 ELSE p.curate END)* (CASE WHEN p.curbil='USD' THEN 1 ELSE cy.ExchangeRate END) ) AS Premium_USD,
        SUM((CASE WHEN p.dir_ri = 1 THEN p.com1_t + p.com3_t + p.com4_t ELSE p.com1_t + p.com2_t +p.com3_t + p.com4_t END) * (CASE WHEN p.curbil in ('HKD','USD') THEN 1 ELSE p.curate END) * (CASE WHEN p.curbil='USD' THEN 1 ELSE cy.ExchangeRate END))  AS Commission_USD,
		7 as source_key
FROM    
		AW_SRC.premium_hongkong.uwm100 p
        --LEFT JOIN AW_SRC.premium_hongkong.uwm120 r ON r.policy = p.policy AND r.rencnt = p.rencnt AND r.endcnt = p.endcnt
	    LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES cy ON REPLACE(LEFT(ISNULL(p.trndat,p.entdat),7),'-','/')=cy.JoinMonth AND cy.CurrencyCode = 'HKD'
WHERE   p.branch in ('BR','KL','SU')
		AND ISNULL(p.deleted_flag,0) != 1
		--AND ISNULL(r.deleted_flag,0) != 1
		AND p.releas = 1
		AND p.policy NOT IN (Select policy from AW_SRC.premium_hongkong.excluded_policies)
)

SELECT	a.source_key,
		a.Premium_Orig,
		a.Premium_USD,
		a.Commission_Orig,
		a.Commission_USD
	
FROM
		AW_SRC_Data a


