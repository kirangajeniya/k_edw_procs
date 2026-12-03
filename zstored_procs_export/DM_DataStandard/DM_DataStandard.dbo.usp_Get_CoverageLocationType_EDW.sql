-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_CoverageLocationType_EDW


CREATE PROCEDURE dbo.usp_Get_CoverageLocationType_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		c.CoverageLocationTypeID, 
		c.GUID, 
		s.System, 
		c.CodeValue, 
		c.Description
	FROM         
		dbo.CoverageLocationType c
			INNER JOIN dbo.Source s
				ON c.SourceID = s.SourceID 
			
END
