
/*****************************************************************************
      **
      **          Date:       Author:       Description:
      **          ----------  ------------  ---------------------------------------
      **          10/21/15    Mohamamd Mahmood	Convert columns to Varchar 4000 from Varchar Max.
     
      ******************************************************************************/
CREATE VIEW [dbo].[VW_MAP_CEDED_POLICY_COGNOS]
AS 
SELECT PLCY_NBR COLLATE DATABASE_DEFAULT [PLCY_NBR2] , mstr_plcy_CD_2 COLLATE DATABASE_DEFAULT MSTR_PLCY_CD_2_2,
        *
FROM    [EDW_PREPROD].DBO.MAP_POLICY_RI AS MAP_POLICY_CEDED
