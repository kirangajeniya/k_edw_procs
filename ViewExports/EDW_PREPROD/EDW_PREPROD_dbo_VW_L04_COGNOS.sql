
/*****************************************************************************
      **
      **          Date:       Author:       Description:
      **          ----------  ------------  ---------------------------------------
      **          10/21/15    Mohamamd Mahmood	Convert columns to Varchar 4000 from Varchar Max.
     
      ******************************************************************************/
CREATE VIEW [dbo].[VW_L04_COGNOS]
AS 
SELECT DISTINCT [L4]  COLLATE DATABASE_DEFAULT as L04
      ,[L4_Name] as L04_Name
  FROM [DM_DataStandard].[dbo].[L4Mapping]
