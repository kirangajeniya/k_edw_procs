
CREATE VIEW dbo.LOOKUP_POLICY_LOB
AS

SELECT	DISTINCT 
	BE_ID as LOB_BE,
	BE_NAME as LOB, 
	PLCY_LOB_CD as [LOB Code]
FROM
	edw_preprod.dbo.ATT_PLCY_LOB (NOLOCK)
WHERE
	END_DATE = '12/31/9999' and
	BE_NAME <> 'Not classified at this level'

