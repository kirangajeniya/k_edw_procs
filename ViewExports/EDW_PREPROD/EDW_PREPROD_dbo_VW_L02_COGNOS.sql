
/*****************************************************************************
      **
      **          Date:       Author:       Description:
      **          ----------  ------------  ---------------------------------------
      **          10/21/15    Mohamamd Mahmood	Convert columns to Varchar 4000 from Varchar Max.
     
      ******************************************************************************/
CREATE VIEW [dbo].[VW_L02_COGNOS]
AS 
SELECT DISTINCT
        [L2]  COLLATE DATABASE_DEFAULT AS L02,
        [L2_Name] as L02_Name
FROM    [DM_DataStandard].[dbo].[DirectL2Mapping]
