-- Database: MDS
-- Schema: mdm
-- Procedure: udpPerformanceToggleSwitch

/*
==============================================================================
 Copyright (c) Microsoft Corporation. All Rights Reserved.
==============================================================================
*/
CREATE PROCEDURE [mdm].[udpPerformanceToggleSwitch]
WITH EXECUTE AS 'mds_schema_user'
AS BEGIN 
    DECLARE @AlterViewSQL NVARCHAR(MAX) = N'';
    DECLARE @enablePerformanceSetting INT;
	SELECT @enablePerformanceSetting = CONVERT(INT, SettingValue) FROM mdm.tblSystemSetting WHERE SettingName = 'PerformanceImprovementEnable';
	IF @enablePerformanceSetting = 0
	BEGIN
        -- Disable performance change.
        BEGIN TRANSACTION
        BEGIN TRY
        	-- [mdm].[viw_SYSTEM_SECURITY_USER_ROLE]
			SET @AlterViewSQL = N'
			ALTER VIEW [mdm].[viw_SYSTEM_SECURITY_USER_ROLE]
			AS
			SELECT
				 [User_ID]
				,[Role_ID]
				,[IsUserGroupAssignment]
			FROM [mdm].[viw_SYSTEM_SECURITY_USER_ROLE_ORIGINAL]';
			EXEC sp_executesql @AlterViewSQL;

			--[mdm].[viw_SYSTEM_SECURITY_USER_MEMBERTYPE]
			SET @AlterViewSQL = N'
			ALTER VIEW [mdm].[viw_SYSTEM_SECURITY_USER_MEMBERTYPE]
			AS
			SELECT
				[User_ID]
				,[IsAdmin]
				,[IsSyncTarget]
				,[Entity_ID]
				,[ID]
				,[Privilege_ID]
				,[AccessPermission]
			FROM [mdm].[viw_SYSTEM_SECURITY_USER_MEMBERTYPE_ORIGINAL]';
			EXEC sp_executesql @AlterViewSQL;

			-- [mdm].[viw_SYSTEM_SECURITY_USER_ATTRIBUTE]
			SET @AlterViewSQL = N'
			ALTER VIEW [mdm].[viw_SYSTEM_SECURITY_USER_ATTRIBUTE]
			AS
			SELECT 
				[User_ID]
				,[IsAdmin]
				,[ID]
				,[Privilege_ID]
				,[AccessPermission]
			FROM  
			[mdm].[viw_SYSTEM_SECURITY_USER_ATTRIBUTE_ORIGINAL]'
			EXEC sp_executesql @AlterViewSQL;

			-- [mdm].[viw_SYSTEM_SECURITY_ROLE]
			SET @AlterViewSQL = N'
			ALTER VIEW [mdm].[viw_SYSTEM_SECURITY_ROLE]
			AS
			SELECT
				[Role_ID]
				,[Model_ID]
				,[Model_PrivilegeID]
				,[Model_AccessPermission]
				,[Model_IsExplicit]
				,[Entity_ID]
				,[Entity_PrivilegeID]
				,[Entity_AccessPermission]
				,[Entity_IsExplicit]
				,[MemberType_ID]
				,[MemberType_PrivilegeID]
				,[MemberType_AccessPermission]
				,[MemberType_IsExplicit]
				,[Attribute_ID]
				,[Attribute_PrivilegeID]
				,[Attribute_AccessPermission]
				,[Attribute_IsExplicit]
			FROM
			   [mdm].[viw_SYSTEM_SECURITY_ROLE_ORIGINAL]';
			EXEC sp_executesql @AlterViewSQL;

			-- [mdm].[viw_SYSTEM_SCHEMA_ATTRIBUTES]
			SET @AlterViewSQL = N'
			ALTER VIEW [mdm].[viw_SYSTEM_SCHEMA_ATTRIBUTES]
			AS
			SELECT
				[Model_ID]
				,[Model_MUID]
				,[Model_Name]
				,[Entity_ID]
				,[Entity_MUID]
				,[Entity_Name]
				,[Attribute_ID]
				,[Attribute_MUID]
				,[Attribute_Name]
				,[Attribute_Description]
				,[Attribute_DisplayName]
				,[Attribute_DisplayWidth]
				,[Attribute_ChangeTrackingGroup]
				,[Attribute_Column]
				,[Attribute_IsSystem]
				,[Attribute_IsReadOnly]
				,[Attribute_IsCode]
				,[Attribute_IsName]
				,[Attribute_MemberType_ID]
				,[Attribute_MemberType_Name]
				,[Attribute_Type_ID]
				,[Attribute_Type_Name]
				,[Attribute_DBAEntity_ID]
				,[Attribute_DBAEntity_MUID]
				,[Attribute_DBAEntity_Name]
				,[Attribute_DBAEntity_IsHierarchyEnabled]
				,[FilterParentAttribute_ID]
				,[FilterParentAttribute_MUID]
				,[FilterParentAttribute_Name]
				,[FilterParentHierarchy_ID]
				,[FilterParentHierarchy_MUID]
				,[FilterParentHierarchy_Name]
				,[FilterParentHierarchy_LevelNumber]
				,[Attribute_DataType_ID]
				,[Attribute_DataType_Name]
				,[Attribute_DataType_Information]
				,[Attribute_DataMask_ID]
				,[Attribute_DataMask_Name]
				,[Entity_PhysicalTableName]
				,[Attribute_SortOrder]
				,[EnteredUser_ID]
				,[EnteredUser_MUID]
				,[EnteredUser_UserName]
				,[EnteredUser_DTM]
				,[LastChgUser_ID]
				,[LastChgUser_MUID]
				,[LastChgUser_UserName]
				,[LastChgUser_DTM]
				,[Attribute_FullyQualifiedName]
			FROM [mdm].[viw_SYSTEM_SCHEMA_ATTRIBUTES_ORIGINAL]';
			EXEC sp_executesql @AlterViewSQL;
            
            -- Remove all data to save space. 
		    TRUNCATE TABLE [mdm].[tblviwSystemSecurityRole];
            TRUNCATE TABLE [mdm].[tblviwSystemSecurityUserRole];
            TRUNCATE TABLE [mdm].[tblViwSystemSchemaAttributes];
            TRUNCATE TABLE [mdm].[tblviwSystemSecurityUserMemberType];
            TRUNCATE TABLE [mdm].[tblviwSystemSecurityUserAttribute];

        COMMIT TRANSACTION
        END TRY
        BEGIN CATCH
            ROLLBACK TRANSACTION
        END CATCH
	END
    ELSE
    BEGIN
        -- Enable performance change.
        BEGIN TRANSACTION
        BEGIN TRY
            -- [mdm].[viw_SYSTEM_SECURITY_USER_ROLE]
			SET @AlterViewSQL = N'
			ALTER VIEW [mdm].[viw_SYSTEM_SECURITY_USER_ROLE]
			AS
			SELECT
				 [User_ID]
				,[Role_ID]
				,[IsUserGroupAssignment]
			FROM [mdm].[tblviwSystemSecurityUserRole]';
			EXEC sp_executesql @AlterViewSQL;

			--[mdm].[viw_SYSTEM_SECURITY_USER_MEMBERTYPE]
			SET @AlterViewSQL = N'
			ALTER VIEW [mdm].[viw_SYSTEM_SECURITY_USER_MEMBERTYPE]
			AS
			SELECT
				[User_ID]
				,[IsAdmin]
				,[IsSyncTarget]
				,[Entity_ID]
				,[ID]
				,[Privilege_ID]
				,[AccessPermission]
			FROM [mdm].[tblviwSystemSecurityUserMemberType]';
			EXEC sp_executesql @AlterViewSQL;

			--[mdm].[viw_SYSTEM_SECURITY_USER_ATTRIBUTE]
			SET @AlterViewSQL = N'
			ALTER VIEW [mdm].[viw_SYSTEM_SECURITY_USER_ATTRIBUTE]
			AS
			SELECT 
				[User_ID]
				,[IsAdmin]
				,[ID]
				,[Privilege_ID]
				,[AccessPermission]
			FROM  
			[mdm].[tblviwSystemSecurityUserAttribute]';
			EXEC sp_executesql @AlterViewSQL;

			-- [mdm].[viw_SYSTEM_SECURITY_ROLE]
			SET @AlterViewSQL = N'
			ALTER VIEW [mdm].[viw_SYSTEM_SECURITY_ROLE]
			AS
			SELECT
				[Role_ID]
				,[Model_ID]
				,[Model_PrivilegeID]
				,[Model_AccessPermission]
				,[Model_IsExplicit]
				,[Entity_ID]
				,[Entity_PrivilegeID]
				,[Entity_AccessPermission]
				,[Entity_IsExplicit]
				,[MemberType_ID]
				,[MemberType_PrivilegeID]
				,[MemberType_AccessPermission]
				,[MemberType_IsExplicit]
				,[Attribute_ID]
				,[Attribute_PrivilegeID]
				,[Attribute_AccessPermission]
				,[Attribute_IsExplicit]
			FROM
			   [mdm].[tblviwSystemSecurityRole]';
			EXEC sp_executesql @AlterViewSQL;

			-- [mdm].[viw_SYSTEM_SCHEMA_ATTRIBUTES]
			SET @AlterViewSQL = N'
			ALTER VIEW [mdm].[viw_SYSTEM_SCHEMA_ATTRIBUTES]
			AS
			SELECT
				[Model_ID]
				,[Model_MUID]
				,[Model_Name]
				,[Entity_ID]
				,[Entity_MUID]
				,[Entity_Name]
				,[Attribute_ID]
				,[Attribute_MUID]
				,[Attribute_Name]
				,[Attribute_Description]
				,[Attribute_DisplayName]
				,[Attribute_DisplayWidth]
				,[Attribute_ChangeTrackingGroup]
				,[Attribute_Column]
				,[Attribute_IsSystem]
				,[Attribute_IsReadOnly]
				,[Attribute_IsCode]
				,[Attribute_IsName]
				,[Attribute_MemberType_ID]
				,[Attribute_MemberType_Name]
				,[Attribute_Type_ID]
				,[Attribute_Type_Name]
				,[Attribute_DBAEntity_ID]
				,[Attribute_DBAEntity_MUID]
				,[Attribute_DBAEntity_Name]
				,[Attribute_DBAEntity_IsHierarchyEnabled]
				,[FilterParentAttribute_ID]
				,[FilterParentAttribute_MUID]
				,[FilterParentAttribute_Name]
				,[FilterParentHierarchy_ID]
				,[FilterParentHierarchy_MUID]
				,[FilterParentHierarchy_Name]
				,[FilterParentHierarchy_LevelNumber]
				,[Attribute_DataType_ID]
				,[Attribute_DataType_Name]
				,[Attribute_DataType_Information]
				,[Attribute_DataMask_ID]
				,[Attribute_DataMask_Name]
				,[Entity_PhysicalTableName]
				,[Attribute_SortOrder]
				,[EnteredUser_ID]
				,[EnteredUser_MUID]
				,[EnteredUser_UserName]
				,[EnteredUser_DTM]
				,[LastChgUser_ID]
				,[LastChgUser_MUID]
				,[LastChgUser_UserName]
				,[LastChgUser_DTM]
				,[Attribute_FullyQualifiedName]
			FROM [mdm].[tblViwSystemSchemaAttributes]';
			EXEC sp_executesql @AlterViewSQL;

            -- Rebulid table to sync data. 
            EXEC [mdm].[udpPerformanceTruncateCopy];
            COMMIT TRANSACTION
        END TRY
        BEGIN CATCH
            ROLLBACK TRANSACTION
        END CATCH
    END

END