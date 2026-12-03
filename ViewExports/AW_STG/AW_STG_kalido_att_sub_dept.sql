
--SELECT * FROM [kalido].[att_sub_dept]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_sub_dept] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_sub_dept]
AS

--Openbox
SELECT
       SUB_DEPT_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,SUB_DEPT_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.openbox.SubDepartment

UNION

--TIRS
SELECT
       SUB_DEPT_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,SUB_DEPT_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.subDepartments
--ORDER BY CAST(id as varchar)


--exec edw_preprod.cognos.usp_load_att_sub_dept

/*
--SELECT TOp 10 * FROM edw_preprod.cognos.att_sub_dept
SELECT * FROM edw_preprod.cognos.att_sub_dept
WHERE SUB_DEPT_CD NOT LIKE 'LR%'
AND END_DATE = '9999-12-31 00:00:00.000'
ORDER BY start_date DESC, SUB_DEPT_CD


SELECT * FROM edw_preprod.dbo.att_sub_dept
WHERE SUB_DEPT_CD NOT LIKE 'LR%'
AND END_DATE = '9999-12-31 00:00:00.000'
ORDER BY SUB_DEPT_CD


SELECT id AS SUB_DEPT_CD, name as SUB_DEPT_NAME FROM aw_src.phoenix.sub_departments WHERE name = 'Agriculture' ORDER BY 1, 2

SELECT SUB_DEPT_CD, SUB_DEPT_NAME FROM edw_staging.dbo.TIRS_STG_CBE_SubDepartment ORDER BY CAST(SUB_DEPT_CD AS int), SUB_DEPT_NAME

--I think we just add these phoenix records as new

--In production, there are duplicate records...
--i.e. Agriculture looks to have come from TIRS but there are two different SUB_DEPT_CD values with the same name
--Agriculture has a SUB_DEPT_CD of 201 and 65
--this is because it has a different parent department
SELECT BE_NAME, COUNT(DISTINCT SUB_DEPT_CD) FROM edw_preprod.dbo.att_sub_dept
WHERE SUB_DEPT_CD NOT LIKE 'LR%'
AND END_DATE = '9999-12-31 00:00:00.000'
GROUP BY BE_NAME
HAVING COUNT(DISTINCT SUB_DEPT_CD) > 1
ORDER BY COUNT(DISTINCT SUB_DEPT_CD) DESC

SELECT * FROM edw_preprod.dbo.att_sub_dept
WHERE SUB_DEPT_CD NOT LIKE 'LR%'
AND END_DATE = '9999-12-31 00:00:00.000'
AND BE_NAME = 'Agriculture'
ORDER BY SUB_DEPT_CD

--SELECT TOp 10 * FROM edw_preprod.cognos.att_sub_dept
SELECT * FROM edw_preprod.cognos.att_sub_dept
WHERE SUB_DEPT_CD NOT LIKE 'LR%'
AND END_DATE = '9999-12-31 00:00:00.000'
AND BE_NAME = 'Agriculture'
ORDER BY start_date DESC, SUB_DEPT_CD
*/


