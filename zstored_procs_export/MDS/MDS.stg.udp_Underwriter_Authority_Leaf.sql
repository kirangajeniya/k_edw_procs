-- Database: MDS
-- Schema: stg
-- Procedure: udp_Underwriter_Authority_Leaf

CREATE PROCEDURE [stg].[udp_Underwriter_Authority_Leaf]
@VersionName NVARCHAR(50), @LogFlag INT=0, @BatchTag NVARCHAR(50)=N'', @Batch_ID INT=NULL, @UserName NVARCHAR(100) = NULL, @User_ID INT = 0, @Debug BIT = 0
WITH EXECUTE AS 'mds_schema_user'
AS
BEGIN

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' [stg].[udp_Underwriter_Authority_Leaf]  start')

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
SET @Entity_ID = 84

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
    SELECT @MemberCount = COUNT(ID) FROM [stg].[Underwriter_Authority_Leaf]
        WHERE BatchTag = @BatchTag AND ImportStatus_ID = 0 -- Default
    IF @MemberCount = 0 BEGIN
        RETURN @NoRecordToProcessError;
    END; -- IF
END; -- IF
ELSE IF @Batch_ID IS NOT NULL BEGIN
    SELECT @MemberCount = COUNT(ID) FROM [stg].[Underwriter_Authority_Leaf]
        WHERE Batch_ID = @Batch_ID AND ImportStatus_ID = 0 -- Default
    IF @MemberCount = 0 BEGIN
        RETURN @NoRecordToProcessError;
    END; -- IF
END; -- IF

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' If neither @BatchTag nor @Batch_ID is specified assume that a blank @BatchTag is specified.')
-- If neither @BatchTag nor @Batch_ID is specified assume that a blank @BatchTag is specified.

IF @Batch_ID IS NULL AND LEN(@BatchTag) = 0 BEGIN
    SELECT @MemberCount = COUNT(ID) FROM [stg].[Underwriter_Authority_Leaf]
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
               FROM [stg].[Underwriter_Authority_Leaf]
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
            FROM [stg].[Underwriter_Authority_Leaf]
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
        UPDATE [stg].[Underwriter_Authority_Leaf]
        SET Batch_ID = @NewBatch_ID
        WHERE Batch_ID = @Batch_ID AND ImportStatus_ID = 0 -- Default
    END; --IF
    ELSE BEGIN
        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' @GetNewBatch_ID <> @BatchIDNotFound')
        UPDATE [stg].[Underwriter_Authority_Leaf]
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
FROM [stg].[Underwriter_Authority_Leaf]
WHERE ImportStatus_ID = 0 -- Default
    AND Batch_ID = @Batch_ID;

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check for Error 210001- Multiple Records for the same member record')
--Error Check all staged members
--Error 210001 Binary Location 2^1: Multiple Records for the same member record
UPDATE stgl
SET ErrorCode = stgl.ErrorCode | 2
FROM [stg].[Underwriter_Authority_Leaf] stgl
INNER JOIN [stg].[Underwriter_Authority_Leaf] stgl2
ON      stgl.Code = stgl2.Code
    AND stgl.ID <> stgl2.ID
    AND stgl.Batch_ID = stgl2.Batch_ID
WHERE stgl.ImportStatus_ID = 0 -- Default
    AND stgl.Batch_ID = @Batch_ID;
    
-- skip DBA and auto-gen Code check for Delete/Purge
IF EXISTS(SELECT 1 FROM @UsedImportTypes WHERE ImportType IN (1/*Insert*/, 2/*MergeOverwrite*/, 0/*MergeOptimistic*/))
BEGIN


IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([Underwriter]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[Underwriter]', inserted.[Underwriter], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Underwriter_Authority_Leaf] stgl
LEFT JOIN mdm.tbl_2_65_EN dm
ON      stgl.[Underwriter] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[Underwriter],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([Year Of Account]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[Year Of Account]', inserted.[Year Of Account], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Underwriter_Authority_Leaf] stgl
LEFT JOIN mdm.tbl_2_30_EN dm
ON      stgl.[Year Of Account] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[Year Of Account],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([Department]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[Department]', inserted.[Department], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Underwriter_Authority_Leaf] stgl
LEFT JOIN mdm.tbl_2_48_EN dm
ON      stgl.[Department] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[Department],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([Line of Business]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[Line of Business]', inserted.[Line of Business], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Underwriter_Authority_Leaf] stgl
LEFT JOIN mdm.tbl_2_49_EN dm
ON      stgl.[Line of Business] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[Line of Business],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([Is Primary]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[Is Primary]', inserted.[Is Primary], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Underwriter_Authority_Leaf] stgl
LEFT JOIN mdm.tbl_2_59_EN dm
ON      stgl.[Is Primary] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[Is Primary],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([Policy Limit Currency]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[Policy Limit Currency]', inserted.[Policy Limit Currency], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Underwriter_Authority_Leaf] stgl
LEFT JOIN mdm.tbl_2_12_EN dm
ON      stgl.[Policy Limit Currency] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[Policy Limit Currency],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([Can Write Direct Business]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[Can Write Direct Business]', inserted.[Can Write Direct Business], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Underwriter_Authority_Leaf] stgl
LEFT JOIN mdm.tbl_2_59_EN dm
ON      stgl.[Can Write Direct Business] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[Can Write Direct Business],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([Can Accept FAC RI]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[Can Accept FAC RI]', inserted.[Can Accept FAC RI], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Underwriter_Authority_Leaf] stgl
LEFT JOIN mdm.tbl_2_59_EN dm
ON      stgl.[Can Accept FAC RI] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[Can Accept FAC RI],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([Can Accept Treaty Business]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[Can Accept Treaty Business]', inserted.[Can Accept Treaty Business], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Underwriter_Authority_Leaf] stgl
LEFT JOIN mdm.tbl_2_59_EN dm
ON      stgl.[Can Accept Treaty Business] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[Can Accept Treaty Business],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([Can Purchase FAC RI]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[Can Purchase FAC RI]', inserted.[Can Purchase FAC RI], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Underwriter_Authority_Leaf] stgl
LEFT JOIN mdm.tbl_2_59_EN dm
ON      stgl.[Can Purchase FAC RI] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[Can Purchase FAC RI],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([Can Purchase Treaty RI]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[Can Purchase Treaty RI]', inserted.[Can Purchase Treaty RI], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Underwriter_Authority_Leaf] stgl
LEFT JOIN mdm.tbl_2_59_EN dm
ON      stgl.[Can Purchase Treaty RI] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[Can Purchase Treaty RI],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([May accept consortia, full and rated binders]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[May accept consortia, full and rated binders]', inserted.[May accept consortia, full and rated binders], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Underwriter_Authority_Leaf] stgl
LEFT JOIN mdm.tbl_2_59_EN dm
ON      stgl.[May accept consortia, full and rated binders] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[May accept consortia, full and rated binders],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([May accept prior-submit binders and lineslips]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[May accept prior-submit binders and lineslips]', inserted.[May accept prior-submit binders and lineslips], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Underwriter_Authority_Leaf] stgl
LEFT JOIN mdm.tbl_2_59_EN dm
ON      stgl.[May accept prior-submit binders and lineslips] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[May accept prior-submit binders and lineslips],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([May accept profit commissions, profit sharing or similar clauses]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[May accept profit commissions, profit sharing or similar clauses]', inserted.[May accept profit commissions, profit sharing or similar clauses], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Underwriter_Authority_Leaf] stgl
LEFT JOIN mdm.tbl_2_59_EN dm
ON      stgl.[May accept profit commissions, profit sharing or similar clauses] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[May accept profit commissions, profit sharing or similar clauses],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([May write global programmes]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[May write global programmes]', inserted.[May write global programmes], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Underwriter_Authority_Leaf] stgl
LEFT JOIN mdm.tbl_2_59_EN dm
ON      stgl.[May write global programmes] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[May write global programmes],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' ([Direct or Assumed]) Check for Error 210003- The attribute value references a member that does not exist or is inactive')
-- Error 210003 The attribute value references a member that does not exist or is inactive. Binary Location 2^2:
UPDATE stgl
SET ErrorCode = ErrorCode | 4
    OUTPUT inserted.Batch_ID, inserted.Code, N'[Direct or Assumed]', inserted.[Direct or Assumed], 210003
    INTO [mdm].[tblStgErrorDetail] (Batch_ID, Code, AttributeName, AttributeValue, UniqueErrorCode)
FROM [stg].[Underwriter_Authority_Leaf] stgl
LEFT JOIN mdm.tbl_2_83_EN dm
ON      stgl.[Direct or Assumed] = dm.Code
    AND dm.Status_ID = 1 -- Active
    AND dm.Version_ID = @Version_ID
WHERE   stgl.ImportType NOT IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
    AND LEN(ISNULL(NULLIF(stgl.[Direct or Assumed],  @NULLText), N'')) > 0
    AND stgl.Batch_ID = @Batch_ID 
    AND stgl.ImportStatus_ID = 0 -- Default
    AND dm.Code IS NULL


    IF (@AllowCodeGen = 0)
    BEGIN
        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check for Error 210035- Code generation is not allowed for the entity, Code is Mandatory')
        --Error 210035 Binary Location 2^5: Code generation is not allowed for the entity, Code is Mandatory
        UPDATE [stg].[Underwriter_Authority_Leaf]
        SET ErrorCode = ErrorCode | 32
        WHERE ISNULL(Code, N'') = N'' AND ImportStatus_ID = 0 -- Default
            AND Batch_ID = @Batch_ID;
    END
    ELSE
    BEGIN
        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check for Error 210035- Code generation is allowed for the entity and the Code is an empty string (NULL is allowed)')
        --Error 210035 Binary Location 2^5: Code generation is allowed for the entity and the Code is an empty string (NULL is allowed).
        UPDATE [stg].[Underwriter_Authority_Leaf]
        SET ErrorCode = ErrorCode | 32
        WHERE Code = N'' AND ImportStatus_ID = 0 -- Default
            AND Batch_ID = @Batch_ID;

    END; --IF
END -- IF Insert/Merge


IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check for Error 210041- ROOT is not a valid MemberCode')
--Error 210041 Binary Location 2^6: ROOT is not a valid MemberCode
UPDATE [stg].[Underwriter_Authority_Leaf]
SET ErrorCode = ErrorCode | 64
WHERE UPPER(Code) = N'ROOT' AND ImportStatus_ID = 0 -- Default
    AND Batch_ID = @Batch_ID;

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check for Error 210042- MDMUnused is not a valid MemberCode')
--Error 210042 Binary Location 2^7: MDMUnused is not a valid MemberCode
UPDATE [stg].[Underwriter_Authority_Leaf]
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
    FROM [stg].[Underwriter_Authority_Leaf] stgl
    LEFT JOIN mdm.[tbl_2_84_EN] en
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
    FROM [stg].[Underwriter_Authority_Leaf] stgl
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
    FROM [stg].[Underwriter_Authority_Leaf] sc
    INNER JOIN mdm.[tbl_2_84_EN] AS tSource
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
    FROM [stg].[Underwriter_Authority_Leaf] sc
    INNER JOIN mdm.[tbl_2_84_EN] AS tSource
    ON sc.NewCode = tSource.Code
    WHERE   tSource.Status_ID = 1 -- Active
        AND tSource.Version_ID = @Version_ID
        AND sc.ImportType IN (0/*MergeOptimistic*/, 2/*MergeOverwrite*/)
        AND sc.ImportStatus_ID = 0 -- Default
        AND sc.Batch_ID = @Batch_ID;
END -- IF Merge

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Check for Error 210058- Invalid ImportType')
--Error 210058 Binary Location 2^10: Invalid ImportType
UPDATE [stg].[Underwriter_Authority_Leaf]
SET ErrorCode = ErrorCode | 1024
WHERE ImportType > 6/*max*/ AND ImportStatus_ID = 0 -- Default
    AND Batch_ID = @Batch_ID;

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Set ImportStatus on all records with at least one error')
--Set ImportStatus on all records with at least one error
UPDATE [stg].[Underwriter_Authority_Leaf]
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
    SELECT Code FROM [stg].[Underwriter_Authority_Leaf]
    WHERE ErrorCode = 0 AND ImportStatus_ID = 0 -- Default
        AND Batch_ID = @Batch_ID AND Code IS NOT NULL;

    INSERT @CodesToProcess (MemberCode)
    SELECT NewCode FROM [stg].[Underwriter_Authority_Leaf]
    WHERE ErrorCode = 0 AND ImportStatus_ID = 0 -- Default
        AND Batch_ID = @Batch_ID AND NewCode IS NOT NULL;

    --Process the user-provided codes to update the code gen info table with the largest one.
    EXEC mdm.udpProcessCodes @Entity_ID, @CodesToProcess;

    --If code generation is allowed populate new codes into the staging table.
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Generate the codes.')
    --Generate the codes.
    SELECT @NumberOfCodes = COUNT(*) FROM [stg].[Underwriter_Authority_Leaf]
    WHERE ImportStatus_ID = 0 -- Default
        AND Batch_ID = @Batch_ID AND Code IS NULL;

    EXEC mdm.udpGenerateCodeRange @Entity_ID = @Entity_ID, @NumberOfCodesToGenerate = @NumberOfCodes, @CodeRangeStart = @StartCode OUTPUT, @CodeRangeEnd = @EndCode OUTPUT;

    DECLARE @CodeCounter BIGINT = @StartCode - 1;

    --Set generated codes into the staging table.
    UPDATE [stg].[Underwriter_Authority_Leaf]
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

        ,uda_84_1543 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1544 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1545 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1546 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1547 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1548 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1549 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1550 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1551 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1552 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1553 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1554 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1555 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1556 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1557 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_2235 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_2236 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_2237 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1558 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_2477 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1559 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1560 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1561 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1562 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,uda_84_1815 NVARCHAR(MAX)  COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1543 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1544 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1545 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1546 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1547 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1548 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1549 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1550 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1551 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1552 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1553 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1554 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1555 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1556 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1557 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_2235 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_2236 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_2237 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1558 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_2477 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1559 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1560 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1561 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1562 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
        ,New_uda_84_1815 NVARCHAR(MAX) COLLATE DATABASE_DEFAULT NULL 
);

IF EXISTS(SELECT 1 FROM @UsedImportTypes WHERE ImportType IN (0/*MergeOptimistic*/, 1/*Insert*/, 2/*MergeOverwrite*/))
BEGIN
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Set ImportStatus_ID to Processing for new members.')
    --Process Insert all new error free records into MDS internal table.
    UPDATE stgl
    SET ImportStatus_ID = 3 -- Processing
    FROM [stg].[Underwriter_Authority_Leaf] stgl
    LEFT JOIN  mdm.[tbl_2_84_EN] en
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

        INSERT INTO mdm.[tbl_2_84_EN]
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
                ,[uda_84_1549] --[New Business Max Limit per Risk or Programme]
                ,[uda_84_1550] --[Renewal Business Max Limit per Risk or Programme]
                ,[uda_84_1551] --[Maximum Premium per Risk or Programme]
                ,[uda_84_1552] --[Maximum Brokerage Per Cent]
                ,[uda_84_1558] --[Max Policy Period Months inc Odd Time]
                ,[uda_84_1559] --[Permitted Deviation From Approved Pricing tools PC]
                ,[uda_84_1560] --[Max No Of Days In Advance Of Incept Date To Bind]
                ,[uda_84_1561] --[Max Number of Days Post Inception To Quote]
                ,[uda_84_1815] --[Comments]
                ,[uda_84_1543] --[Underwriter]
                ,[uda_84_1544] --[Year Of Account]
                ,[uda_84_1545] --[Department]
                ,[uda_84_1546] --[Line of Business]
                ,[uda_84_1547] --[Is Primary]
                ,[uda_84_1548] --[Policy Limit Currency]
                ,[uda_84_1553] --[Can Write Direct Business]
                ,[uda_84_1554] --[Can Accept FAC RI]
                ,[uda_84_1555] --[Can Accept Treaty Business]
                ,[uda_84_1556] --[Can Purchase FAC RI]
                ,[uda_84_1557] --[Can Purchase Treaty RI]
                ,[uda_84_2235] --[May accept consortia, full and rated binders]
                ,[uda_84_2236] --[May accept prior-submit binders and lineslips]
                ,[uda_84_2237] --[May accept profit commissions, profit sharing or similar clauses]
                ,[uda_84_2477] --[May write global programmes]
                ,[uda_84_1562] --[Direct or Assumed]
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
            @Version_ID,NULLIF(stgl.[New Business Max Limit per Risk or Programme],@NULLNumber),
NULLIF(stgl.[Renewal Business Max Limit per Risk or Programme],@NULLNumber),
NULLIF(stgl.[Maximum Premium per Risk or Programme],@NULLNumber),
NULLIF(stgl.[Maximum Brokerage Per Cent],@NULLNumber),
NULLIF(stgl.[Max Policy Period Months inc Odd Time],@NULLNumber),
NULLIF(stgl.[Permitted Deviation From Approved Pricing tools PC],@NULLNumber),
NULLIF(stgl.[Max No Of Days In Advance Of Incept Date To Bind],@NULLNumber),
NULLIF(stgl.[Max Number of Days Post Inception To Quote],@NULLNumber),
NULLIF(stgl.[Comments],@NULLText),CASE WHEN stgl.[Underwriter] = @NULLText THEN NULL ELSE [Underwriter].ID END,
CASE WHEN stgl.[Year Of Account] = @NULLText THEN NULL ELSE [Year Of Account].ID END,
CASE WHEN stgl.[Department] = @NULLText THEN NULL ELSE [Department].ID END,
CASE WHEN stgl.[Line of Business] = @NULLText THEN NULL ELSE [Line of Business].ID END,
CASE WHEN stgl.[Is Primary] = @NULLText THEN NULL ELSE [Is Primary].ID END,
CASE WHEN stgl.[Policy Limit Currency] = @NULLText THEN NULL ELSE [Policy Limit Currency].ID END,
CASE WHEN stgl.[Can Write Direct Business] = @NULLText THEN NULL ELSE [Can Write Direct Business].ID END,
CASE WHEN stgl.[Can Accept FAC RI] = @NULLText THEN NULL ELSE [Can Accept FAC RI].ID END,
CASE WHEN stgl.[Can Accept Treaty Business] = @NULLText THEN NULL ELSE [Can Accept Treaty Business].ID END,
CASE WHEN stgl.[Can Purchase FAC RI] = @NULLText THEN NULL ELSE [Can Purchase FAC RI].ID END,
CASE WHEN stgl.[Can Purchase Treaty RI] = @NULLText THEN NULL ELSE [Can Purchase Treaty RI].ID END,
CASE WHEN stgl.[May accept consortia, full and rated binders] = @NULLText THEN NULL ELSE [May accept consortia, full and rated binders].ID END,
CASE WHEN stgl.[May accept prior-submit binders and lineslips] = @NULLText THEN NULL ELSE [May accept prior-submit binders and lineslips].ID END,
CASE WHEN stgl.[May accept profit commissions, profit sharing or similar clauses] = @NULLText THEN NULL ELSE [May accept profit commissions, profit sharing or similar clauses].ID END,
CASE WHEN stgl.[May write global programmes] = @NULLText THEN NULL ELSE [May write global programmes].ID END,
CASE WHEN stgl.[Direct or Assumed] = @NULLText THEN NULL ELSE [Direct or Assumed].ID END
        FROM [stg].[Underwriter_Authority_Leaf] stgl 
LEFT JOIN mdm.tbl_2_65_EN [Underwriter]
ON      stgl.[Underwriter] = [Underwriter].Code
    AND [Underwriter].Version_ID = @Version_ID
    AND [Underwriter].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_30_EN [Year Of Account]
ON      stgl.[Year Of Account] = [Year Of Account].Code
    AND [Year Of Account].Version_ID = @Version_ID
    AND [Year Of Account].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_48_EN [Department]
ON      stgl.[Department] = [Department].Code
    AND [Department].Version_ID = @Version_ID
    AND [Department].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_49_EN [Line of Business]
ON      stgl.[Line of Business] = [Line of Business].Code
    AND [Line of Business].Version_ID = @Version_ID
    AND [Line of Business].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Is Primary]
ON      stgl.[Is Primary] = [Is Primary].Code
    AND [Is Primary].Version_ID = @Version_ID
    AND [Is Primary].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_12_EN [Policy Limit Currency]
ON      stgl.[Policy Limit Currency] = [Policy Limit Currency].Code
    AND [Policy Limit Currency].Version_ID = @Version_ID
    AND [Policy Limit Currency].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Write Direct Business]
ON      stgl.[Can Write Direct Business] = [Can Write Direct Business].Code
    AND [Can Write Direct Business].Version_ID = @Version_ID
    AND [Can Write Direct Business].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Accept FAC RI]
ON      stgl.[Can Accept FAC RI] = [Can Accept FAC RI].Code
    AND [Can Accept FAC RI].Version_ID = @Version_ID
    AND [Can Accept FAC RI].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Accept Treaty Business]
ON      stgl.[Can Accept Treaty Business] = [Can Accept Treaty Business].Code
    AND [Can Accept Treaty Business].Version_ID = @Version_ID
    AND [Can Accept Treaty Business].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Purchase FAC RI]
ON      stgl.[Can Purchase FAC RI] = [Can Purchase FAC RI].Code
    AND [Can Purchase FAC RI].Version_ID = @Version_ID
    AND [Can Purchase FAC RI].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Purchase Treaty RI]
ON      stgl.[Can Purchase Treaty RI] = [Can Purchase Treaty RI].Code
    AND [Can Purchase Treaty RI].Version_ID = @Version_ID
    AND [Can Purchase Treaty RI].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May accept consortia, full and rated binders]
ON      stgl.[May accept consortia, full and rated binders] = [May accept consortia, full and rated binders].Code
    AND [May accept consortia, full and rated binders].Version_ID = @Version_ID
    AND [May accept consortia, full and rated binders].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May accept prior-submit binders and lineslips]
ON      stgl.[May accept prior-submit binders and lineslips] = [May accept prior-submit binders and lineslips].Code
    AND [May accept prior-submit binders and lineslips].Version_ID = @Version_ID
    AND [May accept prior-submit binders and lineslips].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May accept profit commissions, profit sharing or similar clauses]
ON      stgl.[May accept profit commissions, profit sharing or similar clauses] = [May accept profit commissions, profit sharing or similar clauses].Code
    AND [May accept profit commissions, profit sharing or similar clauses].Version_ID = @Version_ID
    AND [May accept profit commissions, profit sharing or similar clauses].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May write global programmes]
ON      stgl.[May write global programmes] = [May write global programmes].Code
    AND [May write global programmes].Version_ID = @Version_ID
    AND [May write global programmes].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_83_EN [Direct or Assumed]
ON      stgl.[Direct or Assumed] = [Direct or Assumed].Code
    AND [Direct or Assumed].Version_ID = @Version_ID
    AND [Direct or Assumed].Status_ID = 1 -- Active
        WHERE stgl.ImportStatus_ID = 3 -- Processing 
            AND stgl.Batch_ID = @Batch_ID;
        
        END
    ELSE
    BEGIN
        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Insert into EN table (@LogFlag = 1).')
        INSERT INTO mdm.[tbl_2_84_EN]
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
                ,[uda_84_1549] --[New Business Max Limit per Risk or Programme]
                ,[uda_84_1550] --[Renewal Business Max Limit per Risk or Programme]
                ,[uda_84_1551] --[Maximum Premium per Risk or Programme]
                ,[uda_84_1552] --[Maximum Brokerage Per Cent]
                ,[uda_84_1558] --[Max Policy Period Months inc Odd Time]
                ,[uda_84_1559] --[Permitted Deviation From Approved Pricing tools PC]
                ,[uda_84_1560] --[Max No Of Days In Advance Of Incept Date To Bind]
                ,[uda_84_1561] --[Max Number of Days Post Inception To Quote]
                ,[uda_84_1815] --[Comments]
                ,[uda_84_1543] --[Underwriter]
                ,[uda_84_1544] --[Year Of Account]
                ,[uda_84_1545] --[Department]
                ,[uda_84_1546] --[Line of Business]
                ,[uda_84_1547] --[Is Primary]
                ,[uda_84_1548] --[Policy Limit Currency]
                ,[uda_84_1553] --[Can Write Direct Business]
                ,[uda_84_1554] --[Can Accept FAC RI]
                ,[uda_84_1555] --[Can Accept Treaty Business]
                ,[uda_84_1556] --[Can Purchase FAC RI]
                ,[uda_84_1557] --[Can Purchase Treaty RI]
                ,[uda_84_2235] --[May accept consortia, full and rated binders]
                ,[uda_84_2236] --[May accept prior-submit binders and lineslips]
                ,[uda_84_2237] --[May accept profit commissions, profit sharing or similar clauses]
                ,[uda_84_2477] --[May write global programmes]
                ,[uda_84_1562] --[Direct or Assumed]
        )
        
        OUTPUT inserted.ID, inserted.MUID, inserted.Code, inserted.Code, inserted.Name, inserted.Name , NULL , NULL , NULL , NULL , NULL , NULL , NULL , NULL , NULL , NULL , NULL , NULL , NULL , NULL , NULL , NULL , NULL , NULL , NULL , NULL , NULL , NULL , NULL , NULL , NULL , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1543]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1544]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1545]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1546]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1547]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1548]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1549]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1550]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1551]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1552]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1553]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1554]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1555]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1556]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1557]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_2235]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_2236]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_2237]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1558]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_2477]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1559]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1560]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1561]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1562]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1815]) 
            INTO #TRANLOG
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
            @Version_ID,NULLIF(stgl.[New Business Max Limit per Risk or Programme],@NULLNumber),
