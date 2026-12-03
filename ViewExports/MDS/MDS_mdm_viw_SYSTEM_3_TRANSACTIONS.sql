
        CREATE VIEW [mdm].[viw_SYSTEM_3_TRANSACTIONS]
        AS
        SELECT
            T.ID,
            M.ID as Model_ID,
            M.Name as Model_Name,
            M.MUID as Model_MUID,
            T.Version_ID as Version_ID,
            MV.Name as Version_Name,
            MV.MUID as Version_MUID,
            T.TransactionType_ID as TransactionType_ID,
            CASE WHEN H.Name IS NULL THEN N'' ELSE H.Name END [Explicit Hierarchy],
            T.Hierarchy_ID as [ExplicitHierarchy_ID],
            H.MUID as [ExplicitHierarchy_MUID],
            CASE WHEN E.Name IS NULL THEN N'' ELSE E.Name END as Entity,
            T.Entity_ID as Entity_ID,
            E.MUID as Entity_MUID,
            CASE WHEN A.Name IS NULL THEN N'' ELSE A.Name END as Attribute,
            T.Attribute_ID as Attribute_ID,
            A.MUID as Attribute_MUID,
            T.Member_ID as [Member_ID],
            T.Member_MUID as [Member_MUID],
            CASE WHEN T.MemberCode IS NULL THEN N'' ELSE T.MemberCode END as [Member Code],
            T.MemberType_ID AS MemberType_ID,
            CASE WHEN T.OldCode IS NULL THEN N'' ELSE T.OldCode END as [Prior Value],
            CASE WHEN T.NewCode IS NULL THEN N'' ELSE T.NewCode END as [New Value],
            CASE WHEN T.EnterDTM IS NULL THEN N'' ELSE T.EnterDTM END as [Date Time],
            U.UserName as [User Name],
            T.EnterUserID AS [User ID],
            U.MUID as [User_MUID]
        FROM
                        mdm.[tbl_3_TR] T
            LEFT JOIN   mdm.tblModelVersion MV ON T.Version_ID = MV.ID
            LEFT JOIN   mdm.tblModel M ON M.ID = MV.Model_ID
            LEFT JOIN   mdm.tblHierarchy H ON T.Hierarchy_ID = H.ID
            LEFT JOIN   mdm.tblEntity E ON T.Entity_ID = E.ID
            LEFT JOIN   mdm.tblAttribute A ON T.Attribute_ID = A.ID
            LEFT JOIN   mdm.tblUser U ON T.EnterUserID = U.ID
        
