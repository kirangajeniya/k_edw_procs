CREATE VIEW SSIS.vw_LLYDS_RI_Product

AS

SELECT stg.ProductCode,a.r3_n_omr
FROM SRC_LLOYDS_DB.dbo.r3_4_stats a
JOIN SRC_LLOYDS_DB.dbo.Typeofreportinglayer src
ON src.sCode=a.r3_c_stcode1
JOIN EDW_Staging.dbo.STG_CBE_Product_LLYDS stg
ON stg.lTypeOfReportingLayerKey=src.lTypeOfReportingLayerKey
WHERE 1 = 1
AND a.r3_q_st_cd = '40' --- User Entered Stats
AND a.r3_n_st_seq = 1
