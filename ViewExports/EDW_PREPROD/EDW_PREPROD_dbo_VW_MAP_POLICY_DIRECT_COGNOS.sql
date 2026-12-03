
/*****************************************************************************
      **
      **          Date:       Author:       Description:
      **          ----------  ------------  ---------------------------------------
      **          10/21/15    Mohamamd Mahmood	Convert columns to Varchar 4000 from Varchar Max.
     
      ******************************************************************************/
CREATE VIEW [dbo].[VW_MAP_POLICY_DIRECT_COGNOS]
AS 
Select  PLCY_NBR COLLATE DATABASE_DEFAULT [PLCY_NBR2] ,
 PLCY_SECT COLLATE DATABASE_DEFAULT [PLCY_SECT2] , 
PLCY_SECT_CD COLLATE DATABASE_DEFAULT [PLCY_SECT_CD2] ,
MSTR_PLCY_CD_2  COLLATE DATABASE_DEFAULT MSTR_PLCY_CD_2_2,
 MAP_POLICY_DIRECT.* 
From    [EDW_PREPROD].DBO.MAP_POLICY_DIRECT as MAP_POLICY_DIRECT
