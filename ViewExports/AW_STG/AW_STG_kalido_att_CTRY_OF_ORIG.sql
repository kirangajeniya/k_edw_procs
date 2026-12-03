
CREATE VIEW kalido.att_CTRY_OF_ORIG
AS

SELECT
  CountryOfOriginCode COLLATE DATABASE_DEFAULT AS be_cd,
  CountryOfOriginName COLLATE DATABASE_DEFAULT AS be_name
FROM
  EDW_Staging.genius.CountryOfOrigin

-- Vladimir Savchuk 2022/09/28 Added for Openbox
UNION
SELECT
  CountryOfOriginCode COLLATE DATABASE_DEFAULT AS be_cd,
  CountryOfOriginName COLLATE DATABASE_DEFAULT AS be_name
FROM
  EDW_Staging.openbox.CountryOfOrigin
  WHERE CountryOfOriginCode COLLATE DATABASE_DEFAULT NOT IN (SELECT CountryOfOriginCode FROM EDW_Staging.genius.CountryOfOrigin)


