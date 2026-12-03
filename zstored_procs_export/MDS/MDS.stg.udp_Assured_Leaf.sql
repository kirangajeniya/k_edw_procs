-- Database: MDS
-- Schema: stg
-- Procedure: udp_Assured_Leaf

CREATE PROCEDURE [stg].[udp_Assured_Leaf]
@VersionName NVARCHAR(50), @LogFlag INT=0, @BatchTag NVARCHAR(50)=N'', @Batch_ID INT=NULL, @UserName NVARCHAR(100) = NULL, @User_ID INT = 0, @Debug BIT = 0
WITH EXECUTE AS 'mds_schema_user'
AS
BEGIN

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' [stg].[udp_Assured_Leaf]  start')

SET NOCOUNT ON;
DECLARE @Model_ID           INT,
@Version_ID                 INT,
@VersionStatus_ID           INT,
@VersionStatus_Committed    INT = 3,
@Entity_ID                  INT,
@MemberCount                INT = 0,
@ErrorCount                 INT = 0,
@NewBatch_ID                INT = 0,
@GetNewBatch_ID             INT = 0,
@CurrentHierarchy_ID        INT,
@Now                        DATETIME2,

-- member type constant
@LeafMemberTypeID           INT = 1,

-- attribute type constants
@FreeformTypeId             INT = 1,
@DomainTypeId               INT = 2,
@SystemTypeId               INT = 3,

-- transaction type constants
@StatusChangedId            INT = 2,
@AttributeChangedId         INT = 3,

-- error return code constants
@UserIDError                INT = 1,
@VersionNameError           INT = 3,
@UserPermissionError        INT = 4,
@VersionStatusError         INT = 5,
@NoRecordToProcessError     INT = 6,
@BatchIDAndBatchTagSpecifiedError   INT = 7,
@BatchStatusError           INT = 8,
@OtherRuntimeError          INT = 9,

-- batch status constants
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

--Special attribute values that are used as aliases for NULL, to allow Merge Optimistic mode to change values to NULL..
--When changing these values, also change them in the GetPostfixItemSql() method of \Core\BusinessLogic\BusinessRules\SqlGeneration\SqlGenerator.cs
@NULLNumber                 DECIMAL(38,0) = -98765432101234567890,
@NULLText                   NVARCHAR(10) = N'~NULL~',
@NULLDateTime               NVARCHAR(30) = N'5555-11-22T12:34:56',

--Validation status
@NewAwaitingValidation      INT = 0,
@AwaitingRevalidation       INT = 4,
@AwaitingDependentMemberRevalidation  INT = 5,

@DependentValidationStatus      INT,
@DependentEntityTable           SYSNAME,
@DependentAttributeColumnName   SYSNAME,

--Code generation
@AllowCodeGen               BIT = 0,
@StartCode                  BIGINT,
@EndCode                    BIGINT,
@NumberOfCodes              INT,

--Change Tracking Group
@ChangedAttributeID         INT,
@ChangedAttributeName       NVARCHAR(100),
@ChagendAttributeColumnName NVARCHAR(50),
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

--XACT_STATE() constants
@UncommittableTransaction   INT = -1;

DECLARE @MandatoryHierarchy TABLE
(
    Hierarchy_ID INT
);

SET @Model_ID = 2
SET @Entity_ID = 139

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

SELECT @Version_ID = ID, @VersionStatus_ID = Status_ID FROM mdm.tblModelVersion WHERE Model_ID = @Model_ID AND [Name] = @VersionName;

IF @Version_ID IS NULL BEGIN
    RAISERROR('MDSERR100036|The version name is not valid.', 16, 1);
    RETURN @VersionNameError;
END; --IF

--Ensure that Version is not committed
IF (@VersionStatus_ID = @VersionStatus_Committed) BEGIN
    RAISERROR('MDSERR310040|Data cannot be loaded into a committed version.', 16, 1);
    RETURN @VersionStatusError;
END;

-- Verify the entity is not a sync target.
IF EXISTS(
    SELECT 1 FROM mdm.tblSyncRelationship 
    WHERE   TargetEntity_ID = @Entity_ID
        AND TargetVersion_ID = @Version_ID)
BEGIN
    RAISERROR('MDSERR200220|The entity member(s) cannot be saved. The entity version is the target of a sync relationship.', 16, 1);
    RETURN;
END


IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check if there is any record to process.')

--Check if there is any record to process.
IF LEN(@BatchTag) > 0 BEGIN
    SELECT @MemberCount = COUNT(ID) FROM [stg].[Assured_Leaf]
        WHERE BatchTag = @BatchTag AND ImportStatus_ID = 0 -- Default
    IF @MemberCount = 0 BEGIN
        RETURN @NoRecordToProcessError;
    END; -- IF
END; -- IF
ELSE IF @Batch_ID IS NOT NULL BEGIN
    SELECT @MemberCount = COUNT(ID) FROM [stg].[Assured_Leaf]
        WHERE Batch_ID = @Batch_ID AND ImportStatus_ID = 0 -- Default
    IF @MemberCount = 0 BEGIN
        RETURN @NoRecordToProcessError;
    END; -- IF
END; -- IF

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' If neither @BatchTag nor @Batch_ID is specified assume that a blank @BatchTag is specified.')
-- If neither @BatchTag nor @Batch_ID is specified assume that a blank @BatchTag is specified.

IF @Batch_ID IS NULL AND LEN(@BatchTag) = 0 BEGIN
    SELECT @MemberCount = COUNT(ID) FROM [stg].[Assured_Leaf]
        WHERE (BatchTag IS NULL OR BatchTag = N'') AND ImportStatus_ID = 0 -- Default
    IF @MemberCount = 0 BEGIN
        RETURN @NoRecordToProcessError;
    END; -- IF
END; -- IF

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check if there is any record with an invalid status.')
--Check if there is any record with an invalid status.
IF LEN(@BatchTag) > 0 BEGIN
    -- Determine if there is a running batch with the given batch tag.
    DECLARE @IsBatchTagRunning BIT =
        CASE WHEN EXISTS (SELECT 1
                          FROM mdm.tblStgBatch
                          WHERE
                                LTRIM(RTRIM(BatchTag)) = @BatchTag
                            AND Status_ID = @Running)
        THEN 1 ELSE 0 END;

    IF      @IsBatchTagRunning = 1
        AND EXISTS (SELECT 1
               FROM [stg].[Assured_Leaf]
               WHERE
                     BatchTag = @BatchTag
                 AND ImportStatus_ID = 0 -- Default
                 )
    BEGIN
        RAISERROR('MDSERR310029|The status of the specified batch is not valid.', 16, 1);
        RETURN @BatchStatusError;
    END; -- IF
END; -- IF

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' IF @Batch_ID IS NOT NULL (check batch status).')
IF @Batch_ID IS NOT NULL BEGIN
    DECLARE @BatchStatus_ID INT = (SELECT Status_ID FROM mdm.tblStgBatch WHERE ID = @Batch_ID);
    IF @BatchStatus_ID IN (@Running, @QueueToClear, @Cleared)
        AND EXISTS (
            SELECT ID
            FROM [stg].[Assured_Leaf]
            WHERE
                    Batch_ID = @Batch_ID
                AND ImportStatus_ID = 0 -- Default
                )
    BEGIN
        RAISERROR('MDSERR310029|The status of the specified batch is not valid.', 16, 1);
        RETURN @BatchStatusError;
    END; -- IF
END; -- IF

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' IF @Batch_ID IS NOT NULL.')
IF @Batch_ID IS NOT NULL  BEGIN
    IF NOT EXISTS (SELECT ID FROM mdm.tblStgBatch WHERE ID = @Batch_ID AND Status_ID NOT IN (@Running, @QueueToClear, @Cleared)
                   AND Version_ID = @Version_ID AND Entity_ID = @Entity_ID AND MemberType_ID = 1) BEGIN
        SET @GetNewBatch_ID = @BatchIDNotFound
    END; --IF
END; --IF
ELSE BEGIN
    -- Check if udpEntityStagingFlagForProcessing already assigned a new batch ID (in this case the status is QueuedToRun).
    SELECT TOP 1 @Batch_ID = ID FROM mdm.tblStgBatch
        WHERE BatchTag = @BatchTag AND Status_ID = @QueuedToRun
        AND Version_ID = @Version_ID AND Entity_ID = @Entity_ID AND MemberType_ID = @LeafMemberTypeID ORDER BY ID DESC

    IF @Batch_ID IS NULL BEGIN
        SET @GetNewBatch_ID = @BatchIDForBatchTagNotFound
    END; --IF
    ELSE BEGIN
        -- Set the member count
        UPDATE mdm.tblStgBatch
        SET TotalMemberCount = @MemberCount
        WHERE BatchTag = @BatchTag AND Status_ID = @QueuedToRun
            AND Version_ID = @Version_ID AND Entity_ID = @Entity_ID AND MemberType_ID = @LeafMemberTypeID
    END; --IF
END; --IF

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' IF @GetNewBatch_ID IN (@BatchIDNotFound, @BatchIDForBatchTagNotFound)')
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
        1,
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
        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' @GetNewBatch_ID = @BatchIDNotFound')
        UPDATE [stg].[Assured_Leaf]
        SET Batch_ID = @NewBatch_ID
        WHERE Batch_ID = @Batch_ID AND ImportStatus_ID = 0 -- Default
    END; --IF
    ELSE BEGIN
        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' @GetNewBatch_ID <> @BatchIDNotFound')
        UPDATE [stg].[Assured_Leaf]
        SET Batch_ID = @NewBatch_ID
        WHERE BatchTag = @BatchTag AND ImportStatus_ID = 0 -- Default
    END; --IF

    SET @Batch_ID = @NewBatch_ID;
END --IF
ELSE BEGIN
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' The user specified a valid batch ID.')
    -- The user specified a valid batch ID.
    -- Set the status of the batch as Running and set the total member count.
    UPDATE mdm.tblStgBatch
    SET Status_ID = @Running,
        TotalMemberCount = @MemberCount,
        LastRunStartDTM = GETUTCDATE(),
        LastRunStartUserID = @User_ID
    WHERE ID = @Batch_ID
END; --IF

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Populate @UsedImportTypes')
DECLARE @UsedImportTypes TABLE
(
    ImportType TINYINT PRIMARY KEY
)
INSERT INTO @UsedImportTypes
SELECT DISTINCT ImportType
FROM [stg].[Assured_Leaf]
WHERE ImportStatus_ID = 0 -- Default
    AND Batch_ID = @Batch_ID;

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check for Error 210001- Multiple Records for the same member record')
--Error Check all staged members
--Error 210001 Binary Location 2^1: Multiple Records for the same member record
UPDATE stgl
SET ErrorCode = stgl.ErrorCode | 2
FROM [stg].[Assured_Leaf] stgl
INNER JOIN [stg].[Assured_Leaf] stgl2
ON      stgl.Code = stgl2.Code
    AND stgl.ID <> stgl2.ID
    AND stgl.Batch_ID = stgl2.Batch_ID
WHERE stgl.ImportStatus_ID = 0 -- Default
    AND stgl.Batch_ID = @Batch_ID;
    
-- skip DBA and auto-gen Code check for Delete/Purge
IF EXISTS(SELECT 1 FROM @UsedImportTypes WHERE ImportType IN (1/*Insert*/, 2/*MergeOverwrite*/, 0/*MergeOptimistic*/))
BEGIN


IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([Assured Client]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[Assured Client]', inserted.[Assured Client], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Assured_Leaf] stgl
LEFT JOIN mdm.tbl_2_141_EN dm
ON      stgl.[Assured Client] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[Assured Client],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([Domestic Parent]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[Domestic Parent]', inserted.[Domestic Parent], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Assured_Leaf] stgl
LEFT JOIN mdm.tbl_2_141_EN dm
ON      stgl.[Domestic Parent] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[Domestic Parent],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([Global Parent]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[Global Parent]', inserted.[Global Parent], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Assured_Leaf] stgl
LEFT JOIN mdm.tbl_2_141_EN dm
ON      stgl.[Global Parent] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[Global Parent],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([Project Policy]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[Project Policy]', inserted.[Project Policy], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Assured_Leaf] stgl
LEFT JOIN mdm.tbl_2_59_EN dm
ON      stgl.[Project Policy] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[Project Policy],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([Project Related Party]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[Project Related Party]', inserted.[Project Related Party], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Assured_Leaf] stgl
LEFT JOIN mdm.tbl_2_141_EN dm
ON      stgl.[Project Related Party] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[Project Related Party],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([Status]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[Status]', inserted.[Status], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Assured_Leaf] stgl
LEFT JOIN mdm.tbl_2_143_EN dm
ON      stgl.[Status] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[Status],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([Reason to Exclude]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[Reason to Exclude]', inserted.[Reason to Exclude], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Assured_Leaf] stgl
LEFT JOIN mdm.tbl_2_135_EN dm
ON      stgl.[Reason to Exclude] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[Reason to Exclude],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL


    IF (@AllowCodeGen = 0)
    BEGIN
        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check for Error 210035- Code generation is not allowed for the entity, Code is Mandatory')
        --Error 210035 Binary Location 2^5: Code generation is not allowed for the entity, Code is Mandatory
        UPDATE [stg].[Assured_Leaf]
        SET ErrorCode = ErrorCode | 32
        WHERE ISNULL(Code, N'') = N'' AND ImportStatus_ID = 0 -- Default
            AND Batch_ID = @Batch_ID;
    END
    ELSE
    BEGIN
        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check for Error 210035- Code generation is allowed for the entity and the Code is an empty string (NULL is allowed)')
        --Error 210035 Binary Location 2^5: Code generation is allowed for the entity and the Code is an empty string (NULL is allowed).
        UPDATE [stg].[Assured_Leaf]
        SET ErrorCode = ErrorCode | 32
        WHERE Code = N'' AND ImportStatus_ID = 0 -- Default
            AND Batch_ID = @Batch_ID;

    END; --IF
END -- IF Insert/Merge


IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check for Error 210041- ROOT is not a valid MemberCode')
--Error 210041 Binary Location 2^6: ROOT is not a valid MemberCode
UPDATE [stg].[Assured_Leaf]
SET ErrorCode = ErrorCode | 64
WHERE UPPER(Code) = N'ROOT' AND ImportStatus_ID = 0 -- Default
    AND Batch_ID = @Batch_ID;

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check for Error 210042- MDMUnused is not a valid MemberCode')
--Error 210042 Binary Location 2^7: MDMUnused is not a valid MemberCode
UPDATE [stg].[Assured_Leaf]
SET ErrorCode = ErrorCode | 128
WHERE UPPER(Code) = N'MDMUNUSED' AND ImportStatus_ID = 0 -- Default
    AND Batch_ID = @Batch_ID;

IF EXISTS(SELECT 1 FROM @UsedImportTypes WHERE ImportType IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/))
BEGIN
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Populate a temp table of MemberCodes to be removed (soft-deleted or purged).')
    -- Populate a temp table of MemberCodes to be removed (soft-deleted or purged).
    CREATE TABLE #MembersToRemove
    (
         Member_ID  INT
        ,Staging_ID INT NOT NULL
        ,MemberCode NVARCHAR(250) COLLATE DATABASE_DEFAULT
        ,IsPurge    BIT NOT NULL -- 0 Delete, 1 Purge
        ,SetToNull  BIT NOT NULL
        ,IsActive   BIT NOT NULL
    );
    CREATE UNIQUE CLUSTERED INDEX #ix_MembersToRemove_IsPurge_Member_ID_IsActive ON #MembersToRemove(IsPurge, Member_ID, IsActive);
    CREATE UNIQUE INDEX #ix_MembersToRemove_SetToNull_Member_ID ON #MembersToRemove(SetToNull, Member_ID);

    INSERT INTO #MembersToRemove(Member_ID, Staging_ID, MemberCode, IsPurge, SetToNull, IsActive)
    SELECT en.ID
        , stgl.ID
        , stgl.Code
        , CASE WHEN stgl.ImportType IN (4/*Purge*/, 6/*PurgeSetNullToRef*/) THEN 1 ELSE 0 END -- IsPurge
        , CASE WHEN stgl.ImportType IN (5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/) THEN 1 ELSE 0 END -- SetToNull
        , CASE WHEN en.Status_ID = 1/*Active*/ THEN 1 ELSE 0 END -- IsActive
    FROM [stg].[Assured_Leaf] stgl
    LEFT JOIN mdm.[tbl_2_139_EN] en
    ON      en.Version_ID = @Version_ID
        AND stgl.Code = en.Code
    WHERE   stgl.ImportType IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
        AND stgl.ImportStatus_ID = 0-- Default
        AND stgl.Batch_ID = @Batch_ID;

    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Populate @BadMemberCodes TABLE.')
    DECLARE @BadMemberCodes TABLE
    (
        Staging_ID INT PRIMARY KEY
    )
    DELETE #MembersToRemove
    OUTPUT deleted.Staging_ID
    INTO @BadMemberCodes
    WHERE   Member_ID IS NULL
        OR (    IsPurge = 0  -- Cannot delete an already deleted member
            AND IsActive = 0)

    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check for Error 300002- The member code is not valid')
    --Error 300002 Binary Location 2^8: The member code is not valid
    UPDATE stgl
    SET ErrorCode = ErrorCode | 256
    FROM [stg].[Assured_Leaf] stgl
    INNER JOIN @BadMemberCodes bmc
    ON stgl.ID = bmc.Staging_ID
END -- IF Delete or Purge

IF EXISTS(SELECT 1 FROM @UsedImportTypes WHERE ImportType = 1/*Insert*/)
BEGIN
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check for Error 300003 (Insert)- The Member code already exists')
    --Error 300003 Binary Location 2^9: The Member code already exists
    --Verify uniqueness of Code against the entity table
    UPDATE sc
    SET ErrorCode = ErrorCode | 512
    FROM [stg].[Assured_Leaf] sc
    INNER JOIN mdm.[tbl_2_139_EN] AS tSource
    ON sc.Code = tSource.Code
    WHERE   tSource.Status_ID = 1 -- Active
        AND tSource.Version_ID = @Version_ID
        AND sc.ImportType = 1/*Insert*/
        AND sc.ImportStatus_ID = 0 -- Default
        AND sc.Batch_ID = @Batch_ID;
END -- IF Insert

IF EXISTS(SELECT 1 FROM @UsedImportTypes WHERE ImportType IN (0/*MergeOptimistic*/, 2/*MergeOverwrite*/))
BEGIN
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check for Error 300003 (MergeOptimistic, MergeOverwrite)- The Member code already exists')
    --Error 300003 Binary Location 2^9: The Member code already exists
    --Verify uniqueness of the new code against the entity table
    UPDATE sc
    SET ErrorCode = ErrorCode | 512
    FROM [stg].[Assured_Leaf] sc
    INNER JOIN mdm.[tbl_2_139_EN] AS tSource
    ON sc.NewCode = tSource.Code
    WHERE   tSource.Status_ID = 1 -- Active
        AND tSource.Version_ID = @Version_ID
        AND sc.ImportType IN (0/*MergeOptimistic*/, 2/*MergeOverwrite*/)
        AND sc.ImportStatus_ID = 0 -- Default
        AND sc.Batch_ID = @Batch_ID;
END -- IF Merge

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check for Error 210058- Invalid ImportType')
--Error 210058 Binary Location 2^10: Invalid ImportType
UPDATE [stg].[Assured_Leaf]
SET ErrorCode = ErrorCode | 1024
WHERE ImportType > 6/*max*/ AND ImportStatus_ID = 0 -- Default
    AND Batch_ID = @Batch_ID;

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Set ImportStatus on all records with at least one error')
--Set ImportStatus on all records with at least one error
UPDATE [stg].[Assured_Leaf]
SET ImportStatus_ID = 2 -- Error
WHERE ErrorCode > 0 AND ImportStatus_ID = 0 -- Default
    AND Batch_ID = @Batch_ID;

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Start transaction')
--Start transaction, being careful to check if we are nested
DECLARE @TranCounter INT;
SET @TranCounter = @@TRANCOUNT;
IF @TranCounter > 0 SAVE TRANSACTION TX;
ELSE BEGIN TRANSACTION;

BEGIN TRY
IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Get all the non-system attributes plus name and code attribute info for current entity')
-- get all the non-system attributes plus name and code attribute info for current entity
-- We need track entity attribute change for 3 scenarios
-- 0x1. The attribute has a tracking group
-- 0x10. The attribute is self referencing DBA
-- 0x100. The entity is a DBA, The attribute is used in BR changeValue by dependent entity
DECLARE @TrackingAttributeInfo TABLE
(
    AttributeID         INT NOT NULL PRIMARY KEY,
    AttributeName       NVARCHAR(100) COLLATE DATABASE_DEFAULT NOT NULL,
    AttributeColumnName SYSNAME,
    AttributeTypeID     TINYINT,
    ChangeTrackingGroupID    INT,
    TrackingType        TINYINT NOT NULL,
    DomainEntityID      INT,
    DomainEntityTableName SYSNAME NULL
);

INSERT INTO @TrackingAttributeInfo (
    AttributeID,
    AttributeName,
    AttributeColumnName,
    AttributeTypeID,
    ChangeTrackingGroupID,
    TrackingType,
    DomainEntityID,
    DomainEntityTableName
)
SELECT DISTINCT
    attr.ID,
    attr.Name,
    attr.TableColumn,
    attr.AttributeType_ID,
    attr.ChangeTrackingGroup,
    CASE WHEN attr.ChangeTrackingGroup <> 0 THEN 1 ELSE 0 END, --1. The attribute has a tracking group
    attr.DomainEntity_ID,
    ent.EntityTable
FROM mdm.tblAttribute attr
LEFT JOIN mdm.tblEntity ent ON ent.ID = attr.DomainEntity_ID
WHERE
    attr.Entity_ID = @Entity_ID AND
    attr.MemberType_ID = @LeafMemberTypeID AND
    (attr.IsSystem = 0 OR attr.IsCode = 1 OR attr.IsName = 1); -- Exclude system attributes other than Code and Name.

--2. The attribute is self referencing DBA
UPDATE a
SET TrackingType = TrackingType | 2
FROM @TrackingAttributeInfo a
INNER JOIN mdm.tblDerivedHierarchyDetail d
    ON a.DomainEntityID = @Entity_ID
       AND a.AttributeID = d.Foreign_ID
       AND d.ForeignParent_ID = @Entity_ID

--3. The entity is a DBA, The attribute is used in BR changeValue by dependent entity
UPDATE a
SET TrackingType = TrackingType | 4
FROM @TrackingAttributeInfo a
INNER JOIN mdm.viw_SYSTEM_BUSINESSRULES_ATTRIBUTE_INHERITANCE_HIERARCHY i
    ON i.ParentAttributeName = a.AttributeName AND i.ParentEntityID = @Entity_ID

DELETE @TrackingAttributeInfo
WHERE TrackingType = 0

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Store the changed attribute name and Member_ID for the changed row.')
--store the changed attribute name and Member_ID for the changed row
--This must be temp tables vs. table variables because we need to reference it in dynamic SQL.
CREATE TABLE #MemberAttributeWorkingSet (
    MemberID                INT NOT NULL,
    AttributeID             INT  NOT NULL
);

CREATE INDEX #ix_MemberAttributeWorkingSet_MemberID_AttributeID ON #MemberAttributeWorkingSet(MemberID, AttributeID);

IF @AllowCodeGen = 1
BEGIN
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Gather up the valid user provided codes.')
    --Gather up the valid user provided codes.
    DECLARE @CodesToProcess mdm.MemberCodes;

    INSERT @CodesToProcess (MemberCode)
    SELECT Code FROM [stg].[Assured_Leaf]
    WHERE ErrorCode = 0 AND ImportStatus_ID = 0 -- Default
        AND Batch_ID = @Batch_ID AND Code IS NOT NULL;

    INSERT @CodesToProcess (MemberCode)
    SELECT NewCode FROM [stg].[Assured_Leaf]
    WHERE ErrorCode = 0 AND ImportStatus_ID = 0 -- Default
        AND Batch_ID = @Batch_ID AND NewCode IS NOT NULL;

    --Process the user-provided codes to update the code gen info table with the largest one.
    EXEC mdm.udpProcessCodes @Entity_ID, @CodesToProcess;

    --If code generation is allowed populate new codes into the staging table.
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Generate the codes.')
    --Generate the codes.
    SELECT @NumberOfCodes = COUNT(*) FROM [stg].[Assured_Leaf]
    WHERE ImportStatus_ID = 0 -- Default
        AND Batch_ID = @Batch_ID AND Code IS NULL;

    EXEC mdm.udpGenerateCodeRange @Entity_ID = @Entity_ID, @NumberOfCodesToGenerate = @NumberOfCodes, @CodeRangeStart = @StartCode OUTPUT, @CodeRangeEnd = @EndCode OUTPUT;

    DECLARE @CodeCounter BIGINT = @StartCode - 1;

    --Set generated codes into the staging table.
    UPDATE [stg].[Assured_Leaf]
    SET @CodeCounter += 1,
        Code = CONVERT(NVARCHAR(25), @CodeCounter)
    WHERE ImportStatus_ID = 0 -- Default
        AND Batch_ID = @Batch_ID AND Code IS NULL;

END; -- IF

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Table for transaction log.')
--Table for transaction log
CREATE TABLE #TRANLOG
(
     MemberID    INT
    ,MemberMUID  UNIQUEIDENTIFIER
    ,Code       NVARCHAR(250) COLLATE DATABASE_DEFAULT
    ,New_Code    NVARCHAR(250) COLLATE DATABASE_DEFAULT
    ,Name       NVARCHAR(250) COLLATE DATABASE_DEFAULT NULL
    ,New_Name    NVARCHAR(250) COLLATE DATABASE_DEFAULT NULL

        ,uda_139_2801 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2802 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2803 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2804 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2805 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2806 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2807 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2808 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2809 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2810 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2811 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2812 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2813 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2814 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2815 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2816 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2817 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2818 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2819 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2820 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2821 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2822 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2823 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2824 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_139_2825 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2801 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2802 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2803 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2804 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2805 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2806 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2807 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2808 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2809 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2810 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2811 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2812 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2813 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2814 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2815 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2816 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2817 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2818 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2819 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2820 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2821 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2822 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2823 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2824 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_139_2825 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
);

IF EXISTS(SELECT 1 FROM @UsedImportTypes WHERE ImportType IN (0/*MergeOptimistic*/, 1/*Insert*/, 2/*MergeOverwrite*/))
BEGIN
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Set ImportStatus_ID to Processing for new members.')
    --Process Insert all new error free records into MDS internal table.
    UPDATE stgl
    SET ImportStatus_ID = 3 -- Processing
    FROM [stg].[Assured_Leaf] stgl
    LEFT JOIN  mdm.[tbl_2_139_EN] en
    ON      stgl.Code = en.Code
        AND en.Status_ID = 1 -- Active
        AND en.Version_ID = @Version_ID
    WHERE stgl.Batch_ID = @Batch_ID
        AND stgl.ImportType IN (0/*MergeOptimistic*/, 1/*Insert*/, 2/*MergeOverwrite*/)
        AND stgl.ImportStatus_ID = 0 -- Default
        AND en.Code IS NULL;

    IF @LogFlag != 1
    BEGIN
        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Insert into EN table (@LogFlag != 1).')

        INSERT INTO mdm.[tbl_2_139_EN]
        (
            Version_ID,
            Status_ID,
            ValidationStatus_ID,
            Name,
            Code,
            EnterDTM,
            EnterUserID,
            EnterVersionID,
            LastChgDTM,
            LastChgUserID,
            LastChgVersionID
                ,[uda_139_2801] --[Assured Legal Name]
                ,[uda_139_2807] --[Client Group Reporting Name]
                ,[uda_139_2810] --[Start Date]
                ,[uda_139_2811] --[Change Description]
                ,[uda_139_2812] --[Assured Name]
                ,[uda_139_2813] --[Assured D&B]
                ,[uda_139_2814] --[Assured Address Line 1]
                ,[uda_139_2815] --[Assured Address Line 2]
                ,[uda_139_2816] --[Assured Address Line 3]
                ,[uda_139_2817] --[Assured Address Line 4]
                ,[uda_139_2818] --[Assured Address Line 5]
                ,[uda_139_2819] --[Assured Postal Code]
                ,[uda_139_2820] --[Assured State]
                ,[uda_139_2821] --[Assured Country]
                ,[uda_139_2822] --[Assured Region]
                ,[uda_139_2823] --[Assured Phone Number]
                ,[uda_139_2824] --[Assured NAIC Industry Code]
                ,[uda_139_2825] --[Total Premium USD]
                ,[uda_139_2802] --[Assured Client]
                ,[uda_139_2803] --[Domestic Parent]
                ,[uda_139_2804] --[Global Parent]
                ,[uda_139_2805] --[Project Policy]
                ,[uda_139_2806] --[Project Related Party]
                ,[uda_139_2808] --[Status]
                ,[uda_139_2809] --[Reason to Exclude]
        ) 
        SELECT
            @Version_ID,
            1,
            @NewAwaitingValidation,
            stgl.Name,
            stgl.Code,
            GETUTCDATE(),
            @User_ID,
            @Version_ID,
            GETUTCDATE(),
            @User_ID,
            @Version_ID,NULLIF(stgl.[Assured Legal Name],@NULLText),
NULLIF(stgl.[Client Group Reporting Name],@NULLText),
NULLIF(stgl.[Start Date],@NULLDateTime),
NULLIF(stgl.[Change Description],@NULLText),
NULLIF(stgl.[Assured Name],@NULLText),
NULLIF(stgl.[Assured D&B],@NULLText),
NULLIF(stgl.[Assured Address Line 1],@NULLText),
NULLIF(stgl.[Assured Address Line 2],@NULLText),
NULLIF(stgl.[Assured Address Line 3],@NULLText),
NULLIF(stgl.[Assured Address Line 4],@NULLText),
NULLIF(stgl.[Assured Address Line 5],@NULLText),
NULLIF(stgl.[Assured Postal Code],@NULLText),
NULLIF(stgl.[Assured State],@NULLText),
NULLIF(stgl.[Assured Country],@NULLText),
NULLIF(stgl.[Assured Region],@NULLText),
NULLIF(stgl.[Assured Phone Number],@NULLText),
NULLIF(stgl.[Assured NAIC Industry Code],@NULLText),
NULLIF(stgl.[Total Premium USD],@NULLNumber),CASE WHEN stgl.[Assured Client] = @NULLText THEN NULL ELSE [Assured Client].ID END,
CASE WHEN stgl.[Domestic Parent] = @NULLText THEN NULL ELSE [Domestic Parent].ID END,
CASE WHEN stgl.[Global Parent] = @NULLText THEN NULL ELSE [Global Parent].ID END,
CASE WHEN stgl.[Project Policy] = @NULLText THEN NULL ELSE [Project Policy].ID END,
CASE WHEN stgl.[Project Related Party] = @NULLText THEN NULL ELSE [Project Related Party].ID END,
CASE WHEN stgl.[Status] = @NULLText THEN NULL ELSE [Status].ID END,
CASE WHEN stgl.[Reason to Exclude] = @NULLText THEN NULL ELSE [Reason to Exclude].ID END
        FROM [stg].[Assured_Leaf] stgl 
LEFT JOIN mdm.tbl_2_141_EN [Assured Client]
ON      stgl.[Assured Client] = [Assured Client].Code
    AND [Assured Client].Version_ID = @Version_ID
    AND [Assured Client].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_141_EN [Domestic Parent]
ON      stgl.[Domestic Parent] = [Domestic Parent].Code
    AND [Domestic Parent].Version_ID = @Version_ID
    AND [Domestic Parent].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_141_EN [Global Parent]
ON      stgl.[Global Parent] = [Global Parent].Code
    AND [Global Parent].Version_ID = @Version_ID
    AND [Global Parent].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Project Policy]
ON      stgl.[Project Policy] = [Project Policy].Code
    AND [Project Policy].Version_ID = @Version_ID
    AND [Project Policy].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_141_EN [Project Related Party]
ON      stgl.[Project Related Party] = [Project Related Party].Code
    AND [Project Related Party].Version_ID = @Version_ID
    AND [Project Related Party].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_143_EN [Status]
ON      stgl.[Status] = [Status].Code
    AND [Status].Version_ID = @Version_ID
    AND [Status].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_135_EN [Reason to Exclude]
ON      stgl.[Reason to Exclude] = [Reason to Exclude].Code
    AND [Reason to Exclude].Version_ID = @Version_ID
    AND [Reason to Exclude].Status_ID = 1 -- Active
        WHERE stgl.ImportStatus_ID = 3 -- Processing 
            AND stgl.Batch_ID = @Batch_ID;
        
        END
    ELSE
    BEGIN
        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Insert into EN table (@LogFlag = 1).')
        INSERT INTO mdm.[tbl_2_139_EN]
        (
            Version_ID,
            Status_ID,
            ValidationStatus_ID,
            Name,
            Code,
            EnterDTM,
            EnterUserID,
            EnterVersionID,
            LastChgDTM,
            LastChgUserID,
            LastChgVersionID
                ,[uda_139_2801] --[Assured Legal Name]
                ,[uda_139_2807] --[Client Group Reporting Name]
                ,[uda_139_2810] --[Start Date]
                ,[uda_139_2811] --[Change Description]
                ,[uda_139_2812] --[Assured Name]
                ,[uda_139_2813] --[Assured D&B]
                ,[uda_139_2814] --[Assured Address Line 1]
                ,[uda_139_2815] --[Assured Address Line 2]
                ,[uda_139_2816] --[Assured Address Line 3]
                ,[uda_139_2817] --[Assured Address Line 4]
                ,[uda_139_2818] --[Assured Address Line 5]
                ,[uda_139_2819] --[Assured Postal Code]
                ,[uda_139_2820] --[Assured State]
                ,[uda_139_2821] --[Assured Country]
                ,[uda_139_2822] --[Assured Region]
                ,[uda_139_2823] --[Assured Phone Number]
                ,[uda_139_2824] --[Assured NAIC Industry Code]
                ,[uda_139_2825] --[Total Premium USD]
                ,[uda_139_2802] --[Assured Client]
                ,[uda_139_2803] --[Domestic Parent]
                ,[uda_139_2804] --[Global Parent]
                ,[uda_139_2805] --[Project Policy]
                ,[uda_139_2806] --[Project Related Party]
                ,[uda_139_2808] --[Status]
                ,[uda_139_2809] --[Reason to Exclude]
        )
        
        -- Need to capture new member IDs for updating self-referencing DBAs
        OUTPUT inserted.ID, inserted.Code
            INTO #TRANLOG(MemberID, Code)
        SELECT
            @Version_ID,
            1,
            @NewAwaitingValidation,
            stgl.Name,
            stgl.Code,
            GETUTCDATE(),
            @User_ID,
            @Version_ID,
            GETUTCDATE(),
            @User_ID,
            @Version_ID,NULLIF(stgl.[Assured Legal Name],@NULLText),
NULLIF(stgl.[Client Group Reporting Name],@NULLText),
NULLIF(stgl.[Start Date],@NULLDateTime),
NULLIF(stgl.[Change Description],@NULLText),
NULLIF(stgl.[Assured Name],@NULLText),
NULLIF(stgl.[Assured D&B],@NULLText),
NULLIF(stgl.[Assured Address Line 1],@NULLText),
NULLIF(stgl.[Assured Address Line 2],@NULLText),
NULLIF(stgl.[Assured Address Line 3],@NULLText),
NULLIF(stgl.[Assured Address Line 4],@NULLText),
NULLIF(stgl.[Assured Address Line 5],@NULLText),
NULLIF(stgl.[Assured Postal Code],@NULLText),
NULLIF(stgl.[Assured State],@NULLText),
NULLIF(stgl.[Assured Country],@NULLText),
NULLIF(stgl.[Assured Region],@NULLText),
NULLIF(stgl.[Assured Phone Number],@NULLText),
NULLIF(stgl.[Assured NAIC Industry Code],@NULLText),
NULLIF(stgl.[Total Premium USD],@NULLNumber),CASE WHEN stgl.[Assured Client] = @NULLText THEN NULL ELSE [Assured Client].ID END,
CASE WHEN stgl.[Domestic Parent] = @NULLText THEN NULL ELSE [Domestic Parent].ID END,
CASE WHEN stgl.[Global Parent] = @NULLText THEN NULL ELSE [Global Parent].ID END,
CASE WHEN stgl.[Project Policy] = @NULLText THEN NULL ELSE [Project Policy].ID END,
CASE WHEN stgl.[Project Related Party] = @NULLText THEN NULL ELSE [Project Related Party].ID END,
CASE WHEN stgl.[Status] = @NULLText THEN NULL ELSE [Status].ID END,
CASE WHEN stgl.[Reason to Exclude] = @NULLText THEN NULL ELSE [Reason to Exclude].ID END
        FROM [stg].[Assured_Leaf] stgl 
LEFT JOIN mdm.tbl_2_141_EN [Assured Client]
ON      stgl.[Assured Client] = [Assured Client].Code
    AND [Assured Client].Version_ID = @Version_ID
    AND [Assured Client].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_141_EN [Domestic Parent]
ON      stgl.[Domestic Parent] = [Domestic Parent].Code
    AND [Domestic Parent].Version_ID = @Version_ID
    AND [Domestic Parent].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_141_EN [Global Parent]
ON      stgl.[Global Parent] = [Global Parent].Code
    AND [Global Parent].Version_ID = @Version_ID
    AND [Global Parent].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Project Policy]
ON      stgl.[Project Policy] = [Project Policy].Code
    AND [Project Policy].Version_ID = @Version_ID
    AND [Project Policy].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_141_EN [Project Related Party]
ON      stgl.[Project Related Party] = [Project Related Party].Code
    AND [Project Related Party].Version_ID = @Version_ID
    AND [Project Related Party].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_143_EN [Status]
ON      stgl.[Status] = [Status].Code
    AND [Status].Version_ID = @Version_ID
    AND [Status].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_135_EN [Reason to Exclude]
ON      stgl.[Reason to Exclude] = [Reason to Exclude].Code
    AND [Reason to Exclude].Version_ID = @Version_ID
    AND [Reason to Exclude].Status_ID = 1 -- Active
        WHERE stgl.ImportStatus_ID = 3 -- Processing 
            AND stgl.Batch_ID = @Batch_ID;
    
    END; --IF

    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' SELECT TOP 1 @ChangedAttributeID = AttributeID.')
    SELECT TOP 1 @ChangedAttributeID = AttributeID, @ChangedAttributeName = AttributeName
    FROM @TrackingAttributeInfo
    ORDER BY AttributeID

    WHILE @@ROWCOUNT > 0
    BEGIN
        -- All new insert entity will be in tracking working set
        SET @SQLCTG = N'
        INSERT INTO #MemberAttributeWorkingSet
        SELECT DISTINCT en.ID, ' + CAST (@ChangedAttributeID AS NVARCHAR(10)) + N'
        FROM [stg].[Assured_Leaf] stgl
        INNER JOIN [mdm].[tbl_2_139_EN] en
        ON      en.Code = stgl.Code
            AND en.Status_ID = 1 -- Active
            AND en.Version_ID = @Version_ID
        WHERE stgl.ImportStatus_ID = 3-- Processing
            AND stgl.Batch_ID = @Batch_ID
            AND stgl.' + QUOTENAME(@ChangedAttributeName) + N' IS NOT NULL; ';

        EXEC sp_executesql @SQLCTG, N'@Batch_ID INT, @Version_ID INT', @Batch_ID, @Version_ID;

      SELECT TOP 1 @ChangedAttributeID = AttributeID, @ChangedAttributeName = AttributeName
      FROM @TrackingAttributeInfo
      WHERE AttributeID > @ChangedAttributeID
      ORDER BY AttributeID
    END

    -- Inserting records is done. Updated the status.
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Inserting records is done. Updated the status')

    UPDATE [stg].[Assured_Leaf]
    SET ImportStatus_ID = 1 -- OK
    WHERE ImportStatus_ID = 3 -- Processing 
        AND Batch_ID = @Batch_ID;
END; -- Insert or Merge

IF EXISTS(SELECT 1 FROM @UsedImportTypes WHERE ImportType IN (0/*MergeOptimistic*/, 2/*MergeOverwrite*/))
BEGIN
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Set status to process updates.')
    -- Set status to process updates.
    UPDATE stgl
    SET ImportStatus_ID = 3 -- Processing
    FROM [stg].[Assured_Leaf] stgl
    INNER JOIN mdm.[tbl_2_139_EN] en
    ON      stgl.Code = en.Code
        AND en.Status_ID = 1 -- Active
        AND en.Version_ID = @Version_ID
    WHERE   stgl.ImportType in (0/*MergeOptimistic*/, 2/*MergeOverwrite*/)
        AND stgl.ImportStatus_ID = 0 -- Default
        AND stgl.Batch_ID = @Batch_ID;

    --Process Updates

    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Tracking updates.')
    -- Tracking updates
    SELECT TOP 1 @ChangedAttributeID = AttributeID, @ChangedAttributeName = AttributeName, @ChagendAttributeColumnName = AttributeColumnName,
                 @ChangedAttributeType_ID = AttributeTypeID, @ChangedAttributeDomainEntityTableName = DomainEntityTableName
    FROM @TrackingAttributeInfo
    ORDER BY AttributeID

    WHILE @@ROWCOUNT > 0
    BEGIN
        IF @ChangedAttributeType_ID = @AttributeType_Domain
        BEGIN
            -- Update change tracking mask for merge optimistic.
            SET @SQLCTG = N'
            INSERT INTO #MemberAttributeWorkingSet
            SELECT DISTINCT
                en.ID,
                ' + CAST (@ChangedAttributeID AS NVARCHAR(10)) + N'
            FROM mdm.[tbl_2_139_EN] en
            INNER JOIN [stg].[Assured_Leaf] stgl
            ON      en.Code = stgl.Code
                AND en.Status_ID = 1 -- Active
                AND en.Version_ID = @Version_ID
                AND stgl.ImportStatus_ID = 3-- Processing
                AND stgl.Batch_ID = @Batch_ID
                AND stgl.ImportType = 0/*MergeOptimistic*/
                AND stgl.' + QUOTENAME(@ChangedAttributeName) + N' IS NOT NULL
            LEFT JOIN [mdm].' + QUOTENAME(@ChangedAttributeDomainEntityTableName) + N' domain ON domain.Code = stgl.' + QUOTENAME(@ChangedAttributeName) + N'
                AND domain.Status_ID = 1 -- Active
                AND domain.Version_ID = @Version_ID
            WHERE
                ISNULL(NULLIF(domain.ID, en.' + QUOTENAME(@ChagendAttributeColumnName) + N'), NULLIF(en.' + QUOTENAME(@ChagendAttributeColumnName) + N', domain.ID)) IS NOT NULL;
                ';

            EXEC sp_executesql @SQLCTG, N'@Version_ID INT, @Batch_ID INT', @Version_ID, @Batch_ID;

            -- Update change tracking mask for merge overwrite.
            SET @SQLCTG = N'
            INSERT INTO #MemberAttributeWorkingSet
            SELECT DISTINCT
                en.ID,
                ' + CAST (@ChangedAttributeID AS NVARCHAR(10)) + N'
            FROM mdm.[tbl_2_139_EN] en
            INNER JOIN [stg].[Assured_Leaf] stgl
            ON      en.Code = stgl.Code
                AND en.Status_ID = 1 -- Active
                AND en.Version_ID = @Version_ID
                AND stgl.ImportStatus_ID = 3-- Processing
                AND stgl.Batch_ID = @Batch_ID
                AND stgl.ImportType = 2/*MergeOverwrite*/
            LEFT JOIN [mdm].' + QUOTENAME(@ChangedAttributeDomainEntityTableName) + N' domain ON domain.Code = stgl.' + QUOTENAME(@ChangedAttributeName) + N'
                AND domain.Status_ID = 1 -- Active
                AND domain.Version_ID = @Version_ID
            WHERE
                ISNULL(NULLIF(domain.ID, en.' + QUOTENAME(@ChagendAttributeColumnName) + N'), NULLIF(en.' + QUOTENAME(@ChagendAttributeColumnName) + N', domain.ID)) IS NOT NULL;
                    ';

            EXEC sp_executesql @SQLCTG, N'@Version_ID INT, @Batch_ID INT', @Version_ID, @Batch_ID;
        END
        ELSE
        BEGIN
            -- Update change tracking mask for merge optimistic.
            SET @SQLCTG = N'
            INSERT INTO #MemberAttributeWorkingSet
            SELECT DISTINCT
                en.ID,
                ' + CAST (@ChangedAttributeID AS NVARCHAR(10)) + N'
            FROM mdm.[tbl_2_139_EN] en
            INNER JOIN [stg].[Assured_Leaf] stgl
            ON      en.Code = stgl.Code
                AND en.Status_ID = 1 -- Active
                AND en.Version_ID = @Version_ID
                AND stgl.ImportStatus_ID = 3-- Processing
                AND stgl.Batch_ID = @Batch_ID
                AND stgl.ImportType = 0/*MergeOptimistic*/
                AND stgl.' + QUOTENAME(@ChangedAttributeName) + N' IS NOT NULL
                AND ISNULL(NULLIF(stgl.' + QUOTENAME(@ChangedAttributeName) + N', en.' + QUOTENAME(@ChagendAttributeColumnName) + N'), NULLIF(en.' + QUOTENAME(@ChagendAttributeColumnName) + N', stgl.' + QUOTENAME(@ChangedAttributeName) + N')) IS NOT NULL;
                ';

            EXEC sp_executesql @SQLCTG, N'@Version_ID INT, @Batch_ID INT', @Version_ID, @Batch_ID;

            -- Update change tracking mask for merge overwrite.
            SET @SQLCTG = N'
            INSERT INTO #MemberAttributeWorkingSet
            SELECT DISTINCT
                en.ID,
                ' + CAST (@ChangedAttributeID AS NVARCHAR(10)) + N'
            FROM mdm.[tbl_2_139_EN] en
            INNER JOIN [stg].[Assured_Leaf] stgl
            ON      en.Code = stgl.Code
                AND en.Status_ID = 1 -- Active
                AND en.Version_ID = @Version_ID
                AND stgl.ImportStatus_ID = 3-- Processing
                AND stgl.Batch_ID = @Batch_ID
                AND stgl.ImportType = 2/*MergeOverwrite*/
                AND ISNULL(NULLIF(stgl.' + QUOTENAME(@ChangedAttributeName) + N', en.' + QUOTENAME(@ChagendAttributeColumnName) + N'), NULLIF(en.' + QUOTENAME(@ChagendAttributeColumnName) + N', stgl.' + QUOTENAME(@ChangedAttributeName) + N')) IS NOT NULL;
                ';

            EXEC sp_executesql @SQLCTG, N'@Version_ID INT, @Batch_ID INT', @Version_ID, @Batch_ID;
        END

        SELECT TOP 1 @ChangedAttributeID = AttributeID, @ChangedAttributeName = AttributeName, @ChagendAttributeColumnName = AttributeColumnName,
                     @ChangedAttributeType_ID = AttributeTypeID, @ChangedAttributeDomainEntityTableName = DomainEntityTableName
        FROM @TrackingAttributeInfo
        WHERE AttributeID > @ChangedAttributeID
        ORDER BY AttributeID
    END; -- WHILE

    IF EXISTS(SELECT 1 FROM @UsedImportTypes WHERE ImportType = 0/*MergeOptimistic*/)
    BEGIN
        --Process update (Merge Optimistic)
        SET @Now = GETUTCDATE();
        IF @LogFlag != 1
        BEGIN
        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Process update (Merge Optimistic, @LogFlag != 1).')
            UPDATE en
            SET Code = CASE WHEN stgl.[NewCode] IS NULL THEN en.[Code] ELSE stgl.[NewCode] END
                ,ValidationStatus_ID = @AwaitingRevalidation
                ,LastChgDTM = @Now
                ,LastChgUserID = @User_ID
                ,LastChgVersionID = @Version_ID
                ,[Name] = CASE
                            WHEN stgl.[Name] = @NULLText THEN NULL
                            WHEN stgl.[Name] IS NULL THEN en.[Name]
                            ELSE stgl.[Name] 
                          END
                ,[uda_139_2802] = CASE WHEN stgl.[Assured Client] = @NULLText THEN NULL
            ELSE ISNULL([Assured Client].ID, en.[uda_139_2802]) END
            ,[uda_139_2803] = CASE WHEN stgl.[Domestic Parent] = @NULLText THEN NULL
            ELSE ISNULL([Domestic Parent].ID, en.[uda_139_2803]) END
            ,[uda_139_2804] = CASE WHEN stgl.[Global Parent] = @NULLText THEN NULL
            ELSE ISNULL([Global Parent].ID, en.[uda_139_2804]) END
            ,[uda_139_2805] = CASE WHEN stgl.[Project Policy] = @NULLText THEN NULL
            ELSE ISNULL([Project Policy].ID, en.[uda_139_2805]) END
            ,[uda_139_2806] = CASE WHEN stgl.[Project Related Party] = @NULLText THEN NULL
            ELSE ISNULL([Project Related Party].ID, en.[uda_139_2806]) END
            ,[uda_139_2808] = CASE WHEN stgl.[Status] = @NULLText THEN NULL
            ELSE ISNULL([Status].ID, en.[uda_139_2808]) END
            ,[uda_139_2809] = CASE WHEN stgl.[Reason to Exclude] = @NULLText THEN NULL
            ELSE ISNULL([Reason to Exclude].ID, en.[uda_139_2809]) END
            
                ,[uda_139_2801] = CASE WHEN stgl.[Assured Legal Name] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Legal Name] IS NULL THEN en.[uda_139_2801]
                                               ELSE stgl.[Assured Legal Name]
                                          END ,[uda_139_2807] = CASE WHEN stgl.[Client Group Reporting Name] = @NULLText THEN NULL
                                               WHEN stgl.[Client Group Reporting Name] IS NULL THEN en.[uda_139_2807]
                                               ELSE stgl.[Client Group Reporting Name]
                                          END ,[uda_139_2810] = CASE WHEN stgl.[Start Date] = @NULLDateTime THEN NULL
                                               WHEN stgl.[Start Date] IS NULL THEN en.[uda_139_2810]
                                               ELSE stgl.[Start Date]
                                          END ,[uda_139_2811] = CASE WHEN stgl.[Change Description] = @NULLText THEN NULL
                                               WHEN stgl.[Change Description] IS NULL THEN en.[uda_139_2811]
                                               ELSE stgl.[Change Description]
                                          END ,[uda_139_2812] = CASE WHEN stgl.[Assured Name] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Name] IS NULL THEN en.[uda_139_2812]
                                               ELSE stgl.[Assured Name]
                                          END ,[uda_139_2813] = CASE WHEN stgl.[Assured D&B] = @NULLText THEN NULL
                                               WHEN stgl.[Assured D&B] IS NULL THEN en.[uda_139_2813]
                                               ELSE stgl.[Assured D&B]
                                          END ,[uda_139_2814] = CASE WHEN stgl.[Assured Address Line 1] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Address Line 1] IS NULL THEN en.[uda_139_2814]
                                               ELSE stgl.[Assured Address Line 1]
                                          END ,[uda_139_2815] = CASE WHEN stgl.[Assured Address Line 2] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Address Line 2] IS NULL THEN en.[uda_139_2815]
                                               ELSE stgl.[Assured Address Line 2]
                                          END ,[uda_139_2816] = CASE WHEN stgl.[Assured Address Line 3] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Address Line 3] IS NULL THEN en.[uda_139_2816]
                                               ELSE stgl.[Assured Address Line 3]
                                          END ,[uda_139_2817] = CASE WHEN stgl.[Assured Address Line 4] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Address Line 4] IS NULL THEN en.[uda_139_2817]
                                               ELSE stgl.[Assured Address Line 4]
                                          END ,[uda_139_2818] = CASE WHEN stgl.[Assured Address Line 5] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Address Line 5] IS NULL THEN en.[uda_139_2818]
                                               ELSE stgl.[Assured Address Line 5]
                                          END ,[uda_139_2819] = CASE WHEN stgl.[Assured Postal Code] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Postal Code] IS NULL THEN en.[uda_139_2819]
                                               ELSE stgl.[Assured Postal Code]
                                          END ,[uda_139_2820] = CASE WHEN stgl.[Assured State] = @NULLText THEN NULL
                                               WHEN stgl.[Assured State] IS NULL THEN en.[uda_139_2820]
                                               ELSE stgl.[Assured State]
                                          END ,[uda_139_2821] = CASE WHEN stgl.[Assured Country] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Country] IS NULL THEN en.[uda_139_2821]
                                               ELSE stgl.[Assured Country]
                                          END ,[uda_139_2822] = CASE WHEN stgl.[Assured Region] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Region] IS NULL THEN en.[uda_139_2822]
                                               ELSE stgl.[Assured Region]
                                          END ,[uda_139_2823] = CASE WHEN stgl.[Assured Phone Number] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Phone Number] IS NULL THEN en.[uda_139_2823]
                                               ELSE stgl.[Assured Phone Number]
                                          END ,[uda_139_2824] = CASE WHEN stgl.[Assured NAIC Industry Code] = @NULLText THEN NULL
                                               WHEN stgl.[Assured NAIC Industry Code] IS NULL THEN en.[uda_139_2824]
                                               ELSE stgl.[Assured NAIC Industry Code]
                                          END ,[uda_139_2825] = CASE WHEN stgl.[Total Premium USD] = @NULLNumber THEN NULL
                                               WHEN stgl.[Total Premium USD] IS NULL THEN en.[uda_139_2825]
                                               ELSE stgl.[Total Premium USD]
                                          END 
            FROM mdm.[tbl_2_139_EN] en
            INNER JOIN [stg].[Assured_Leaf] stgl
            ON      en.Code = stgl.Code
                AND en.Status_ID = 1 -- Active
                AND en.Version_ID = @Version_ID
            
