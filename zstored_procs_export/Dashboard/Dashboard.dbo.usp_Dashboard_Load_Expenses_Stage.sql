-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Load_Expenses_Stage


CREATE	PROCEDURE dbo.usp_Dashboard_Load_Expenses_Stage (@Verbose CHAR = NULL)
AS 

/**************************************************************************************************************************
**     Name:    usp_Dashboard_Load_Expenses_Stage
**     Desc:    Loads all expense data for the detail expense page
**     Tables:  
**
** 		dbo.StageGL
** 			The stage table for SunGL
**
**		admin.DataImportExpenseCodes
**			Contains all of the measures and business logic needed for the dashboard
**
**		Date:			Author:				Description:
**		----------		------------		-------------------------------------
**		10/26/2009		Jeff Devine		Initial Version
**		03/02/2010		Mike Lombard		Update to separate Expense data from Allocated Expense Data(written by Jeff) 
**		04/26/2010		Jeff Devine		Simplified by front-loading logic in the Holding Company procedure
**		04/28/2010		Jeff Devine		Final tweak to include pre-2009 Holding Company data
**              03/17/2011              Brent Dej               Allow this procedure to be re-run (for forecast updates)
**              12/03/2015              Brent Dej               SUN 6 changes
**              05/16/2018              Brent Dej               Incorporate IsRejected flag on GL data
**************************************************************************************************************************/


	--	Get rid of performance killing displays
    SET		nocount ON
    

	/*
	* 
	* Step 1 - Clear out the staging table
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT 'Truncating table dbo.StageExpenses'
		END
	
	TRUNCATE TABLE dbo.StageExpenses
 

	/*
	* 
	* Step 6 - Load all Expense data from StageGL 2009 and after
	*
	*/
	IF @Verbose IS NOT NULL 
		BEGIN
			PRINT ' - Loading Expenses Details for 2009 and after'
		END
		
	INSERT INTO dbo.StageExpenses
	SELECT 
		dim.DimensionID,
		code.ExpenseCategory,
		gl.JournalDesc,
		gl.JournalRef,
		code.Name,
		gl.Measure as Amount,
		code.NumberFormat,
		code.Multiplier,
		gl.IsActual,
		gl.IsBudget,
		code.Negate,
		code.SortOrder,
		code.BoldReportLine
	FROM 
		dbo.StageGL gl
	INNER JOIN 
		admin.DataImportExpenseCodes code
			on gl.AccountCode = code.AccountCode
	INNER JOIN 
		dbo.StageDimension dim
			on gl.Period = dim.Period
			AND gl.Segment = dim.Segment
			AND gl.Region = dim.Region
			AND gl.Office = dim.Office
			AND gl.BusinessType = dim.BusinessType
			AND gl.LineOfBusiness = dim.LineOfBusiness
	WHERE gl.LineOfBusiness <> 'Not Coded'	-- Get's rid of transactions we don't want (we've already sorted holding company setting to a valid LOB)
           AND gl.IsRejected = 0
	ORDER BY
		DimensionID,SortOrder,IsBudget
		
			
	--
	-- Logic Complete
	--
	
    SET		nocount OFF
