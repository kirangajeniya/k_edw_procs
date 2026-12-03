-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Peril_Genius


CREATE PROCEDURE dbo.usp_Get_Peril_Genius
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

     SELECT 
		PerilID,
		GUID,
		'Genius' as System,
		a as CodeValue,
		AVAVDS as Description		
	FROM OPENQUERY(Genius,'SELECT DISTINCT(AVAVDS) as a, IFNULL(AVAVDS,'''') as AVAVDS 
			FROM ZHAVDF00 WHERE AVVLCD=''PC'' ORDER BY AVAVDS')
		LEFT JOIN dbo.Peril 
			on AVAVDS = CodeValue
		
END
