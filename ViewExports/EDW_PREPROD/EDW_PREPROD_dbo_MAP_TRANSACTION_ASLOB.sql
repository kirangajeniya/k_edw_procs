
CREATE VIEW dbo.MAP_TRANSACTION_ASLOB
AS
	/**********************************************************************************
	**		Name:	dbo.MAP_TRANSACTION_ASLOB
	**		Desc:	A view to be used for treaty allocation
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		12/03/2024		Tom Pickrell	initial view
	**
	**		
	**********************************************************************************/

SELECT [BE_ID]
      ,[START_DATE]
      ,[END_DATE]
      ,[TRANSACTION_ASLOB]
      ,[TRANSACTION_ASLOB_CODE]
      ,[TRANSACTION_ASLOB_NAME]
  FROM [EDW_PREPROD].[dbo].[MAP_TRANSACTION_ASLOB_EDW]


