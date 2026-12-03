CREATE VIEW mdm.[viw_SYSTEM_2_1_PARENTCHILD_DERIVED] AS
SELECT 
     0 AS Parent_ID
    ,ID AS Child_ID
    ,Version_ID AS Version_ID
    ,500 AS DomainAttribute_ID
    ,1 AS ParentVisible
    ,25 AS Entity_ID
    ,'40DF41CE-5A08-438B-8620-0BCAA47C9B7B' AS Entity_MUID
    ,9 AS NextEntity_ID
    ,'7BFF53DF-D9C0-475B-A619-85FD51CCA8C6' AS NextEntity_MUID
    ,500 AS Item_ID
    ,'B2354618-1934-43FF-B6BF-EAADDE299C7E' AS Item_MUID
    ,1 AS ItemType_ID
    ,0 AS ParentItem_ID
    ,0/*Entity*/ AS ParentItemType_ID
    ,NULL AS ParentEntity_ID
    ,NULL AS ParentEntity_MUID
    ,9 AS NextItem_ID
    ,0 AS NextItemType_ID
    ,Code AS ChildCode
    ,Name AS ChildName
    ,N'ROOT' AS ParentCode
    ,N'' AS ParentName
    ,1/*DBA*/ AS ChildType_ID
    ,2/*Hierarchy*/ AS ParentType_ID
    ,2 AS Level
    ,T.Code AS SortItem
FROM mdm.[viw_SYSTEM_2_25_CHILDATTRIBUTES] AS T 
UNION ALL
SELECT
    priorLevel.ID AS Parent_ID
    ,T.ID AS Child_ID
    ,T.Version_ID AS Version_ID
    ,-1 AS DomainAttribute_ID
    ,1 AS ParentVisible
    ,9 AS Entity_ID
    ,'7BFF53DF-D9C0-475B-A619-85FD51CCA8C6' AS Entity_MUID
    ,9 AS NextEntity_ID
    ,'7BFF53DF-D9C0-475B-A619-85FD51CCA8C6' AS NextEntity_MUID
    ,9 AS Item_ID
    ,'7BFF53DF-D9C0-475B-A619-85FD51CCA8C6' AS Item_MUID
    ,0 AS ItemType_ID
    ,500 AS ParentItem_ID
    ,1 AS ParentItemType_ID
    ,'25' AS ParentEntity_ID
    ,'40DF41CE-5A08-438B-8620-0BCAA47C9B7B' AS ParentEntity_MUID
    ,9 AS NextItem_ID
    ,0 AS NextItemType_ID
    ,T.Code AS ChildCode
    ,T.Name AS ChildName
    ,priorLevel.[Code] AS ParentCode
    ,priorLevel.[Name] AS ParentName
    ,1/*DBA*/ AS ChildType_ID
    ,1 AS ParentType_ID
    ,1 AS Level
    ,T.Code AS SortItem
FROM mdm.[viw_SYSTEM_2_9_CHILDATTRIBUTES] AS T
INNER JOIN mdm.[viw_SYSTEM_2_25_CHILDATTRIBUTES] AS [priorLevel]
ON      [T].[T9 Property Casualty Split.ID] = [priorLevel].[ID]
    AND [T].Version_ID = [priorLevel].Version_ID
