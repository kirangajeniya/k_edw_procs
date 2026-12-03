
--SELECT * FROM [kalido].[att_rpt_off]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_rpt_off] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_rpt_off]
AS

--Openbox
SELECT
       RPT_OFF_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,RPT_OFF_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.openbox.ReportingOffice

UNION

--TIRS
SELECT
       RPT_OFF_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,RPT_OFF_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.reportingOffice



