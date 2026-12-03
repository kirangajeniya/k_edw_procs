-- Database: SRC_SF_WRX
-- Schema: dbo
-- Procedure: SF_CheckFormulaFields


Create PROCEDURE [dbo].[SF_CheckFormulaFields]
@linked_server sysname,
@SOQLStatement nvarchar(max),
@HasFormulaField bit OUTPUT
AS

set nocount on

declare @time_now char(8)
declare @LogMessage nvarchar(max)
declare @SPName nvarchar(50)
declare @field_name nvarchar(500)
declare @table_name nvarchar(255)
declare @fromIndex int
declare @spaceIndex int
declare @soqlLength int
declare @parent_object nvarchar(255)
declare @relationship_count int
declare @cnt int
declare @sql nvarchar(max)
declare @relationshipViewName nvarchar(255)
declare @rowCount int
set @SOQLStatement = LOWER(@SOQLStatement)
set @relationshipViewName = LOWER(@linked_server) + '_relationships'
set @rowCount = 0

--Get table name out of SOQL Statement
set @soqlLength = LEN(@SOQLStatement) + 1
set @fromIndex = CHARINDEX(' from ', @SOQLStatement, 0) + 6
set @spaceIndex = CHARINDEX(' ', @SOQLStatement, @fromIndex)

if @spaceIndex > 0
Begin
	set @table_name = LOWER(SUBSTRING(@SOQLStatement, @fromIndex, @spaceIndex - @fromIndex))
End
Else
Begin
	set @table_name = LOWER(SUBSTRING(@SOQLStatement, @fromIndex, @soqlLength - @fromIndex))
End

--Create System Views for Relationships and Fields if they do not exist
set @sql = 'Select @C = Count(name) from sys.views where LOWER(name) = ' + '''' + @relationshipViewName + ''''
EXEC sp_executesql @sql, N'@C INT OUTPUT', @C = @rowCount OUTPUT

if @rowCount = 0
Begin
	begin try
		exec SF_CreateSysViews @linked_server
	end try
	begin catch
		Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
		print @time_now + ': Error occurred creating system views.'
		set @LogMessage = 'Error occurred creating system views.'
		exec SF_Logger @SPName, N'Message', @LogMessage
		RAISERROR ('--- SF_CheckFormulaFields. Operation FAILED.',16,1)
		return 1
	end catch
End

--Create Relationships Temp Table
IF object_id('tempdb..#SysRelationships') IS  NULL 
   BEGIN
	 Create Table #SysRelationships
	(ParentObject nvarchar(255) null,
	ChildObject nvarchar(255) null,
	ChildToParentRelationshipName nvarchar(255) null)  
	END

begin try
	set @sql = 'select LOWER(ParentSobjectId), 
	LOWER(ChildsObject_QualifiedApiName), 
	LOWER(Field_RelationshipName) 
	from openquery(' + @linked_server + ', ' + '''' + 'Select ParentSobjectId, 
			ChildsObject.QualifiedApiName,
			Field.RelationshipName
	from RelationshipDomain where ChildsObject.QualifiedApiName = ' + '''' + '''' + @table_name + '''' + '''' + ''')'
	Insert into #SysRelationships (ParentObject, ChildObject, ChildToParentRelationshipName)
	exec sp_executesql @sql
end try
begin catch
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Error occurred creating SysRelationships temp table.'
	set @LogMessage = 'Error occurred creating SysRelationships temp table.'
	exec SF_Logger @SPName, N'Message', @LogMessage
	RAISERROR ('--- SF_CheckFormulaFields. Operation FAILED.',16,1)
	return 1
end catch

--Create Fields Temp Table
IF object_id('tempdb..#SysFields') IS  NULL 
   BEGIN
	 Create Table #SysFields
	(ObjectName nvarchar(255) null,
	FieldName nvarchar(255) null,
	IsCalculated varchar(5) null)  
	END

begin try
	set @sql = 'Select LOWER(ObjectName), LOWER(Name), LOWER(Calculated) from ' + @linked_server + '...sys_sffields'
	Insert into #SysFields (ObjectName, FieldName, IsCalculated)
	exec sp_executesql @sql
end try
begin catch
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Error occurred creating SysFields temp table.'
	set @LogMessage = 'Error occurred creating SysFields temp table.'
	exec SF_Logger @SPName, N'Message', @LogMessage
	RAISERROR ('--- SF_CheckFormulaFields. Operation FAILED.',16,1)
	return 1
end catch

--Get Columns out of SOQL Statement
set @SOQLStatement = STUFF(@SOQLStatement, 1, 7, '')
set @SOQLStatement = LEFT(@SOQLStatement, CHARINDEX(' from ', @SOQLStatement) - 1)

