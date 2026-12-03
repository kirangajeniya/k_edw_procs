-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_ConstructionRMS_EDW


CREATE PROCEDURE dbo.usp_Get_ConstructionRMS_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		ConstructionRMS.ConstructionRMSID, 
		ConstructionRMS.GUID, 
		Source.System, 
		ConstructionRMS.CodeValue, 
		ConstructionRMS.Description
	FROM         
		dbo.ConstructionRMS
			INNER JOIN dbo.Source 
				ON ConstructionRMS.SourceID = Source.SourceID 

END