LEFT JOIN mdm.tbl_2_141_EN [Assured Client]
ON      stgl.[Assured Client] = [Assured Client].Code
    AND [Assured Client].Version_ID = @Version_ID
    AND [Assured Client].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_141_EN [Domestic Parent]
ON      stgl.[Domestic Parent] = [Domestic Parent].Code
    AND [Domestic Parent].Version_ID = @Version_ID
    AND [Domestic Parent].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_141_EN [Global Parent]
ON      stgl.[Global Parent] = [Global Parent].Code
    AND [Global Parent].Version_ID = @Version_ID
    AND [Global Parent].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Project Policy]
ON      stgl.[Project Policy] = [Project Policy].Code
    AND [Project Policy].Version_ID = @Version_ID
    AND [Project Policy].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_141_EN [Project Related Party]
ON      stgl.[Project Related Party] = [Project Related Party].Code
    AND [Project Related Party].Version_ID = @Version_ID
    AND [Project Related Party].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_143_EN [Status]
ON      stgl.[Status] = [Status].Code
    AND [Status].Version_ID = @Version_ID
    AND [Status].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_135_EN [Reason to Exclude]
ON      stgl.[Reason to Exclude] = [Reason to Exclude].Code
    AND [Reason to Exclude].Version_ID = @Version_ID
    AND [Reason to Exclude].Status_ID = 1 -- Active
            WHERE stgl.ImportType = 0/*MergeOptimistic*/
                AND stgl.ImportStatus_ID = 3-- Processing
                AND stgl.Batch_ID = @Batch_ID;
        END
        ELSE
        BEGIN
        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Insert update information into _HS table (@LogFlag = 1).')
            -- Insert update information into _HS table.
            UPDATE en
            SET Code = CASE WHEN stgl.[NewCode] IS NULL THEN en.[Code] ELSE stgl.[NewCode] END
                ,ValidationStatus_ID = @AwaitingRevalidation
                ,LastChgDTM = @Now
                ,LastChgUserID = @User_ID
                ,LastChgVersionID = @Version_ID
                ,[Name] = CASE
                            WHEN stgl.[Name] = @NULLText THEN NULL
                            WHEN stgl.[Name] IS NULL THEN en.[Name]
                            ELSE stgl.[Name] 
                          END
                ,[uda_139_2802] = CASE WHEN stgl.[Assured Client] = @NULLText THEN NULL
            ELSE ISNULL([Assured Client].ID, en.[uda_139_2802]) END
            ,[uda_139_2803] = CASE WHEN stgl.[Domestic Parent] = @NULLText THEN NULL
            ELSE ISNULL([Domestic Parent].ID, en.[uda_139_2803]) END
            ,[uda_139_2804] = CASE WHEN stgl.[Global Parent] = @NULLText THEN NULL
            ELSE ISNULL([Global Parent].ID, en.[uda_139_2804]) END
            ,[uda_139_2805] = CASE WHEN stgl.[Project Policy] = @NULLText THEN NULL
            ELSE ISNULL([Project Policy].ID, en.[uda_139_2805]) END
            ,[uda_139_2806] = CASE WHEN stgl.[Project Related Party] = @NULLText THEN NULL
            ELSE ISNULL([Project Related Party].ID, en.[uda_139_2806]) END
            ,[uda_139_2808] = CASE WHEN stgl.[Status] = @NULLText THEN NULL
            ELSE ISNULL([Status].ID, en.[uda_139_2808]) END
            ,[uda_139_2809] = CASE WHEN stgl.[Reason to Exclude] = @NULLText THEN NULL
            ELSE ISNULL([Reason to Exclude].ID, en.[uda_139_2809]) END
            
                ,[uda_139_2801] = CASE WHEN stgl.[Assured Legal Name] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Legal Name] IS NULL THEN en.[uda_139_2801]
                                               ELSE stgl.[Assured Legal Name]
                                          END ,[uda_139_2807] = CASE WHEN stgl.[Client Group Reporting Name] = @NULLText THEN NULL
                                               WHEN stgl.[Client Group Reporting Name] IS NULL THEN en.[uda_139_2807]
                                               ELSE stgl.[Client Group Reporting Name]
                                          END ,[uda_139_2810] = CASE WHEN stgl.[Start Date] = @NULLDateTime THEN NULL
                                               WHEN stgl.[Start Date] IS NULL THEN en.[uda_139_2810]
                                               ELSE stgl.[Start Date]
                                          END ,[uda_139_2811] = CASE WHEN stgl.[Change Description] = @NULLText THEN NULL
                                               WHEN stgl.[Change Description] IS NULL THEN en.[uda_139_2811]
                                               ELSE stgl.[Change Description]
                                          END ,[uda_139_2812] = CASE WHEN stgl.[Assured Name] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Name] IS NULL THEN en.[uda_139_2812]
                                               ELSE stgl.[Assured Name]
                                          END ,[uda_139_2813] = CASE WHEN stgl.[Assured D&B] = @NULLText THEN NULL
                                               WHEN stgl.[Assured D&B] IS NULL THEN en.[uda_139_2813]
                                               ELSE stgl.[Assured D&B]
                                          END ,[uda_139_2814] = CASE WHEN stgl.[Assured Address Line 1] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Address Line 1] IS NULL THEN en.[uda_139_2814]
                                               ELSE stgl.[Assured Address Line 1]
                                          END ,[uda_139_2815] = CASE WHEN stgl.[Assured Address Line 2] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Address Line 2] IS NULL THEN en.[uda_139_2815]
                                               ELSE stgl.[Assured Address Line 2]
                                          END ,[uda_139_2816] = CASE WHEN stgl.[Assured Address Line 3] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Address Line 3] IS NULL THEN en.[uda_139_2816]
                                               ELSE stgl.[Assured Address Line 3]
                                          END ,[uda_139_2817] = CASE WHEN stgl.[Assured Address Line 4] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Address Line 4] IS NULL THEN en.[uda_139_2817]
                                               ELSE stgl.[Assured Address Line 4]
                                          END ,[uda_139_2818] = CASE WHEN stgl.[Assured Address Line 5] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Address Line 5] IS NULL THEN en.[uda_139_2818]
                                               ELSE stgl.[Assured Address Line 5]
                                          END ,[uda_139_2819] = CASE WHEN stgl.[Assured Postal Code] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Postal Code] IS NULL THEN en.[uda_139_2819]
                                               ELSE stgl.[Assured Postal Code]
                                          END ,[uda_139_2820] = CASE WHEN stgl.[Assured State] = @NULLText THEN NULL
                                               WHEN stgl.[Assured State] IS NULL THEN en.[uda_139_2820]
                                               ELSE stgl.[Assured State]
                                          END ,[uda_139_2821] = CASE WHEN stgl.[Assured Country] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Country] IS NULL THEN en.[uda_139_2821]
                                               ELSE stgl.[Assured Country]
                                          END ,[uda_139_2822] = CASE WHEN stgl.[Assured Region] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Region] IS NULL THEN en.[uda_139_2822]
                                               ELSE stgl.[Assured Region]
                                          END ,[uda_139_2823] = CASE WHEN stgl.[Assured Phone Number] = @NULLText THEN NULL
                                               WHEN stgl.[Assured Phone Number] IS NULL THEN en.[uda_139_2823]
                                               ELSE stgl.[Assured Phone Number]
                                          END ,[uda_139_2824] = CASE WHEN stgl.[Assured NAIC Industry Code] = @NULLText THEN NULL
                                               WHEN stgl.[Assured NAIC Industry Code] IS NULL THEN en.[uda_139_2824]
                                               ELSE stgl.[Assured NAIC Industry Code]
                                          END ,[uda_139_2825] = CASE WHEN stgl.[Total Premium USD] = @NULLNumber THEN NULL
                                               WHEN stgl.[Total Premium USD] IS NULL THEN en.[uda_139_2825]
                                               ELSE stgl.[Total Premium USD]
                                          END 
        OUTPUT DELETED.[Version_ID]
            , DELETED.[LastChgTS]
            , DELETED.[ID]
            , DELETED.[Status_ID]
            , DELETED.[Name]
            , DELETED.[Code]
            , DELETED.[MUID]
            , DELETED.[LastChgDTM]
            , DELETED.[LastChgUserID]
            , @Now
            , @User_ID
            , DELETED.[uda_139_2801]
            , DELETED.[uda_139_2802]
            , DELETED.[uda_139_2803]
            , DELETED.[uda_139_2804]
            , DELETED.[uda_139_2805]
            , DELETED.[uda_139_2806]
            , DELETED.[uda_139_2807]
            , DELETED.[uda_139_2808]
            , DELETED.[uda_139_2809]
            , DELETED.[uda_139_2810]
            , DELETED.[uda_139_2811]
            , DELETED.[uda_139_2812]
            , DELETED.[uda_139_2813]
            , DELETED.[uda_139_2814]
            , DELETED.[uda_139_2815]
            , DELETED.[uda_139_2816]
            , DELETED.[uda_139_2817]
            , DELETED.[uda_139_2818]
            , DELETED.[uda_139_2819]
            , DELETED.[uda_139_2820]
            , DELETED.[uda_139_2821]
            , DELETED.[uda_139_2822]
            , DELETED.[uda_139_2823]
            , DELETED.[uda_139_2824]
            , DELETED.[uda_139_2825]
        INTO [mdm].[tbl_2_139_EN_HS](
              [Version_ID]
            , [ID]
            , [EN_ID]
            , [Status_ID]
            , [Name]
            , [Code]
            , [MUID]
            , [EnterDTM]
            , [EnterUserID]
            , [LastChgDTM]
            , [LastChgUserID]
            , [uda_139_2801]
            , [uda_139_2802]
            , [uda_139_2803]
            , [uda_139_2804]
            , [uda_139_2805]
            , [uda_139_2806]
            , [uda_139_2807]
            , [uda_139_2808]
            , [uda_139_2809]
            , [uda_139_2810]
            , [uda_139_2811]
            , [uda_139_2812]
            , [uda_139_2813]
            , [uda_139_2814]
            , [uda_139_2815]
            , [uda_139_2816]
            , [uda_139_2817]
            , [uda_139_2818]
            , [uda_139_2819]
            , [uda_139_2820]
            , [uda_139_2821]
            , [uda_139_2822]
            , [uda_139_2823]
            , [uda_139_2824]
            , [uda_139_2825]
        )
            FROM mdm.[tbl_2_139_EN] en
            INNER JOIN [stg].[Assured_Leaf] stgl
            ON      en.Code = stgl.Code
                AND en.Status_ID = 1 -- Active
                AND en.Version_ID = @Version_ID
            
