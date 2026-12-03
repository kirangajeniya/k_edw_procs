-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Insured_EDW


CREATE PROCEDURE dbo.usp_Get_Insured_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		InsuredID as KalidoID, 
		Insured.GUID, 
		Source.System, 
		CodeValue, 
		Description, 
		'InsuredAddress' as TypeDescription, 
		Address1,
		Address2,
		City,
		StateName as State,
		StateID as Abbreviation,
		PostalCode,
		CountryID as CountryCode,
		CountryName as Country
	FROM         
		dbo.Insured 
			INNER JOIN Source 
				ON Insured.SourceID = Source.SourceID 

END
