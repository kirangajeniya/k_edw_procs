-- Database: NetRateQuotes
-- Schema: stage
-- Procedure: sp_UpdateForeignKeys


	
	CREATE Proc [Stage].[sp_UpdateForeignKeys]
	(
		@TableName varchar(100)
	)
	AS
	
	set nocount on
	
	--select OBJECT_NAME(object_id),* from sys.indexes where is_primary_key = 1
	
	--DECLARE @TableName varchar(100)
	--SET @TableName = 'Quote'
	DECLARE @PrimaryKeyColumnName varchar(100)
	DECLARE @LastKeyColumnValue varchar(100)
	
	-- (1) get primary key's column name given a table name
	select  @PrimaryKeyColumnName =COLUMN_NAME
	from 	INFORMATION_SCHEMA.TABLE_CONSTRAINTS pk ,
		INFORMATION_SCHEMA.KEY_COLUMN_USAGE c
	where 	pk.TABLE_NAME = @TableName
	and	CONSTRAINT_TYPE = 'PRIMARY KEY'
	and	c.TABLE_NAME = pk.TABLE_NAME
	and	c.CONSTRAINT_NAME = pk.CONSTRAINT_NAME
	
	if not exists(select COLUMN_NAME
	from 	INFORMATION_SCHEMA.TABLE_CONSTRAINTS pk ,
		INFORMATION_SCHEMA.KEY_COLUMN_USAGE c
	where 	pk.TABLE_NAME = @TableName
	and	CONSTRAINT_TYPE = 'PRIMARY KEY'
	and	c.TABLE_NAME = pk.TABLE_NAME
	and	c.CONSTRAINT_NAME = pk.CONSTRAINT_NAME)
		return 
	
	
	--delete Table_1 
	--DECLARE @tempTable TABLE
	--(
	--	ID int
	--)
	
	
	
	--CREATE TABLE #test (ID INT)
	
	--select * FROM @tempTable
	---- (2) get greatest value of above key column
	--SELECT TOP 1 
	
	--print 'pcn: ' +  @PrimaryKeyColumnName 
	--return
	
	
	--DECLARE @strSQL1 varchar(500)
	--	SET @strSQL1 =' INSERT INTO Table_1(ID) SELECT TOP 1 [' 
	--	+ @PrimaryKeyColumnName +
	--  '] FROM [' + @TableName  + '] order by 1 desc'
	
	
	----***test
	--print 'abc: ' + @strSQL1
	--return
	
	--exec (@strSQL1)
	
	----print 'here'
	----return

	--select @LastKeyColumnValue = ID FROM Table_1
	
	--print 'ID: ' + @LastKeyColumnValue
	--return
	 
	-- select  convert(varchar(5),@LastkeyColumnValue) AS LatestID
	
	--print convert(varchar(100,@LastKeyColumnValue)
	
	------(3) now find all other tables where the above keys exist (all children 
	------tables based on the above key
	----select TABLE_NAME,COLUMN_NAME from INFORMATION_SCHEMA.COLUMNS
	----where COLUMN_NAME = @PrimaryKeyColumnName
	
	select TABLE_NAME,COLUMN_NAME INTO #temp FROM 
	INFORMATION_SCHEMA.COLUMNS
	where COLUMN_NAME = @PrimaryKeyColumnName
	and TABLE_NAME NOT IN ('Table_1', @TableName)
	
	--(3) loop through all children tables and update the foreign keys
	--using cursor 
	if not exists(select * FROM #temp)
		return
	
	DECLARE @myTableName varchar(100)
	DECLARE @strSQL3 varchar(500)
	
	DECLARE c1 CURSOR  
	FOR SELECT TABLE_NAME FROM #temp 
	
	OPEN C1
	FETCH NEXT FROM c1
	INTO @myTableName
	WHILE @@FETCH_STATUS = 0
	BEGIN
		
		-- update data
		
		SET @strSQL3 ='UPDATE [Stage].[' + @myTableName + '] SET [' + @PrimaryKeyColumnName
		+ '] = [' +  @PrimaryKeyColumnName + '] + 1' --CONVERT(varchar(100),@LastKeyColumnValue)
		--print 'ttt: ' + (@strSQL3)
		exec (@strsQL3)
		
		FETCH NEXT FROM c1
		INTO @myTableName
	END
	
	CLOSE c1
	DEALLOCATE c1