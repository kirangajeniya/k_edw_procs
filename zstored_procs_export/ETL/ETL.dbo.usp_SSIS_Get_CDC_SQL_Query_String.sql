-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SSIS_Get_CDC_SQL_Query_String



CREATE PROCEDURE [dbo].[usp_SSIS_Get_CDC_SQL_Query_String]
@psSourceName varchar(200),
@psSubjectArea varchar(50),
@psQueryFilter varchar(50),
@pnFullRefreshFlag BIT=0,
@pdtCDCDate AS Datetime=NULL,
@psSQL AS varchar(8000) OUTPUT

AS


BEGIN

/**********************************************************************************************************
* SP Name: usp_Get_CDC_SQL_Query_String
* Parameters:	@psQueryFilter varchar(200),
				@psSourceName varchar(200),
				@psSubjectArea varchar(50),
				@pnFullRefreshFlag BIT=0,
				@psSQL AS varchar(8000) OUTPUT,
				@psCDCDate AS Datetime
*			
*  
* Purpose: Returns SQL Source String based on the input parameters. Extracts info from admin.EtlSsisDynamicQuery
*              
* SP Name: usp_Get_CDC_SQL_Query_String
* Example: 
*			
* Created By: rmotiani
* Created On: 02/06/2009
* Modified by:

*********************************************************************************************************/


SET NOCOUNT ON

DECLARE @vsQueryFilter varchar(50),
@vsSourceName varchar(200),
@vsSubjectArea varchar(50),
@vnFullRefreshFlag BIT=0,
@vdtCDCDate AS varchar(50)='''',
@vsSQL AS varchar(8000)=''''



SELECT
@vsQueryFilter=@psQueryFilter,
@vsSourceName=@psSourceName,
@vsSubjectArea=@psSubjectArea,
@vnFullRefreshFlag=@pnFullRefreshFlag,
@vdtCDCDate=CONVERT(VARCHAR,@pdtCDCDate,120)

IF @vnFullRefreshFlag=0 SET @vsQueryFilter='CDC_' + LTRIM(RTRIM(@vsQueryFilter))---Set Query filter based on RefreshFlag



SELECT @vsSQL=QueryString 
FROM ETL.admin.EtlSsisDynamicQuery
WHERE QueryFilter=@vsQueryFilter AND SourceName=@vsSourceName AND SubjectArea=@vsSubjectArea

-----RELACE Paramater string in source query with parameters.

---print @vsSQL

SET @psSQL=REPLACE(@vsSQL,'@DateVar',@vdtCDCDate)


SET NOCOUNT OFF



END

