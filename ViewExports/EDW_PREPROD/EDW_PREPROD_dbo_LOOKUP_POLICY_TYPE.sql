CREATE VIEW dbo.LOOKUP_POLICY_TYPE
AS
    SELECT	DISTINCT
        PLCY_TYPE_NAME COLLATE Latin1_General_CI_AI AS [Policy Type] ,
        PLCY_TYPE_CD COLLATE Latin1_General_CI_AI AS [Policy Type Code] ,
        INWD_OTWD_NAME COLLATE Latin1_General_CI_AI AS [Inward Outward Name] ,
        INWD_OTWD_CD COLLATE Latin1_General_CI_AI AS [Inward Outward Code] ,
        PLCY_PROD_DEPT_NAME COLLATE Latin1_General_CI_AI AS [Product Department Name] ,
        PLCY_PROD_DEPT_CD COLLATE Latin1_General_CI_AI AS [Product Department Code]
FROM    AW_EDW.legacy.map_policy_subset WITH ( NOLOCK )
WHERE   PLCY_TYPE_NAME <> 'Not classified at this level'
        AND INWD_OTWD_NAME <> 'Not classified at this level'
        AND PLCY_PROD_DEPT_NAME <> 'Not classified at this level'

