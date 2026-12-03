-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Region_EDW


CREATE PROCEDURE dbo.usp_Get_Region_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		Region.RegionID,
		Region.GUID,
		Source.System, 
		Region.CodeValue, 
		Region.Description
	FROM         
		dbo.Region
			INNER JOIN dbo.Source 
				ON Region.SourceID = Source.SourceID 
			
END
