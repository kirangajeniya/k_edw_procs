-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Claimant_Genius


CREATE PROCEDURE dbo.usp_Get_Claimant_Genius
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

     SELECT 
		KalidoID,
		GUID,
		'Genius' as System,
		NZNACD as CodeValue,
		NCLHNM as Description
	FROM OPENQUERY(Genius,' 
			SELECT DISTINCT(NZNACD) as NZNACD, IFNULL(NCLHNM,'''') as NCLHNM 
			FROM ZNNCDF00 INNER JOIN ZNNZDF00  on NCNACD = NZNACD 
			INNER JOIN ZUNIDF00 on NCNACD = NINACD AND NINUCD = ''CLM''')
		LEFT JOIN dbo.CodeCrossRef
			on NZNACD = CodeCrossRef.CodeValue
END
