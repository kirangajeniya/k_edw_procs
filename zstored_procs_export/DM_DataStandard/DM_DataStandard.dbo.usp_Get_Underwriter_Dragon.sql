-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Underwriter_Dragon


CREATE PROCEDURE dbo.usp_Get_Underwriter_Dragon
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

	SELECT
		KalidoID,
		GUID,
		'Dragon' as System,
		USR_LOGIN as CodeValue,
		USR_SIGNATURE_NAME as Description
	FROM OPENQUERY(
			Darwin_DW,'SELECT USR_LOGIN,USR_SIGNATURE_NAME FROM WH_ST.MVI_PL_USR')
		LEFT JOIN dbo.CodeCrossRef
			on USR_LOGIN = CodeCrossRef.CodeValue
END

