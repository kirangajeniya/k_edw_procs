-- Database: ETL
-- Schema: admin
-- Procedure: usp_SSIS_DataImport_LoadTables




CREATE PROCEDURE [admin].[usp_SSIS_DataImport_LoadTables]

AS

BEGIN
/**********************************************************************************************************
* SP Name: usp_SSIS_DataImport_LoadTables
* Parameters:
* Purpose: Loads tables from admin.DataImportLoadTables to admin.DataImportLoadTables and admin.DataImportSQLColumns
		   To load tables just add these to admin.DataImportLoadTables
              
* Example:		EXEC usp_SSIS_DataImport_LoadTables
* Created By:	rmotiani
* Created On:	06/02/2009
* Modified by:

*********************************************************************************************************/

SET NOCOUNT ON

DECLARE 	
@vnSourceID TINYINT,
@vnPackageID SMALLINT,
@vsDatabaseName VARCHAR(50),
@vsTableName VARCHAR(50),
@vsSchemaName VARCHAR(50),
@vsSubjectArea VARCHAR(50),
@vnProcessingGroup AS TINYINT,
@vnTableCount AS INT=0,
@vnTableID INT



DECLARE table_cursor CURSOR 
FOR 
SELECT SourceID,PackageID,DatabaseName,TableName,SchemaName,SubjectArea,ProcessingGroup
FROM ETL.admin.DataImportLoadTables



--Open cursor created by above dynamic query
OPEN table_cursor
FETCH NEXT FROM table_cursor INTO @vnSourceID,@vnPackageID,@vsDatabaseName,@vsTableName,@vsSchemaName,@vsSubjectArea,@vnProcessingGroup
SET @vnTableCount=@vnTableCount + 1

/**************************************************************************************************************
	Loop through table names again, build string for truncating data, and execute
***************************************************************************************************************/

WHILE @@FETCH_STATUS = 0
	BEGIN
	
	SET @vnTableCount=@vnTableCount + 1
	INSERT INTO ETL.admin.DataImportSQLTables(SourceID,PackageID,SourceTableName,DatabaseName,TableName,SchemaName,SubjectArea,RecordCountThreshold,ProcessingGroup,RestOfSQL,Active)
	SELECT @vnSourceID,@vnPackageID,@vsTableName,@vsDatabaseName,@vsTableName,@vsSchemaName,@vsSubjectArea,1,1,NULL,1
	
	SET @vnTableID=@@IDENTITY---get the TableID
		
	
	--ADD Columns for the above table
	DECLARE @tblColumns TABLE(ColumnOrder int IDENTITY(1,1),ColumnName varchar(250))
	
	DELETE @tblColumns
	
	INSERT INTO @tblColumns
	EXEC(N'SELECT COLUMN_NAME FROM ' +  @vsDatabaseName + '.INFORMATION_SCHEMA.COLUMNS WHERE TABLE_NAME =' + '''' + @vsTableName + '''')

		
	INSERT INTO etl.admin.DataImportSQLColumns(TableID,ColumnName,ColumnOrder,CalculatedElsewhere,InputSQL)
	SELECT @vnTableID,ColumnName,ColumnOrder,0,NULL
	FROM @tblColumns
		
		
	FETCH NEXT FROM table_cursor INTO @vnSourceID,@vnPackageID,@vsDatabaseName,@vsTableName,@vsSchemaName,@vsSubjectArea,@vnProcessingGroup
		
		
END

CLOSE table_cursor
DEALLOCATE table_cursor

SET NOCOUNT OFF

END




