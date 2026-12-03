-----------------------------------------------------------------------------------------------------------

CREATE VIEW  dbo.vw_Audit_Premium_Source_Gross_Claim_Reserves_LB 
AS

	
WITH 
Premium_Reserve_Amounts
AS
(

SELECT  
									SUM(res_r) AS Premium_Reserves_OrigCurr,
									SUM(RES) AS Premium_Reserves_USD
FROM
aw_src.premium_labuan.clm100 c 
JOIN aw_src.premium_labuan.Clm120 cl ON c.claim = cl.claim
JOIN AW_SRC.premium_labuan.clm131  cr ON cl.claim = cr.claim
                                                              AND cl.clmant = cr.clmant
                                                              AND cl.clitem = cr.clitem    


UNION 
SELECT                                        
SUM(-1*netr_d) AS Premium_Reserves_OrigCurr,
SUM(-1*netl_d) AS Premium_Reserves_USD
FROM
 AW_SRC.premium_labuan.clm100
                        JOIN AW_SRC.premium_labuan.Clm120 ON AW_SRC.premium_labuan.clm100.claim = AW_SRC.premium_labuan.Clm120.claim
                       
					    JOIN AW_SRC.premium_labuan.Clm130 cl3 ON AW_SRC.premium_labuan.Clm120.claim = cl3.claim
                                                              AND AW_SRC.premium_labuan.Clm120.clmant = cl3.clmant
                                                              AND AW_SRC.premium_labuan.Clm120.clitem = cl3.clitem

WHERE  cl3.reldat is not NULL
)
SELECT
	SUM(Premium_Reserves_OrigCurr) AS GrossReserve_Orig,
	SUM(Premium_Reserves_USD) AS GrossReserve_USD
FROM
	Premium_Reserve_Amounts p 
