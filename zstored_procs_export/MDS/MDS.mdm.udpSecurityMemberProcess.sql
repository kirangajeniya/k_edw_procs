-- Database: MDS
-- Schema: mdm
-- Procedure: udpSecurityMemberProcess

/*
==============================================================================
 Copyright (c) Microsoft Corporation. All Rights Reserved.
==============================================================================

    Populates the member security (MS) table for a specific entity, using the following rules:
    1)    Within a single hierarchy, single role, an explicit DENY always wins throughout its sub-tree,
        regardless of any descendant's other security assignments.
    2)    Within a single hierarchy, single role, the closest assignment to a member wins.
        So if there is a READ closer than an earlier WRITE then the READ wins
    3)    Across 2 or more hierarchies, in a single role, the most restrictive permission should prevail.
        So if a specific member in two hierarchies has H1=READ and H2=WRITE then READ wins
    4)    Across 2 or more roles, 1 or more hierarchies, the least restrictive permission wins.
        So if a specific member in two roles has R1=READ and R2=WRITE then WRITE wins

    Test cases:
    EXEC mdm.udpSecurityMemberProcess @Entity_ID = 7, @Version_ID = 4;
    EXEC mdm.udpSecurityMemberProcess @Entity_ID = 8, @Version_ID = 4;
    EXEC mdm.udpSecurityMemberProcess @Entity_ID = 41, @Version_ID = 21;
    EXEC mdm.udpSecurityMemberProcess @Entity_ID = 36, @Version_ID = 20;
    SELECT en.ID AS Entity_ID, md.ID AS Model_ID, mv.ID AS Version_ID FROM mdm.tblEntity AS en INNER JOIN mdm.tblModel AS md ON (en.Model_ID = md.ID) INNER JOIN mdm.tblModelVersion AS mv ON (md.ID = mv.Model_ID)
    SELECT * FROM mdm.tbl_2_7_EN_MS;
    SELECT * FROM mdm.tblHierarchy
    SELECT * FROM mdm.tblDerivedHierarchy
    SELECT * FROM mdm.tblDerivedHierarchyDetail
    SELECT * FROM mdm.tblSecurityRoleAccessMember WHERE Entity_ID = 7 AND Version_ID = 4
    DELETE FROM mdm.tblSecurityRoleAccessMember WHERE Entity_ID = 8
    UPDATE mdm.tblSecurityRoleAccessMember SET HierarchyType_ID = 0 WHERE Entity_ID = 8 AND Version_ID = 4 AND Hierarchy_ID = 7

    --ALTER DATABASE MDM_Sample SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    --ALTER DATABASE MDM_Sample SET MULTI_USER;
    --ALTER DATABASE MDM_Sample SET READ_COMMITTED_SNAPSHOT ON;
*/
CREATE PROCEDURE mdm.udpSecurityMemberProcess
(
    @Entity_ID  INT,
    @Version_ID INT,
    @UserIdList mdm.IdList READONLY, -- Optional list of user IDs whose member count cache will be invalidated. If none are specified, then all users will have their cache invalidated.
    @CorrelationID UNIQUEIDENTIFIER = NULL  -- This parameter is populated from the c# layer and provides end to end traceability
)
AS BEGIN
    SET NOCOUNT ON;

    /*=================================================================
      Declare variables, check parameters, initialize structures
      =================================================================*/

    DECLARE
         @Model_ID                  INT
        ,@SQL                       NVARCHAR(MAX)
        ,@table_EN_MS               SYSNAME
        ,@table_HP_MS               SYSNAME
        ,@table_HR                  SYSNAME
        ,@SecurityRole_ID           INT
        ,@DerivedHierarchy_ID       INT
        ,@AnchorNullRecursions      BIT
        ,@UseUserIds                BIT = 0

        -- Hierarchy types
        ,@HierarchyType_Explicit    TINYINT = 0
        ,@HierarchyType_Derived     TINYINT = 1

        --Member Types
        ,@MemberType_Leaf           TINYINT = 1
        ,@MemberType_Consolidated   TINYINT = 2
        ,@MemberType_Collection     TINYINT = 3

        --Hierarchy item types (a.k.a. "ForeignType_ID")
        ,@HierarchyItemType_Entity          TINYINT = 0
        ,@HierarchyItemType_DBA             TINYINT = 1
        ,@HierarchyItemType_Hierarchy       TINYINT = 2
        ,@HierarchyItemType_ConsolidatedDBA TINYINT = 3

        --Permission
        ,@Permission_None           INT = 0
        ,@Permission_Deny           INT = 1
        ,@Permission_Access         INT = 4
        ,@Permission_Inferred       INT = 99

        -- This pseudo-constant is for use in string concatenation operations to prevent string truncation. When concatenating two or more strings,
        -- if none of the strings is an NVARCHAR(MAX) or an NVARCHAR constant that is longer than 4,000 characters, then the resulting string
        -- will be silently truncated to 4,000 characters. Concatenating with this empty NVARCHAR(MAX), is sufficient to prevent truncation.
        -- See http://connect.microsoft.com/SQLServer/feedback/details/283368/nvarchar-max-concatenation-yields-silent-truncation.
        ,@TruncationGuard            NVARCHAR(MAX) = N'';

    --Validate that @Entity_ID is both specified and valid
    IF @Entity_ID IS NULL
    BEGIN
        RAISERROR('MDSERR100004|The Entity ID is not valid.', 16, 1);
        RETURN;
    END; --if

    IF @Version_ID IS NULL
    BEGIN
        RAISERROR('MDSERR100005|The Version ID is not valid.', 16, 1);
        RETURN;
    END; --if

    --Try populate variables based on input parameters. If specific variables
    --are still NULL after the query, that implies that an invalid combination
    --of parameters was passed in.
    SELECT
        @Model_ID = en.Model_ID,
        @table_EN_MS = CAST(en.EntityTable + '_MS' AS SYSNAME),
        @table_HR = en.HierarchyTable,
        @table_HP_MS = CASE WHEN HierarchyParentTable IS NOT NULL THEN CAST(HierarchyParentTable + '_MS' AS SYSNAME) ELSE NULL END
    FROM mdm.tblEntity AS en
    INNER JOIN mdm.tblModelVersion AS mv
    ON en.Model_ID = mv.Model_ID
    WHERE   en.ID = @Entity_ID
        AND mv.ID = @Version_ID;

    IF @Model_ID IS NULL
    BEGIN
        -- If the entity/version is not found, then it may have been deleted since the message was added to the queue.
        -- Rather than raise an error, just return.
        RETURN;
    END; --if

    --Cache all the security assignments in a form that saves us some computation later
    CREATE TABLE #assignments
    (
        SecurityRole_ID         INT NOT NULL, --The Security Role that has this assignment.
        Entity_ID               INT NOT NULL, --The Entity_ID that is secured. Ignored (value 0) for VirtualRoots.
        ExplicitHierarchy_ID    INT NULL, --\ These two columns are mutually exclusive.
        DerivedHierarchy_ID     INT NULL, --/ They point to the hierarchy that is secured.
        EN_ID                   INT NULL, --\ These two columns are mutually exclusive. Both are NULL for VirtualRoots.
        HP_ID                   INT NULL, --/ They point to the member row that is secured.
        IsVirtualRoot           BIT NOT NULL, --A VirtualRoot is a non-material row providing a single place to secure the entire hierarchy.
        Privilege_ID            INT NOT NULL, --1=DENY, 4=Access
        AccessPermission        TINYINT NOT NULL,
        SRAM_ID                 INT NOT NULL, --ID from mdm.tblSecurityRoleAccessMember
        IsProcessed             BIT NOT NULL  --Loop counter to keep track of which settings have been applied
    ); --create table
    CREATE CLUSTERED INDEX ix_assignments ON #assignments(SecurityRole_ID, Entity_ID, ExplicitHierarchy_ID, DerivedHierarchy_ID, IsVirtualRoot, EN_ID, HP_ID);
    CREATE INDEX ix_assignments_DerivedHierarchy_ID ON #assignments(DerivedHierarchy_ID);

    CREATE TABLE #userIds
    (
        ID INT PRIMARY KEY
    )

    INSERT #userIds (ID)
    SELECT DISTINCT ID
    FROM @UserIdList

    IF EXISTS (SELECT 1 FROM #userIds)
    BEGIN
        SET @UseUserIds = 1;
    END

    PRINT CONCAT(SYSDATETIME(), ': Started creating member security items for Entity_ID: ', @Entity_ID, ' and Version_ID: ', @Version_ID);

    IF @UseUserIds = 0
    BEGIN
        --Populate the #assignments temporary table with just the data relevant to this model/version.
        --For the explicit hierarchy assignments, load just the specified entity
        --For the derived hierarchy assignments, load all entities in the model of the specified entity
        INSERT INTO #assignments(SecurityRole_ID, Entity_ID, ExplicitHierarchy_ID, DerivedHierarchy_ID, EN_ID, HP_ID, IsVirtualRoot, Privilege_ID, AccessPermission, SRAM_ID, IsProcessed)
        SELECT DISTINCT
            sr.Role_ID,
            CASE sr.HierarchyType_ID
                WHEN @HierarchyType_Explicit THEN sr.Entity_ID
                ELSE CASE
                    WHEN sr.Member_ID = 0 THEN 0 --Entity_ID ignored for DH VirtualRoot records
                    ELSE sr.Entity_ID
                END
            END, --case
            CASE sr.HierarchyType_ID WHEN @HierarchyType_Explicit THEN sr.Hierarchy_ID ELSE NULL END, --ExplicitHierarchy_ID
            CASE sr.HierarchyType_ID WHEN @HierarchyType_Derived  THEN sr.Hierarchy_ID ELSE NULL END, --DerivedHierarchy_ID
            CASE sr.MemberType_ID WHEN @MemberType_Leaf         THEN sr.Member_ID            ELSE NULL END, --EN_ID
            CASE sr.MemberType_ID WHEN @MemberType_Consolidated THEN NULLIF(sr.Member_ID, 0) ELSE NULL END, --HP_ID
            CASE WHEN sr.Member_ID = 0 THEN 1 ELSE 0 END, --IsVirtualRoot
            sr.Privilege_ID,
            sr.AccessPermission,
            sr.ID,
            0 --IsProcessed=False
        FROM mdm.tblEntity AS en
        INNER JOIN mdm.tblSecurityRoleAccessMember AS sr
        ON en.ID = sr.Entity_ID
        WHERE sr.Version_ID = @Version_ID
            AND (sr.Entity_ID = @Entity_ID OR sr.HierarchyType_ID = @HierarchyType_Derived); --Requested entity for EH, and all model's entities for DH
    END
    ELSE
    BEGIN
        --Populate the #assignments temporary table with just the data relevant to this model/version.
        --For the explicit hierarchy assignments, load just the specified entity
        --For the derived hierarchy assignments, load all entities in the model of the specified entity
        INSERT INTO #assignments(SecurityRole_ID, Entity_ID, ExplicitHierarchy_ID, DerivedHierarchy_ID, EN_ID, HP_ID, IsVirtualRoot, Privilege_ID, AccessPermission, SRAM_ID, IsProcessed)
        SELECT DISTINCT
            sr.Role_ID,
            CASE sr.HierarchyType_ID
                WHEN @HierarchyType_Explicit THEN sr.Entity_ID
                ELSE CASE
                    WHEN sr.Member_ID = 0 THEN 0 --Entity_ID ignored for DH VirtualRoot records
                    ELSE sr.Entity_ID
                END
            END, --case
            CASE sr.HierarchyType_ID WHEN @HierarchyType_Explicit THEN sr.Hierarchy_ID ELSE NULL END, --ExplicitHierarchy_ID
            CASE sr.HierarchyType_ID WHEN @HierarchyType_Derived  THEN sr.Hierarchy_ID ELSE NULL END, --DerivedHierarchy_ID
            CASE sr.MemberType_ID WHEN @MemberType_Leaf         THEN sr.Member_ID            ELSE NULL END, --EN_ID
            CASE sr.MemberType_ID WHEN @MemberType_Consolidated THEN NULLIF(sr.Member_ID, 0) ELSE NULL END, --HP_ID
            CASE WHEN sr.Member_ID = 0 THEN 1 ELSE 0 END, --IsVirtualRoot
            sr.Privilege_ID,
            sr.AccessPermission,
            sr.ID,
            0 --IsProcessed=False
        FROM mdm.tblEntity AS en
        INNER JOIN mdm.tblSecurityRoleAccessMember AS sr
        ON en.ID = sr.Entity_ID
        INNER JOIN mdm.viw_SYSTEM_SECURITY_USER_ROLE AS ur
        ON sr.Role_ID = ur.Role_ID
        INNER JOIN #userIds AS uids
        ON uids.ID = ur.[User_ID]
        WHERE sr.Version_ID = @Version_ID
            AND (sr.Entity_ID = @Entity_ID OR sr.HierarchyType_ID = @HierarchyType_Derived); --Requested entity for EH, and all model's entities for DH
    END

    --Create a temporary table to hold the intermediate values. We need a staging
    --area since maps from different hierarchies in the entity will create duplicate
    --and overlapping entries.
    CREATE TABLE #map
    (
        SecurityRole_ID     INT NOT NULL,
        MemberType_ID       TINYINT NOT NULL,
        ID                  INT NULL,
        Privilege_ID        INT NOT NULL,
        AccessPermission    TINYINT NULL
    ); --create table
    CREATE CLUSTERED INDEX #ix_map ON #map(SecurityRole_ID, MemberType_ID, ID);

    --Effective permission for each user
    CREATE TABLE #effectivePermissions
    (
        MemberType_ID       TINYINT NOT NULL,
        [User_ID]           INT NOT NULL,
        ID                  INT NOT NULL,
        AccessPermission    TINYINT NOT NULL
    ); --create table
    CREATE UNIQUE CLUSTERED INDEX #ix_effectivePermissions ON #effectivePermissions(MemberType_ID, [User_ID], ID);

    /*=================================================================
      Explicit Hierarchy analysis
      =================================================================*/

    --Don't do anything if explicit hierarchies do not exist for this entity, or there are no relevant security assignments
    IF @table_HR IS NOT NULL AND EXISTS(SELECT 1 FROM #assignments WHERE ExplicitHierarchy_ID IS NOT NULL AND IsProcessed = 0)
    BEGIN
        PRINT CONCAT(SYSDATETIME(), N': Started writing Explicit Hierarchy permissions to #map');
        --Note that there may be multiple rows with the same SecurityRole_ID, so we use TOP 1
        SELECT TOP 1 @SecurityRole_ID = SecurityRole_ID FROM #assignments WHERE ExplicitHierarchy_ID IS NOT NULL AND IsProcessed = 0 ORDER BY SecurityRole_ID;

        --Stage the security data from any explicit hierarchies associated with the entity
        --Filter the SRAM table to get only the rows within context of the current request
        --Since the Privilege_ID enum is not in the order of least-privilege.
        SET @SQL = N'
            CREATE TABLE #stage
            (
                 IsVirtualRoot          BIT
                ,ExplicitHierarchy_ID   INT
                ,Parent_HP_ID           INT
                ,Child_EN_ID            INT
                ,Child_HP_ID            INT
                ,Privilege_ID           TINYINT
                ,AccessPermission       TINYINT
            );

            WITH sram AS
            (    --Filter the SRAM table to get only the rows within context of the current request
                SELECT ExplicitHierarchy_ID, EN_ID, HP_ID, IsVirtualRoot, Privilege_ID, AccessPermission
                FROM #assignments WHERE
                    SecurityRole_ID = @SecurityRole_ID AND --Current Security Role
                    Entity_ID = @Entity_ID AND --Requested Entity
                    ExplicitHierarchy_ID IS NOT NULL --Only want Explicit Hierarchies
                    AND IsProcessed = 0
            ),';

        --Virtual roots: The user can assign a permission to the root of the hierarchy.
        --However the root is a UE/security concept and does not exist in the actual tables.
        --We need a virtual root member for each hierarchy for each role specified anywhere in the tree.
        --All members that inherit directly from the virtual root have their Parent_HP_ID set to NULL.
        --We create virtual roots regardless of whether the root is assigned explicit permissions,
        --since we need to cater for the degenerate case (hence the LEFT join)
        SET @SQL = @SQL + N'
            virtualRoots AS
            (    --Virtual roots    (with or without security assignments)
                SELECT DISTINCT
                    hr.Hierarchy_ID AS ExplicitHierarchy_ID,
                    NULL AS Parent_HP_ID,
                    NULL AS Child_EN_ID,
                    NULL AS Child_HP_ID,
                    sr.Privilege_ID,
                    sr.AccessPermission,
                    CONVERT(BIT, 1) AS IsVirtualRoot
                FROM mdm.' + QUOTENAME(@table_HR) + N' AS hr
                LEFT JOIN sram AS sr ON
                    hr.Hierarchy_ID = sr.ExplicitHierarchy_ID
                    AND sr.IsVirtualRoot = 1 --Ensure assignment is at the root
                WHERE
                    hr.Version_ID = @Version_ID --Requested Version
                    AND hr.Parent_HP_ID IS NULL --Top-level nodes only
                    AND hr.Status_ID = 1 --Active (non-deleted)
            ),';

        --The memberNodes CTE joins the raw members to the security role access member (SRAM) table
        --in order to find the members that have explicit security assignments.
        SET @SQL = @SQL + N'
            memberNodes AS
            (    --Raw members with assignments
                SELECT
                    hr.Hierarchy_ID AS ExplicitHierarchy_ID,
                    hr.Parent_HP_ID,
                    hr.Child_EN_ID,
                    hr.Child_HP_ID,
                    sr.Privilege_ID,
                    sr.AccessPermission,
                    CONVERT(BIT, 0) AS IsVirtualRoot
                FROM mdm.' + QUOTENAME(@table_HR) + N' AS hr
                LEFT JOIN sram AS sr ON
                    hr.Hierarchy_ID = sr.ExplicitHierarchy_ID AND
                    sr.IsVirtualRoot = 0 AND
                    (
                        (hr.ChildType_ID = 1 AND hr.Child_EN_ID = sr.EN_ID) OR
                        (hr.ChildType_ID = 2 AND hr.Child_HP_ID = sr.HP_ID)
                    )
                WHERE
                    hr.Version_ID = @Version_ID AND --Requested Version
                    hr.Status_ID = 1 --Active (non-deleted)
            ),';

        --Instead of composing another CTE, dump the results to a temporary staging table so
        --we can index it in order to improve performance for the next step.
        --Use a SELECT INTO to create the staging table to get the best bulk insert performance
        SET @SQL = @SQL + N'
            stage AS
            (
                SELECT IsVirtualRoot, ExplicitHierarchy_ID, Parent_HP_ID, Child_EN_ID, Child_HP_ID, Privilege_ID, AccessPermission FROM virtualRoots
                UNION ALL
                SELECT IsVirtualRoot, ExplicitHierarchy_ID, Parent_HP_ID, Child_EN_ID, Child_HP_ID, Privilege_ID, AccessPermission FROM memberNodes
            )
            INSERT INTO #stage
            SELECT
                IsVirtualRoot, ExplicitHierarchy_ID, Parent_HP_ID, Child_EN_ID, Child_HP_ID, Privilege_ID, AccessPermission
            FROM stage;

            CREATE CLUSTERED INDEX ix_stage ON #stage(IsVirtualRoot, ExplicitHierarchy_ID, Parent_HP_ID, Child_EN_ID, Child_HP_ID);
            ';

        --The tree CTE is a recursive branch-walker that pulls permissions down inheritance
        --chains. The anchor clause selects the virtual root, and the recursive clause
        --selects any member whose ascendant is in the anchor set. It also defines the distance
        --(delta) between assigned nodes and their non-assigned descendants which is important
        --later on when we look for the closest assignments.
        SET @SQL = @SQL + N'
            WITH tree AS
            (    --Anchor clause
                SELECT
                    ExplicitHierarchy_ID,
                    Parent_HP_ID,
                    Child_EN_ID,
                    Child_HP_ID,
                    Privilege_ID,
                    AccessPermission,
                    IsVirtualRoot,
                    --Distance to closest assigned node (NULL=none, 0=self)
                    CASE WHEN Privilege_ID IS NULL THEN NULL ELSE 0 END AS Delta_ID
                FROM #stage
                WHERE IsVirtualRoot = 1

                UNION ALL --This is a recursive UNION

                --Recursive clause
                SELECT
                    parent.ExplicitHierarchy_ID,
                    child.Parent_HP_ID,
                    child.Child_EN_ID,
                    child.Child_HP_ID,
                    CASE --Recursively inherit Privilege_ID following the specified rules
                        WHEN parent.Privilege_ID = 1 THEN parent.Privilege_ID --Inherited explicit DENY trumps any given security on child
                        ELSE ISNULL(child.Privilege_ID, parent.Privilege_ID) --Else use the most recent (closest) assignment
                    END AS Privilege_ID, --case
                    CASE
                        WHEN parent.Privilege_ID = 1 THEN parent.AccessPermission --None/ReadOnly
                        ELSE ISNULL(child.AccessPermission, parent.AccessPermission) --Else use the most recent (closest) assignment
                        END AS AccessPermission,
                    child.IsVirtualRoot,
                    CASE --Distance to most recently (closest) assigned node (NULL=none, 0=self)
                        WHEN parent.Privilege_ID = 1 THEN 0 --Since an inherited explicit DENY trumps all, treat it as a local assignment
                        WHEN child.Privilege_ID IS NULL THEN parent.Delta_ID + 1 --If no local assignment, get distance to closest inherited assignment
                        ELSE 0 --Reset distance to 0, since current node has an explicit assignment
                    END AS Delta_ID --case
                FROM tree AS parent
                INNER JOIN #stage AS child ON
                    parent.ExplicitHierarchy_ID = child.ExplicitHierarchy_ID AND
                    (
                        (parent.IsVirtualRoot = 1 AND child.Parent_HP_ID IS NULL) OR --For virtual roots, join on NULL==NULL
                        (parent.IsVirtualRoot = 0 AND parent.Child_HP_ID = child.Parent_HP_ID) --For non-root members, join on keys
                    )
                WHERE child.IsVirtualRoot = 0
            ),';

        --The closestInPath CTE partitions each member by the hierarchies & roles that it is in. It auto-numbers
        --each row within a partition such that the row with the smallest delta (distance to an assigned node,
        --including itself) is first in the partition.
        --We exclude virtual roots since they were just a computation convenience. We also exclude any member
        --having neither explicit nor inherited security.
        SET @SQL = @SQL + N'
            closestInPath AS
            (    --Only keep non-virtual rows with explicit assignments in their ancestor path.
                --Sort each node by the roles it belongs to, with the smallest distance coming first
                SELECT
                    ROW_NUMBER() OVER(PARTITION BY ExplicitHierarchy_ID, Child_EN_ID, Child_HP_ID ORDER BY Delta_ID ASC) AS Sequence_ID,
                    ExplicitHierarchy_ID, Child_EN_ID AS EN_ID, Child_HP_ID AS HP_ID, Delta_ID, Privilege_ID, AccessPermission
                FROM tree
                WHERE IsVirtualRoot = 0 AND Delta_ID IS NOT NULL
            ),';

        --Since we might have multiple explicit hierarchies within this entity, we now need to consolidate the
        --privileges across them. We do this via a GROUPing clause that finds the MIN (least privilege) across
        --all the hierarchies and roles that the member participates in. Note that we are still within the context
        --of a single role.
        SET @SQL = @SQL + N'
            leastPrivilege AS
            (    --If a specific member within a single role belongs to multiple secured explicit hierarchies, then
                --that member retains the LEAST privilege propagated from within that context.
                SELECT EN_ID, HP_ID, MIN(Privilege_ID) AS Privilege_ID,
                       Avg(AccessPermission & 0x1) / 0x1 * 0x1 +
                       Avg(AccessPermission & 0x2) / 0x2 * 0x2 +
                       Avg(AccessPermission & 0x4) / 0x4 * 0x4 AS AccessPermission
                FROM closestInPath
                WHERE Sequence_ID = 1 --Only keep the most recent (closest) assignment
                GROUP BY EN_ID, HP_ID
            )';

        --The final operation inserts into the staging table, ensures that the closest (most recent)
        --explicitly-assigned permissions trump any inherited permissions.
        --Swap the Privilege_ID enum back to its original form since we are now done with sorting it
        SET @SQL = @SQL + N'
            INSERT INTO #map(SecurityRole_ID, MemberType_ID, ID, Privilege_ID, AccessPermission)
            SELECT @SecurityRole_ID, CASE WHEN EN_ID IS NOT NULL THEN 1 ELSE 2 END, COALESCE(EN_ID, HP_ID),
                Privilege_ID, AccessPermission
            FROM leastPrivilege;';

        --Finally output the number of rows inserted (for debugging & tracing purposes)
        --then clean up the temp table so it can be recreated in the next iteration
        SET @SQL = @SQL + N'
            PRINT CONCAT(SYSDATETIME(), N'': #map : EH (All): '', @@ROWCOUNT);
            DROP TABLE #stage;
            ';

        --Loop through each SecurityRole_ID of the explicit hierarchies
        --The SQL statement that we execute is the same for each role, so this is a small, tight loop
        WHILE EXISTS(SELECT 1 FROM #assignments WHERE ExplicitHierarchy_ID IS NOT NULL AND IsProcessed = 0) BEGIN

            SELECT TOP 1 @SecurityRole_ID = SecurityRole_ID FROM #assignments WHERE ExplicitHierarchy_ID IS NOT NULL AND IsProcessed = 0 ORDER BY SecurityRole_ID;

            --Execute the dynamic SQL
            --PRINT @SQL;
            EXEC sp_executesql @SQL, N'@Entity_ID INT, @Version_ID INT, @SecurityRole_ID INT', @Entity_ID, @Version_ID, @SecurityRole_ID;

            UPDATE #assignments SET IsProcessed = 1 WHERE ExplicitHierarchy_ID IS NOT NULL AND SecurityRole_ID = @SecurityRole_ID;

        END; --while

        PRINT CONCAT(SYSDATETIME(), N': Finished writing Explicit Hierarchy permissions to #map');
    END; --if


    /*=================================================================
      Derived Hierarchy analysis
      =================================================================*/

    --Stage the security data from any derived hierarchies associated with the entity's model
    --Don't do anything if derived hierarchies do not exist for this entity's model, or there are no relevant security assignments
    IF EXISTS(SELECT 1 FROM #assignments WHERE DerivedHierarchy_ID IS NOT NULL AND IsProcessed = 0)
    BEGIN
        PRINT CONCAT(SYSDATETIME(), N': Started loading level info into #dhLevel');

        --Create a table to hold the details of each level of every derived hierarchy in the entity's model
        CREATE TABLE #dhLevel
        (
            ID                  INT IDENTITY(1, 1) NOT NULL PRIMARY KEY CLUSTERED,
            DerivedHierarchy_ID INT NOT NULL,
            Level_ID            INT NOT NULL,
            Entity_ID           INT NOT NULL,
            EntityTable         SYSNAME,
            EntityName          NVARCHAR(50) NOT NULL,
            DbaColumn           SYSNAME NULL,
            DbaEntity_ID        INT NULL,
            DbaLevel_ID         INT NULL,
            IsProcessed         BIT NOT NULL DEFAULT 0
        ); --table


        DECLARE @SecuredHierarchies TABLE
        (
            DerivedHierarchy_ID INT PRIMARY KEY
        );
        INSERT INTO @SecuredHierarchies
        SELECT DISTINCT DerivedHierarchy_ID
        FROM #assignments
        WHERE DerivedHierarchy_ID IS NOT NULL;

        --Get the details for non-composite hierarchies in the current model that have member permissions.
        WITH dhLevel AS
        (
            SELECT
                 dhd.DerivedHierarchy_ID
                ,dhd.Name
                ,dhd.Level_ID
                --ForeignType_ID has range [0..4] so ensure CASE statements exclude non-applicable values
                ,CASE dhd.ForeignType_ID
                    WHEN @HierarchyItemType_Entity THEN dhd.Foreign_ID
                    WHEN @HierarchyItemType_DBA    THEN a.DomainEntity_ID
                    ELSE NULL END AS [Entity_ID]
                ,a.Entity_ID AS [Parent.Entity.ID]
                ,a.ID AS [Parent.Attribute.ID]
                ,a.TableColumn AS [Parent.Attribute.TableColumn]
            FROM @SecuredHierarchies AS dh
            INNER JOIN mdm.tblDerivedHierarchyDetail AS dhd
            ON dh.DerivedHierarchy_ID = dhd.DerivedHierarchy_ID --Ensures that DH has at least one defined level
            LEFT JOIN mdm.tblAttribute AS a
            ON      dhd.Foreign_ID = a.ID --Levels join via DBAs
                AND dhd.ForeignType_ID = @HierarchyItemType_DBA -- Only join level rows that pertain to DBAs.
        ),
        exclude AS
        (    --Exclude specific types of derived hierarchies:
            SELECT
                 DerivedHierarchy_ID
                ,Level_ID
                ,Entity_ID
                ,[Parent.Attribute.TableColumn]
            FROM dhLevel dh
            WHERE
                --Only use hierarchies that include a level that uses the specified entity
                    EXISTS (SELECT 1 FROM dhLevel WHERE Entity_ID = @Entity_ID AND DerivedHierarchy_ID = dh.DerivedHierarchy_ID)
        )
        --Insert the details into the #dhLevels table in a shape that will make the @SQL generation simpler
        INSERT INTO #dhLevel(DerivedHierarchy_ID, Level_ID, Entity_ID, EntityTable, EntityName, DbaColumn, DbaEntity_ID, DbaLevel_ID)
        SELECT child.DerivedHierarchy_ID, child.Level_ID, child.Entity_ID, en.EntityTable, en.Name, parent.[Parent.Attribute.TableColumn], parent.Entity_ID, parent.Level_ID
        FROM exclude AS child
        INNER JOIN mdm.tblEntity AS en
        ON child.Entity_ID = en.ID
        LEFT JOIN exclude AS parent
        ON      child.Level_ID + 1 = parent.Level_ID
            AND child.DerivedHierarchy_ID = parent.DerivedHierarchy_ID
        ORDER BY child.Level_ID DESC; --MDS hierarchies are declared upside-down, so we want to reverse the order

        -- all permissions for a specific hierarchy and principal.
        CREATE TABLE #sram
        (
            Entity_ID               INT NOT NULL, --The Entity_ID that is secured.
            EN_ID                   INT NOT NULL,
            Privilege_ID            INT NOT NULL, --1=DENY, 4=Access
            AccessPermission        TINYINT NOT NULL,
        );
        CREATE UNIQUE CLUSTERED INDEX #ix_sram_Entity_ID_EN_ID ON #sram(Entity_ID, EN_ID);

        -- Unused (by level) permissions for a specific hierarchy and principal.
        CREATE TABLE #unusedByLevel
        (
             Level_ID            INT NOT NULL PRIMARY KEY -- mdm.tblDerivedHierarchyDetail.Level_ID
            ,Privilege_ID        TINYINT NOT NULL --1=DENY, 4=Access
            ,AccessPermission    TINYINT NOT NULL
        );

        PRINT CONCAT(SYSDATETIME(), N': Started looping through #dhLevel');

       --Don't do anything if there are no defined levels in the derived hierarchies
        --Loop through each derived hierarchy one at a time, since they each have a different structure
        WHILE EXISTS(SELECT 1 FROM #dhLevel WHERE IsProcessed = 0)
        BEGIN

            --There will likely be several rows for each derived hierarchy id, so use TOP 1
            SELECT TOP 1 @DerivedHierarchy_ID = DerivedHierarchy_ID
            FROM #dhLevel
            WHERE IsProcessed = 0
            ORDER BY DerivedHierarchy_ID;

            -- Determine whether the hierarchy anchors null recursions (relevant for recursive hierarchies).
            SELECT @AnchorNullRecursions = AnchorNullRecursions
            FROM mdm.tblDerivedHierarchy
            WHERE ID = @DerivedHierarchy_ID

            DECLARE @MaxLevel_ID INT; -- The biggest (bottom-most) level number
            SELECT @MaxLevel_ID = MAX(Level_ID)
            FROM mdm.tblDerivedHierarchyDetail
            WHERE DerivedHierarchy_ID = @DerivedHierarchy_ID;

            --Generate the virtual roots for the current derived hierarchy and security role
            SET @SQL = N'
DECLARE
     @RootPrivilege_ID          TINYINT
    ,@RootAccessPermission      TINYINT;

SELECT
     @RootPrivilege_ID = Privilege_ID
    ,@RootAccessPermission = AccessPermission
FROM #sram
WHERE EN_ID = 0; -- Root member Id

WITH virtualRoot AS
(   -- Virtual root (with or without security assignment)
    SELECT
         @RootPrivilege_ID Privilege_ID
        ,@RootAccessPermission AccessPermission
        ,CASE WHEN @RootPrivilege_ID IS NULL THEN NULL ELSE 0 END AS Delta_ID
        ,NULL Level_ID
)';

            --Loop through each level in the current hierarchy, generating the dynamic @SQL clause as a CTE for each level
            DECLARE
                 @CurrentID                 INT = NULL
                ,@NextID                    INT = NULL
                ,@CurrentLevel_ID           INT = NULL -- 1 at Leaf level, incrementing upwards to top level
                ,@CurrentLevelAlias         NVARCHAR(50) = NULL
                ,@PreviousLevelAlias        NVARCHAR(50) = NULL
                ,@CurrentEntity_ID          INT = 0
                ,@CurrentEntityName         NVARCHAR(50) = NULL
                ,@CurrentEntityTableName    SYSNAME = NULL
                ,@CurrentDbaEntity_ID       INT = NULL
                ,@CurrentDbaColumnName      SYSNAME = NULL
                ,@NextDbaColumnName         NVARCHAR(50) = NULL
                ,@PreviousDbaColumnName     NVARCHAR(50) = NULL
                ,@IsLevelRecursive          BIT = 0;
            WHILE EXISTS(SELECT 1
                         FROM #dhLevel
                         WHERE  DerivedHierarchy_ID = @DerivedHierarchy_ID
                            AND Entity_ID = @Entity_ID -- Don't continue traversing down the hierarchy once all the levels that apply to the entity have been processed.
                            AND IsProcessed = 0)
            BEGIN

                --Get the topmost unprocessed level in the current hierarchy.
                WITH cteLevelInfo AS
                (
                    SELECT TOP 1
                         lvl.ID
                        ,lvl.Level_ID
                        ,nextLvl.ID NextID
                        ,nextLvl.Level_ID NextLevel_ID
                        ,lvl.Entity_ID
                        ,lvl.EntityName
                        ,lvl.EntityTable
                        ,lvl.DbaEntity_ID
                        ,nextLvl.DbaEntity_ID NextDbaEntity_ID
                        ,lvl.DbaColumn
                        ,nextLvl.DbaColumn NextDbaColumn
                        ,CASE lvl.Entity_ID WHEN nextLvl.Entity_ID THEN 1 ELSE 0 END IsLevelRecursive
                    FROM #dhLevel lvl
                    LEFT JOIN #dhLevel nextLvl -- Look at the next level to determine whether the current level is recursive. If so, the two levels will be processed together (a recursive relationship is represented by two level rows).
                    ON lvl.Level_ID = nextLvl.Level_ID + 1
                        AND lvl.DerivedHierarchy_ID = nextLvl.DerivedHierarchy_ID
                    WHERE   lvl.DerivedHierarchy_ID = @DerivedHierarchy_ID
                        AND lvl.IsProcessed = 0
                    ORDER BY lvl.Level_ID DESC --MDS derived hierarchies are declared upside-down, so the top level entity is last
                )
                SELECT
                     @CurrentID = ID
                    ,@NextID = NextID
                    ,@CurrentLevel_ID = Level_ID
                    ,@CurrentEntity_ID = Entity_ID
                    ,@CurrentEntityName = EntityName
                    ,@CurrentEntityTableName = EntityTable
                    ,@CurrentDbaEntity_ID  = CASE WHEN IsLevelRecursive = 1 THEN NextDbaEntity_ID ELSE DbaEntity_ID END
                    ,@CurrentDbaColumnName = DbaColumn
                    ,@NextDbaColumnName = NextDbaColumn -- If the level is recursive, then this will be the self-referencing DBA.
                    ,@CurrentLevelAlias = CONCAT(N'L', Level_ID, CASE
                        WHEN IsLevelRecursive = 1 THEN CONCAT(N'_AND_L', NextLevel_ID, N'_Recursive') -- Set the name of the CTE to reflect that it is handling the two levels that define the recursive relationship.
                        ELSE N'' END)
                    ,@IsLevelRecursive = IsLevelRecursive
                FROM cteLevelInfo

                IF @IsLevelRecursive = 0
                BEGIN
                    --Generate the level details and join clause. Joins are different depending
                    --on whether it is the first, or a subsequent level.
                    SET @SQL += CONCAT(@TruncationGuard, N'
,', QUOTENAME(@CurrentLevelAlias), N' AS
(   --', @CurrentEntityName, N'
    SELECT
         child.ID
        ,CASE --Recursively inherit Privilege_ID following the specified rules
            WHEN COALESCE(parent.Privilege_ID, unused.Privilege_ID) = ', @Permission_Deny, '/*Deny*/ THEN ', @Permission_Deny, '/*Deny*/ --Inherited explicit DENY trumps any given security on child
            ELSE COALESCE(sr.Privilege_ID, parent.Privilege_ID, unused.Privilege_ID) --Else use the most recent (closest) assignment
            END AS Privilege_ID
        ,CASE
            WHEN COALESCE(parent.Privilege_ID, unused.Privilege_ID) = ', @Permission_Deny, '/*Deny*/ THEN COALESCE(parent.AccessPermission, unused.AccessPermission) -- None / ReadOnly
            ELSE COALESCE(sr.AccessPermission, parent.AccessPermission, unused.AccessPermission) --Else use the most recent (closest) assignment
            END AS AccessPermission
        ,CASE --Distance to most recently (closest) assigned node (NULL=none, 0=self)
            WHEN COALESCE(parent.Privilege_ID, unused.Privilege_ID) = ', @Permission_Deny, '/*Deny*/ THEN 0 --Since an inherited explicit DENY trumps all, treat it as a local assignment
            WHEN sr.Privilege_ID IS NULL THEN
                CASE WHEN unused.Privilege_ID IS NOT NULL THEN 1 --Permission inherited from unused node
                    ELSE parent.Delta_ID + 1 --Permission inherited from parent.
                    END
            ELSE 0 --Reset distance to 0, since current node has an explicit assignment
            END AS Delta_ID
        ,CASE WHEN COALESCE(parent.Privilege_ID, unused.Privilege_ID) = ', @Permission_Deny, ' OR sr.Privilege_ID IS NOT NULL THEN ', @CurrentLevel_ID, N'
            ELSE parent.Level_ID END Level_ID
    FROM mdm.', QUOTENAME(@CurrentEntityTableName), N' AS child
    LEFT JOIN ', QUOTENAME(COALESCE(@PreviousLevelAlias, N'virtualRoot')), N' AS parent
    ON ', CASE WHEN @PreviousLevelAlias IS NOT NULL THEN N'
            child.' + QUOTENAME(@CurrentDbaColumnName) + N' = parent.ID
        AND ' END, N'parent.Privilege_ID IS NOT NULL
    LEFT JOIN #unusedByLevel unused
    ON ', CASE WHEN @PreviousLevelAlias IS NOT NULL THEN N'
            child.' + QUOTENAME(@CurrentDbaColumnName) + N' IS NULL
        AND ' END, N'unused.Level_ID = ', @CurrentLevel_ID, N'
    LEFT JOIN #sram sr
    ON      sr.Entity_ID = ', @CurrentEntity_ID, N'
        AND child.ID = sr.EN_ID
    WHERE child.Status_ID = 1
        AND child.Version_ID = @Version_ID
)');

                    --Update the loop counter
                    UPDATE #dhLevel SET IsProcessed = 1 WHERE ID = @CurrentID;
                END -- IF level is not recursive
                ELSE
                BEGIN
                    -- The level is recursive. Use a recursive CTE to set member permissions.
                    -- First, the explicit permissions must be loaded into a separate cte, because a LEFT JOIN cannot be done inside the recursive part of a cte.
                    DECLARE @CurrentLevelAliasHelper NVARCHAR(100) = @CurrentLevelAlias + N'_ExplicitMemberPermissions'

                    SET @SQL += CONCAT(@TruncationGuard, N'
,', QUOTENAME(@CurrentLevelAliasHelper), N' AS -- Preload member explicit permissions into this helper CTE, since SQL does not allow a LEFT JOIN in the recursive part of a recursive CTE.
(
    SELECT
         en.ID
        ,sr.Privilege_ID
        ,sr.AccessPermission
        ,en.', QUOTENAME(@NextDbaColumnName)/*The next (not the current) DBA is the self referencing recursive one.*/, N' Parent_ID -- recursive parent',
        CASE WHEN @PreviousLevelAlias IS NOT NULL THEN N'
        ,en.' + QUOTENAME(@PreviousDbaColumnName) + N' PreviousLevelParent_ID -- Non-recursive parent' END, N'
    FROM mdm.', QUOTENAME(@CurrentEntityTableName), N' en
    LEFT JOIN #sram sr
    ON      sr.Entity_ID = ', @CurrentEntity_ID, N'
        AND en.ID = sr.EN_ID
    WHERE   en.Status_ID = 1
        AND en.Version_ID = @Version_ID
)
,', QUOTENAME(@CurrentLevelAlias), N' AS -- Recursive hierarchy levels
(    --', @CurrentEntityName, N'
    SELECT
         child.ID
        ,CASE --Recursively inherit Privilege_ID following the specified rules
            WHEN parent.Privilege_ID = ', @Permission_Deny, '/*Deny*/ THEN ', @Permission_Deny, '/*Deny*/ --Inherited explicit DENY trumps any given security on child
            ELSE COALESCE(sr.Privilege_ID, parent.Privilege_ID) --Else use the most recent (closest) assignment
            END AS Privilege_ID
        ,CASE
            WHEN parent.Privilege_ID = ', @Permission_Deny, '/*Deny*/ THEN parent.AccessPermission
            WHEN child.Privilege_ID IS NULL THEN parent.AccessPermission
            ELSE child.AccessPermission
            END AS AccessPermission
        ,CASE --Distance to most recently (closest) assigned node (NULL=none, 0=self)
            WHEN parent.Privilege_ID = ', @Permission_Deny, '/*Deny*/ THEN 0 --Since an inherited explicit DENY trumps all, treat it as a local assignment
            WHEN sr.Privilege_ID IS NULL THEN parent.Delta_ID + 1 --If no local assignment, get distance to closest inherited assignment
            ELSE 0 --Reset distance to 0, since current node has an explicit assignment
            END AS Delta_ID
        ,0 RecursionLevel
        ,', CASE WHEN @PreviousLevelAlias IS NULL THEN CONCAT(@CurrentLevel_ID, N' Level_ID') ELSE N'parent.Level_ID' END, N'
    FROM ', QUOTENAME(@CurrentLevelAliasHelper), N' AS child
    LEFT JOIN ', COALESCE(@PreviousLevelAlias, N'virtualRoot'), N' AS parent
    ON ',               CASE WHEN @PreviousLevelAlias IS NOT NULL THEN N'
                child.PreviousLevelParent_ID = parent.ID
            AND ' END, N'parent.Privilege_ID IS NOT NULL
    LEFT JOIN #sram sr
    ON      sr.Entity_ID = ', @CurrentEntity_ID, N'
        AND child.ID = sr.EN_ID',
                    CASE WHEN @AnchorNullRecursions = 1 THEN N'
    WHERE child.Parent_ID IS NULL -- anchoring null recursions, so only members with NULL DBA values are under ROOT'
                    ELSE N'
    -- The hierarchy does not anchor null recursions, so all members appear under ROOT. So, no need to filter on recursive DBA here.' END, N'

    UNION ALL

    SELECT
         child.ID
        ,CASE --Recursively inherit Privilege_ID following the specified rules
            WHEN parent.Privilege_ID = ', @Permission_Deny, '/*Deny*/ THEN ', @Permission_Deny, '/*Deny*/ --Inherited explicit DENY trumps any given security on child
            ELSE COALESCE(child.Privilege_ID, parent.Privilege_ID) --Else use the most recent (closest) assignment
            END AS Privilege_ID
        ,CASE
            WHEN parent.Privilege_ID = ', @Permission_Deny, '/*Deny*/ THEN parent.AccessPermission
            WHEN child.Privilege_ID IS NULL THEN parent.AccessPermission
            ELSE child.AccessPermission
            END AS AccessPermission
        ,CASE --Distance to most recently (closest) assigned node (NULL=none, 0=self)
            WHEN parent.Privilege_ID = ', @Permission_Deny, '/*Deny*/ THEN 0 --Since an inherited explicit DENY trumps all, treat it as a local assignment
            WHEN child.Privilege_ID IS NULL THEN parent.Delta_ID + 1 --If no local assignment, get distance to closest inherited assignment
            ELSE 0 --Reset distance to 0, since current node has an explicit assignment
            END AS Delta_ID
        ,parent.RecursionLevel + 1
        ,', @CurrentLevel_ID, N' Level_ID
    FROM ', QUOTENAME(@CurrentLevelAlias), N' parent -- recursive CTE
    INNER JOIN ', QUOTENAME(@CurrentLevelAliasHelper), N' child
    ON      parent.ID = child.Parent_ID
    WHERE parent.RecursionLevel < 99 -- Protects against "The statement terminated. The maximum recursion 100 has been exhausted before statement completion" error.
)');

                    --Update the loop counter
                    UPDATE #dhLevel SET IsProcessed = 1 WHERE ID IN (@CurrentID, @NextID); -- Mark as processed both of the level rows that form the recursive relationship.
                END; -- IF level is recursive

                SET @PreviousLevelAlias = @CurrentLevelAlias;
                SET @PreviousDbaColumnName = @NextDbaColumnName;
            END; --while

            --Since we can exit the inner loop early, make sure all unprocessed rows are deleted else the outer loop will spin
            --Do NOT delete from #dhLevel since the data is also used in the generated @SQL. Instead flag it as completed.
            UPDATE #dhLevel SET IsProcessed = 1 WHERE DerivedHierarchy_ID = @DerivedHierarchy_ID;

            --Add the boiler-plate SQL code to navigate the derived hierarchy.
            SET @SQL += CONCAT(N'
,closestLeastPriv AS
(    --Only keep rows with explicit assignments in their ancestor path.
    --Sort each node by the roles it belongs to, with the smallest distance at the top
    SELECT
         ROW_NUMBER() OVER(PARTITION BY ID ORDER BY
             Delta_ID ASC -- closer permissions take precedence
            ,Level_ID ASC -- if there is a tie (like if there is a non-recursive level above a recursive level) the lower level wins
         ) AS Sequence_ID
        ,ID
        ,Delta_ID
        ,Privilege_ID
        ,AccessPermission
    FROM ', QUOTENAME(@CurrentLevelAlias), N'
    WHERE   Delta_ID IS NOT NULL
        AND Privilege_ID IS NOT NULL
)
--Insert into the staging table, ensuring that the closest (most recent)
--explicitly-assigned permissions trump any inherited permissions.
INSERT INTO #map(SecurityRole_ID, MemberType_ID, ID, Privilege_ID, AccessPermission)
SELECT
     @SecurityRole_ID
    ,', @MemberType_Leaf, '--Leaf
    ,ID
    ,Privilege_ID
    ,AccessPermission
FROM closestLeastPriv AS clp
WHERE Sequence_ID = 1; --Only keep the most recent (closest) assignment

PRINT CONCAT(SYSDATETIME(), N'': #map : DH (#'', @DerivedHierarchy_ID, N''): '', @@ROWCOUNT);
');

            --Loop through each SecurityRole_ID of the current derived hierarchy
            --The SQL statement that we execute is the same for each role, so this is a small, tight loop
            WHILE EXISTS(SELECT 1 FROM #assignments WHERE DerivedHierarchy_ID = @DerivedHierarchy_ID AND IsProcessed = 0)
            BEGIN

                SELECT TOP 1 @SecurityRole_ID = SecurityRole_ID
                FROM #assignments
                WHERE   DerivedHierarchy_ID = @DerivedHierarchy_ID
                    AND IsProcessed = 0
                ORDER BY SecurityRole_ID;

                -- Load permissions for the current hierarchy and security role.
                DELETE FROM #sram;
                DELETE FROM #unusedByLevel

                INSERT INTO #sram
                SELECT Entity_ID, COALESCE(EN_ID, 0), Privilege_ID, AccessPermission
                FROM #assignments
                WHERE   DerivedHierarchy_ID = @DerivedHierarchy_ID --Only want the current derived hierarchy
                    AND SecurityRole_ID = @SecurityRole_ID --Only want the current security role
                    AND IsProcessed = 0;

                DECLARE
                     @UnusedPrivilege_ID        INT
                    ,@UnusedAccessPermission    TINYINT;
                SELECT
                     @UnusedPrivilege_ID = Privilege_ID
                    ,@UnusedAccessPermission = AccessPermission
                FROM #sram
                WHERE EN_ID = -1; -- Top-level unused member Id

                -- Get per-level unused permissions, by propagating the top-level unused permission down to the children, using the same inheritance rules used for real member inheritance.
                INSERT INTO #unusedByLevel
                SELECT
                     dhd.Level_ID
                    ,CASE WHEN @UnusedPrivilege_ID = @Permission_Deny THEN @Permission_Deny --Inherited explicit DENY trumps any given security on child
                        ELSE COALESCE(s.Privilege_ID, @UnusedPrivilege_ID) --Else use the most recent (closest) assignment
                        END AS Privilege_ID
                    ,CASE WHEN @UnusedPrivilege_ID = @Permission_Deny THEN @UnusedAccessPermission -- None / ReadOnly
                        ELSE COALESCE(s.AccessPermission, @UnusedAccessPermission) --Else use the most recent (closest) assignment
                        END AS AccessPermission
                FROM mdm.tblDerivedHierarchyDetail dhd
                LEFT JOIN #sram s
                ON      dhd.Level_ID = s.EN_ID + 10 + @MaxLevel_ID-- the EN_IDs are negative, in reverse order (top to bottom, ascending) and offset by -10. Adjust to match them to the Level_ID (which are positive and ordered bottom to top, ascending)
                    AND s.EN_ID < -10
                WHERE dhd.Level_ID < @MaxLevel_ID
                    AND dhd.DerivedHierarchy_ID = @DerivedHierarchy_ID
                    AND COALESCE(s.Privilege_ID, @UnusedPrivilege_ID) IS NOT NULL;-- don't need rows with no permissions

                --Execute the dynamic SQL
                --PRINT @SQL
                PRINT CONCAT(SYSDATETIME(), N': Loading permissions into #map for @DerivedHierarchy_ID = ', @DerivedHierarchy_ID, N', @SecurityRole_ID = ', @SecurityRole_ID);

                EXEC sp_executesql @SQL,
                         N'@Version_ID INT, @Entity_ID INT, @DerivedHierarchy_ID INT, @SecurityRole_ID INT',
                           @Version_ID,     @Entity_ID,     @DerivedHierarchy_ID,     @SecurityRole_ID;

                UPDATE #assignments
                SET IsProcessed = 1
                WHERE   DerivedHierarchy_ID = @DerivedHierarchy_ID
                    AND SecurityRole_ID = @SecurityRole_ID;
            END; --while

        END; --while

        PRINT CONCAT(SYSDATETIME(), N': Finished writing Derived Hierarchy permissions to #map');
    END; --if


    /*=================================================================
      Load _MS tables
      =================================================================*/

    --DECLARE @MapCount INT = 0;
    --SELECT @MapCount = COUNT(*) FROM #map;
    --PRINT CONCAT(N'@#map row count before de-duplication: ', COALESCE(@MapCount, N'NULL'));
    DECLARE @StartTime DATETIME2(7) = SYSDATETIME();

    --Combine all the role security with the maximum accesspermission unless there is an explicit deny
    IF @UseUserIds = 0
    BEGIN
        ;WITH dedupByRoleCte AS
        (
            --Remove any duplicates due to members occurring in multiple hierarchies with the same Delta_ID, in the same role.
            --In other words, the same member (e.g.) 917 could occur twice but with different Privilege_ID.
            --Keep the row with the least privilege.
            SELECT SecurityRole_ID, MemberType_ID, ID, MIN(Privilege_ID) AS Privilege_ID,
                   -- Average, Divide, and Multiply each access permission type so that the permission will persist only if all roles have that permission on the member.
                   CONVERT(TINYINT,
                       AVG(AccessPermission & 0x1) / CAST(0x1 AS TINYINT) * CAST(0x1 AS TINYINT) +
                       AVG(AccessPermission & 0x2) / CAST(0x2 AS TINYINT) * CAST(0x2 AS TINYINT) +
                       AVG(AccessPermission & 0x4) / CAST(0x4 AS TINYINT) * CAST(0x4 AS TINYINT)) AS AccessPermission
            FROM #map
            GROUP BY SecurityRole_ID, MemberType_ID, ID
        )
        INSERT #effectivePermissions (MemberType_ID, [User_ID], ID, AccessPermission)
        SELECT
            X.MemberType_ID,
            R.[User_ID],
            X.ID,
            CONVERT(TINYINT,
                MAX(X.AccessPermission & 0x1) +
                MAX(X.AccessPermission & 0x2) +
                MAX(X.AccessPermission & 0x4)) AS AccessPermission
        FROM dedupByRoleCte X
        INNER JOIN mdm.[viw_SYSTEM_SECURITY_USER_ROLE] R
        ON X.SecurityRole_ID = R.Role_ID
        GROUP BY X.MemberType_ID, R.[User_ID], X.ID
        HAVING MIN(X.Privilege_ID) <> 1 -- Deny
    END
    ELSE
    BEGIN
       ;WITH dedupByRoleCte AS
        (
            --Remove any duplicates due to members occurring in multiple hierarchies with the same Delta_ID, in the same role.
            --In other words, the same member (e.g.) 917 could occur twice but with different Privilege_ID.
            --Keep the row with the least privilege.
            SELECT SecurityRole_ID, MemberType_ID, ID, MIN(Privilege_ID) AS Privilege_ID,
                   -- Average, Divide, and Multiply each access permission type so that the permission will persist only if all roles have that permission on the member.
                   CONVERT(TINYINT,
                       AVG(AccessPermission & 0x1) / CAST(0x1 AS TINYINT) * CAST(0x1 AS TINYINT) +
                       AVG(AccessPermission & 0x2) / CAST(0x2 AS TINYINT) * CAST(0x2 AS TINYINT) +
                       AVG(AccessPermission & 0x4) / CAST(0x4 AS TINYINT) * CAST(0x4 AS TINYINT)) AS AccessPermission
            FROM #map
            GROUP BY SecurityRole_ID, MemberType_ID, ID
        )
        INSERT #effectivePermissions (MemberType_ID, [User_ID], ID, AccessPermission)
        SELECT
            X.MemberType_ID,
            R.[User_ID],
            X.ID,
            CONVERT(TINYINT,
                MAX(X.AccessPermission & 0x1) +
                MAX(X.AccessPermission & 0x2) +
                MAX(X.AccessPermission & 0x4)) AS AccessPermission
        FROM dedupByRoleCte X
        INNER JOIN mdm.[viw_SYSTEM_SECURITY_USER_ROLE] R
        ON X.SecurityRole_ID = R.Role_ID
        -- Join with #userIds to exclude non-specified users. This was already done above to filter #assignments, but needs to be done again to exclude non-specified users that belong to the same groups as specified users
        INNER JOIN #userIds AS uids
        ON uids.ID = R.[User_ID]
        GROUP BY X.MemberType_ID, R.[User_ID], X.ID
        HAVING MIN(X.Privilege_ID) <> 1 -- Deny
    END

    PRINT CONCAT(SYSDATETIME(), N': INSERT INTO #effectivePermissions, elapsed time: ', DATEDIFF(MS, @StartTime, SYSDATETIME()) / 1000.0, N' sec');
    SET @StartTime = SYSDATETIME()

    DROP TABLE #map;

    PRINT CONCAT(SYSDATETIME(), N': DROP #map, elapsed time: ', DATEDIFF(MS, @StartTime, SYSDATETIME()) / 1000.0, N' sec');
    SET @StartTime = SYSDATETIME()
    
    --SELECT @MapCount = COUNT(*) FROM #effectivePermissions;
    --PRINT CONCAT(N'@#effectivePermissions row count after de-duplication: ', COALESCE(@MapCount, N'NULL'));

    --ALWAYS do the next step, even if #effectivePermissions is empty. An empty #effectivePermissions means that
    --there is no security anymore, so any existing _MS rows should be deleted.
    --MERGE the #effectivePermissions table into the final _MS member table. Since the staging table
    --will contain many duplicate and overlapping hierarchies & members, use a
    --GROUPing clause to make sure that the maximum permission is granted for
    --overlapping roles. Use an indexed staging table, else a non-indexed MERGE
    --is very expensive
    SET @SQL = CONCAT(@TruncationGuard, N'
--Ensure we are using the READ COMMITTED level so that we can use SNAPSHOT functionality
SET TRANSACTION ISOLATION LEVEL READ COMMITTED;

--DECLARE @MapCount INT = 0;
--SELECT @MapCount = COUNT(*) FROM mdm.', QUOTENAME(@table_EN_MS), N' WHERE Version_ID = @Version_ID;
--PRINT CONCAT(N''MS table row count: '', COALESCE(@MapCount, N''NULL''));

-- Update the EN_MS table. There are two possible approaches:
--    1. DELETE all of the existing rows in the MS table for the specified version and INSERT all of the #effectivePermissions rows into the MS table, or
--    2. MERGE #effectivePermissions with the MS table.
-- When there are few differences between the MS table and #effectivePermissions, option #2 is *much* faster (5-8 times faster in a test scenario with 3M rows) than #1.
-- However, on a test run when all 3M rows were different, #2 was about 1.5-2.5 times slower than #1. So measure how different #effectivePermissions is from the MS table
-- to determine which approach to use.
DECLARE @DeleteCount    INT,
        @InsertCount    INT,
        @UpdateCount    INT,
        @NoChangeCount  INT;

DECLARE @StartTime DATETIME2(7) = SYSDATETIME();
WITH targetFilteredByVersion AS -- Get the rows from the MS table that pertain to the specified version
(
    SELECT ms.User_ID, ms.ID, ms.AccessPermission
    FROM mdm.', QUOTENAME(@table_EN_MS), N' ms',
    CASE @UseUserIds
    WHEN 1 THEN N'
    INNER JOIN #userIds userIds ON userIds.ID = ms.User_ID'
    END, N'
    WHERE ms.Version_ID = @Version_ID
),
sourceByMemberType AS -- Get the rows from the map that pertain to the specified memberType
(
    SELECT User_ID, ID, AccessPermission
    FROM #effectivePermissions
    WHERE MemberType_ID = ', @MemberType_Leaf, N'
)
SELECT
    @DeleteCount    = COALESCE(SUM(CASE WHEN source.User_ID IS NULL              THEN 1 ELSE 0 END), 0),
    @InsertCount    = COALESCE(SUM(CASE WHEN target.User_ID IS NULL              THEN 1 ELSE 0 END), 0),
    @UpdateCount    = COALESCE(SUM(CASE WHEN target.AccessPermission <> source.AccessPermission
                                                                                         THEN 1 ELSE 0 END), 0),
    @NoChangeCount  = COALESCE(SUM(CASE WHEN target.AccessPermission = source.AccessPermission
                                                                                         THEN 1 ELSE 0 END), 0)
FROM targetFilteredByVersion AS target
FULL JOIN sourceByMemberType AS source
ON target.User_ID = source.User_ID
    AND target.ID = source.ID;

PRINT CONCAT(SYSDATETIME(), N'': Count differences, elapsed time: '', DATEDIFF(MS, @StartTime, SYSDATETIME()) / 1000.0, N'' sec'');
PRINT CONCAT(SYSDATETIME(), N'': @DeleteCount = '', @DeleteCount);
PRINT CONCAT(SYSDATETIME(), N'': @InsertCount = '', @InsertCount);
PRINT CONCAT(SYSDATETIME(), N'': @UpdateCount = '', @UpdateCount);
PRINT CONCAT(SYSDATETIME(), N'': @NoChangeCount = '', @NoChangeCount);

DECLARE @TotalChangeCount INT = (@DeleteCount + @InsertCount + @UpdateCount);
SET @StartTime = SYSDATETIME();
IF @TotalChangeCount > 0 -- If there are no changes, then do nothing.
BEGIN
    IF @TotalChangeCount > (@NoChangeCount / 2) -- This heuristic determines which approach to use.
    BEGIN
        -- There are at least twice as many changed rows as unchanged rows, so doing DELETE-INSERT will probably be faster than doing MERGE.
        DELETE ms
        FROM mdm.', QUOTENAME(@table_EN_MS), N' ms', 
        CASE @UseUserIds
        WHEN 1 THEN N'
        INNER JOIN #userIds userIds ON userIds.ID = ms.User_ID'
        END, N'
        WHERE Version_ID = @Version_ID;

        INSERT INTO mdm.', QUOTENAME(@table_EN_MS), N'
               (Version_ID, User_ID, ID, AccessPermission)
        SELECT @Version_ID, User_ID, ID, AccessPermission
        FROM #effectivePermissions
        WHERE MemberType_ID = ', @MemberType_Leaf, N';

        PRINT CONCAT(SYSDATETIME(), N'': DELETE-INSERT elapsed time: '', DATEDIFF(MS, @StartTime, SYSDATETIME())/1000.0, N'' sec'');
    END
    ELSE
    BEGIN
        -- There are twice as many (or more) unchanged rows as changed rows, so doing MERGE will probably be faster than doing DELETE-INSERT.
        WITH targetFilteredByVersion AS -- Get the rows from the MS table that pertain to the specified version
        (
            SELECT ms.*
            FROM mdm.', QUOTENAME(@table_EN_MS), N' ms',
            CASE @UseUserIds
            WHEN 1 THEN N'
            INNER JOIN #userIds userIds ON userIds.ID = ms.User_ID'
            END, N'
            WHERE ms.Version_ID = @Version_ID
        ),
        sourceByMemberType AS -- Get the rows from the map that pertain to the specified memberType
        (
            SELECT User_ID, ID, AccessPermission
            FROM #effectivePermissions
            WHERE MemberType_ID = ', @MemberType_Leaf, N'
        )
        MERGE targetFilteredByVersion AS target
        USING sourceByMemberType AS source
        ON target.User_ID = source.User_ID AND
            -- Note that Version_ID does not need to be included in the matching criteria because two different versions of the same member will
            -- have different IDs. Thus, it is sufficient to match on ID.
            target.ID = source.ID
        WHEN MATCHED AND NOT target.AccessPermission = source.AccessPermission THEN
            UPDATE SET target.AccessPermission = source.AccessPermission
        WHEN NOT MATCHED BY TARGET THEN
            INSERT (Version_ID,  User_ID,        ID,        AccessPermission)
            VALUES (@Version_ID, source.User_ID, source.ID, source.AccessPermission)
        WHEN NOT MATCHED BY SOURCE THEN
            DELETE;

        PRINT CONCAT(SYSDATETIME(), N'': MERGE elapsed time: '', DATEDIFF(MS, @StartTime, SYSDATETIME())/1000.0, N'' sec'');
    END;
END

--Output statistics for performance & debugging reasons
PRINT CONCAT(SYSDATETIME(), N'': ', QUOTENAME(@table_EN_MS), N' rows changed: '', @TotalChangeCount);
');

    IF @table_HP_MS IS NOT NULL
    BEGIN
        SET @SQL = CONCAT(@SQL, N'
--DECLARE @MapCount INT = 0;
--SELECT @MapCount = COUNT(*) FROM mdm.', QUOTENAME(@table_HP_MS), N' WHERE Version_ID = @Version_ID;
--PRINT CONCAT(N''MS table row count: '', COALESCE(@MapCount, N''NULL''));

-- Update the HP_MS table. There are two possible approaches:
--    1. DELETE all of the existing rows in the MS table for the specified version and INSERT all of the #effectivePermissions rows into the MS table, or
--    2. MERGE #effectivePermissions with the MS table.
-- When there are few differences between the MS table and #effectivePermissions, option #2 is *much* faster (5-8 times faster in a test scenario with 3M rows) than #1.
-- However, on a test run when all 3M rows were different, #2 was about 1.5-2.5 times slower than #1. So measure how different #effectivePermissions is from the MS table
-- to determine which approach to use.

WITH targetFilteredByVersion AS -- Get the rows from the MS table that pertain to the specified version
(
    SELECT ms.User_ID, ms.ID, ms.AccessPermission
    FROM mdm.', QUOTENAME(@table_HP_MS), N' ms',
    CASE @UseUserIds
    WHEN 1 THEN N'
    INNER JOIN #userIds userIds ON userIds.ID = ms.User_ID'
    END, N'
    WHERE ms.Version_ID = @Version_ID
),
sourceByMemberType AS -- Get the rows from the map that pertain to the specified memberType
(
    SELECT User_ID, ID, AccessPermission
    FROM #effectivePermissions
    WHERE MemberType_ID = ', @MemberType_Consolidated, N'
)
SELECT
    @DeleteCount    = COALESCE(SUM(CASE WHEN source.User_ID IS NULL              THEN 1 ELSE 0 END), 0),
    @InsertCount    = COALESCE(SUM(CASE WHEN target.User_ID IS NULL              THEN 1 ELSE 0 END), 0),
    @UpdateCount    = COALESCE(SUM(CASE WHEN target.AccessPermission <> source.AccessPermission
                                                                                         THEN 1 ELSE 0 END), 0),
    @NoChangeCount  = COALESCE(SUM(CASE WHEN target.AccessPermission = source.AccessPermission
                                                                                         THEN 1 ELSE 0 END), 0)
FROM targetFilteredByVersion AS target
FULL JOIN sourceByMemberType AS source
ON target.User_ID = source.User_ID
    AND target.ID = source.ID;

PRINT CONCAT(SYSDATETIME(), N'': Count differences, elapsed time: '', DATEDIFF(MS, @StartTime, SYSDATETIME()) / 1000.0, N'' sec'');
PRINT CONCAT(SYSDATETIME(), N'': @DeleteCount = '', @DeleteCount);
PRINT CONCAT(SYSDATETIME(), N'': @InsertCount = '', @InsertCount);
PRINT CONCAT(SYSDATETIME(), N'': @UpdateCount = '', @UpdateCount);
PRINT CONCAT(SYSDATETIME(), N'': @NoChangeCount = '', @NoChangeCount);

SET @TotalChangeCount = (@DeleteCount + @InsertCount + @UpdateCount);
SET @StartTime = SYSDATETIME();
IF @TotalChangeCount > 0 -- If there are no changes, then do nothing.
BEGIN
    IF @TotalChangeCount > (@NoChangeCount / 2) -- This heuristic determines which approach to use.
    BEGIN
        -- There are at least twice as many changed rows as unchanged rows, so doing DELETE-INSERT will probably be faster than doing MERGE.
        DELETE ms
        FROM mdm.', QUOTENAME(@table_HP_MS), N' ms', 
        CASE @UseUserIds
        WHEN 1 THEN N'
        INNER JOIN #userIds userIds ON userIds.ID = ms.User_ID'
        END, N'
        WHERE Version_ID = @Version_ID;

        INSERT INTO mdm.', QUOTENAME(@table_HP_MS), N'
               (Version_ID, User_ID, ID, AccessPermission)
        SELECT @Version_ID, User_ID, ID, AccessPermission
        FROM #effectivePermissions
        WHERE MemberType_ID = ', @MemberType_Consolidated, N';

        PRINT CONCAT(SYSDATETIME(), N'': DELETE-INSERT elapsed time: '', DATEDIFF(MS, @StartTime, SYSDATETIME())/1000.0, N'' sec'');
    END
    ELSE
    BEGIN
        -- There are twice as many (or more) unchanged rows as changed rows, so doing MERGE will probably be faster than doing DELETE-INSERT.
        WITH targetFilteredByVersion AS -- Get the rows from the MS table that pertain to the specified version
        (
            SELECT ms.*
            FROM mdm.', QUOTENAME(@table_HP_MS), N' ms',
            CASE @UseUserIds
            WHEN 1 THEN N'
            INNER JOIN #userIds userIds ON userIds.ID = ms.User_ID'
            END, N'
            WHERE ms.Version_ID = @Version_ID
        ),
        sourceByMemberType AS -- Get the rows from the map that pertain to the specified memberType
        (
            SELECT User_ID, ID, AccessPermission
            FROM #effectivePermissions
            WHERE MemberType_ID = ', @MemberType_Consolidated, N'
        )
        MERGE targetFilteredByVersion AS target
        USING sourceByMemberType AS source
        ON target.User_ID = source.User_ID AND
            -- Note that Version_ID does not need to be included in the matching criteria because two different versions of the same member will
            -- have different IDs. Thus, it is sufficient to match on ID.
            target.ID = source.ID
        WHEN MATCHED AND NOT target.AccessPermission = source.AccessPermission THEN
            UPDATE SET target.AccessPermission = source.AccessPermission
        WHEN NOT MATCHED BY TARGET THEN
            INSERT (Version_ID,  User_ID,        ID,        AccessPermission)
            VALUES (@Version_ID, source.User_ID, source.ID, source.AccessPermission)
        WHEN NOT MATCHED BY SOURCE THEN
            DELETE;

        PRINT CONCAT(SYSDATETIME(), N'': MERGE elapsed time: '', DATEDIFF(MS, @StartTime, SYSDATETIME())/1000.0, N'' sec'');
    END;
END

--Output statistics for performance & debugging reasons
PRINT CONCAT(SYSDATETIME(), N'': ', QUOTENAME(@table_HP_MS), N' rows changed: '', @TotalChangeCount);
');
    END

    --PRINT @SQL;
    EXEC sp_executesql @SQL, N'@Version_ID INT, @Entity_ID INT', @Version_ID, @Entity_ID;

    --Clean up
    DROP TABLE #effectivePermissions;
    DROP TABLE #userIds;

    PRINT CONCAT(SYSDATETIME(), N': Finished creating member security items for Entity_ID: ', @Entity_ID, ' and Version_ID: ', @Version_ID, N'
');

    --Update the status of all the SRAM rows we have used, to flag that they have been used in
    --at least one processing operation. This flag does not signify that the processing is
    --complete and/or up to date, it just states that this has happened once.
    UPDATE sram SET
        IsInitialized = 1
    FROM mdm.tblSecurityRoleAccessMember AS sram
    INNER JOIN #assignments AS asg ON sram.ID = asg.SRAM_ID
    WHERE asg.IsProcessed = 1;

    SET NOCOUNT OFF;
END; --proc