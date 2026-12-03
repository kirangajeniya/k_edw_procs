-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Underwriter_Genius


CREATE PROCEDURE dbo.usp_Get_Underwriter_Genius
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

     SELECT 
		KalidoID,
		GUID,
		'Genius' as System,
		DPDPCD as CodeValue,
		DPDPDS as Description
	FROM OPENQUERY(
			Genius,'SELECT DPDPCD, DPDPDS FROM  ZHDPDF00 where DPDPCD<> '' ''')
		LEFT JOIN dbo.CodeCrossRef
			on DPDPCD = CodeCrossRef.CodeValue
END

