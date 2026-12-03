-- Database: IBNR
-- Schema: admin
-- Procedure: spBuildPeriodTable


CREATE 
PROCEDURE admin.spBuildPeriodTable
AS 
	/*****************************************************************************
	**		Name:	admin.spBuildPeriodTable
	**		Desc:	Checks for and adds any new values for IBNR mapping tables and creats keys
	**	 			
	** 
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**      2017-03-07  Chris O Toole   initial version 
	******************************************************************************/

	/*  exec admin.spBuildPeriodTable*/

BEGIN



----------------------------------------------------
-- PeriodTable
----------------------------------------------------
   SELECT DISTINCT PartitionKey 
   	INTO 
		#PartitionKeyTemp
	FROM 
		IBNR.dbo.IBNR_History_Direct_Detail_Key

	MERGE INTO 
		IBNR.map.PeriodTable AS PeriodTableTarget
	 USING (select PartitionKey, 
	 CAST(LEFT (CAST(partitionkey / 100 AS CHAR(6)),4) +'0'+ right(CAST(partitionkey / 100 AS CHAR(6)),2) AS INT) SUNPERIOD , 
	 LEFT (CAST(partitionkey / 100 AS CHAR(6)),4) +'/'+ right(CAST(partitionkey / 100 AS CHAR(6)),2) AS Period 
	 FROM #PartitionKeyTemp ) PartitionKeyTempSRC
		ON PartitionKeyTempSRC.PartitionKey = PeriodTableTarget.PartitionKey
	 WHEN NOT MATCHED THEN 
		INSERT VALUES(PartitionKeyTempSRC.PartitionKey,PartitionKeyTempSRC.SUNPERIOD,PartitionKeyTempSRC.Period)
		OUTPUT GETDATE(),'PeriodTable',Inserted.PartitionKey, Inserted.SUNPERIOD,Inserted.Period,NULL INTO IBNR.map.LastMergedData; 

END
