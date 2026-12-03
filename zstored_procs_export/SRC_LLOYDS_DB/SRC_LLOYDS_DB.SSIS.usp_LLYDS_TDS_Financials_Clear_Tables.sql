-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_TDS_Financials_Clear_Tables






--select * from SRC_LLOYDS_DB.dbo.TDS_Financials_LLYDS



CREATE PROCEDURE [SSIS].[usp_LLYDS_TDS_Financials_Clear_Tables]
@pnETLLoadID INT

AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_TDS_Financials_Clear_Tables
* Parameters: None
*			
*  
* Purpose:	Update Lloyds finacial tables for all the new records inserted by
* the data flow task 





*              
* 
*			
* Created By: rmotiani
* Created On: 07/24/2009
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE

@vsPrintMessage NVARCHAR(2000)='',@vsSQL AS NVARCHAR(MAX),
@vnETLLoadID INT

BEGIN TRY

SET @vsPrintMessage =  'Create Reversals....'
SET @vnETLLoadID=@pnETLLoadID


/***********************
Update the inActive=0 for all the parent and reversal records
************************/

DELETE FROM SRC_LLOYDS_DB.lloyds.TDS_Financials_LLYDS WHERE ETLLoadID=@vnETLLoadID

UPDATE SRC_LLOYDS_DB.lloyds.TDS_Financials_LLYDS
SET isActive=1 WHERE  TDSFinancialsLloydsID IN (SELECT TDSFinancialsLloydsID
FROM EDW_Staging.dbo.STG_TDS_Financials_LLYDS_Reversal WHERE ETLLoadID=@vnETLLoadID)

TRUNCATE TABLE EDW_Staging.dbo.STG_TDS_Financials_LLYDS_Reversal

--TRUNCATE TABLE EDW_Staging.dbo.STG_TDS_Financials_LLYDS_Staging

END TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage
END CATCH

SET NOCOUNT OFF

END














