set @HasFormulaField = 0

--Loop over Columns to see if it is a formula field
DECLARE CheckFieldsLoop CURSOR Local Fast_Forward FOR
    Select Data from SF_Split(LOWER(@SOQLStatement), ',', 1)
OPEN CheckFieldsLoop

While 1=1
Begin
	FETCH NEXT FROM CheckFieldsLoop into @field_name
	if @@error <> 0 or @@fetch_status <> 0 break

	--If SOQL Statement has functions, so take out function around field name
	if CHARINDEX('(', @field_name) > 0 and CHARINDEX(')', @field_name) > 0
	Begin
		declare @firstParenIndex int
		declare @lastParenIndex int
		set @firstParenIndex = CHARINDEX('(', @field_name, 0) + 1
		set @lastParenIndex = CHARINDEX(')', @field_name, @firstParenIndex)
		set @field_name = SUBSTRING(@field_name, @firstParenIndex, @lastParenIndex - @firstParenIndex)
	End

	if CHARINDEX('.', @field_name) > 0  --If relationship field, run below
	begin
		set @cnt = 1  --Set count to 1 to look for root object first in split of relationship field

		set @relationship_count = (Select Count(Id) from SF_Split(LOWER(@field_name), '.', 1))

		WHILE @cnt < @relationship_count
		BEGIN
			if @cnt = 1
			Begin
				set @parent_object = (Select Top 1 ParentObject 
										from #SysRelationships
										Where ChildObject = @table_name 
											and ChildToParentRelationshipName COLLATE DATABASE_DEFAULT = (Select Data 
																					from SF_Split(LOWER(@field_name), '.', 1) 
																					where Id = @cnt)) COLLATE DATABASE_DEFAULT
			End
			Else  --Look up and use parent object in subsequent iterations
			Begin
				set @parent_object = (Select Top 1 ParentObject 
										from #SysRelationships 
										Where ChildObject = @parent_object 
											and ChildToParentRelationshipName COLLATE DATABASE_DEFAULT = (Select Data 
																					from SF_Split(LOWER(@field_name), '.', 1) 
																					where Id = @cnt)) COLLATE DATABASE_DEFAULT
			End
			
			--Add found parent object's parents to #SysRelationships table
			if not exists (select LOWER(ChildObject) from #SysRelationships where LOWER(ChildObject) = LOWER(@parent_object))
			Begin
				begin try	
					set @sql = 'select LOWER(ParentSobjectId), 
					LOWER(ChildsObject_QualifiedApiName), 
					LOWER(Field_RelationshipName)
					from openquery(' + @linked_server + ', ' + '''' + 'Select ParentSobjectId, 
							ChildsObject.QualifiedApiName,
							Field.RelationshipName
					from RelationshipDomain where ChildsObject.QualifiedApiName = ' + '''' + '''' + @parent_object + '''' + '''' + ''')'
					Insert into #SysRelationships (ParentObject, ChildObject, ChildToParentRelationshipName)
					exec sp_executesql @sql
				end try
				begin catch
					Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
					print @time_now + ': Error occurred adding parent to SysRelationships temp table.'
					set @LogMessage = 'Error occurred adding parent to SysRelationships temp table.'
					exec SF_Logger @SPName, N'Message', @LogMessage
					RAISERROR ('--- SF_CheckFormulaFields. Operation FAILED.',16,1)
					return 1
				end catch
			End	

			SET @cnt = @cnt + 1;
		END

		set @HasFormulaField = ISNULL((Select IsCalculated 
								from #SysFields 
								where ObjectName = @parent_object 
									and FieldName COLLATE DATABASE_DEFAULT = (Select Data 
														from SF_Split(LOWER(@field_name), '.', 1) 
														where Id = @relationship_count)), 0) COLLATE DATABASE_DEFAULT
	end
	Else if @field_name = '*'  --Look up for all fields
	Begin
		If exists (Select Top 1 IsCalculated 
									from #SysFields 
									where ObjectName = @table_name
										and IsCalculated = 'True')
		Begin
			set @HasFormulaField = 1
		End
	End 
	Else  --Look up for single field
	Begin
		set @HasFormulaField = ISNULL((Select IsCalculated 
									from #SysFields 
									where ObjectName = @table_name
										and FieldName = @field_name), 0)
	End

	--If formula field, break and return true
	if @HasFormulaField = 1
	Begin
		Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
		print @time_now + ': Table contains formula fields.'
		set @LogMessage = 'Table contains formula fields.'
		exec SF_Logger @SPName, N'Message', @LogMessage
		break
	End
end

close CheckFieldsLoop
deallocate CheckFieldsLoop

set nocount off

