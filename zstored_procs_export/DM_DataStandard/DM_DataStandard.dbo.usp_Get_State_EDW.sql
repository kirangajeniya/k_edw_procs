-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_State_EDW


CREATE PROCEDURE dbo.usp_Get_State_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		State.StateID as KalidoID, 
		State.GUID, 
		Source.System, 
		State.CodeValue,
		State.Description
	FROM         
		dbo.State 
			INNER JOIN Source 
				ON dbo.State.SourceID = Source.SourceID 
			
END
