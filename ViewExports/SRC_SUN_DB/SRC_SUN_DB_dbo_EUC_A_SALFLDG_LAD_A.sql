
CREATE VIEW [dbo].[EUC_A_SALFLDG_LAD_A] AS

	/*****************************************************************************
	**		Name:	dbo.EUC_A_SALFLDG_LAD_A
	**		Desc:	View on aw_src.sun table.
  **
	**
	**		Date:	     	Author:			       Description:
	**		----------	------------	     ---------------------------------------
	**    11/05/2016  Robert Mc Gonigle  Initial creation.
	**                                   Import new Sun 6 tables.
	**                                   AccuRev #2256. INC0283773, CCB #6849.
	******************************************************************************/
SELECT [ACCNT_CODE]
      ,[PERIOD]
      ,[TRANS_DATETIME]
      ,[JRNAL_NO]
      ,[JRNAL_LINE]
      ,[UPDATE_COUNT]
      ,[LAST_CHANGE_USER_ID]
      ,[LAST_CHANGE_DATETIME]
      ,[GNRL_DESCR_01]
      ,[GNRL_DESCR_02]
      ,[GNRL_DESCR_03]
      ,[GNRL_DESCR_04]
      ,[GNRL_DESCR_05]
      ,[GNRL_DESCR_06]
      ,[GNRL_DESCR_07]
      ,[GNRL_DESCR_08]
      ,[GNRL_DESCR_09]
      ,[GNRL_DESCR_10]
      ,[GNRL_DESCR_11]
      ,[GNRL_DESCR_12]
      ,[GNRL_DESCR_13]
      ,[GNRL_DESCR_14]
      ,[GNRL_DESCR_15]
      ,[GNRL_DESCR_16]
      ,[GNRL_DESCR_17]
      ,[GNRL_DESCR_18]
      ,[GNRL_DESCR_19]
      ,[GNRL_DESCR_20]
      ,[GNRL_1_DATETIME]
      ,[GNRL_2_DATETIME]
      ,[GNRL_3_DATETIME]
      ,[GNRL_4_DATETIME]
      ,[GNRL_5_DATETIME]
      ,[GNRL_DESCR_21]
      ,[GNRL_DESCR_22]
      ,[GNRL_DESCR_23]
      ,[GNRL_DESCR_24]
      ,[GNRL_DESCR_25]
      ,[USER_NAME]
  FROM [AW_SRC].[sun].[EUC_A_SALFLDG_LAD_A]

