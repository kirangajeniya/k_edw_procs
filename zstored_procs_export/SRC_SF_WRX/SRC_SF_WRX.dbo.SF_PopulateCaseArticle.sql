-- Database: SRC_SF_WRX
-- Schema: dbo
-- Procedure: SF_PopulateCaseArticle


CREATE PROCEDURE [dbo].[SF_PopulateCaseArticle]
	@SourceLinkedServer sysname,
	@TargetLinkedServer sysname = null,
	@SourceDB nvarchar(50) = null
AS
Set NOCOUNT ON

declare @s nvarchar(1000)
declare @sql nvarchar(max)
declare @TargetDB nvarchar(50)
declare @time_now char(8)
declare @ColumnName nvarchar(1000)

print '--- Starting SF_PopulateCaseArticle' + ' ' + dbo.SF_Version()
Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
print @time_now + ': Parameters: ' + ' ' + ISNULL(@SourceLinkedServer, 'null') + ' ' + ISNULL(@TargetLinkedServer, 'null') + ' ' + ISNULL(@SourceDB, 'null')

If @SourceLinkedServer is null or @SourceLinkedServer like '%null%'
Begin
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Error: You must put in a valid Source Linked Server.' 
	goto ERR_HANDLER
end

If @TargetLinkedServer is null or @TargetLinkedServer like '%null%'
Begin
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Error: You must put in a valid Target Linked Server.' 
	goto ERR_HANDLER
end

If @SourceDB is null or @SourceDB like '%null%'
Begin
	Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
	print @time_now + ': Error: Enter a valid source database.' 
	goto ERR_HANDLER
End

set @TargetDB = QUOTENAME(DB_NAME())
set @SourceDB = QUOTENAME(@SourceDB)

--Drop CaseArticle_Load table if it exists
IF EXISTS (SELECT 1
    FROM INFORMATION_SCHEMA.TABLES
    WHERE TABLE_TYPE='BASE TABLE' 
    AND TABLE_NAME='CaseArticle_Load')
	Drop Table CaseArticle_Load

--Build CaseArticle_Load table
set @sql = 'select *, cast(' + '''' + '''' + ' as nvarchar(512)) as Error into CaseArticle_Load from ' + @SourceLinkedServer + '...CaseArticle'
Begin Try
	exec sp_executesql @sql
End Try
Begin Catch
	goto ERR_HANDLER
End Catch

--Replicate KnowledgeArticleVersion from Source
set @sql = 'exec SF_Mirror ' + '''' + @SourceLinkedServer + '''' + ', ' + '''' + 'KnowledgeArticleVersion' + '''' + ', ' + '''' + 'soap' + ''''
set @s = @SourceDB + '.dbo.sp_executesql'
Begin Try
	exec @s @sql
End Try
Begin Catch
	goto ERR_HANDLER
end Catch

--Replicate KnowledgeArticleVersion from Target into Target DB
set @sql = 'exec SF_Mirror ' + '''' + @TargetLinkedServer + '''' + ', ' + '''' + 'KnowledgeArticleVersion' + '''' + ', ' + '''' + 'soap' + ''''
set @s = @TargetDB + '.dbo.sp_executesql'
Begin Try
	exec @s @sql
End Try
Begin Catch
	goto ERR_HANDLER
end Catch

--Replicate Case from Target into Target DB
set @sql = 'exec SF_Replicate ' + '''' + @TargetLinkedServer + '''' + ', ' + '''' + 'Case' + ''''
set @s = @TargetDB + '.dbo.sp_executesql'
Begin Try
	exec @s @sql
End Try
Begin Catch
	goto ERR_HANDLER
end Catch

Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
print @time_now + ': Updating KnowledgeArticleId field with target Ids'

--Update KnowledgeArticleId field with target Ids
set @sql = 'Update ' + @TargetDB + '.dbo.CaseArticle_Load ' +
		   'Set KnowledgeArticleId = b.KnowledgeArticleId ' +
		   'From ' + @SourceDB + '.dbo.[KnowledgeArticleVersion] a, ' + @TargetDB + '.dbo.[KnowledgeArticleVersion] b, ' + @TargetDB + '.dbo.CaseArticle_Load c ' +
		   'where a.Language = b.Language and a.UrlName = b.UrlName and a.KnowledgeArticleId = c.KnowledgeArticleId'
Begin Try
	exec sp_executesql @sql
End Try
Begin Catch
	goto ERR_HANDLER
End Catch

Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
print @time_now + ': Updating CaseId field with target Ids'

--Update CaseId field with target Ids
set @sql = 'Update ' + @TargetDB + '.dbo.CaseArticle_Load ' +
		   'Set CaseId = c.Id ' +
		   'From ' + @TargetDB + '.dbo.[Case] c ' +
		   'where c.SourceId__c = ' + @TargetDB + '.dbo.CaseArticle_Load.CaseId'
Begin Try
	exec sp_executesql @sql
End Try
Begin Catch
	goto ERR_HANDLER
End Catch

Select @time_now = (select Convert(char(8),CURRENT_TIMESTAMP, 8))
print @time_now + ': Renaming ArticleVersionNumber column'

set @ColumnName = @TargetDB + '.dbo.CaseArticle_Load.ArticleVersionNumber'

Begin Try
	exec sp_rename @ColumnName, 'ArticleVN', 'Column'
End Try
Begin Catch
	goto ERR_HANDLER
End Catch

--Insert CaseArticle into target Org
Begin Try
exec SF_BulkOps 'Insert', @TargetLinkedServer, 'CaseArticle_Load'
End Try
Begin Catch
	goto ERR_HANDLER
End Catch

print '--- Ending SF_PopulateCaseArticle. Operation successful.'
return 0

ERR_HANDLER:
print('--- Ending SF_PopulateCaseArticle. Operation FAILED.')
RAISERROR ('--- Ending SF_PopulateCaseArticle. Operation FAILED.',16,1)
return 1

Set NOCOUNT OFF
