-- Database: MDS
-- Schema: mdm
-- Procedure: udp_SYSTEM_2_84_CHILDATTRIBUTES_ProcessRules

/*
  ==============================================================================
  Copyright (c) Microsoft Corporation. All Rights Reserved.
  ==============================================================================
  */
  CREATE PROCEDURE mdm.[udp_SYSTEM_2_84_CHILDATTRIBUTES_ProcessRules]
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
          SELECT ID FROM mdm.[viw_SYSTEM_2_84_CHILDATTRIBUTES]      WHERE Version_ID = @Version_ID; --Add other filtering as needed
    
      --Uncomment the following line to truncate database log
      --ALTER DATABASE {db} SET RECOVERY SIMPLE; DBCC SHRINKFILE ({db log}, 1); ALTER DATABASE {db} SET RECOVERY FULL;
    
      --The following line validates multiple members
      EXEC mdm.udp_SYSTEM_2_84_CHILDATTRIBUTES_ProcessRules @User_ID, @Version_ID, @Entity_ID, @MemberIdList, 1, @ValidationOptions;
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
        ,[Underwriter] nvarchar (250) Collate database_default  NULL
        ,[Year Of Account] nvarchar (250) Collate database_default  NULL
        ,[Department] nvarchar (250) Collate database_default  NULL
        ,[Line of Business] nvarchar (250) Collate database_default  NULL
        ,[Is Primary] nvarchar (250) Collate database_default  NULL
        ,[Policy Limit Currency] nvarchar (250) Collate database_default  NULL
        ,[New Business Max Limit per Risk or Programme] decimal (38,2) NULL
        ,[Renewal Business Max Limit per Risk or Programme] decimal (38,2) NULL
        ,[Maximum Premium per Risk or Programme] decimal (38,2) NULL
        ,[Maximum Brokerage Per Cent] decimal (38,2) NULL
        ,[Can Write Direct Business] nvarchar (250) Collate database_default  NULL
        ,[Can Accept FAC RI] nvarchar (250) Collate database_default  NULL
        ,[Can Accept Treaty Business] nvarchar (250) Collate database_default  NULL
        ,[Can Purchase FAC RI] nvarchar (250) Collate database_default  NULL
        ,[Can Purchase Treaty RI] nvarchar (250) Collate database_default  NULL
        ,[Max Policy Period Months inc Odd Time] decimal (38,0) NULL
        ,[Permitted Deviation From Approved Pricing tools PC] decimal (38,2) NULL
        ,[Max No Of Days In Advance Of Incept Date To Bind] decimal (38,0) NULL
        ,[Max Number of Days Post Inception To Quote] decimal (38,0) NULL
        ,[Direct or Assumed] nvarchar (250) Collate database_default  NULL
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
    [Code],[Underwriter],[Year Of Account],[Department],[Line of Business],[Is Primary],[Policy Limit Currency],[New Business Max Limit per Risk or Programme],[Renewal Business Max Limit per Risk or Programme],[Maximum Premium per Risk or Programme],[Maximum Brokerage Per Cent],[Can Write Direct Business],[Can Accept FAC RI],[Can Accept Treaty Business],[Can Purchase FAC RI],[Can Purchase Treaty RI],[Max Policy Period Months inc Odd Time],[Permitted Deviation From Approved Pricing tools PC],[Max No Of Days In Advance Of Incept Date To Bind],[Max Number of Days Post Inception To Quote],[Direct or Assumed]
       )
      SELECT
    fact.LastChgTS
        ,fact.ID
        ,fact.MUID
        ,fact.Code
        ,fact.ChangeTrackingMask
         ,CASE WHEN CHARINDEX(N'#SYS-', ISNULL(fact.[Code],N'')) > 0 THEN NULL ELSE fact.[Code] END
      ,fact.[Underwriter],fact.[Year Of Account],fact.[Department],fact.[Line of Business],fact.[Is Primary],fact.[Policy Limit Currency],fact.[New Business Max Limit per Risk or Programme],fact.[Renewal Business Max Limit per Risk or Programme],fact.[Maximum Premium per Risk or Programme],fact.[Maximum Brokerage Per Cent],fact.[Can Write Direct Business],fact.[Can Accept FAC RI],fact.[Can Accept Treaty Business],fact.[Can Purchase FAC RI],fact.[Can Purchase Treaty RI],fact.[Max Policy Period Months inc Odd Time],fact.[Permitted Deviation From Approved Pricing tools PC],fact.[Max No Of Days In Advance Of Incept Date To Bind],fact.[Max Number of Days Post Inception To Quote],fact.[Direct or Assumed]       FROM mdm.[viw_SYSTEM_2_84_CHILDATTRIBUTES] AS fact --Main table
      INNER JOIN @MemberIdList AS m ON (fact.ID = m.ID) --MemberIDList parameter table
      WHERE fact.Version_ID = @Version_ID
      AND fact.ValidationStatus_ID IN (@ValidationStatus_NewAwaitingValidation, @ValidationStatus_AwaitingRevalidation, @ValidationStatus_AwaitingDependentRevalidation
     ,@ValidationStatus_ValidationFailed
    );
    
      /*************************************************************
       * Initialize #BRConditionEvaluation according to the IDs of the members passed in.
       * The table reflects whether the predicate for each member/BR combination us true.
       * The code makes use of advanced SQL2005 functionality such as PIVOT to make changes to all rows
       * in a single set-based pass.
       *************************************************************/
        WITH cte AS (
          SELECT MemberID
             , 0 AS [49]         , 0 AS [50]      FROM #BRMemberData AS md
        )
        INSERT INTO #BRConditionEvaluation(MemberID, BusinessRuleID, IsConditionTrue)
        SELECT MemberID, BusinessRuleID, IsConditionTrue FROM cte
        UNPIVOT (IsConditionTrue FOR BusinessRuleID IN ([49],[50])) AS unpvt;
    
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
       * Main block for Validation processing
       *************************************************************/
      IF @doValidation = 1 BEGIN
    
       -- Update #BRConditionEvaluation prior to validation
          SET @SQL = CONVERT(NVARCHAR(MAX),N'
        UPDATE #BRConditionEvaluation SET
            IsConditionTrue = CASE BusinessRuleID
                WHEN 49 THEN 1
            WHEN 50 THEN 1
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
        UPDATE mdm.tbl_2_84_EN
          SET ValidationStatus_ID = @ValidationStatus_Succeeded
        FROM mdm.tbl_2_84_EN t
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
    
    [cteDuplicates6be7aab92d5d580a7429eed9a9f55d4b6263ae6750fef6d9c514e13cdc2ab599] AS (SELECT AllMembers.[Underwriter] [Underwriter]
, AllMembers.[Year Of Account] [Year Of Account], AllMembers.[Department] [Department], AllMembers.[Line of Business] [Line of Business], AllMembers.[Is Primary] [Is Primary], AllMembers.[Policy Limit Currency] [Policy Limit Currency], AllMembers.[Direct or Assumed] [Direct or Assumed], 1 HasDuplicates FROM mdm.[viw_SYSTEM_2_84_CHILDATTRIBUTES] AllMembers WHERE Version_ID = @Version_ID GROUP BY AllMembers.[Underwriter]
, AllMembers.[Year Of Account], AllMembers.[Department], AllMembers.[Line of Business], AllMembers.[Is Primary], AllMembers.[Policy Limit Currency], AllMembers.[Direct or Assumed] HAVING COUNT(*) > 1 ),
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
      -- Rule 49 Validation: Underwriter must be unique in combination with Year Of Account,Department,Line of Business,Is Primary,Policy Limit Currency,Direct or Assumed
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,49 AS BusinessRuleID
                ,321 AS BRItemID
                ,N'Underwriter must be unique in combination with Year Of Account,Department,Line of Business,Is Primary,Policy Limit Currency,Direct or Assumed' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
     Duplicates.HasDuplicates IS NULL 
       THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 49
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 321 LEFT JOIN [cteDuplicates6be7aab92d5d580a7429eed9a9f55d4b6263ae6750fef6d9c514e13cdc2ab599] Duplicates ON ((Duplicates.[Underwriter] IS NULL AND md.[Underwriter] IS NULL) OR Duplicates.[Underwriter] = md.[Underwriter])  AND ((Duplicates.[Department] IS NULL AND md.[Department] IS NULL) OR Duplicates.[Department] = md.[Department])  AND ((Duplicates.[Direct or Assumed] IS NULL AND md.[Direct or Assumed] IS NULL) OR Duplicates.[Direct or Assumed] = md.[Direct or Assumed])  AND ((Duplicates.[Is Primary] IS NULL AND md.[Is Primary] IS NULL) OR Duplicates.[Is Primary] = md.[Is Primary])  AND ((Duplicates.[Line of Business] IS NULL AND md.[Line of Business] IS NULL) OR Duplicates.[Line of Business] = md.[Line of Business])  AND ((Duplicates.[Policy Limit Currency] IS NULL AND md.[Policy Limit Currency] IS NULL) OR Duplicates.[Policy Limit Currency] = md.[Policy Limit Currency])  AND ((Duplicates.[Year Of Account] IS NULL AND md.[Year Of Account] IS NULL) OR Duplicates.[Year Of Account] = md.[Year Of Account])   UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: Underwriter is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,322 AS BRItemID
                ,N'Underwriter is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    NULLIF([Underwriter], N'') IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 322 UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: Year Of Account is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,323 AS BRItemID
                ,N'Year Of Account is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    NULLIF([Year Of Account], N'') IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 323 UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: Department is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,324 AS BRItemID
                ,N'Department is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    NULLIF([Department], N'') IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 324 UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: Line of Business is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,325 AS BRItemID
                ,N'Line of Business is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    NULLIF([Line of Business], N'') IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 325 UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: Is Primary is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,326 AS BRItemID
                ,N'Is Primary is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    NULLIF([Is Primary], N'') IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 326 UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: Policy Limit Currency is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,327 AS BRItemID
                ,N'Policy Limit Currency is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    NULLIF([Policy Limit Currency], N'') IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 327 UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: New Business Max Limit per Risk or Programme is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,328 AS BRItemID
                ,N'New Business Max Limit per Risk or Programme is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    [New Business Max Limit per Risk or Programme] IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 328 UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: Renewal Business Max Limit per Risk or Programme is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,329 AS BRItemID
                ,N'Renewal Business Max Limit per Risk or Programme is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    [Renewal Business Max Limit per Risk or Programme] IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 329 UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: Maximum Premium per Risk or Programme is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,330 AS BRItemID
                ,N'Maximum Premium per Risk or Programme is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    [Maximum Premium per Risk or Programme] IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 330 UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: Maximum Brokerage Per Cent is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,331 AS BRItemID
                ,N'Maximum Brokerage Per Cent is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    [Maximum Brokerage Per Cent] IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 331 UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: Can Write Direct Business is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,332 AS BRItemID
                ,N'Can Write Direct Business is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    NULLIF([Can Write Direct Business], N'') IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 332 UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: Can Accept FAC RI is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,333 AS BRItemID
                ,N'Can Accept FAC RI is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    NULLIF([Can Accept FAC RI], N'') IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 333 UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: Can Accept Treaty Business is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,334 AS BRItemID
                ,N'Can Accept Treaty Business is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    NULLIF([Can Accept Treaty Business], N'') IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 334 UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: Can Purchase FAC RI is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,335 AS BRItemID
                ,N'Can Purchase FAC RI is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    NULLIF([Can Purchase FAC RI], N'') IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 335 UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: Can Purchase Treaty RI is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,336 AS BRItemID
                ,N'Can Purchase Treaty RI is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    NULLIF([Can Purchase Treaty RI], N'') IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 336 UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: Max Policy Period Months inc Odd Time is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,337 AS BRItemID
                ,N'Max Policy Period Months inc Odd Time is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    [Max Policy Period Months inc Odd Time] IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 337 UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: Permitted Deviation From Approved Pricing tools PC is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,338 AS BRItemID
                ,N'Permitted Deviation From Approved Pricing tools PC is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    [Permitted Deviation From Approved Pricing tools PC] IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 338 UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: Max No Of Days In Advance Of Incept Date To Bind is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,339 AS BRItemID
                ,N'Max No Of Days In Advance Of Incept Date To Bind is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    [Max No Of Days In Advance Of Incept Date To Bind] IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 339 UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: Max Number of Days Post Inception To Quote is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,340 AS BRItemID
                ,N'Max Number of Days Post Inception To Quote is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    [Max Number of Days Post Inception To Quote] IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 340 UNION
    ---------------------------------------------------------------------------------------
      -- Rule 50 Validation: Direct or Assumed is required 
    ---------------------------------------------------------------------------------------
            SELECT
                 md.MemberID
                ,50 AS BusinessRuleID
                ,341 AS BRItemID
                ,N'Direct or Assumed is required ' AS RuleItemText
                ,ce.IsConditionTrue
                ,CASE WHEN 
    NULLIF([Direct or Assumed], N'') IS NOT NULL THEN 0 ELSE 1 END AS IsRuleBroken
                ,CASE WHEN iss.MemberID IS NOT NULL THEN 1 ELSE 0 END AS HasExistingIssue
            FROM    #BRMemberData AS md
            INNER JOIN #BRConditionEvaluation AS ce
                ON  md.[MemberID] = ce.[MemberID]
                AND ce.[BusinessRuleID] = 50
            LEFT JOIN cteCurrentValidationIssues iss
                ON  ce.[MemberID] = iss.[MemberID]
                AND iss.[BusinessRuleID] = ce.[BusinessRuleID]
                AND iss.BRItemID = 341    ),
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
        UPDATE mdm.tbl_2_84_EN
        SET ValidationStatus_ID = v.ValidationStatusID
        FROM mdm.tbl_2_84_EN AS t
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
                    INNER JOIN mdm.tbl_2_84_EN AS t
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
      FROM mdm.[tbl_2_84_EN_AN] an
    INNER JOIN #BRMemberData md
        ON an.Revision_ID = md.RevisionID
      INNER JOIN mdm.[tbl_2_84_EN] AS fact
        ON md.[MemberID]= fact.[ID] AND fact.[Version_ID] = @Version_ID
      WHERE md.RevisionID <> fact.LastChgTS

      /*************************************************************
       * Zero out change tracking mask on processed members
       *************************************************************/
       UPDATE mdm.[tbl_2_84_EN] SET
         [ChangeTrackingMask] = 0
       FROM #BRMemberData AS md
       INNER JOIN mdm.[tbl_2_84_EN] AS fact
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