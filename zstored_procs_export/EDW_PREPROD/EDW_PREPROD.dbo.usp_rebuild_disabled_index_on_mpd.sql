-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_rebuild_disabled_index_on_mpd


Create PROCEDURE [dbo].[usp_rebuild_disabled_index_on_mpd]
AS

DECLARE @sql VARCHAR(2000)
DECLARE @index_name VARCHAR(150)
DECLARE @i INT
DECLARE @max_i INT

IF  OBJECT_ID('tempdb..#index_temp') IS NOT NULL 
DROP TABLE #index_temp

	
SELECT id=IDENTITY (INT, 1,1),
    
    I.name Idex_Name,
	T.name Table_Name,
	SCHEMA_NAME(T.[schema_id]) Schema_Name,
 	IS_disabled
INTO #index_temp
FROM sys.indexes AS I INNER JOIN sys.tables AS T
    ON I.[object_id] = T.[object_id]
WHERE
        I.type_desc <> N'HEAP'
	AND T.name = 'MAP_POLICY_DIRECT'
	AND I.name NOT LIKE '%Name of Missing Index, sysname%'
	AND IS_disabled = 1
 SELECT @@ROWCOUNT

 IF   @@ROWCOUNT <> 0
 BEGIN
	SET @i = 1
	SET @max_i = (SELECT MAX(id) FROM #index_temp)

	WHILE (@i <= @max_i)
	BEGIN
		SELECT @index_name = Idex_Name
		FROM #index_temp
		WHERE ID = @i

		SET @SQL = 'ALTER INDEX ' + @index_name + ' ON EDW_PREPROD.dbo.MAP_POLICY_DIRECT REBUILD WITH (SORT_IN_TEMPDB = ON, ONLINE = OFF, ALLOW_ROW_LOCKS = ON, ALLOW_PAGE_LOCKS = ON, FILLFACTOR = 80,MAXDOP = 8)'

		--SELECT @SQL
		EXEC (@SQL)

		SET @i = @i +1

	END
 END

