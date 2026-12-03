CREATE VIEW mdm.[viw_SYSTEM_2_147_PARENTATTRIBUTES_HISTORY_EXP]
            /*WITH ENCRYPTION*/ AS
            SELECT 
                 T.*
                ,PDL.Status_ID AS [Parent_Status_ID]
                ,PDL.Parent_Code AS [Parent_Code]
                ,PDL.Parent_Name AS [Parent_Name]
                ,PDL.Hierarchy_MUID AS [Parent_HierarchyMuid]
                ,PDL.Hierarchy_Name AS [Parent_HierarchyName]
                ,PDL.Hierarchy_ID AS [Parent_HierarchyId]
                ,PDL.Child_SortOrder AS [Child_SortOrder]
                ,PDL.[LastChgTS] AS [Parent_LastChgTS]

                --Auditing columns (Creation)
                ,PDL.[EnterDTM] AS [Parent_EnterDTM]
                ,PDL.[EnterUserID] AS [Parent_EnterUserID]
                ,PDL.[EnterUserName] AS [Parent_EnterUserName]
                ,PDL.[EnterUserMuid] AS [Parent_EnterUserMuid]

                --Auditing columns (Updates)
                ,PDL.[LastChgDTM] AS [Parent_LastChgDTM]
                ,PDL.[LastChgUserID] AS [Parent_LastChgUserID]
                ,PDL.[LastChgUserName] AS [Parent_LastChgUserName]
                ,PDL.[LastChgUserMuid] AS [Parent_LastChgUserMuid]
                ,NULL AS [Collection_Status_ID]
                ,NULL AS Collection_Code
                ,NULL AS Collection_Name
                ,NULL AS Collection_SortOrder
                ,NULL AS Collection_Weight
                ,NULL AS [Collection_LastChgTS]

                --Auditing columns (Creation)
                ,NULL AS [Collection_EnterDTM]
                ,NULL AS [Collection_EnterUserID]
                ,NULL AS [Collection_EnterUserName]
                ,NULL AS [Collection_EnterUserMuid]

                --Auditing columns (Updates)
                ,NULL AS [Collection_LastChgDTM]
                ,NULL AS [Collection_LastChgUserID]
                ,NULL AS [Collection_LastChgUserName]
                ,NULL AS [Collection_LastChgUserMuid]
            FROM 
                mdm.[viw_SYSTEM_2_147_PARENTATTRIBUTES] AS T
            OUTER APPLY (
                SELECT *
                FROM mdm.[viw_SYSTEM_2_147_PARENTCHILD_HISTORY]
                WHERE 
                    Version_ID = T.Version_ID AND 
                    T.ID =  Child_HP_ID  AND 
                    ChildType_ID = 2
                --FOR XML PATH (N'Parent'), ELEMENTS, TYPE
            ) AS PDL --PDL(XmlColumn);
