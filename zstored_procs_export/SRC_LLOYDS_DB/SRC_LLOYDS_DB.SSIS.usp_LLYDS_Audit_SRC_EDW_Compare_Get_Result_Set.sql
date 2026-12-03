-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_Audit_SRC_EDW_Compare_Get_Result_Set




















CREATE PROCEDURE [SSIS].[usp_LLYDS_Audit_SRC_EDW_Compare_Get_Result_Set]

@pnETLLoadID INT=0,
@pnAuditTypeID INT=0,
@psAuditEmailSubject VARCHAR(4000) OUTPUT


AS

BEGIN

/**********************************************************************************************************
* SP Name:usp_LLYDS_Audit_SRC_EDW_Compare
* Parameters: @pnETLLoadID INT, @psAuditEmailSubject VARCHAR(4000) OUTPUT
* Purpose: Create audit results for Lloyds. This is used by the package to generate XML output
* Created By: rmotiani
* Created On: 09/24/2010
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON


DECLARE
@vsPrintMessage NVARCHAR(2000)='',
@vsServerName AS VARCHAR(250),
@vnETLLoadID INT=0,
@vnAuditTypeID INT=0,
@vdtEntryDate DATETIME=GETDATE(),
@vsRowIdentifier VARCHAR(50)




DECLARE @tblETL Table
(	
	ETLLoadID INT,
	ETLDate DATETIME

)

BEGIN TRY

/*************************
Get server name
**************************/

SELECT @vsServerName=CASE WHEN @@SERVERNAME LIKE '%NJT%' THEN 'NJ UAT'
						  WHEN @@SERVERNAME LIKE '%NJP%' THEN 'NJ PROD'
						  WHEN @@SERVERNAME LIKE '%NJC%' THEN 'NJ PROD'
						  WHEN @@SERVERNAME LIKE '%BMT%' THEN 'BM TEST'
						  WHEN @@SERVERNAME LIKE '%NJR%' THEN 'NJ DR'
					  END


SET @vnETLLoadID=@pnETLLoadID
SET @vnAuditTypeID=@pnAuditTypeID

/**************************
Generate result set
**************************/


INSERT INTO @tblETL(ETLLoadID,ETLDate)
SELECT @vnETLLoadID,@vdtEntryDate


IF @vnAuditTypeID=1
BEGIN

/*********************************
Send query in XML
**********************************/
SELECT ETL.ETLDate,ETL.ETLLoadID
,Compare.RowIdentifier
,Compare.PolicyCount
,Compare.WrittenPremiumGrossOriginalEstimated
,Compare.WrittenPremiumGrossOriginalSigned
,Compare.ClaimCount
,Compare.ClaimReserveDirectAssumed
,Compare.ClaimPaymentDirectAssumed
,Compare.Cash

FROM @tblETL ETL
JOIN SRC_LLOYDS_DB.audit.EDWSRCCompare Compare
ON ETL.ETLLoadID=Compare.ETLLoadID AND Compare.AuditTypeID=@vnAuditTypeID

FOR XML AUTO, ELEMENTS, TYPE, ROOT('Audit')

SET @psAuditEmailSubject = 'Lloyds Audit Status as of ' + Replace(convert(varchar(11),isnull(@vdtEntryDate,'1/1/1900'),106),' ','-') + ' : ' + @vsServerName


END

ELSE IF @vnAuditTypeID=2

BEGIN

SELECT ETL.ETLDate,ETL.ETLLoadID
,Compare.RowIdentifier
,Compare.WrittenPremiumGrossOriginalReportedDirectITD
,Compare.WrittenPremiumGrossOriginalReportedDirectMTD
,Compare.WrittenPremiumGrossOriginalReportedAssumedITD
,Compare.WrittenPremiumGrossOriginalReportedAssumedMTD

FROM @tblETL ETL
JOIN SRC_LLOYDS_DB.audit.EDWSRCCompare Compare
ON ETL.ETLLoadID=Compare.ETLLoadID AND Compare.AuditTypeID=@vnAuditTypeID

FOR XML AUTO, ELEMENTS, TYPE, ROOT('AuditInternal')

SET @psAuditEmailSubject = 'Lloyds Supplementary Audit Status as of ' + Replace(convert(varchar(11),isnull(@vdtEntryDate,'1/1/1900'),106),' ','-') + ' : ' + @vsServerName



END




/****************************
subject
*****************************/





END TRY

-- select count(0) from EDW_PREPROD.dbo.ATT_COV_EDWEND TRY

BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vsPrintMessage---commented for now to avoid error due to string truncation
END CATCH





SET NOCOUNT OFF

END

