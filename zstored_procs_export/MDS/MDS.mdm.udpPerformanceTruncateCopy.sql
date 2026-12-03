-- Database: MDS
-- Schema: mdm
-- Procedure: udpPerformanceTruncateCopy

/*
==============================================================================
 Copyright (c) Microsoft Corporation. All Rights Reserved.
==============================================================================
*/
CREATE PROCEDURE mdm.udpPerformanceTruncateCopy
WITH EXECUTE AS 'mds_schema_user'
AS BEGIN

DECLARE @enablePerformanceSetting INT;
SELECT @enablePerformanceSetting = CONVERT(INT, SettingValue) FROM mdm.tblSystemSetting WHERE SettingName = 'PerformanceImprovementEnable';
IF @enablePerformanceSetting = 0
BEGIN
	RETURN;
END

-- Truncate and copy all the temporary tables from the original views 
TRUNCATE TABLE [mdm].[tblviwSystemSecurityRole]

INSERT INTO [mdm].[tblviwSystemSecurityRole]
SELECT * FROM [mdm].[viw_SYSTEM_SECURITY_ROLE_ORIGINAL]

TRUNCATE TABLE  [mdm].[tblviwSystemSecurityUserRole]

INSERT INTO  [mdm].[tblviwSystemSecurityUserRole]
SELECT * FROM  [mdm].[viw_SYSTEM_SECURITY_USER_ROLE_ORIGINAL]

MERGE INTO [mdm].[tblViwSystemSchemaAttributes] T
USING(SELECT * FROM [mdm].[viw_SYSTEM_SCHEMA_ATTRIBUTES_ORIGINAL]) S
ON T.Attribute_ID = S.Attribute_ID
WHEN MATCHED THEN 
  UPDATE SET [Model_ID] = S.[Model_ID]
      ,[Model_MUID] = S.[Model_MUID]
      ,[Model_Name] = S.[Model_Name]
      ,[Entity_ID] = S.[Entity_ID]
      ,[Entity_MUID] = S.[Entity_MUID] 
      ,[Entity_Name] = S.[Entity_Name]
      ,[Attribute_ID] = S.[Attribute_ID]
      ,[Attribute_MUID] = S.[Attribute_MUID]
      ,[Attribute_Name] = S.[Attribute_Name]
      ,[Attribute_Description] = S.[Attribute_Description]
      ,[Attribute_DisplayName] = S.[Attribute_DisplayName]
      ,[Attribute_DisplayWidth] = S.[Attribute_DisplayWidth]
      ,[Attribute_ChangeTrackingGroup] = S.[Attribute_ChangeTrackingGroup]
      ,[Attribute_Column] = S.[Attribute_Column]
      ,[Attribute_IsSystem] = S.[Attribute_IsSystem]
      ,[Attribute_IsReadOnly] = S.[Attribute_IsReadOnly]
      ,[Attribute_IsCode] = S.[Attribute_IsCode]
      ,[Attribute_IsName] = S.[Attribute_IsName]
      ,[Attribute_MemberType_ID] = S.[Attribute_MemberType_ID]
      ,[Attribute_MemberType_Name] = S.[Attribute_MemberType_Name]
      ,[Attribute_Type_ID] = S.[Attribute_Type_ID]
      ,[Attribute_Type_Name] = S.[Attribute_Type_Name] 
      ,[Attribute_DBAEntity_ID] = S.[Attribute_DBAEntity_ID]
      ,[Attribute_DBAEntity_MUID] = S.[Attribute_DBAEntity_MUID]
      ,[Attribute_DBAEntity_Name] = S.[Attribute_DBAEntity_Name]
      ,[Attribute_DBAEntity_IsHierarchyEnabled] = S.[Attribute_DBAEntity_IsHierarchyEnabled]
      ,[FilterParentAttribute_ID] = S.[FilterParentAttribute_ID]
      ,[FilterParentAttribute_MUID] = S.[FilterParentAttribute_MUID]
      ,[FilterParentAttribute_Name] = S.[FilterParentAttribute_Name]
      ,[FilterParentHierarchy_ID] = S.[FilterParentHierarchy_ID]
      ,[FilterParentHierarchy_MUID] = S.[FilterParentHierarchy_MUID]
      ,[FilterParentHierarchy_Name] = S.[FilterParentHierarchy_Name]
      ,[FilterParentHierarchy_LevelNumber] = S.[FilterParentHierarchy_LevelNumber]
      ,[Attribute_DataType_ID] = S.[Attribute_DataType_ID]
      ,[Attribute_DataType_Name] = S.[Attribute_DataType_Name]
      ,[Attribute_DataType_Information] = S.[Attribute_DataType_Information]
      ,[Attribute_DataMask_ID] = S.[Attribute_DataMask_ID]
      ,[Attribute_DataMask_Name] = S.[Attribute_DataMask_Name]
      ,[Entity_PhysicalTableName] = S.[Entity_PhysicalTableName]
      ,[Attribute_SortOrder] = S.[Attribute_SortOrder]
      ,[EnteredUser_ID] = S.[EnteredUser_ID]
      ,[EnteredUser_MUID] = S.[EnteredUser_MUID]
      ,[EnteredUser_UserName] = S.[EnteredUser_UserName]
      ,[EnteredUser_DTM] = S.[EnteredUser_DTM]
      ,[LastChgUser_ID] = S.[LastChgUser_ID]
      ,[LastChgUser_MUID] = S.[LastChgUser_MUID]
      ,[LastChgUser_UserName] = S.[LastChgUser_UserName]
      ,[LastChgUser_DTM] = S.[LastChgUser_DTM]
      ,[Attribute_FullyQualifiedName] = S.[Attribute_FullyQualifiedName]
 
