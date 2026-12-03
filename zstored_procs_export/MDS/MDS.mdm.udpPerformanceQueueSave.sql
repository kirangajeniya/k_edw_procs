-- Database: MDS
-- Schema: mdm
-- Procedure: udpPerformanceQueueSave

/*
This proc adds a message to the Performance queue.
It is called when ever a change has happened to any of the performance related tables

--Version3/Account - Entity example call
Exec mdm.udpPerformanceSave

select * FROM mdm.[microsoft/mdm/queue/performance]
select * FROM mdm.[microsoft/mdm/queue/performance]

*/
/*
==============================================================================
 Copyright (c) Microsoft Corporation. All Rights Reserved.
==============================================================================
*/
CREATE PROCEDURE mdm.udpPerformanceQueueSave
/*WITH*/
AS BEGIN
    SET NOCOUNT ON

    DECLARE @enablePerformanceSetting INT;
	SELECT @enablePerformanceSetting = CONVERT(INT, SettingValue) FROM mdm.tblSystemSetting WHERE SettingName = 'PerformanceImprovementEnable';
	IF @enablePerformanceSetting = 0
	BEGIN
		RETURN;
	END
    
    DECLARE @messages_conversation_group UNIQUEIDENTIFIER = CONVERT(UNIQUEIDENTIFIER, 0x2) --This is a constant.  Its used is udpSecurityMemberQueueActivate as well
    DECLARE @conversationHandle UNIQUEIDENTIFIER = mdm.udfServiceGetConversationHandle(
        N'microsoft/mdm/service/system',
        N'microsoft/mdm/service/performance');
    
    ----Start a new conversation if necessary
    IF @conversationHandle IS NULL
        BEGIN DIALOG CONVERSATION @conversationHandle
            FROM SERVICE [microsoft/mdm/service/system] 
            TO SERVICE N'microsoft/mdm/service/performance'
            ON CONTRACT [microsoft/mdm/contract/performance] 
            WITH ENCRYPTION=OFF; --is by default

    --Send the message
    SEND ON CONVERSATION @conversationHandle MESSAGE TYPE [microsoft/mdm/message/performance];

    SET NOCOUNT OFF
END --proc