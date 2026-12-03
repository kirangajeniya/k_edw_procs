-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_AddressType_EDW


CREATE PROCEDURE dbo.usp_Get_AddressType_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		AddressType.AddressTypeID,
		AddressType.GUID,
		Source.System, 
		AddressType.CodeValue, 
		AddressType.Description
	FROM         
		dbo.AddressType
			INNER JOIN dbo.Source 
				ON AddressType.SourceID = Source.SourceID 
			
END