NULLIF(stgl.[Renewal Business Max Limit per Risk or Programme],@NULLNumber),
NULLIF(stgl.[Maximum Premium per Risk or Programme],@NULLNumber),
NULLIF(stgl.[Maximum Brokerage Per Cent],@NULLNumber),
NULLIF(stgl.[Max Policy Period Months inc Odd Time],@NULLNumber),
NULLIF(stgl.[Permitted Deviation From Approved Pricing tools PC],@NULLNumber),
NULLIF(stgl.[Max No Of Days In Advance Of Incept Date To Bind],@NULLNumber),
NULLIF(stgl.[Max Number of Days Post Inception To Quote],@NULLNumber),
NULLIF(stgl.[Comments],@NULLText),CASE WHEN stgl.[Underwriter] = @NULLText THEN NULL ELSE [Underwriter].ID END,
CASE WHEN stgl.[Year Of Account] = @NULLText THEN NULL ELSE [Year Of Account].ID END,
CASE WHEN stgl.[Department] = @NULLText THEN NULL ELSE [Department].ID END,
CASE WHEN stgl.[Line of Business] = @NULLText THEN NULL ELSE [Line of Business].ID END,
CASE WHEN stgl.[Is Primary] = @NULLText THEN NULL ELSE [Is Primary].ID END,
CASE WHEN stgl.[Policy Limit Currency] = @NULLText THEN NULL ELSE [Policy Limit Currency].ID END,
CASE WHEN stgl.[Can Write Direct Business] = @NULLText THEN NULL ELSE [Can Write Direct Business].ID END,
CASE WHEN stgl.[Can Accept FAC RI] = @NULLText THEN NULL ELSE [Can Accept FAC RI].ID END,
CASE WHEN stgl.[Can Accept Treaty Business] = @NULLText THEN NULL ELSE [Can Accept Treaty Business].ID END,
CASE WHEN stgl.[Can Purchase FAC RI] = @NULLText THEN NULL ELSE [Can Purchase FAC RI].ID END,
CASE WHEN stgl.[Can Purchase Treaty RI] = @NULLText THEN NULL ELSE [Can Purchase Treaty RI].ID END,
CASE WHEN stgl.[May accept consortia, full and rated binders] = @NULLText THEN NULL ELSE [May accept consortia, full and rated binders].ID END,
CASE WHEN stgl.[May accept prior-submit binders and lineslips] = @NULLText THEN NULL ELSE [May accept prior-submit binders and lineslips].ID END,
CASE WHEN stgl.[May accept profit commissions, profit sharing or similar clauses] = @NULLText THEN NULL ELSE [May accept profit commissions, profit sharing or similar clauses].ID END,
CASE WHEN stgl.[May write global programmes] = @NULLText THEN NULL ELSE [May write global programmes].ID END,
CASE WHEN stgl.[Direct or Assumed] = @NULLText THEN NULL ELSE [Direct or Assumed].ID END
        FROM [stg].[Underwriter_Authority_Leaf] stgl 
LEFT JOIN mdm.tbl_2_65_EN [Underwriter]
ON      stgl.[Underwriter] = [Underwriter].Code
    AND [Underwriter].Version_ID = @Version_ID
    AND [Underwriter].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_30_EN [Year Of Account]
ON      stgl.[Year Of Account] = [Year Of Account].Code
    AND [Year Of Account].Version_ID = @Version_ID
    AND [Year Of Account].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_48_EN [Department]
ON      stgl.[Department] = [Department].Code
    AND [Department].Version_ID = @Version_ID
    AND [Department].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_49_EN [Line of Business]
ON      stgl.[Line of Business] = [Line of Business].Code
    AND [Line of Business].Version_ID = @Version_ID
    AND [Line of Business].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Is Primary]
ON      stgl.[Is Primary] = [Is Primary].Code
    AND [Is Primary].Version_ID = @Version_ID
    AND [Is Primary].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_12_EN [Policy Limit Currency]
ON      stgl.[Policy Limit Currency] = [Policy Limit Currency].Code
    AND [Policy Limit Currency].Version_ID = @Version_ID
    AND [Policy Limit Currency].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Write Direct Business]
ON      stgl.[Can Write Direct Business] = [Can Write Direct Business].Code
    AND [Can Write Direct Business].Version_ID = @Version_ID
    AND [Can Write Direct Business].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Accept FAC RI]
ON      stgl.[Can Accept FAC RI] = [Can Accept FAC RI].Code
    AND [Can Accept FAC RI].Version_ID = @Version_ID
    AND [Can Accept FAC RI].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Accept Treaty Business]
ON      stgl.[Can Accept Treaty Business] = [Can Accept Treaty Business].Code
    AND [Can Accept Treaty Business].Version_ID = @Version_ID
    AND [Can Accept Treaty Business].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Purchase FAC RI]
ON      stgl.[Can Purchase FAC RI] = [Can Purchase FAC RI].Code
    AND [Can Purchase FAC RI].Version_ID = @Version_ID
    AND [Can Purchase FAC RI].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Purchase Treaty RI]
ON      stgl.[Can Purchase Treaty RI] = [Can Purchase Treaty RI].Code
    AND [Can Purchase Treaty RI].Version_ID = @Version_ID
    AND [Can Purchase Treaty RI].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May accept consortia, full and rated binders]
ON      stgl.[May accept consortia, full and rated binders] = [May accept consortia, full and rated binders].Code
    AND [May accept consortia, full and rated binders].Version_ID = @Version_ID
    AND [May accept consortia, full and rated binders].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May accept prior-submit binders and lineslips]
ON      stgl.[May accept prior-submit binders and lineslips] = [May accept prior-submit binders and lineslips].Code
    AND [May accept prior-submit binders and lineslips].Version_ID = @Version_ID
    AND [May accept prior-submit binders and lineslips].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May accept profit commissions, profit sharing or similar clauses]
