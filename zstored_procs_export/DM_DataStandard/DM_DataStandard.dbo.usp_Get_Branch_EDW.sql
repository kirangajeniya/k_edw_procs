-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Branch_EDW


CREATE PROCEDURE dbo.usp_Get_Branch_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		Branch.BranchID, 
		Branch.GUID, 
		Source.System, 
		Branch.CodeValue, 
		Branch.Description
	FROM         
		dbo.Branch 
			INNER JOIN dbo.Source 
				ON Branch.SourceID = Source.SourceID 
    where branch.active = 1
				
END

