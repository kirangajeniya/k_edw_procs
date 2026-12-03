-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_ConstructionRMSIND_EDW


CREATE PROCEDURE dbo.usp_Get_ConstructionRMSIND_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		ConstructionRMSIND.ConstructionRMSINDID, 
		ConstructionRMSIND.GUID, 
		Source.System, 
		ConstructionRMSIND.CodeValue, 
		ConstructionRMSIND.Description
	FROM         
		dbo.ConstructionRMSIND
			INNER JOIN dbo.Source 
				ON ConstructionRMSIND.SourceID = Source.SourceID 

END
