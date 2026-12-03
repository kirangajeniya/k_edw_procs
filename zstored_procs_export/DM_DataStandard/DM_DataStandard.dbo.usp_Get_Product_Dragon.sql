-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Product_Dragon


CREATE PROCEDURE dbo.usp_Get_Product_Dragon
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

	SELECT
		KalidoID,
		GUID,
		'Dragon' as System,
		PRODUCTCODE as CodeValue,
		PRODUCTNAME as Description
	FROM OPENQUERY(	DRAGON,'SELECT PRODUCTCODE,PRODUCTNAME FROM DW_ST.PRODUCT')
		LEFT JOIN dbo.CodeCrossRef
			on PRODUCTCODE = CodeCrossRef.CodeValue			

END