LEFT JOIN mdm.tbl_2_141_EN [Assured Client]
ON      stgl.[Assured Client] = [Assured Client].Code
    AND [Assured Client].Version_ID = @Version_ID
    AND [Assured Client].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_141_EN [Domestic Parent]
ON      stgl.[Domestic Parent] = [Domestic Parent].Code
    AND [Domestic Parent].Version_ID = @Version_ID
    AND [Domestic Parent].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_141_EN [Global Parent]
ON      stgl.[Global Parent] = [Global Parent].Code
    AND [Global Parent].Version_ID = @Version_ID
    AND [Global Parent].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Project Policy]
ON      stgl.[Project Policy] = [Project Policy].Code
    AND [Project Policy].Version_ID = @Version_ID
    AND [Project Policy].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_141_EN [Project Related Party]
ON      stgl.[Project Related Party] = [Project Related Party].Code
    AND [Project Related Party].Version_ID = @Version_ID
    AND [Project Related Party].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_143_EN [Status]
ON      stgl.[Status] = [Status].Code
    AND [Status].Version_ID = @Version_ID
    AND [Status].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_135_EN [Reason to Exclude]
ON      stgl.[Reason to Exclude] = [Reason to Exclude].Code
    AND [Reason to Exclude].Version_ID = @Version_ID
    AND [Reason to Exclude].Status_ID = 1 -- Active
            WHERE stgl.ImportType = 0/*MergeOptimistic*/
                AND stgl.ImportStatus_ID = 3-- Processing
                AND stgl.Batch_ID = @Batch_ID;
        END; --IF
    END; -- IF MergeOptimistic

    IF EXISTS(SELECT 1 FROM @UsedImportTypes WHERE ImportType = 2/*MergeOverwrite*/)
    BEGIN
         --Process update (Merge Overwrite)
        SET @Now = GETUTCDATE();
        IF @LogFlag != 1
        BEGIN
            IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Process update (Merge Overwrite, @LogFlag != 1).')
            UPDATE en
            SET Code = CASE WHEN stgl.[NewCode] IS NULL THEN en.[Code] ELSE stgl.[NewCode] END
                ,ValidationStatus_ID = @AwaitingRevalidation
                ,LastChgDTM = @Now
                ,LastChgUserID = @User_ID
                ,LastChgVersionID = @Version_ID
                ,Name = NULLIF(stgl.[Name], @NULLText)
                ,[uda_139_2802] = CASE WHEN stgl.[Assured Client] = @NULLText THEN NULL
            ELSE [Assured Client].ID END
            ,[uda_139_2803] = CASE WHEN stgl.[Domestic Parent] = @NULLText THEN NULL
            ELSE [Domestic Parent].ID END
            ,[uda_139_2804] = CASE WHEN stgl.[Global Parent] = @NULLText THEN NULL
            ELSE [Global Parent].ID END
            ,[uda_139_2805] = CASE WHEN stgl.[Project Policy] = @NULLText THEN NULL
            ELSE [Project Policy].ID END
            ,[uda_139_2806] = CASE WHEN stgl.[Project Related Party] = @NULLText THEN NULL
            ELSE [Project Related Party].ID END
            ,[uda_139_2808] = CASE WHEN stgl.[Status] = @NULLText THEN NULL
            ELSE [Status].ID END
            ,[uda_139_2809] = CASE WHEN stgl.[Reason to Exclude] = @NULLText THEN NULL
            ELSE [Reason to Exclude].ID END
            
                ,[uda_139_2801] = NULLIF(stgl.[Assured Legal Name],@NULLText),[uda_139_2807] = NULLIF(stgl.[Client Group Reporting Name],@NULLText),[uda_139_2810] = NULLIF(stgl.[Start Date],@NULLDateTime),[uda_139_2811] = NULLIF(stgl.[Change Description],@NULLText),[uda_139_2812] = NULLIF(stgl.[Assured Name],@NULLText),[uda_139_2813] = NULLIF(stgl.[Assured D&B],@NULLText),[uda_139_2814] = NULLIF(stgl.[Assured Address Line 1],@NULLText),[uda_139_2815] = NULLIF(stgl.[Assured Address Line 2],@NULLText),[uda_139_2816] = NULLIF(stgl.[Assured Address Line 3],@NULLText),[uda_139_2817] = NULLIF(stgl.[Assured Address Line 4],@NULLText),[uda_139_2818] = NULLIF(stgl.[Assured Address Line 5],@NULLText),[uda_139_2819] = NULLIF(stgl.[Assured Postal Code],@NULLText),[uda_139_2820] = NULLIF(stgl.[Assured State],@NULLText),[uda_139_2821] = NULLIF(stgl.[Assured Country],@NULLText),[uda_139_2822] = NULLIF(stgl.[Assured Region],@NULLText),[uda_139_2823] = NULLIF(stgl.[Assured Phone Number],@NULLText),[uda_139_2824] = NULLIF(stgl.[Assured NAIC Industry Code],@NULLText),[uda_139_2825] = NULLIF(stgl.[Total Premium USD],@NULLNumber)
            FROM mdm.[tbl_2_139_EN] en
            INNER JOIN [stg].[Assured_Leaf] stgl
            ON      en.Code = stgl.Code
                AND en.Status_ID = 1 -- Active
                AND en.Version_ID = @Version_ID
            
