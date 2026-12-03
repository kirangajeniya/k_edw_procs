-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Claimant_EDW


CREATE PROCEDURE dbo.usp_Get_Claimant_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		Claimant.ClaimantID, 
		Claimant.GUID, 
		Source.System, 
		Claimant.CodeValue, 
		Claimant.Description, 
		'ClaimantAddress' as AddresType, 
		Claimant.Address1, 
		Claimant.Address2, 
		Claimant.City, 
		Claimant.StateName as State, 
		Claimant.StateID as Abbreviation, 
		Claimant.PostalCode, 
		Claimant.CountryID as CountryCode, 
		Claimant.CountryName as Country
	FROM         
		Claimant 
			INNER JOIN Source 
				ON Claimant.SourceID = Source.SourceID 
				

END
