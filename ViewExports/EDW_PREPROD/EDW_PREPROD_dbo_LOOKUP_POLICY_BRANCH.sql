
CREATE VIEW dbo.LOOKUP_POLICY_BRANCH
AS


            SELECT	DISTINCT
                    BE_ID AS BRANCH_BE ,
                    BE_NAME AS [Branch Name] ,
                    BRANCH_CD AS [Branch Code]
            FROM    edw_preprod.dbo.ATT_BRANCH (NOLOCK)
            WHERE   END_DATE = '12/31/9999'
                    AND BE_NAME <> 'Not classified at this level'