LEFT JOIN mdm.tbl_2_141_EN [Assured Client]
ON      stgl.[Assured Client] = [Assured Client].Code
    AND [Assured Client].Version_ID = @Version_ID
    AND [Assured Client].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_141_EN [Domestic Parent]
ON      stgl.[Domestic Parent] = [Domestic Parent].Code
    AND [Domestic Parent].Version_ID = @Version_ID
    AND [Domestic Parent].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_141_EN [Global Parent]
ON      stgl.[Global Parent] = [Global Parent].Code
    AND [Global Parent].Version_ID = @Version_ID
    AND [Global Parent].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Project Policy]
ON      stgl.[Project Policy] = [Project Policy].Code
    AND [Project Policy].Version_ID = @Version_ID
    AND [Project Policy].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_141_EN [Project Related Party]
ON      stgl.[Project Related Party] = [Project Related Party].Code
    AND [Project Related Party].Version_ID = @Version_ID
    AND [Project Related Party].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_143_EN [Status]
ON      stgl.[Status] = [Status].Code
    AND [Status].Version_ID = @Version_ID
    AND [Status].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_135_EN [Reason to Exclude]
ON      stgl.[Reason to Exclude] = [Reason to Exclude].Code
    AND [Reason to Exclude].Version_ID = @Version_ID
    AND [Reason to Exclude].Status_ID = 1 -- Active
            WHERE stgl.ImportType = 2/*MergeOverwrite*/
                AND stgl.ImportStatus_ID = 3-- Processing
                AND stgl.Batch_ID = @Batch_ID;
        END
        ELSE
        BEGIN
            IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Insert update information into _HS table (@LogFlag = 1).')
            -- Insert update information into _HS table.
            UPDATE en
            SET Code = CASE WHEN stgl.[NewCode] IS NULL THEN en.[Code] ELSE stgl.[NewCode] END
                ,ValidationStatus_ID = @AwaitingRevalidation
                ,LastChgDTM = @Now
                ,LastChgUserID = @User_ID
                ,LastChgVersionID = @Version_ID
                ,Name = NULLIF(stgl.[Name], @NULLText)
                ,[uda_139_2802] = CASE WHEN stgl.[Assured Client] = @NULLText THEN NULL
            ELSE [Assured Client].ID END
            ,[uda_139_2803] = CASE WHEN stgl.[Domestic Parent] = @NULLText THEN NULL
            ELSE [Domestic Parent].ID END
            ,[uda_139_2804] = CASE WHEN stgl.[Global Parent] = @NULLText THEN NULL
            ELSE [Global Parent].ID END
            ,[uda_139_2805] = CASE WHEN stgl.[Project Policy] = @NULLText THEN NULL
            ELSE [Project Policy].ID END
            ,[uda_139_2806] = CASE WHEN stgl.[Project Related Party] = @NULLText THEN NULL
            ELSE [Project Related Party].ID END
            ,[uda_139_2808] = CASE WHEN stgl.[Status] = @NULLText THEN NULL
            ELSE [Status].ID END
            ,[uda_139_2809] = CASE WHEN stgl.[Reason to Exclude] = @NULLText THEN NULL
            ELSE [Reason to Exclude].ID END
            
                ,[uda_139_2801] = NULLIF(stgl.[Assured Legal Name],@NULLText),[uda_139_2807] = NULLIF(stgl.[Client Group Reporting Name],@NULLText),[uda_139_2810] = NULLIF(stgl.[Start Date],@NULLDateTime),[uda_139_2811] = NULLIF(stgl.[Change Description],@NULLText),[uda_139_2812] = NULLIF(stgl.[Assured Name],@NULLText),[uda_139_2813] = NULLIF(stgl.[Assured D&B],@NULLText),[uda_139_2814] = NULLIF(stgl.[Assured Address Line 1],@NULLText),[uda_139_2815] = NULLIF(stgl.[Assured Address Line 2],@NULLText),[uda_139_2816] = NULLIF(stgl.[Assured Address Line 3],@NULLText),[uda_139_2817] = NULLIF(stgl.[Assured Address Line 4],@NULLText),[uda_139_2818] = NULLIF(stgl.[Assured Address Line 5],@NULLText),[uda_139_2819] = NULLIF(stgl.[Assured Postal Code],@NULLText),[uda_139_2820] = NULLIF(stgl.[Assured State],@NULLText),[uda_139_2821] = NULLIF(stgl.[Assured Country],@NULLText),[uda_139_2822] = NULLIF(stgl.[Assured Region],@NULLText),[uda_139_2823] = NULLIF(stgl.[Assured Phone Number],@NULLText),[uda_139_2824] = NULLIF(stgl.[Assured NAIC Industry Code],@NULLText),[uda_139_2825] = NULLIF(stgl.[Total Premium USD],@NULLNumber)
        OUTPUT DELETED.[Version_ID]
            , DELETED.[LastChgTS]
            , DELETED.[ID]
            , DELETED.[Status_ID]
            , DELETED.[Name]
            , DELETED.[Code]
            , DELETED.[MUID]
            , DELETED.[LastChgDTM]
            , DELETED.[LastChgUserID]
            , @Now
            , @User_ID
            , DELETED.[uda_139_2801]
            , DELETED.[uda_139_2802]
            , DELETED.[uda_139_2803]
            , DELETED.[uda_139_2804]
            , DELETED.[uda_139_2805]
            , DELETED.[uda_139_2806]
            , DELETED.[uda_139_2807]
            , DELETED.[uda_139_2808]
            , DELETED.[uda_139_2809]
            , DELETED.[uda_139_2810]
            , DELETED.[uda_139_2811]
            , DELETED.[uda_139_2812]
            , DELETED.[uda_139_2813]
            , DELETED.[uda_139_2814]
            , DELETED.[uda_139_2815]
            , DELETED.[uda_139_2816]
            , DELETED.[uda_139_2817]
            , DELETED.[uda_139_2818]
            , DELETED.[uda_139_2819]
            , DELETED.[uda_139_2820]
            , DELETED.[uda_139_2821]
            , DELETED.[uda_139_2822]
            , DELETED.[uda_139_2823]
            , DELETED.[uda_139_2824]
            , DELETED.[uda_139_2825]
        INTO [mdm].[tbl_2_139_EN_HS](
              [Version_ID]
            , [ID]
            , [EN_ID]
            , [Status_ID]
            , [Name]
            , [Code]
            , [MUID]
            , [EnterDTM]
            , [EnterUserID]
            , [LastChgDTM]
            , [LastChgUserID]
            , [uda_139_2801]
            , [uda_139_2802]
            , [uda_139_2803]
            , [uda_139_2804]
            , [uda_139_2805]
            , [uda_139_2806]
            , [uda_139_2807]
            , [uda_139_2808]
            , [uda_139_2809]
            , [uda_139_2810]
            , [uda_139_2811]
            , [uda_139_2812]
            , [uda_139_2813]
            , [uda_139_2814]
            , [uda_139_2815]
            , [uda_139_2816]
            , [uda_139_2817]
            , [uda_139_2818]
            , [uda_139_2819]
            , [uda_139_2820]
            , [uda_139_2821]
            , [uda_139_2822]
            , [uda_139_2823]
            , [uda_139_2824]
            , [uda_139_2825]
        )
            FROM mdm.[tbl_2_139_EN] en
            INNER JOIN [stg].[Assured_Leaf] stgl
            ON      en.Code = stgl.Code
                AND en.Status_ID = 1 -- Active
                AND en.Version_ID = @Version_ID
            
