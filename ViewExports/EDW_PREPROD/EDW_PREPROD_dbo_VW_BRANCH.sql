
CREATE VIEW [dbo].[VW_BRANCH]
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
        END COLLATE SQL_Latin1_General_CP1_CI_AS [TXN_BRCH_NAME2] , 
                            
        MAP_TRX_BRCH.[TXN_BRCH_CD] COLLATE SQL_Latin1_General_CP1_CI_AS [TXN_BRCH_CD2]
FROM    [EDW_PREPROD].DBO.MAP_TRX_BRCH AS MAP_TRX_BRCH
            
            
            
            
