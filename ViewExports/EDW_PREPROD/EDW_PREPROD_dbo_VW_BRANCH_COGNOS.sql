
/*****************************************************************************
      **
      **          Date:       Author:       Description:
      **          ----------  ------------  ---------------------------------------
      **          10/21/15    Mohamamd Mahmood	Convert columns to Varchar 4000 from Varchar Max.
     
      ******************************************************************************/
CREATE VIEW [dbo].[VW_BRANCH_COGNOS]
AS 
SELECT  MAP_TRX_BRCH.BE_ID ,
        MAP_TRX_BRCH.START_DATE ,
        MAP_TRX_BRCH.END_DATE ,
        MAP_TRX_BRCH.TXN_BRCH ,
        MAP_TRX_BRCH.TXN_BRCH_NAME ,
        MAP_TRX_BRCH.TXN_BRCH_CD ,
        CASE WHEN BE_ID = MAX(BE_ID) OVER ( PARTITION BY TXN_BRCH_NAME )
             THEN ( TXN_BRCH_NAME )
             ELSE 'X'
        END COLLATE DATABASE_DEFAULT [TXN_BRCH_NAME2] , 
                            /* COALESCE(MAP_TRX_BRCH2.[TXN_BRCH_NAME], 'x') COLLATE DATABASE_DEFAULT [TXN_BRCH_NAME2] ,
        MAX(BE_ID) OVER(PARTITION BY TXN_BRCH_NAME) maxBE_ID,Min(BE_ID) OVER(PARTITION BY TXN_BRCH_NAME) minBE_ID,*/
        MAP_TRX_BRCH.[TXN_BRCH_CD] COLLATE DATABASE_DEFAULT [TXN_BRCH_CD2]
FROM    [EDW_PREPROD].DBO.MAP_TRX_BRCH AS MAP_TRX_BRCH
