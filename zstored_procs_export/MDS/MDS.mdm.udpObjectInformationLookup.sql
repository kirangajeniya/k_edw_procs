-- Database: MDS
-- Schema: mdm
-- Procedure: udpObjectInformationLookup

/*
==============================================================================
 Copyright (c) Microsoft Corporation. All Rights Reserved.
==============================================================================
    --Model (ObjectTypeID = 1)
    DECLARE @ID INT, @Name NVARCHAR(MAX), @MUID UniqueIdentifier, @PrivilegeID INT;	
    EXEC mdm.udpObjectInformationLookup 
         @UserID			= 1
        ,@ObjectMUID		= NULL
        ,@ObjectID			= NULL
        ,@ObjectName		= 'Product'
        ,@ObjectTypeID		= 1
        ,@ObjectSubTypeID	= NULL
        ,@ParentObjectID	= NULL
        ,@ParentObjectMUID	= NULL
        ,@ID				= @ID			OUTPUT
        ,@Name				= @Name			OUTPUT
        ,@MUID				= @MUID			OUTPUT
        ,@PrivilegeID		= @PrivilegeID	OUTPUT		
    SELECT @ID, @Name, @MUID, @PrivilegeID;
*/
CREATE PROCEDURE mdm.udpObjectInformationLookup
(
    @UserID				INT = NULL,
    @ObjectMUID			UNIQUEIDENTIFIER = NULL,	--\
    @ObjectID			INT = NULL,					--One of these 3 always required
    @ObjectName			NVARCHAR(MAX) = NULL,		--/
    @ObjectTypeID		TINYINT,					--Always required value
    @ObjectSubTypeID	TINYINT=NULL,				--Not Required.  Only used for ObjectType of 4 and 6
    @ParentObjectID		INT = NULL,					--\ One of these always required (except Model)
    @ParentObjectMUID	UNIQUEIDENTIFIER = NULL,	--/
    @ID					INTEGER = NULL OUTPUT,
    @Name				NVARCHAR(MAX) = NULL OUTPUT,
    @MUID				UNIQUEIDENTIFIER = NULL OUTPUT,
    @PrivilegeID		INTEGER = NULL OUTPUT,
    @AccessPermission   TINYINT = NULL OUTPUT,
    @CorrelationID UNIQUEIDENTIFIER = NULL  -- This parameter is populated from the c# layer and provides end to end traceability
)
WITH EXECUTE AS 'mds_schema_user'
AS BEGIN
    SET NOCOUNT ON;
    
