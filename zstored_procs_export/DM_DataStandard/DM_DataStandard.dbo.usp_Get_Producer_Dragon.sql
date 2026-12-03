-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Producer_Dragon


CREATE PROCEDURE dbo.usp_Get_Producer_Dragon
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

	SELECT
		KalidoID,
		GUID,
		'Dragon' as System,
		PRODID as CodeValue,
		PRODNAME as Description
	FROM OPENQUERY(
			Darwin_DW,'SELECT PRODID,PRODNAME FROM WH_ST.MVD_PRODUCER')
		LEFT JOIN dbo.CodeCrossRef
			on CONVERT(varchar,PRODID) = CodeCrossRef.CodeValue	
						
END

