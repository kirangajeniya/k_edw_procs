-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SSIS_Insert_Record_Counts_In_RecordLog





-- Stored Procedure

CREATE PROCEDURE [dbo].[usp_SSIS_Insert_Record_Counts_In_RecordLog]
@psTableName AS varchar(200)='',
@psDatabaseName AS varchar(50)='',
@psSchemaName AS varchar(50)='',
@psSourceName AS varchar(50)='',
@psSubjectArea AS varchar(50)='',
@psPackageName AS varchar(250)='',
@pnActive AS smallint=-1,
@pnETLLoadID as INT--,
---@pnErrorRecordCountFlag AS INT OUTPUT

AS

BEGIN
/**********************************************************************************************************
* SP Name: usp_SSIS_Insert_Record_Counts_In_RecordLog
* Parameters:
	INPUT
*		@psTableName AS varchar(200)='',
*		@psDatabaseName AS varchar(50),
*		@psSchemaName AS varchar(50)='',
*		@psSourceName AS varchar(50)='',
*		@psSubjectArea AS varchar(50)='',
*		@psPackageName AS varchar(250)='',
*		@pnActive AS smallint=-1
	OUTPUT @pnErrorReturnFlag
*  
* Purpose:	Populates record count of destination tables. Raises error if the tables are not loaded per threshold count in DataImportSQLTables
*              
* Example:	DECLARE @d int
*			EXEC usp_SSIS_Insert_Record_Counts_In_RecordLog @psPackageName='PKG_SRCEXTRCT_TIRS',@pnetlLoadid=1,@pnErrorRecordCountFlag = @d OUTPUT
*			PRINT @d
* 
* Created By: rmotiani
* Created On: 07/21/2009
* Modified by:

*********************************************************************************************************/

SET NOCOUNT ON


---BEGIN TRY
DECLARE @vsTableName varchar(200),
@vsDatabaseName varchar(50),
@vsSchemaName AS varchar(50),
@vsSourceName AS varchar(50),
@vsSubjectArea AS varchar(50),
@vsPackageName AS varchar(250),
@vnActive AS smallint,
@vsSQL as nvarchar(4000),
@vnETLLoadID AS INT,
@vnTableID AS SMALLINT,
@vnPackageID AS SMALLINT,
@vnRecordCountThreshold AS INT,
@vnErrorFlag AS BIT=0,
@vnRecordCountImported AS INTEGER=0

DECLARE @vtblErrorFlag TABLE (ErrorFlag INT) 

---SET @pnErrorRecordCountFlag=0


SELECT @vsTableName=@psTableName,
@vsDatabaseName=@psDatabaseName,
@vsSchemaName=@psSchemaName,
@vsSourceName=@psSourceName,
@vsSubjectArea=@psSubjectArea,
@vsPackageName=@psPackageName,
@vnETLLoadID =@pnETLLoadID,
@vnActive=@pnActive


---Clear Record lo

SET @vsSQL = 
'
DECLARE table_cursor CURSOR 
FOR SELECT tbl.TableID,tbl.PackageID,tbl.RecordCountThreshold,tbl.TableName,tbl.DatabaseName,tbl.SchemaName 
FROM ETL.admin.DataImportSQLTables tbl
INNER JOIN
admin.DataImportSQLSources src
ON tbl.SourceID=src.SourceID
INNER JOIN admin.EtlSsisPackage pkg
ON pkg.PackageID=tbl.PackageID
WHERE 1=1 
'

--AND SourceName= ''@vsSourceName'' --AND Active=1

