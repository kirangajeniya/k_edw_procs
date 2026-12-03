-- Database: EIOPA
-- Schema: amlg
-- Procedure: spGenerateAuditInfo


CREATE PROCEDURE [amlg].[spGenerateAuditInfo]
	(
		@vchAuditType VARCHAR(255),
		@intEtlLogId INT,
		@intAuditKey INT = NULL OUTPUT,
		@vchProcName VARCHAR(255) = NULL
	)
AS

INSERT INTO [amlg].[dimAudit]
           (
				[AuditTypeKey],
				[AuditDescription],
				[EtlLogId],
				[InsertDatetime],
				[IsLatest]
			)
SELECT	AuditTypeKey,
		ISNULL(@vchProcName, AuditTypeName + ' : ' + CONVERT(VARCHAR(255), GETDATE(), 112)),
		@intEtlLogId,
        GETDATE(),
        1
FROM	[amlg].[dimAuditType] at 
WHERE	at.AuditTypeName = @vchAuditType

SET @intAuditKey = SCOPE_IDENTITY()
