
CREATE VIEW dbo.LOOKUP_POLICY_STATE
AS

SELECT DISTINCT
	RISK_LOC_ST_CD as [State Code],
	BE_NAME as [State Name]
FROM
	edw_preprod.dbo.ATT_RISK_LOC_ST (NOLOCK)
WHERE
	END_DATE = '12/31/9999' and
	RISK_LOC_ST_CD <> 'Not classified at this level' and
	RISK_LOC_ST_CD <> '-9999'