ON      stgl.[May accept profit commissions, profit sharing or similar clauses] = [May accept profit commissions, profit sharing or similar clauses].Code
    AND [May accept profit commissions, profit sharing or similar clauses].Version_ID = @Version_ID
    AND [May accept profit commissions, profit sharing or similar clauses].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May write global programmes]
ON      stgl.[May write global programmes] = [May write global programmes].Code
    AND [May write global programmes].Version_ID = @Version_ID
    AND [May write global programmes].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_83_EN [Direct or Assumed]
ON      stgl.[Direct or Assumed] = [Direct or Assumed].Code
    AND [Direct or Assumed].Version_ID = @Version_ID
    AND [Direct or Assumed].Status_ID = 1 -- Active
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
        FROM [stg].[Underwriter_Authority_Leaf] stgl
        INNER JOIN [mdm].[tbl_2_84_EN] en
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

    IF @LogFlag = 1
    BEGIN
        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Insert into TransactionTble (@LogFlag = 1)')
        --Log member creation transactions.
        --In this case OldValue, OldCode, NewValue, and NewCode are blank.
        INSERT INTO [mdm].[tbl_2_TR]
        (
            Version_ID,
            TransactionType_ID,
            OriginalTransaction_ID,
            Hierarchy_ID,
            Entity_ID,
            Member_ID,
            Member_MUID,
            MemberType_ID,
            MemberCode,
            OldValue,
            OldCode,
            NewValue,
            NewCode,
            Batch_ID,
            EnterDTM,
            EnterUserID,
            LastChgDTM,
            LastChgUserID
        )
        SELECT
            @Version_ID, --Version_ID
            @MemberCreateTransaction, --TransactionType_ID
            0, --OriginalTransaction_ID
            NULL, --Hierarchy_ID
            @Entity_ID, --Entity_ID
            en.ID, --Member_ID
            en.MUID, --Member_MUID
            @LeafMemberTypeID, --MemberType_ID
            stgl.Code,
            N'', --OldValue
            N'', --OldCode
            N'', --NewValue
            N'', --NewCode
            @Batch_ID,
            GETUTCDATE(),
            @User_ID,
            GETUTCDATE(),
            @User_ID
        FROM mdm.[tbl_2_84_EN] en
        INNER JOIN [stg].[Underwriter_Authority_Leaf] stgl
        ON      en.Code = stgl.Code
            AND en.Status_ID = 1 -- Active
            AND en.Version_ID = @Version_ID
            AND stgl.ImportStatus_ID = 3 -- Processing
            AND stgl.Batch_ID = @Batch_ID
    END;
    -- Inserting records is done. Updated the status.
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Inserting records is done. Updated the status')

    UPDATE [stg].[Underwriter_Authority_Leaf]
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
    FROM [stg].[Underwriter_Authority_Leaf] stgl
    INNER JOIN mdm.[tbl_2_84_EN] en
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
            FROM mdm.[tbl_2_84_EN] en
            INNER JOIN [stg].[Underwriter_Authority_Leaf] stgl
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
            FROM mdm.[tbl_2_84_EN] en
            INNER JOIN [stg].[Underwriter_Authority_Leaf] stgl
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
            FROM mdm.[tbl_2_84_EN] en
            INNER JOIN [stg].[Underwriter_Authority_Leaf] stgl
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
            FROM mdm.[tbl_2_84_EN] en
            INNER JOIN [stg].[Underwriter_Authority_Leaf] stgl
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
                ,[uda_84_1543] = CASE WHEN stgl.[Underwriter] = @NULLText THEN NULL
            ELSE ISNULL([Underwriter].ID, en.[uda_84_1543]) END
            ,[uda_84_1544] = CASE WHEN stgl.[Year Of Account] = @NULLText THEN NULL
            ELSE ISNULL([Year Of Account].ID, en.[uda_84_1544]) END
            ,[uda_84_1545] = CASE WHEN stgl.[Department] = @NULLText THEN NULL
            ELSE ISNULL([Department].ID, en.[uda_84_1545]) END
            ,[uda_84_1546] = CASE WHEN stgl.[Line of Business] = @NULLText THEN NULL
            ELSE ISNULL([Line of Business].ID, en.[uda_84_1546]) END
            ,[uda_84_1547] = CASE WHEN stgl.[Is Primary] = @NULLText THEN NULL
            ELSE ISNULL([Is Primary].ID, en.[uda_84_1547]) END
            ,[uda_84_1548] = CASE WHEN stgl.[Policy Limit Currency] = @NULLText THEN NULL
            ELSE ISNULL([Policy Limit Currency].ID, en.[uda_84_1548]) END
            ,[uda_84_1553] = CASE WHEN stgl.[Can Write Direct Business] = @NULLText THEN NULL
            ELSE ISNULL([Can Write Direct Business].ID, en.[uda_84_1553]) END
            ,[uda_84_1554] = CASE WHEN stgl.[Can Accept FAC RI] = @NULLText THEN NULL
            ELSE ISNULL([Can Accept FAC RI].ID, en.[uda_84_1554]) END
            ,[uda_84_1555] = CASE WHEN stgl.[Can Accept Treaty Business] = @NULLText THEN NULL
            ELSE ISNULL([Can Accept Treaty Business].ID, en.[uda_84_1555]) END
            ,[uda_84_1556] = CASE WHEN stgl.[Can Purchase FAC RI] = @NULLText THEN NULL
            ELSE ISNULL([Can Purchase FAC RI].ID, en.[uda_84_1556]) END
            ,[uda_84_1557] = CASE WHEN stgl.[Can Purchase Treaty RI] = @NULLText THEN NULL
            ELSE ISNULL([Can Purchase Treaty RI].ID, en.[uda_84_1557]) END
            ,[uda_84_2235] = CASE WHEN stgl.[May accept consortia, full and rated binders] = @NULLText THEN NULL
            ELSE ISNULL([May accept consortia, full and rated binders].ID, en.[uda_84_2235]) END
            ,[uda_84_2236] = CASE WHEN stgl.[May accept prior-submit binders and lineslips] = @NULLText THEN NULL
            ELSE ISNULL([May accept prior-submit binders and lineslips].ID, en.[uda_84_2236]) END
            ,[uda_84_2237] = CASE WHEN stgl.[May accept profit commissions, profit sharing or similar clauses] = @NULLText THEN NULL
            ELSE ISNULL([May accept profit commissions, profit sharing or similar clauses].ID, en.[uda_84_2237]) END
            ,[uda_84_2477] = CASE WHEN stgl.[May write global programmes] = @NULLText THEN NULL
            ELSE ISNULL([May write global programmes].ID, en.[uda_84_2477]) END
            ,[uda_84_1562] = CASE WHEN stgl.[Direct or Assumed] = @NULLText THEN NULL
            ELSE ISNULL([Direct or Assumed].ID, en.[uda_84_1562]) END
            
                ,[uda_84_1549] = CASE WHEN stgl.[New Business Max Limit per Risk or Programme] = @NULLNumber THEN NULL
                                               WHEN stgl.[New Business Max Limit per Risk or Programme] IS NULL THEN en.[uda_84_1549]
                                               ELSE stgl.[New Business Max Limit per Risk or Programme]
                                          END ,[uda_84_1550] = CASE WHEN stgl.[Renewal Business Max Limit per Risk or Programme] = @NULLNumber THEN NULL
                                               WHEN stgl.[Renewal Business Max Limit per Risk or Programme] IS NULL THEN en.[uda_84_1550]
                                               ELSE stgl.[Renewal Business Max Limit per Risk or Programme]
                                          END ,[uda_84_1551] = CASE WHEN stgl.[Maximum Premium per Risk or Programme] = @NULLNumber THEN NULL
                                               WHEN stgl.[Maximum Premium per Risk or Programme] IS NULL THEN en.[uda_84_1551]
                                               ELSE stgl.[Maximum Premium per Risk or Programme]
                                          END ,[uda_84_1552] = CASE WHEN stgl.[Maximum Brokerage Per Cent] = @NULLNumber THEN NULL
                                               WHEN stgl.[Maximum Brokerage Per Cent] IS NULL THEN en.[uda_84_1552]
                                               ELSE stgl.[Maximum Brokerage Per Cent]
                                          END ,[uda_84_1558] = CASE WHEN stgl.[Max Policy Period Months inc Odd Time] = @NULLNumber THEN NULL
                                               WHEN stgl.[Max Policy Period Months inc Odd Time] IS NULL THEN en.[uda_84_1558]
                                               ELSE stgl.[Max Policy Period Months inc Odd Time]
                                          END ,[uda_84_1559] = CASE WHEN stgl.[Permitted Deviation From Approved Pricing tools PC] = @NULLNumber THEN NULL
                                               WHEN stgl.[Permitted Deviation From Approved Pricing tools PC] IS NULL THEN en.[uda_84_1559]
                                               ELSE stgl.[Permitted Deviation From Approved Pricing tools PC]
                                          END ,[uda_84_1560] = CASE WHEN stgl.[Max No Of Days In Advance Of Incept Date To Bind] = @NULLNumber THEN NULL
                                               WHEN stgl.[Max No Of Days In Advance Of Incept Date To Bind] IS NULL THEN en.[uda_84_1560]
                                               ELSE stgl.[Max No Of Days In Advance Of Incept Date To Bind]
                                          END ,[uda_84_1561] = CASE WHEN stgl.[Max Number of Days Post Inception To Quote] = @NULLNumber THEN NULL
                                               WHEN stgl.[Max Number of Days Post Inception To Quote] IS NULL THEN en.[uda_84_1561]
                                               ELSE stgl.[Max Number of Days Post Inception To Quote]
                                          END ,[uda_84_1815] = CASE WHEN stgl.[Comments] = @NULLText THEN NULL
                                               WHEN stgl.[Comments] IS NULL THEN en.[uda_84_1815]
                                               ELSE stgl.[Comments]
                                          END 
            FROM mdm.[tbl_2_84_EN] en
            INNER JOIN [stg].[Underwriter_Authority_Leaf] stgl
            ON      en.Code = stgl.Code
                AND en.Status_ID = 1 -- Active
                AND en.Version_ID = @Version_ID
            
LEFT JOIN mdm.tbl_2_65_EN [Underwriter]
ON      stgl.[Underwriter] = [Underwriter].Code
    AND [Underwriter].Version_ID = @Version_ID
    AND [Underwriter].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_30_EN [Year Of Account]
