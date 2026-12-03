
--SELECT * FROM [AW_STG].[kalido].[att_ctry]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_ctry] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD


--att_ctry is essentially a duplicate of att_expos but with different be_ids... Retaining it to avoid breaking anything.
CREATE VIEW [kalido].[att_ctry]
AS

--Openbox
SELECT
       CountryCode COLLATE DATABASE_DEFAULT AS BE_CD
      ,CountryName COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.openbox.DomicileCountry

UNION ALL 

--TIRS
SELECT
       CTRY_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,CTRY_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.countries