WHEN NOT MATCHED BY SOURCE THEN DELETE
WHEN NOT MATCHED BY TARGET THEN
INSERT ([Model_ID]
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
           ,[Attribute_FullyQualifiedName])
     VALUES
           (S.[Model_ID]
           ,S.[Model_MUID]
           ,S.[Model_Name]
           ,S.[Entity_ID]
           ,S.[Entity_MUID]
           ,S.[Entity_Name]
           ,S.[Attribute_ID]
           ,S.[Attribute_MUID]
           ,S.[Attribute_Name]
           ,S.[Attribute_Description]
           ,S.[Attribute_DisplayName]
           ,S.[Attribute_DisplayWidth]
           ,S.[Attribute_ChangeTrackingGroup]
           ,S.[Attribute_Column]
           ,S.[Attribute_IsSystem]
           ,S.[Attribute_IsReadOnly]
           ,S.[Attribute_IsCode]
           ,S.[Attribute_IsName]
           ,S.[Attribute_MemberType_ID]
           ,S.[Attribute_MemberType_Name]
           ,S.[Attribute_Type_ID]
           ,S.[Attribute_Type_Name]
           ,S.[Attribute_DBAEntity_ID]
           ,S.[Attribute_DBAEntity_MUID]
           ,S.[Attribute_DBAEntity_Name]
           ,S.[Attribute_DBAEntity_IsHierarchyEnabled]
           ,S.[FilterParentAttribute_ID]
           ,S.[FilterParentAttribute_MUID]
           ,S.[FilterParentAttribute_Name]
           ,S.[FilterParentHierarchy_ID]
           ,S.[FilterParentHierarchy_MUID]
           ,S.[FilterParentHierarchy_Name]
           ,S.[FilterParentHierarchy_LevelNumber]
           ,S.[Attribute_DataType_ID]
           ,S.[Attribute_DataType_Name]
           ,S.[Attribute_DataType_Information]
           ,S.[Attribute_DataMask_ID]
           ,S.[Attribute_DataMask_Name]
           ,S.[Entity_PhysicalTableName]
           ,S.[Attribute_SortOrder]
           ,S.[EnteredUser_ID]
           ,S.[EnteredUser_MUID]
           ,S.[EnteredUser_UserName]
           ,S.[EnteredUser_DTM]
           ,S.[LastChgUser_ID]
           ,S.[LastChgUser_MUID]
           ,S.[LastChgUser_UserName]
           ,S.[LastChgUser_DTM]
           ,S.[Attribute_FullyQualifiedName]);

TRUNCATE TABLE [mdm].[tblviwSystemSecurityUserMemberType]

INSERT INTO [mdm].[tblviwSystemSecurityUserMemberType]
SELECT * FROM [mdm].[viw_SYSTEM_SECURITY_USER_MEMBERTYPE_ORIGINAL]

TRUNCATE TABLE [mdm].[tblviwSystemSecurityUserAttribute]

INSERT INTO [mdm].[tblviwSystemSecurityUserAttribute]
SELECT * FROM [mdm].[viw_SYSTEM_SECURITY_USER_ATTRIBUTE_ORIGINAL]

END --proc