
--SELECT * FROM [kalido].[att_company_domicile]
--SELECT BE_CD, COUNT(*) FROM [kalido].[att_company_domicile] GROUP BY BE_CD HAVING COUNT(*) > 1 ORDER BY BE_CD

CREATE VIEW [kalido].[att_company_domicile]
AS
--Openbox

SELECT
       CountryCode COLLATE DATABASE_DEFAULT AS BE_CD
      ,CountryName COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.[openbox].[DomicileCountry]


UNION

SELECT
       CTRY_CD COLLATE DATABASE_DEFAULT AS BE_CD
      ,CTRY_NAME COLLATE DATABASE_DEFAULT AS BE_NAME
FROM edw_staging.tirs.countries



