
CREATE VIEW kalido.att_masterclass1
AS

SELECT
  DEPT_CD COLLATE DATABASE_DEFAULT AS be_cd,
  DEPT_NAME COLLATE DATABASE_DEFAULT AS be_name
FROM
  edw_staging.genius.department

-- Vladimir Savchuk 2022/09/27 Added for Openbox
UNION
SELECT
  DEPT_CD COLLATE DATABASE_DEFAULT AS be_cd,
  DEPT_NAME COLLATE DATABASE_DEFAULT AS be_name
FROM
  EDW_Staging.openbox.Department
WHERE DEPT_CD NOT IN(SELECT DEPT_CD FROM edw_staging.genius.department) -- This avoids unecessary Uppercasing in common dimensions
  

