
/*****************************************************************************
      **
      **          Date:       Author:       Description:
      **          ----------  ------------  ---------------------------------------
      **          10/21/15    Mohamamd Mahmood	Convert columns to Varchar 4000 from Varchar Max.
     
      ******************************************************************************/
CREATE VIEW [dbo].[VW_L06_COGNOS]
AS 
SELECT DISTINCT
        [L6]  COLLATE DATABASE_DEFAULT as L06 ,
        [L6_Name] L06_Name
FROM    [DM_DataStandard].[dbo].[DirectL6Mapping]
