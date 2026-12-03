-- Database: ETL
-- Schema: dbo
-- Procedure: usp_SSIS_DataImport_Exception







CREATE	PROCEDURE [dbo].[usp_SSIS_DataImport_Exception]
    (
      @LogID INT,
      @Source NVARCHAR(50),
      @ProcessGroup INT,
      @PrintOnly CHAR = NULL
    )
AS --	Get rid of performance killing displays

    SET		nocount ON
    
-- Temporary line to disable extracts

     --RETURN 0

--	Declare needed variables
BEGIN TRY
    DECLARE
        @StartTime DATETIME,
        @EndTime DATETIME,
        @ReturnCode INT,
        @TableCursorReturnCode INT,
        @ColumnCursorReturnCode INT,
        @MinColumnNumber INT,
        @MaxColumnNumber INT,
        @TruncateSQL VARCHAR(500),
        @DataSQL VARCHAR(MAX),
        @RowCountSrcSQL VARCHAR(4000),
        @RowCountDestSQL VARCHAR(4000)

--	Declare cursor variables

    DECLARE
        @DatabaseName VARCHAR(50),
        @TableName VARCHAR(50),
        @LinkedServer VARCHAR(50),
        @OwnerOrSchema VARCHAR(50),
        @SourceTableName VARCHAR(200),
        @UniqueNumber TINYINT,
        @RestOfSQL VARCHAR(500),
        @ColumnName VARCHAR(50),
        @CalculatedElsewhere BIT,
        @InputSQL VARCHAR(Max),
        @ColumnNumber INT,
        @TableID INT---Added by rmotiani 03/09/2010

--	Declare table cursor

    DECLARE TableCursor CURSOR
        FOR SELECT
                T.DatabaseName, T.TableName, S.LinkedServer, S.OwnerOrSchema,
                T.SourceTableName, T.RestOfSQL,T.TableID
            FROM
                admin.DataImportSQLTables T
            INNER JOIN admin.DataImportSQLSources S
                ON T.SourceID = S.SourceID
            WHERE
                T.Active = 1
                AND T.SubjectArea = 'Extract'
                AND ( S.Name = @Source
                      OR @Source = 'ALL' )
                AND ( T.ProcessingGroup = @ProcessGroup
                      OR @Source = 'ALL' )
            ORDER BY
                T.TableName

--	Open the TableCursor

    OPEN TableCursor

--	Prime the TableCursor with the initial read

    FETCH NEXT FROM TableCursor INTO @DatabaseName, @TableName, @LinkedServer,
        @OwnerOrSchema, @SourceTableName, @RestOfSQL,@TableID


    SET @TableCursorReturnCode = @@Fetch_Status

