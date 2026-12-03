-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_RECOVERABLE_ADJUSTMENTS


CREATE PROCEDURE [dbo].[usp_load_LOOKUP_RECOVERABLE_ADJUSTMENTS]
AS
BEGIN

	SET NOCOUNT ON;

	DECLARE @batchId AS INT
	DECLARE @period AS VARCHAR(255)

	SELECT   @period =MAX(Period)
			, @batchId = batch_id
    FROM     AW_STG.sun.STG_LOOKUP_RECOVERABLE_ADJUSTMENTS
	GROUP BY batch_id;

    UPDATE  EDW_PREPROD.dbo.LOOKUP_RECOVERABLE_ADJUSTMENTS
    SET     IsLatestForPeriod = 0
    WHERE   Period = ( SELECT   MAX(Period) COLLATE DATABASE_DEFAULT
                       FROM     AW_STG.sun.STG_LOOKUP_RECOVERABLE_ADJUSTMENTS
                     );
	
	INSERT INTO EDW_PREPROD.dbo.LOOKUP_RECOVERABLE_ADJUSTMENTS
	        ( batch_id,
			  insert_datetime,
			  Segment ,
	          TransactionInsurerCode ,
	          TransactionInsurerName ,
	          CededPolicyNumber ,
	          PolicySource ,
	          ParticipantCode ,
	          FACorTreaty ,
	          PropertyCasualty ,
	          AdjustmentType ,
	          Period ,
	          AmountUSD ,
	          ParticipantGroup ,
	          Participant_Name ,
	          ParticipantName ,
	          TransactionBranchCode ,
	          Insurer_OID ,
	          InsurerName ,
	          Branch_OID ,
	          BranchTxnBranch ,
	          BranchTxnBranchName ,
			  Participant_OID ,
			  L01 ,
			  L06 ,
			  MBU
	        )
	SELECT [batch_id]
		  ,[insert_datetime]
		  ,[Segment]
		  ,[TransactionInsurerCode]
		  ,[TransactionInsurerName]
		  ,[CededPolicyNumber]
		  ,[PolicySource]
		  ,[ParticipantCode]
		  ,[FACorTreaty]
		  ,[PropertyCasualty]
		  ,[AdjustmentType]
		  ,[Period]
		  ,[AmountUSD]
		  ,[ParticipantGroup]
		  ,[Participant_Name]
		  ,[ParticipantName]
		  ,[TransactionBranchCode]
		  ,[Insurer_OID]
		  ,[InsurerName]
		  ,[Branch_OID]
		  ,[BranchTxnBranch]
		  ,[BranchTxnBranchName]
		  ,[Participant_OID] 
		  , L01 
		  , L06 
		  , MBU
	  FROM [AW_STG].[sun].[STG_LOOKUP_RECOVERABLE_ADJUSTMENTS] t1
	  WHERE NOT EXISTS (SELECT 1 
						FROM EDW_PREPROD.dbo.LOOKUP_RECOVERABLE_ADJUSTMENTS 
						WHERE batch_id = t1.batch_id)


    
END

