-- Database: Accounting
-- Schema: AT
-- Procedure: usp_ClearSubledger_BySourcesystem

	 
	CREATE   Procedure [at].[usp_ClearSubledger_BySourcesystem] 
				 @PERIOD varchar(50)
				,@FREQUENCY INT
				,@SOURCESYSTEM VARCHAR(50)
				--@BusinessType Varchar(50)
as				


Declare @vsPrintMessage varchar(255)

----------------------------------------------------------------------------------------
--  Use this procedure to Get the Legal Entity from the 
--  dbo.SubLedger join to dbo.AccountTreatment tables. 
--  Pass in the SubjectArea 
--  It will pass back the list of Legal Entities with the file suffix appended
----------------------------------------------------------------------------------------
 

BEGIN

IF OBJECT_ID('tempdb..#ATCUSTOMIZATIONS') IS NOT NULL
BEGIN
DROP TABLE #ATCUSTOMIZATIONS
END

SELECT   ACCOUNTINGTREATMENTID,
SOURCESYSTEM  INTO #ATCUSTOMIZATIONS  FROM at.ACCOUNTINGTREATMENTCUSTOMIZATIONS

WHERE FREQUENCY = @FREQUENCY AND SOURCESYSTEM = @SOURCESYSTEM
GROUP BY  ACCOUNTINGTREATMENTID ,SOURCESYSTEM


DELETE S FROM At.SubLedger_Details S INNER JOIN #ATCUSTOMIZATIONS
  C
ON C.ACCOUNTINGTREATMENTID = S.ACCOUNTINGTREATMENTID AND C.SOURCESYSTEM = S.SOURCESYSTEM WHERE  S.PERIOD = @PERIOD
AND S.SOURCESYSTEM = @SOURCESYSTEM

DELETE S FROM At.SUBLEDGER S INNER JOIN #ATCUSTOMIZATIONS
  C
ON C.ACCOUNTINGTREATMENTID = S.ACCOUNTINGTREATMENTID AND C.SOURCESYSTEM = S.SOURCESYSTEM WHERE S.PERIOD = @PERIOD
AND S.SOURCESYSTEM = @SOURCESYSTEM


DELETE S FROM At.SUBLEDGER_sign S INNER JOIN #ATCUSTOMIZATIONS
   C
ON C.ACCOUNTINGTREATMENTID = S.ACCOUNTINGTREATMENTID AND C.SOURCESYSTEM = S.SOURCESYSTEM WHERE  S.PERIOD = @PERIOD
AND S.SOURCESYSTEM = @SOURCESYSTEM
END 
     