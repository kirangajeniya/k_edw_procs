-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Underwriter_EDW


CREATE PROCEDURE dbo.usp_Get_Underwriter_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		Underwriter.UnderwriterID as KalidoID, 
		Underwriter.GUID, 
		Source.System, 
		Underwriter.CodeValue, 
		Underwriter.Description
	FROM         
		Underwriter 
			LEFT JOIN Source 
				ON Underwriter.SourceID = Source.SourceID 
			
END
