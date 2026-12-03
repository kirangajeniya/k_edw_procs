-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Branch_Genius


CREATE PROCEDURE dbo.usp_Get_Branch_Genius
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

     SELECT 
		BranchID,
		GUID,
		'Genius' as System,
		NANACD as CodeValue,
		NANANM as Description
	FROM OPENQUERY(
			Genius,'select NANACD, NANANM from ZNNADF00 join ZNNUDF00 on NANACD=NUNACD and NUNUCD = ''BRH'''
		)
		LEFT JOIN dbo.Branch
			on NANACD = CodeValue
END
