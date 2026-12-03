-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Test_Performance_Stage


CREATE	PROCEDURE dbo.usp_Dashboard_Test_Performance_Stage
AS 

	--	Get rid of performance killing displays
    SET		nocount ON

	-- Store the result
	DECLARE @TestResult money

	/*
	* Run Tests
	*/
	PRINT 'Running StageGL Tests'
			 
	SELECT @TestResult = SUM(Measure) FROM dbo.StagePerformance stg
		INNER JOIN 
			dbo.StageDimension dim
				on stg.DimensionID = dim.DimensionID
	WHERE
		dim.Period in ('2009001','2009002','2009003','2009004')
		AND dim.Office = 'Atlanta'
		AND stg.MeasureType = 'Premiums Written - Gross'
		AND stg.IsBudget = 0
	
	
	PRINT ' -- April ITD Atlanta GWP 6,323,061.00 == ' + CONVERT(varchar,@TestResult,1)
	IF @TestResult != 6323061 BEGIN PRINT '    - FAIL! - '  END ELSE BEGIN PRINT '    - PASS - ' END
	
	
	
	SELECT @TestResult = SUM(Measure) FROM dbo.StagePerformance stg
		INNER JOIN 
			dbo.StageDimension dim
				on stg.DimensionID = dim.DimensionID
	WHERE
		dim.Period in ('2009001','2009002','2009003','2009004')
		AND dim.Office = 'Atlanta'
		AND stg.MeasureType = 'Direct Operating Expenses'
		AND stg.IsBudget = 0
	
	PRINT ' -- April ITD Atlanta OpEx 624,527.42 == ' + CONVERT(varchar,@TestResult,1)
	IF @TestResult != 624527.42 BEGIN PRINT '    - FAIL! - '  END ELSE BEGIN PRINT '    - PASS - ' END
	
	
    SET		nocount OFF

