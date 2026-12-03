CREATE VIEW dbo.LOOKUP_POLICY_PROD_GRP_LOB
AS
    SELECT	DISTINCT
        PROD_GRP_NAME COLLATE Latin1_General_CI_AI AS [Product Group Name] ,
        PROD_GRP_CD COLLATE Latin1_General_CI_AI AS [Product Group Code] ,
        PLCY_LOB_NAME COLLATE Latin1_General_CI_AI AS LOB ,
        PLCY_LOB_CD COLLATE Latin1_General_CI_AI AS [LOB Code]
FROM    AW_EDW.legacy.map_policy_subset WITH ( NOLOCK )
WHERE   PROD_GRP_NAME <> 'Not classified at this level'
        AND PLCY_LOB_NAME <> 'Not classified at this level'	

