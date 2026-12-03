
/*****************************************************************************
      **
      **          Date:       Author:       Description:
      **          ----------  ------------  ---------------------------------------
      **          10/21/15    Mohamamd Mahmood	Convert columns to Varchar 4000 from Varchar Max.
     
      ******************************************************************************/
CREATE VIEW [dbo].[VW_L01_COGNOS]
AS 
SELECT distinct
        L1  COLLATE DATABASE_DEFAULT AS L01
FROM    [DM_DataStandard].DBO.[DirectL1Mapping]
