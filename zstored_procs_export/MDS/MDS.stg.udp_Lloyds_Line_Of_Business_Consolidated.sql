-- Database: MDS
-- Schema: stg
-- Procedure: udp_Lloyds_Line_Of_Business_Consolidated

CREATE PROCEDURE [stg].[udp_Lloyds_Line_Of_Business_Consolidated]
@VersionName NVARCHAR(50), @LogFlag INT=0, @BatchTag NVARCHAR(50)=N'', @Batch_ID INT=NULL, @UserName NVARCHAR(100) = NULL, @User_ID INT = 0
WITH EXECUTE AS 'mds_schema_user'
AS
BEGIN
SET NOCOUNT ON;

DECLARE @Model_ID                   INT,
@Version_ID                 INT,
@Hierarchy_ID               INT,
@HierarchyParent_ID         INT,
@IsMandatory                BIT,
@VersionStatus_ID           INT,
@VersionStatus_Committed    INT = 3,
@Entity_ID                  INT,
@MemberCount                INT = 0,
@ErrorCount                 INT = 0,
@NewBatch_ID                INT = 0,
@GetNewBatch_ID             INT = 0,
@Member_ID                  INT,
@CurrentHierarchy_ID        INT,
@CurrentHierarchy_Name      NVARCHAR(50),
@Now                        DATETIME2,

-- member type constant
@ConsolidatedMemberTypeID   INT = 2,

-- attribute type constants
@FreeformTypeId             INT = 1,
@DomainTypeId               INT = 2,
@SystemTypeId               INT = 3,

-- transaction type constants
@StatusChangedId            INT = 2,
@AttributeChangedId         INT = 3,

-- staging datastatus constants
@StatusDefault              INT = 0,
@StatusOK                   INT = 1,
@StatusError                INT = 2,
@StatusProcessing           INT = 3,

-- error return code constants
@UserIDError                INT = 1,
@VersionNameError           INT = 3,
@UserPermissionError        INT = 4,
@VersionStatusError         INT = 5,
@NoRecordToProcessError     INT = 6,
@BatchIDAndBatchTagSpecifiedError INT = 7,
@BatchStatusError           INT = 8,
@OtherRuntimeError          INT = 9,

-- bacth status constants
@QueuedToRun                INT = 1,
@NotRunning                 INT = 2,
@Running                    INT = 3,
@QueueToClear               INT = 4,
@Cleared                    INT = 5,
@AllExceptCleared           INT = 6,
@Completed                  INT = 7,

-- GetNewBatch_ID constants
@BatchIDFound               INT = 0,
@BatchIDNotFound            INT = 1,
@BatchIDForBatchTagNotFound INT = 2,

--Import Type Constans
@IT_MergeOptimistic         INT = 0,
@IT_Insert                  INT = 1,
@IT_MergeOverwrite          INT = 2,
@IT_Delete                  INT = 3,
@IT_Purge                   INT = 4,
@IT_Max                     INT = 4,

--FK Constraint Removal
@FKEntity_ID                INT,
@FKMemberType_ID            INT,
@FKMemberCode               NVARCHAR(250),
@FKMember_ID                INT,
@EntityName                 NVARCHAR(100),
@EntityTable                SYSNAME,
@AttributeName              NVARCHAR(100),
@AttributeColumn            SYSNAME,
@MemberType_ID              INT,
@MemberCode                 NVARCHAR(250),
@ImportType                 TINYINT,
@TableColumn                NVARCHAR(128),
@TableName                  SYSNAME,
@FKSQL                      NVARCHAR(MAX) = N'',

--Special attribute values
@NULLNumber                 DECIMAL(38,0) = -98765432101234567890,
@NULLText                   NVARCHAR(10) = N'~NULL~',
@NULLDateTime               NVARCHAR(30) = N'5555-11-22T12:34:56',

--Change Tracking Group
@ChangedAttributeName       NVARCHAR(100),
@ConsolidatedAttributeName  NVARCHAR(100),
@ChangeTrackingGroup        INT,
@SQLCTG                     NVARCHAR(MAX),
@ChangedAttributeType_ID    TINYINT,
@ChangedAttributeDomainEntityTableName SYSNAME,
@AttributeType_Domain       TINYINT = 2,

--Transaction Log Types
@MemberCreateTransaction        INT = 1,
@MemberStatusSetTransaction     INT = 2,
@MemberAttributeSetTransaction  INT = 3,
@HierarchyParentSetTransaction  INT = 4,

--Validation status
@NewAwaitingValidation      INT = 0,
@AwaitingRevalidation       INT = 4,

--Code generation
@AllowCodeGen               BIT = 0,

--XACT_STATE() constancts
@UncommittableTransaction    INT = -1;

DECLARE @TABLECTG TABLE
(
    ID                  INT IDENTITY (1, 1) NOT NULL,
    AttributeName       NVARCHAR(100) COLLATE DATABASE_DEFAULT,
    AttributeColumnName SYSNAME,
    AttributeID         INT,
    ChangeTrackingID    INT,
    AttributeType_ID    TINYINT,
    DomainEntityTableName SYSNAME NULL
);

DECLARE @TableHP TABLE
(
    HierarchyParent_ID  INT,
    IsMandatory         BIT
);

DECLARE @TableHierarchy TABLE
(
    Hierarchy_ID        INT,
    Hierarchy_Name      NVARCHAR(50) COLLATE DATABASE_DEFAULT
);

SET @Model_ID = 2
SET @Entity_ID = 147

-- @UserName overwrites @User_ID
IF @UserName IS NOT NULL
BEGIN
    SET @User_ID = mdm.udfUserIDGetByUserName(@UserName)
    IF @User_ID IS NULL
    BEGIN
        RAISERROR('MDSERR500041|The UserName is unknown.', 16, 1);
        RETURN @UserIDError;
    END
END

-- Check for invalid Version Name.
IF @VersionName IS NULL RETURN @VersionNameError;

-- Set @AllowCodeGen (1: Code generation is allowed for the entity. 0: Code generation is not allowed for the entity)
EXEC @AllowCodeGen = mdm.udpIsCodeGenEnabled @Entity_ID;

IF LEN(@BatchTag) > 0 AND @Batch_ID IS NOT NULL BEGIN
    RAISERROR('MDSERR310043|The Batch Tag and the Batch ID cannot be specified at the same time.', 16, 1);
    RETURN @BatchIDAndBatchTagSpecifiedError;
END; --IF

SELECT @Version_ID = ID, @VersionStatus_ID = Status_ID FROM mdm.tblModelVersion WHERE Model_ID = @Model_ID AND [Name] = @VersionName

IF @Version_ID IS NULL BEGIN
    RAISERROR('MDSERR100036|The version name is not valid.', 16, 1);
    RETURN @VersionNameError;
END; --IF

    --Ensure that Version is not committed
IF (@VersionStatus_ID = @VersionStatus_Committed) BEGIN
    RAISERROR('MDSERR310040|Data cannot be loaded into a committed version.', 16, 1);
    RETURN @VersionStatusError;
END;

--Check if there is any record to process.
IF LEN(@BatchTag) > 0 BEGIN
    SELECT @MemberCount = COUNT(ID) FROM [stg].[Lloyds_Line_Of_Business_Consolidated]
        WHERE BatchTag = @BatchTag AND ImportStatus_ID = @StatusDefault;
    IF @MemberCount = 0    BEGIN
        RETURN @NoRecordToProcessError;
    END; -- IF
