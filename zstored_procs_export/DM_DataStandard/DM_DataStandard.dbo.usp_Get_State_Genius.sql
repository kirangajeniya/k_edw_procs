-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_State_Genius


CREATE PROCEDURE dbo.usp_Get_State_Genius
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

     SELECT 
		KalidoID,
		GUID,
		'Genius' as System,
		AAAACD as CodeValue,
		AAAADS as Description		
	FROM OPENQUERY(Genius,'SELECT DISTINCT(AAAACD) as AAAACD, IFNULL(AAAADS,'''') as AAAADS 
			FROM ZHAADF00 WHERE AAAIFG = 3 AND AAA2C@ = ''USA''')
		LEFT JOIN dbo.CodeCrossRef
			on AAAACD = CodeCrossRef.CodeValue			
END
