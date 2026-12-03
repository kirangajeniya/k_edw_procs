

CREATE VIEW dbo.vw_Audit_Premium_Source_Gross_Claim_Reserves_HK
AS
WITH 
Premium_Reserve_Amounts
AS
(
SELECT   
	ISNULL(SUM(res_r),0) AS Premium_Reserves 
FROM
	aw_src.premium_hongkong.clm100 c 
	JOIN aw_src.premium_hongkong.Clm120 cl ON c.claim = cl.claim
	JOIN AW_SRC.premium_hongkong.clm131 cr ON cl.claim = cr.claim
		AND cl.clmant = cr.clmant
		AND cl.clitem = cr.clitem    
WHERE
	cr.trndat IS NOT null
	AND c.policy NOT IN (SELECT policy FROM AW_SRC.premium_hongkong.excluded_policies)
)
SELECT
	Premium_Reserves AS GrossReserve_Orig
FROM
	Premium_Reserve_Amounts p 

                                                           

