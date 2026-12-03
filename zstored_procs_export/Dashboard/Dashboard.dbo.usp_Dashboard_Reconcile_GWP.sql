-- Database: Dashboard
-- Schema: dbo
-- Procedure: usp_Dashboard_Reconcile_GWP


CREATE PROCEDURE [dbo].[usp_Dashboard_Reconcile_GWP]
AS 

/**********************************************************************************
**     Name:    usp_Dashboard_Reconcile_GWP
**     Desc:    Compares GWP between EDW and the GL
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     01/25/2010    Jeff Devine          Initial Version
**     08/12/2015    Brent Dej            Filter out spurious GL dimensions
**
**********************************************************************************/

	--	Get rid of performance killing displays
    SET		nocount ON

      DECLARE @PeriodEnd CHAR(7)
      SELECT @PeriodEnd = ParameterValue
         FROM admin.BuildParameters
         WHERE ParameterName = 'GLActualsStop'


	-- This bit calculates the EDW vs GL Premium MINUS any GL Adjustments
	SELECT 
		LEFT(dim.Period,4) as Year,
		dim.Period,
		dim.Segment,
		dim.Region,
		dim.Office,
		dim.BusinessType,
		dim.LineOfBusiness,
		SUM(IsNull(Measure,0) * Allocation) as PremiumGL,
		SUM(pol.PremiumByPolicy) as PremiumEDW,
		SUM(IsNull(Measure,0) * Allocation) - SUM(pol.PremiumByPolicy) as Diff
	FROM
		dbo.StagePolicy pol	
	INNER JOIN
		dbo.StageDimension dim
			ON dim.DimensionID = pol.DimensionID
	LEFT OUTER JOIN
		dbo.StagePerformance gl	
			ON dim.DimensionID = gl.DimensionID AND gl.Measure <> 0
	WHERE
		gl.IsActual = 1
		AND gl.MeasureType = 'Premiums Written - Gross'
		AND PremiumByPolicy <> 0		-- The last two make sure we DON'T include SunGL adjustments
		
                AND dim.Period <= @PeriodEnd
	GROUP BY 
		dim.Period,
		dim.Segment,
		dim.Region,
		dim.Office,
		dim.BusinessType,
		dim.LineOfBusiness
		
	UNION
	-- This bit picks up the SunGL adjustments which always take the GL value
	SELECT 
		LEFT(dim.Period,4) as Year,
		dim.Period,
		dim.Segment,
		dim.Region,
		dim.Office,
		dim.BusinessType,
		dim.LineOfBusiness,
		SUM(Measure * Allocation) as PremiumGL,
		SUM(Measure * Allocation) as PremiumEDW,
		SUM(Measure * Allocation) - SUM(Measure * Allocation) as Diff
	FROM
		dbo.StagePolicy pol	
	INNER JOIN
		dbo.StageDimension dim
			ON dim.DimensionID = pol.DimensionID
	INNER JOIN
		dbo.StagePerformance gl	
			ON dim.DimensionID = gl.DimensionID
	WHERE
		gl.IsActual = 1
		AND gl.MeasureType = 'Premiums Written - Gross'
		AND PolicySource  = 'SunGL' 
		AND PremiumByPolicy = 0
		AND Allocation = 1 -- This makes sure we ONLY get GL Adjustments that are fully allocated
                AND dim.Period <= @PeriodEnd
	GROUP BY 
		dim.Period,
		dim.Segment,
		dim.Region,
		dim.Office,
		dim.BusinessType,
		dim.LineOfBusiness	
	
    SET		nocount OFF


