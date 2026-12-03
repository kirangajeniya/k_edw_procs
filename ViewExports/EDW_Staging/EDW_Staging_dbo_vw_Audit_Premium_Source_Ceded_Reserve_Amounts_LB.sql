

CREATE VIEW [dbo].[vw_Audit_Premium_Source_Ceded_Reserve_Amounts_LB] 
AS

WITH 
Premium_Ceded_Reserve_Amounts
AS
(
SELECT    SUM(cr.res_r * rs.ri_per * 0.01*-1)  AS Ceded_Reserves_OrigCurr ,
									SUM(cr.res * rs.ri_per * 0.01*-1)  AS Ceded_Reserves_USD 
FROM
aw_src.premium_labuan.clm100 c 
JOIN aw_src.premium_labuan.Clm120 cl ON c.claim = cl.claim
JOIN AW_SRC.premium_labuan.clm131  cr ON cl.claim = cr.claim
                                                              AND cl.clmant = cr.clmant
                                                              AND cl.clitem = cr.clitem    
JOIN AW_SRC.premium_labuan.RI_res rs ON c.claim = rs.claim

),
Premium_Ceded_Payment_Amounts AS
(
SELECT ISNULL(SUM(ramtr),0) AS Ceded_Payments_Origcurr,
        ISNULL(SUM(ramtl),0) AS Ceded_Payments_USD

FROM
aw_src.premium_labuan.clm100 c 
JOIN aw_src.premium_labuan.Clm120 cl  ON c.claim = cl.claim
JOIN aw_src.premium_labuan.clm301 cl3 ON cl.claim  =  cl3.claim  
                                         and cl.clmant = cl3.clmant
									     and cl.clitem = cl3.clitem
)

SELECT Ceded_Reserves_OrigCurr  + Ceded_Payments_Origcurr AS CededReserve_Orig,
       Ceded_Reserves_USD       + Ceded_Payments_USD  AS CededReserve_USD
FROM 
Premium_Ceded_Reserve_Amounts LEFT JOIN 

Premium_Ceded_Payment_Amounts ON 1=1 

