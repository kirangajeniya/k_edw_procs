-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_LineOfBusiness_EDW


CREATE PROCEDURE dbo.usp_Get_LineOfBusiness_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		LineOfBusiness.LineOfBusinessID as KalidoID, 
		LineOfBusiness.GUID, 
		Source.System, 
		LineOfBusiness.CodeValue,
		LineOfBusiness.Description
	FROM         
		dbo.LineOfBusiness 
			LEFT JOIN Source 
				ON LineOfBusiness.SourceID = Source.SourceID 
			
END
