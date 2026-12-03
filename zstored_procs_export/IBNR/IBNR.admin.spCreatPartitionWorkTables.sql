-- Database: IBNR
-- Schema: admin
-- Procedure: spCreatPartitionWorkTables


CREATE PROCEDURE admin.spCreatPartitionWorkTables 
	@AllocationSource VARCHAR(10)

	-- This proc will take the allocation source provided (ie GeniusINT)
	-- and create IN/OUT partition tables that mimic the partition template
	-- it will also copy all indexes that exist on the IBNR_History_Direct_Detail_Key
	-- as the IN/OUT tables need to have the same index structure

AS

BEGIN
SET NOCOUNT ON


SET @AllocationSource=REPLACE(@AllocationSource,' ','')

DECLARE @DestTableSchema VARCHAR(100)='work'
DECLARE @DestinationTable_IN VARCHAR(100) = 'IBNR_History_Swap_' + @AllocationSource + '_IN'
DECLARE @DestinationTable_OUT VARCHAR(100) = 'IBNR_History_Swap_' + @AllocationSource + '_OUT'


-- Go get the index list for the IBNR.dbo.IBNR_History_Direct_Key partition table
-- any indexes on this table need to be recreated on the parition swap tables being created in this process
-- if the indexes don't match the partition swap will fail
DECLARE @Schema VARCHAR(25)='dbo'									-- Current schema of the partition table
DECLARE @TableName VARCHAR(100)='IBNR_History_Direct_Detail_Key'	-- Current name of the partition table
DECLARE @ObjectName VARCHAR(126) = @Schema +'.' + @TableName		

CREATE TABLE #IndexColumns 
	(
	TempID INT NOT NULL IDENTITY(1,1),
	index_id INT,
	idx_name VARCHAR(100),
	idx_type VARCHAR(50),
	index_column_id INT,
	key_ordinal INT,
	column_id INT,
	column_name VARCHAR(100),
	is_included_column BIT,
	IncludeInIndex VARCHAR(3)
	)

INSERT INTO #IndexColumns
(
	index_id ,
	idx_name,
	idx_type,
	index_column_id,
	key_ordinal, 
	column_id,
	column_name,
	is_included_column,
	IncludeInIndex
)
SELECT
	T1_Idx.index_id ,
	T1_Idx.name AS idx_name ,
	T1_Idx.type_desc AS idx_type,
	T2_IdxCol.index_column_id,
	T2_IdxCol.key_ordinal, 
	T3_Tbl_Col.column_id,
	T3_Tbl_Col.name AS column_name,
	T2_IdxCol.is_included_column,
	CASE WHEN T2_IdxCol.key_ordinal=0 AND partition_ordinal=1 THEN 'No' ELSE 'Yes' END IncludeInIndex
FROM 
	sys.indexes T1_Idx INNER JOIN
	sys.index_columns T2_IdxCol
		ON 
		T1_Idx.object_id=T2_IdxCol.object_id  AND
		T1_Idx.index_id = T2_IdxCol.index_id INNER JOIN
	sys.columns T3_Tbl_Col 
		ON 	
		T1_Idx.object_id=T3_Tbl_Col.object_id AND
		T2_IdxCol.column_id=T3_Tbl_Col.column_id
WHERE 
	T1_Idx.object_id=OBJECT_ID(@ObjectName)



DECLARE @SQL_Script NVARCHAR(4000)

-- Check if the IN/OUT tables exist and if so delete them
IF EXISTS ( SELECT  1 FROM    sys.objects WHERE   object_id = OBJECT_ID(@DestTableSchema + '.' + @DestinationTable_IN  ) AND type IN ( N'U' ))
	BEGIN
		SET @SQL_Script='DROP TABLE ' + @DestTableSchema + '.' +  @DestinationTable_IN
		EXEC sys.sp_executesql @SQL_Script							
	END

IF EXISTS ( SELECT  1 FROM    sys.objects WHERE   object_id = OBJECT_ID(@DestTableSchema + '.' + @DestinationTable_OUT  ) AND type IN ( N'U' ))
BEGIN
	SET @SQL_Script='DROP TABLE ' + @DestTableSchema + '.' + @DestinationTable_OUT
	EXEC sys.sp_executesql @SQL_Script						