--	Process each table

    WHILE	@TableCursorReturnCode = 0
        BEGIN

	-- Set up the truncate SQL statement

            SET @TruncateSQL = 'truncate table ' + LTRIM(RTRIM(@DatabaseName))
                + '..' + LTRIM(RTRIM(@TableName))

	-- Set up the initial portions of the SQL statement(s) to fill the table
	-- @DataSQL will always need to be filled since we will always have a primary data source

            SET @DataSQL = 'insert into ' + LTRIM(RTRIM(@DatabaseName)) + '..'
                + LTRIM(RTRIM(@TableName))
                + ' WITH (TABLOCK) SELECT * FROM OPENQUERY(' + @LinkedServer
                + ',''SELECT '


	-- Now process all of the columns for the insert statements

	-- Find the first column number (in case it is not 1)
	-- Find the last column number (in case there is a unique number column on the end of the table)
            SELECT
                @MinColumnNumber = MIN(C.ColumnOrder),
                @MaxColumnNumber = MAX(C.ColumnOrder)
            FROM
                admin.DataImportSQLColumns C
            WHERE C.TableID=@TableID
            ---Commented by rmotiani on 03/10/2010---below not required as TableID is unique
            ---INNER JOIN admin.DataImportSQLTables T
                ---ON C.TableID = T.TableID
          
            ---WHERE T.TableID=@TableID
             ---Commented by rmotiani on 03/10/2010---below not required as TableID is unique
            --T.TableName = @TableName
            --AND T.SourceID=@SourceID---added by rmotiani on 03/09/2010

	-- Declare column cursor
			
            DECLARE ColumnCursor CURSOR
                FOR SELECT
                        ColumnName, ColumnOrder, InputSQL
                    FROM
                        admin.DataImportSQLColumns C
                    ---INNER JOIN admin.DataImportSQLTables T
                        --ON C.TableID = T.TableID
                    WHERE
						  C.TableID=@TableID
						  ---Commented by rmotiani on 03/10/2010---below not required as TableID is unique
                        --T.TableName = @TableName
                        --AND T.DatabaseName = @DatabaseName
                        ---AND T.SourceID=@SourceID---added by rmotiani on 03/09/2010
                    ORDER BY
                        ColumnOrder

	-- Open the ColumnCursor

            OPEN ColumnCursor

	-- Prime the ColumnCursor with the initial read

            FETCH NEXT FROM ColumnCursor INTO @ColumnName, @ColumnNumber,
                @InputSQL

            SET @ColumnCursorReturnCode = @@Fetch_Status

            WHILE	@ColumnCursorReturnCode = 0
                BEGIN

		-- Set up the primary SQL Statement
	
		-- Comma before the column name if needed
                    SET @DataSQL = CASE WHEN @ColumnNumber <> @MinColumnNumber
                                        THEN @DataSQL + ','
                                        ELSE @DataSQL
                                   END

		-- Value for the column
                    SET @DataSQL = CASE WHEN @MaxColumnNumber = @ColumnNumber
                                             AND ISNULL(@UniqueNumber, 0) > 0
                                        THEN @DataSQL
                                             + LTRIM(RTRIM(CONVERT(CHAR(10), @UniqueNumber)))
                                        WHEN @CalculatedElsewhere = 1
                                        THEN @DataSQL + 'null'
                                        WHEN @InputSQL <> ''
                                        THEN @DataSQL + @InputSQL
                                        ELSE @DataSQL + @ColumnName
                                   END

		-- Get the next row to process

                    FETCH NEXT FROM ColumnCursor INTO @ColumnName,
                        @ColumnNumber, @InputSQL
		
                    SET @ColumnCursorReturnCode = @@Fetch_Status

                END

	-- Finish up the sql statements to get them ready for processing

	-- Set up the From clause for the OPENQUERY Statement, not all of our sources require Schema/Owner
	
            IF @OwnerOrSchema IS NOT NULL 
                BEGIN
                    SET @DataSQL = @DataSQL + ' from ' + @OwnerOrSchema + '.'
                        + @SourceTableName
                END
            ELSE 
                BEGIN
                    SET @DataSQL = @DataSQL + ' from ' + @SourceTableName
                END 

	-- Set up any extra SQL provided or close the OPENQUERY Statement

            IF @RestOfSQL IS NOT NULL 
                BEGIN
                    SET @DataSQL = @DataSQL + ' ' + @RestOfSQL + ''')'
                END
            ELSE 
                BEGIN
                    SET @DataSQL = @DataSQL + ''')'
                END

	-- Execute the SQL statements and write entries to the process log

            IF @PrintOnly IS NULL 
                BEGIN
                    SET @StartTime = GETDATE()

                    EXEC ( @TruncateSQL )

                    SET @ReturnCode = @@Error
                    SET @EndTime = GETDATE()

                    INSERT INTO
                        audit.DataImportProcessLog
                    VALUES
                        ( @LogID, @Source, @ProcessGroup, @TableName,
                          @StartTime, @EndTime, @ReturnCode, 'Truncate' )

                    IF @ReturnCode <> 0 
                        BEGIN
                            GOTO NoTrunc
                        END
                END
            ELSE 
                BEGIN
                    PRINT ( @TruncateSQL )
                END

			-- Construct a query that gets the row count of our current table in the source system
			SET @RowCountSrcSQL = 'INSERT INTO audit.DataImportRowCount (LogID,TableName,Type,Result) SELECT ' + CONVERT(varchar,@LogID) + ' as LogID, ''' + @TableName + ''' as TableName, ''Source'' as Type, Result FROM OPENQUERY(' + @LinkedServer + ', ''SELECT COUNT(*) as Result '
			
			-- Do our craft to make sure we are setting the schema correctly
			IF @OwnerOrSchema IS NOT NULL 
                BEGIN
                    SET @RowCountSrcSQL = @RowCountSrcSQL + ' FROM ' + @OwnerOrSchema + '.' + @SourceTableName + ''')'
                END
            ELSE 
                BEGIN
                    SET @RowCountSrcSQL = @RowCountSrcSQL + ' FROM ' + @SourceTableName + ''')'
                END 

			-- Construct a query that gets the row count of our current table in after we transfered it to the destination table
			SET @RowCountDestSQL = 'INSERT INTO audit.DataImportRowCount (LogID,TableName,Type,Result) SELECT ' + CONVERT(varchar,@LogID) + ' as LogID, ''' + @TableName + ''' as TableName, ''Destination'' as Type, COUNT(*) as Result FROM ' + @DatabaseName + '..' + @TableName

			-- Actually run the process rather than printing out the SQL
            IF @PrintOnly IS NULL 
                BEGIN
			-- Set needed values and execute our crafted SQL statement
						
					-- Get the Source Row Count
					EXEC ( @RowCountSrcSQL )
					-- Get the start time for a time stamp
                    SET @StartTime = GETDATE()
                    -- Execute our import SQL
                    EXEC ( @DataSQL )
                    -- Check for an error
                    SET @ReturnCode = @@Error
                    -- Note the End Time of the import for a timestamp
                    SET @EndTime = GETDATE()
                    -- Get the Dest Row Count
                    EXEC ( @RowCountDestSQL )

					-- Log our results with a timestamp
                    INSERT INTO
                        audit.DataImportProcessLog
                    VALUES
                        ( @LogID, @Source, @ProcessGroup, @TableName,
                          @StartTime, @EndTime, @ReturnCode, 'Transfer' )
                END
            ELSE 
                BEGIN
					PRINT ( @RowCountSrcSQL )
                    --PRINT ( @DataSQL )
                    
                    SELECT @DataSQL 
                    PRINT ( @RowCountDestSQL )
                END

            NoTrunc:

			-- Get the next row to process

            CLOSE ColumnCursor
            DEALLOCATE ColumnCursor

            FETCH NEXT FROM TableCursor INTO @DatabaseName, @TableName,
                @LinkedServer, @OwnerOrSchema, @SourceTableName, @RestOfSQL,@TableID
	
            SET @TableCursorReturnCode = @@Fetch_Status

        END

-- Clean up after ourselves and close our cursor


  END TRY
  
  BEGIN CATCH
  PRINT @TableName
  END CATCH

    CLOSE TableCursor
    DEALLOCATE TableCursor
    SET			nocount OFF








