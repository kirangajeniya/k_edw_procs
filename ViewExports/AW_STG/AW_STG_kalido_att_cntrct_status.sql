
--SELECT * FROM [kalido].[att_cntrct_status]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_cntrct_status] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_cntrct_status]
AS

--Openbox
SELECT
       CNTRCT_STATUS_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,CNTRCT_STATUS_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.openbox.ContractStatus

/*
UNION ALL

SELECT DISTINCT UPPER(LEFT(status,1)) AS BE_CD
, UPPER(LEFT(status,1))+LOWER(SUBSTRING(status,2,LEN(status))) AS BE_NAME
FROM aw_src.tirs.treaties
*/


