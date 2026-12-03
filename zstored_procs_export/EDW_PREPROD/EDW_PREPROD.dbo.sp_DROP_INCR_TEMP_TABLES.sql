-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: sp_DROP_INCR_TEMP_TABLES


CREATE procedure [dbo].[sp_DROP_INCR_TEMP_TABLES] as

SET NOCOUNT ON

Declare	@temptbl table (RowId int identity(1,1), ItemName varchar(100), CreateDate Datetime)
Declare @tablename varchar(100)

Insert	@temptbl
Select	distinct name, crdate
FROM	sysobjects
WHERE	(upper(name) like 'TEMP_%') or
		(upper(name) like 'MAP_INCR_%' and crdate < current_timestamp - 14)


DECLARE @tables_to_be_purged_counter INT
DECLARE @loop_counter INT
DECLARE @sqlstatement varchar(100)

-- Set the @loop_counter to the total number of rows in the memory table
SET @loop_counter = ISNULL((SELECT COUNT(*) FROM @temptbl),0)
SET @tables_to_be_purged_counter = 1

PRINT 'The following ' + CAST(@loop_counter AS varchar(4)) + ' tables will be deleted.'


WHILE @loop_counter > 0 AND @tables_to_be_purged_counter <= @loop_counter
	BEGIN
	SELECT	@tablename = itemname
	FROM @temptbl 
	WHERE rowid = @tables_to_be_purged_counter

	SET @sqlstatement = ''                
	PRINT @tablename
	SET @sqlstatement = @sqlstatement + 'DROP table ' + @tablename
	EXEC (@sqlstatement)

	SET @tables_to_be_purged_counter = @tables_to_be_purged_counter + 1

    END