ON      stgl.[Year Of Account] = [Year Of Account].Code
    AND [Year Of Account].Version_ID = @Version_ID
    AND [Year Of Account].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_48_EN [Department]
ON      stgl.[Department] = [Department].Code
    AND [Department].Version_ID = @Version_ID
    AND [Department].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_49_EN [Line of Business]
ON      stgl.[Line of Business] = [Line of Business].Code
    AND [Line of Business].Version_ID = @Version_ID
    AND [Line of Business].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Is Primary]
ON      stgl.[Is Primary] = [Is Primary].Code
    AND [Is Primary].Version_ID = @Version_ID
    AND [Is Primary].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_12_EN [Policy Limit Currency]
ON      stgl.[Policy Limit Currency] = [Policy Limit Currency].Code
    AND [Policy Limit Currency].Version_ID = @Version_ID
    AND [Policy Limit Currency].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Write Direct Business]
ON      stgl.[Can Write Direct Business] = [Can Write Direct Business].Code
    AND [Can Write Direct Business].Version_ID = @Version_ID
    AND [Can Write Direct Business].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Accept FAC RI]
ON      stgl.[Can Accept FAC RI] = [Can Accept FAC RI].Code
    AND [Can Accept FAC RI].Version_ID = @Version_ID
    AND [Can Accept FAC RI].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Accept Treaty Business]
ON      stgl.[Can Accept Treaty Business] = [Can Accept Treaty Business].Code
    AND [Can Accept Treaty Business].Version_ID = @Version_ID
    AND [Can Accept Treaty Business].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Purchase FAC RI]
ON      stgl.[Can Purchase FAC RI] = [Can Purchase FAC RI].Code
    AND [Can Purchase FAC RI].Version_ID = @Version_ID
    AND [Can Purchase FAC RI].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Purchase Treaty RI]
ON      stgl.[Can Purchase Treaty RI] = [Can Purchase Treaty RI].Code
    AND [Can Purchase Treaty RI].Version_ID = @Version_ID
    AND [Can Purchase Treaty RI].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May accept consortia, full and rated binders]
ON      stgl.[May accept consortia, full and rated binders] = [May accept consortia, full and rated binders].Code
    AND [May accept consortia, full and rated binders].Version_ID = @Version_ID
    AND [May accept consortia, full and rated binders].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May accept prior-submit binders and lineslips]
ON      stgl.[May accept prior-submit binders and lineslips] = [May accept prior-submit binders and lineslips].Code
    AND [May accept prior-submit binders and lineslips].Version_ID = @Version_ID
    AND [May accept prior-submit binders and lineslips].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May accept profit commissions, profit sharing or similar clauses]
ON      stgl.[May accept profit commissions, profit sharing or similar clauses] = [May accept profit commissions, profit sharing or similar clauses].Code
    AND [May accept profit commissions, profit sharing or similar clauses].Version_ID = @Version_ID
    AND [May accept profit commissions, profit sharing or similar clauses].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May write global programmes]
ON      stgl.[May write global programmes] = [May write global programmes].Code
    AND [May write global programmes].Version_ID = @Version_ID
    AND [May write global programmes].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_83_EN [Direct or Assumed]
ON      stgl.[Direct or Assumed] = [Direct or Assumed].Code
    AND [Direct or Assumed].Version_ID = @Version_ID
    AND [Direct or Assumed].Status_ID = 1 -- Active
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
                ,[uda_84_1543] = CASE WHEN stgl.[Underwriter] = @NULLText THEN NULL
            ELSE ISNULL([Underwriter].ID, en.[uda_84_1543]) END
            ,[uda_84_1544] = CASE WHEN stgl.[Year Of Account] = @NULLText THEN NULL
            ELSE ISNULL([Year Of Account].ID, en.[uda_84_1544]) END
            ,[uda_84_1545] = CASE WHEN stgl.[Department] = @NULLText THEN NULL
            ELSE ISNULL([Department].ID, en.[uda_84_1545]) END
            ,[uda_84_1546] = CASE WHEN stgl.[Line of Business] = @NULLText THEN NULL
            ELSE ISNULL([Line of Business].ID, en.[uda_84_1546]) END
            ,[uda_84_1547] = CASE WHEN stgl.[Is Primary] = @NULLText THEN NULL
            ELSE ISNULL([Is Primary].ID, en.[uda_84_1547]) END
            ,[uda_84_1548] = CASE WHEN stgl.[Policy Limit Currency] = @NULLText THEN NULL
            ELSE ISNULL([Policy Limit Currency].ID, en.[uda_84_1548]) END
            ,[uda_84_1553] = CASE WHEN stgl.[Can Write Direct Business] = @NULLText THEN NULL
            ELSE ISNULL([Can Write Direct Business].ID, en.[uda_84_1553]) END
            ,[uda_84_1554] = CASE WHEN stgl.[Can Accept FAC RI] = @NULLText THEN NULL
            ELSE ISNULL([Can Accept FAC RI].ID, en.[uda_84_1554]) END
            ,[uda_84_1555] = CASE WHEN stgl.[Can Accept Treaty Business] = @NULLText THEN NULL
            ELSE ISNULL([Can Accept Treaty Business].ID, en.[uda_84_1555]) END
            ,[uda_84_1556] = CASE WHEN stgl.[Can Purchase FAC RI] = @NULLText THEN NULL
            ELSE ISNULL([Can Purchase FAC RI].ID, en.[uda_84_1556]) END
            ,[uda_84_1557] = CASE WHEN stgl.[Can Purchase Treaty RI] = @NULLText THEN NULL
            ELSE ISNULL([Can Purchase Treaty RI].ID, en.[uda_84_1557]) END
            ,[uda_84_2235] = CASE WHEN stgl.[May accept consortia, full and rated binders] = @NULLText THEN NULL
            ELSE ISNULL([May accept consortia, full and rated binders].ID, en.[uda_84_2235]) END
            ,[uda_84_2236] = CASE WHEN stgl.[May accept prior-submit binders and lineslips] = @NULLText THEN NULL
            ELSE ISNULL([May accept prior-submit binders and lineslips].ID, en.[uda_84_2236]) END
            ,[uda_84_2237] = CASE WHEN stgl.[May accept profit commissions, profit sharing or similar clauses] = @NULLText THEN NULL
            ELSE ISNULL([May accept profit commissions, profit sharing or similar clauses].ID, en.[uda_84_2237]) END
            ,[uda_84_2477] = CASE WHEN stgl.[May write global programmes] = @NULLText THEN NULL
            ELSE ISNULL([May write global programmes].ID, en.[uda_84_2477]) END
            ,[uda_84_1562] = CASE WHEN stgl.[Direct or Assumed] = @NULLText THEN NULL
            ELSE ISNULL([Direct or Assumed].ID, en.[uda_84_1562]) END
            
                ,[uda_84_1549] = CASE WHEN stgl.[New Business Max Limit per Risk or Programme] = @NULLNumber THEN NULL
                                               WHEN stgl.[New Business Max Limit per Risk or Programme] IS NULL THEN en.[uda_84_1549]
                                               ELSE stgl.[New Business Max Limit per Risk or Programme]
                                          END ,[uda_84_1550] = CASE WHEN stgl.[Renewal Business Max Limit per Risk or Programme] = @NULLNumber THEN NULL
                                               WHEN stgl.[Renewal Business Max Limit per Risk or Programme] IS NULL THEN en.[uda_84_1550]
                                               ELSE stgl.[Renewal Business Max Limit per Risk or Programme]
                                          END ,[uda_84_1551] = CASE WHEN stgl.[Maximum Premium per Risk or Programme] = @NULLNumber THEN NULL
                                               WHEN stgl.[Maximum Premium per Risk or Programme] IS NULL THEN en.[uda_84_1551]
                                               ELSE stgl.[Maximum Premium per Risk or Programme]
                                          END ,[uda_84_1552] = CASE WHEN stgl.[Maximum Brokerage Per Cent] = @NULLNumber THEN NULL
                                               WHEN stgl.[Maximum Brokerage Per Cent] IS NULL THEN en.[uda_84_1552]
                                               ELSE stgl.[Maximum Brokerage Per Cent]
                                          END ,[uda_84_1558] = CASE WHEN stgl.[Max Policy Period Months inc Odd Time] = @NULLNumber THEN NULL
                                               WHEN stgl.[Max Policy Period Months inc Odd Time] IS NULL THEN en.[uda_84_1558]
                                               ELSE stgl.[Max Policy Period Months inc Odd Time]
                                          END ,[uda_84_1559] = CASE WHEN stgl.[Permitted Deviation From Approved Pricing tools PC] = @NULLNumber THEN NULL
                                               WHEN stgl.[Permitted Deviation From Approved Pricing tools PC] IS NULL THEN en.[uda_84_1559]
                                               ELSE stgl.[Permitted Deviation From Approved Pricing tools PC]
                                          END ,[uda_84_1560] = CASE WHEN stgl.[Max No Of Days In Advance Of Incept Date To Bind] = @NULLNumber THEN NULL
                                               WHEN stgl.[Max No Of Days In Advance Of Incept Date To Bind] IS NULL THEN en.[uda_84_1560]
                                               ELSE stgl.[Max No Of Days In Advance Of Incept Date To Bind]
                                          END ,[uda_84_1561] = CASE WHEN stgl.[Max Number of Days Post Inception To Quote] = @NULLNumber THEN NULL
                                               WHEN stgl.[Max Number of Days Post Inception To Quote] IS NULL THEN en.[uda_84_1561]
                                               ELSE stgl.[Max Number of Days Post Inception To Quote]
                                          END ,[uda_84_1815] = CASE WHEN stgl.[Comments] = @NULLText THEN NULL
                                               WHEN stgl.[Comments] IS NULL THEN en.[uda_84_1815]
                                               ELSE stgl.[Comments]
                                          END 
                OUTPUT inserted.ID, inserted.MUID, deleted.Code, inserted.Code, deleted.Name, inserted.Name , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1543]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1544]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1545]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1546]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1547]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1548]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1549]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1550]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1551]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1552]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1553]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1554]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1555]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1556]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1557]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_2235]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_2236]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_2237]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1558]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_2477]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1559]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1560]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1561]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1562]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1815]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1543]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1544]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1545]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1546]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1547]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1548]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1549]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1550]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1551]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1552]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1553]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1554]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1555]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1556]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1557]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_2235]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_2236]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_2237]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1558]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_2477]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1559]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1560]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1561]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1562]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1815]) 
                INTO #TRANLOG
            FROM mdm.[tbl_2_84_EN] en
            INNER JOIN [stg].[Underwriter_Authority_Leaf] stgl
            ON      en.Code = stgl.Code
                AND en.Status_ID = 1 -- Active
                AND en.Version_ID = @Version_ID
            
