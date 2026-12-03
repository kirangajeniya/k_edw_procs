-- Database: IBNR
-- Schema: dbo
-- Procedure: SP_ReturnXMLStorProcs_Assumed

--[dbo].[SP_ReturnXMLStorProcs_Direct] 'magluzman'
CREATE PROCEDURE [dbo].[SP_ReturnXMLStorProcs_Assumed]
(
@User VARCHAR(100)	
)
AS 

BEGIN

----SET all paramaters
SELECT P.PK_ID,RowNum= ROW_NUMBER() OVER(ORDER BY P.PK_ID)
INTO #T
 FROM IBNR..UI_Validation_Paramater P
 		INNER JOIN IBNR..UI_Validation V ON P.FK_UI_VALIDATION=V.PK_ID
		INNER JOIN IBNR..UI_User_Access UA ON UA.FK_UI_VALIDATION=V.PK_ID
 WHERE P.active=1
 		AND UA.UserID=@User
		AND V.Direct_RI_Flag='R'




DECLARE @MaxRownum INT
SET @MaxRownum = (SELECT MAX(RowNum) FROM #T)

DECLARE @Iter INT
SET @Iter = (SELECT MIN(RowNum) FROM #T)


WHILE @Iter <= @MaxRownum
BEGIN
   
    DECLARE @sqlCommand NVARCHAR(1000)
	DECLARE @return VARCHAR(1000)
	SET @sqlCommand = (
	
		SELECT ParameterSQL from IBNR..UI_Validation_Paramater P 
		INNER JOIN #T T ON P.PK_ID=T.PK_ID
		WHERE T.RowNum=@Iter 
	 
	 )
	EXECUTE sp_executesql @sqlCommand, N'@rtn varchar(1000) OUTPUT', @rtn=@return OUTPUT
	

		UPDATE P SET ParameterValue=@return FROM  IBNR..UI_Validation_Paramater P 
		INNER JOIN #T T ON P.PK_ID=T.PK_ID
		WHERE T.RowNum=@Iter
	
	SET @return=''
    SET @Iter = @Iter + 1
END

DROP TABLE #T


--------------------------------------------------------


----SET Validation data
SELECT S.PK_ID,RowNum= ROW_NUMBER() OVER(ORDER BY S.PK_ID)
INTO #T2
 FROM IBNR..UI_Validation_SQL S
 		INNER JOIN IBNR..UI_Validation V ON S.FK_UI_VALIDATION=V.PK_ID
		INNER JOIN IBNR..UI_User_Access UA ON UA.FK_UI_VALIDATION=V.PK_ID
 WHERE S.active=1
 		AND UA.UserID=@User
		AND V.Direct_RI_Flag='R'

--DECLARE @MaxRownum INT
SET @MaxRownum = (SELECT MAX(RowNum) FROM #T2)

--DECLARE @Iter INT
SET @Iter = (SELECT MIN(RowNum) FROM #T2)


WHILE @Iter <= @MaxRownum
BEGIN
   
    DECLARE @sqlCommand2 NVARCHAR(1000)
	DECLARE @ValidText VARCHAR(1000)
	DECLARE @DisabProc bit
	SET @sqlCommand2 = (
	
		SELECT ValidationSQL from IBNR..UI_Validation_SQL P 
		INNER JOIN #T2 T ON P.PK_ID=T.PK_ID
		WHERE T.RowNum=@Iter 
	 
	 )
	EXECUTE sp_executesql @sqlCommand2, N'@ValidationText varchar(1000)  OUTPUT,@DisableProc bit OUTPUT', @ValidationText=@ValidText OUTPUT ,@DisableProc=@DisabProc  OUTPUT
	

		UPDATE P SET ValidationText=@ValidText
		,DisableProc=@DisabProc
		 FROM  IBNR..UI_Validation_SQL P 
		INNER JOIN #T2 T ON P.PK_ID=T.PK_ID
		WHERE T.RowNum=@Iter
    SET @ValidText=''
	SET @DisabProc=0

    SET @Iter = @Iter + 1
END

DROP TABLE #T2


DECLARE @XML AS XML;


SET @XML=(
SELECT
'7200' AS "@cacheTreeInSeconds",
(
	SELECT
	 G.Stor_Proc_Group AS "displayText",
		(
			SELECT  
				 IIF(vs.DisableProc IS NOT NULL,1,~V.active) AS "@disable",
				 V.Stor_Proc_DisplayText AS "displayText",
				 V.Stor_Proc AS "name",
		 		'7200' AS "commandTimeout"
				 ,(
						SELECT
						VP.Parameter "parameter/@name",
						VP.ParameterValue "parameter"
							FROM IBNR..UI_Validation_Paramater VP
							 where VP.FK_UI_VALIDATION =V.PK_ID
							 FOR XML PATH(''), TYPE
					)
				 ,(	SELECT
						(SELECT
						VSQL.ValidationText AS "P"
							FROM IBNR..UI_Validation_SQL VSQL
							 where VSQL.FK_UI_VALIDATION =V.PK_ID
							 AND VSQL.ValidationText<>''
							 FOR XML PATH(''), TYPE
						)
						FOR XML PATH('errorText'), TYPE
					)
					FROM 
						IBNR..UI_Validation V
						INNER JOIN  IBNR..UI_User_Access UA ON V.PK_ID=UA.FK_UI_VALIDATION AND UA.UserID=@User
						OUTER APPLY (SELECT TOP 1 vs.DisableProc FROM  IBNR..UI_Validation_SQL vs WHERE vs.DisableProc=1 AND vs.FK_UI_VALIDATION =V.PK_ID) VS
					WHERE V.Stor_Proc_Group=G.Stor_Proc_Group
					AND V.Direct_RI_Flag='R'
					ORDER BY v.PK_ID
						FOR XML PATH('storedProc'), TYPE
	  )
	 FROM 
	(SELECT   Stor_Proc_Group, MIN(V.PK_ID) PK 
	 FROM  IBNR..UI_Validation V 
		INNER JOIN IBNR..UI_User_Access UA ON UA.FK_UI_VALIDATION=V.PK_ID
		WHERE  UA.UserID=@User
	 and V.Direct_RI_Flag='R' GROUP BY Stor_Proc_Group ) G  	
	ORDER BY G.PK
	FOR XML PATH('tableOption'), TYPE
) FOR XML PATH('rootIBNRStoredProcs') 
)

SELECT @XML

END