LEFT JOIN mdm.tbl_2_141_EN [Assured Client]
ON      stgl.[Assured Client] = [Assured Client].Code
    AND [Assured Client].Version_ID = @Version_ID
    AND [Assured Client].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_141_EN [Domestic Parent]
ON      stgl.[Domestic Parent] = [Domestic Parent].Code
    AND [Domestic Parent].Version_ID = @Version_ID
    AND [Domestic Parent].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_141_EN [Global Parent]
ON      stgl.[Global Parent] = [Global Parent].Code
    AND [Global Parent].Version_ID = @Version_ID
    AND [Global Parent].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Project Policy]
ON      stgl.[Project Policy] = [Project Policy].Code
    AND [Project Policy].Version_ID = @Version_ID
    AND [Project Policy].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_141_EN [Project Related Party]
ON      stgl.[Project Related Party] = [Project Related Party].Code
    AND [Project Related Party].Version_ID = @Version_ID
    AND [Project Related Party].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_143_EN [Status]
ON      stgl.[Status] = [Status].Code
    AND [Status].Version_ID = @Version_ID
    AND [Status].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_135_EN [Reason to Exclude]
ON      stgl.[Reason to Exclude] = [Reason to Exclude].Code
    AND [Reason to Exclude].Version_ID = @Version_ID
    AND [Reason to Exclude].Status_ID = 1 -- Active
            WHERE stgl.ImportType = 2/*MergeOverwrite*/
                AND stgl.ImportStatus_ID = 3-- Processing
                AND stgl.Batch_ID = @Batch_ID;
        END;
    END; -- IF MergeOverwrite

    ----------------------------------------------------------------------------------------
    --Check for Inheritance Business Rules and update dependent members validation status.
    ----------------------------------------------------------------------------------------
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check for Inheritance Business Rules and update dependent members validation status.')

    IF EXISTS(SELECT 1 FROM @TrackingAttributeInfo WHERE TrackingType & 4 <> 0)
    BEGIN
        --check DBA Inheritance
        DECLARE @BRInherit AS TABLE (
             RowNumber INT IDENTITY(1,1) NOT NULL PRIMARY KEY
            ,DependentAttributeColumnName SYSNAME NOT NULL
            ,DependentEntityTable SYSNAME NULL
            ,AttributeID int null
                    );

        DECLARE @Counter       INT = 0,
                @MaxCounter    INT = 0;

        --DBA Inheritance
        INSERT INTO @BRInherit (DependentEntityTable, DependentAttributeColumnName, AttributeID)
        SELECT DISTINCT
             depEnt.EntityTable
            ,i.ChildAttributeColumnName
            ,a.AttributeID
        FROM mdm.viw_SYSTEM_BUSINESSRULES_ATTRIBUTE_INHERITANCE_HIERARCHY i
        INNER JOIN @TrackingAttributeInfo a
            ON a.AttributeName = i.ParentAttributeName  AND i.ParentEntityID = @Entity_ID AND a.TrackingType & 4 <> 0
        INNER JOIN mdm.tblEntity AS depEnt
            ON i.ChildEntityID = depEnt.ID;

        IF EXISTS(SELECT 1 FROM @BRInherit) BEGIN
            SELECT
                 @DependentValidationStatus = @AwaitingDependentMemberRevalidation
                ,@Counter = 1
                ,@MaxCounter = MAX(RowNumber)
            FROM @BRInherit;

            --Loop through each DBA Entity updating the dependent members validation status.
            WHILE @Counter <= @MaxCounter
            BEGIN
                SELECT
                    @DependentEntityTable = DependentEntityTable,
                    @DependentAttributeColumnName = DependentAttributeColumnName,
                    @ChangedAttributeID = AttributeID
                FROM @BRInherit WHERE [RowNumber] = @Counter;

                --Update immediate dependent member table validation status.
                SELECT @SQLCTG = N'
                UPDATE   dep
                SET dep.ValidationStatus_ID = @DependentValidationStatus
                FROM  mdm.' + @DependentEntityTable + N' AS dep
                INNER JOIN #MemberAttributeWorkingSet AS ws
                ON dep.' + @DependentAttributeColumnName + N' = ws.MemberID
                    AND ws.AttributeID = @ChangedAttributeID
                    AND dep.Version_ID = @Version_ID
                    AND dep.ValidationStatus_ID <> @DependentValidationStatus;
                    ';

                --PRINT @SQLCTG;
                EXEC sp_executesql @SQLCTG, N'@Version_ID INT, @DependentValidationStatus INT, @ChangedAttributeID INT', @Version_ID, @DependentValidationStatus, @ChangedAttributeID;

                SET @Counter += 1;

            END; -- WHILE
        END; -- IF @BRInherit
    END; -- IF @TrackingAttributeInfo
