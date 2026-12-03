-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Reconcile_UWProfit


CREATE	PROCEDURE dbo.usp_Dashboard_Reconcile_UWProfit
AS 

	--	Get rid of performance killing displays
    SET		nocount ON

	-- Variables to be used for our cursor
	DECLARE		@FieldName varchar(50),
				@MeasureName varchar(50),
				@Expression varchar(500),
				@SQL varchar(4000),
				@ReturnCode INT,
				@CursorReturnCode INT,
				@NegateFactor varchar(2),
				@Negate BIT

	-- Table to store all of the GL Values we need
	CREATE TABLE #TempWideGL (
			Period varchar(25),					Segment varchar(100),
			Region varchar(25),					Office varchar(25),
			BusinessType varchar(25),			LineOfBusiness varchar(50),
			GrossWrittenPremium money NULL,		CededWrittenPremium money NULL,
			CededCatCover money NULL,			NetPremiumWritten money NULL,
			ChangeInUeprGross money NULL,		ChangeInUeprCeded money NULL,
			ChangeInUeprCatCover money NULL,	NetPremiumEarned money NULL,
			OtherOperatingIncome money NULL,	LossesPaidGross money NULL,
			LossesPaidCeded money NULL,			LossesPaidCededCat money NULL,
			NetLossesPaid money NULL,			ChangeInOslrGross money NULL,
			ChangeInOslrCeded money NULL,		NetChangeOSLR money NULL,
			ChangeInIbnrGross money NULL,		ChangeInIbnrCeded money NULL,
			ChangeInIbnrCat money NULL,			NetChangeIBNR money NULL,
			NetLossesIncurred money NULL,		CatLossesIncurred money NULL,
			PriorPeriodDevelopment money NULL,	CommBrokeragePaid money NULL,
			CommBrokeragePaidCeded money NULL,	AcqCosts money NULL,
			AcqCostsCeded money NULL,			NetAcqCostsNPW money NULL,
			NetAcqCostsNPE money NULL,			DirectOpExpenses money NULL,
			AllocatedExpenses money NULL,		TotalGenAdminExp money NULL,
			StatUwProfit money NULL,			ChangeInDefCostGross money NULL,
			ChangeInDefCostCeded money NULL, 	ChangeInDefCost money NULL,
			GaapUwProfit money NULL,			CurrentAyUwProfit money NULL,
			IncurredClaims float NULL,			ULAE float NULL
		)
		
		-- Get all Possible Values for our dimensions into the temp table giving us a basis to join to
		INSERT INTO #TempWideGL	
			   (Period,	Segment,Region,	Office,	BusinessType, LineOfBusiness)
		SELECT
			Period,	Segment, Region, Office, BusinessType, LineOfBusiness
		FROM 
			dbo.StageGL
		WHERE
			IsActual = 1		-- Only Include non-budget figures
			AND IsRejected = 0	-- Disregard any rejected values
		GROUP BY
			Period,	Segment, Region, Office, BusinessType, LineOfBusiness
		
			
		-- Iterate through admin.DataImportAccountCodes and build all SunGL Measures into a wide temp table
		DECLARE MeasuresCursor CURSOR
			FOR SELECT 
				DISTINCT Measure,FieldName,Negate
			FROM 
				admin.DataImportAccountCodes 
			WHERE 
				ACode <> ''
				AND CalculateMeasure = 1

			OPEN MeasuresCursor
			FETCH NEXT FROM MeasuresCursor INTO @MeasureName,@FieldName,@Negate
			SET @CursorReturnCode = @@Fetch_Status

			WHILE @CursorReturnCode = 0
				BEGIN
				-- Check to see if we need to negate this number or not
				IF @Negate = 1
					BEGIN
						SET @NegateFactor = '-1'
					END
				ELSE
					BEGIN
						SET @NegateFactor = '1'
				END
				
				-- Craft a dynamic SQL Statement that inserts the current MeasureName & MeasureValue (from MeasureCursor) into our wide GL measure talbe
				SET @SQL = 'UPDATE fact	SET fact.' + @FieldName + ' = (ISNULL(stage.' + @FieldName + ',0) * ' + @NegateFactor + ') FROM #TempWideGL fact LEFT JOIN
					(SELECT Period, Segment, Region, Office, BusinessType, LineOfBusiness, SUM(Measure) as ' + @FieldName + ' FROM dbo.StageGL 	WHERE MeasureType = ''' + @MeasureName + ''' AND IsActual = 1 AND IsRejected = 0
						GROUP BY Period,Segment, Region, Office, BusinessType, LineOfBusiness) stage ON fact.Period = stage.Period AND fact.Segment = stage.Segment AND fact.Region = stage.Region AND fact.Office = stage.Office AND fact.BusinessType = stage.BusinessType AND fact.LineOfBusiness = stage.LineOfBusiness'
				
				-- Execute our crafted SQL Statement	
				EXEC ( @SQL )
				-- Get our next row
				FETCH NEXT FROM MeasuresCursor INTO @MeasureName,@FieldName,@Negate
				-- Check for status			
				SET @CursorReturnCode = @@Fetch_Status

			END
	 
		-- Cleanup after ourselves 
		CLOSE MeasuresCursor
		DEALLOCATE MeasuresCursor


		-- Now we iterate through admin.DataImportAccountCodes and process the calculated field that don't exist in SunGL
		DECLARE MeasuresCursor CURSOR
		FOR SELECT 
			FieldName,Expression,Negate 
		FROM 
			admin.DataImportAccountCodes 
		WHERE 
			Acode is null
			AND CalculateMeasure = 1
		ORDER by 
			SortOrder
			
		-- Process our records
		OPEN MeasuresCursor
			FETCH NEXT FROM MeasuresCursor INTO @FieldName,@Expression,@Negate	
			SET @CursorReturnCode = @@Fetch_Status
			
			WHILE @CursorReturnCode = 0
				BEGIN
					-- Check to see if we need to negate this number or not
					IF @Negate = 1
						BEGIN
							SET @NegateFactor = '-1'
						END
					ELSE
						BEGIN
							SET @NegateFactor = '1'
						END
				
					set @SQL = 'UPDATE #TempWideGL SET ' + @FieldName + ' = (' + @Expression + ') * ' + @NegateFactor
					
					-- Execute our SQL
					EXEC ( @SQL) 	
					
				-- Get our next row
				FETCH NEXT FROM MeasuresCursor INTO @FieldName,@Expression,@Negate
				-- Check for status			
				SET @CursorReturnCode = @@Fetch_Status

			END
	 
		-- Cleanup after ourselves 
		CLOSE MeasuresCursor
		DEALLOCATE MeasuresCursor

		
		-- This provides us with all possible combinations of intesections between the two data sets
		SELECT Period, Segment, Region, Office, BusinessType, LineOfBusiness
		INTO #Dims
		FROM (
			SELECT DISTINCT Period, Segment, Region, Office, BusinessType, LineOfBusiness From #TempWideGL 
				UNION
			SELECT DISTINCT d.Period, d.Segment, d.Region, d.Office, d.BusinessType, d.LineOfBusiness FROM dbo.StagePerformance p INNER JOIN dbo.StageDimension d ON p.DimensionID = d.DimensionID WHERE p.MeasureType = 'GAAP Underwriting Profit' And IsActual = 1 
		) sub
		
		-- Craft a query that compares #TempWideGL to the value that has been stored in the dashboard table
		SELECT 
			LEFT(dim.Period,4) as [Year],
			dim.Period, 
			dim.Segment, 
			dim.Region, 
			dim.Office, 
			dim.BusinessType, 
			dim.LineOfBusiness,
			GL.UWProfit,
			Dashboard.UWProfit,
			GL.UWProfit - Dashboard.UWProfit as Diff
		FROM
			#Dims dim
		LEFT JOIN
			(SELECT Period, Segment, Region, Office, BusinessType, LineOfBusiness, SUM(GaapUwPRofit) as UWProfit FROM  #TempWideGL GROUP BY Period, Segment, Region, Office, BusinessType, LineOfBusiness) GL
				ON dim.Period = GL.Period
				AND dim.Segment = GL.Segment
				AND dim.Region = GL.Region
				AND dim.Office = GL.Office
				AND dim.BusinessType = GL.BusinessType
				AND dim.LineOfBusiness = GL.LineOfBusiness	
		LEFT JOIN
			(SELECT d.Period, d.Segment, d.Region, d.Office, d.BusinessType, d.LineOfBusiness, SUM(p.Measure) as UWProfit FROM dbo.StagePerformance p INNER JOIN dbo.StageDimension d ON p.DimensionID = d.DimensionID WHERE p.MeasureType = 'GAAP Underwriting Profit' And IsActual = 1 GROUP BY d.Period, d.Segment, d.Region, d.Office, d.BusinessType, d.LineOfBusiness) Dashboard
				ON dim.Period = Dashboard.Period
				AND dim.Segment = Dashboard.Segment
				AND dim.Region = Dashboard.Region
				AND dim.Office = Dashboard.Office
				AND dim.BusinessType = Dashboard.BusinessType
				AND dim.LineOfBusiness = Dashboard.LineOfBusiness	
		ORDER BY
			1,2,3,4,5,6

	-- Clean up our temp tables
	drop table #Dims
	drop table #TempWideGL
	
    SET		nocount OFF

