-- Database: SRC_SF_WRX
-- Schema: dbo
-- Procedure: SF_IsValidSFField


Create PROCEDURE [dbo].[SF_IsValidSFField]
	@table_server sysname,
	@table_name sysname,
	@field_name nvarchar(250)
AS
-- Parameters: @table_server		   - Linked Server
--			   @table_name             - Salesforce object (i.e. Account)
--			   @field_name			   - Salesforce field to validate (i.e. Id)
	   	
-- Return Code: 0 if not valid
--				1 if valid

Begin
	declare @sql nvarchar(max)
	declare @fieldname nvarchar(100)
	declare @parmlist nvarchar(4000)
	select @sql = 'Select @NAMEOUT = DeveloperName from '
	select @sql = @sql + @table_server + '...fielddefinition' + ' where' + ' EntityDefinitionId = ' + '''' + @table_name + '''' + ' And DeveloperName = ' + '''' + @field_name + ''''
	select @parmlist = '@NAMEOUT nvarchar(250) OUTPUT'
	exec sp_executesql @sql,@parmlist, @NAMEOUT=@fieldname OUTPUT
	If @fieldname is Null
		RETURN 0
	else
		RETURN 1
END
