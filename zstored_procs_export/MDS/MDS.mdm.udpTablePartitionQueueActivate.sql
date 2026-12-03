-- Database: MDS
-- Schema: mdm
-- Procedure: udpTablePartitionQueueActivate

/*
==============================================================================
 Copyright (c) Microsoft Corporation. All Rights Reserved.
==============================================================================

--Create SSB items
CREATE QUEUE [mdm].[microsoft/mdm/queue/tablepartition] WITH STATUS = ON , RETENTION = OFF  ON [PRIMARY]
CREATE SERVICE [microsoft/mdm/service/tablepartition]  AUTHORIZATION [dbo]  ON QUEUE [mdm].[microsoft/mdm/queue/tablepartition] ([microsoft/mdm/contract/tablepartition])
CREATE MESSAGE TYPE [microsoft/mdm/message/tablepartition] AUTHORIZATION [dbo] VALIDATION = WELL_FORMED_XML
CREATE CONTRACT [microsoft/mdm/contract/tablepartition] AUTHORIZATION [dbo] ([microsoft/mdm/message/tablepartition] SENT BY INITIATOR)


--Alter the queue to use the SP we just created in an activated manner
ALTER QUEUE mdm.[microsoft/mdm/queue/tablepartition]
WITH STATUS = ON , RETENTION = OFF , ACTIVATION (  STATUS = ON , PROCEDURE_NAME = [mdm].[udpTablePartitionQueueActivate] , MAX_QUEUE_READERS = 1 , EXECUTE AS CALLER  )

*/
CREATE PROCEDURE mdm.udpTablePartitionQueueActivate
/*WITH*/
AS BEGIN
    SET NOCOUNT ON;

    DECLARE
         @message_type_name sysname
        ,@handle            UNIQUEIDENTIFIER
        ,@interval          INT
        ,@body              XML;

    --Initialize variables
    SELECT @handle = NULL;

    --Load interval setting from config, and check the defaults and ranges
    SET @interval = 1800; --Protect against NULL values

    BEGIN TRANSACTION

    WAITFOR (
        RECEIVE TOP(1)
            @handle = [conversation_handle],
            @message_type_name = message_type_name,
            @body = CONVERT(XML,message_body)
        FROM mdm.[microsoft/mdm/queue/tablepartition]
    ), TIMEOUT 5000; --Always wait a constant time for any new messages

    --Got a TIMER message
    IF (@message_type_name = N'microsoft/mdm/message/tablepartition') BEGIN

        --Start a new TIMER and COMMIT the transaction before we do the real work, to avoid poisoning
        BEGIN CONVERSATION TIMER (@handle) TIMEOUT = @interval;
        COMMIT TRANSACTION;
        PRINT 'TablePartition received message';
        --Do the real work here
        DECLARE
                @Model_ID       INT,
                @Version_ID     INT;

        SET @Model_ID = @body.value('/TablePartition[1]/Model_ID[1]','int');
        SET @Version_ID = @body.value('/TablePartition[1]/Version_ID[1]','int');

        BEGIN TRANSACTION
        BEGIN TRY
            EXEC mdm.udpTablePartitionSplit @Model_ID, @Version_ID;
            COMMIT TRANSACTION
        END TRY
        BEGIN CATCH
            ROLLBACK TRANSACTION
        END CATCH
    --Got an END DIALOG message
    END ELSE IF (@message_type_name = N'http://schemas.microsoft.com/SQL/ServiceBroker/EndDialog') BEGIN

        PRINT 'TablePartition EndDialog'

    --Got ERROR message
    END ELSE IF (@message_type_name = N'http://schemas.microsoft.com/SQL/ServiceBroker/Error') BEGIN

        PRINT 'TablePartition Error'

    --Timeout or unexpected message
    END ELSE BEGIN

        COMMIT TRANSACTION;

    END; --if

    SET NOCOUNT OFF;
END --proc