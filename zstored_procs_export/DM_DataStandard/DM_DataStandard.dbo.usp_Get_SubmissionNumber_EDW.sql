-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_SubmissionNumber_EDW


CREATE PROCEDURE dbo.usp_Get_SubmissionNumber_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

	SELECT	
		p.SubmissionNumberID as KalidoID, 
		p.GUID, 
		s.System,
		p.CodeValue,
		p.Description
	FROM         
		dbo.SubmissionNumber p
			LEFT JOIN dbo.Source s
				ON p.SourceID = s.SourceID 
			
END