END; -- IF Merge

IF EXISTS(SELECT 1 FROM @UsedImportTypes WHERE ImportType IN (0/*MergeOptimistic*/, 2/*MergeOverwrite*/))
BEGIN
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Updating is done. Update the status.')
    -- Updating is done. Update the status.
    UPDATE sc
    SET ImportStatus_ID = 1 -- OK
    FROM [stg].[Assured_Leaf] sc
    WHERE sc.ImportStatus_ID = 3-- Processing 
        AND sc.Batch_ID = @Batch_ID;
END -- IF Merge

-- Update Tracking group
IF EXISTS (SELECT 1 FROM @TrackingAttributeInfo WHERE TrackingType & 1 <> 0) BEGIN
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Update Tracking group.')
    UPDATE en
    SET en.ChangeTrackingMask = ISNULL(en.ChangeTrackingMask, 0) | trackingMask.ChangeTrackingMask
    FROM mdm.[tbl_2_139_EN] en
    INNER JOIN     (
        SELECT MemberID, SUM(Distinct(ISNULL(POWER(2, a.ChangeTrackingGroupID - 1), 0))) as ChangeTrackingMask
        FROM #MemberAttributeWorkingSet ws
        INNER JOIN @TrackingAttributeInfo a
            ON a.AttributeID = ws.AttributeID AND a.TrackingType & 1 <> 0
        GROUP BY MemberID) as trackingMask
        ON en.ID = trackingMask.MemberID  and en.Version_ID = @Version_ID
END

----------------------------------------------------------------------------------------
--Check circular reference
----------------------------------------------------------------------------------------
IF EXISTS (SELECT 1 FROM @TrackingAttributeInfo WHERE TrackingType & 2 <> 0) BEGIN
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check circular reference.')
    -- Check circular references only when there is a DBA to check.
    DECLARE @RecursiveHierarchy_ID              INT = 0,
            @RecursiveHierarchyAttribute_ID     INT = 0,
            @CircularReferenceErrors            INT = 0,
            @CRMembers           mdm.MemberAttributes;

    -- Determine if a recursive derived hierarchy is in play.  There may be multiple but just grab the first one.
    SELECT TOP 1
         @RecursiveHierarchy_ID  = d.DerivedHierarchy_ID
        ,@RecursiveHierarchyAttribute_ID = att.Attribute_ID
    FROM mdm.tblDerivedHierarchyDetail d
    INNER JOIN [mdm].[viw_SYSTEM_SCHEMA_ATTRIBUTES] att
        ON att.Attribute_DBAEntity_ID = @Entity_ID
        AND att.Attribute_ID = d.Foreign_ID
        AND d.ForeignParent_ID = att.Attribute_DBAEntity_ID

    IF @RecursiveHierarchy_ID > 0 BEGIN
        INSERT INTO @CRMembers (MemberCode)
        SELECT en.Code
        FROM #MemberAttributeWorkingSet ws
        INNER JOIN mdm.[tbl_2_139_EN] en
        ON en.ID = ws.MemberID AND en.Version_ID = @Version_ID
        WHERE AttributeID = @RecursiveHierarchyAttribute_ID
    END

    IF EXISTS(SELECT 1 FROM @CRMembers) BEGIN

        --There is a recursive derived hierarchy in play therefore we need to check the DBA values for circular references.
        DECLARE @CircularReferenceCodeList TABLE
        (
            MemberCode            NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL
        );

        --Call [udpCircularReferenceMemberCodesGet] and get the number of circular reference errors and the member codes
        --that participate in the circular reference
        INSERT INTO @CircularReferenceCodeList EXEC    @CircularReferenceErrors = [mdm].[udpCircularReferenceMemberCodesGet]
                                                    @Model_ID = @Model_ID,
                                                    @RecursiveHierarchy_ID = @RecursiveHierarchy_ID,
                                                    @MemberAttributes = @CRMembers;

        --If we found circular references, rollback the transaction and set the error code.
        IF @CircularReferenceErrors > 0
        BEGIN
            IF @TranCounter = 0 ROLLBACK TRANSACTION;
            ELSE IF XACT_STATE() <> -1 ROLLBACK TRANSACTION TX;

            -- Set error 210016 (Binary Location: 2^13) for record(s) that caused the issue.
            UPDATE stgl
            SET ErrorCode = stgl.ErrorCode | 8192,
                ImportStatus_ID = 2 -- Error
            FROM [stg].[Assured_Leaf] stgl
            INNER JOIN @CircularReferenceCodeList cref
            ON stgl.Code = cref.MemberCode
            WHERE stgl.ImportType IN (0/*MergeOptimistic*/, 1/*Insert*/, 2/*MergeOverwrite*/)
                AND stgl.Batch_ID = @Batch_ID;

            -- If there is any circular reference the entire batch process fails.
            -- Since the records without an error status in the batch process rolled back as well,
            -- Set their status as not processed.

            UPDATE [stg].[Assured_Leaf]
            SET ImportStatus_ID = 0 -- Default
            WHERE Batch_ID = @Batch_ID AND ImportStatus_ID <> 2 -- Error

            --Get the number of errors for the batch ID
            SELECT @ErrorCount = COUNT(ID) FROM [stg].[Assured_Leaf]
            WHERE Batch_ID = @Batch_ID AND ImportStatus_ID = 2 -- Error

            -- Set the status of the batch as Not Running (Completed).
            -- Set the error member count.
            UPDATE mdm.tblStgBatch
            SET Status_ID = @Completed,
                LastRunEndDTM = GETUTCDATE(),
                LastRunEndUserID = @User_ID,
                ErrorMemberCount = @ErrorCount
            WHERE ID = @Batch_ID;

            RETURN @OtherRuntimeError;

        END; --IF
    END;--IF
END;--IF

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Determine if any purge or delete records exist.')

