-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Claimant_Dragon


CREATE PROCEDURE dbo.usp_Get_Claimant_Dragon
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

	SELECT
		ClaimantID,
		GUID,
		'Dragon' as System,
		CLAIMANT_ID as CodeValue,
		CLAIMANT_NAME as Description
	FROM OPENQUERY(
			Darwin_DW,'SELECT CLAIMANT_ID,CLAIMANT_NAME FROM WH_ST.MVI_CLAIMANT')
		LEFT JOIN dbo.Claimant
			on CONVERT(varchar,CLAIMANT_ID) = CodeValue	
						
END

