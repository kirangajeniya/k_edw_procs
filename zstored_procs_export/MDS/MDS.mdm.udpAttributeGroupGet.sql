-- Database: MDS
-- Schema: mdm
-- Procedure: udpAttributeGroupGet

/*
==============================================================================
 Copyright (c) Microsoft Corporation. All Rights Reserved.
==============================================================================
*/
CREATE PROCEDURE mdm.udpAttributeGroupGet
(
     @User_ID       INT

    ,@Model_MUID    UNIQUEIDENTIFIER = NULL
    ,@Model_Name    NVARCHAR(50) = NULL
    ,@Model_ID      INT = NULL -- set internally only

    ,@Entity_MUID   UNIQUEIDENTIFIER = NULL
    ,@Entity_Name   NVARCHAR(50) = NULL
    ,@Entity_ID     INT = NULL -- set internally only

    ,@MemberType_ID TINYINT = NULL

    ,@AttributeGroup_MUID   UNIQUEIDENTIFIER = NULL
    ,@AttributeGroup_Name   NVARCHAR(50) = NULL

    -- Only used when getting details
    ,@Attribute_MUID   UNIQUEIDENTIFIER = NULL
    ,@Attribute_Name   NVARCHAR(100) = NULL

    ,@ResultOption TINYINT -- None = 0, Identifiers = 1, Details = 2. 

    ,@IncludeParentIdentifiers  BIT = 1 -- Return results sets for parent Model and Entity identifiers. Set to 0 when getting explicit hierarchies as part of a parent object (because the parent identifiers will already have been looked up).
    ,@OmitAttributes            BIT = 0 -- When 1, a result set is not returned for attributes. This should be set to 1 when the caller will return Attributes. Ignored when @ResultOption is not Details.
    ,@Debug                     BIT = 0
    ,@CorrelationID UNIQUEIDENTIFIER = NULL  -- This parameter is populated from the c# layer and provides end to end traceability
)
WITH EXECUTE AS 'mds_schema_user'
AS BEGIN

    SET NOCOUNT ON

    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ': begin udpAttributeGroupGet')

    DECLARE 
         @ResultOption_Identifiers  TINYINT = 1
        ,@ResultOption_Details      TINYINT = 2

    -- Get model ID
    IF @Model_ID IS NULL -- If the ID was already provided, don't bother looking it up again
        AND (@Model_Name IS NOT NULL OR @Model_MUID IS NOT NULL)
    BEGIN
        SELECT 
             @Model_ID = ID
            ,@Model_MUID = MUID
            ,@Model_Name = Name
        FROM mdm.tblModel
        WHERE   MUID = ISNULL(@Model_MUID, MUID)
            AND Name = ISNULL(@Model_Name, Name)

        SET @Model_ID = COALESCE(@Model_ID, 0)
    END

    -- Get entity ID
    IF @Entity_ID IS NULL -- If the ID was already provided, don't bother looking it up again
        AND (@Entity_Name IS NOT NULL OR @Entity_MUID IS NOT NULL)
    BEGIN
        SELECT
             @Model_ID = Model_ID
            ,@Entity_ID = ID
            ,@Entity_MUID = MUID
            ,@Entity_Name = Name
        FROM mdm.tblEntity
        WHERE   MUID = ISNULL(@Entity_MUID, MUID)
            AND Name = ISNULL(@Entity_Name, Name)
            AND Model_ID = ISNULL(@Model_ID, Model_ID) -- If a model filter is specified, use it

        SET @Entity_ID = COALESCE(@Entity_ID, 0)
    END

    -- Get index ID
    DECLARE @AttributeGroup_ID INT = NULL;
    IF @AttributeGroup_Name IS NOT NULL OR @AttributeGroup_MUID IS NOT NULL
    BEGIN
        SELECT @AttributeGroup_ID = ID
        FROM mdm.tblAttributeGroup
        WHERE   MUID = ISNULL(@AttributeGroup_MUID, MUID)
            AND Name = ISNULL(@AttributeGroup_Name, Name)
            AND MemberType_ID = ISNULL(@MemberType_ID, MemberType_ID)
            AND Entity_ID = ISNULL(@Entity_ID, Entity_ID) -- If an entity filter is specified, use it

        SET @AttributeGroup_ID = COALESCE(@AttributeGroup_ID, 0)
    END

    DECLARE @SelectedAttributeGroup TABLE 
    (
         ID                 INT PRIMARY KEY
        ,Entity_ID          INT
        ,Model_ID           INT
        ,Privilege_ID       TINYINT
        ,AccessPermission   TINYINT
    )

    INSERT INTO @SelectedAttributeGroup
    SELECT
         ag.ID
        ,ag.Entity_ID
        ,ag.Model_ID
        ,acl.Privilege_ID
        ,acl.AccessPermission
    FROM mdm.viw_SYSTEM_SCHEMA_ATTRIBUTEGROUPS ag
    INNER JOIN mdm.viw_SYSTEM_SECURITY_USER_ATTRIBUTEGROUP acl
    ON acl.ID = ag.ID 
    WHERE   acl.User_ID = @User_ID
        AND ag.Model_ID = ISNULL(@Model_ID, ag.Model_ID)
        AND ag.Entity_ID = ISNULL(@Entity_ID, ag.Entity_ID)
        AND ag.MemberType_ID = ISNULL(@MemberType_ID, ag.MemberType_ID)
        AND ag.ID = ISNULL(@AttributeGroup_ID, ag.ID)

    IF @IncludeParentIdentifiers = 1
    BEGIN
        -- Return model Identifier(s)
        IF @Model_ID IS NOT NULL
        BEGIN
            IF @Model_Name IS NULL OR @Model_MUID IS NULL
            BEGIN
                SELECT 
                     @Model_MUID = MUID
                    ,@Model_Name = Name
                FROM mdm.tblModel
                WHERE ID = @Model_ID
            END

            -- A single model was specified, and its info has already been looked up, so simply return it
            SELECT 
                 @Model_MUID    AS Model_MUID
                ,@Model_Name    AS Model_Name
                ,@Model_ID      AS Model_ID
        END ELSE
        BEGIN
            SELECT DISTINCT
                 m.MUID AS Model_MUID
                ,m.Name AS Model_Name
                ,m.ID   AS Model_ID
            FROM @SelectedAttributeGroup ag
            INNER JOIN mdm.tblEntity e
            ON ag.Entity_ID = e.ID
            INNER JOIN mdm.tblModel m
            ON e.Model_ID = m.ID
        END

        -- Return entity Identifier(s)
        IF @Entity_ID IS NOT NULL
        BEGIN
            -- A single entity was specified, and its info has already been looked up, so simply return it
            SELECT 
                 @Model_ID      AS Model_ID
                ,@Entity_MUID   AS Entity_MUID
                ,@Entity_Name   AS Entity_Name
                ,@Entity_ID     AS Entity_ID
        END ELSE
        BEGIN
            SELECT DISTINCT
                 e.Model_ID AS Model_ID
                ,e.MUID AS Entity_MUID
                ,e.Name AS Entity_Name
                ,e.ID   AS Entity_ID
            FROM @SelectedAttributeGroup ag
            INNER JOIN mdm.tblEntity e
            ON ag.Entity_ID = e.ID
        END
    END


    SELECT
         ag.MUID    AS AttributeGroup_MUID
        ,ag.Name    AS AttributeGroup_Name
        ,ag.ID      AS AttributeGroup_ID
        ,sag.Privilege_ID
        ,sag.AccessPermission

        ,ag.Entity_ID
        ,ag.MemberType_ID

        ,ag.IsNameCodeFrozen 
        ,ag.SortOrder

        ,ag.EnteredUser_DTM
        ,ag.EnteredUser_MUID
        ,ag.EnteredUser_UserName
        ,ag.EnteredUser_ID
        ,ag.LastChgUser_DTM
        ,ag.LastChgUser_MUID
        ,ag.LastChgUser_UserName
        ,ag.LastChgUser_ID
    FROM @SelectedAttributeGroup sag
    INNER JOIN mdm.viw_SYSTEM_SCHEMA_ATTRIBUTEGROUPS ag
    ON sag.ID = ag.ID
    ORDER BY ag.Model_ID, sag.Entity_ID, ag.MemberType_ID, ag.SortOrder

    IF @ResultOption = @ResultOption_Details
    BEGIN

        -- return index-to-attribute mapping
        DECLARE @AttributeGroupToAttribute TABLE
        ( 
             AttributeGroup_ID  INT NOT NULL
            ,Attribute_ID       INT NOT NULL
            ,SortOrder          INT NOT NULL
        );

        INSERT INTO @AttributeGroupToAttribute
        SELECT
             ag.ID AS AttributeGroup_ID
            ,agd.Attribute_ID
            ,agd.SortOrder
        FROM @SelectedAttributeGroup ag
        INNER JOIN mdm.tblAttributeGroupDetail agd
        ON ag.ID = agd.AttributeGroup_ID

        -- Note: this many include attributes to which the user does not have permission, because we don't want to repeat
        -- the expensive attribute permission check here. Caller must ignore any rows that don't have a match in the 
        -- permission-checked Attributes result set
        SELECT
             AttributeGroup_ID
            ,Attribute_ID
        FROM @AttributeGroupToAttribute
        ORDER BY AttributeGroup_ID, SortOrder


        -- Return attributes (unless omitted)
        IF COALESCE(@OmitAttributes, 1) = 0
        BEGIN
            DECLARE @AttributeIds mdm.IdList;
            INSERT INTO @AttributeIds (ID)
            SELECT DISTINCT Attribute_ID
            FROM @AttributeGroupToAttribute

            EXEC mdm.udpAttributeGet
                 @User_ID = @User_ID
                ,@Model_ID = @Model_ID
                ,@Entity_ID = @Entity_ID
                ,@MemberType_ID = @MemberType_ID
                ,@AttributeGroup_ID = @AttributeGroup_ID
                ,@Attribute_MUID = @Attribute_MUID
                ,@Attribute_Name = @Attribute_Name
                ,@IncludeParentIdentifiers = 0 -- parent Ids already returned
                ,@AttributeIds = @AttributeIds
                ,@Debug = @Debug
                ,@CorrelationID = @CorrelationID
        END

    END 

    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ': end udpAttributeGroupGet')

    SET NOCOUNT OFF
END --proc