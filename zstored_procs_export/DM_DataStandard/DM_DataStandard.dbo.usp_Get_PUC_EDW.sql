-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_PUC_EDW


CREATE PROCEDURE dbo.usp_Get_PUC_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		PUC.PUCID as  KalidoID, 
		PUC.GUID, 
		Source.System, 
		PUC.CodeValue,
		PUC.Description
	FROM         
		dbo.PUC 
			LEFT JOIN Source 
				ON PUC.SourceID = Source.SourceID 

END