END; -- IF
ELSE BEGIN
    IF @Batch_ID IS NOT NULL BEGIN
        SELECT @MemberCount = COUNT(ID) FROM [stg].[Lloyds_Line_Of_Business_Consolidated]
            WHERE Batch_ID = @Batch_ID AND ImportStatus_ID = @StatusDefault;
        IF @MemberCount = 0    BEGIN
            RETURN @NoRecordToProcessError;
        END; -- IF
    END; -- IF
END; -- IF

-- If neither @BatchTag nor @Batch_ID is specified assume that a blank @BatchTag is specified.

IF @Batch_ID IS NULL AND LEN(@BatchTag) = 0 BEGIN
    SELECT @MemberCount = COUNT(ID) FROM [stg].[Lloyds_Line_Of_Business_Consolidated]
        WHERE (BatchTag IS NULL OR BatchTag = N'') AND ImportStatus_ID = @StatusDefault;
    IF @MemberCount = 0    BEGIN
        RETURN @NoRecordToProcessError;
    END; -- IF
END; -- IF

--Check if there is any record with an invalid status.
IF LEN(@BatchTag) > 0 BEGIN
-- Determine if there is a running batch with the given batch tag.
DECLARE @IsBatchTagRunning BIT =
    CASE WHEN EXISTS (SELECT 1
                    FROM mdm.tblStgBatch
                    WHERE
                        BatchTag = @BatchTag
                    AND Status_ID = @Running)
    THEN 1 ELSE 0 END;

IF      @IsBatchTagRunning = 1
    AND EXISTS (SELECT 1
            FROM [stg].[Lloyds_Line_Of_Business_Consolidated]
            WHERE   BatchTag = @BatchTag
                AND ImportStatus_ID = @StatusDefault)
BEGIN
        RAISERROR('MDSERR310029|The status of the specified batch is not valid.', 16, 1);
        RETURN @BatchStatusError;
    END; -- IF
END; -- IF

IF @Batch_ID IS NOT NULL  BEGIN
DECLARE @BatchStatus_ID INT = (SELECT Status_ID FROM mdm.tblStgBatch WHERE ID = @Batch_ID);
IF @BatchStatus_ID IN (@Running, @QueueToClear, @Cleared)
    AND EXISTS (
        SELECT ID
        FROM [stg].[Lloyds_Line_Of_Business_Consolidated]
        WHERE   Batch_ID = @Batch_ID
            AND ImportStatus_ID = @StatusDefault)
BEGIN
        RAISERROR('MDSERR310029|The status of the specified batch is not valid.', 16, 1);
        RETURN @BatchStatusError;
    END; -- IF
END; -- IF

--Start transaction, being careful to check if we are nested
DECLARE @TranCounter INT;
SET @TranCounter = @@TRANCOUNT;
IF @TranCounter > 0 SAVE TRANSACTION TX;
ELSE BEGIN TRANSACTION;

BEGIN TRY

IF @Batch_ID IS NOT NULL  BEGIN
    IF NOT EXISTS (SELECT ID FROM mdm.tblStgBatch WHERE ID = @Batch_ID AND Status_ID NOT IN (@Running, @QueueToClear, @Cleared)
                    AND Version_ID = @Version_ID AND Entity_ID = @Entity_ID AND MemberType_ID = 2) BEGIN
        SET @GetNewBatch_ID = @BatchIDNotFound
    END; --IF
END; --IF
ELSE BEGIN
    -- Check if udpEntityStagingFlagForProcessing already assigned a new batch ID (in this case the status is QueuedToRun).
    SELECT TOP 1 @Batch_ID = ID FROM mdm.tblStgBatch
        WHERE BatchTag = @BatchTag AND Status_ID = @QueuedToRun
        AND Version_ID = @Version_ID AND Entity_ID = @Entity_ID AND MemberType_ID = @ConsolidatedMemberTypeID
        ORDER BY ID DESC

    IF @Batch_ID IS NULL BEGIN
        SET @GetNewBatch_ID = @BatchIDForBatchTagNotFound
    END; --IF
    ELSE BEGIN
    -- Set the member count
        UPDATE mdm.tblStgBatch
        SET TotalMemberCount = @MemberCount
        WHERE BatchTag = @BatchTag AND Status_ID = @QueuedToRun
                    AND Version_ID = @Version_ID AND Entity_ID = @Entity_ID AND MemberType_ID = @ConsolidatedMemberTypeID
    END; --IF
END; --IF


IF @GetNewBatch_ID IN (@BatchIDNotFound, @BatchIDForBatchTagNotFound) BEGIN
-- Create a new batch ID.
    INSERT INTO mdm.tblStgBatch
    (MUID
    ,Version_ID
    ,Status_ID
    ,BatchTag
    ,Entity_ID
    ,MemberType_ID
    ,TotalMemberCount
    ,ErrorMemberCount
    ,TotalMemberAttributeCount
    ,ErrorMemberAttributeCount
    ,TotalMemberRelationshipCount
    ,ErrorMemberRelationshipCount
    ,LastRunStartDTM
    ,LastRunStartUserID
    ,LastRunEndDTM
    ,LastRunEndUserID
    ,LastClearedDTM
    ,LastClearedUserID
    ,EnterDTM
    ,EnterUserID)
    SELECT
        NEWID(),
        @Version_ID,
        @Running,
        @BatchTag,
        @Entity_ID,
        2,
        @MemberCount,
        NULL,
        NULL,
        NULL,
        NULL,
        NULL,
        GETUTCDATE(),
        @User_ID,
        NULL,
        NULL,
        NULL,
        NULL,
        GETUTCDATE(),
        @User_ID

    SELECT @NewBatch_ID = SCOPE_IDENTITY();

    -- Update batch ID.

    IF @GetNewBatch_ID = @BatchIDNotFound BEGIN
        UPDATE [stg].[Lloyds_Line_Of_Business_Consolidated]
            SET Batch_ID = @NewBatch_ID
            WHERE Batch_ID = @Batch_ID AND ImportStatus_ID = @StatusDefault
    END; --IF
    ELSE BEGIN
        UPDATE [stg].[Lloyds_Line_Of_Business_Consolidated]
            SET Batch_ID = @NewBatch_ID
            WHERE BatchTag = @BatchTag AND ImportStatus_ID = @StatusDefault
    END; --IF

    SET @Batch_ID = @NewBatch_ID;
END --IF
ELSE BEGIN
    -- Set the status of the batch as Running.
    UPDATE mdm.tblStgBatch
        SET Status_ID = @Running,
            TotalMemberCount = @MemberCount,
            LastRunStartDTM = GETUTCDATE(),
            LastRunStartUserID = @User_ID
        WHERE ID = @Batch_ID
