-- Database: DM_DataStandard
-- Schema: dbo
-- Procedure: usp_get_ProductLine_EDW


CREATE PROC dbo.usp_get_ProductLine_EDW
AS 
SELECT 
  ProductLine.ProductLineID as  KalidoID, 
  ProductLine.GUID, 
  Source.System, 
  ProductLine.CodeValue,
  ProductLine.Description
FROM         
  dbo.ProductLine 
   INNER JOIN Source 
    ON ProductLine.SourceID = Source.SourceID
ORDER BY
   ProductLine.ProductLineID

