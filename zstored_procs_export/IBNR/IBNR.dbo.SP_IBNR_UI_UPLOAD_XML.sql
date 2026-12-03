-- Database: IBNR
-- Schema: dbo
-- Procedure: SP_IBNR_UI_UPLOAD_XML


CREATE PROCEDURE [dbo].[SP_IBNR_UI_UPLOAD_XML]
@XML XML,
@User VARCHAR(100),
@adhocallocationflag INT,
@filename VARCHAR(256)=NULL
AS 

BEGIN
		DECLARE @TEMP table
				(	
					UniqueRunID varchar(20),
					ExcelSheetName  varchar(100),
					UserID 	varchar(100),
					ColumnName VARCHAR(MAX), 
					rownumber  int,
					ErrorNumber  int,
					ErrorSeverity  int,
					ErrorState  int,
					ErrorProcedure   VARCHAR(126),
					ErrorLine int ,
					ErrorMessage  varchar(2048),
					ErrorInsertSQL  varchar(MAX)
				);

		


--DETERMINE PERIOD DATE

	
		DECLARE @PERIODSLASH AS CHAR(7);-- ='2015/09' ;

		IF @adhocallocationflag=1
		SELECT @PERIODSLASH = adhoc_period FROM  get_IBNR_Run_Period()
		ELSE 
		SELECT @PERIODSLASH = period FROM  get_IBNR_Run_Period()


		DECLARE @UniqueRunID AS VARCHAR(20) 		
		SELECT  @UniqueRunID= RIGHT( NEWID(),4)+ CAST(DATEDIFF(MINUTE,0,GETDATE()) AS VARCHAR)




--NODIFY XML DATA by SHEET in the EXCEL DOCUMENT

;WITH XMLNAMESPACES ('urn:schemas-microsoft-com:office:spreadsheet' as ss, DEFAULT 'urn:schemas-microsoft-com:office:spreadsheet')
INSERT INTO ibnr..UI_XML_INPUT_DATA
        ( UniqueRunID ,
		  userid,
          sheet_name ,
          content ,
          date_processed ,
          sheet_number
        )
SELECT
@UniqueRunID,
@User,
 Tab.N.value('@ss:Name', 'VARCHAR(100)') AS 'Tab Name',
Tab.N.query('./Table') AS 'Tab Content'
,GETDATE() AS insertdate,
ROW_NUMBER() OVER (ORDER BY  tab.N ) AS ID
--INTO #DATA 
FROM @XML.nodes('/Workbook/Worksheet') as Tab(N)
WHERE Tab.N.value('@ss:Name', 'VARCHAR(100)') <>'Evaluation Warning'
AND Tab.N.exist('./Table/ss:Row[1]')=1 -- has at least 1 row


----
DECLARE @MAXID INT, @Counter INT

SET @COUNTER = 1
SELECT @MAXID = COUNT(*) FROM ibnr..UI_XML_INPUT_DATA WHERE UniqueRunID=@UniqueRunID

DECLARE @missingtables table
(
	sheetname varchar(100),
	tablename varchar(100)
)

