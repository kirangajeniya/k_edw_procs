
CREATE VIEW [dbo].[vw_Audit_Premium_Source_Ceded_Claim_Payments_LB] 
AS

SELECT   SUM(ramt * -1) CededPaidClaim_Orig, SUM(ramtl * -1) AS CededPaidClaim_USD FROM
 AW_SRC.premium_labuan.clm100 c 
                        JOIN AW_SRC.premium_labuan.Clm120 cl  ON c.claim = cl.claim
					    JOIN AW_SRC.premium_labuan.Clm301  ON  cl.claim  = AW_SRC.premium_labuan.Clm301.claim
                                                              AND cl.clmant = AW_SRC.premium_labuan.Clm301.clmant
                                                              AND cl.clitem = AW_SRC.premium_labuan.Clm301.clitem

