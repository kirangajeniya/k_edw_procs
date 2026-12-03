
CREATE VIEW dbo.LOOKUP_POLICY_COVERAGE_TYPE
AS

SELECT	DISTINCT
	BE_ID as COVTYPE_BE,
	BE_NAME as [Policy Coverage Type Name], 
	PLCY_COV_TYPE_CD as [Policy Coverage Type Code]
FROM
	edw_preprod.dbo.ATT_PLCY_COV_TYPE (NOLOCK)
WHERE
	END_DATE = '12/31/9999' and
	BE_NAME <> 'Not classified at this level'

