-- Database: NetRateQuotes
-- Schema: stage
-- Procedure: sp_create_keys

CREATE proc [Stage].[sp_create_keys]
(
 @tableName varchar(100),
 @columnName varchar(100)
)
as

--declare @tableName varchar(100)
--set @tableName = 'Collision'
--declare @columnName varchar(100)
--set @columnName = 'Stage.Collision_ID'

declare @SQL varchar(500), @constraintname varchar(500)


select @constraintname = constraint_name
FROM INFORMATION_SCHEMA.CONSTRAINT_TABLE_USAGE where TABLE_NAME = @tableName and TABLE_SCHEMA = 'Stage'
and constraint_name like 'PK_%'


-- if column exists
if exists(select * FROM sys.columns 
      where Name = @columnName  and object_id = object_id(@tableName))
begin 

            -- just drop and recreate
            
            set @SQL =  
            'ALTER TABLE [Stage].['+@tableName+'] DROP CONSTRAINT ['+@constraintname+'];'
            + 'ALTER TABLE [Stage].['+@tableName+'] DROP COLUMN ['+@columnName+'];'
            + 'ALTER TABLE [Stage].['+@tableName+'] ADD  ['+@columnName+'] INT NOT NULL IDENTITY (1, 1);'
			+ ' ALTER TABLE [Stage].['+@tableName+'] ADD PRIMARY KEY CLUSTERED (	['+@columnName+'] ) '
            
            --print (@SQL)
end 

else -- if column does NOT exists
begin
   
      -- just  and recreate
      set @SQL =     'ALTER TABLE [Stage].['+@tableName+'] ADD  ['+@columnName+'] INT NOT NULL IDENTITY (1, 1);'
				+ ' ALTER TABLE [Stage].['+@tableName+'] ADD PRIMARY KEY CLUSTERED (	['+@columnName+'] ) '
            
            --print @SQL

end 

exec (@SQL)


-- add Quote_ID to table if not exists
DECLARE @SQL2 varchar(500)
if not exists(select * FROM sys.columns 
      where Name = 'Quote_ID'  and object_id = object_id(@tableName))
      -- and object_id not in (object_id('Insured'), object_id('User'), object_id('Agency')))
begin 
	 set @SQL2 =     'ALTER TABLE [Stage].['+@tableName+'] ADD  ['+'Quote_ID'+'] INT NULL;'
				
	exec (@SQL2)
end 

--add Updated Column as bit default to null
DECLARE @SQL3 varchar(500)
if not exists(select * FROM sys.columns 
      where Name = 'Updated'  and object_id = object_id(@tableName)
     )
begin 
	 set @SQL3 =     'ALTER TABLE [Stage].['+@tableName+'] ADD  ['+'Updated'+'] bit NULL;'
				
	exec (@SQL3)
end
