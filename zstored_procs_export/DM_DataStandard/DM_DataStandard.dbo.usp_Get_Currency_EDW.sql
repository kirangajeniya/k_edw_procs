-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Currency_EDW


CREATE PROCEDURE dbo.usp_Get_Currency_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		Currency.CurrencyID as KalidoID, 
		Currency.GUID, 
		Source.System, 
		Currency.CodeValue, 
		Currency.Description
	FROM         
		dbo.Currency 
			LEFT JOIN Source 
				ON Currency.SourceID = Source.SourceID 
			
END
