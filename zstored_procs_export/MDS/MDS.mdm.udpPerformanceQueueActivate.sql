-- Database: MDS
-- Schema: mdm
-- Procedure: udpPerformanceQueueActivate

/*
==============================================================================
 Copyright (c) Microsoft Corporation. All Rights Reserved.
==============================================================================

--Create SSB items
CREATE QUEUE [mdm].[microsoft/mdm/queue/performance] WITH STATUS = ON , RETENTION = OFF  ON [PRIMARY]
CREATE SERVICE [microsoft/mdm/service/performance]  AUTHORIZATION [dbo]  ON QUEUE [mdm].[microsoft/mdm/queue/performance] ([microsoft/mdm/contract/performance])
CREATE MESSAGE TYPE [microsoft/mdm/message/performance] AUTHORIZATION [dbo] VALIDATION = WELL_FORMED_XML
CREATE CONTRACT [microsoft/mdm/contract/performance] AUTHORIZATION [dbo] ([microsoft/mdm/message/performance] SENT BY INITIATOR)


--Alter the queue to use the SP we just created in an activated manner
ALTER QUEUE mdm.[microsoft/mdm/queue/performance]
WITH STATUS = ON , RETENTION = OFF , ACTIVATION (  STATUS = ON , PROCEDURE_NAME = [mdm].[udpPerformanceQueueActivate] , MAX_QUEUE_READERS = 1 , EXECUTE AS CALLER  )

*/
CREATE PROCEDURE mdm.udpPerformanceQueueActivate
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

	WHILE (1=1)
	BEGIN
		WAITFOR (
			RECEIVE TOP(1)
				@handle = [conversation_handle],
				@message_type_name = message_type_name,
				@body = CONVERT(XML,message_body)
			FROM mdm.[microsoft/mdm/queue/performance]
		), TIMEOUT 5000; --Always wait a constant time for any new messages
		IF (@@ROWCOUNT =0 ) BREAK;
	END

    --Got a TIMER message
    IF (@message_type_name = N'microsoft/mdm/message/performance') BEGIN

        --Start a new TIMER and COMMIT the transaction before we do the real work, to avoid poisoning
        BEGIN CONVERSATION TIMER (@handle) TIMEOUT = @interval;
        COMMIT TRANSACTION;
        PRINT 'Performace optimization received message';
        
		--Do the real work here of copying the data from original views to the temporary tables

        BEGIN TRANSACTION
        BEGIN TRY
            EXEC mdm.udpPerformanceTruncateCopy;
            END CONVERSATION @handle;
            COMMIT TRANSACTION
        END TRY
        BEGIN CATCH
            ROLLBACK TRANSACTION
        END CATCH
    --Got an END DIALOG message
    END ELSE IF (@message_type_name = N'http://schemas.microsoft.com/SQL/ServiceBroker/EndDialog') BEGIN

        PRINT 'Performance EndDialog'

    --Got ERROR message
    END ELSE IF (@message_type_name = N'http://schemas.microsoft.com/SQL/ServiceBroker/Error') BEGIN

        PRINT 'performance Error'

    --Timeout or unexpected message
    END ELSE BEGIN

        COMMIT TRANSACTION;

    END; --if

    SET NOCOUNT OFF;
END --proc