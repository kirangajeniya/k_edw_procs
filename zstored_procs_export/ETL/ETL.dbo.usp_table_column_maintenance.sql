-- Database: ETL
-- Schema: dbo
-- Procedure: usp_table_column_maintenance


CREATE PROCEDURE [dbo].[usp_table_column_maintenance]
	-- Add the parameters for the stored procedure here
	@ps_database NVARCHAR(50),
	@ps_schema NVARCHAR(50),
	@ps_table NVARCHAR(75),
	@ps_column NVARCHAR(75),
	@ps_datatype NVARCHAR(75),
	@ps_activity NVARCHAR(4)
AS
BEGIN

	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

	DECLARE @vi_rc INT = 0
	DECLARE @vs_exists INT = 0
	DECLARE @vs_query NVARCHAR(MAX)
	DECLARE @vt_col_exists TABLE(c INT)
			
	SET @vs_query = 'SELECT 1
				FROM ' + @ps_database + '.sys.schemas s
					INNER JOIN ' + @ps_database + '.sys.tables t
						ON s.schema_id = t.schema_id
					INNER JOIN ' + @ps_database + '.sys.columns c
						ON t.object_id = c.object_id
				WHERE s.name = ''' + @ps_schema + ''''
				 + ' AND t.name = ''' + @ps_table + ''''
				 + ' AND c.name = ''' + @ps_column + ''''

	INSERT INTO @vt_col_exists EXEC sp_executesql @vs_query
	SELECT @vs_exists = c FROM @vt_col_exists
	
	SET @vs_query = 'ALTER TABLE '+ @ps_database +'.'+ @ps_schema +'.'+ @ps_table
	IF (@vs_exists = 0 AND @ps_activity = 'ADD')
	BEGIN 
		SET @vs_query = @vs_query + ' ADD ' + @ps_column + ' ' + @ps_datatype
		EXEC @vi_rc = sp_executesql @vs_query
		
	END
	ELSE IF (@vs_exists = 1 AND @ps_activity = 'DROP')
	BEGIN
		SET @vs_query = @vs_query + ' DROP COLUMN ' + @ps_column	
		EXEC @vi_rc = sp_executesql @vs_query		
	END	
	
	RETURN @vi_rc
	
END


