
/*****************************************************************************
      **
      **          Date:       Author:       Description:
      **          ----------  ------------  ---------------------------------------
      **          10/21/15    Mohamamd Mahmood	Convert columns to Varchar 4000 from Varchar Max.
     
      ******************************************************************************/
CREATE VIEW [dbo].[VW_L03_COGNOS]
AS 
SELECT DISTINCT
        [L3]  COLLATE DATABASE_DEFAULT AS L03,
        [L3_Name] as L03_Name
FROM    [DM_DataStandard].[dbo].[DirectL3Mapping]
