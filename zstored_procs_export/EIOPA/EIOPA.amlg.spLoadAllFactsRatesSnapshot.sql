-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadAllFactsRatesSnapshot


CREATE PROCEDURE [amlg].[spLoadAllFactsRatesSnapshot]
	(
		@vchJurisdictionCode VARCHAR(255) = NULL,
		@intEtlLogId INT = 0,
		@intDateKey INT,
		@bitMaintainHistory BIT = 0
	)
AS

SET XACT_ABORT ON
BEGIN TRAN

IF NOT @vchJurisdictionCode IS NULL
BEGIN
	EXEC [amlg].[spSnapshotClaimDiscountFactor]		@vchJurisdictionCode=@vchJurisdictionCode,@intDateKey = @intDateKey
	EXEC [amlg].[spSnapshotPremiumDiscountFactor]	@vchJurisdictionCode=@vchJurisdictionCode,@intDateKey = @intDateKey
	EXEC [amlg].[spSnapshotEventNotInData]			@vchJurisdictionCode=@vchJurisdictionCode,@intDateKey = @intDateKey
	EXEC [amlg].[spSnapshotGlobalVariable]			@vchJurisdictionCode=@vchJurisdictionCode,@intDateKey = @intDateKey
END

COMMIT