WHILE (@COUNTER <= @MAXID)
BEGIN
			DECLARE @XMLsheet XML;
			DECLARE @FIELDCOUNT INT;
			DECLARE @TABNAME varchar (100);
			DECLARE @TABLENAME varchar (100);


			SET @XMLsheet = NULL;
			SET @FIELDCOUNT  = NULL;
			SET @TABNAME  = NULL;
			SET @TABLENAME  = NULL;


			SELECT @XMLsheet=content,@TABNAME=D.sheet_name,@TABLENAME=C.TableName FROM ibnr..UI_XML_INPUT_DATA D LEFT JOIN ibnr..UI_Template_Crossover C ON C.SheetName=D.sheet_name
			WHERE sheet_number=@Counter
			AND D.UniqueRunID=@UniqueRunID
			
			SET @COUNTER = @COUNTER + 1
			
			 IF NOT EXISTS(
			 SELECT * FROM 
			 IBNR..UI_Template_Crossover C INNER JOIN 
			 SYS.tables T ON C.TableName=T.name
			 WHERE C.SheetName=@TABNAME
			 )
			 BEGIN
				INSERT INTO @missingtables
				        ( sheetname, tablename )
				SELECT @TABNAME,@TABLENAME
				CONTINUE
			 END

			--;WITH XMLNAMESPACES ('urn:schemas-microsoft-com:office:spreadsheet' AS ss)
			--SELECT @FIELDCOUNT=  @XMLsheet.value('count(/ss:Table/ss:Row[1]/ss:Cell/ss:Data)', 'int')
	

			--DECLARE @handle INT;
			--EXEC sp_xml_preparedocument @handle OUT, @XMLsheet,'<ax xmlns:ss="urn:schemas-microsoft-com:office:spreadsheet" ss:Name="Query Results" />'



			--CREATE TABLE #TempXmlTable
			--(
			--	id int identity(1,1),
			--	cols varchar(max)
			--)

			
		;WITH XMLNAMESPACES ('urn:schemas-microsoft-com:office:spreadsheet' as ss, DEFAULT 'urn:schemas-microsoft-com:office:spreadsheet')
		SELECT
		 ERow.N.value('@ss:Index', 'int') AS 'RowNum'
		--, ECell.N.value('..', 'varchar(500)') AS 'CellData'
		, ISNULL(ECell.N.value('(./Data)[1]', 'varchar(500)'),'') AS 'CellData'
		--,ROW_NUMBER() OVER (partition by ERow.N.value('@ss:Index', 'VARCHAR(500)')  ORDER BY (SELECT 1) ) AS 'ColNum'
		,ROW_NUMBER() OVER (partition by ERow.N.value('@ss:Index', 'int')  ORDER BY ECell.N ) AS 'ColNum'
		INTO #TempXmlTable
		FROM @XMLsheet.nodes('Table/Row') as ERow(N)
		CROSS APPLY erow.n.nodes('Cell') as ECell(N)
		where  NOT (ECell.N.value('@ss:Index', 'int') IS NOT NULL AND ISNULL(ECell.N.value('(./Data)[1]', 'varchar(500)'),'')='')  -- remove superflous cells that have an ID (typically out of order) and are blank

	
			DECLARE @ColumnName AS NVARCHAR(MAX)= NULL
			SET @COLUMNNAME = NULL

			--Get distinct values of the PIVOT Column 
			SELECT @ColumnName= ISNULL(@ColumnName + ',','')  + QUOTENAME(ISNULL(NULLIF([CellData],''),'NoColumnName'+RIGHT(NEWID(),4)) ) -- Give default name to columns without headers
			FROM #TempXmlTable AS COLS
			WHERE COLS.[RowNum]=1
			
			DECLARE @DynamicPivotQuery AS NVARCHAR(MAX)= NULL
			SET @DynamicPivotQuery= NULL
		

		SET @DynamicPivotQuery = 
			  N'SELECT ' + @ColumnName
			+
			',getdate() as UploadDate 
			,'''+@PERIODSLASH+''' as ADJPeriod'
			+','+CAST(@adhocallocationflag  AS CHAR(1))+ ' as adhocallocationflag '
			+ (SELECT replace (DefaultParams,'&AND&',',') FROM IBNR..UI_Template_Crossover WHERE SheetName=@TABNAME)
			+' ,[RowNum]
			into ##DATASHEET'+@UniqueRunID+ ' FROM (
				SELECT t1.[CellData] AS col,t2.[CellData], t2.[RowNum] FROM #TempXmlTable T1 LEFT JOIN #TempXmlTable  T2 ON T1.ColNum=T2.ColNum
				WHERE t1.[RowNum]=1
				AND t2.[RowNum] <> 1
			) Y
			PIVOT
			(MAX([CellData]) FOR col IN ( 
				' + @ColumnName + '
			)
			) PVT
				ORDER by RowNum 
			'



			--INSERT INTO #TempXmlTable
			--SELECT  *   FROM OPENXML(@handle, '/ss:Table/ss:Row/ss:Cell/ss:Data',3) 
			--WITH ([Cols] nvarchar(100) '..')
			--EXEC sp_xml_removedocument @handle


			--SELECT COLS FROM #TempXmlTable WHERE ID <=@FIELDCOUNT


		--	DECLARE @DynamicPivotQuery AS NVARCHAR(MAX)= NULL
	

			--SELECT @FIELDCOUNT
			------Prepare the PIVOT query using the dynamic 
			--SET @DynamicPivotQuery = 
			--  N'SELECT ' + @ColumnName
			--+
			--',getdate() as UploadDate 
			--,'''+@PERIODSLASH+''' as adjPeriod
			--,rownum
			--into ##DATASHEET FROM (
			--	SELECT A.COLS COLUMNS,B.COLS VALUE,-- b.oid, 
			--	ROW_NUMBER() OVER (PARTITION BY b.id ORDER BY b.oid asc) rownum
			--	 FROM (SELECT ID,COLS FROM #TempXmlTable WHERE ID <='+ CAST( @FIELDCOUNT AS NVARCHAR )    +') A INNER JOIN (
			--	SELECT id AS oid ,  IIF(id % '+ CAST( @FIELDCOUNT AS NVARCHAR )    +'=0,'+CAST( @FIELDCOUNT AS NVARCHAR )+',id % '+CAST( @FIELDCOUNT AS NVARCHAR )+') AS ID,COLS FROM #TempXmlTable WHERE ID > '+CAST( @FIELDCOUNT AS NVARCHAR )+') B ON A.ID=B.ID
			--) Y
			--PIVOT
			--(MAX(VALUE) FOR COLUMNS IN ( 
			--' + @ColumnName + '
			--)
			--) PVT
			--ORDER by rownum 
			--'

			--SELECT @DynamicPivotQuery q INTO ##SQLQUERY

			EXEC sp_executesql @DynamicPivotQuery
			
			
			DECLARE @DeleteQuery AS NVARCHAR(MAX)= NULL
			DECLARE @InsertQuery AS NVARCHAR(MAX)= NULL


			SET @DeleteQuery =''
			SET @InsertQuery =''

			SELECT @DeleteQuery= 'DELETE FROM '+QUOTENAME(@TABLENAME) +' where adjperiod='''+@PERIODSLASH+''' and  adhocallocationflag='''+CAST(@adhocallocationflag AS CHAR(1)) +''' '		+ (SELECT replace (DefaultParams,'&AND&','AND') FROM IBNR..UI_Template_Crossover WHERE SheetName=@TABNAME) +   ';'


			EXEC sp_executesql @DeleteQuery


	DECLARE @IQRowCounter AS INT
	SET @IQRowCounter=2
	DECLARE @IQRowCountMax AS INT 



		--SELECT @IQRowCountMax =MAX(rownum) FROM ##DATASHEET
		DECLARE @sqlCommand nvarchar(1000)
		SET @sqlCommand = 'SELECT @cnt= MAX(rownum) FROM ##DATASHEET'+@UniqueRunID
		EXECUTE sp_executesql @sqlCommand, N'@cnt int OUTPUT',  @cnt=@IQRowCountMax OUTPUT


	BEGIN TRANSACTION
	
	WHILE  (@IQRowCounter <= @IQRowCountMax)
	BEGIN
		BEGIN TRY
			SELECT @InsertQuery= '

			INSERT INTO '+QUOTENAME(@TABLENAME) +' (' +
				STUFF ((
					SELECT ', [' + name + ']'
					FROM sys.columns
				   WHERE object_id = OBJECT_ID(N''+QUOTENAME(@TABLENAME) +'')   AND is_identity=0
				   AND name in (
			SELECT name
				FROM tempdb.sys.columns 
				WHERE [object_id] = OBJECT_ID(N'tempdb..##DATASHEET' +@UniqueRunID)
			 )
					FOR XML PATH('')), 1, 1, '') +')'+ CHAR(13)+CHAR(10) + 

			 'SELECT ' +
				STUFF ((
					SELECT ', [' + name + ']'
					FROM sys.columns
					WHERE object_id = OBJECT_ID(N''+QUOTENAME(@TABLENAME) +'')   AND is_identity=0
					AND name in (
			SELECT name
				FROM tempdb.sys.columns 
				WHERE [object_id] = OBJECT_ID(N'tempdb..##DATASHEET'+@UniqueRunID)
			 )
					FOR XML PATH('')), 1, 1, '') +
				' FROM ##DATASHEET'+@UniqueRunID +' where rownum='+CAST(@IQRowCounter AS VARCHAR(10))

			SET @IQRowCounter= @IQRowCounter +1
				EXEC sp_executesql @InsertQuery


			END TRY
			BEGIN CATCH


				INSERT INTO @TEMP 	
				SELECT 
					@UniqueRunID,
					@TABNAME,
					@user,
					@ColumnName,
					@IQRowCounter -1,
					ERROR_NUMBER() 
					,ERROR_SEVERITY()
					,ERROR_STATE() 
					,ERROR_PROCEDURE() 
					,ERROR_LINE()
					,ERROR_MESSAGE() 
					,@InsertQuery
			

				
		
				 
			END CATCH; 
		END 


		IF EXISTS (
			SELECT 1 FROM @TEMP --WHERE ExcelSheetName=@TABNAME 
		 ) 
		BEGIN
			--SELECT 'rollback'
			ROLLBACK TRANSACTION;
			INSERT INTO  IBNR..UI_UPLOAD_ERRORS
			        ( UniqueRunID ,
			          ExcelSheetName ,
			          UserID ,
			          ColumnName ,
			          rownumber ,
			          ErrorNumber ,
			          ErrorSeverity ,
			          ErrorState ,
			          ErrorProcedure ,
			          ErrorLine ,
			          ErrorMessage,
					  ErrorInsertSQL
			        )
		
			SELECT UniqueRunID ,
			          ExcelSheetName ,
			          UserID ,
			          ColumnName ,
			          rownumber ,
			          ErrorNumber ,
			          ErrorSeverity ,
			          ErrorState ,
			          ErrorProcedure ,
			          ErrorLine ,
			          ErrorMessage,
					  ErrorInsertSQL
					   FROM @TEMP

			DELETE FROM @TEMP
		END
		ELSE
			BEGIN
			--	SELECT 'COMMIT'
				COMMIT TRANSACTION;
			END

				--INSERT INTO IBNR..TempXmlTable
				--        ( cols )
				
				DROP TABLE #TempXmlTable

				--DROP TABLE ##DATASHEET
			
			DECLARE @DropDataSheetQuery AS NVARCHAR(MAX)= NULL
			SELECT @DropDataSheetQuery= 'DROP TABLE ##DATASHEET'+@UniqueRunID;
			
			--SELECT @DropDataSheetQuery= 'SELECT * INTO IBNR..LASTUIRUN FROM ##DATASHEET'+@UniqueRunID;
			
			EXEC sp_executesql @DropDataSheetQuery

END

SELECT CAST((
SELECT X.sheet_name AS "@name",
 '"'+M.sheetname +'/'+ ISNULL(M.tablename,'no table link') + '" - Not Valid IBNR Table' AS "item/message",
		(SELECT 
				rownumber-1 AS "rowStatus/@Row",
				rownumber AS "rowStatus/@sourceRow",
				C.name AS "rowStatus/item/message/@column",
				errormessage AS "rowStatus/item/message"		
					FROM   IBNR..UI_UPLOAD_ERRORS ER
					OUTER APPLY (
						SELECT TOP 1 * FROM sys.columns C
					   WHERE  is_identity=0
					  and [object_id] = OBJECT_ID(ExcelSheetName)
					  and  ER.errormessage LIKE '%'+C.name+'%'
				  ) C
				  WHERE ER.ExcelSheetName=e.ExcelSheetName
				  AND ER.UniqueRunID=E.UniqueRunID
				FOR XML PATH(''), TYPE
         )
FROM  ibnr..UI_XML_INPUT_DATA X 
LEFT JOIN  (SELECT DISTINCT E.ExcelSheetName, E.UniqueRunID FROM  IBNR..UI_UPLOAD_ERRORS E  ) E  ON E.UniqueRunID=X.UniqueRunID AND E.ExcelSheetName=X.sheet_name
LEFT JOIN @missingtables M ON X.sheet_name=M.sheetname
WHERE X.UniqueRunID=@UniqueRunID
FOR XML PATH('sheet'),   ROOT('book')
) AS VARCHAR(MAX)) AS XmlData

END