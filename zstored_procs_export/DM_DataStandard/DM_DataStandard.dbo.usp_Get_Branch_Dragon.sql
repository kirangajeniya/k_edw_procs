-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Branch_Dragon


CREATE PROCEDURE dbo.usp_Get_Branch_Dragon
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

	SELECT
		BranchId,
		GUID,
		'Dragon' as System,
		upper(substring(branchdesc,CHARINDEX(' ', branchdesc)+1, 8)) as CodeValue,
		branchdesc as Description
	FROM OPENQUERY(
			Dragon,'SELECT DISTINCT branchdesc from DW_ST.V_EDW_SUBMISSION_FULL')
		LEFT JOIN dbo.Branch
			on upper(substring(branchdesc,CHARINDEX(' ', branchdesc)+1, 8)) = CodeValue						
END

