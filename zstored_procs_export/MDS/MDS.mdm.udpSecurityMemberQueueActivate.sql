-- Database: MDS
-- Schema: mdm
-- Procedure: udpSecurityMemberQueueActivate

/*
==============================================================================
 Copyright (c) Microsoft Corporation. All Rights Reserved.
==============================================================================

    --Run this the first time to kick off the timer
    DECLARE @handle UNIQUEIDENTIFIER;
    BEGIN DIALOG CONVERSATION @handle
        FROM SERVICE [microsoft/mdm/service/securitymembertimer]
        TO SERVICE N'microsoft/mdm/service/system'
        WITH ENCRYPTION=OFF --is by default
    BEGIN CONVERSATION TIMER (@handle) TIMEOUT = 30;

    --This will disable the activation proc on the queue
    --ALTER QUEUE [mdm].[microsoft/mdm/queue/securitymember] WITH STATUS = ON , RETENTION = OFF , ACTIVATION (  STATUS = OFF , PROCEDURE_NAME = [mdm].[udpSecurityMemberQueueActivate] , MAX_QUEUE_READERS = 1 , EXECUTE AS OWNER  )
    --This will Enable the activation proc on the queue
    --ALTER QUEUE [mdm].[microsoft/mdm/queue/securitymember] WITH STATUS = ON , RETENTION = OFF , ACTIVATION (  STATUS = ON , PROCEDURE_NAME = [mdm].[udpSecurityMemberQueueActivate] , MAX_QUEUE_READERS = 1 , EXECUTE AS OWNER  )

    --truncate table mdm.tblServiceBrokerLog
    select * FROM mdm.[microsoft/mdm/queue/securitymembertimer]
    select * FROM mdm.[microsoft/mdm/queue/securitymember]

    --This will generate some actual work msgs
    Exec mdm.udpSecurityMemberQueueSave 1, 2, 4
    Exec mdm.udpSecurityMemberQueueSave 1, 2, 4
    Exec mdm.udpSecurityMemberQueueSave 1, 2, 4

    --Call this if you don't feel like waiting
    --EXEC mdm.udpSecurityMemberQueueActivate

    --Debug logging
    --CREATE TABLE tblServiceBrokerLog (Description NVARCHAR(MAX),EnterDTM DATETIME)
    select count(*) from mdm.tblServiceBrokerLog
    select top 1000 *,getdate() as CurrentTime from mdm.tblServiceBrokerLog

    --Helpful to figure out whats happening is SSSB
    select * from sys.dm_broker_activated_tasks
    select * from sys.dm_broker_connections
    select * from sys.dm_broker_forwarded_messages
    select * from sys.dm_broker_queue_monitors
*/
CREATE PROCEDURE mdm.udpSecurityMemberQueueActivate
/*WITH*/
AS BEGIN
    SET NOCOUNT ON;

    DECLARE
         @message_type_name SYSNAME
        ,@handle            UNIQUEIDENTIFIER
        ,@msghandle         UNIQUEIDENTIFIER
        ,@msgbody           XML
        ,@interval          INT
        ,@need_new          BIT
        ,@status            NVARCHAR(1000)
        ,@dialog            UNIQUEIDENTIFIER
        ,@User_ID           INT
        ,@TempVersionID     INT
        ,@TempEntityID      INT
        ,@UserIdList        mdm.IdList
        
        ,@Permission_Admin  TINYINT = 5;

    --Initialize variables
    SELECT @handle = NULL, @need_new = NULL;

    --Load interval setting from config, and check the defaults and ranges
    SELECT @interval = CAST(SettingValue AS INT) FROM mdm.tblSystemSetting WHERE SettingName = 'SecurityMemberProcessInterval';
    IF @interval IS NULL SET @interval = 120; --Protect against NULL values
    ELSE IF @interval < 10 SET @interval = 10; --Prevent negative and 'real-time' settings
    ELSE IF @interval > 86400 SET @interval = 86400; --Check at least once per day (60 x 60 x 24)

    BEGIN TRANSACTION

    WAITFOR (
        RECEIVE TOP(1)
            @handle = [conversation_handle]
            ,@message_type_name = message_type_name

        FROM mdm.[microsoft/mdm/queue/securitymembertimer]
    ), TIMEOUT 5000; --Always wait a constant time for any new messages

    --Got a TIMER message
    IF (@message_type_name = CAST(N'http://schemas.microsoft.com/SQL/ServiceBroker/DialogTimer' AS NVARCHAR(128))) BEGIN

        --Start a new TIMER and COMMIT the transaction before we do the real work, to avoid poisoning
        BEGIN CONVERSATION TIMER (@handle) TIMEOUT = @interval;
        COMMIT TRANSACTION;

        --Look into the security member queue to get the work items messages..
        --gotta do this in a loop as the receive statement will only get one conversation at a time
        DECLARE @messages TABLE(handle UNIQUEIDENTIFIER,message_type_name NVARCHAR(256),message_body VARBINARY(MAX)) ;
        WHILE EXISTS(SELECT 1 FROM mdm.[microsoft/mdm/queue/securitymember])
        BEGIN
            --INSERT INTO mdm.tblServiceBrokerLog SELECT 'udpSecurityMemberQueueActivate: Getting item from queue',GETDATE();
            RECEIVE [conversation_handle]
                ,message_type_name
                ,message_body
            FROM mdm.[microsoft/mdm/queue/securitymember]
            INTO @messages
        END; --while

        --Loop through the work item messages and create table with all distinct version/entity combinations
        DECLARE @workitems TABLE([User_ID] INT, VersionID INT,EntityID INT);
        WITH cte AS (SELECT CONVERT(XML, message_body) AS msg FROM @messages)
        INSERT INTO @workitems([User_ID], VersionID, EntityID)
        SELECT DISTINCT
            msg.value('/SecurityMemberCriteria[1]/User_ID[1]','int') AS [User_ID],
            msg.value('/SecurityMemberCriteria[1]/Version_ID[1]','int') AS Version_ID,
            msg.value('/SecurityMemberCriteria[1]/Entity_ID[1]','int') AS Entity_ID
        FROM cte;

        DELETE FROM @messages; --We are finished working with it

        --Loop through the @workitems table and call the process sproc
        WHILE EXISTS(SELECT 0 FROM @workitems)
        BEGIN
            BEGIN TRANSACTION

            BEGIN TRY
                SELECT TOP 1
                     @TempVersionID = VersionID
                    ,@TempEntityID = EntityID
                FROM @workitems
                ORDER BY VersionID, EntityID;

                -- Get all user IDs that apply to the current version and entity.
                DELETE FROM @UserIdList;

                IF NOT EXISTS(
                    SELECT 1
                    FROM @workitems 
                    WHERE VersionID = @TempVersionID
                        AND EntityID = @TempEntityID
                        AND [User_ID] = 0 -- All users
                )
                BEGIN
                    INSERT INTO @UserIdList
                    SELECT DISTINCT w.[User_ID]
                    FROM @workitems w
                    LEFT JOIN [mdm].[viw_SYSTEM_SECURITY_USER_ENTITY] s
                    ON s.[User_ID] = w.[User_ID]
                        AND s.ID = w.EntityID
                    WHERE w.VersionID = @TempVersionID
                        AND w.EntityID = @TempEntityID
                        AND (s.AccessPermission IS NULL OR s.AccessPermission != @Permission_Admin);
                END

                --Delete from the temp table
                DELETE FROM @workitems WHERE VersionID=@TempVersionID AND EntityID=@TempEntityID;
                --Delete it at top in case of error