--optional parameters
IF LEN(@vsSourceName)<> 0 SET @vsSQL=@vsSQL + ' AND src.Name=''@vsSourceName''' 
IF LEN(@vsTableName)<> 0 SET @vsSQL=@vsSQL + ' AND tbl.TableName=''@vsTableName''' 
IF LEN(@vsSchemaName) <> 0 SET @vsSQL=@vsSQL + ' AND tbl.SchemaName=''@vsSchemaName'''
IF LEN(@vsSubjectArea) <> 0 SET @vsSQL=@vsSQL + ' AND tbl.SubjectArea=''@vsSubjectArea'''
IF LEN(@vsPackageName) <> 0 SET @vsSQL=@vsSQL + ' AND pkg.PackageName=''@vsPackageName'''
IF LEN(@vsDatabaseName) <> 0 SET @vsSQL=@vsSQL + ' AND tbl.DatabaseName=''@vsDatabaseName'''
IF @vnActive <> -1 SET @vsSQL=@vsSQL + ' AND tbl.Active=@vnActive'


---feed input parameters
SET @vsSQL=


REPLACE(
REPLACE(
REPLACE(
REPLACE(
	REPLACE(
			REPLACE(
					REPLACE(@vsSQL,'@vsDatabaseName',@vsDatabaseName),
					'@vsSourceName',@vsSourceName
					),'@vsTableName',@vsTableName
			),'@vsSchemaName',@vsSchemaName
		),'@vsSubjectArea',@vsSubjectArea
),'@vnActive',@vnActive
),'@vsPackageName',@vsPackageName
)

EXEC(@vsSQL)
---PRINT @vsSQL

----TRUNCATE TABLE

IF (SELECT COUNT(DISTINCT ETLLoadID) FROM etl.audit.DataImportRecordLog) > 10
BEGIN
	TRUNCATE TABLE etl.audit.DataImportRecordLog
END


--Open cursor created by above dynamic query
OPEN table_cursor
FETCH NEXT FROM table_cursor INTO @vnTableID,@vnPackageID,@vnRecordCountThreshold,@vsTableName,@vsDatabaseName,@vsSchemaName

/**************************************************************************************************************
	Loop through table names again, build string for getting record count and execute
***************************************************************************************************************/



WHILE @@FETCH_STATUS = 0
	BEGIN
		SET @vsSQL =  'SELECT @RECORDCNT=COUNT(*) from @vsDatabaseName.@vsSchemaName.@vsTableName'
		SET @vsSQL=REPLACE(REPLACE(REPLACE(@vsSQL,'@vsDatabaseName',@vsDatabaseName),'@vsSchemaName',@vsSchemaName),'@vsTableName',@vsTableName)
		EXEC sp_executesql @vsSQL,N'@RECORDCNT int out', @vnRecordCountImported OUT
		IF  @vnRecordCountImported < @vnRecordCountThreshold SET @vnErrorFlag=1	

		BEGIN

		---Insert into Record Log
		INSERT INTO  etl.audit.DataImportRecordLog(TableID,PackageID,RecordCountThreshold,RecordCountImported,ErrorFlag,ETLLoadID,CreatedDate)
		SELECT @vnTableID,@vnPackageID,@vnRecordCountThreshold,@vnRecordCountImported,@vnErrorFlag,@vnETLLoadID,GETDATE()

		---Insert into table variable
		INSERT INTO  @vtblErrorFlag(ErrorFlag) VALUES(@vnErrorFlag)
		SET @vnErrorFlag=0
		END

		---PRINT (@vsSQL)
		FETCH NEXT FROM table_cursor INTO @vnTableID,@vnPackageID,@vnRecordCountThreshold,@vsTableName,@vsDatabaseName,@vsSchemaName
	END


	CLOSE table_cursor
	DEALLOCATE table_cursor
	---Set Output value to 1
	IF EXISTS (SELECT 1 FROM @vtblErrorFlag WHERE ErrorFlag=1) ---SET @pnErrorRecordCountFlag =1
	BEGIN
		RAISERROR('One or more tables did not load per specified threshold count',16,1)
	END

--END TRY

--BEGIN CATCH
--RAISERROR('One or more tables did not load per specified threshold count',16,1)
--END CATCH

SET NOCOUNT OFF






END



