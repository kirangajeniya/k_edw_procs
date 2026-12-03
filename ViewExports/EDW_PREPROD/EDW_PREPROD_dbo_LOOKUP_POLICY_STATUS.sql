
CREATE VIEW dbo.LOOKUP_POLICY_STATUS
AS


SELECT	DISTINCT
	BE_ID as [STATUS_BE], 
	BE_NAME as [Policy Status], 
	PLCY_STAT_CD as [Policy Status Code]
FROM
	edw_preprod.dbo.ATT_PLCY_STAT (NOLOCK)
WHERE
	END_DATE = '12/31/9999' and
	BE_NAME <> 'Not classified at this level'


