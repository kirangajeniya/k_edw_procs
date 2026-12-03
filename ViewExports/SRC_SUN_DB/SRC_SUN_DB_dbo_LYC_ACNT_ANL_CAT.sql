
CREATE VIEW [dbo].[LYC_ACNT_ANL_CAT] AS

	/*****************************************************************************
	**		Name:	dbo.LYC_ACNT_ANL_CAT
	**		Desc:	View on aw_src.sun table.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
	**	  11/01/2017  Robert Mc Gonigle  Initial creation.
	**                                   Import new Sun 6 tables.
  **                                   AccuRev #3181. INC0344531, CCB #8013.
	******************************************************************************/
SELECT [ANL_CAT_ID]
      ,[ACNT_CODE]
      ,[UPDATE_COUNT]
      ,[LAST_CHANGE_USER_ID]
      ,[LAST_CHANGE_DATETIME]
      ,[ANL_CODE]
  FROM [AW_SRC].[sun].[LYC_ACNT_ANL_CAT]

