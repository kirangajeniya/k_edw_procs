-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Load_GL_Measures


CREATE	PROCEDURE dbo.usp_Dashboard_Load_GL_Measures (@Verbose CHAR = NULL, @PrintOnly CHAR = NULL)
AS 

		-- Update to include new measure for 2020-01-01 request from Durnferd

	--	Get rid of performance killing displays
    SET		nocount ON

	-- Load All measures
	DECLARE @FieldName varchar(50),
			@MeasureName varchar(50),
			@Expression varchar(500),
			@SQL varchar(4000),
			@ReturnCode INT,
			@CursorReturnCode INT,
			@NegateFactor varchar(2),
			@Negate BIT

	/*
	* 
	* Step 1 - Create a temp table to load our measures in a flat table, this is needed for the calculated fields
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT 'Creating #TempWideGL Table'
		END
		
	CREATE TABLE #TempWideGL (
		DimensionID bigint NOT NULL, YearOfAccount varchar(15) NOT NULL, AccidentYear varchar(15) NOT NULL, FairfaxReportGroup varchar(15) NOT NULL, IsActual int NOT NULL, IsBudget int NOT NULL,				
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
		ReportedLossRatio float NULL,		LossRatioNet float NULL,
		AcqCostRatioStatNet float NULL,		GAExpenseRatioStat float NULL,
		ExpenseRatioStat float NULL,		CombinedRatioStat float NULL,
		AcqCostRatioGaapNet float NULL,		DirectGAExpenseGaap float NULL,
		IndirectGAExpenseGaap float NULL,	ExpenseRatioGaap float NULL,
		CombinedRatioGaapAy float NULL,		CombinedRatioGaap float NULL,
		CededPremiumPercent float NULL,		CededAcqCostRatioGaap float NULL,
		CededAcqCostRatioStat float NULL,	IncurredClaims float NULL,
		ULAE float NULL,			-- PremiumsEarnedGross money NULL,
		-- GrossAcqCostsW money NULL,			GrossAcqCostsE money NULL,
		-- LossRatioGross float NULL,		
		GrossPremiumEarned money NULL,
		GrossLossesIncurred money NULL,		GrossAcqCostsNPW money NULL,
		GrossAcqCostsNPE money NULL, 		GrossGaapUwProfit money NULL,
		GrossPriorPeriodDevelopment money NULL,	GrossCurrentAyUwProfit money NULL,
		ReportedLossRatioGross float NULL,	LossRatioGross float NULL,
		AcqCostRatioStatNetGross float NULL,	GAExpenseRatioStatGross float NULL,
		ExpenseRatioStatGross float NULL,	CombinedRatioStatGross float NULL, 
		AcqCostRatioGaapGross float NULL,	DirectGAExpenseGaapGross float NULL,
		IndirectGAExpenseGaapGross float NULL,	ExpenseRatioGaapGross float NULL,
		CombinedRatioGaapAyGross float NULL,	CombinedRatioGaapGross float NULL,
                ChangeInULAEReserve float NULL,         ULAECeded float NULL,
                ChangeInULAEReserveCeded float NULL,    LossRatioGrossExclPPDULAE float NULL,
                LossRatioNetExclPPDULAE  float NULL,
                OtherRevenues  money NULL, OtherExpenses  money NULL,
                GAAPProfit money NULL, GrossGAAPProfit money NULL,
                CededWrittenPremiumMinXOL money NULL, ChangeInUeprCededMinXOL money NULL,  -- Nov 07, 2014
                CurrentPeriodDevelopment money NULL, GrossCurrentPeriodDevelopment money NULL, -- Apr 12, 2018
               LosOnRetroactiveRI_LPT_ADC MONEY null
			   )
	
 
        -- create list of GL specific dimensions to accommodate partial build
        SELECT DISTINCT DimensionID, YearOfAccount, AccidentYear, FairfaxReportGroup 
            INTO #tmpDimension
        FROM Dashboard.dbo.StagePerformance

        -- remove any existing dummy records (they will get re-created)
        DELETE FROM Dashboard.dbo.StagePerformance
        WHERE IsActual = 0 AND IsBudget = 0


	/*
	* 
	* Step 2 - Loaded up #TempWideGL with all the possible periods and dimensions combos we'll have 
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Loading #TempWideGL with all possible Time/Dimension combos'
		END
	

	INSERT INTO #TempWideGL	
		   (DimensionID,YearOfAccount,AccidentYear, FairfaxReportGroup,IsActual,IsBudget)
	SELECT  
		stg.DimensionID, stg.YearOfAccount, stg.AccidentYear, stg.FairfaxReportGroup, stg.IsActual, stg.IsBudget
	FROM 
		dbo.StagePerformance stg
	INNER JOIN
		dbo.StageDimension dim
			on stg.DimensionID = dim.DimensionID
	GROUP BY
		stg.DimensionID, stg.YearOfAccount, stg.AccidentYear, stg.FairfaxReportGroup, stg.IsActual, stg.IsBudget
	ORDER BY
		stg.DimensionID
	
	
	/*
	* 
	* Step 3 - Now we iterate through admin.DataImportAccountCodes and process the business logic for each field
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Loading all GL Measures into #TempWideGL columns'
		END
		
	-- Construct a cursor to iterate through our mappings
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
				(SELECT DimensionID, YearOfAccount, AccidentYear, FairfaxReportGroup, IsActual, IsBudget, SUM(Measure) as ' + @FieldName + ' FROM dbo.StagePerformance WHERE MeasureType = ''' + @MeasureName + ''' GROUP BY DimensionID,YearOfAccount,AccidentYear, FairfaxReportGroup,IsActual,IsBudget) stage		
				ON fact.DimensionID = stage.DimensionID AND fact.YearOfAccount = stage.YearOfAccount AND fact.AccidentYear = stage.AccidentYear AND fact.FairfaxReportGroup = stage.FairfaxReportGroup AND fact.IsActual = stage.IsActual AND fact.IsBudget = stage.IsBudget'

				-- Execute the crafted SQL statement
				IF @PrintOnly IS NULL 
					BEGIN
						EXEC ( @SQL )
						SET @ReturnCode = @@Error
					END
				ELSE
					-- For Debugging Purposes, print th SQL
					BEGIN
						PRINT ( @SQL )
					END
		 
			-- Get our next row
			FETCH NEXT FROM MeasuresCursor INTO @MeasureName,@FieldName,@Negate
			-- Check for status			
			SET @CursorReturnCode = @@Fetch_Status

		END
 
	-- Cleanup after ourselves 
	CLOSE MeasuresCursor
	DEALLOCATE MeasuresCursor


	/*
	* 
	* Step 3 - Now we iterate through admin.DataImportAccountCodes and process the calculated field that don't exist in SunGL
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Loading all Calculated Measures into #TempWideGL columns'
		END
		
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
				
				-- Execute the crafted SQL statement
				IF @PrintOnly IS NULL 
					BEGIN
						EXEC ( @SQL )
						SET @ReturnCode = @@Error
					END
				ELSE
					-- For Debugging Purposes, print th SQL
					BEGIN
						PRINT ( @SQL )
					END

		-- Get our next row
			FETCH NEXT FROM MeasuresCursor INTO @FieldName,@Expression,@Negate
			-- Check for status			
			SET @CursorReturnCode = @@Fetch_Status

		END
 
	-- Cleanup after ourselves 
	CLOSE MeasuresCursor
	DEALLOCATE MeasuresCursor

	/*
	* 
	* Step 4 - Now we colapse it all down back into a new staging table
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Loading all #TempWideGL columns into deep dbo.StagePerformance'
		END
	
	-- Remove all of the values in 
	IF @PrintOnly IS NULL 
	BEGIN
		TRUNCATE TABLE dbo.StagePerformance
	END
	
	-- Create our cursor, same verse same as the second first
	DECLARE MeasuresCursor CURSOR
	FOR SELECT 
		DISTINCT Measure,FieldName 
	FROM 
		admin.DataImportAccountCodes
	WHERE 
		CalculateMeasure = 1 
		
	-- Process our records
	OPEN MeasuresCursor
		FETCH NEXT FROM MeasuresCursor INTO @MeasureName,@FieldName	
		SET @CursorReturnCode = @@Fetch_Status
	
		WHILE @CursorReturnCode = 0
			BEGIN
				-- Crafted SQL
				set @SQL = 'INSERT INTO dbo.StagePerformance (DimensionID,MeasureType,Measure,IsActual,IsBudget,YearOfAccount, AccidentYear, FairfaxReportGroup) 
					SELECT DimensionID, ''' + @MeasureName + '''as MeasureType, ISNULL(' + @FieldName + ',0) as Measure,IsActual,IsBudget, YearOfAccount, AccidentYear, FairfaxReportGroup FROM #TempWideGL ORDER BY DimensionID, YearOfAccount, AccidentYear, FairfaxReportGroup, MeasureType,IsBudget'
				
				-- Execute the crafted SQL statement
				IF @PrintOnly IS NULL 
					BEGIN
						EXEC ( @SQL )
						SET @ReturnCode = @@Error
					END
				ELSE
					-- For Debugging Purposes, print th SQL
					BEGIN
						PRINT ( @SQL )
					END

			-- Get our next row
			FETCH NEXT FROM MeasuresCursor INTO @MeasureName,@FieldName	
			-- Check for status			
			SET @CursorReturnCode = @@Fetch_Status

			END
 
	-- Cleanup after ourselves 
	CLOSE MeasuresCursor
	DEALLOCATE MeasuresCursor
	
	-- Finally we drop our temp table
	DROP TABLE #TempWideGL
	
	-- As final step, load all "Dummy" records for Ratios. This will give us the measure entry in QlikView and we use variables
	-- inside QlikView to calc the ratios on the fly
	INSERT INTO dbo.StagePerformance
	SELECT 
		DimensionID,
		act.MeasureType,
		0 as Measure,
		0 as IsActual,
		0 as IsBudget, 
                YearOfAccount, 
                AccidentYear,
                FairfaxReportGroup
	FROM 
		#tmpDimension
	CROSS JOIN
		(SELECT DISTINCT Measure as MeasureType from admin.DataImportAccountCodes WHERE CalculateMeasure = 0) act
	
	--
	-- Logic Complete
	--

    SET		nocount OFF


