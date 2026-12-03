
CREATE VIEW [dbo].[EUC_ANL_CODE] AS

	/*****************************************************************************
	**		Name:	dbo.EUC_ANL_CODE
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
      ,[ANL_CODE]
      ,[UPDATE_COUNT]
      ,[LAST_CHANGE_USER_ID]
      ,[LAST_CHANGE_DATETIME]
      ,[STATUS]
      ,[LOOKUP]
      ,[NAME]
      ,[DAG_CODE]
      ,[BDGT_CHECK]
      ,[BDGT_STOP]
      ,[PROHIBIT_POSTING]
      ,[NAVIGATION_OPTION]
      ,[COMBINED_BDGT_CHCK]
  FROM [AW_SRC].[sun].[EUC_ANL_CODE]

