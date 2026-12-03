
CREATE VIEW [dbo].[SALFLDGEST] AS

	/*****************************************************************************
	**		Name:	dbo.SALFLDGEST
	**		Desc:	View on aw_src.sun table.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
  **	  07/22/2015  Robert Mc Gonigle  Initial creation.
	**                                   AccuRev #1566. INC0220194, CCB #5354.
	******************************************************************************/
SELECT
 [ACCNT_CODE]
      ,[PERIOD]
      ,[TRANS_DATE]
      ,[JRNAL_NO]
      ,[JRNAL_LINE]
      ,[AMOUNT]
      ,[D_C]
      ,[ALLOCATION]
      ,[JRNAL_TYPE]
      ,[JRNAL_SRCE]
      ,[TREFERENCE]
      ,[DESCRIPTN]
      ,[ENTRY_DATE]
      ,[ENTRY_PRD]
      ,[DUE_DATE]
      ,[ALLOC_REF]
      ,[ALLOC_DATE]
      ,[ALLOC_PERIOD]
      ,[ASSET_IND]
      ,[ASSET_CODE]
      ,[ASSET_SUB]
      ,[CONV_CODE]
      ,[CONV_RATE]
      ,[OTHER_AMT]
      ,[OTHER_DP]
      ,[CLEARDOWN]
      ,[REVERSAL]
      ,[LOSS_GAIN]
      ,[ROUGH_FLAG]
      ,[IN_USE_FLAG]
      ,[ANAL_T0]
      ,[ANAL_T1]
      ,[ANAL_T2]
      ,[ANAL_T3]
      ,[ANAL_T4]
      ,[ANAL_T5]
      ,[ANAL_T6]
      ,[ANAL_T7]
      ,[ANAL_T8]
      ,[ANAL_T9]
      ,[POSTING_DATE]
      ,[ALLOC_IN_PROGRESS]
      ,[HOLD_REF]
      ,[HOLD_OP_ID]
	from AW_SRC.[sun].[SALFLDGEST]


