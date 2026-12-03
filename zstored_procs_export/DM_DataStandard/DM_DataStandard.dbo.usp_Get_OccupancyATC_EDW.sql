-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_OccupancyATC_EDW


CREATE PROCEDURE dbo.usp_Get_OccupancyATC_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		OccupancyATC.OccupancyATCID, 
		OccupancyATC.GUID, 
		Source.System, 
		OccupancyATC.CodeValue, 
		OccupancyATC.Description
	FROM         
		dbo.OccupancyATC
			INNER JOIN dbo.Source 
				ON OccupancyATC.SourceID = Source.SourceID 

END