LEFT JOIN mdm.tbl_2_65_EN [Underwriter]
ON      stgl.[Underwriter] = [Underwriter].Code
    AND [Underwriter].Version_ID = @Version_ID
    AND [Underwriter].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_30_EN [Year Of Account]
ON      stgl.[Year Of Account] = [Year Of Account].Code
    AND [Year Of Account].Version_ID = @Version_ID
    AND [Year Of Account].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_48_EN [Department]
ON      stgl.[Department] = [Department].Code
    AND [Department].Version_ID = @Version_ID
    AND [Department].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_49_EN [Line of Business]
ON      stgl.[Line of Business] = [Line of Business].Code
    AND [Line of Business].Version_ID = @Version_ID
    AND [Line of Business].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Is Primary]
ON      stgl.[Is Primary] = [Is Primary].Code
    AND [Is Primary].Version_ID = @Version_ID
    AND [Is Primary].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_12_EN [Policy Limit Currency]
ON      stgl.[Policy Limit Currency] = [Policy Limit Currency].Code
    AND [Policy Limit Currency].Version_ID = @Version_ID
    AND [Policy Limit Currency].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Write Direct Business]
ON      stgl.[Can Write Direct Business] = [Can Write Direct Business].Code
    AND [Can Write Direct Business].Version_ID = @Version_ID
    AND [Can Write Direct Business].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Accept FAC RI]
ON      stgl.[Can Accept FAC RI] = [Can Accept FAC RI].Code
    AND [Can Accept FAC RI].Version_ID = @Version_ID
    AND [Can Accept FAC RI].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Accept Treaty Business]
ON      stgl.[Can Accept Treaty Business] = [Can Accept Treaty Business].Code
    AND [Can Accept Treaty Business].Version_ID = @Version_ID
    AND [Can Accept Treaty Business].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Purchase FAC RI]
ON      stgl.[Can Purchase FAC RI] = [Can Purchase FAC RI].Code
    AND [Can Purchase FAC RI].Version_ID = @Version_ID
    AND [Can Purchase FAC RI].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Purchase Treaty RI]
ON      stgl.[Can Purchase Treaty RI] = [Can Purchase Treaty RI].Code
    AND [Can Purchase Treaty RI].Version_ID = @Version_ID
    AND [Can Purchase Treaty RI].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May accept consortia, full and rated binders]
ON      stgl.[May accept consortia, full and rated binders] = [May accept consortia, full and rated binders].Code
    AND [May accept consortia, full and rated binders].Version_ID = @Version_ID
    AND [May accept consortia, full and rated binders].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May accept prior-submit binders and lineslips]
ON      stgl.[May accept prior-submit binders and lineslips] = [May accept prior-submit binders and lineslips].Code
    AND [May accept prior-submit binders and lineslips].Version_ID = @Version_ID
    AND [May accept prior-submit binders and lineslips].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May accept profit commissions, profit sharing or similar clauses]
ON      stgl.[May accept profit commissions, profit sharing or similar clauses] = [May accept profit commissions, profit sharing or similar clauses].Code
    AND [May accept profit commissions, profit sharing or similar clauses].Version_ID = @Version_ID
    AND [May accept profit commissions, profit sharing or similar clauses].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May write global programmes]
ON      stgl.[May write global programmes] = [May write global programmes].Code
    AND [May write global programmes].Version_ID = @Version_ID
    AND [May write global programmes].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_83_EN [Direct or Assumed]
ON      stgl.[Direct or Assumed] = [Direct or Assumed].Code
    AND [Direct or Assumed].Version_ID = @Version_ID
    AND [Direct or Assumed].Status_ID = 1 -- Active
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
                ,[uda_84_1543] = CASE WHEN stgl.[Underwriter] = @NULLText THEN NULL
            ELSE [Underwriter].ID END
            ,[uda_84_1544] = CASE WHEN stgl.[Year Of Account] = @NULLText THEN NULL
            ELSE [Year Of Account].ID END
            ,[uda_84_1545] = CASE WHEN stgl.[Department] = @NULLText THEN NULL
            ELSE [Department].ID END
            ,[uda_84_1546] = CASE WHEN stgl.[Line of Business] = @NULLText THEN NULL
            ELSE [Line of Business].ID END
            ,[uda_84_1547] = CASE WHEN stgl.[Is Primary] = @NULLText THEN NULL
            ELSE [Is Primary].ID END
            ,[uda_84_1548] = CASE WHEN stgl.[Policy Limit Currency] = @NULLText THEN NULL
            ELSE [Policy Limit Currency].ID END
            ,[uda_84_1553] = CASE WHEN stgl.[Can Write Direct Business] = @NULLText THEN NULL
            ELSE [Can Write Direct Business].ID END
            ,[uda_84_1554] = CASE WHEN stgl.[Can Accept FAC RI] = @NULLText THEN NULL
            ELSE [Can Accept FAC RI].ID END
            ,[uda_84_1555] = CASE WHEN stgl.[Can Accept Treaty Business] = @NULLText THEN NULL
            ELSE [Can Accept Treaty Business].ID END
            ,[uda_84_1556] = CASE WHEN stgl.[Can Purchase FAC RI] = @NULLText THEN NULL
            ELSE [Can Purchase FAC RI].ID END
            ,[uda_84_1557] = CASE WHEN stgl.[Can Purchase Treaty RI] = @NULLText THEN NULL
            ELSE [Can Purchase Treaty RI].ID END
            ,[uda_84_2235] = CASE WHEN stgl.[May accept consortia, full and rated binders] = @NULLText THEN NULL
            ELSE [May accept consortia, full and rated binders].ID END
            ,[uda_84_2236] = CASE WHEN stgl.[May accept prior-submit binders and lineslips] = @NULLText THEN NULL
            ELSE [May accept prior-submit binders and lineslips].ID END
            ,[uda_84_2237] = CASE WHEN stgl.[May accept profit commissions, profit sharing or similar clauses] = @NULLText THEN NULL
            ELSE [May accept profit commissions, profit sharing or similar clauses].ID END
            ,[uda_84_2477] = CASE WHEN stgl.[May write global programmes] = @NULLText THEN NULL
            ELSE [May write global programmes].ID END
            ,[uda_84_1562] = CASE WHEN stgl.[Direct or Assumed] = @NULLText THEN NULL
            ELSE [Direct or Assumed].ID END
            
                ,[uda_84_1549] = NULLIF(stgl.[New Business Max Limit per Risk or Programme],@NULLNumber),[uda_84_1550] = NULLIF(stgl.[Renewal Business Max Limit per Risk or Programme],@NULLNumber),[uda_84_1551] = NULLIF(stgl.[Maximum Premium per Risk or Programme],@NULLNumber),[uda_84_1552] = NULLIF(stgl.[Maximum Brokerage Per Cent],@NULLNumber),[uda_84_1558] = NULLIF(stgl.[Max Policy Period Months inc Odd Time],@NULLNumber),[uda_84_1559] = NULLIF(stgl.[Permitted Deviation From Approved Pricing tools PC],@NULLNumber),[uda_84_1560] = NULLIF(stgl.[Max No Of Days In Advance Of Incept Date To Bind],@NULLNumber),[uda_84_1561] = NULLIF(stgl.[Max Number of Days Post Inception To Quote],@NULLNumber),[uda_84_1815] = NULLIF(stgl.[Comments],@NULLText)
            FROM mdm.[tbl_2_84_EN] en
            INNER JOIN [stg].[Underwriter_Authority_Leaf] stgl
            ON      en.Code = stgl.Code
                AND en.Status_ID = 1 -- Active
                AND en.Version_ID = @Version_ID
            
LEFT JOIN mdm.tbl_2_65_EN [Underwriter]
ON      stgl.[Underwriter] = [Underwriter].Code
    AND [Underwriter].Version_ID = @Version_ID
    AND [Underwriter].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_30_EN [Year Of Account]
ON      stgl.[Year Of Account] = [Year Of Account].Code
    AND [Year Of Account].Version_ID = @Version_ID
    AND [Year Of Account].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_48_EN [Department]
ON      stgl.[Department] = [Department].Code
    AND [Department].Version_ID = @Version_ID
    AND [Department].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_49_EN [Line of Business]
ON      stgl.[Line of Business] = [Line of Business].Code
    AND [Line of Business].Version_ID = @Version_ID
    AND [Line of Business].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Is Primary]
ON      stgl.[Is Primary] = [Is Primary].Code
    AND [Is Primary].Version_ID = @Version_ID
    AND [Is Primary].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_12_EN [Policy Limit Currency]
ON      stgl.[Policy Limit Currency] = [Policy Limit Currency].Code
    AND [Policy Limit Currency].Version_ID = @Version_ID
    AND [Policy Limit Currency].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Write Direct Business]
ON      stgl.[Can Write Direct Business] = [Can Write Direct Business].Code
    AND [Can Write Direct Business].Version_ID = @Version_ID
    AND [Can Write Direct Business].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Accept FAC RI]
ON      stgl.[Can Accept FAC RI] = [Can Accept FAC RI].Code
    AND [Can Accept FAC RI].Version_ID = @Version_ID
    AND [Can Accept FAC RI].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Accept Treaty Business]
ON      stgl.[Can Accept Treaty Business] = [Can Accept Treaty Business].Code
    AND [Can Accept Treaty Business].Version_ID = @Version_ID
    AND [Can Accept Treaty Business].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Purchase FAC RI]
ON      stgl.[Can Purchase FAC RI] = [Can Purchase FAC RI].Code
    AND [Can Purchase FAC RI].Version_ID = @Version_ID
    AND [Can Purchase FAC RI].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Purchase Treaty RI]
ON      stgl.[Can Purchase Treaty RI] = [Can Purchase Treaty RI].Code
    AND [Can Purchase Treaty RI].Version_ID = @Version_ID
    AND [Can Purchase Treaty RI].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May accept consortia, full and rated binders]
ON      stgl.[May accept consortia, full and rated binders] = [May accept consortia, full and rated binders].Code
    AND [May accept consortia, full and rated binders].Version_ID = @Version_ID
    AND [May accept consortia, full and rated binders].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May accept prior-submit binders and lineslips]
ON      stgl.[May accept prior-submit binders and lineslips] = [May accept prior-submit binders and lineslips].Code
    AND [May accept prior-submit binders and lineslips].Version_ID = @Version_ID
    AND [May accept prior-submit binders and lineslips].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May accept profit commissions, profit sharing or similar clauses]
