-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_OccupancySIC_EDW


CREATE PROCEDURE dbo.usp_Get_OccupancySIC_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		OccupancyRMS.OccupancyRMSID, 
		OccupancyRMS.GUID, 
		Source.System, 
		OccupancyRMS.CodeValue, 
		OccupancyRMS.Description
	FROM         
		dbo.OccupancyRMS
			INNER JOIN dbo.Source 
				ON OccupancyRMS.SourceID = Source.SourceID 

END
