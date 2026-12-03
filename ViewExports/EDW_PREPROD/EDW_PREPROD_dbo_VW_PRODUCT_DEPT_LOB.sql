
CREATE VIEW [dbo].[VW_PRODUCT_DEPT_LOB]
AS

               SELECT   
  [Product Group Code] ,
	min([Product Group Name]) as [Product Group Name] ,
	min([Product Department Name]) as [Product Department Name] ,
	[Product Department Code],
	min(LOB) as LOB ,
	[LOB Code]
  FROM 
  EDW_PREPROD.dbo.LOOKUP_PRODUCT_DEPT_LOB
  group by
  [Product Group Code] ,
  [Product Department Code],
	[LOB Code]
            
            
            
