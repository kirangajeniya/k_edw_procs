
/*****************************************************************************
      **
      **          Date:       Author:       Description:
      **          ----------  ------------  ---------------------------------------
      **          10/21/15    Mohamamd Mahmood	Convert columns to Varchar 4000 from Varchar Max.
     
      ******************************************************************************/
CREATE VIEW [dbo].[VW_PRODUCT_DEPT_LOB_COGNOS]
AS 
SELECT  DISTINCT /*PRODDEPT_BE ,*/
                "Product Group Code" ,
                "Product Group Name" ,
                "Product Department Name" ,
                "Product Department Code",
               /* LOB_BE ,*/
                LOB ,
                "LOB Code"
  FROM [EDW_PREPROD].dbo.LOOKUP_PRODUCT_DEPT_LOB
