-- Database: Sandbox
-- Schema: Statistical_Reporting
-- Procedure: usp_GET_STATISTICAL_DATA_FOR_UI_BY_ID


--Exec [Statistical_Reporting].[usp_GET_STATISTICAL_DATA_FOR_UI_BY_ID] 119191
--select * from Statistical_Reporting.STATREPORTDATA_RAW ORDER BY 1 DESC
--Select * from Statistical_Reporting.TABLE_COLUMN where COLUMN_NAME='ACCIDENT_STATE'
--DROP PROCEDURE Statistical_Reporting.usp_GET_STATISTICAL_DATA_FOR_ID
CREATE        PROCEDURE [Statistical_Reporting].[usp_GET_STATISTICAL_DATA_FOR_UI_BY_ID]
(
    @ID INT -- Input parameter for the ID
)
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @TableID INT;
    DECLARE @SchemaName VARCHAR(100);
    DECLARE @DatabaseName VARCHAR(100);
    DECLARE @TableName VARCHAR(100);
    DECLARE @ColumnList NVARCHAR(MAX);
    DECLARE @PivotQuery NVARCHAR(MAX);
    DECLARE @DynamicSQL NVARCHAR(MAX);

    -- Declare new variables to store the values for ASLOB, TRANSACTION_TYPE_UI, and StateCode
    DECLARE @ASLOB VARCHAR(20);
    DECLARE @TRANSACTION_TYPE_UI VARCHAR(20);
    DECLARE @StateCode VARCHAR(20);

    -- Get TableID, SchemaName, DatabaseName, and TableName based on the input ID
    SELECT 
        t.[TABLEID],
        t.[SCHEMANAME],
        t.[DATABASENAME],
        t.[TABLENAME]
    INTO #TempTableInfo
    FROM 
        [Statistical_Reporting].[TABLE_INFO] t
    WHERE 
        t.TABLEID = 4;

    -- Check if the table exists
    IF NOT EXISTS (SELECT 1 FROM #TempTableInfo)
    BEGIN
        RAISERROR('Table not found for the given ID.', 16, 1);
        RETURN;
    END

    SELECT 
        @TableID = [TABLEID],
        @SchemaName = [SCHEMANAME],
        @DatabaseName = [DATABASENAME],
        @TableName = [TABLENAME]
    FROM #TempTableInfo;

    -- Retrieve ASLOB, TRANSACTION_TYPE_UI, and StateCode based on ID
    SELECT 
        @ASLOB = ASLOB,
        @TRANSACTION_TYPE_UI = SOURCETABLEID,
        @StateCode = RISK_STATE
    FROM 
        Statistical_Reporting.STATREPORTDATA_RAW 
    WHERE 
        ID = @ID;

    -- Build column list
	
	SET @ColumnList = (
        SELECT 
            STUFF((
                SELECT ', ' + 
                CASE
                    WHEN [COLUMN_DESCRIPTION] IS NOT NULL AND [ISACTIVE] = 1 THEN
                        CONCAT(  
									Case  
									When DATA_TYPE in ('int','decimal','numeric','smallint','money','bit','char','varchar') Then ' isnull(Cast(['+[COLUMN_NAME]+'] as  varchar(max)),'''') '
									When DATA_TYPE in ('datetime') Then' convert(varchar(MAX),['+[COLUMN_NAME]+'], 101) '
									Else ' isnull(Cast(['+[COLUMN_NAME]+'] as  varchar(max)),'''') ' end 
						
						, ' as ''', [COLUMN_NAME] + '''')
                    ELSE
                        [COLUMN_NAME]
                END
                FROM 
                    (
                        SELECT DISTINCT c.[COLUMN_NAME], d.[COLUMN_DESCRIPTION],D.ISACTIVE,c.DATA_TYPE
                FROM 
                    [Statistical_Reporting].[TABLE_COLUMN] c
                INNER JOIN 
                    [Statistical_Reporting].[TABLE_COLUMN_USER_INTERFACE_MAPPING] d  ON c.[COLUMNID] = d.[COLUMNID]    AND C.COLUMN_NAME NOT IN ('ID')
						AND (
							(CASE 
								WHEN @TRANSACTION_TYPE_UI IN (3, 6) THEN PREMIUM_INDICATOR 
								WHEN @TRANSACTION_TYPE_UI = 9 THEN OUTSTANDINGLOSS_INDICATOR 
								WHEN @TRANSACTION_TYPE_UI = 11 THEN PAIDLOSS_INDICATOR 
							 END) = 1
						)
						AND (
							(CASE 
								WHEN @ASLOB = 193 THEN NOFAULT_INDICATOR
								WHEN @ASLOB = 194 THEN LIABILITY_INDICATOR
								WHEN @ASLOB = 212 THEN PHYSICALDAMAGE_INDICATOR 
							 END) = 1
						)
						AND (
							(CASE 
								WHEN @StateCode IN ('TX') THEN TX_INDICATOR
								WHEN @StateCode IN ('MA') THEN MA_INDICATOR
								ELSE AOS_INDICATOR 
							 END) = 1
						)
					WHERE c.[TABLEID] = @TableID AND c.[ISACTIVE] = 1 AND D.ISACTIVE = 1 and c.ISHIDDEN=0
                    ) AS UniqueColumns
                FOR XML PATH(''), TYPE
            ).value('.', 'NVARCHAR(MAX)'), 1, 2, '') -- Remove leading comma and space
    );

 	DECLARE @ColumnListORIG NVARCHAR(MAX)=N''

	SET @ColumnListORIG = (
        SELECT 
            STUFF((
                SELECT ', ' + 
                CASE
                    WHEN [COLUMN_DESCRIPTION] IS NOT NULL AND [ISACTIVE] = 1 THEN
                        CONCAT('['+COLUMN_NAME+']', '', '')
                    ELSE
                        COLUMN_NAME
                END
                FROM 
                    (
                        SELECT DISTINCT c.[COLUMN_NAME], d.[COLUMN_DESCRIPTION],D.ISACTIVE
                FROM 
                    [Statistical_Reporting].[TABLE_COLUMN] c
               INNER JOIN 
                    [Statistical_Reporting].[TABLE_COLUMN_USER_INTERFACE_MAPPING] d  ON c.[COLUMNID] = d.[COLUMNID]    AND C.COLUMN_NAME NOT IN ('ID')
						AND (
							(CASE 
								WHEN @TRANSACTION_TYPE_UI IN (3, 6) THEN PREMIUM_INDICATOR 
								WHEN @TRANSACTION_TYPE_UI = 9 THEN OUTSTANDINGLOSS_INDICATOR 
								WHEN @TRANSACTION_TYPE_UI = 11 THEN PAIDLOSS_INDICATOR 
							 END) = 1
						)
						AND (
							(CASE 
								WHEN @ASLOB = 193 THEN NOFAULT_INDICATOR
								WHEN @ASLOB = 194 THEN LIABILITY_INDICATOR
								WHEN @ASLOB = 212 THEN PHYSICALDAMAGE_INDICATOR 
							 END) = 1
						)
						AND (
							(CASE 
								WHEN @StateCode IN ('TX') THEN TX_INDICATOR
								WHEN @StateCode IN ('MA') THEN MA_INDICATOR
								ELSE AOS_INDICATOR 
							 END) = 1
						)
					WHERE c.[TABLEID] = @TableID AND c.[ISACTIVE] = 1 AND D.ISACTIVE =1   and c.ISHIDDEN=0
                    ) AS UniqueColumns
                FOR XML PATH(''), TYPE
            ).value('.', 'NVARCHAR(MAX)'), 1, 2, '') -- Remove leading comma and space
    );

	Create Table #TempTableInformation
	(
		TempTableID int identity(1,1),
		ColumnName varchar(max),
		ColumnValue varchar(max),
		ColumnDescription varchar(max),
		ColumnDataType varchar(max),
		ColumnID int,
		ColumnListofExceptions varchar(max),
		ColumnListofExceptiontypes varchar(max),
		ColumnREGEXValidation varchar(max),
		ColumnColour varchar(max),
		ColumnDisplayOrder int
	)

	-- Construct the dynamic pivot query
    -- This is a placeholder pivot query structure, assuming a static pivot for illustration
    -- Modify as per actual pivot logic needed
    SET @PivotQuery = 
        N'
		Insert into #TempTableInformation(ColumnName,ColumnValue)
		SELECT ColumnName,ColumnValue ' + 
        'FROM ( ' +
        'SELECT ' + @ColumnList + 
        ' FROM ' + @SchemaName + '.' + @TableName + ' (nolock) WHERE ID=' +cast(@ID as varchar(100)) +
        ' ) AS SourceTable ' +
        'UNPIVOT ( ' +
        'ColumnValue FOR ColumnName IN (' + @ColumnListORIG + ')' +
        ') AS PivotTable';


    -- Print the SQL query (for debugging purposes)
   -- PRINT @PivotQuery;

    -- Execute the dynamic SQL query
    EXEC sp_executesql @PivotQuery;
	
	Update i Set  ColumnID=c.COLUMNID,ColumnDataType=c.DATA_TYPE from #TempTableInformation i
	Inner Join Statistical_Reporting.TABLE_COLUMN c on c.COLUMN_NAME=i.ColumnName and c.TABLEID=4

	

;With CTR
as
(
	Select ID,COLUMNID,STRING_AGG(ERRORMSG, '| ') AS ERRORMSG, STRING_AGG(ERRORTYPE, '| ') AS ERRORTYPE,MIN(cast(d.LOWTOLERANCE as int)) LOWTOLERANCE  from Statistical_Reporting.VALIDATION_ERROR d
	Inner Join Statistical_Reporting.VALIDATION_COLUMN_MAPPING c 
	on c.VALIDATIONRULEID=d.FAILEDVALIDATIONID 
	Inner Join Statistical_Reporting.VALIDATION_RULES s on s.VALIDATIONRULEID=d.FAILEDVALIDATIONID
	Where d.id=@ID
	Group by ID,COLUMNID
)
	Update i Set  ColumnColour=Case When LOWTOLERANCE=1 Then '#00FFFF' Else '#FFA500' End,ColumnListofExceptions=ERRORMSG,ColumnListofExceptiontypes = ERRORTYPE from #TempTableInformation i
	Inner Join CTR r on i.ColumnID=r.ColumnID

	Alter Table #TempTableInformation Add [UPDATEIND] int
	Alter Table #TempTableInformation Add [LOWTOLERANCEIND] int

	Update i Set  ColumnColour=Case When r.[LOWTOLERANCEIND]=1 Then '#00FFFF' When r.[UPDATEIND]=1 Then '#7878FF' End,[UPDATEIND]=r.[UPDATEIND],[LOWTOLERANCEIND]=r.[LOWTOLERANCEIND] 
	From #TempTableInformation i
	Inner Join [Statistical_Reporting].[vw_SAVE_DATA_LATEST_INFORMATION_BY_COLUMN] r on i.ColumnID=r.ColumnID and r.[ID]=@ID and (r.LOWTOLERANCEIND=1 or r.[UPDATEIND]=1)


	Update i Set  ColumnValue=r.NEW_VALUE From #TempTableInformation i
	Inner Join [Statistical_Reporting].[vw_SAVE_DATA_LATEST_INFORMATION_BY_COLUMN] r on i.ColumnID=r.ColumnID and r.[ID]=@ID
	and r.UPDATEIND=1

	

	
	

	Update i Set  ColumnColour='#FFFFFF',ColumnListofExceptions='' from #TempTableInformation i where ColumnColour is null 	

	Update i Set  ColumnDescription=d.COLUMN_DESCRIPTION,ColumnDisplayOrder=d.COLUMN_DISPLAY_ORDER from #TempTableInformation i
	INNER JOIN 
                    [Statistical_Reporting].[TABLE_COLUMN_USER_INTERFACE_MAPPING] d  ON i.[COLUMNID] = d.[COLUMNID] 

	Select @ID as ID,
		   ColumnID,
		   ColumnDescription ColumnName ,
		   ColumnValue ,
			'' ColumnValueNew,
			ColumnDataType,
			ColumnListofExceptions ,
			ColumnListofExceptiontypes,
			ColumnREGEXValidation,
			ColumnColour ,
			ColumnDisplayOrder ,
			0 [UPDATEIND],isnull([LOWTOLERANCEIND],0) [LOWTOLERANCEIND]

		from #TempTableInformation order by ColumnDisplayOrder

    -- Clean up temporary table
    DROP TABLE #TempTableInfo;
END;