END; --IF


    --Error Check all staged members
    --Error 210001 Binary Location 2^1: Multiple Records for the same member record
    UPDATE stgp
    SET ErrorCode = stgp.ErrorCode | 2
    FROM [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
    INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp2
    ON      stgp.Code = stgp2.Code
        AND stgp.ID <> stgp2.ID
        AND stgp.Batch_ID = stgp2.Batch_ID
    WHERE   stgp.ImportStatus_ID = @StatusDefault
        AND stgp.Batch_ID = @Batch_ID

    --Error 210032 Binary Location 2^4: HierarchyName is missing or is not valid.
    --Check if the HierarchyName is missing.
    UPDATE [stg].[Lloyds_Line_Of_Business_Consolidated]
        Set ErrorCode = ErrorCode | 16
        Where LEN(COALESCE(HierarchyName, N'')) = 0 AND ImportStatus_ID = @StatusDefault AND Batch_ID = @Batch_ID;

    --Check if the HierarchyName is valid.
    UPDATE stgp
    SET ErrorCode = ErrorCode | 16
    FROM [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
        LEFT OUTER JOIN mdm.tblHierarchy hr
        ON stgp.HierarchyName = hr.Name AND hr.Entity_ID = @Entity_ID
    WHERE hr.ID IS NULL
        AND stgp.ImportStatus_ID = @StatusDefault AND stgp.Batch_ID = @Batch_ID;

    --Error 210035 Binary Location 2^5: Code is Mandatory
    -- Code generation is not available for Consolidated members (it is available for leaf members only).
    UPDATE [stg].[Lloyds_Line_Of_Business_Consolidated]
        SET ErrorCode = ErrorCode | 32
        WHERE IsNull(Code, N'') = N'' AND ImportStatus_ID = @StatusDefault AND Batch_ID = @Batch_ID;

    --Error 210041 Binary Location 2^6: ROOT is not a valid MemberCode
    UPDATE [stg].[Lloyds_Line_Of_Business_Consolidated]
        SET ErrorCode = ErrorCode | 64
        WHERE UPPER(Code) = N'ROOT' AND ImportStatus_ID = @StatusDefault AND Batch_ID = @Batch_ID;

    --Error 210042 Binary Location 2^7: MDMUnused is not a valid MemberCode
    UPDATE [stg].[Lloyds_Line_Of_Business_Consolidated]
        SET ErrorCode = ErrorCode | 128
        WHERE UPPER(Code) = N'MDMUNUSED' AND ImportStatus_ID = @StatusDefault AND Batch_ID = @Batch_ID;

    --Error 300002 Binary Location 2^8: The member code is not valid (delete)
    UPDATE stgp
    SET ErrorCode = ErrorCode | 256
    FROM [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
    LEFT JOIN mdm.[tbl_2_147_HP] hp
    ON      stgp.Code = hp.Code
        AND hp.Version_ID = @Version_ID
        AND hp.Status_ID = 1 -- Active
    WHERE stgp.ImportType = @IT_Delete
        AND stgp.ImportStatus_ID = @StatusDefault
        AND stgp.Batch_ID = @Batch_ID
        AND hp.ID IS NULL 

    --Error 300002 Binary Location 2^8: The member code is not valid (purge) 
    --Note: do not combine this query with the previous query. It would be bad for perf
    UPDATE stgp
    SET ErrorCode = ErrorCode | 256
    FROM [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
    LEFT JOIN mdm.[tbl_2_147_HP] hp
    ON      stgp.Code = hp.Code
        AND hp.Version_ID = @Version_ID
    WHERE stgp.ImportType = @IT_Purge
        AND stgp.ImportStatus_ID = @StatusDefault
        AND stgp.Batch_ID = @Batch_ID
        AND hp.ID IS NULL 

    --Error 300003 Binary Location 2^9: The Member code already exists
    --Verify uniqueness of the code against the entity table
    UPDATE sc
        SET ErrorCode = ErrorCode | 512
        FROM [stg].[Lloyds_Line_Of_Business_Consolidated] sc
    INNER JOIN mdm.[tbl_2_147_EN] AS tSource
    ON sc.Code = tSource.Code
    WHERE   tSource.Status_ID = 1 -- Active
        AND tSource.Version_ID = @Version_ID
        AND sc.ImportType IN (@IT_Insert, @IT_MergeOptimistic, @IT_MergeOverwrite)
        AND sc.ImportStatus_ID = @StatusDefault
        AND sc.Batch_ID = @Batch_ID;

    --Error 300003 Binary Location 2^9: The Member code already exists
    --Verify uniqueness of the new code against the entity table
    UPDATE sc
        SET ErrorCode = ErrorCode | 512
        FROM [stg].[Lloyds_Line_Of_Business_Consolidated] sc
    INNER JOIN mdm.[tbl_2_147_EN] AS tSource
    ON sc.NewCode = tSource.Code
    WHERE   tSource.Status_ID = 1 -- Active
        AND tSource.Version_ID = @Version_ID
        AND sc.ImportType IN (@IT_MergeOptimistic, @IT_MergeOverwrite)
        AND sc.ImportStatus_ID = @StatusDefault
        AND sc.Batch_ID = @Batch_ID;

    --Error 300003 Binary Location 2^9: The Member code already exists
    --Verify uniqueness of Code against the Hierarchy Parent table
    UPDATE sc
        SET ErrorCode = ErrorCode | 512
        FROM [stg].[Lloyds_Line_Of_Business_Consolidated] sc
            INNER JOIN mdm.[tbl_2_147_HP] AS tSource ON sc.Code = tSource.Code
    WHERE   tSource.Status_ID = 1 -- Active
        AND tSource.Version_ID = @Version_ID
        AND sc.ImportType = @IT_Insert
        AND sc.ImportStatus_ID = @StatusDefault
        AND sc.Batch_ID = @Batch_ID;

    --Error 300003 Binary Location 2^9: The Member code already exists
    --Verify uniqueness of the new code against the Hierarchy Parent table
    UPDATE sc
        SET ErrorCode = ErrorCode | 512
        FROM [stg].[Lloyds_Line_Of_Business_Consolidated] sc
    INNER JOIN mdm.[tbl_2_147_HP] AS tSource
    ON sc.NewCode = tSource.Code
    WHERE   tSource.Status_ID = 1 -- Active
        AND tSource.Version_ID = @Version_ID
        AND sc.ImportType IN (@IT_MergeOptimistic, @IT_MergeOverwrite)
        AND sc.ImportStatus_ID = @StatusDefault
        AND sc.Batch_ID = @Batch_ID;

     --Error 210058 Binary Location 2^10: Invalid ImportType
    UPDATE [stg].[Lloyds_Line_Of_Business_Consolidated]
        SET ErrorCode = ErrorCode | 1024
        WHERE ImportType > @IT_Max AND ImportStatus_ID = @StatusDefault AND Batch_ID = @Batch_ID;
    IF @AllowCodeGen = 1
    BEGIN
        --Gather up the valid user provided codes.
        DECLARE @CodesToProcess mdm.MemberCodes;

        INSERT @CodesToProcess (MemberCode)
        SELECT Code FROM [stg].[Lloyds_Line_Of_Business_Consolidated]
        WHERE ErrorCode = 0 AND ImportStatus_ID = @StatusDefault
            AND Batch_ID = @Batch_ID AND Code IS NOT NULL;

        INSERT @CodesToProcess (MemberCode)
        SELECT NewCode FROM [stg].[Lloyds_Line_Of_Business_Consolidated]
        WHERE ErrorCode = 0 AND ImportStatus_ID = @StatusDefault
            AND Batch_ID = @Batch_ID AND NewCode IS NOT NULL;

        --Process the user-provided codes to update the code gen info table with the largest one.
        EXEC mdm.udpProcessCodes @Entity_ID, @CodesToProcess;

    END; --IF
    --Set ImportStatus on all records with at least one error
    UPDATE [stg].[Lloyds_Line_Of_Business_Consolidated]
        SET ImportStatus_ID = @StatusError
        WHERE ErrorCode > 0 AND ImportStatus_ID = @StatusDefault AND Batch_ID = @Batch_ID;

    --Process Insert all new error free records into MDS internal table
    UPDATE stgp
        SET ImportStatus_ID = @StatusProcessing
        FROM [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
    LEFT JOIN  mdm.[tbl_2_147_HP] hp
    ON      stgp.Code = hp.Code
        AND hp.Status_ID = 1 -- Active
        AND hp.Version_ID = @Version_ID
    WHERE   stgp.Batch_ID = @Batch_ID
            AND stgp.ImportType in (@IT_MergeOptimistic,@IT_Insert,@IT_MergeOverwrite)
            AND stgp.ImportStatus_ID = @StatusDefault
            AND hp.Code IS NULL;
    INSERT INTO mdm.[tbl_2_147_HP]
    (
        Version_ID,
        Status_ID,
        ValidationStatus_ID,
        Name,
        Code,
        Hierarchy_ID,
        EnterDTM,
        EnterUserID,
        EnterVersionID,
        LastChgDTM,
        LastChgUserID,
        LastChgVersionID
    )
    SELECT
        @Version_ID,
        1,
        @NewAwaitingValidation,
        stgp.Name,
        stgp.Code,
        hr.ID,
        GETUTCDATE(),
        @User_ID,
        @Version_ID,
        GETUTCDATE(),
        @User_ID,
        @Version_ID
        FROM [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
    INNER JOIN mdm.tblHierarchy hr
        ON stgp.HierarchyName = hr.Name AND hr.Entity_ID = 147 
        WHERE stgp.ImportStatus_ID = @StatusProcessing AND stgp.Batch_ID = @Batch_ID;
    -- After the insertion add HR records for each mandatory hierarchies

    INSERT INTO @TableHierarchy
    SELECT DISTINCT ID AS Hierarchy_ID, [Name] AS Hierarchy_Name FROM mdm.tblHierarchy WHERE Entity_ID = 147

        WHILE EXISTS(SELECT 1 FROM @TableHierarchy) BEGIN

            SELECT TOP 1
                @CurrentHierarchy_ID = Hierarchy_ID,
                @CurrentHierarchy_Name = Hierarchy_Name
            FROM @TableHierarchy;

        -- Add the member to the root of the hierarchy.

            INSERT INTO mdm.[tbl_2_147_HR]
            (
                [Version_ID]
                ,[Status_ID]
                ,[ValidationStatus_ID]
                ,[Hierarchy_ID]
                ,[Parent_HP_ID]
                ,[ChildType_ID]
                ,[Child_EN_ID]
                ,[Child_HP_ID]
                ,[SortOrder]
                ,[LevelNumber]
                ,[EnterDTM]
                ,[EnterUserID]
                ,[EnterVersionID]
                ,[LastChgDTM]
                ,[LastChgUserID]
                ,[LastChgVersionID]
            )
            SELECT
            @Version_ID,
            1,
            @NewAwaitingValidation,
            @CurrentHierarchy_ID,
            NULL,
            2,
            NULL,
            hp.ID,
            0,
            0,
            GETUTCDATE(),
            @User_ID,
            @Version_ID,
            GETUTCDATE(),
            @User_ID,
            @Version_ID
            FROM [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
            INNER JOIN mdm.[tbl_2_147_HP] hp
        ON      stgp.Code = hp.Code
            AND hp.Status_ID = 1 -- Active
            AND hp.Version_ID = @Version_ID
            AND stgp.HierarchyName = @CurrentHierarchy_Name
            WHERE stgp.ImportStatus_ID = @StatusProcessing AND stgp.Batch_ID = @Batch_ID;
            DELETE FROM @TableHierarchy WHERE Hierarchy_ID = @CurrentHierarchy_ID
        END; -- WHILE

        --Update Change Tracking Groups when the attribute value is not NULL.
        INSERT INTO @TABLECTG (
            AttributeID,
            AttributeName,
            AttributeColumnName,
            ChangeTrackingID,
            AttributeType_ID,
            DomainEntityTableName
            )
        SELECT DISTINCT
            attr.ID,
            attr.Name,
            attr.TableColumn,
            attr.ChangeTrackingGroup,
            attr.AttributeType_ID,
            ent.EntityTable
        FROM mdm.tblAttribute attr
        LEFT JOIN mdm.tblEntity ent ON ent.ID = attr.DomainEntity_ID
        WHERE
            attr.Entity_ID = 147 AND
            attr.ChangeTrackingGroup > 0 AND
            attr.MemberType_ID = 2;

        DECLARE @TrackGroupMax   INT,
                @TrackGroupCount INT;

        SELECT @TrackGroupMax = COUNT(ID) FROM @TABLECTG;

        SET @TrackGroupCount = 1;

        WHILE @TrackGroupCount <= @TrackGroupMax BEGIN
            SELECT
                @ChangeTrackingGroup = ChangeTrackingID,
                @ChangedAttributeName = AttributeName
            FROM @TABLECTG
            WHERE ID = @TrackGroupCount;

            SET @SQLCTG = N'
        UPDATE hp
            SET ChangeTrackingMask = ISNULL(ChangeTrackingMask, 0) | ISNULL(POWER(2,@ChangeTrackingGroup -1), 0)
            FROM mdm.[tbl_2_147_HP] hp
        INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
        ON      hp.Code = stgp.Code
            AND hp.Status_ID = 1 -- Active
            AND hp.Version_ID = @Version_ID
                AND stgp.ImportStatus_ID = @ImportStatus_ID
                AND stgp.Batch_ID = @Batch_ID
                AND stgp.' + quotename(@ChangedAttributeName) + N' IS NOT NULL; ';

            EXEC sp_executesql @SQLCTG, N'@ChangeTrackingGroup INT, @Version_ID INT, @ImportStatus_ID INT, @Batch_ID INT', @ChangeTrackingGroup, @Version_ID, @StatusProcessing, @Batch_ID;

            SET @TrackGroupCount += 1;

        END; -- WHILE
        -- Inserting records is done. Updated the status.

        UPDATE [stg].[Lloyds_Line_Of_Business_Consolidated]
            SET ImportStatus_ID = @StatusOK
            WHERE ImportType in (@IT_MergeOptimistic,@IT_Insert,@IT_MergeOverwrite) AND ImportStatus_ID = @StatusProcessing AND Batch_ID = @Batch_ID;

        -- Set status to process updates.
    UPDATE stgp
            SET ImportStatus_ID = @StatusProcessing
    FROM [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
    INNER JOIN mdm.[tbl_2_147_HP] hp
    ON      stgp.Code = hp.Code
        AND hp.Status_ID = 1 -- Active
    WHERE   stgp.ImportType in (@IT_MergeOptimistic, @IT_MergeOverwrite)
        AND hp.Version_ID = @Version_ID
        AND stgp.ImportStatus_ID = @StatusDefault
        AND stgp.Batch_ID = @Batch_ID;

        -- Update change tracking mask.
        SET @TrackGroupCount = 1;

        WHILE @TrackGroupCount <= @TrackGroupMax BEGIN
            SELECT
                @ChangeTrackingGroup = ChangeTrackingID,
                @ChangedAttributeName = AttributeName,
                @ConsolidatedAttributeName = AttributeColumnName,
                @ChangedAttributeType_ID = AttributeType_ID,
                @ChangedAttributeDomainEntityTableName = DomainEntityTableName
            FROM @TABLECTG
            WHERE ID = @TrackGroupCount;

            IF @ChangedAttributeType_ID = @AttributeType_Domain
        BEGIN
            -- Update change tracking mask for merge optimistic.
            SET @SQLCTG = N'
            UPDATE hp
            SET hp.ChangeTrackingMask = ISNULL(hp.ChangeTrackingMask, 0) | ISNULL(POWER(2, @ChangeTrackingGroup -1), 0)
            FROM mdm.[tbl_2_147_HP] hp
            INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
            ON      hp.Code = stgp.Code
                AND hp.Status_ID = 1 -- Active
                AND hp.Version_ID = @Version_ID
                AND stgp.ImportStatus_ID = @ImportStatus_ID
                AND stgp.Batch_ID = @Batch_ID
                AND stgp.ImportType = @ImportType
                AND stgp.' + quotename(@ChangedAttributeName) + N' IS NOT NULL
            LEFT JOIN [mdm].' + quotename(@ChangedAttributeDomainEntityTableName) + N' domain ON domain.Code = stgp.' + quotename(@ChangedAttributeName) + N'
            AND domain.Status_ID = 1 -- Active
            WHERE
                COALESCE(NULLIF(domain.ID, hp.' + quotename(@ConsolidatedAttributeName) + N'), NULLIF(hp.' + quotename(@ConsolidatedAttributeName) + N', domain.ID)) IS NOT NULL;
                ';

            EXEC sp_executesql @SQLCTG, N'@ChangeTrackingGroup INT, @Version_ID INT, @ImportStatus_ID INT, @Batch_ID INT, @ImportType INT', @ChangeTrackingGroup, @Version_ID, @StatusProcessing, @Batch_ID, @IT_MergeOptimistic;

            -- Update change tracking mask for merge overwrite.
            SET @SQLCTG = N'
            UPDATE hp
            SET hp.ChangeTrackingMask = ISNULL(hp.ChangeTrackingMask, 0) | ISNULL(POWER(2,@ChangeTrackingGroup -1), 0)
            FROM mdm.[tbl_2_147_HP] hp
            INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
            ON      hp.Code = stgp.Code
                AND hp.Status_ID = 1 -- Active
                AND hp.Version_ID = @Version_ID
                AND stgp.ImportStatus_ID = @ImportStatus_ID
                AND stgp.Batch_ID = @Batch_ID
                AND stgp.ImportType = @ImportType
            LEFT JOIN [mdm].' + quotename(@ChangedAttributeDomainEntityTableName) + N' domain ON domain.Code = stgp.' + quotename(@ChangedAttributeName) + N'
            WHERE
                COALESCE(NULLIF(domain.ID, hp.' + quotename(@ConsolidatedAttributeName) + N'), NULLIF(hp.' + quotename(@ConsolidatedAttributeName) + N', domain.ID)) IS NOT NULL;
                ';

            EXEC sp_executesql @SQLCTG, N'@ChangeTrackingGroup INT, @Version_ID INT, @ImportStatus_ID INT, @Batch_ID INT, @ImportType INT', @ChangeTrackingGroup, @Version_ID, @StatusProcessing, @Batch_ID, @IT_MergeOverwrite;
        END
        ELSE
        BEGIN
            -- Update change tracking mask for merge optimistic.
            SET @SQLCTG = N'
            UPDATE hp
            SET ChangeTrackingMask = ISNULL(ChangeTrackingMask, 0) | ISNULL(POWER(2,@ChangeTrackingGroup -1), 0)
            FROM mdm.[tbl_2_147_HP] hp
            INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
            ON      hp.Code = stgp.Code
                AND hp.Status_ID = 1 -- Active
                AND hp.Version_ID = @Version_ID
                AND stgp.ImportStatus_ID = @ImportStatus_ID
                AND stgp.Batch_ID = @Batch_ID
                AND stgp.ImportType = @ImportType
                AND stgp.' + quotename(@ChangedAttributeName) + N' IS NOT NULL
                AND COALESCE(NULLIF(stgp.' + quotename(@ChangedAttributeName) + N', hp.' + quotename(@ConsolidatedAttributeName) + N'), NULLIF(hp.' + quotename(@ConsolidatedAttributeName) + N', stgp.' + quotename(@ChangedAttributeName) + N')) IS NOT NULL;
                ';

            EXEC sp_executesql @SQLCTG, N'@ChangeTrackingGroup INT, @Version_ID INT, @ImportStatus_ID INT, @Batch_ID INT, @ImportType INT', @ChangeTrackingGroup, @Version_ID, @StatusProcessing, @Batch_ID, @IT_MergeOptimistic;

            -- Update change tracking mask for merge overwrite.
            SET @SQLCTG = N'
            UPDATE hp
            SET ChangeTrackingMask = ISNULL(ChangeTrackingMask, 0) | ISNULL(POWER(2,@ChangeTrackingGroup -1), 0)
            FROM mdm.[tbl_2_147_HP] hp
            INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
            ON      hp.Code = stgp.Code
                AND hp.Status_ID = 1 -- Active
                AND hp.Version_ID = @Version_ID
                AND stgp.ImportStatus_ID = @ImportStatus_ID
                AND stgp.Batch_ID = @Batch_ID
                AND stgp.ImportType = @ImportType
                AND COALESCE(NULLIF(stgp.' + quotename(@ChangedAttributeName) + N', hp.' + quotename(@ConsolidatedAttributeName) + N'), NULLIF(hp.' + quotename(@ConsolidatedAttributeName) + N', stgp.' + quotename(@ChangedAttributeName) + N')) IS NOT NULL;
                ';

            EXEC sp_executesql @SQLCTG, N'@ChangeTrackingGroup INT, @Version_ID INT, @ImportStatus_ID INT, @Batch_ID INT, @ImportType INT', @ChangeTrackingGroup, @Version_ID, @StatusProcessing, @Batch_ID, @IT_MergeOverwrite;
        END

            SET @TrackGroupCount += 1;

        END; -- WHILE

        --Process Updates
        --Process update (Merge Optimistic)
        SET @Now = GETUTCDATE();
        IF @LogFlag != 1
        BEGIN
            UPDATE hp
            SET Code = CASE WHEN stgp.[NewCode] IS NULL THEN hp.[Code] ELSE stgp.[NewCode] END
                ,ValidationStatus_ID = @AwaitingRevalidation
                ,LastChgDTM = @Now
                ,LastChgUserID = @User_ID
                ,LastChgVersionID = @Version_ID
                ,[Name] = CASE
                            WHEN stgp.[Name] = @NULLText THEN NULL
                            WHEN stgp.[Name] IS NULL THEN hp.[Name]
                            ELSE stgp.[Name]
                          END
                
                
            FROM mdm.[tbl_2_147_HP] hp
            INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
            ON      hp.Code = stgp.Code
            AND hp.Status_ID = 1 -- Active
                AND hp.Version_ID = @Version_ID
                
                WHERE stgp.ImportType =  @IT_MergeOptimistic
                    AND stgp.ImportStatus_ID = @StatusProcessing
                    AND stgp.Batch_ID = @Batch_ID;
        END
        ELSE
        BEGIN
            -- Insert update information into _HS table.
            UPDATE hp
            SET Code = CASE WHEN stgp.[NewCode] IS NULL THEN hp.[Code] ELSE stgp.[NewCode] END
                ,ValidationStatus_ID = @AwaitingRevalidation
                ,LastChgDTM = @Now
                ,LastChgUserID = @User_ID
                ,LastChgVersionID = @Version_ID
                ,[Name] = CASE
                            WHEN stgp.[Name] = @NULLText THEN NULL
                            WHEN stgp.[Name] IS NULL THEN hp.[Name]
                            ELSE stgp.[Name]
                          END
                
                
        OUTPUT DELETED.[Version_ID]
            , DELETED.[LastChgTS]
            , DELETED.[ID]
            , DELETED.[Hierarchy_ID]
            , DELETED.[Status_ID]
            , DELETED.[Name]
            , DELETED.[Code]
            , DELETED.[MUID]
            , DELETED.[LastChgDTM]
            , DELETED.[LastChgUserID]
            , @Now
            , @User_ID
        INTO [mdm].[tbl_2_147_HP_HS](
              [Version_ID]
            , [ID]
            , [HP_ID]
            , [Hierarchy_ID]
            , [Status_ID]
            , [Name]
            , [Code]
            , [MUID]
            , [EnterDTM]
            , [EnterUserID]
            , [LastChgDTM]
            , [LastChgUserID]
        )
            FROM mdm.[tbl_2_147_HP] hp
            INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
            ON      hp.Code = stgp.Code
                AND hp.Status_ID = 1 -- Active
                AND hp.Version_ID = @Version_ID
                
                WHERE stgp.ImportType =  @IT_MergeOptimistic
                    AND stgp.ImportStatus_ID = @StatusProcessing
                    AND stgp.Batch_ID = @Batch_ID;
        END; -- IF

        --Process update (Merge Overwrite)
        SET @Now = GETUTCDATE();
        IF @LogFlag != 1
        BEGIN
            UPDATE hp
            SET Code = CASE WHEN stgp.[NewCode] IS NULL THEN hp.[Code] ELSE stgp.[NewCode] END
                ,ValidationStatus_ID = @AwaitingRevalidation
                ,LastChgDTM = @Now
                ,LastChgUserID = @User_ID
                ,LastChgVersionID = @Version_ID
                ,Name = NULLIF(stgp.[Name], @NULLText)
                
                
            FROM mdm.[tbl_2_147_HP] hp
            INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
            ON      hp.Code = stgp.Code
                AND hp.Status_ID = 1 -- Active
                AND hp.Version_ID = @Version_ID
                
                WHERE stgp.ImportType =  @IT_MergeOverwrite
                    AND stgp.ImportStatus_ID = @StatusProcessing
                    AND stgp.Batch_ID = @Batch_ID;
        END
        ELSE
        BEGIN
            -- Insert update information into _HS table.
            UPDATE hp
            SET Code = CASE WHEN stgp.[NewCode] IS NULL THEN hp.[Code] ELSE stgp.[NewCode] END
                ,ValidationStatus_ID = @AwaitingRevalidation
                ,LastChgDTM = @Now
                ,LastChgUserID = @User_ID
                ,LastChgVersionID = @Version_ID
                ,Name = NULLIF(stgp.[Name], @NULLText)
                
                
        OUTPUT DELETED.[Version_ID]
            , DELETED.[LastChgTS]
            , DELETED.[ID]
            , DELETED.[Hierarchy_ID]
            , DELETED.[Status_ID]
            , DELETED.[Name]
            , DELETED.[Code]
            , DELETED.[MUID]
            , DELETED.[LastChgDTM]
            , DELETED.[LastChgUserID]
            , @Now
            , @User_ID
        INTO [mdm].[tbl_2_147_HP_HS](
              [Version_ID]
            , [ID]
            , [HP_ID]
            , [Hierarchy_ID]
            , [Status_ID]
            , [Name]
            , [Code]
            , [MUID]
            , [EnterDTM]
            , [EnterUserID]
            , [LastChgDTM]
            , [LastChgUserID]
        )
            FROM mdm.[tbl_2_147_HP] hp
            INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
            ON      hp.Code = stgp.Code
                AND hp.Status_ID = 1 -- Active
                AND hp.Version_ID = @Version_ID
                
                WHERE stgp.ImportType =  @IT_MergeOverwrite
                    AND stgp.ImportStatus_ID = @StatusProcessing
                    AND stgp.Batch_ID = @Batch_ID;
        END; --IF
        -- Updating is done. Update the status.

        UPDATE [stg].[Lloyds_Line_Of_Business_Consolidated]
        SET ImportStatus_ID = @StatusOK
        FROM [stg].[Lloyds_Line_Of_Business_Consolidated]
        WHERE ImportType in (@IT_MergeOptimistic,@IT_MergeOverwrite) AND ImportStatus_ID = @StatusProcessing AND Batch_ID = @Batch_ID;

        -- Set status to process Delete (soft delete) and Purge (hard delete)
        UPDATE [stg].[Lloyds_Line_Of_Business_Consolidated]
        SET ImportStatus_ID = @StatusProcessing
        WHERE ImportType IN (@IT_Delete,@IT_Purge) AND ErrorCode = 0
        AND ImportStatus_ID = @StatusDefault AND Batch_ID = @Batch_ID;

        --Determine if any purge or delete records exist
        IF Exists(SELECT Code FROM [stg].[Lloyds_Line_Of_Business_Consolidated]
        WHERE ImportType IN (@IT_Delete,@IT_Purge) AND ImportStatus_ID = @StatusProcessing AND Batch_ID = @Batch_ID)
        BEGIN
            -- Deactivate members in the hierarchy table.
            -- The same process as the one that mdm.udpMembersStatusSet does when the status is set to inactive.

            SET @Now = GETUTCDATE();
            IF @LogFlag != 1
            BEGIN
                UPDATE hr
                SET  Status_ID = 2
                    ,LastChgDTM = @Now
                    ,LastChgUserID = @User_ID
                    ,LastChgVersionID = @Version_ID
                    ,LevelNumber = -1
                FROM mdm.[tbl_2_147_HR] hr
                INNER JOIN mdm.[tbl_2_147_HP] hp
                ON      hr.Child_HP_ID = hp.ID
                    AND hr.Version_ID = @Version_ID
                    AND hr.ChildType_ID = @ConsolidatedMemberTypeID
                INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
                ON      hp.Code = stgp.Code
                    AND hp.Status_ID = 1 -- Active
                    AND hp.Version_ID = @Version_ID
                    AND stgp.ImportStatus_ID = @StatusProcessing
                    AND stgp.Batch_ID = @Batch_ID
                    AND stgp.ImportType IN (@IT_Delete, @IT_Purge);
            END
            ELSE
            BEGIN
                UPDATE hr
                SET  Status_ID = 2
                    ,LastChgDTM = @Now
                    ,LastChgUserID = @User_ID
                    ,LastChgVersionID = @Version_ID
                    ,LevelNumber = -1
        OUTPUT DELETED.[Version_ID]
            , DELETED.[LastChgTS]
            , DELETED.[ID]
            , DELETED.[Status_ID]
            , DELETED.[Hierarchy_ID]
            , DELETED.[Parent_HP_ID]
            , DELETED.[ChildType_ID]
            , DELETED.[Child_EN_ID]
            , DELETED.[Child_HP_ID]
            , DELETED.[SortOrder]
            , DELETED.[LevelNumber]
            , DELETED.[LastChgDTM]
            , DELETED.[LastChgUserID]
            , @Now
            , @User_ID
            , DELETED.[MUID]
        INTO [mdm].[tbl_2_147_HR_HS](
            [Version_ID]
            ,[ID]
            ,[HR_ID]
            ,[Status_ID]
            ,[Hierarchy_ID]
            ,[Parent_HP_ID]
            ,[ChildType_ID]
            ,[Child_EN_ID]
            ,[Child_HP_ID]
            ,[SortOrder]
            ,[LevelNumber]
            ,[EnterDTM]
            ,[EnterUserID]
            ,[LastChgDTM]
            ,[LastChgUserID]
            ,[MUID]
        )

                FROM mdm.[tbl_2_147_HR] hr
                INNER JOIN mdm.[tbl_2_147_HP] hp
                ON      hr.Child_HP_ID = hp.ID
                    AND hr.Version_ID = @Version_ID
                    AND hr.ChildType_ID = @ConsolidatedMemberTypeID
                INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
                ON      hp.Code = stgp.Code
                    AND hp.Status_ID = 1 -- Active
                    AND hp.Version_ID = @Version_ID
                    AND stgp.ImportStatus_ID = @StatusProcessing
                    AND stgp.Batch_ID = @Batch_ID
                    AND stgp.ImportType IN (@IT_Delete, @IT_Purge);
            END

            SET @Now = GETUTCDATE();
            IF @LogFlag != 1
            BEGIN
                UPDATE hr
                SET  Parent_HP_ID = NULL
                    ,LevelNumber = -1
                FROM mdm.[tbl_2_147_HR] hr
                INNER JOIN mdm.[tbl_2_147_HP] hp
                ON      hr.Parent_HP_ID = hp.ID
                    AND hr.Version_ID = @Version_ID
                INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
                ON      hp.Code = stgp.Code
                    AND hp.Status_ID = 1 -- Active
                    AND hp.Version_ID = @Version_ID
                    AND stgp.ImportStatus_ID = @StatusProcessing
                    AND stgp.Batch_ID = @Batch_ID
                    AND stgp.ImportType IN (@IT_Delete, @IT_Purge);
            END
            ELSE
            BEGIN
                UPDATE hr
                SET  Parent_HP_ID = NULL
                    ,LevelNumber = -1
        OUTPUT DELETED.[Version_ID]
            , DELETED.[LastChgTS]
            , DELETED.[ID]
            , DELETED.[Status_ID]
            , DELETED.[Hierarchy_ID]
            , DELETED.[Parent_HP_ID]
            , DELETED.[ChildType_ID]
            , DELETED.[Child_EN_ID]
            , DELETED.[Child_HP_ID]
            , DELETED.[SortOrder]
            , DELETED.[LevelNumber]
            , DELETED.[LastChgDTM]
            , DELETED.[LastChgUserID]
            , @Now
            , @User_ID
            , DELETED.[MUID]
        INTO [mdm].[tbl_2_147_HR_HS](
            [Version_ID]
            ,[ID]
            ,[HR_ID]
            ,[Status_ID]
            ,[Hierarchy_ID]
            ,[Parent_HP_ID]
            ,[ChildType_ID]
            ,[Child_EN_ID]
            ,[Child_HP_ID]
            ,[SortOrder]
            ,[LevelNumber]
            ,[EnterDTM]
            ,[EnterUserID]
            ,[LastChgDTM]
            ,[LastChgUserID]
            ,[MUID]
        )

                FROM mdm.[tbl_2_147_HR] hr
                INNER JOIN mdm.[tbl_2_147_HP] hp
                ON      hr.Parent_HP_ID = hp.ID
                    AND hr.Version_ID = @Version_ID
                INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
                ON      hp.Code = stgp.Code
                    AND hp.Status_ID = 1 -- Active
                    AND hp.Version_ID = @Version_ID
                    AND stgp.ImportStatus_ID = @StatusProcessing
                    AND stgp.Batch_ID = @Batch_ID
                    AND stgp.ImportType IN (@IT_Delete, @IT_Purge);
            END

            -- Before deleting the parent member remove it from the HierarchyTable when it remains to be a child node.
            SET @Now = GETUTCDATE();
            IF @LogFlag != 1
            BEGIN
                DELETE hr
                FROM mdm.[tbl_2_147_HR] hr
                INNER JOIN mdm.[tbl_2_147_HP] hp
                ON      hr.Child_HP_ID = hp.ID
                    AND hr.Version_ID = @Version_ID
                    AND hr.LevelNumber = -1
                INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
                ON      hp.Code = stgp.Code
                    AND hp.Version_ID = @Version_ID
                    AND stgp.ImportStatus_ID = @StatusProcessing
                    AND stgp.Batch_ID = @Batch_ID
                    AND stgp.ImportType = @IT_Purge;
            END
            ELSE
            BEGIN
                DELETE hr
        OUTPUT DELETED.[Version_ID]
            , DELETED.[LastChgTS]
            , DELETED.[ID]
            , DELETED.[Status_ID]
            , DELETED.[Hierarchy_ID]
            , DELETED.[Parent_HP_ID]
            , DELETED.[ChildType_ID]
            , DELETED.[Child_EN_ID]
            , DELETED.[Child_HP_ID]
            , DELETED.[SortOrder]
            , DELETED.[LevelNumber]
            , DELETED.[LastChgDTM]
            , DELETED.[LastChgUserID]
            , @Now
            , @User_ID
            , DELETED.[MUID]
        INTO [mdm].[tbl_2_147_HR_HS](
            [Version_ID]
            ,[ID]
            ,[HR_ID]
            ,[Status_ID]
            ,[Hierarchy_ID]
            ,[Parent_HP_ID]
            ,[ChildType_ID]
            ,[Child_EN_ID]
            ,[Child_HP_ID]
            ,[SortOrder]
            ,[LevelNumber]
            ,[EnterDTM]
            ,[EnterUserID]
            ,[LastChgDTM]
            ,[LastChgUserID]
            ,[MUID]
        )

                FROM mdm.[tbl_2_147_HR] hr
                INNER JOIN mdm.[tbl_2_147_HP] hp
                ON      hr.Child_HP_ID = hp.ID
                    AND hr.Version_ID = @Version_ID
                    AND hr.LevelNumber = -1
                INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
                ON      hp.Code = stgp.Code
                    AND hp.Version_ID = @Version_ID
                    AND stgp.ImportStatus_ID = @StatusProcessing
                    AND stgp.Batch_ID = @Batch_ID
                    AND stgp.ImportType = @IT_Purge;
            END

            -- Soft delete members when the import type is delete.
            SET @Now = GETUTCDATE();
            IF @LogFlag != 1
            BEGIN
                UPDATE hp
                SET Status_ID = 2
                   ,LastChgDTM = GETUTCDATE()
                   ,LastChgUserID = @User_ID
                   ,LastChgVersionID = @Version_ID
                FROM mdm.[tbl_2_147_HP] hp
                INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
                ON      hp.Code = stgp.Code
                    AND hp.Status_ID = 1 -- Active
                    AND hp.Version_ID = @Version_ID
                    AND stgp.ImportStatus_ID = @StatusProcessing
                    AND stgp.Batch_ID = @Batch_ID
                    AND stgp.ImportType = @IT_Delete;
            END
            ELSE
            BEGIN
                UPDATE hp
                SET Status_ID = 2
                   ,LastChgDTM = GETUTCDATE()
                   ,LastChgUserID = @User_ID
                   ,LastChgVersionID = @Version_ID
        OUTPUT DELETED.[Version_ID]
            , DELETED.[LastChgTS]
            , DELETED.[ID]
            , DELETED.[Hierarchy_ID]
            , DELETED.[Status_ID]
            , DELETED.[Name]
            , DELETED.[Code]
            , DELETED.[MUID]
            , DELETED.[LastChgDTM]
            , DELETED.[LastChgUserID]
            , @Now
            , @User_ID
        INTO [mdm].[tbl_2_147_HP_HS](
              [Version_ID]
            , [ID]
            , [HP_ID]
            , [Hierarchy_ID]
            , [Status_ID]
            , [Name]
            , [Code]
            , [MUID]
            , [EnterDTM]
            , [EnterUserID]
            , [LastChgDTM]
            , [LastChgUserID]
        )
                FROM mdm.[tbl_2_147_HP] hp
                INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
                ON      hp.Code = stgp.Code
                    AND hp.Status_ID = 1 -- Active
                    AND hp.Version_ID = @Version_ID
                    AND stgp.ImportStatus_ID = @StatusProcessing
                    AND stgp.Batch_ID = @Batch_ID
                    AND stgp.ImportType = @IT_Delete;
            END;
            -- Delete member security
            DELETE sra
            FROM mdm.tblSecurityRoleAccessMember sra
            INNER JOIN mdm.[tbl_2_147_HP] hp
            ON      sra.Member_ID = hp.ID
                AND sra.Version_ID = @Version_ID
                AND sra.Entity_ID = @Entity_ID
                AND sra.HierarchyType_ID IN (0, 1) -- Derived and Explicit Hierarchy
                AND sra.MemberType_ID = @ConsolidatedMemberTypeID
            INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
            ON      hp.Code = stgp.Code
                AND ((hp.Status_ID = 1 -- Active
                        AND stgp.ImportType = @IT_Delete)
                        OR stgp.ImportType = @IT_Purge)
                AND hp.Version_ID = @Version_ID
                AND stgp.ImportStatus_ID = @StatusProcessing
                AND stgp.Batch_ID = @Batch_ID
                AND stgp.ImportType IN (@IT_Delete, @IT_Purge);

            -- Hard delete members when the import type is Purge.

            -- Get the IDs of any rows in tblFile that are about to be orphaned
            CREATE TABLE #FileIDsToDelete
            (
                ID  INT
            );
            DECLARE @GetFileIdsSQL NVARCHAR(MAX) = mdm.udfFileIDReferencesGetSQL(@Entity_ID, 2/*Consolidated*/, NULL, 1/*Soft-deleted members only*/)
            IF LEN(@GetFileIdsSQL) > 0
            BEGIN
                SET @GetFileIdsSQL = CONCAT(N'INSERT INTO #FileIDsToDelete(ID)
', @GetFileIdsSQL);
                EXEC sp_executesql @GetFileIdsSQL;
            END

            SET @Now = GETUTCDATE();
            IF @LogFlag != 1
            BEGIN
                DELETE hp
                FROM mdm.[tbl_2_147_HP] hp
                INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
                ON      hp.Code = stgp.Code
                    AND hp.Version_ID = @Version_ID
                    AND stgp.ImportStatus_ID = @StatusProcessing
                    AND stgp.Batch_ID = @Batch_ID
                    AND stgp.ImportType = @IT_Purge;
            END
            ELSE
            BEGIN
                DELETE hp
        OUTPUT DELETED.[Version_ID]
            , DELETED.[LastChgTS]
            , DELETED.[ID]
            , DELETED.[Hierarchy_ID]
            , DELETED.[Status_ID]
            , DELETED.[Name]
            , DELETED.[Code]
            , DELETED.[MUID]
            , DELETED.[LastChgDTM]
            , DELETED.[LastChgUserID]
            , @Now
            , @User_ID
        INTO [mdm].[tbl_2_147_HP_HS](
              [Version_ID]
            , [ID]
            , [HP_ID]
            , [Hierarchy_ID]
            , [Status_ID]
            , [Name]
            , [Code]
            , [MUID]
            , [EnterDTM]
            , [EnterUserID]
            , [LastChgDTM]
            , [LastChgUserID]
        )
                FROM mdm.[tbl_2_147_HP] hp
                INNER JOIN [stg].[Lloyds_Line_Of_Business_Consolidated] stgp
                ON      hp.Code = stgp.Code
                    AND hp.Version_ID = @Version_ID
                    AND stgp.ImportStatus_ID = @StatusProcessing
                    AND stgp.Batch_ID = @Batch_ID
                    AND stgp.ImportType = @IT_Purge;
            END

            -- Delete orphaned files.
            IF EXISTS(SELECT 1 FROM #FileIDsToDelete)
            BEGIN
                DECLARE @File_ID mdm.IdList;
                INSERT INTO @File_ID
                SELECT ID 
                FROM #FileIDsToDelete;

                EXEC mdm.udpFilesDelete @File_ID = @File_ID
            END

            EXEC mdm.udpSecurityMemberProcessRebuildModelVersion @Version_ID, 1;

        END; --IF

        --Update the status after the delete
        UPDATE [stg].[Lloyds_Line_Of_Business_Consolidated]
            SET ImportStatus_ID = @StatusOK
            WHERE ImportType IN (@IT_Delete, @IT_Purge) AND ImportStatus_ID = @StatusProcessing AND Batch_ID = @Batch_ID;

        --Get the number of errors for the batch ID
        SELECT @ErrorCount = COUNT(ID) FROM [stg].[Lloyds_Line_Of_Business_Consolidated]
            WHERE Batch_ID = @Batch_ID AND ImportStatus_ID = @StatusError;

        -- Set the status of the batch as Not Running (Completed).
        -- Set the error member count.
        UPDATE mdm.tblStgBatch
            SET Status_ID = @Completed,
                LastRunEndDTM = GETUTCDATE(),
                LastRunEndUserID = @User_ID ,
                ErrorMemberCount = @ErrorCount
            WHERE ID = @Batch_ID

        IF @TranCounter = 0 COMMIT TRANSACTION; --Commit only if we are not nested

        RETURN 0;

    END TRY
    BEGIN CATCH
        SET NOCOUNT OFF;

        -- Get error info
        DECLARE
            @ErrorMessage NVARCHAR(4000),
            @ErrorSeverity INT,
            @ErrorState INT,
            @ErrorNumber INT,
            @ErrorLine INT,
            @ErrorProcedure NVARCHAR(126);
        EXEC mdm.udpGetErrorInfo
            @ErrorMessage = @ErrorMessage OUTPUT,
            @ErrorSeverity = @ErrorSeverity OUTPUT,
            @ErrorState = @ErrorState OUTPUT,
            @ErrorNumber = @ErrorNumber OUTPUT,
            @ErrorLine = @ErrorLine OUTPUT,
            @ErrorProcedure = @ErrorProcedure OUTPUT

        SET @ErrorMessage = CONCAT(@ErrorMessage, N', @ErrorNumber = ', @ErrorNumber, N', @ErrorProcedure = "', @ErrorProcedure, N'", line ', @ErrorLine);

        IF @TranCounter = 0 ROLLBACK TRANSACTION;
        ELSE IF XACT_STATE() <> -1 ROLLBACK TRANSACTION TX;

        RAISERROR(@ErrorMessage, @ErrorSeverity, @ErrorState);
        RETURN @OtherRuntimeError;

    END CATCH
        SET NOCOUNT OFF;
    END;