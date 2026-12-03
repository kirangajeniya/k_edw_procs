-- Database: EDW_PREPROD
-- Schema: rekey
-- Procedure: usp_ProcessLog


CREATE PROC rekey.usp_ProcessLog
	 @ProcessType CHAR(1)
	,@ProcessName VARCHAR(50)
	,@StepName VARCHAR(256)
	,@Status VARCHAR(50)

AS
SET NOCOUNT ON;
	--DECLARE @ProcessType CHAR(1) = 'u'
	--	   ,@ProcessName VARCHAR(50) = 'Genius Rekey'
	--	   ,@StepName VARCHAR(50) = 'Backuping Up Old Genius Data'
	--	   ,@Status VARCHAR(50) = 'Completed'
BEGIN TRY
	IF (@ProcessType = 'I') --INSERT/NEW STEPS
		BEGIN
			INSERT INTO [rekey].[ProcessLog]
					   ([ProcessName]
					   ,[StepName]
					   ,[Status]
					   )
				 VALUES
					   (@ProcessName,@StepName,@Status)
		END
	ELSE IF (@ProcessType = 'U')
		BEGIN
			UPDATE [rekey].[ProcessLog] SET [Status] = @Status, EndTime = GETDATE() WHERE [ProcessName] = @ProcessName AND [StepName] = @StepName
		END
END TRY
BEGIN CATCH
	SELECT ERROR_MESSAGE()
END CATCH