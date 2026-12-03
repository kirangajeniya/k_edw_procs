


CREATE VIEW [SSIS].[vw_LLYDS_RI_Department]

AS

SELECT stg.DEPT_CD AS DepartmentCode,stg.DEPT_NAME as DepartmentName,r3_n_omr,src.lSubDivisionKey AS lSubdivisionKey
FROM SRC_LLOYDS_DB.dbo.r3_4_stats a
JOIN SRC_LLOYDS_DB.dbo.SubDivision src
ON src.sCode=a.r3_c_stcode1
JOIN EDW_Staging.dbo.STG_CBE_Department_LLYDS stg
ON stg.lSubDivisionKey=src.lSubDivisionKey
WHERE 1 = 1
AND a.r3_q_st_cd = '40' --- User Entered Stats
AND a.r3_n_st_seq = 2



