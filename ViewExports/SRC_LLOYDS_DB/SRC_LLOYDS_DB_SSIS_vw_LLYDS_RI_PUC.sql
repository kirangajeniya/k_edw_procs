CREATE VIEW SSIS.vw_LLYDS_RI_PUC

AS

SELECT  stg.PUCCode AS PUCCode,a.r3_n_omr
FROM SRC_LLOYDS_DB.dbo.r3_4_stats a
JOIN SRC_LLOYDS_DB.dbo.TypeOfOccupancy src
ON src.sOccupancyCode=a.r3_c_stcode1
JOIN EDW_Staging.dbo.STG_CBE_Puc_LLYDS stg
ON stg.lTypeOfOccupancyKey=src.lTypeOfOccupancyKey
WHERE 1 = 1
AND a.r3_q_st_cd = '40' --- User Entered Stats
AND a.r3_n_st_seq = 4
