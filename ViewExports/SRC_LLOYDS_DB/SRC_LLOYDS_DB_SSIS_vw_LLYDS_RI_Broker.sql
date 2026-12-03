
CREATE VIEW [SSIS].[vw_LLYDS_RI_Broker]

AS

SELECT brk.CompanyCode, brk.lContactKey AS lBrokerContactKey,p.i1_c_obxprt
FROM SRC_LLOYDS_DB.dbo.i1_1_partner p
JOIN SRC_LLOYDS_DB.dbo.Contact c
ON c.sBrokerCode=p.i1_c_prt_cd1
JOIN EDW_Staging.dbo.STG_CBE_Broker_LLYDS brk
ON brk.lContactKey=c.lContactKey

