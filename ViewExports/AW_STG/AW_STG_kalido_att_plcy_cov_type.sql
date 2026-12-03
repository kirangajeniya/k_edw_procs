
CREATE VIEW kalido.att_plcy_cov_type
AS

SELECT
  PolicyCoverageTypeCode COLLATE DATABASE_DEFAULT AS be_cd,
  PolicyCoverageTypeName COLLATE DATABASE_DEFAULT AS be_name
FROM
  edw_staging.genius.POLICYCOVERAGETYPE
    
-- Vladimir Savchuk 2022/09/27 Added for Openbox
UNION
SELECT
  -- BE CAREFUL - GENIUS USES be_cd as be_name, be_name as be_cd - we have to do the same
  PolicyCoverageTypeName COLLATE DATABASE_DEFAULT AS be_cd,
  PolicyCoverageTypeCode COLLATE DATABASE_DEFAULT AS be_name
FROM
  EDW_Staging.openbox.PolicyCoverageType


