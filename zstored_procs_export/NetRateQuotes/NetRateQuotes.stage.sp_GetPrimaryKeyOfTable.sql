-- Database: NetRateQuotes
-- Schema: stage
-- Procedure: sp_GetPrimaryKeyOfTable

CREATE PROC [Stage].sp_GetPrimaryKeyOfTable
(

@TableName varchar(100),
@PrimaryKey varchar(100) output

)


AS




BEGIN

 -- 	--DECLARE @TableName varchar(100)
	----SET @TableName = 'Quote'
	DECLARE @PrimaryKeyColumnName varchar(100)
	
	-- (1) get primary key's column name given a table name
	select  @PrimaryKeyColumnName =COLUMN_NAME
	from 	INFORMATION_SCHEMA.TABLE_CONSTRAINTS pk ,
		INFORMATION_SCHEMA.KEY_COLUMN_USAGE c
	where 	pk.TABLE_NAME = @TableName
	and	CONSTRAINT_TYPE = 'PRIMARY KEY'
	and	c.TABLE_NAME = pk.TABLE_NAME
	and	c.CONSTRAINT_NAME = pk.CONSTRAINT_NAME
	
    set @PrimaryKey = @PrimaryKeyColumnName
END