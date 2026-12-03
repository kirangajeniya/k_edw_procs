-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SSIS_Truncate_Tables






CREATE PROCEDURE [dbo].[usp_SSIS_Truncate_Tables]
@psTableName AS varchar(200)='',
@psDatabaseName AS varchar(50)='',
@psSchemaName AS varchar(50)='',
@psSourceName AS varchar(50)='',
@psSubjectArea AS varchar(50)='',
@psPackageName AS varchar(250)='',
@pnActive AS smallint=-1
AS

BEGIN
/**********************************************************************************************************
* SP Name: usp_SSIS_Truncate_tables
* Parameters:
*		@psTableName AS varchar(200)='',
*		@psDatabaseName AS varchar(50),
*		@psSchemaName AS varchar(50)='',
*		@psSourceName AS varchar(50)='',
*		@psSubjectArea AS varchar(50)='',
*		@psPackageName AS varchar(250)='',
*		@pnActive AS smallint=-1
*  
* Purpose:	Truncates table referred in admin.DataImportSQLTables
*              
* Example: EXEC usp_SSIS_Truncate_Tables @psDatabaseName ='SRC_TIRS_DB',@psSourceName='TIRS',@psSubjectArea='PRESTG'
* Created By: rmotiani
* Created On: 06/02/2009
* Modified by:

*********************************************************************************************************/

SET NOCOUNT ON

DECLARE @vsTableName varchar(200),
@vsDatabaseName varchar(50),
@vsSchemaName AS varchar(50),
@vsSourceName AS varchar(50),
@vsSubjectArea AS varchar(50),
@vsPackageName AS varchar(250),
@vnActive AS smallint,
@vsSQL as varchar(4000)


SELECT @vsTableName=@psTableName,
@vsDatabaseName=@psDatabaseName,
@vsSchemaName=@psSchemaName,
@vsSourceName=@psSourceName,
@vsSubjectArea=@psSubjectArea,
@vsPackageName=@psPackageName,
@vnActive=@pnActive


SET @vsSQL = 
'
DECLARE table_cursor CURSOR 
FOR SELECT tbl.TableName,tbl.DatabaseName,tbl.SchemaName 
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


--Open cursor created by above dynamic query
OPEN table_cursor
FETCH NEXT FROM table_cursor INTO @vsTableName,@vsDatabaseName,@vsSchemaName

/**************************************************************************************************************
	Loop through table names again, build string for truncating data, and execute
***************************************************************************************************************/



WHILE @@FETCH_STATUS = 0
	BEGIN
		SET @vsSQL =  'TRUNCATE TABLE @vsDatabaseName.@vsSchemaName.@vsTableName'
		SET @vsSQL=REPLACE(REPLACE(REPLACE(@vsSQL,'@vsDatabaseName',@vsDatabaseName),'@vsSchemaName',@vsSchemaName),'@vsTableName',@vsTableName)
		EXEC(@vsSQL)
		---PRINT (@vsSQL)
		FETCH NEXT FROM table_cursor INTO @vsTableName,@vsDatabaseName,@vsSchemaName
	END


CLOSE table_cursor
DEALLOCATE table_cursor

SET NOCOUNT OFF

END

