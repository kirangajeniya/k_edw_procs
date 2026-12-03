
--SELECT * FROM [kalido].[att_expos_terr]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_expos_terr] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD


--att_expos_terr is essentially a duplicate of att_expos but with different be_ids... Retaining it to avoid breaking anything.
CREATE VIEW [kalido].[att_expos_terr]
AS

--Openbox
SELECT
       CountryCode COLLATE DATABASE_DEFAULT AS BE_CD
      ,CountryName COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.[openbox].[DomicileCountry]

UNION

--TIRS
SELECT
       EXPOS_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,EXPOS_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.exposureTerritories



