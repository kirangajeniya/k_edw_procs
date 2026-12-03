-- Database: MDS
-- Schema: mdm
-- Procedure: udpPerformanceQueueExecuted

/*
==============================================================================
 Copyright (c) Microsoft Corporation. All Rights Reserved.
==============================================================================
*/
CREATE PROCEDURE mdm.udpPerformanceQueueExecuted
(
    @CorrelationID UNIQUEIDENTIFIER = NULL  -- This parameter is populated from the c# layer and provides end to end traceability
)
WITH EXECUTE AS 'mds_schema_user'
AS BEGIN

    DECLARE @retryCount INT = 0;
    DECLARE @maxRetryCount INT;
    DECLARE @delayTime CHAR(8);

    DECLARE @enablePerformanceSetting INT;
	SELECT @enablePerformanceSetting = CONVERT(INT, SettingValue) FROM mdm.tblSystemSetting WHERE SettingName = 'PerformanceImprovementEnable';
	IF @enablePerformanceSetting = 0
	BEGIN
		RETURN;
	END

    SELECT @maxRetryCount = CONVERT(INT, SettingValue) FROM mdm.tblSystemSetting WHERE SettingName = 'PerformanceMaxRetryCount';
    SELECT @delayTime = CONVERT(CHAR(8), ISNULL(SettingValue, '00:00:01')) FROM mdm.tblSystemSetting WHERE SettingName = 'PerformanceDelayInterval';

    IF @maxRetryCount IS NULL OR @maxRetryCount <= 0
    BEGIN
        SET @maxRetryCount =300;
    END

    IF @delayTime IS NULL OR LEN(@delayTime) != 8
    BEGIN
        SET @delayTime ='00:00:01';
    END

    WHILE (1=1)
	BEGIN
		SELECT status, conversation_group_id, conversation_handle, service_name FROM mdm.[microsoft/mdm/queue/performance] WITH (NOLOCK);
		IF (@@ROWCOUNT =0 ) OR @retryCount = @maxRetryCount
        BEGIN
             BREAK;
        END
        WAITFOR DELAY @delayTime;
        SET @retryCount = @retryCount + 1;
	END

END --proc