

CREATE VIEW [SSIS].[vw_LLYDS_RI_LOB]

AS

SELECT  stg.LineOfBusinessCode AS LineOfBusinessCode,stg.LineOfBusinessName,r3_n_omr,stg.lTypeOfSectionKey
FROM SRC_LLOYDS_DB.dbo.r3_4_stats a
JOIN SRC_LLOYDS_DB.dbo.TypeOfSection src
ON src.sCode=a.r3_c_stcode1
JOIN EDW_Staging.dbo.STG_CBE_LineOfBusiness_LLYDS stg
ON stg.lTypeOfSectionKey=src.lTypeOfSectionKey
WHERE 1 = 1
AND a.r3_q_st_cd = '40' --- User Entered Stats
AND a.r3_n_st_seq = 3