ON      stgl.[May accept profit commissions, profit sharing or similar clauses] = [May accept profit commissions, profit sharing or similar clauses].Code
    AND [May accept profit commissions, profit sharing or similar clauses].Version_ID = @Version_ID
    AND [May accept profit commissions, profit sharing or similar clauses].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May write global programmes]
ON      stgl.[May write global programmes] = [May write global programmes].Code
    AND [May write global programmes].Version_ID = @Version_ID
    AND [May write global programmes].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_83_EN [Direct or Assumed]
ON      stgl.[Direct or Assumed] = [Direct or Assumed].Code
    AND [Direct or Assumed].Version_ID = @Version_ID
    AND [Direct or Assumed].Status_ID = 1 -- Active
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
                ,[uda_84_1543] = CASE WHEN stgl.[Underwriter] = @NULLText THEN NULL
            ELSE [Underwriter].ID END
            ,[uda_84_1544] = CASE WHEN stgl.[Year Of Account] = @NULLText THEN NULL
            ELSE [Year Of Account].ID END
            ,[uda_84_1545] = CASE WHEN stgl.[Department] = @NULLText THEN NULL
            ELSE [Department].ID END
            ,[uda_84_1546] = CASE WHEN stgl.[Line of Business] = @NULLText THEN NULL
            ELSE [Line of Business].ID END
            ,[uda_84_1547] = CASE WHEN stgl.[Is Primary] = @NULLText THEN NULL
            ELSE [Is Primary].ID END
            ,[uda_84_1548] = CASE WHEN stgl.[Policy Limit Currency] = @NULLText THEN NULL
            ELSE [Policy Limit Currency].ID END
            ,[uda_84_1553] = CASE WHEN stgl.[Can Write Direct Business] = @NULLText THEN NULL
            ELSE [Can Write Direct Business].ID END
            ,[uda_84_1554] = CASE WHEN stgl.[Can Accept FAC RI] = @NULLText THEN NULL
            ELSE [Can Accept FAC RI].ID END
            ,[uda_84_1555] = CASE WHEN stgl.[Can Accept Treaty Business] = @NULLText THEN NULL
            ELSE [Can Accept Treaty Business].ID END
            ,[uda_84_1556] = CASE WHEN stgl.[Can Purchase FAC RI] = @NULLText THEN NULL
            ELSE [Can Purchase FAC RI].ID END
            ,[uda_84_1557] = CASE WHEN stgl.[Can Purchase Treaty RI] = @NULLText THEN NULL
            ELSE [Can Purchase Treaty RI].ID END
            ,[uda_84_2235] = CASE WHEN stgl.[May accept consortia, full and rated binders] = @NULLText THEN NULL
            ELSE [May accept consortia, full and rated binders].ID END
            ,[uda_84_2236] = CASE WHEN stgl.[May accept prior-submit binders and lineslips] = @NULLText THEN NULL
            ELSE [May accept prior-submit binders and lineslips].ID END
            ,[uda_84_2237] = CASE WHEN stgl.[May accept profit commissions, profit sharing or similar clauses] = @NULLText THEN NULL
            ELSE [May accept profit commissions, profit sharing or similar clauses].ID END
            ,[uda_84_2477] = CASE WHEN stgl.[May write global programmes] = @NULLText THEN NULL
            ELSE [May write global programmes].ID END
            ,[uda_84_1562] = CASE WHEN stgl.[Direct or Assumed] = @NULLText THEN NULL
            ELSE [Direct or Assumed].ID END
            
                ,[uda_84_1549] = NULLIF(stgl.[New Business Max Limit per Risk or Programme],@NULLNumber),[uda_84_1550] = NULLIF(stgl.[Renewal Business Max Limit per Risk or Programme],@NULLNumber),[uda_84_1551] = NULLIF(stgl.[Maximum Premium per Risk or Programme],@NULLNumber),[uda_84_1552] = NULLIF(stgl.[Maximum Brokerage Per Cent],@NULLNumber),[uda_84_1558] = NULLIF(stgl.[Max Policy Period Months inc Odd Time],@NULLNumber),[uda_84_1559] = NULLIF(stgl.[Permitted Deviation From Approved Pricing tools PC],@NULLNumber),[uda_84_1560] = NULLIF(stgl.[Max No Of Days In Advance Of Incept Date To Bind],@NULLNumber),[uda_84_1561] = NULLIF(stgl.[Max Number of Days Post Inception To Quote],@NULLNumber),[uda_84_1815] = NULLIF(stgl.[Comments],@NULLText)
                OUTPUT inserted.ID, inserted.MUID, deleted.Code, inserted.Code, deleted.Name, inserted.Name , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1543]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1544]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1545]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1546]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1547]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1548]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1549]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1550]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1551]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1552]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1553]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1554]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1555]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1556]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1557]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_2235]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_2236]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_2237]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1558]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_2477]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1559]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1560]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1561]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1562]) , CONVERT(NVARCHAR(MAX), deleted.[uda_84_1815]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1543]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1544]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1545]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1546]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1547]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1548]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1549]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1550]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1551]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1552]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1553]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1554]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1555]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1556]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1557]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_2235]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_2236]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_2237]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1558]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_2477]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1559]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1560]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1561]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1562]) , CONVERT(NVARCHAR(MAX), inserted.[uda_84_1815]) 
                INTO #TRANLOG
            FROM mdm.[tbl_2_84_EN] en
            INNER JOIN [stg].[Underwriter_Authority_Leaf] stgl
            ON      en.Code = stgl.Code
                AND en.Status_ID = 1 -- Active
                AND en.Version_ID = @Version_ID
            
LEFT JOIN mdm.tbl_2_65_EN [Underwriter]
ON      stgl.[Underwriter] = [Underwriter].Code
    AND [Underwriter].Version_ID = @Version_ID
    AND [Underwriter].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_30_EN [Year Of Account]
ON      stgl.[Year Of Account] = [Year Of Account].Code
    AND [Year Of Account].Version_ID = @Version_ID
    AND [Year Of Account].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_48_EN [Department]
ON      stgl.[Department] = [Department].Code
    AND [Department].Version_ID = @Version_ID
    AND [Department].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_49_EN [Line of Business]
ON      stgl.[Line of Business] = [Line of Business].Code
    AND [Line of Business].Version_ID = @Version_ID
    AND [Line of Business].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Is Primary]
ON      stgl.[Is Primary] = [Is Primary].Code
    AND [Is Primary].Version_ID = @Version_ID
    AND [Is Primary].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_12_EN [Policy Limit Currency]
ON      stgl.[Policy Limit Currency] = [Policy Limit Currency].Code
    AND [Policy Limit Currency].Version_ID = @Version_ID
    AND [Policy Limit Currency].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Write Direct Business]
ON      stgl.[Can Write Direct Business] = [Can Write Direct Business].Code
    AND [Can Write Direct Business].Version_ID = @Version_ID
    AND [Can Write Direct Business].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Accept FAC RI]
ON      stgl.[Can Accept FAC RI] = [Can Accept FAC RI].Code
    AND [Can Accept FAC RI].Version_ID = @Version_ID
    AND [Can Accept FAC RI].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Accept Treaty Business]
ON      stgl.[Can Accept Treaty Business] = [Can Accept Treaty Business].Code
    AND [Can Accept Treaty Business].Version_ID = @Version_ID
    AND [Can Accept Treaty Business].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Purchase FAC RI]
ON      stgl.[Can Purchase FAC RI] = [Can Purchase FAC RI].Code
    AND [Can Purchase FAC RI].Version_ID = @Version_ID
    AND [Can Purchase FAC RI].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [Can Purchase Treaty RI]
ON      stgl.[Can Purchase Treaty RI] = [Can Purchase Treaty RI].Code
    AND [Can Purchase Treaty RI].Version_ID = @Version_ID
    AND [Can Purchase Treaty RI].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May accept consortia, full and rated binders]
ON      stgl.[May accept consortia, full and rated binders] = [May accept consortia, full and rated binders].Code
    AND [May accept consortia, full and rated binders].Version_ID = @Version_ID
    AND [May accept consortia, full and rated binders].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May accept prior-submit binders and lineslips]
ON      stgl.[May accept prior-submit binders and lineslips] = [May accept prior-submit binders and lineslips].Code
    AND [May accept prior-submit binders and lineslips].Version_ID = @Version_ID
    AND [May accept prior-submit binders and lineslips].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May accept profit commissions, profit sharing or similar clauses]
ON      stgl.[May accept profit commissions, profit sharing or similar clauses] = [May accept profit commissions, profit sharing or similar clauses].Code
    AND [May accept profit commissions, profit sharing or similar clauses].Version_ID = @Version_ID
    AND [May accept profit commissions, profit sharing or similar clauses].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_59_EN [May write global programmes]
ON      stgl.[May write global programmes] = [May write global programmes].Code
    AND [May write global programmes].Version_ID = @Version_ID
    AND [May write global programmes].Status_ID = 1 -- Active
LEFT JOIN mdm.tbl_2_83_EN [Direct or Assumed]
ON      stgl.[Direct or Assumed] = [Direct or Assumed].Code
    AND [Direct or Assumed].Version_ID = @Version_ID
    AND [Direct or Assumed].Status_ID = 1 -- Active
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


