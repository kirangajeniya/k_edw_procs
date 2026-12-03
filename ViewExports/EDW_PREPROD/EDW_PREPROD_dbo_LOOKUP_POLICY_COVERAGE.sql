
CREATE VIEW dbo.LOOKUP_POLICY_COVERAGE
AS

SELECT 
DISTINCT 
KTCTLN COLLATE SQL_Latin1_General_CP1_CI_AS AS CoverageName, 
COCTCO COLLATE SQL_Latin1_General_CP1_CI_AS AS CoverageCode
FROM         aw_src.genius.ZUCODF00_Coverage zuco INNER JOIN
                      aw_src.genius.ZHKTDF00_CoverageType zhkt ON zuco.COCTCO = ZHKT.KTCTCO 

