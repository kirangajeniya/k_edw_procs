
CREATE VIEW dbo.LOOKUP_POLICY_PROD_GRP
AS

SELECT	DISTINCT
	BE_NAME as [Product Group Name], 
	PLCY_PROD_GRP_CD as [Product Group Code]
FROM
	edw_preprod.dbo.ATT_PLCY_PROD_GRP (NOLOCK)
WHERE
	END_DATE = '12/31/9999' and
	BE_NAME <> 'Not classified at this level' 

