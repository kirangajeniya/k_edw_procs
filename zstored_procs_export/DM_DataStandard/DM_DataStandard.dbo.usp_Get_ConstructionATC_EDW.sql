-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_ConstructionATC_EDW


CREATE PROCEDURE dbo.usp_Get_ConstructionATC_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		ConstructionAtc.ConstructionAtcID, 
		ConstructionAtc.GUID, 
		Source.System, 
		ConstructionAtc.CodeValue, 
		ConstructionAtc.Description
	FROM         
		dbo.ConstructionATC
			INNER JOIN dbo.Source 
				ON ConstructionAtc.SourceID = Source.SourceID 
			
END
