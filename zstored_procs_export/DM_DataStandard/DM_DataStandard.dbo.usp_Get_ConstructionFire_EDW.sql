-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_ConstructionFire_EDW


CREATE PROCEDURE dbo.usp_Get_ConstructionFire_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		ConstructionFire.ConstructionFireID, 
		ConstructionFire.GUID, 
		Source.System, 
		ConstructionFire.CodeValue, 
		ConstructionFire.Description
	FROM         
		dbo.ConstructionFire
			INNER JOIN dbo.Source 
				ON ConstructionFire.SourceID = Source.SourceID 
			
END
