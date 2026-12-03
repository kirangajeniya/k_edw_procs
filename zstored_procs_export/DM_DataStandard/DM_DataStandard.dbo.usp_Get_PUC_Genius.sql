-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_PUC_Genius


CREATE PROCEDURE dbo.usp_Get_PUC_Genius
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

     SELECT 
		KalidoID,
		GUID,
		'Genius' as System,
		C3C3CD as CodeValue,
		C3C3DS as Description		
	FROM OPENQUERY(Genius,'SELECT C3C3CD, C3C3DS FROM zhc3df00 AS L INNER JOIN zhk3df00 AS G ON L.c3c3cd = G.k3k3mb WHERE G.K3C3GC = ''PROP''')
		LEFT JOIN dbo.CodeCrossRef
			on C3C3CD = CodeCrossRef.CodeValue
END
