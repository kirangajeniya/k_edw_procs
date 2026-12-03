-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_TDS_Financials_Update_AccountingDate






CREATE PROCEDURE [SSIS].[usp_LLYDS_TDS_Financials_Update_AccountingDate]

---@pnETLLoadID INT

AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_STG_TDS_Financials_Update
* Parameters: None
*			
*  
* Purpose:	Update the accounting date based on lloyds month end closing





*              
* 
*			
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by:

*********************************************************************************************************/



SET NOCOUNT ON

BEGIN TRY

DECLARE 
@vsPrintMessage NVARCHAR(2000)='',
@vdtCurrentDate DATETIME,
@vsCloseDate VARCHAR(10),
@vsAccountingPeriod VARCHAR(10),
@vsAccountingDate VARCHAR(10),
@vsCurrentDate VARCHAR(10)



SELECT @vdtCurrentDate=CONVERT(DATETIME, CONVERT(VARCHAR(10), GETDATE(), 101)),
@vsCurrentDate=RIGHT(CONVERT(VARCHAR,GETDATE(),101),4) + 'M' + LEFT(CONVERT(VARCHAR,GETDATE(),101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,GETDATE(),101),4,2)
 
--GET the approaching closing and month end dates

SELECT @vsCloseDate = RIGHT(CONVERT(VARCHAR,CloseDate,101),4) + 'M' + LEFT(CONVERT(VARCHAR,CloseDate,101),2) + 'D' + SUBSTRING(CONVERT(VARCHAR,CloseDate,101),4,2)
	, @vsAccountingPeriod = REPLACE(ReportingMonth,'/','M')
	, @vsAccountingDate = REPLACE(ReportingMonth,'/','M') + 'D01' 
FROM [dbo].[tvf_GetReportingPeriodDetails] (GETDATE())

SELECT @vsCloseDate,@vsAccountingDate,@vsAccountingPeriod

/************************************************
Update the accountingperiods for the current transactions
*************************************************/


UPDATE  SRC_LLOYDS_DB.lloyds.TDS_Financials_LLYDS 
SET 
Time_AccountingDate					= CASE WHEN Time_AccountingDate >= @vsAccountingDate THEN Time_AccountingDate ELSE @vsAccountingDate END
,Time_AccountingPeriod				= CASE WHEN Time_AccountingPeriod >= @vsAccountingPeriod THEN Time_AccountingPeriod ELSE @vsAccountingPeriod END
,Time_AdjustedAccountingPeriod		= CASE WHEN Time_AdjustedAccountingPeriod >= @vsAccountingPeriod THEN Time_AdjustedAccountingPeriod ELSE @vsAccountingPeriod END
WHERE Time_EntryDate = @vsCurrentDate---can change ths to ETLLoadID




UPDATE  SRC_LLOYDS_DB.lloyds.TDS_Financials_LLYDS_RI
SET 
Time_AccountingDate					= CASE WHEN Time_AccountingDate >= @vsAccountingDate THEN Time_AccountingDate ELSE @vsAccountingDate END
,Time_AccountingPeriod				= CASE WHEN Time_AccountingPeriod >= @vsAccountingPeriod THEN Time_AccountingPeriod ELSE @vsAccountingPeriod END
,Time_AdjustedAccountingPeriod		= CASE WHEN Time_AdjustedAccountingPeriod >= @vsAccountingPeriod THEN Time_AdjustedAccountingPeriod ELSE @vsAccountingPeriod END
WHERE Time_EntryDate = @vsCurrentDate



END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END




