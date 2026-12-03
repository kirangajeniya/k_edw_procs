CREATE VIEW dbo.LOOKUP_POLICY_BRANCH_GRP_BRANCH
AS
    SELECT	DISTINCT
        BRCH_GRP COLLATE Latin1_General_CI_AI AS [Branch Group] ,
        BRCH_GRP_NAME COLLATE Latin1_General_CI_AI AS [Branch Group Name] ,
        BRANCH COLLATE Latin1_General_CI_AI AS BRANCH_BE ,
        BRCHGRP_CD COLLATE Latin1_General_CI_AI AS [Branch Group Code] ,
        BRANCH_NAME COLLATE Latin1_General_CI_AI AS [Branch Name] ,
        BRANCH_CD COLLATE Latin1_General_CI_AI AS [Branch Code]
FROM    AW_EDW.legacy.map_policy_subset WITH ( NOLOCK )
WHERE   BRANCH_NAME <> 'Not classified at this level'
        AND BRCH_GRP_NAME <> 'Not classified at this level'
		AND NOT ((BRCH_GRP = '46242936' AND BRANCH = '118107967')
				OR (BRCH_GRP = '46242936' AND BRANCH = '7023944'))