END




-- Create the IN/OUT tables from the TEMPLATE table
SET @SQL_Script='SELECT * INTO ' + @DestTableSchema + '.' + @DestinationTable_IN + ' FROM IBNR.work.IBNR_History_Direct_Key_Partition_Template WHERE 1=2'
EXEC sys.sp_executesql @SQL_Script							

SET @SQL_Script='SELECT * INTO '  + @DestTableSchema + '.' + @DestinationTable_OUT + ' FROM IBNR.work.IBNR_History_Direct_Key_Partition_Template WHERE 1=2'
EXEC sys.sp_executesql @SQL_Script							


DECLARE @index_id INT
DECLARE @idx_type VARCHAR(50)
DECLARE @column_name VARCHAR(100)
DECLARE @is_included_column BIT
DECLARE @key_ordinal INT
DECLARE @IncludeInIndex VARCHAR(3)
DECLARE @IndexString NVARCHAR(2000)
DECLARE @IncludeString NVARCHAR(2000)


DECLARE rsIndex CURSOR FOR SELECT DISTINCT index_id,idx_type FROM #IndexColumns ORDER BY 1
OPEN rsIndex
FETCH NEXT FROM rsIndex INTO @index_id, @idx_type
WHILE @@FETCH_STATUS=0
	BEGIN

		SET @IndexString=''
		SET @IncludeString=''
		DECLARE rsIndexCol CURSOR FOR SELECT column_name, key_ordinal,IncludeInIndex FROM #IndexColumns WHERE index_id=@index_id AND is_included_column=0 ORDER BY 2
		OPEN rsIndexCol
		FETCH NEXT FROM rsIndexCol INTO @column_name, @key_ordinal, @IncludeInIndex
		WHILE @@FETCH_STATUS=0
			BEGIN
				IF @IncludeInIndex='Yes'
				BEGIN
					SET @IndexString=@IndexString + '[' + @column_name + '],'
				END
				FETCH NEXT FROM rsIndexCol INTO @column_name,@key_ordinal, @IncludeInIndex
			END	
		CLOSE rsIndexCol	
		DEALLOCATE rsIndexCol

		SET @IndexString='(' + LEFT(@IndexString,LEN(@IndexString)-1) + ')'  -- Remove the last comma from the index field add routine
		
		DECLARE rsIncludeCol CURSOR FOR SELECT column_name, key_ordinal FROM #IndexColumns WHERE index_id=@index_id AND is_included_column=1 ORDER BY 2
		OPEN rsIncludeCol
		FETCH NEXT FROM rsIncludeCol INTO @column_name, @key_ordinal
		WHILE @@FETCH_STATUS=0
			BEGIN
				
				SET @IncludeString=@IncludeString  + '[' + @column_name + '],'
				FETCH NEXT FROM rsIncludeCol INTO @column_name,@key_ordinal
			END	
		CLOSE rsIncludeCol	
		DEALLOCATE rsIncludeCol

		IF LEN(@IncludeString)>1
		BEGIN
			SET @IncludeString=' INCLUDE (' + LEFT(@IncludeString,LEN(@IncludeString)-1) + ')'  -- Remove the last comma from the index field add routine
		END
			
		SET @SQL_Script='CREATE ' + @idx_type + ' INDEX idx_' + @DestinationTable_IN + '_' + CAST(@index_id AS VARCHAR(3)) + ' ON ' + @DestTableSchema +'.' + @DestinationTable_IN + @IndexString + ISNULL(@IncludeString,'')
		EXEC sys.sp_executesql @SQL_Script							
		SET @SQL_Script='CREATE ' + @idx_type + ' INDEX idx_' + @DestinationTable_OUT + '_' + CAST(@index_id AS VARCHAR(3)) + ' ON ' + @DestTableSchema +'.' + @DestinationTable_OUT + @IndexString + ISNULL(@IncludeString,'')
		EXEC sys.sp_executesql @SQL_Script							
		FETCH NEXT FROM rsIndex INTO @index_id, @idx_type -- Loop to next index
	END	
	CLOSE rsIndex
	DEALLOCATE rsIndex

SET NOCOUNT OFF


END