IF @LogFlag = 1
BEGIN
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Update Attribute Transaction table (@LogFlag = 1).')
    DECLARE @TempTable TABLE(
        ID              INT,
        TableColumn     NVARCHAR(128) COLLATE DATABASE_DEFAULT NOT NULL,
        DomainEntity_ID INT NULL,
        SortOrder       INT,
        DomainTable     SYSNAME NULL);

    DECLARE     @CurrentID              INT,
                @CurrentTableColumn     NVARCHAR(128),
                @CurrentDomainEntity_ID INT,
                @CurrentSortOrder       INT,
                @CurrentDomainTable     SYSNAME,
                @TranSQL                NVARCHAR(MAX) = N'';

    INSERT INTO @TempTable
    SELECT
        A.ID,
        A.TableColumn,
        A.DomainEntity_ID,
        A.SortOrder,
        E.EntityTable AS DomainTable
    FROM
    mdm.tblAttribute A
    LEFT OUTER JOIN mdm.tblEntity E
    ON A.DomainEntity_ID = E.ID
    WHERE A.Entity_ID = @Entity_ID AND A.MemberType_ID = @LeafMemberTypeID
    AND (A.IsSystem = 0 OR A.IsCode = 1 OR A.IsName = 1) -- Exclude system attributes other than Code and Name.
    ORDER BY
        SortOrder ASC;

    -- For each attribute, set the attribute update information to the Transaction table.
    WHILE EXISTS(SELECT 1 FROM @TempTable) BEGIN
        SELECT TOP 1
            @CurrentID = ID,
            @CurrentTableColumn = TableColumn,
            @CurrentDomainEntity_ID = DomainEntity_ID,
            @CurrentSortOrder = SortOrder,
            @CurrentDomainTable = DomainTable
        FROM @TempTable
        ORDER BY SortOrder;
        -- Get Old and New values from #TRANLOG table and insert into the transaction table.

        IF @CurrentDomainEntity_ID IS NULL -- Handle non DBA
        BEGIN

            SET @TranSQL = N'
    INSERT INTO [mdm].[tbl_2_TR]
    (
        Version_ID,
        TransactionType_ID,
        OriginalTransaction_ID,
        Hierarchy_ID,
        Entity_ID,
        Attribute_ID,
        Member_ID,
        Member_MUID,
        MemberType_ID,
        MemberCode,
        OldValue,
        OldCode,
        NewValue,
        NewCode,
        Batch_ID,
        EnterDTM,
        EnterUserID,
        LastChgDTM,
        LastChgUserID
    )
    SELECT
        @Version_ID, --Version_ID
        3, --TransactionType_ID (Member attribute set)
        0, --OriginalTransaction_ID
        NULL, --Hierarchy_ID
        @Entity_ID, --Entity_ID
        @Attribute_ID, -- Attribute_ID
        MemberID, --Member_ID
        MemberMUID, --Member_MUID
        1, -- Leaf Member Type ID
        CASE WHEN ISNULL(Code, N'''') = N'''' THEN New_Code ELSE Code END,
        ' + @CurrentTableColumn + N',
        ' + @CurrentTableColumn + N',
        New_' + @CurrentTableColumn + N',
        New_' + @CurrentTableColumn + N',
        @Batch_ID,
        GETUTCDATE(),
        @User_ID,
        GETUTCDATE(),
        @User_ID
    FROM #TRANLOG
    WHERE ISNULL(NULLIF(' + @CurrentTableColumn + N', New_' + @CurrentTableColumn + N'), NULLIF(New_' + @CurrentTableColumn + N', ' + @CurrentTableColumn + N')) IS NOT NULL
        ';

            EXEC sp_executesql @TranSQL, N'@Version_ID INT, @Attribute_ID INT, @Entity_ID INT, @Batch_ID INT, @User_ID INT ', @Version_ID, @CurrentID, @Entity_ID, @Batch_ID, @User_ID;
        END
        ELSE
        BEGIN
            -- Handle DBA
            -- Get the old code value and the new code value by table join.
            SET @TranSQL = N'
    INSERT INTO [mdm].[tbl_2_TR]
    (
        Version_ID,
        TransactionType_ID,
        OriginalTransaction_ID,
        Hierarchy_ID,
        Entity_ID,
        Attribute_ID,
        Member_ID,
        Member_MUID,
        MemberType_ID,
        MemberCode,
        OldValue,
        OldCode,
        NewValue,
        NewCode,
        Batch_ID,
        EnterDTM,
        EnterUserID,
        LastChgDTM,
        LastChgUserID
    )
    SELECT
        @Version_ID, --Version_ID
        3, --TransactionType_ID (Member attribute set)
        0, --OriginalTransaction_ID
        NULL, --Hierarchy_ID
        @Entity_ID, --Entity_ID
        @Attribute_ID, -- Attribute_ID
        T.MemberID, --Member_ID
        T.MemberMUID, --Member_MUID
        1, -- Leaf Member Type ID
        CASE WHEN ISNULL(T.Code, N'''') = N'''' THEN T.New_Code ELSE T.Code END,
        T.' + @CurrentTableColumn + N',
        DO.Code,
        New_' + @CurrentTableColumn + N',
        DN.Code,
        @Batch_ID,
        GETUTCDATE(),
        @User_ID,
        GETUTCDATE(),
        @User_ID
    FROM #TRANLOG T
    LEFT OUTER JOIN mdm.' + QUOTENAME(@CurrentDomainTable) + N' DN
    ON T.New_' + @CurrentTableColumn + N' = DN.ID
    LEFT OUTER JOIN mdm.' + QUOTENAME(@CurrentDomainTable) + N' DO
    ON T.' + @CurrentTableColumn + N' = DO.ID
    WHERE ISNULL(NULLIF(T.' + @CurrentTableColumn + N', T.New_' + @CurrentTableColumn + N'), NULLIF(T.New_' + @CurrentTableColumn + N', T.' + @CurrentTableColumn + N')) IS NOT NULL
        ';

            EXEC sp_executesql @TranSQL, N'@Version_ID INT, @Attribute_ID INT, @Entity_ID INT, @Batch_ID INT, @User_ID INT ', @Version_ID, @CurrentID, @Entity_ID, @Batch_ID, @User_ID;

        END; --IF

        DELETE FROM @TempTable WHERE ID = @CurrentID;

    END; --WHILE

    TRUNCATE TABLE #TRANLOG;

END; --IF
IF EXISTS(SELECT 1 FROM @UsedImportTypes WHERE ImportType IN (0/*MergeOptimistic*/, 2/*MergeOverwrite*/))
BEGIN
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Updating is done. Update the status.')
    -- Updating is done. Update the status.
    UPDATE sc
    SET ImportStatus_ID = 1 -- OK
    FROM [stg].[Underwriter_Authority_Leaf] sc
    WHERE sc.ImportStatus_ID = 3-- Processing 
        AND sc.Batch_ID = @Batch_ID;
END -- IF Merge

-- Update Tracking group
IF EXISTS (SELECT 1 FROM @TrackingAttributeInfo WHERE TrackingType & 1 <> 0) BEGIN
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Update Tracking group.')
    UPDATE en
    SET en.ChangeTrackingMask = ISNULL(en.ChangeTrackingMask, 0) | trackingMask.ChangeTrackingMask
    FROM mdm.[tbl_2_84_EN] en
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
        INNER JOIN mdm.[tbl_2_84_EN] en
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
            FROM [stg].[Underwriter_Authority_Leaf] stgl
            INNER JOIN @CircularReferenceCodeList cref
            ON stgl.Code = cref.MemberCode
            WHERE stgl.ImportType IN (0/*MergeOptimistic*/, 1/*Insert*/, 2/*MergeOverwrite*/)
                AND stgl.Batch_ID = @Batch_ID;

            -- If there is any circular reference the entire batch process fails.
            -- Since the records without an error status in the batch process rolled back as well,
            -- Set their status as not processed.

            UPDATE [stg].[Underwriter_Authority_Leaf]
            SET ImportStatus_ID = 0 -- Default
            WHERE Batch_ID = @Batch_ID AND ImportStatus_ID <> 2 -- Error

            --Get the number of errors for the batch ID
            SELECT @ErrorCount = COUNT(ID) FROM [stg].[Underwriter_Authority_Leaf]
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
            FROM [stg].[Underwriter_Authority_Leaf] stg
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
        FROM mdm.[tbl_2_84_EN] en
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
        OUTPUT
            CASE DELETED.Status_ID WHEN 1/*Active*/ THEN DELETED.ID END, -- leave ID null for members that are already soft-deleted. They will not be logged.
            DELETED.MUID,
            DELETED.Code
        INTO #TRANLOG
        (
            MemberID,
            MemberMUID,
            Code
        )
        FROM mdm.[tbl_2_84_EN] en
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
        FROM mdm.[tbl_2_84_EN] en
        INNER JOIN #MembersToRemove mtr
        ON      en.Version_ID = @Version_ID
            AND en.ID = mtr.Member_ID
            AND mtr.IsPurge = 1;
    END
    ELSE
    BEGIN
        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Hard delete the member from Entity table (@LogFlag = 1).')
        DELETE en
        OUTPUT
            CASE DELETED.Status_ID WHEN 1/*Active*/ THEN DELETED.ID END, -- leave ID null for members that are already soft-deleted. They will not be logged.
            DELETED.MUID,
            DELETED.Code
        INTO #TRANLOG
        (
            MemberID,
            MemberMUID,
            Code
        )
        FROM mdm.[tbl_2_84_EN] en
        INNER JOIN #MembersToRemove mtr
        ON      en.Version_ID = @Version_ID
            AND en.ID = mtr.Member_ID
            AND mtr.IsPurge = 1;

        IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Log delete and purge of members (Attribute log type).')
        --Log delete and purge of members.
        --Because there is no transaction status for hard delete, record hard delete as deactivation.
        INSERT INTO [mdm].[tbl_2_TR]
        (
            Version_ID,
            TransactionType_ID,
            OriginalTransaction_ID,
            Hierarchy_ID,
            Entity_ID,
            Member_ID,
            Member_MUID,
            MemberType_ID,
            MemberCode,
            OldValue,
            OldCode,
            NewValue,
            NewCode,
            Batch_ID,
            EnterDTM,
            EnterUserID,
            LastChgDTM,
            LastChgUserID
        )
        SELECT
            @Version_ID, --Version_ID
            @MemberStatusSetTransaction, --TransactionType_ID
            0, --OriginalTransaction_ID
            NULL, --Hierarchy_ID
            @Entity_ID, --Entity_ID
            MemberID, --Member_ID
            MemberMUID, --Member_MUID
            @LeafMemberTypeID, --MemberType_ID
            Code,
            N'1', --OldValue
            N'Active', --OldCode
            N'2', --NewValue
            N'De-Activated', --NewCode
            @Batch_ID,
            GETUTCDATE(),
            @User_ID,
            GETUTCDATE(),
            @User_ID
        FROM #TRANLOG
        WHERE MemberID IS NOT NULL -- exclude members that were already soft-deleted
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
    UPDATE [stg].[Underwriter_Authority_Leaf]
    SET ImportStatus_ID = 1 -- OK
    WHERE ImportType IN (3/*Delete*/, 4/*Purge*/, 5/*DeleteSetNullToRef*/, 6/*PurgeSetNullToRef*/)
        AND ErrorCode = 0
        AND Batch_ID = @Batch_ID;
END -- IF Delete/Purge


IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' Get the number of errors for the batch ID')
--Get the number of errors for the batch ID
SELECT @ErrorCount = COUNT(ID) FROM [stg].[Underwriter_Authority_Leaf]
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

IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' [stg].[udp_Underwriter_Authority_Leaf]  end')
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
    IF @Debug = 1 PRINT CONCAT(SYSDATETIME(), ' [stg].[udp_Underwriter_Authority_Leaf]  end')
    RETURN @OtherRuntimeError;
END CATCH
SET NOCOUNT OFF;
END;