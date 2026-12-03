-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Currency_Genius


CREATE PROCEDURE dbo.usp_Get_Currency_Genius
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

     SELECT 
		KalidoID,
		GUID,
		'Genius' as System,
		CACUCD as CodeValue,
		CAT8TX as Description		
	FROM OPENQUERY(Genius,'SELECT DISTINCT(CACUCD) as CACUCD, IFNULL(CAT8TX,'''') as CAT8TX 
			FROM ZACADF00')
		LEFT JOIN dbo.CodeCrossRef
			on CACUCD = CodeCrossRef.CodeValue
			
END
