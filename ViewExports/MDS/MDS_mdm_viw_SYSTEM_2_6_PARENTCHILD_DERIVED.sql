CREATE VIEW mdm.[viw_SYSTEM_2_6_PARENTCHILD_DERIVED] AS
SELECT 
     0 AS Parent_ID
    ,ID AS Child_ID
    ,Version_ID AS Version_ID
    ,1702 AS DomainAttribute_ID
    ,1 AS ParentVisible
    ,11 AS Entity_ID
    ,'D66BFB1B-E4AE-4B76-AAAE-B3DB2CA423F4' AS Entity_MUID
    ,16 AS NextEntity_ID
    ,'E786DD17-152E-494D-81ED-C568399F829F' AS NextEntity_MUID
    ,1702 AS Item_ID
    ,'554265B3-1A83-4240-94F4-AFA742866FBD' AS Item_MUID
    ,1 AS ItemType_ID
    ,0 AS ParentItem_ID
    ,0/*Entity*/ AS ParentItemType_ID
    ,NULL AS ParentEntity_ID
    ,NULL AS ParentEntity_MUID
    ,16 AS NextItem_ID
    ,0 AS NextItemType_ID
    ,Code AS ChildCode
    ,Name AS ChildName
    ,N'ROOT' AS ParentCode
    ,N'' AS ParentName
    ,1/*DBA*/ AS ChildType_ID
    ,2/*Hierarchy*/ AS ParentType_ID
    ,2 AS Level
    ,T.Code AS SortItem
FROM mdm.[viw_SYSTEM_2_11_CHILDATTRIBUTES] AS T 
UNION ALL
SELECT
    priorLevel.ID AS Parent_ID
    ,T.ID AS Child_ID
    ,T.Version_ID AS Version_ID
    ,-1 AS DomainAttribute_ID
    ,1 AS ParentVisible
    ,16 AS Entity_ID
    ,'E786DD17-152E-494D-81ED-C568399F829F' AS Entity_MUID
    ,16 AS NextEntity_ID
    ,'E786DD17-152E-494D-81ED-C568399F829F' AS NextEntity_MUID
    ,16 AS Item_ID
    ,'E786DD17-152E-494D-81ED-C568399F829F' AS Item_MUID
    ,0 AS ItemType_ID
    ,1702 AS ParentItem_ID
    ,1 AS ParentItemType_ID
    ,'11' AS ParentEntity_ID
    ,'D66BFB1B-E4AE-4B76-AAAE-B3DB2CA423F4' AS ParentEntity_MUID
    ,16 AS NextItem_ID
    ,0 AS NextItemType_ID
    ,T.Code AS ChildCode
    ,T.Name AS ChildName
    ,priorLevel.[Code] AS ParentCode
    ,priorLevel.[Name] AS ParentName
    ,1/*DBA*/ AS ChildType_ID
    ,1 AS ParentType_ID
    ,1 AS Level
    ,T.Code AS SortItem
FROM mdm.[viw_SYSTEM_2_16_CHILDATTRIBUTES] AS T
INNER JOIN mdm.[viw_SYSTEM_2_11_CHILDATTRIBUTES] AS [priorLevel]
ON      [T].[Standard Poor.ID] = [priorLevel].[ID]
    AND [T].Version_ID = [priorLevel].Version_ID
