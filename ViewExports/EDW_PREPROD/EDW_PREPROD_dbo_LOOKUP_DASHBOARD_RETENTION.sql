
-- drop VIEW [dbo].[LOOKUP_DASHBOARD_RETENTION]
CREATE VIEW [dbo].[LOOKUP_DASHBOARD_RETENTION]
AS
    
     SELECT
		d.Segment,
		d.Region,
		d.Office,
		d.LineOfBusiness,
		d.Period
		, r.*
		From 
			dashboard.dbo.StageRetention r
		Inner join 
			dashboard.dbo.StageDimension d
		On 
			r.DimensionID = d.DimensionID


