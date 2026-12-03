CREATE VIEW mdm.[viw_SYSTEM_2_129_CHILDATTRIBUTES_HISTORY_EXP]
            /*WITH ENCRYPTION*/ AS
            SELECT 
                 T.*
                ,NULL AS [Parent_Status_ID]
                ,NULL AS [Parent_Code]
                ,NULL AS [Parent_Name]
                ,NULL AS [Parent_HierarchyMuid]
                ,NULL AS [Parent_HierarchyName]
                ,NULL AS [Parent_HierarchyId]
                ,NULL AS [Child_SortOrder]
                ,NULL AS [Parent_LastChgTS]

                --Auditing columns (Creation)
                ,NULL AS [Parent_EnterDTM]
                ,NULL AS [Parent_EnterUserID]
                ,NULL AS [Parent_EnterUserName]
                ,NULL AS [Parent_EnterUserMuid]

                --Auditing columns (Updates)
                ,NULL AS [Parent_LastChgDTM]
                ,NULL AS [Parent_LastChgUserID]
                ,NULL AS [Parent_LastChgUserName]
                ,NULL AS [Parent_LastChgUserMuid]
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
                mdm.[viw_SYSTEM_2_129_CHILDATTRIBUTES] AS T
