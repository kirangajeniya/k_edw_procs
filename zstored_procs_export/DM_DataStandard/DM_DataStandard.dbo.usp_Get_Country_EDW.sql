-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Country_EDW


CREATE PROCEDURE dbo.usp_Get_Country_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		Country.CountryID as  KalidoID, 
		Country.GUID, 
		Source.System, 
		Country.CodeValue,
		Country.Description
	FROM         
		dbo.Country 
			INNER JOIN Source 
				ON Country.SourceID = Source.SourceID 			
END
