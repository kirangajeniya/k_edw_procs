
CREATE VIEW dbo.MAP_TRX_BRCH
AS
	/**********************************************************************************
	**		Name:	dbo.MAP_TRX_BRCH
	**		Desc:	Replaces Kalido table with a view on [EDW_PREPROD].[cognos].[att_txn_brch]
	**
	**		Date:			    Author:			        Description:
	**		----------		-----------		      --------------------------------------
	**		27/05/2025		Robert Mc Gonigle	  Initial creation.
	**
	**		
	**********************************************************************************/


SELECT old_be_id COLLATE Latin1_General_CI_AI AS BE_ID, TXN_BRCH_CD COLLATE Latin1_General_CI_AI AS TXN_BRCH_CD, be_name COLLATE Latin1_General_CI_AI AS TXN_BRCH_NAME
, old_be_id COLLATE Latin1_General_CI_AI AS TXN_BRCH, START_DATE, END_DATE
FROM [EDW_PREPROD].[cognos].[att_txn_brch]
WHERE end_date = '9999-12-31 00:00:00.000'



