-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Producer_EDW


CREATE PROCEDURE dbo.usp_Get_Producer_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		Producer.ProducerID as KalidoID, 
		Producer.GUID, 
		Source.System, 
		Producer.CodeValue, 
		Producer.Description, 
		'BrokerAddress' as TypeDescription, 
		Producer.Address1, 
		Producer.Address2, 
		Producer.City, 
		Producer.StateName as State, 
		Producer.StateID as Abbreviation, 
		Producer.PostalCode, 
		Producer.CountryID as CountryCode, 
		Producer.CountryName as Country
	FROM         
		Producer 
			INNER JOIN Source 
				ON Producer.SourceID = Source.SourceID 

END
