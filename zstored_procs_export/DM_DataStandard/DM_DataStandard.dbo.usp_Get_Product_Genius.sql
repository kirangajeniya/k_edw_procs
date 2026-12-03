-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Product_Genius


CREATE PROCEDURE dbo.usp_Get_Product_Genius
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

     SELECT 
		KalidoID,
		GUID,
		'Genius' as System,
		KPPRCO as CodeValue,
		KPKSLN as Description		
	FROM OPENQUERY(Genius,'SELECT DISTINCT(KPPRCO) as KPPRCO, IFNULL(KPKSLN,'''') as KPKSLN 
			FROM ZPKPDF00 ORDER BY KPKSLN')
		LEFT JOIN dbo.CodeCrossRef
			on KPPRCO = CodeCrossRef.CodeValue
		

			
END
