-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_LineOfBusiness_Genius


CREATE PROCEDURE dbo.usp_Get_LineOfBusiness_Genius
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

     SELECT 
		KalidoID,
		GUID,
		'Genius' as System,
		C2C2CD as CodeValue,
		C2C2DS as Description		
	FROM OPENQUERY(Genius,'SELECT DISTINCT(C2C2CD) as C2C2CD, IFNULL(C2C2DS,'''') as C2C2DS 
			FROM ZHC2DF00 ORDER BY C2C2CD')
		LEFT JOIN dbo.CodeCrossRef
			on C2C2CD = CodeCrossRef.CodeValue
	
				
END
