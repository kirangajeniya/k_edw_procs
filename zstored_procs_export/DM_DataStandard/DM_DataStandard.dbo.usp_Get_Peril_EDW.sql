-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Peril_EDW


CREATE PROCEDURE dbo.usp_Get_Peril_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		Peril.PerilID,
		Peril.GUID,
		Source.System, 
		Peril.CodeValue, 
		Peril.Description
	FROM         
		dbo.Peril
			INNER JOIN dbo.Source 
				ON Peril.SourceID = Source.SourceID 
			
END
