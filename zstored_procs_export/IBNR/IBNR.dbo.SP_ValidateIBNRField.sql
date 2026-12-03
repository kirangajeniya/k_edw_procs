-- Database: IBNR
-- Schema: dbo
-- Procedure: SP_ValidateIBNRField


CREATE PROCEDURE dbo.SP_ValidateIBNRField 
	@DisplayText VARCHAR(100),
	@Field VARCHAR(50),
	@Value	varchar(100)--,
	--@Period VARCHAR(10)
AS 


BEGIN
--IBNR AdjAww Feed
--IBNR AdjCatCover Feed
--IBNR AdjCatLloydsDirect Feed
--IBNR AdjIntCat Feed
--IBNR AdjIntNonCat Feed
--IBNR AdjNonCatLloydsDirect Feed
--IBNR AdjRICat Feed
--IBNR AdjRICatLloyds Feed
--IBNR AdjRINonCat Feed
--IBNR AdjRINonCatLloyds Feed
--IBNR AdjUsCat Feed
--IBNR AdjUsNonCat Feed
--IBNR TreatyAccidentYearMatrixRI Feed

--DECLARE @Stream VARCHAR(100) ='IBNR AdjAww Feed';
--DECLARE @Field VARCHAR(50)='MasterRegion';
--DECLARE @VALUE VARCHAR(50)='US';

	DECLARE @SQL VARCHAR(MAX);
	DECLARE @ENABLED int;


	SELECT  @SQL= ValidationQuery, @enabled=enabled
	FROM  ibnr..IBNR_Validation
	where 1=1 
	and DisplayText=@DisplayText
	and field=@field

	if @enabled=0 or @enabled is null BEGIN RETURN 1 END

	ELSE BEGIN 
		CREATE TABLE #T(
		T varchar(MAX))

		INSERT #T
		EXEC  (@SQL)

		IF EXISTS (SELECT 1 FROM #T Where @VALUE IN (SELECT T FROM #T)) BEGIN  
		DROP TABLE #T
		RETURN 1 END 
		ELSE BEGIN 
		DROP TABLE #T
		RETURN 0 END 
	END


END
	

--DECLARE @return_status int;
--EXEC @return_status = dbo.SP_ValidateIBNRField 'IBNR AdjAww Feed','MasterRegion','USA';
--SELECT 'Return Status' = @return_status;

--DECLARE @return_status int;
--EXEC @return_status = dbo.SP_ValidateIBNRField 'IBNR AdjAww Feed','AccidentYear','2012';
--SELECT 'Return Status' = @return_status;


--DECLARE @return_status int;
--EXEC @return_status = ibnr.dbo.SP_ValidateIBNRField 'IBNR AdjUsCat Feed','ReserveGroup','Water';
--SELECT 'Return Status' = @return_status;


--DECLARE @return_status int;
--EXEC @return_status = ibnr.dbo.SP_ValidateIBNRField 'IBNR AdjUsCat Feed','ReserveGroup','Fake Value';
--SELECT 'Return Status' = @return_status;



--DECLARE @return_status int;
--EXEC @return_status = ibnr.dbo.SP_ValidateIBNRField 'IBNR AdjAww Feed','AdhocAllocationFlag ','Y';
--SELECT 'Return Status' = @return_status;

--SELECT distinct transactionaslob FROM IBNR.dbo.Lookup_IBNR_Summary

--       SELECT *
--       FROM  ibnr..IBNR_Validation
