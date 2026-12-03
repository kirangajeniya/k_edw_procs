-- Database: Sandbox
-- Schema: Statistical_Reporting
-- Procedure: usp_GET_STATISTICAL_DATA_FOR_UI



CREATE   PROCEDURE [Statistical_Reporting].[usp_GET_STATISTICAL_DATA_FOR_UI]
(
    @ASLOB VARCHAR(20),
    @PRODUCT VARCHAR(20),
    @TRANSACTION_TYPE_UI VARCHAR(20),
    @QUARTERNUMBER VARCHAR(20),
    @REGULATOR VARCHAR(20),
    @EXCEPTIONTYPE VARCHAR(20),
    @policynumber VARCHAR(20),
    @COMPANY_NAME VARCHAR(20), -- This is the Referencecode now
    @StateCode VARCHAR(20), -- This is the Referencecode now
    @HeaderRow INT,
    @PageNumber INT, -- New parameter for pagination, indicates the page to be fetched
    @PageSize INT  -- New parameter for pagination, indicates the number of records per page
)

AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @SchemaName VARCHAR(100);
    DECLARE @DatabaseName VARCHAR(100);
    DECLARE @TableID INT;
    DECLARE @SQL NVARCHAR(MAX);
    DECLARE @ColumnList NVARCHAR(MAX);
	DECLARE @ColumnListHeader NVARCHAR(MAX);
	DECLARE @TableName VARCHAR(200)='[STATREPORTDATA_RAW]'
	DECLARE @ERRORTYPE nVARCHAR(255);
	DECLARE @TotalRecords INT;
    DECLARE @TotalPages INT;
    DECLARE @Offset INT = (@PageNumber - 1) * @PageSize; -- Calculate OFFSET for pagination

    IF @EXCEPTIONTYPE <> '-1'
    BEGIN
        SELECT TOP 1 @ERRORTYPE = R3.ERRORTYPE
        FROM Statistical_Reporting.VALIDATION_RULES R3
        WHERE R3.VALIDATIONRULEID = @EXCEPTIONTYPE;
    END

    -- Get schema, database, and table ID information for the provided table name
    SELECT 
        @SchemaName = [SCHEMANAME],
        @DatabaseName = [DATABASENAME],
        @TableID = [TABLEID]
    FROM 
        [Statistical_Reporting].[TABLE_INFO]
    WHERE 
        [TABLENAME] = @TableName;

    -- Check if the table exists
    IF @TableID IS NULL
    BEGIN
        RAISERROR('Table not found in TABLE_INFO.', 16, 1);
        RETURN;
    END

														
    -- Initialize column list
    SET @ColumnList = '';
	SET @ColumnListHeader=''

    -- Build column list with aliases
    
	SELECT @ColumnListHeader = STRING_AGG(
        CASE
            WHEN x.[COLUMN_DESCRIPTION] IS NOT NULL AND x.[ISACTIVE] = 1 THEN
                CONCAT(''''+x.[COLUMN_DESCRIPTION]+'''', ' AS ''', 'Column'+ColumnNumber,  '''')
            ELSE
                x.[COLUMN_NAME]
        END, ', ')
    FROM 
	(Select Cast( Row_Number() over (Order by d.[COLUMN_DISPLAY_ORDER]) as varchar) as ColumnNumber,COLUMN_NAME,COLUMN_DISPLAY_ORDER,[COLUMN_DESCRIPTION],d.ISACTIVE
       From [Statistical_Reporting].[TABLE_COLUMN] c
	   INNER JOIN [Statistical_Reporting].[TABLE_COLUMN_USER_INTERFACE_MAPPING] d ON c.[COLUMNID] = d.[COLUMNID]
    WHERE 
        c.[TABLEID] = @TableID AND c.[ISACTIVE] = 1
		AND  D.ISACTIVE=1 AND PRODUCT_TYPE=@PRODUCT --AND REGULATOR_TYPE=@REGULATOR 
	AND CASE @TRANSACTION_TYPE_UI WHEN 3 THEN PREMIUM_INDICATOR 
									 WHEN 9 THEN OUTSTANDINGLOSS_INDICATOR 
									 WHEN 11 THEN PAIDLOSS_INDICATOR END = 1 
	AND Case @ASLOB When 193 THEN NOFAULT_INDICATOR
					When 194 THEN LIABILITY_INDICATOR
					When 212 THEN PHYSICALDAMAGE_INDICATOR END = 1
	AND CASE @StateCode	When 42 THEN TX_INDICATOR
						WHEN 20 THEN MA_INDICATOR
						ELSE AOS_INDICATOR END = 1
	
	) x
	
	SELECT @ColumnList = STRING_AGG(
        CASE
            WHEN x.[COLUMN_DESCRIPTION] IS NOT NULL AND x.[ISACTIVE] = 1 THEN
                CONCAT(Case WHen DATA_TYPE='datetime' then ' CONVERT(VARCHAR,R1.['+x.[COLUMN_NAME]+'], 101) ' Else  'R1.['+x.[COLUMN_NAME]+']' End, ' AS ''', 'Column'+ColumnNumber,  '''')
            ELSE
                x.[COLUMN_NAME]
        END, ', ')
    FROM 
	(Select Cast( Row_Number() over (Order by d.[COLUMN_DISPLAY_ORDER]) as varchar) as ColumnNumber,c.DATA_TYPE, C.COLUMN_NAME,COLUMN_DISPLAY_ORDER,[COLUMN_DESCRIPTION],d.ISACTIVE
       From [Statistical_Reporting].[TABLE_COLUMN] c
    LEFT JOIN 
       [Statistical_Reporting].[TABLE_COLUMN_USER_INTERFACE_MAPPING] d ON c.[COLUMNID] = d.[COLUMNID]
    WHERE 
        c.[TABLEID] = @TableID AND c.[ISACTIVE] = 1
			AND  D.ISACTIVE=1 AND PRODUCT_TYPE=@PRODUCT --AND REGULATOR_TYPE=@REGULATOR 
			AND CASE @TRANSACTION_TYPE_UI WHEN 3 THEN PREMIUM_INDICATOR 
											 WHEN 9 THEN OUTSTANDINGLOSS_INDICATOR 
											 WHEN 11 THEN PAIDLOSS_INDICATOR END = 1 
			AND Case @ASLOB When 193 THEN NOFAULT_INDICATOR
							When 194 THEN LIABILITY_INDICATOR
							When 212 THEN PHYSICALDAMAGE_INDICATOR END = 1
			AND CASE @StateCode	When 42 THEN TX_INDICATOR
								WHEN 20 THEN MA_INDICATOR
								ELSE AOS_INDICATOR END = 1
	) x
	

    -- Construct the dynamic SQL query
    SET @SQL = N'
				SELECT 1 AS HeaderRow,'''' ID,'''' DISPLAY_POLICY_NUMBER,'''' as DisplayColor,' + @ColumnListHeader +' ';

    -- Print the SQL query (for debugging purposes)
    PRINT @SQL;

    -- Return the dynamic SQL query
   Declare @SQLHeader varchar(max)
   set @SQLHeader= @SQL
   If @HeaderRow=1 
   Begin
		EXEC (@SQL)
   End

	DECLARE @MaxColumnNumber INT;
	DECLARE @ColumnNumbers TABLE (ColumnNumber INT);

		-- Extract column numbers from the @SQL variable
		INSERT INTO @ColumnNumbers (ColumnNumber)
		SELECT 
			-- Extract numeric part from alias and handle NULL cases
			CAST(
				CASE 
					WHEN ISNUMERIC(ColumnNumber) = 1 THEN ColumnNumber
					ELSE NULL
				END AS INT
			) AS ColumnNumber
		FROM (
			-- Split the @SQL variable into separate column definitions
			SELECT 
				-- Extract numeric part from alias by removing quotes and spaces
				LTRIM(RTRIM(REPLACE(SUBSTRING(value, CHARINDEX('Column', value) + LEN('Column'), LEN(value)), '''', ''))) AS ColumnNumber
			FROM STRING_SPLIT(@ColumnList, ',')
			WHERE value LIKE '%Column%'
		) AS Aliases;


	-- Find the maximum column number
	SELECT @MaxColumnNumber = MAX(ColumnNumber) FROM @ColumnNumbers WHERE ColumnNumber IS NOT NULL;

	    -- Calculate total records matching the criteria

SET @SQL = N'
    SELECT @TotalRecords = COUNT(*)
    FROM (
        SELECT DISTINCT R1.ID
        FROM ' + @SchemaName + '.' + @TableName + ' (nolock) R1
        LEFT JOIN [Statistical_Reporting].[VALIDATION_ERROR] R2 
            ON R1.ID = R2.ID
        LEFT JOIN [Statistical_Reporting].[VALIDATION_RULES] R3 
            ON R3.VALIDATIONRULEID = R2.FAILEDVALIDATIONID
        LEFT JOIN [Statistical_Reporting].[STATIC_DATA_LOOKUP] SDL_Company
            ON R1.COMPANY_NAME = SDL_Company.REFERENCEDESCRIPTION
            AND SDL_Company.REFERENCETYPE = ''COMPANY_NUMBER''
        LEFT JOIN [Statistical_Reporting].[STATIC_DATA_LOOKUP] SDL_State
            ON R1.RISK_STATE = SDL_State.REFERENCEDESCRIPTION
            AND SDL_State.REFERENCETYPE = ''StateCode''
        WHERE
            (' + CAST(@ASLOB AS VARCHAR) + ' = ''-1'' OR R1.ASLOB = ' + CAST(@ASLOB AS VARCHAR) + ')
            AND (R1.SOURCETABLEID = CASE WHEN ' + CAST(@TRANSACTION_TYPE_UI AS VARCHAR) + ' = ''-1'' THEN R1.SOURCETABLEID ELSE ' + CAST(@TRANSACTION_TYPE_UI AS VARCHAR) + ' END
                 OR R1.SOURCETABLEID = CASE WHEN ' + CAST(@TRANSACTION_TYPE_UI AS VARCHAR) + ' = ''3'' THEN 6 END)
            AND (ISNULL(' + CAST(@QUARTERNUMBER AS VARCHAR) + ','''') = '''' OR 
                 (CAST(DATEPART(QUARTER, R1.ACCOUNTING_DATE) AS VARCHAR(1)) + CAST(DATEPART(YEAR, R1.ACCOUNTING_DATE) AS VARCHAR(4)) = ' + CAST(@QUARTERNUMBER AS VARCHAR) + '))
            ' + CASE WHEN ISNULL(@ERRORTYPE, '') = '' THEN ' ' ELSE ' AND R3.ERRORTYPE = ISNULL(''' + CAST(@ERRORTYPE AS VARCHAR(200)) + ''', '''') ' END + '
            AND (
                CASE 
                    WHEN ''' + CAST(@REGULATOR AS VARCHAR) + ''' = ''MASSCAR'' AND SDL_State.REFERENCECODE = ''20'' THEN 1 
                    WHEN ''' + CAST(@REGULATOR AS VARCHAR) + ''' = ''ISO'' AND SDL_State.REFERENCECODE NOT IN (''20'') THEN 1 
                    ELSE 0 
                END = 1
            )
            AND (''' + CAST(@policynumber AS VARCHAR(200)) + ''' = cast(''-1'' as varchar) OR R1.DISPLAY_POLICY_NUMBER = ''' + CAST(@policynumber AS VARCHAR(200)) + ''')
            AND (SDL_Company.REFERENCECODE = ' + CAST(@COMPANY_NAME AS VARCHAR(200)) + ' OR ' + CAST(@COMPANY_NAME AS VARCHAR(200)) + ' = ''-1'')
            AND ((' + CAST(@StateCode AS VARCHAR(200)) + ' = ''-1'') OR (' + CAST(@StateCode AS VARCHAR(200)) + ' = ''-2'' AND SDL_State.REFERENCECODE NOT IN (''42'', ''20'')) OR (SDL_State.REFERENCECODE = ' + CAST(@StateCode AS VARCHAR(200)) + '))
        ) AS T
';


	-- Print the SQL query (for debugging purposes)
    PRINT @SQL;

    EXEC sp_executesql @SQL, N'@TotalRecords INT OUTPUT', @TotalRecords OUTPUT;


    -- Calculate total pages
    SET @TotalPages = CEILING(@TotalRecords / CAST(@PageSize AS FLOAT));

    -- Return total pages
--    SELECT @TotalPages AS TotalPages;

	--paginated sql query--
	IF ISNULL(@ERRORTYPE,'1')='1' SET @ERRORTYPE=''
	  SET @SQL = N'
				
				SELECT DISTINCT 0 AS HeaderRow,R1.ID,R1.DISPLAY_POLICY_NUMBER,'+cast(@MaxColumnNumber as varchar)+' as MaxColumnNumber,CASE  WHEN R2.Id IS NOT NULL THEN ''#FFA500'' ELSE ''#FFFFFF'' END as DisplayColor,' + @ColumnList + ',@TotalPages AS TotalPages
                FROM ' + @SchemaName + '.' + @TableName + ' (nolock)  R1 
				--LEFT JOIN [Statistical_Reporting].vw_UPLOADED_UNPROCESSED_ID_LIST_NEW li ON li.ID = R1.ID
				LEFT JOIN [Statistical_Reporting].[VALIDATION_ERROR] (nolock)  R2 
					ON R1.ID = R2.ID AND R2.LOWTOLERANCE = 0
				LEFT JOIN [Statistical_Reporting].[VALIDATION_RULES] (nolock)  R3 
					ON R3.VALIDATIONRULEID = R2.FAILEDVALIDATIONID
				LEFT JOIN [Statistical_Reporting].[STATIC_DATA_LOOKUP] (nolock)  SDL_Company
					ON R1.COMPANY_NAME = SDL_Company.REFERENCEDESCRIPTION
					AND SDL_Company.REFERENCETYPE = ''COMPANY_NUMBER''
				LEFT JOIN [Statistical_Reporting].[STATIC_DATA_LOOKUP] SDL_State
					ON R1.RISK_STATE = SDL_State.REFERENCEDESCRIPTION
					AND SDL_State.REFERENCETYPE = ''StateCode''
    WHERE
        ('+cAST(@ASLOB AS VARCHAR) +' = ''-1'' OR R1.ASLOB = '+cAST(@ASLOB AS VARCHAR) +')
		AND (R1.SOURCETABLEID = CASE WHEN '+cAST(@TRANSACTION_TYPE_UI AS VARCHAR) +' = ''-1'' THEN R1.SOURCETABLEID ELSE '+cAST(@TRANSACTION_TYPE_UI AS VARCHAR) +' END
			 OR R1.SOURCETABLEID= Case  When '+cAST(@TRANSACTION_TYPE_UI AS VARCHAR) +' = ''3'' Then 6 End  )
        AND (ISNULL('+cAST(@QUARTERNUMBER AS VARCHAR) +','''') = '''' OR 
            (CAST(DATEPART(QUARTER, R1.ACCOUNTING_DATE) AS VARCHAR(1)) + CAST(DATEPART(YEAR, R1.ACCOUNTING_DATE) AS VARCHAR(4)) = '+cAST(@QUARTERNUMBER AS VARCHAR) +') '
			+ CASE WHEN ISNULL(@ERRORTYPE,'')='' tHEN ' ' ELSE ' AND R3.ERRORTYPE = ISNULL('''+cAST(@ERRORTYPE AS VARCHAR(200)) +''','''') ' END 
        +'AND (
            CASE 
                WHEN '''+cAST(@REGULATOR AS VARCHAR) +''' = ''MASSCAR'' AND SDL_State.REFERENCECODE = ''20'' THEN 1 
                WHEN '''+cAST(@REGULATOR AS VARCHAR) +''' = ''ISO'' AND SDL_State.REFERENCECODE NOT IN (''20'') THEN 1 
                ELSE 0 
            END = 1
        )
        AND ('''+cAST(@policynumber AS VARCHAR(200)) +''' = cast(''-1'' as varchar) OR R1.DISPLAY_POLICY_NUMBER = '''+cAST(@policynumber AS VARCHAR(200)) +''')
        AND (SDL_Company.REFERENCECODE = '+cAST(@COMPANY_NAME AS VARCHAR(200)) +' OR '+cAST(@COMPANY_NAME AS VARCHAR(200)) +' = ''-1'')
        AND (('+cAST(@StateCode AS VARCHAR(200)) +' = ''-1'')  OR ('+cAST(@StateCode AS VARCHAR(200)) +' = ''-2'' AND SDL_State.REFERENCECODE NOT IN (''42'', ''20'')) OR (SDL_State.REFERENCECODE = '+cAST(@StateCode AS VARCHAR(200)) +'))) 
		order by R1.ID 
		OFFSET ' + CAST(@Offset AS NVARCHAR(10)) + ' ROWS 
		FETCH NEXT ' + CAST(@PageSize AS NVARCHAR(10)) + ' ROWS ONLY;';
	
	-- Print the SQL query (for debugging purposes)
    PRINT @SQL;

	--SELECT @SQL
   If @HeaderRow=0 
   Begin
		EXEC sp_executesql @SQL, N'@TotalPages INT OUTPUT', @TotalPages OUTPUT;
   End

END;
