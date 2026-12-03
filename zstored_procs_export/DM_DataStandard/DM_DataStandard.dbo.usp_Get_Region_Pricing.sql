-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Region_Pricing


CREATE PROCEDURE dbo.usp_Get_Region_Pricing
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		r.RegionID,
		r.GUID,
		'Pricing' as System, 
		r.CodeValue, 
		p.Description
	FROM         
		dbo.Region r
			INNER JOIN Pricing.RegionMap  m
				ON m.EdwRegionCode = r.CodeValue
			INNER JOIN Pricing.Region p
				on p.CodeValue = m.RegionCode
			
END