PRINT CONCAT(SYSDATETIME(), N': udpSecurityMemberQueueActivate - calling udpSecurityMemberProcess for @Version_ID = ', @TempVersionID, N', @Entity_ID = ', @TempEntityID);
                EXEC mdm.udpSecurityMemberProcess @Version_ID=@TempVersionID, @Entity_ID=@TempEntityID, @UserIdList=@UserIdList;

                COMMIT TRANSACTION
            END TRY
            BEGIN CATCH
                -- Get error info.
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
                PRINT @ErrorMessage;

                ROLLBACK TRANSACTION

                RETURN 1;-- Used by test code to indicate an error occurred.
            END CATCH
        END; --while
        --INSERT INTO mdm.tblServiceBrokerLog SELECT 'udpSecurityMemberQueueActivate: Finished processing all security member maps for all the combinations of version/entity',GETDATE()

    --Got an END DIALOG message
    END ELSE IF (@message_type_name = CAST(N'http://schemas.microsoft.com/SQL/ServiceBroker/EndDialog' AS NVARCHAR(128))) BEGIN
        --INSERT INTO mdm.tblServiceBrokerLog SELECT  N'udpSecurityMemberQueueActivate: end dialog',GETDATE();
        SET @need_new = 1;

    --Got ERROR message
    END ELSE IF (@message_type_name = CAST(N'http://schemas.microsoft.com/SQL/ServiceBroker/Error' AS NVARCHAR(128))) BEGIN
        --INSERT INTO mdm.tblServiceBrokerLog SELECT 'udpSecurityMemberQueueActivate: Error',GETDATE();
        SET @need_new = 1;

    --Timeout or unexpected message
    END ELSE BEGIN
        --INSERT INTO mdm.tblServiceBrokerLog SELECT 'udpSecurityMemberQueueActivate: Else: ' + CONVERT(NVARCHAR(MAX),ISNULL(@handle,'NULL')) + '-' + ISNULL(@message_type_name,'NULL'),GETDATE();
        COMMIT TRANSACTION;

    END; --if

    IF (@need_new = 1) BEGIN

        END CONVERSATION @handle;

        BEGIN DIALOG CONVERSATION @handle
            FROM SERVICE [microsoft/mdm/service/securitymembertimer]
            TO SERVICE N'microsoft/mdm/service/system'
            WITH ENCRYPTION = OFF;
        BEGIN CONVERSATION TIMER (@handle) TIMEOUT = @interval;

        COMMIT TRANSACTION;

    END; --if

    SET NOCOUNT OFF;
END; --proc