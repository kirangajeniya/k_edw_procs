-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_Get_Product_EDW


CREATE PROCEDURE dbo.usp_Get_Product_EDW
AS
BEGIN
	-- SET NOCOUNT ON added to prevent extra result sets from
	-- interfering with SELECT statements.
	SET NOCOUNT ON;

    SELECT	
		Product.ProductID as KalidoID, 
		Product.GUID, 
		Source.System, 
		Product.CodeValue,
		Product.Description
	FROM         
		dbo.Product 
			LEFT JOIN Source 
				ON Product.SourceID = Source.SourceID 
			
END
