-- Database: AW_STG
-- Schema: sun
-- Procedure: usp_load_STG_LOOKUP_RECOVERABLE_ADJUSTMENTS


CREATE PROCEDURE [sun].[usp_load_STG_LOOKUP_RECOVERABLE_ADJUSTMENTS]
AS
BEGIN
	
	SET NOCOUNT ON;

	DECLARE @batch_id BIGINT
	
	SELECT @batch_id = COALESCE(MAX(batch_id),0) + 1
	FROM EDW_PREPROD.dbo.LOOKUP_RECOVERABLE_ADJUSTMENTS;

	WITH policysource AS (
		SELECT PolicySource
		FROM EDW_PREPROD.dbo.LOOKUP_POLICY_SOURCE
		UNION
		SELECT 'SUN GL'
	)


	INSERT INTO AW_STG.sun.STG_LOOKUP_RECOVERABLE_ADJUSTMENTS
		([batch_id]
		,[Segment]
		,[TransactionInsurerCode]
		,[TransactionInsurerName]
		,[CededPolicyNumber]
		,[PolicySource]
		,[ParticipantCode]
		, FACorTreaty
		, PropertyCasualty
		,[AdjustmentType]
		,[Period]
		,[AmountUSD]
		,[ParticipantGroup]
		,[Participant_Name]
		,[ParticipantName]
		,[TransactionBranchCode]
		,INSURER_OID
		, InsurerName
		, BRANCH_OID
		, BranchTxnBranchName
		, BranchTxnBranch
		, Participant_OID
		, L01 
		, L06 
		, MBU)
	SELECT @batch_id
		, [Segment]
		,[TransactionInsurerCode]
		,[TransactionInsurerName]
		,[CededPolicyNumber]
		,COALESCE([PolicySource], 'UNKNOWN')
		, CASE 
			WHEN participant.MaxBe_Id IS NULL 
				THEN '-9999' 
			ELSE [ParticipantCode] 
			END AS [ParticipantCode]
		, CASE 
			WHEN FACorTreaty != 'Treaty RI' AND FACorTreaty != 'Fac'
				THEN 'UNCODED'
				ELSE FACorTreaty
			END AS FACorTreaty
		, CASE 
				WHEN PropertyCasualty != 'Casualty' AND PropertyCasualty != 'Specialty' AND PropertyCasualty != 'Property'
				THEN 'UNCODED'
				ELSE PropertyCasualty
			END PropertyCasualty
		,[AdjustmentType]
		,[Period]
		, CASE
			WHEN RTRIM(LTRIM(recoverables.AmountUSD)) = '-' THEN 0
			ELSE CAST(recoverables.AmountUSD AS NUMERIC(38,18))
			END AS AmountUSD
		,[ParticipantGroup]
		,[Participant_Name]
		,[ParticipantName]
		,[TransactionBranchCode]
		, COALESCE(insurer.BE_ID, '22963076') AS INSURER_OID
		, COALESCE(insurer.TRANSACTION_INSURER_NAME, 'Uncoded') AS InsurerName
		, COALESCE(branch.BE_ID, '19764097') AS BRANCH_OID
		, COALESCE(branch.TXN_BRCH_NAME, 'Uncoded') AS BranchTxnBranchName
		, COALESCE(branch.TXN_BRCH, '19764097') AS BranchTxnBranch
		, COALESCE (participant.MaxBe_Id, '7061534') AS Participant_OID
		, L01 
		, L06 
		, MBU
		FROM [AW_SRC].[sun].[LOOKUP_RECOVERABLE_ADJUSTMENTS] recoverables
		LEFT JOIN AW_STG.dbo.vw_lookup_insurer insurer ON recoverables.TransactionInsurerCode = insurer.TRANSACTION_INSURER_CODE COLLATE DATABASE_DEFAULT
		LEFT JOIN AW_STG.dbo.vw_lookup_branch branch ON recoverables.TransactionBranchCode = branch.TXN_BRCH_CD COLLATE DATABASE_DEFAULT
		LEFT JOIN AW_STG.dbo.vw_lookup_participant participant ON recoverables.ParticipantCode = participant.part_cd COLLATE DATABASE_DEFAULT

END

