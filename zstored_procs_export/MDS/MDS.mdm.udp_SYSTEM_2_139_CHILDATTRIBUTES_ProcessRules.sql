-- Database: MDS
-- Schema: mdm
-- Procedure: udp_SYSTEM_2_139_CHILDATTRIBUTES_ProcessRules

/*
  ==============================================================================
  Copyright (c) Microsoft Corporation. All Rights Reserved.
  ==============================================================================
  */
  CREATE PROCEDURE mdm.[udp_SYSTEM_2_139_CHILDATTRIBUTES_ProcessRules]
    (
    
	@User_ID INT, 
	@Version_ID INT, 
	@Entity_ID INT, 
	@MemberIdList mdm.IdList READONLY, 
	@MemberType_ID INT, 
	@ProcessOptions INT
    )
    WITH EXECUTE AS CALLER
    AS BEGIN
      SET NOCOUNT ON;
       SET @User_ID = (SELECT TOP 1 User_ID FROM mdm.viw_SYSTEM_SECURITY_USER_FUNCTION WHERE Function_ID = 6/* Super User*/ ORDER BY User_ID); -- get the first super user ID, since validation should always run as a model admin
       /*------------------------------------------------------------------------------
        [auto-generated]
              This code was generated.
    
              Changes to this file may cause incorrect behavior and will be lost if
              the code is regenerated.
    
       [auto-generated]
       ------------------------------------------------------------------------------*/

      /*************************************************************
       * This procedure is the main business rule processor for an
       * entity/member type.  It makes attribute assignments, such as
       * defaulting and changing values.  It also validates attribute
       * values according to the validation rules in place.
       *************************************************************/
    
      /*************************************************************
       * Simple test harness
       *************************************************************/
      /*
      DECLARE @ProcessOptionDefault                            INT = 1;
      DECLARE @ProcessOptionChangeValue                        INT = 2;
      DECLARE @ProcessOptionAssignments                        INT = @ProcessOptionDefault | @ProcessOptionChangeValue;
      DECLARE @ProcessOptionValidation                         INT = 4;
      DECLARE @ProcessOptionExternalAction                     INT = 16;
      DECLARE @ProcessOptionLogging                            INT = 128;    
      DECLARE @ProcessOptionReturnChangedIds                   INT = 256;
      DECLARE @ValidationOptions                               INT = @ProcessOptionAssignments | @ProcessOptionValidation | @ProcessOptionLogging | @ProcessOptionReturnChangedIds;
      DECLARE
         @User_ID INT = 1,
         @Version_ID INT = ?,
         @Entity_ID INT = ?,
         @MemberType_ID TINYINT = 1,
         @MemberIdList mdm.IdList;
    
      INSERT INTO @MemberIdList
          SELECT ID FROM mdm.[viw_SYSTEM_2_139_CHILDATTRIBUTES]      WHERE Version_ID = @Version_ID; --Add other filtering as needed
    
      --Uncomment the following line to truncate database log
      --ALTER DATABASE {db} SET RECOVERY SIMPLE; DBCC SHRINKFILE ({db log}, 1); ALTER DATABASE {db} SET RECOVERY FULL;
    
      --The following line validates multiple members
      EXEC mdm.udp_SYSTEM_2_139_CHILDATTRIBUTES_ProcessRules @User_ID, @Version_ID, @Entity_ID, @MemberIdList, 1, @ValidationOptions;
      */
    
      /*************************************************************
       * Initialization and transaction management
       *************************************************************/
      BEGIN TRANSACTION;
      BEGIN TRY
    
      /*************************************************************
       * Create temporary tables
       *************************************************************/
      -- A local cache with the results of evaluating each business rule.  For performance reasons the conditions
      -- are evaluated only once and the results are referenced in various places in this sproc.
       CREATE TABLE #BRConditionEvaluation
       (
         [MemberID]                     INT NOT NULL
        ,[BusinessRuleID]               INT NOT NULL
        ,[IsConditionTrue]              BIT      -- 0 = False, 1 = True
        PRIMARY KEY CLUSTERED (MemberID, BusinessRuleID)
        );
        CREATE UNIQUE NONCLUSTERED INDEX #ix_BRConditionEvaluation ON #BRConditionEvaluation(BusinessRuleID, MemberID);
    
      -- A local cache with member attribute values.
      -- For performance and contention reasons the values are retrieved once and cached.
      -- The columns created will be based on the entity and attribute member type and the attributes being .
      -- referenced in the rules.
      CREATE TABLE #BRMemberData
      (
        RevisionID BIGINT NOT NULL
        ,[MemberID] INT NOT NULL PRIMARY KEY CLUSTERED
        ,[MemberMUID] UNIQUEIDENTIFIER NOT NULL
        ,[OriginalCode] nvarchar (250) Collate database_default  NULL --Needed later for processing of staging.
        ,[ChangeTrackingMask] INT NOT NULL
          ,[Code] nvarchar (250) Collate database_default  NULL
        ,[Assured Legal Name] nvarchar (255) Collate database_default  NULL
        ,[Assured Client] nvarchar (250) Collate database_default  NULL
        ,[Domestic Parent] nvarchar (250) Collate database_default  NULL
        ,[Global Parent] nvarchar (250) Collate database_default  NULL
        ,[Status] nvarchar (250) Collate database_default  NULL
        ,[Start Date] datetime2 NULL
    );
    
      /*************************************************************
       * Declare, check and initialize input parameters and variables
       *************************************************************/
      /*
      Business Rule Processing Options are stored in the bits of the @ProcessOptions parameter.  Any combination can be present.
      Bits              876543210
      ===================================
      Default          = 000000001 =  1
      ChangeValue      = 000000010 =  2
      Assignment       = 000000011 =  3
      Validation       = 000000100 =  4
      UI               = 000001000 =  8
      ExternalAction   = 000010000 =  16
      Logging          = 010000000 =  128
      ReturnChangedIds = 100000000 =  256
      */
    
      DECLARE @ProcessOptionDefault                            INT = 1;
      DECLARE @ProcessOptionChangeValue                        INT = 2;
      DECLARE @ProcessOptionAssignments                        INT = @ProcessOptionDefault | @ProcessOptionChangeValue;
      DECLARE @ProcessOptionValidation                         INT = 4;
      DECLARE @ProcessOptionUI                                 INT = 8;
      DECLARE @ProcessOptionExternalAction                     INT = 16;
      DECLARE @ProcessOptionLogging                            INT = 128;
      DECLARE @ProcessOptionReturnChangedIds                   INT = 256;
      DECLARE @doAssignments                                   BIT = 0;
      DECLARE @doValidation                                    BIT = 0;
      DECLARE @doValidationLogging                             BIT = 0;
      DECLARE @doExternalAction                                BIT = 0;
      DECLARE @doReturnChangedIds                              BIT = 0;
      DECLARE @stagingMergeOverwrite                           INT = 0;
      DECLARE @ValidationStatus_NewAwaitingValidation          INT = 0;
      DECLARE @ValidationStatus_AwaitingRevalidation           INT = 4;
      DECLARE @ValidationStatus_ValidationFailed               INT = 2;
      DECLARE @ValidationStatus_AwaitingDependentRevalidation  INT = 5;
      DECLARE @SQL NVARCHAR(MAX)
      IF (ISNULL(@ProcessOptions, 0) = 0)
         SET @ProcessOptions = @ProcessOptionAssignments | @ProcessOptionValidation | @ProcessOptionLogging;
    
      SELECT @doAssignments = CASE WHEN @ProcessOptions IN ((@ProcessOptions | @ProcessOptionDefault), (@ProcessOptions | @ProcessOptionChangeValue)) THEN 1 ELSE 0 END;
      SELECT @doValidation = CASE WHEN @ProcessOptions = (@ProcessOptions | @ProcessOptionValidation) THEN 1 ELSE 0 END;
      SELECT @doValidationLogging = CASE WHEN @ProcessOptions = (@ProcessOptions | @ProcessOptionValidation | @ProcessOptionLogging) THEN 1 ELSE 0 END;
      SELECT @doExternalAction = CASE WHEN @ProcessOptions = (@ProcessOptions | @ProcessOptionExternalAction) THEN 1 ELSE 0 END;
      SELECT @doReturnChangedIds = CASE WHEN @ProcessOptions = (@ProcessOptions | @ProcessOptionReturnChangedIds) THEN 1 ELSE 0 END;
    
      /*************************************************************
       * Populate initial data structures
       *************************************************************/
    
      /*************************************************************
       * Load values from the fact table
       *************************************************************/
      INSERT INTO #BRMemberData (
        RevisionID, MemberID, MemberMUID, OriginalCode, ChangeTrackingMask,
    [Code],[Assured Legal Name],[Assured Client],[Domestic Parent],[Global Parent],[Status],[Start Date]
       )
      SELECT
    fact.LastChgTS
        ,fact.ID
        ,fact.MUID
        ,fact.Code
        ,fact.ChangeTrackingMask
         ,CASE WHEN CHARINDEX(N'#SYS-', ISNULL(fact.[Code],N'')) > 0 THEN NULL ELSE fact.[Code] END
      ,fact.[Assured Legal Name],fact.[Assured Client],fact.[Domestic Parent],fact.[Global Parent],fact.[Status],fact.[Start Date]       FROM mdm.[viw_SYSTEM_2_139_CHILDATTRIBUTES] AS fact --Main table
      INNER JOIN @MemberIdList AS m ON (fact.ID = m.ID) --MemberIDList parameter table
      WHERE fact.Version_ID = @Version_ID
      AND fact.ValidationStatus_ID IN (@ValidationStatus_NewAwaitingValidation, @ValidationStatus_AwaitingRevalidation, @ValidationStatus_AwaitingDependentRevalidation
    );
    
      /*************************************************************
       * Initialize #BRConditionEvaluation according to the IDs of the members passed in.
       * The table reflects whether the predicate for each member/BR combination us true.
       * The code makes use of advanced SQL2005 functionality such as PIVOT to make changes to all rows
       * in a single set-based pass.
       *************************************************************/
        WITH cte AS (
          SELECT MemberID
             , 0 AS [75]         , 0 AS [76]         , 0 AS [77]         , 0 AS [70]         , 0 AS [72]      FROM #BRMemberData AS md
        )
        INSERT INTO #BRConditionEvaluation(MemberID, BusinessRuleID, IsConditionTrue)
        SELECT MemberID, BusinessRuleID, IsConditionTrue FROM cte
        UNPIVOT (IsConditionTrue FOR BusinessRuleID IN ([75],[76],[77],[70],[72])) AS unpvt;
    
        DECLARE @EntityName NVARCHAR(250),
                @EntityTable sysname,
                @HierarchyParentTable sysname,
                @CollectionTable sysname,
                @ModelName  NVARCHAR(250),
                @Model_ID INT,
                @InParams XML,
                @SendData INT,
                @AttributeDataType TINYINT;
    
      /*************************************************************
         * Main block for Default and ChangeValue processing
         *************************************************************/
      
         SELECT  @EntityName = e.Name, @ModelName = e.Model_Name, @EntityTable = EntityTable, @HierarchyParentTable = HierarchyParentTable, @CollectionTable = CollectionTable FROM mdm.viw_SYSTEM_SCHEMA_ENTITY e WHERE ID = @Entity_ID;
      
        IF @doAssignments = 1 BEGIN
          CREATE TABLE #BRAssignmentStaging
          (
           [ID] INT NOT NULL IDENTITY(1,1) PRIMARY KEY CLUSTERED
          ,[MemberID] INT NOT NULL
          ,[MemberMUID] UNIQUEIDENTIFIER NOT NULL
          ,[MemberCode] [NVARCHAR] (250) Collate database_default NOT NULL
          ,[AttributeName] [NVARCHAR] (250) Collate database_default NOT NULL
          ,[AttributeValue] [NVARCHAR] (MAX) Collate database_default  NULL
          ,[IsChanged] [BIT] NULL
          );
          CREATE NONCLUSTERED INDEX #ix_BRAssignmentStaging_MemberCode ON #BRAssignmentStaging(MemberCode);
          CREATE NONCLUSTERED INDEX #ix_BRAssignmentStaging_IsChanged ON #BRAssignmentStaging(IsChanged);
      
        CREATE TABLE #BRAttributeValueGeneration(
           MemberID INT
          ,GeneratedValue DECIMAL(38,0) NULL
          );
      
        DECLARE @maxvalue  DECIMAL(38,0),
                  @seed      DECIMAL(38,0),
                  @incr      DECIMAL(38,0);
      
    ---------------------------------------------------------------------------------------
        -- Rule 75 Condition Evaluation: IF Global Parent is equal to Blank AND Domestic Parent is equal to Blank
      ---------------------------------------------------------------------------------------
          SET @SQL = N'      
         UPDATE #BRConditionEvaluation SET
           IsConditionTrue = CASE WHEN ( ( md.[Global Parent] IS NULL OR md.[Global Parent] = N''~NULL~'' )  AND  ( md.[Domestic Parent] IS NULL OR md.[Domestic Parent] = N''~NULL~'' ) ) THEN 1 ELSE 0 END
         FROM #BRConditionEvaluation AS ce
         INNER JOIN #BRMemberData AS md ON (ce.MemberID = md.MemberID) AND ce.BusinessRuleID = 75;
           ';
           EXEC sp_executesql @SQL
    ---------------------------------------------------------------------------------------
      -- Rule 75 Assignment: Domestic Parent defaults to Assured Client
    ---------------------------------------------------------------------------------------
	  SELECT @AttributeDataType = DataType_ID
	  FROM [mdm].[tblAttribute] AT
	  JOIN [mdm].[tblEntity] ET
	  ON AT.Entity_ID = ET.ID
	  WHERE AT.Name = N'Domestic Parent'  AND ET.Name = @EntityName;
	    UPDATE  md
      SET   [Domestic Parent] = md.[Assured Client]
        OUTPUT inserted.[MemberID], 
               inserted.[MemberMUID],
               inserted.[OriginalCode],     
               N'Domestic Parent', 
               inserted.[Domestic Parent], 
               CASE WHEN ISNULL( NULLIF(inserted.[Domestic Parent], 
               deleted.[Domestic Parent]),  
               NULLIF(deleted.[Domestic Parent], 
               inserted.[Domestic Parent])) IS NULL THEN 0 ELSE 1 END
        INTO #BRAssignmentStaging
      FROM    #BRMemberData AS md
      INNER JOIN #BRConditionEvaluation AS ce
        ON  md.[MemberID] = ce.[MemberID]
        AND md.[Domestic Parent] IS NULL -- defaulting so must be empty
      AND ce.[BusinessRuleID] = 75  AND ce.[IsConditionTrue] = 1  WHERE NOT (@AttributeDataType = 2 AND -- 2 means Number data type.
	    [mdq].[IsNumber](md.[Assured Client]) = 0);
	  -- When the attribute data type is Number (2) and the value to be assigned cannot be converted to Number don't assign the value.
    
    ---------------------------------------------------------------------------------------
      -- Rule 75 Assignment: Global Parent defaults to Assured Client
    ---------------------------------------------------------------------------------------
	  SELECT @AttributeDataType = DataType_ID
	  FROM [mdm].[tblAttribute] AT
	  JOIN [mdm].[tblEntity] ET
	  ON AT.Entity_ID = ET.ID
	  WHERE AT.Name = N'Global Parent'  AND ET.Name = @EntityName;
	    UPDATE  md
      SET   [Global Parent] = md.[Assured Client]
        OUTPUT inserted.[MemberID], 
               inserted.[MemberMUID],
               inserted.[OriginalCode],     
               N'Global Parent', 
               inserted.[Global Parent], 
               CASE WHEN ISNULL( NULLIF(inserted.[Global Parent], 
               deleted.[Global Parent]),  
               NULLIF(deleted.[Global Parent], 
               inserted.[Global Parent])) IS NULL THEN 0 ELSE 1 END
        INTO #BRAssignmentStaging
      FROM    #BRMemberData AS md
      INNER JOIN #BRConditionEvaluation AS ce
        ON  md.[MemberID] = ce.[MemberID]
        AND md.[Global Parent] IS NULL -- defaulting so must be empty
      AND ce.[BusinessRuleID] = 75  AND ce.[IsConditionTrue] = 1  WHERE NOT (@AttributeDataType = 2 AND -- 2 means Number data type.
	    [mdq].[IsNumber](md.[Assured Client]) = 0);
	  -- When the attribute data type is Number (2) and the value to be assigned cannot be converted to Number don't assign the value.
    
    ---------------------------------------------------------------------------------------
        -- Rule 76 Condition Evaluation: IF Domestic Parent is equal to Blank
      ---------------------------------------------------------------------------------------
          SET @SQL = N'      
         UPDATE #BRConditionEvaluation SET
           IsConditionTrue = CASE WHEN ( ( md.[Domestic Parent] IS NULL OR md.[Domestic Parent] = N''~NULL~'' ) ) THEN 1 ELSE 0 END
         FROM #BRConditionEvaluation AS ce
         INNER JOIN #BRMemberData AS md ON (ce.MemberID = md.MemberID) AND ce.BusinessRuleID = 76;
           ';
           EXEC sp_executesql @SQL
    ---------------------------------------------------------------------------------------
      -- Rule 76 Assignment: Domestic Parent defaults to Assured Client
    ---------------------------------------------------------------------------------------
	  SELECT @AttributeDataType = DataType_ID
	  FROM [mdm].[tblAttribute] AT
	  JOIN [mdm].[tblEntity] ET
	  ON AT.Entity_ID = ET.ID
	  WHERE AT.Name = N'Domestic Parent'  AND ET.Name = @EntityName;
	    UPDATE  md
      SET   [Domestic Parent] = md.[Assured Client]
        OUTPUT inserted.[MemberID], 
               inserted.[MemberMUID],
               inserted.[OriginalCode],     
               N'Domestic Parent', 
               inserted.[Domestic Parent], 
               CASE WHEN ISNULL( NULLIF(inserted.[Domestic Parent], 
               deleted.[Domestic Parent]),  
               NULLIF(deleted.[Domestic Parent], 
               inserted.[Domestic Parent])) IS NULL THEN 0 ELSE 1 END
        INTO #BRAssignmentStaging
      FROM    #BRMemberData AS md
      INNER JOIN #BRConditionEvaluation AS ce
        ON  md.[MemberID] = ce.[MemberID]
        AND md.[Domestic Parent] IS NULL -- defaulting so must be empty
      AND ce.[BusinessRuleID] = 76  AND ce.[IsConditionTrue] = 1  WHERE NOT (@AttributeDataType = 2 AND -- 2 means Number data type.
	    [mdq].[IsNumber](md.[Assured Client]) = 0);
	  -- When the attribute data type is Number (2) and the value to be assigned cannot be converted to Number don't assign the value.
    
    ---------------------------------------------------------------------------------------
        -- Rule 77 Condition Evaluation: IF Global Parent is equal to Blank
      ---------------------------------------------------------------------------------------
          SET @SQL = N'      
         UPDATE #BRConditionEvaluation SET
           IsConditionTrue = CASE WHEN ( ( md.[Global Parent] IS NULL OR md.[Global Parent] = N''~NULL~'' ) ) THEN 1 ELSE 0 END
         FROM #BRConditionEvaluation AS ce
         INNER JOIN #BRMemberData AS md ON (ce.MemberID = md.MemberID) AND ce.BusinessRuleID = 77;
           ';
           EXEC sp_executesql @SQL
    ---------------------------------------------------------------------------------------
      -- Rule 77 Assignment: Global Parent defaults to Domestic Parent
    ---------------------------------------------------------------------------------------
	  SELECT @AttributeDataType = DataType_ID
	  FROM [mdm].[tblAttribute] AT
	  JOIN [mdm].[tblEntity] ET
	  ON AT.Entity_ID = ET.ID
	  WHERE AT.Name = N'Global Parent'  AND ET.Name = @EntityName;
	    UPDATE  md
      SET   [Global Parent] = md.[Domestic Parent]
        OUTPUT inserted.[MemberID], 
               inserted.[MemberMUID],
               inserted.[OriginalCode],     
               N'Global Parent', 
               inserted.[Global Parent], 
               CASE WHEN ISNULL( NULLIF(inserted.[Global Parent], 
               deleted.[Global Parent]),  
               NULLIF(deleted.[Global Parent], 
               inserted.[Global Parent])) IS NULL THEN 0 ELSE 1 END
        INTO #BRAssignmentStaging
      FROM    #BRMemberData AS md
      INNER JOIN #BRConditionEvaluation AS ce
        ON  md.[MemberID] = ce.[MemberID]
        AND md.[Global Parent] IS NULL -- defaulting so must be empty
      AND ce.[BusinessRuleID] = 77  AND ce.[IsConditionTrue] = 1  WHERE NOT (@AttributeDataType = 2 AND -- 2 means Number data type.
	    [mdq].[IsNumber](md.[Domestic Parent]) = 0);
	  -- When the attribute data type is Number (2) and the value to be assigned cannot be converted to Number don't assign the value.
    
    ---------------------------------------------------------------------------------------
        -- Rule 72 Condition Evaluation: IF None
      ---------------------------------------------------------------------------------------
          SET @SQL = N'      
         UPDATE #BRConditionEvaluation SET
           IsConditionTrue = 1
         FROM #BRConditionEvaluation AS ce
         INNER JOIN #BRMemberData AS md ON (ce.MemberID = md.MemberID) AND ce.BusinessRuleID = 72;
           ';
           EXEC sp_executesql @SQL
    ---------------------------------------------------------------------------------------
      -- Rule 72 Assignment: Status defaults to Pending
    ---------------------------------------------------------------------------------------
	  SELECT @AttributeDataType = DataType_ID
	  FROM [mdm].[tblAttribute] AT
	  JOIN [mdm].[tblEntity] ET
	  ON AT.Entity_ID = ET.ID
	  WHERE AT.Name = N'Status'  AND ET.Name = @EntityName;
	    UPDATE  md
      SET   [Status] = N'Pending'
        OUTPUT inserted.[MemberID], 
               inserted.[MemberMUID],
               inserted.[OriginalCode],     
               N'Status', 
               inserted.[Status], 
               CASE WHEN ISNULL( NULLIF(inserted.[Status], 
               deleted.[Status]),  
               NULLIF(deleted.[Status], 
               inserted.[Status])) IS NULL THEN 0 ELSE 1 END
        INTO #BRAssignmentStaging
      FROM    #BRMemberData AS md
      INNER JOIN #BRConditionEvaluation AS ce
        ON  md.[MemberID] = ce.[MemberID]
        AND md.[Status] IS NULL -- defaulting so must be empty
      AND ce.[BusinessRuleID] = 72  AND ce.[IsConditionTrue] = 1  WHERE NOT (@AttributeDataType = 2 AND -- 2 means Number data type.
	    [mdq].[IsNumber](N'Pending') = 0);
	  -- When the attribute data type is Number (2) and the value to be assigned cannot be converted to Number don't assign the value.
    
    ---------------------------------------------------------------------------------------
      -- Rule 72 Assignment: Start Date defaults to 1/1/1900 12:00:00 AM
    ---------------------------------------------------------------------------------------
	  SELECT @AttributeDataType = DataType_ID
	  FROM [mdm].[tblAttribute] AT
	  JOIN [mdm].[tblEntity] ET
	  ON AT.Entity_ID = ET.ID
	  WHERE AT.Name = N'Start Date'  AND ET.Name = @EntityName;
	    UPDATE  md
      SET   [Start Date] = N'1900-01-01T00:00:00.0000000'
        OUTPUT inserted.[MemberID], 
               inserted.[MemberMUID],
               inserted.[OriginalCode],     
               N'Start Date', 
               inserted.[Start Date], 
               CASE WHEN ISNULL( NULLIF(inserted.[Start Date], 
               deleted.[Start Date]),  
               NULLIF(deleted.[Start Date], 
               inserted.[Start Date])) IS NULL THEN 0 ELSE 1 END
        INTO #BRAssignmentStaging
      FROM    #BRMemberData AS md
      INNER JOIN #BRConditionEvaluation AS ce
        ON  md.[MemberID] = ce.[MemberID]
        AND md.[Start Date] IS NULL -- defaulting so must be empty
      AND ce.[BusinessRuleID] = 72  AND ce.[IsConditionTrue] = 1  WHERE NOT (@AttributeDataType = 2 AND -- 2 means Number data type.
	    [mdq].[IsNumber](N'1900-01-01T00:00:00.0000000') = 0);
	  -- When the attribute data type is Number (2) and the value to be assigned cannot be converted to Number don't assign the value.
    
      /*************************************************************
         *Use staging to change the attribute values
         *************************************************************/
         DECLARE @UserName NVARCHAR(250),
                 @NewBatchID INT,
                 @LogFlag INT = NULL ,
                 @BatchName NVARCHAR(50),
                 @BatchTag NVARCHAR(50),
                 @VersionName NVARCHAR(50),
                 @stagingStatusNotRunning TINYINT = 2,
                 @lock INT;
      
         EXEC @lock = sp_getapplock
                           @Resource=N'udp_SYSTEM_2_139_CHILDATTRIBUTES_ProcessRules',
                           @LockMode=N'Exclusive',
                           @LockOwner=N'Transaction',
                           @LockTimeout=10000,
                           @DbPrincipal=N'public';
      
         IF @lock NOT IN (0,1) BEGIN
           RAISERROR(N'Unable to acquire Lock', 16, 1);
         END
         ELSE BEGIN
      
         SELECT  @UserName = mdm.udfUserNameGetByUserID(@User_ID);      
         SELECT  @LogFlag = SettingValue FROM mdm.tblSystemSetting WHERE SettingName = 'StagingTransactionLogging';
         SELECT  @VersionName = Name FROM mdm.tblModelVersion WHERE ID = @Version_ID;
      
       --Save the entity staging batch.  Set staging staus to NotRunning so the SB queue will not process it.
         SELECT @BatchTag = NEWID(), @BatchName = N'BR Assignments';
         EXECUTE mdm.udpStagingBatchSave @User_ID, @Version_ID, NULL, NULL, @BatchName, NULL, @stagingStatusNotRunning, @BatchTag, @Entity_ID, @MemberType_ID, NULL, NULL, NULL, NULL, NULL, NULL, @NewBatchID output
      
       -- Seed staging table with Code values.
         INSERT INTO stg.[Assured_Leaf]
               (BatchTag, Batch_ID, ImportType, Code
        
        )
         SELECT DISTINCT
              @BatchTag, @NewBatchID, @stagingMergeOverwrite,brstg.MemberCode
         FROM #BRAssignmentStaging brstg
         WHERE brstg.IsChanged = 1

        -- Update stage assignment: Domestic Parent
         UPDATE  stg.[Assured_Leaf]
         SET   [Domestic Parent] = brstg.AttributeValue
         FROM    #BRAssignmentStaging AS brstg INNER JOIN stg.[Assured_Leaf] AS entstg
         ON brstg.MemberCode = entstg.Code
         AND brstg.AttributeName = N'Domestic Parent' AND brstg.IsChanged = 1
         AND brstg.ID = (SELECT MAX(ID) FROM #BRAssignmentStaging mx WHERE brstg.MemberCode = mx.MemberCode and brstg.AttributeName = mx.AttributeName);
      -- Update stage assignment: Global Parent
         UPDATE  stg.[Assured_Leaf]
         SET   [Global Parent] = brstg.AttributeValue
         FROM    #BRAssignmentStaging AS brstg INNER JOIN stg.[Assured_Leaf] AS entstg
         ON brstg.MemberCode = entstg.Code
         AND brstg.AttributeName = N'Global Parent' AND brstg.IsChanged = 1
         AND brstg.ID = (SELECT MAX(ID) FROM #BRAssignmentStaging mx WHERE brstg.MemberCode = mx.MemberCode and brstg.AttributeName = mx.AttributeName);
      -- Update stage assignment: Domestic Parent
         UPDATE  stg.[Assured_Leaf]
         SET   [Domestic Parent] = brstg.AttributeValue
         FROM    #BRAssignmentStaging AS brstg INNER JOIN stg.[Assured_Leaf] AS entstg
         ON brstg.MemberCode = entstg.Code
         AND brstg.AttributeName = N'Domestic Parent' AND brstg.IsChanged = 1
         AND brstg.ID = (SELECT MAX(ID) FROM #BRAssignmentStaging mx WHERE brstg.MemberCode = mx.MemberCode and brstg.AttributeName = mx.AttributeName);
      -- Update stage assignment: Global Parent
         UPDATE  stg.[Assured_Leaf]
         SET   [Global Parent] = brstg.AttributeValue
         FROM    #BRAssignmentStaging AS brstg INNER JOIN stg.[Assured_Leaf] AS entstg
         ON brstg.MemberCode = entstg.Code
         AND brstg.AttributeName = N'Global Parent' AND brstg.IsChanged = 1
         AND brstg.ID = (SELECT MAX(ID) FROM #BRAssignmentStaging mx WHERE brstg.MemberCode = mx.MemberCode and brstg.AttributeName = mx.AttributeName);
      -- Update stage assignment: Status
         UPDATE  stg.[Assured_Leaf]
         SET   [Status] = brstg.AttributeValue
         FROM    #BRAssignmentStaging AS brstg INNER JOIN stg.[Assured_Leaf] AS entstg
         ON brstg.MemberCode = entstg.Code
         AND brstg.AttributeName = N'Status' AND brstg.IsChanged = 1
         AND brstg.ID = (SELECT MAX(ID) FROM #BRAssignmentStaging mx WHERE brstg.MemberCode = mx.MemberCode and brstg.AttributeName = mx.AttributeName);
      -- Update stage assignment: Start Date
         UPDATE  stg.[Assured_Leaf]
         SET   [Start Date] = brstg.AttributeValue
         FROM    #BRAssignmentStaging AS brstg INNER JOIN stg.[Assured_Leaf] AS entstg
         ON brstg.MemberCode = entstg.Code
         AND brstg.AttributeName = N'Start Date' AND brstg.IsChanged = 1
         AND brstg.ID = (SELECT MAX(ID) FROM #BRAssignmentStaging mx WHERE brstg.MemberCode = mx.MemberCode and brstg.AttributeName = mx.AttributeName);
    
    
       --Process the staging batch
         EXECUTE stg.[udp_Assured_Leaf] @VersionName, @LogFlag, NULL, @NewBatchID;
         --Delete the entity staging batch.  
         EXECUTE mdm.udpEntityStagingFlagForClearing @NewBatchID, @User_ID;
      
         --Process clearing batch to delete the records in the entity staging table.
         EXECUTE mdm.udpStagingProcessAllReadyToRun;
      
         EXEC @lock = sp_releaseapplock
                          @Resource=N'udp_SYSTEM_2_139_CHILDATTRIBUTES_ProcessRules',
                          @DbPrincipal = N'public',
                          @LockOwner = N'Transaction';
      
         --Return changed member identifiers if needed
         IF @doReturnChangedIds = 1
         BEGIN
           SELECT DISTINCT
                 [MemberID]
                 ,[MemberMUID]
                 ,[MemberCode]
           FROM
                 #BRAssignmentStaging brAS
           WHERE
                 [IsChanged] = 1
         END;
      
         END; --if block for staging applock
      
        END; --if Main block for Default and ChangeValue processing

      /*************************************************************
       * Main block for Validation processing
       *************************************************************/
      IF @doValidation = 1 BEGIN
    
       -- Update #BRConditionEvaluation prior to validation
          SET @SQL = CONVERT(NVARCHAR(MAX),N'
        UPDATE #BRConditionEvaluation SET
            IsConditionTrue = CASE BusinessRuleID
                WHEN 70 THEN 1
        END --case
          FROM #BRConditionEvaluation AS ce
          INNER JOIN #BRMemberData AS md ON (ce.MemberID = md.MemberID);
           ');
         EXEC sp_executesql @SQL

        CREATE TABLE #BRValidation
        (
           [MemberID] INT NOT NULL
          ,[BusinessRuleID] INT
          ,[BRItemID] INT
          ,[RuleItemText] NVARCHAR(MAX) NULL
          ,[ValidationStatusID] INT NULL
          ,[HasExistingIssue] BIT
        );
        CREATE UNIQUE NONCLUSTERED INDEX #ix_BRValidation ON #BRValidation(MemberID, BusinessRuleID, BRItemID);
    
        DECLARE @ValidationStatus_Failed     INT = 2;
        DECLARE @ValidationStatus_Succeeded  INT = 3;

        --Initially update all members in MemberCache to 'Succeeded'.
        UPDATE mdm.tbl_2_139_EN
          SET ValidationStatus_ID = @ValidationStatus_Succeeded
        FROM mdm.tbl_2_139_EN t
        INNER JOIN  #BRMemberData AS md
          ON t.ID = md.MemberID
          AND t.Version_ID = @Version_ID;

        --Get any current validation issues.
        WITH cteCurrentValidationIssues AS
        (
            SELECT
                 iss.Member_ID AS MemberID
                ,iss.BRBusinessRule_ID AS BusinessRuleID
                ,iss.BRItem_ID AS BRItemID
            FROM [mdm].[viw_SYSTEM_2_ISSUE_VALIDATION] iss
            INNER JOIN #BRMemberData AS md
                ON md.MemberID = iss.Member_ID
                AND iss.Version_ID = @Version_ID
        ),
    
        cteGetValidations AS
        (
        --Need this empty result to ensure the SQL is correct in case there are no validations.
        SELECT
            0 AS MemberID
           ,0 AS BusinessRuleID
           ,0 AS BRItemID
           ,N'' AS RuleItemText
           ,0 AS IsConditionTrue
           ,0 AS IsRuleBroken
           ,0 AS HasExistingIssue

     UNION
    ---------------------------------------------------------------------------------------
      -- Rule 70 Validation: Assured Legal Name is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,70 AS BusinessRuleID
                ,395 AS BRItemID
                ,N'Assured Legal Name is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    NULLIF([Assured Legal Name], N'') IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 70
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 395    ),
        cteGetIssues AS
        (
        SELECT
            MemberID
           ,BusinessRuleID
           ,BRItemID
           ,RuleItemText
           ,CASE
               WHEN IsConditionTrue=0 AND HasExistingIssue=1 THEN @ValidationStatus_Succeeded
               WHEN IsConditionTrue=1 AND IsRuleBroken=0 AND HasExistingIssue=1 THEN @ValidationStatus_Succeeded
               WHEN IsConditionTrue=1 AND IsRuleBroken=1 THEN @ValidationStatus_Failed
               ELSE 0
            END AS ValidationStatusID
           ,HasExistingIssue
        FROM cteGetValidations
        WHERE BusinessRuleID <> 0
        )
        INSERT INTO #BRValidation
           (MemberID, BusinessRuleID, BRItemID, RuleItemText, ValidationStatusID, HasExistingIssue)
        SELECT
            MemberID
           ,BusinessRuleID
           ,BRItemID
           ,RuleItemText
           ,ValidationStatusID
           ,HasExistingIssue
        FROM cteGetIssues
        WHERE ValidationStatusID IN (@ValidationStatus_Succeeded, @ValidationStatus_Failed);


      --Update all members with failed validation issues to @ValidationStatus_Failed
        UPDATE mdm.tbl_2_139_EN
        SET ValidationStatus_ID = v.ValidationStatusID
        FROM mdm.tbl_2_139_EN AS t
        INNER JOIN #BRValidation AS v
            ON t.ID = v.MemberID
        WHERE t.Version_ID = @Version_ID
        AND v.ValidationStatusID = @ValidationStatus_Failed;

        -- Create validation issues for any validation errors
        IF @doValidationLogging = 1 BEGIN
            IF EXISTS(SELECT 1 FROM #BRValidation) BEGIN
                DECLARE @Now DATETIME2(3) = GETUTCDATE();
                -- Write validation issues to validation log table.
                DECLARE @ValidationIssues TABLE
                (
                     Validation_ID      INT PRIMARY KEY
                    ,Version_ID         INT
                    ,Hierarchy_ID       INT
                    ,Member_ID          INT
                    ,Member_MUID        UNIQUEIDENTIFIER
                    ,MemberCode         NVARCHAR(250) COLLATE database_default
                    ,BusinessRule_ID    INT
                    ,BRItem_ID          INT
                    ,IsInvalid          BIT
                );
                MERGE mdm.tbl_2_VL            USING
                (
                    SELECT
                         t.ID
                         ,t.Version_ID
                        ,0 Hierarchy_ID
                          ,t.MUID
                        ,t.Code
                        ,v.BusinessRuleID
                        ,v.BRItemID
                        ,v.RuleItemText
                        ,CASE WHEN v.ValidationStatusID = @ValidationStatus_Failed THEN 1 ELSE 0 END IsInvalid
                    FROM #BRValidation AS v
                    INNER JOIN mdm.tbl_2_139_EN AS t
                    ON v.MemberID = t.ID
                    AND (v.ValidationStatusID = @ValidationStatus_Succeeded OR (v.ValidationStatusID = @ValidationStatus_Failed AND v.HasExistingIssue = 0))
                ) v
                ON (1 = 0) -- An arbitrary condition that is always false, so that the NOT MATCHED block will always be hit.
                WHEN NOT MATCHED THEN
                INSERT
                (
                     Hierarchy_ID
                    ,Version_ID
                    ,Entity_ID
                    ,Member_ID
                    ,Member_MUID
                    ,MemberCode
                    ,MemberType_ID
                    ,BRBusinessRule_ID
                    ,BRItem_ID
                    ,[Description]
                    ,Status_ID
                    ,EnterDTM
                    ,EnterUserID
                    ,LastChgDTM
                    ,LastChgUserID
                )
                VALUES
                (
                     v.Hierarchy_ID
                    ,v.Version_ID
                    ,@Entity_ID
                    ,v.ID
                    ,v.MUID
                    ,v.Code
                    ,@MemberType_ID
                    ,v.BusinessRuleID
                    ,v.BRItemID
                    ,v.RuleItemText
                    ,v.IsInvalid
                    ,@Now
                    ,@User_ID
                    ,@Now
                    ,@User_ID
                )
                OUTPUT
                     inserted.ID
                    ,v.Hierarchy_ID
                    ,v.Version_ID
                    ,v.ID
                    ,v.MUID
                    ,v.Code
                    ,v.BusinessRuleID
                    ,v.BRItemID
                    ,v.IsInvalid
                INTO @ValidationIssues
                (
                     Validation_ID
                    ,Hierarchy_ID
                    ,Version_ID
                    ,Member_ID
                    ,Member_MUID
                    ,MemberCode
                    ,BusinessRule_ID
                    ,BRItem_ID
                    ,IsInvalid
                );
                -- Remove the valid rows. We only want to write invalid member info to the notification queue.
                DELETE FROM @ValidationIssues WHERE IsInvalid = 0;
                -- Write notifications for invalid rows
                IF EXISTS (SELECT 1 FROM @ValidationIssues)
                BEGIN
                    -- Lookup model and entity info
                    SELECT
                         @EntityName = Name
                        ,@ModelName = Model_Name
                        ,@Model_ID = Model_ID
                    FROM mdm.viw_SYSTEM_SCHEMA_ENTITY
                    WHERE ID = @Entity_ID;
                    DECLARE @NotificationType_ValidationIssue INT = 1; -- PK on mdm.tblNotificationType
                    -- Write validation failure info to tblNotificationQueue.
                    DECLARE @Notifs mdm.NotificationQueue;
                    INSERT INTO @Notifs
                    (
                         ID
                         ,NotificationType_ID
                         ,NotificationSourceID
                         ,Version_ID
                         ,Model_ID
                         ,Entity_ID
                         ,Hierarchy_ID
                         ,Member_ID
                         ,MemberCode
                         ,MemberType_ID
                         ,RuleConditionText
                         ,RuleActionText
                         ,RuleElseActionText
                         ,BRBusinessRule_ID
                         ,PriorityRank
                         ,EnterDTM
                         ,EnterUserID
                         ,DueDTM
                         ,SentDTM
                   ) 
                   SELECT 
                          newid()
                          ,@NotificationType_ValidationIssue
                          ,v.Validation_ID
                          ,v.Version_ID
                          ,@Model_ID
                          ,@Entity_ID
                          ,v.Hierarchy_ID
                          ,v.Member_ID
                          ,v.MemberCode
                          ,@MemberType_ID
                          ,b.RuleConditionText
                          ,b.RuleActionText
                          ,b.RuleElseActionText
                          ,v.BusinessRule_ID
                          ,NULL
                          ,@Now
                          ,@User_ID
                          ,NULL
                          ,NULL
                   FROM @ValidationIssues v
                           LEFT JOIN [mdm].[tblBRBusinessRule] b
                           ON v.BusinessRule_ID = b.ID
                   WHERE b.NotificationUserID IS NOT NULL OR b.NotificationGroupID IS NOT NULL;
                   EXEC mdm.udpCreateValidationNotificationQueue @Notifications = @Notifs;
                END; -- If there are invalid members
            END; --if Validation issue to log
        END; --if Logging
      END; --if Validation
    
      /*************************************************************
      * Update annotation revision id
      *************************************************************/
      UPDATE an
      SET [Revision_ID] = fact.LastChgTS
      FROM mdm.[tbl_2_139_EN_AN] an
    INNER JOIN #BRMemberData md
        ON an.Revision_ID = md.RevisionID
      INNER JOIN mdm.[tbl_2_139_EN] AS fact
        ON md.[MemberID]= fact.[ID] AND fact.[Version_ID] = @Version_ID
      WHERE md.RevisionID <> fact.LastChgTS

      /*************************************************************
       * Zero out change tracking mask on processed members
       *************************************************************/
       UPDATE mdm.[tbl_2_139_EN] SET
         [ChangeTrackingMask] = 0
       FROM #BRMemberData AS md
       INNER JOIN mdm.[tbl_2_139_EN] AS fact
         ON md.[MemberID]= fact.[ID] AND fact.[Version_ID] = @Version_ID
       WHERE md.[ChangeTrackingMask] <> 0
      /*************************************************************
       * Structured error and transaction Handling
       *************************************************************/
      COMMIT TRANSACTION;
      RETURN(0);
      END TRY
      BEGIN CATCH --Compensate as necessary
          -- Get error info
          DECLARE
             @ErrorMessage NVARCHAR(4000),
             @ErrorSeverity INT,
             @ErrorState INT;
          EXEC mdm.udpGetErrorInfo
             @ErrorMessage = @ErrorMessage OUTPUT,
             @ErrorSeverity = @ErrorSeverity OUTPUT,
             @ErrorState = @ErrorState OUTPUT;
        IF XACT_STATE() <> -1 ROLLBACK TRANSACTION;
        RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState);
        RETURN(1);
      END CATCH;

    SET NOCOUNT OFF;
  END; --proc