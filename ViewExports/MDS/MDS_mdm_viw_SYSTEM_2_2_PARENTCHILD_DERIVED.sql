CREATE VIEW mdm.[viw_SYSTEM_2_2_PARENTCHILD_DERIVED] AS
SELECT 
     0 AS Parent_ID
    ,ID AS Child_ID
    ,Version_ID AS Version_ID
    ,636 AS DomainAttribute_ID
    ,1 AS ParentVisible
    ,32 AS Entity_ID
    ,'0E6A8B81-A39B-4458-BFC4-E10FC6F5A267' AS Entity_MUID
    ,31 AS NextEntity_ID
    ,'E16233A5-8FBE-41E9-B87A-7C2C88EA0645' AS NextEntity_MUID
    ,636 AS Item_ID
    ,'D9E7A29A-8B63-4125-A70E-EB4960BDE352' AS Item_MUID
    ,1 AS ItemType_ID
    ,0 AS ParentItem_ID
    ,0/*Entity*/ AS ParentItemType_ID
    ,NULL AS ParentEntity_ID
    ,NULL AS ParentEntity_MUID
    ,31 AS NextItem_ID
    ,0 AS NextItemType_ID
    ,Code AS ChildCode
    ,Name AS ChildName
    ,N'ROOT' AS ParentCode
    ,N'' AS ParentName
    ,1/*DBA*/ AS ChildType_ID
    ,2/*Hierarchy*/ AS ParentType_ID
    ,2 AS Level
    ,T.Code AS SortItem
FROM mdm.[viw_SYSTEM_2_32_CHILDATTRIBUTES] AS T 
UNION ALL
SELECT
    priorLevel.ID AS Parent_ID
    ,T.ID AS Child_ID
    ,T.Version_ID AS Version_ID
    ,-1 AS DomainAttribute_ID
    ,1 AS ParentVisible
    ,31 AS Entity_ID
    ,'E16233A5-8FBE-41E9-B87A-7C2C88EA0645' AS Entity_MUID
    ,31 AS NextEntity_ID
    ,'E16233A5-8FBE-41E9-B87A-7C2C88EA0645' AS NextEntity_MUID
    ,31 AS Item_ID
    ,'E16233A5-8FBE-41E9-B87A-7C2C88EA0645' AS Item_MUID
    ,0 AS ItemType_ID
    ,636 AS ParentItem_ID
    ,1 AS ParentItemType_ID
    ,'32' AS ParentEntity_ID
    ,'0E6A8B81-A39B-4458-BFC4-E10FC6F5A267' AS ParentEntity_MUID
    ,31 AS NextItem_ID
    ,0 AS NextItemType_ID
    ,T.Code AS ChildCode
    ,T.Name AS ChildName
    ,priorLevel.[Code] AS ParentCode
    ,priorLevel.[Name] AS ParentName
    ,1/*DBA*/ AS ChildType_ID
    ,1 AS ParentType_ID
    ,1 AS Level
    ,T.Code AS SortItem
FROM mdm.[viw_SYSTEM_2_31_CHILDATTRIBUTES] AS T
INNER JOIN mdm.[viw_SYSTEM_2_32_CHILDATTRIBUTES] AS [priorLevel]
ON      [T].[Broker Group.ID] = [priorLevel].[ID]
    AND [T].Version_ID = [priorLevel].Version_ID