--Determine if any purge or delete records exist
IF EXISTS(SELECT 1 FROM @UsedImportTypes WHERE ImportType IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/))
BEGIN

    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Populate a temp table of FK Relationships.')
    --Populate a temp table of FK Relationships
    DECLARE @TABLEFK TABLE
    (
         ID                 INT IDENTITY (1, 1) NOT NULL PRIMARY KEY
        ,Entity_ID          INT
        ,TableName          SYSNAME COLLATE DATABASE_DEFAULT NULL
        ,AttributeName      NVARCHAR(100) COLLATE DATABASE_DEFAULT NULL
        ,TableColumn        SYSNAME COLLATE DATABASE_DEFAULT NOT NULL
        ,MemberType_ID      INT
    );

    INSERT INTO @TABLEFK (Entity_ID, TableName, AttributeName, TableColumn, MemberType_ID)
    SELECT 
        Entity_ID,
        mdm.udfTableNameGetByID(Entity_ID, MemberType_ID),
        Name,
        TableColumn,
        MemberType_ID
    FROM mdm.tblAttribute
    WHERE DomainEntity_ID = @Entity_ID;

    DECLARE @FkTotalCount INT = 0;

    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' SELECT @FkTotalCount = COUNT(ID) FROM @TABLEFK;')
    SELECT @FkTotalCount = COUNT(ID) FROM @TABLEFK;

    IF @FkTotalCount > 0
    BEGIN
        DECLARE 
            @Row_ID         INT,
            @TableName      SYSNAME,
            @TableColumn    SYSNAME,
            @FKSQL          NVARCHAR(MAX) = N''

        -- When not setting references to null, add errors for any existing references. This must be done for all FK before setting any refs to null.
        IF EXISTS(SELECT 1 FROM #MembersToRemove WHERE SetToNull = 0)
        BEGIN
            IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' CREATE TABLE #ErrorRows')
            CREATE TABLE #ErrorRows
            (
                Staging_ID      INT,
                Member_ID       INT,
                MemberCode      NVARCHAR(250) COLLATE DATABASE_DEFAULT,
                TableColumn     SYSNAME COLLATE DATABASE_DEFAULT, 
            )
            CREATE CLUSTERED INDEX #ErrorRows_Staging_ID ON #ErrorRows(Staging_ID);

            -- Loop through FK references, to check for errors
            SET @Row_ID = 0;
            WHILE @FkTotalCount > @Row_ID
            BEGIN
                SELECT TOP 1
                    @TableName = TableName,
                    @TableColumn = TableColumn,
                    @Row_ID = ID
                FROM @TABLEFK
                WHERE ID > @Row_ID
                ORDER BY ID;

                SET @FKSQL = CONCAT(N'
                    DELETE mtr
                    OUTPUT deleted.Staging_ID, deleted.Member_ID, deleted.MemberCode, ', QUOTENAME(@TableColumn, N''''), N'
                    INTO #ErrorRows (Staging_ID, Member_ID, MemberCode, TableColumn)
                    FROM #MembersToRemove mtr
                    INNER JOIN mdm.', QUOTENAME(@TableName), N' en
                    ON      en.Version_ID = @Version_ID
                        AND mtr.Member_ID = en.', QUOTENAME(@TableColumn), N'
                    WHERE mtr.SetToNull = 0');

                EXEC sp_executesql @FKSQL, N'@Version_ID INT', @Version_ID;
            END -- loop through FKs, error check

            IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check for Error 210052- The member cannot be deleted or purged when it is referenced as a domain-based attribute value.')
            --In case of @IT_Delete and @IT_Purge when the entity is referenced via foreign key, set as an error.
            --Error 210052 Binary Location 2^19: The member cannot be deleted or purged when it is referenced as a domain-based attribute value.
            UPDATE stg
            SET ErrorCode = ErrorCode | 524288,
                ImportStatus_ID = 2 -- Error
            FROM [stg].[Assured_Leaf] stg
            INNER JOIN #ErrorRows er
            ON stg.ID = er.Staging_ID

            IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Insert the error detail information.')
            -- Insert the error detail information.
            INSERT INTO [mdm].[tblStgErrorDetail]
                (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
            SELECT
                @Batch_ID, MemberCode, TableColumn, Member_ID, 210052
            FROM #ErrorRows
        END -- If exists SetToNull = 0

        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Set references to null')
        -- Set references to null. This must be done after the above error checks.
        IF EXISTS(SELECT 1 FROM #MembersToRemove WHERE SetToNull = 1)
        BEGIN
            -- Loop through FK references, setting referencing DBAs to null
            SET @Row_ID = 0;
            WHILE @FkTotalCount > @Row_ID
            BEGIN
                SELECT TOP 1
                    @TableName = TableName,
                    @TableColumn = TableColumn,
                    @Row_ID = ID
                FROM @TABLEFK
                WHERE ID > @Row_ID
                ORDER BY ID;

                SET @FKSQL = CONCAT(N'
                    UPDATE en
                    SET ', QUOTENAME(@TableColumn), N' = NULL
                    FROM #MembersToRemove mtr
                    INNER JOIN mdm.', QUOTENAME(@TableName), N' en
                    ON      en.Version_ID = @Version_ID
                        AND mtr.Member_ID = en.', QUOTENAME(@TableColumn), N'
                        AND mtr.SetToNull = 1');

                 EXEC sp_executesql @FKSQL, N'@Version_ID INT', @Version_ID;
            END -- loop through FKs, set DBAs to null
        END
    END -- IF FK
    
    -- Deactivate (soft delete) the member in Entity table.
    SET @Now = GETUTCDATE();
    IF @LogFlag != 1
    BEGIN
        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Deactivate (soft delete) the member in Entity table. (@LogFlag != 1).')
        UPDATE en
        SET Status_ID = 2 -- Deactivated
           ,LastChgDTM = @Now
           ,LastChgUserID = @User_ID
           ,LastChgVersionID = @Version_ID
        FROM mdm.[tbl_2_139_EN] en
        INNER JOIN #MembersToRemove mtr
        ON      en.Version_ID = @Version_ID
            AND en.ID = mtr.Member_ID
            AND mtr.IsPurge = 0;
    END
    ELSE
    BEGIN
        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Deactivate (soft delete) the member in Entity table. (@LogFlag = 1).')
        UPDATE en
        SET Status_ID = 2 -- Deactivated
           ,LastChgDTM = @Now
           ,LastChgUserID = @User_ID
           ,LastChgVersionID = @Version_ID
        OUTPUT DELETED.[Version_ID]
            , DELETED.[LastChgTS]
            , DELETED.[ID]
            , DELETED.[Status_ID]
            , DELETED.[Name]
            , DELETED.[Code]
            , DELETED.[MUID]
            , DELETED.[LastChgDTM]
            , DELETED.[LastChgUserID]
            , @Now
            , @User_ID
            , DELETED.[uda_139_2801]
            , DELETED.[uda_139_2802]
            , DELETED.[uda_139_2803]
            , DELETED.[uda_139_2804]
            , DELETED.[uda_139_2805]
            , DELETED.[uda_139_2806]
            , DELETED.[uda_139_2807]
            , DELETED.[uda_139_2808]
            , DELETED.[uda_139_2809]
            , DELETED.[uda_139_2810]
            , DELETED.[uda_139_2811]
            , DELETED.[uda_139_2812]
            , DELETED.[uda_139_2813]
            , DELETED.[uda_139_2814]
            , DELETED.[uda_139_2815]
            , DELETED.[uda_139_2816]
            , DELETED.[uda_139_2817]
            , DELETED.[uda_139_2818]
            , DELETED.[uda_139_2819]
            , DELETED.[uda_139_2820]
            , DELETED.[uda_139_2821]
            , DELETED.[uda_139_2822]
            , DELETED.[uda_139_2823]
            , DELETED.[uda_139_2824]
            , DELETED.[uda_139_2825]
        INTO [mdm].[tbl_2_139_EN_HS](
              [Version_ID]
            , [ID]
            , [EN_ID]
            , [Status_ID]
            , [Name]
            , [Code]
            , [MUID]
            , [EnterDTM]
            , [EnterUserID]
            , [LastChgDTM]
            , [LastChgUserID]
            , [uda_139_2801]
            , [uda_139_2802]
            , [uda_139_2803]
            , [uda_139_2804]
            , [uda_139_2805]
            , [uda_139_2806]
            , [uda_139_2807]
            , [uda_139_2808]
            , [uda_139_2809]
            , [uda_139_2810]
            , [uda_139_2811]
            , [uda_139_2812]
            , [uda_139_2813]
            , [uda_139_2814]
            , [uda_139_2815]
            , [uda_139_2816]
            , [uda_139_2817]
            , [uda_139_2818]
            , [uda_139_2819]
            , [uda_139_2820]
            , [uda_139_2821]
            , [uda_139_2822]
            , [uda_139_2823]
            , [uda_139_2824]
            , [uda_139_2825]
        )
        FROM mdm.[tbl_2_139_EN] en
        INNER JOIN #MembersToRemove mtr
        ON      en.Version_ID = @Version_ID
            AND en.ID = mtr.Member_ID
            AND mtr.IsPurge = 0;
    END

    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Delete member security.')
    -- Delete member security
    DELETE sra
    FROM mdm.tblSecurityRoleAccessMember sra
    INNER JOIN #MembersToRemove mtr
    ON      sra.Version_ID = @Version_ID
        AND sra.Member_ID = mtr.Member_ID
        AND sra.Entity_ID = @Entity_ID
        AND sra.HierarchyType_ID IN (0, 1) -- Derived and Explicit Hierarchy
        AND sra.MemberType_ID = 1-- Leaf
        AND mtr.IsPurge = 1;

    -- Hard delete the member from Entity table.

    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Get the IDs of any rows in tblFile that are about to be orphaned.')
    -- Get the IDs of any rows in tblFile that are about to be orphaned
    CREATE TABLE #FileIDsToDelete
    (
        ID  INT
    );
    DECLARE @GetFileIdsSQL NVARCHAR(MAX) = mdm.udfFileIDReferencesGetSQL(@Entity_ID, 1/*Leaf*/, NULL, 1/*Soft-deleted members only*/)
    IF LEN(@GetFileIdsSQL) > 0
    BEGIN
        SET @GetFileIdsSQL = CONCAT(N'INSERT INTO #FileIDsToDelete(ID)
', @GetFileIdsSQL);
        EXEC sp_executesql @GetFileIdsSQL;
    END

    SET @Now = GETUTCDATE();
    IF @LogFlag != 1
    BEGIN
        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Hard delete the member from Entity table (@LogFlag != 1).')
        DELETE en
        FROM mdm.[tbl_2_139_EN] en
        INNER JOIN #MembersToRemove mtr
        ON      en.Version_ID = @Version_ID
            AND en.ID = mtr.Member_ID
            AND mtr.IsPurge = 1;
    END
    ELSE
    BEGIN
        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Hard delete the member from Entity table (@LogFlag = 1).')
        DELETE en
        OUTPUT DELETED.[Version_ID]
            , DELETED.[LastChgTS]
            , DELETED.[ID]
            , DELETED.[Status_ID]
            , DELETED.[Name]
            , DELETED.[Code]
            , DELETED.[MUID]
            , DELETED.[LastChgDTM]
            , DELETED.[LastChgUserID]
            , @Now
            , @User_ID
            , DELETED.[uda_139_2801]
            , DELETED.[uda_139_2802]
            , DELETED.[uda_139_2803]
            , DELETED.[uda_139_2804]
            , DELETED.[uda_139_2805]
            , DELETED.[uda_139_2806]
            , DELETED.[uda_139_2807]
            , DELETED.[uda_139_2808]
            , DELETED.[uda_139_2809]
            , DELETED.[uda_139_2810]
            , DELETED.[uda_139_2811]
            , DELETED.[uda_139_2812]
            , DELETED.[uda_139_2813]
            , DELETED.[uda_139_2814]
            , DELETED.[uda_139_2815]
            , DELETED.[uda_139_2816]
            , DELETED.[uda_139_2817]
            , DELETED.[uda_139_2818]
            , DELETED.[uda_139_2819]
            , DELETED.[uda_139_2820]
            , DELETED.[uda_139_2821]
            , DELETED.[uda_139_2822]
            , DELETED.[uda_139_2823]
            , DELETED.[uda_139_2824]
            , DELETED.[uda_139_2825]
        INTO [mdm].[tbl_2_139_EN_HS](
              [Version_ID]
            , [ID]
            , [EN_ID]
            , [Status_ID]
            , [Name]
            , [Code]
            , [MUID]
            , [EnterDTM]
            , [EnterUserID]
            , [LastChgDTM]
            , [LastChgUserID]
            , [uda_139_2801]
            , [uda_139_2802]
            , [uda_139_2803]
            , [uda_139_2804]
            , [uda_139_2805]
            , [uda_139_2806]
            , [uda_139_2807]
            , [uda_139_2808]
            , [uda_139_2809]
            , [uda_139_2810]
            , [uda_139_2811]
            , [uda_139_2812]
            , [uda_139_2813]
            , [uda_139_2814]
            , [uda_139_2815]
            , [uda_139_2816]
            , [uda_139_2817]
            , [uda_139_2818]
            , [uda_139_2819]
            , [uda_139_2820]
            , [uda_139_2821]
            , [uda_139_2822]
            , [uda_139_2823]
            , [uda_139_2824]
            , [uda_139_2825]
        )
        FROM mdm.[tbl_2_139_EN] en
        INNER JOIN #MembersToRemove mtr
        ON      en.Version_ID = @Version_ID
            AND en.ID = mtr.Member_ID
            AND mtr.IsPurge = 1;
    END

    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Delete orphaned files.')
    -- Delete orphaned files.
    IF EXISTS(SELECT 1 FROM #FileIDsToDelete)
    BEGIN
        DECLARE @File_ID mdm.IdList;
        INSERT INTO @File_ID
        SELECT ID 
        FROM #FileIDsToDelete;

        EXEC mdm.udpFilesDelete @File_ID = @File_ID
    END

    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' EXEC mdm.udpSecurityMemberProcessRebuildModelVersion @Version_ID, 1')
    EXEC mdm.udpSecurityMemberProcessRebuildModelVersion @Version_ID, 1;

    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Update the status after the delete (soft delete) and the purge (hard delete)')
    --Update the status after the delete (soft delete) and the purge (hard delete)
    UPDATE [stg].[Assured_Leaf]
    SET ImportStatus_ID = 1 -- OK
    WHERE ImportType IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
        AND ErrorCode = 0
        AND Batch_ID = @Batch_ID;
END -- IF Delete/Purge


IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Get the number of errors for the batch ID')
--Get the number of errors for the batch ID
SELECT @ErrorCount = COUNT(ID) FROM [stg].[Assured_Leaf]
    WHERE Batch_ID = @Batch_ID AND ErrorCode != 0

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Set the status of the batch as Not Running (Completed).')
-- Set the status of the batch as Not Running (Completed).
-- Set the error member count.
UPDATE mdm.tblStgBatch
SET Status_ID = @Completed,
    LastRunEndDTM = GETUTCDATE(),
    LastRunEndUserID = @User_ID,
    ErrorMemberCount = @ErrorCount
WHERE ID = @Batch_ID

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Commit only if not nested')
IF @TranCounter = 0 COMMIT TRANSACTION; --Commit only if we are not nested

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' [stg].[udp_Assured_Leaf]  end')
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
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' [stg].[udp_Assured_Leaf]  end')
    RETURN @OtherRuntimeError;
END CATCH
SET NOCOUNT OFF;
END;