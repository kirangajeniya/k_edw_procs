-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Insured_Dragon


CREATE PROCEDURE dbo.usp_Get_Insured_Dragon
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

	SELECT
		KalidoID,
		GUID,
		'Dragon' as System,
		ACCID as CodeValue,
		ACCNAME as Description
	FROM OPENQUERY(
			Darwin_DW,'SELECT ACCID,ACCNAME FROM WH_ST.MVD_ACCOUNT')
		LEFT JOIN dbo.CodeCrossRef
			on CONVERT(varchar,ACCID) = CodeCrossRef.CodeValue	
						
END

