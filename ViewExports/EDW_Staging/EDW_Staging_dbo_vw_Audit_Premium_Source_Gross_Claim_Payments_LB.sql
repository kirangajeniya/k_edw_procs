
CREATE VIEW   dbo.vw_Audit_Premium_Source_Gross_Claim_Payments_LB
AS

WITH 
Premium_Payments
AS
(
SELECT                                        
	SUM(net_d) AS Payments_Premium_OrigCurr,
	SUM(netl_d) AS Payments_Premium_USD
FROM
 AW_SRC.premium_labuan.clm100
                        JOIN AW_SRC.premium_labuan.Clm120 ON AW_SRC.premium_labuan.clm100.claim = AW_SRC.premium_labuan.Clm120.claim
                       
					    JOIN AW_SRC.premium_labuan.Clm130 cl3 ON AW_SRC.premium_labuan.Clm120.claim = cl3.claim
                                                              AND AW_SRC.premium_labuan.Clm120.clmant = cl3.clmant
                                                              AND AW_SRC.premium_labuan.Clm120.clitem = cl3.clitem
WHERE  cl3.reldat is not NULL
)
SELECT
	Payments_Premium_OrigCurr AS GrossPaidClaim_Orig ,
	Payments_Premium_USD AS GrossPaidClaim_USD
FROM
	Premium_Payments p 

