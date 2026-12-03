-- Database: NetRateQuotes
-- Schema: stage
-- Procedure: sp_GetForeignTablesFromParent


	
	CREATE Proc [Stage].[sp_GetForeignTablesFromParent]
	(
		@ParentTableName varchar(100),
		@PrimaryKeyColName varchar(100) output,
		@ForeignTableNames varchar(8000) output
		
		
	)
	AS
	
	set nocount on
	
	--select OBJECT_NAME(object_id),* from sys.indexes where is_primary_key = 1
	
	--DECLARE @TableName varchar(100)
	--SET @TableName = 'Quote'
	DECLARE @PrimaryKeyColumnName varchar(100)
	
	-- (1) get primary key's column name given a table name
	select  @PrimaryKeyColumnName =COLUMN_NAME
	from 	INFORMATION_SCHEMA.TABLE_CONSTRAINTS pk ,
		INFORMATION_SCHEMA.KEY_COLUMN_USAGE c
	where 	pk.TABLE_NAME = @ParentTableName
	and	CONSTRAINT_TYPE = 'PRIMARY KEY'
	and	c.TABLE_NAME = pk.TABLE_NAME
	and	c.CONSTRAINT_NAME = pk.CONSTRAINT_NAME
	
	if not exists(select COLUMN_NAME
	from 	INFORMATION_SCHEMA.TABLE_CONSTRAINTS pk ,
		INFORMATION_SCHEMA.KEY_COLUMN_USAGE c
	where 	pk.TABLE_NAME = @ParentTableName
	and	CONSTRAINT_TYPE = 'PRIMARY KEY'
	and	c.TABLE_NAME = pk.TABLE_NAME
	and	c.CONSTRAINT_NAME = pk.CONSTRAINT_NAME)
		return 
		
	-- out:
	SET @PrimaryKeyColName = @PrimaryKeyColumnName
	
	
	------(3) now find all other tables where the above keys exist (all children 
	------tables based on the above key
	----select TABLE_NAME,COLUMN_NAME from INFORMATION_SCHEMA.COLUMNS
	----where COLUMN_NAME = @PrimaryKeyColumnName
	
	select t.TABLE_NAME,c.COLUMN_NAME INTO #temp FROM 
	INFORMATION_SCHEMA.COLUMNS c JOIN INFORMATION_SCHEMA.TABLES t on c.TABLE_NAME = t.TABLE_NAME
	where c.COLUMN_NAME = @PrimaryKeyColumnName
	and c.TABLE_NAME NOT IN ('Table_1', @ParentTableName)
	and t.TABLE_TYPE = 'BASE TABLE'
	and t.TABLE_SCHEMA = 'stage' and c.TABLE_SCHEMA = 'stage'

	--(3) loop through all children tables and update the foreign keys
	--using cursor 
	if not exists(select * FROM #temp)
		return
	
	DECLARE @listStr varchar(8000)

SELECT @listStr = COALESCE(@listStr+',', '') + TABLE_NAME
FROM #temp

set @ForeignTableNames = @listStr
--SELECT @listStr as List

drop table #temp
