
CREATE VIEW kalido.att_plcy_type
AS

SELECT
  PolicyTypeCode COLLATE DATABASE_DEFAULT AS be_cd,
  PolicyTypeName COLLATE DATABASE_DEFAULT AS be_name
FROM
  EDW_Staging.genius.POLICYTYPE

-- Vladimir Savchuk 2022/09/28 Added for Openbox
UNION
SELECT
  PolicyTypeCode COLLATE DATABASE_DEFAULT AS be_cd,
  PolicyTypeName COLLATE DATABASE_DEFAULT AS be_name
FROM
  EDW_Staging.openbox.PolicyType
WHERE PolicyTypeCode NOT IN (SELECT PolicyTypeCode FROM EDW_Staging.genius.POLICYTYPE) -- This avoids unecessary Uppercasing in common dimensions


