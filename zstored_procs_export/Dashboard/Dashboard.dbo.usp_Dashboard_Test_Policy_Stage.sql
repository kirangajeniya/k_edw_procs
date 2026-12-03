-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Test_Policy_Stage


CREATE	PROCEDURE [dbo].[usp_Dashboard_Test_Policy_Stage]
AS 

	--	Get rid of performance killing displays
    SET		nocount ON

	-- Store the result
	DECLARE @TestResult money

	/*
	* Run Tests
	*/
	PRINT 'Running StageGL Tests'
			 
	SELECT  
		@TestResult = SUM(CONVERT(decimal(18,2),stg.Measure * pol.Allocation))
	FROM
		dbo.StagePerformance stg
	LEFT JOIN
		dbo.StageDimension dim
			on stg.DimensionID = dim.DimensionID
	LEFT JOIN
		dbo.StagePolicy pol
			on pol.DimensionID = dim.DimensionID
	WHERE
		stg.IsActual = 1
		AND MeasureType = 'Premiums Written - Gross'
		AND Period in ('2009001','2009002','2009003','2009004')
		AND Office = 'Atlanta'
		AND MeasureType = 'Premiums Written - Gross'	

	PRINT ' -- April ITD Atlanta GWP 6,323,061.00 == ' + CONVERT(varchar,@TestResult,1)
	IF ROUND(@TestResult,0) != ROUND(6323061,0) BEGIN PRINT '    - FAIL! - '  END ELSE BEGIN PRINT '    - PASS - ' END
	
		
	
	SELECT  
		@TestResult = SUM(CONVERT(decimal(18,2),stg.Measure * pol.Allocation))	
	FROM
		dbo.StagePerformance stg
	LEFT JOIN
		dbo.StageDimension dim
			on stg.DimensionID = dim.DimensionID
	LEFT JOIN
		dbo.StagePolicy pol
			on pol.DimensionID = dim.DimensionID
	WHERE
		stg.IsActual = 1
		AND MeasureType = 'Direct Operating Expenses'
		AND Period in ('2009001','2009002','2009003','2009004')
		AND Office = 'Atlanta'

		
	PRINT ' -- April ITD Atlanta OpEx 531,785.59 == ' + CONVERT(varchar,@TestResult,1)
	IF ROUND(@TestResult,0) != ROUND(531785.59,0) BEGIN PRINT '    - FAIL! - '  END ELSE BEGIN PRINT '    - PASS - ' END
	
	
	
    SET		nocount OFF

