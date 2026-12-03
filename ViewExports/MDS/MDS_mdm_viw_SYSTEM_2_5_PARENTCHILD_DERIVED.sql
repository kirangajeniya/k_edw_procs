CREATE VIEW mdm.[viw_SYSTEM_2_5_PARENTCHILD_DERIVED] AS
SELECT 
     0 AS Parent_ID
    ,ID AS Child_ID
    ,Version_ID AS Version_ID
    ,640 AS DomainAttribute_ID
    ,1 AS ParentVisible
    ,34 AS Entity_ID
    ,'9F7A4B5F-8AB6-4D21-B519-1804F71E6192' AS Entity_MUID
    ,36 AS NextEntity_ID
    ,'A604FEEC-A4C3-4852-A543-5D229378A8F9' AS NextEntity_MUID
    ,640 AS Item_ID
    ,'F6553DB4-B1FE-4023-9957-5DB4A51ABA7B' AS Item_MUID
    ,1 AS ItemType_ID
    ,0 AS ParentItem_ID
    ,0/*Entity*/ AS ParentItemType_ID
    ,NULL AS ParentEntity_ID
    ,NULL AS ParentEntity_MUID
    ,36 AS NextItem_ID
    ,0 AS NextItemType_ID
    ,Code AS ChildCode
    ,Name AS ChildName
    ,N'ROOT' AS ParentCode
    ,N'' AS ParentName
    ,1/*DBA*/ AS ChildType_ID
    ,2/*Hierarchy*/ AS ParentType_ID
    ,2 AS Level
    ,T.Code AS SortItem
FROM mdm.[viw_SYSTEM_2_34_CHILDATTRIBUTES] AS T 
UNION ALL
SELECT
    priorLevel.ID AS Parent_ID
    ,T.ID AS Child_ID
    ,T.Version_ID AS Version_ID
    ,-1 AS DomainAttribute_ID
    ,1 AS ParentVisible
    ,36 AS Entity_ID
    ,'A604FEEC-A4C3-4852-A543-5D229378A8F9' AS Entity_MUID
    ,36 AS NextEntity_ID
    ,'A604FEEC-A4C3-4852-A543-5D229378A8F9' AS NextEntity_MUID
    ,36 AS Item_ID
    ,'A604FEEC-A4C3-4852-A543-5D229378A8F9' AS Item_MUID
    ,0 AS ItemType_ID
    ,640 AS ParentItem_ID
    ,1 AS ParentItemType_ID
    ,'34' AS ParentEntity_ID
    ,'9F7A4B5F-8AB6-4D21-B519-1804F71E6192' AS ParentEntity_MUID
    ,36 AS NextItem_ID
    ,0 AS NextItemType_ID
    ,T.Code AS ChildCode
    ,T.Name AS ChildName
    ,priorLevel.[Code] AS ParentCode
    ,priorLevel.[Name] AS ParentName
    ,1/*DBA*/ AS ChildType_ID
    ,1 AS ParentType_ID
    ,1 AS Level
    ,T.Code AS SortItem
FROM mdm.[viw_SYSTEM_2_36_CHILDATTRIBUTES] AS T
INNER JOIN mdm.[viw_SYSTEM_2_34_CHILDATTRIBUTES] AS [priorLevel]
ON      [T].[Business Development Area.ID] = [priorLevel].[ID]
    AND [T].Version_ID = [priorLevel].Version_ID