/*
    IF @ObjectSubType_ID IS NULL SET @ObjectSubType_ID =1  --If there is a SubType, default to 1 (Leaf)
    IF @User_ID IS NULL SET @User_ID =0
*/	

    DECLARE @ObjectType_Model TINYINT = 1,
            @ObjectType_DerivedHierarchy TINYINT = 2,
            @ObjectType_Version TINYINT = 4,
            @ObjectType_Entity TINYINT = 5,
            @ObjectType_Hierarchy TINYINT = 6,
            @ObjectType_Attribute TINYINT = 7,
            @ObjectType_AttributeGroup TINYINT = 8,
            @ObjectType_StagingBatch TINYINT = 9,
            @ObjectType_VersionFlag TINYINT = 10,
            @ObjectType_ExportView TINYINT = 20;

            
    IF @ObjectTypeID = @ObjectType_Model --Model
        BEGIN
            EXEC mdm.udpInformationLookupModel 	
                     @User_ID		= @UserID		
                    ,@Model_MUID	= @ObjectMUID	
                    ,@Model_ID		= @ObjectID
                    ,@Model_Name	= @ObjectName
                    ,@ID			= @ID			OUTPUT
                    ,@Name			= @Name			OUTPUT
                    ,@MUID			= @MUID			OUTPUT
                    ,@Privilege_ID	= @PrivilegeID	OUTPUT
                    ,@AccessPermission = @AccessPermission OUTPUT
        END
    ELSE IF @ObjectTypeID = @ObjectType_DerivedHierarchy -- Derived Hierarchy
        BEGIN
            EXEC mdm.udpInformationLookupDerivedHierarchy
                     @User_ID				= @UserID						
                    ,@DerivedHierarchy_MUID	= @ObjectMUID				
                    ,@DerivedHierarchy_ID	= @ObjectID				
                    ,@DerivedHierarchy_Name	= @ObjectName				
                    ,@Model_ID				= @ParentObjectID			
                    ,@Model_MUID			= @ParentObjectMUID		
                    ,@ID					= @ID			OUTPUT	 					
                    ,@Name					= @Name			OUTPUT				
                    ,@MUID					= @MUID			OUTPUT				
                    ,@Privilege_ID			= @PrivilegeID	OUTPUT
                    ,@AccessPermission      = @AccessPermission OUTPUT
        END
    ELSE IF @ObjectTypeID = @ObjectType_Version -- Version
        BEGIN
            EXEC mdm.udpInformationLookupVersion
                 @User_ID		= @UserID	
                ,@Version_MUID	= @ObjectMUID				
                ,@Version_ID	= @ObjectID				
                ,@Version_Name	= @ObjectName				
                ,@Model_ID		= @ParentObjectID			
                ,@Model_MUID	= @ParentObjectMUID		
                ,@ID			= @ID			OUTPUT	 					
                ,@Name			= @Name			OUTPUT				
                ,@MUID			= @MUID			OUTPUT				
                ,@Privilege_ID	= @PrivilegeID	OUTPUT
                ,@AccessPermission = @AccessPermission OUTPUT
        END	
    ELSE IF @ObjectTypeID = @ObjectType_Entity -- Entity
        BEGIN
            EXEC  mdm.udpInformationLookupEntity
                     @User_ID		= @UserID						
                    ,@Entity_MUID	= @ObjectMUID				
                    ,@Entity_ID		= @ObjectID				
                    ,@Entity_Name	= @ObjectName				
                    ,@Model_ID		= @ParentObjectID			
                    ,@Model_MUID	= @ParentObjectMUID		
                    ,@ID			= @ID			OUTPUT	 					
                    ,@Name			= @Name			OUTPUT				
                    ,@MUID			= @MUID			OUTPUT				
                    ,@Privilege_ID	= @PrivilegeID	OUTPUT
                    ,@AccessPermission = @AccessPermission OUTPUT
        END	
    ELSE IF @ObjectTypeID = @ObjectType_Hierarchy -- Hierarchy
        BEGIN
            EXEC  mdm.udpInformationLookupHierarchy
                     @User_ID			= @UserID						
                    ,@Hierarchy_MUID	= @ObjectMUID				
                    ,@Hierarchy_ID		= @ObjectID				
                    ,@Hierarchy_Name	= @ObjectName					
                    ,@Entity_ID			= @ParentObjectID			
                    ,@Entity_MUID		= @ParentObjectMUID		
                    ,@ID				= @ID			OUTPUT	 					
                    ,@Name				= @Name			OUTPUT				
                    ,@MUID				= @MUID			OUTPUT				
                    ,@Privilege_ID		= @PrivilegeID	OUTPUT
                    ,@AccessPermission  = @AccessPermission OUTPUT
        END	
    ELSE IF @ObjectTypeID = @ObjectType_Attribute -- Attribute
        BEGIN
            EXEC  mdm.udpInformationLookupAttribute
                    @User_ID			= @UserID						
                    ,@Attribute_MUID	= @ObjectMUID				
                    ,@Attribute_ID		= @ObjectID				
                    ,@Attribute_Name	= @ObjectName				
                    ,@MemberType_ID		= @ObjectSubTypeID		
                    ,@Entity_ID			= @ParentObjectID			
                    ,@Entity_MUID		= @ParentObjectMUID		
                    ,@ID				= @ID			OUTPUT	 					
                    ,@Name				= @Name			OUTPUT				
                    ,@MUID				= @MUID			OUTPUT				
                    ,@Privilege_ID		= @PrivilegeID	OUTPUT
                    ,@AccessPermission  = @AccessPermission OUTPUT
        END	
    ELSE IF @ObjectTypeID = @ObjectType_AttributeGroup -- Attribute Group
        BEGIN
            EXEC  mdm.udpInformationLookupAttributeGroup
                     @User_ID				= @UserID						
                    ,@AttributeGroup_MUID	= @ObjectMUID				
                    ,@AttributeGroup_ID		= @ObjectID				
                    ,@AttributeGroup_Name	= @ObjectName					
                    ,@MemberType_ID         = @ObjectSubTypeID		
                    ,@Entity_ID				= @ParentObjectID			
                    ,@Entity_MUID			= @ParentObjectMUID		
                    ,@ID					= @ID			OUTPUT	 					
                    ,@Name					= @Name			OUTPUT				
                    ,@MUID					= @MUID			OUTPUT				
                    ,@Privilege_ID			= @PrivilegeID	OUTPUT
                    ,@AccessPermission      = @AccessPermission OUTPUT
        END		
    ELSE IF @ObjectTypeID = @ObjectType_StagingBatch -- Staging Batch
        BEGIN
            EXEC  mdm.udpInformationLookupStagingBatch
                     @StagingBatch_MUID	= @ObjectMUID				
                    ,@StagingBatch_ID	= @ObjectID				
                    ,@StagingBatch_Name	= @ObjectName				
                    ,@ID				= @ID			OUTPUT	 					
                    ,@Name				= @Name			OUTPUT				
                    ,@MUID				= @MUID			OUTPUT				
                    ,@Privilege_ID		= @PrivilegeID	OUTPUT
                    ,@AccessPermission  = @AccessPermission OUTPUT
        END
    ELSE IF @ObjectTypeID = @ObjectType_VersionFlag -- Version Flag
        BEGIN
            EXEC  mdm.udpInformationLookupVersionFlag
                     @User_ID			= @UserID						
                    ,@VersionFlag_MUID	= @ObjectMUID				
                    ,@VersionFlag_ID	= @ObjectID				
                    ,@VersionFlag_Name	= @ObjectName				
                    ,@Model_ID			= @ParentObjectID			
                    ,@Model_MUID		= @ParentObjectMUID		
                    ,@ID				= @ID			OUTPUT	 					
                    ,@Name				= @Name			OUTPUT				
                    ,@MUID				= @MUID			OUTPUT				
                    ,@Privilege_ID		= @PrivilegeID	OUTPUT
                    ,@AccessPermission  = @AccessPermission OUTPUT
        END
    ELSE IF @ObjectTypeID = @ObjectType_ExportView -- Export View
        BEGIN
            DECLARE @viewName sysname = CONVERT(sysname, @Name);
            EXEC  mdm.udpInformationLookupExportView
                     @ExportView_MUID	= @ObjectMUID				
                    ,@ExportView_ID		= @ObjectID				
                    ,@ExportView_Name	= @ObjectName				
                    ,@ID				= @ID			OUTPUT	 					
                    ,@Name				= @viewName     OUTPUT				
                    ,@MUID				= @MUID			OUTPUT				
                    ,@Privilege_ID		= @PrivilegeID	OUTPUT
                    ,@AccessPermission  = @AccessPermission OUTPUT
            SET @Name = @viewName
        END									
    
    SET NOCOUNT OFF;
END; --proc