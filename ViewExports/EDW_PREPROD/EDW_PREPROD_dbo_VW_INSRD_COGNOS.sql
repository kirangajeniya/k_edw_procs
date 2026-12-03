
/*****************************************************************************
      **
      **          Date:       Author:       Description:
      **          ----------  ------------  ---------------------------------------
      **          10/21/15    Mohamamd Mahmood	Convert columns to Varchar 4000 from Varchar Max.
     
      ******************************************************************************/
CREATE VIEW [dbo].[VW_INSRD_COGNOS]
AS 
SELECT  insrd_cd COLLATE DATABASE_DEFAULT [TRANSACTION_INSURER_CODE2] ,
COALESCE (MAP_TRANSACTION_INSURER.BE_ID,ATT_INSRD.BE_ID) BE_ID,
         ATT_INSRD.BE_ID AT_BE_ID,
                ATT_INSRD.START_DATE ,
                ATT_INSRD.END_DATE ,
                ATT_INSRD.BE_NAME ,
                ATT_INSRD.INSRD_CD ,
                ATT_INSRD.INSRD_REG ,
                ATT_INSRD.INSRD_CTRY ,
                ATT_INSRD.INSRD_ST ,
                ATT_INSRD.INSRD_NAIC ,
                ATT_INSRD.INSRD_LEGAL_NM ,
                ATT_INSRD.INSRD_ADDR_NM ,
                ATT_INSRD.INSRD_ADDR ,
                ATT_INSRD.INSRED_POSTAL_CD ,
                ATT_INSRD.INSRD_FORTUNE_500 ,
                ATT_INSRD.INSRD_MKT_CAP ,
                ATT_INSRD.INSRD_ANN_REV ,
                ATT_INSRD.INSRD_D_AND_B ,
                ATT_INSRD.INSRD_PHONE_NBR ,
                ATT_INSRD.INSRD_FAX_NBR ,
                ATT_INSRD.INSRD_TICKER ,
                ATT_INSRD.INSRD_AM_BEST 
FROM    [EDW_PREPROD].dbo.att_insrd
        left OUTER JOIN [EDW_PREPROD].dbo.MAP_TRANSACTION_INSURER AS MAP_TRANSACTION_INSURER
          ON 1 = 1
             AND INSRD_CD = TRANSACTION_INSURER_CODE
             AND MAP_TRANSACTION_INSURER.start_date <= GETDATE()
             AND MAP_TRANSACTION_INSURER.end_date > GETDATE()
             AND LEN(MAP_TRANSACTION_INSURER.TRANSACTION_INSURER_CODE) < 7
WHERE   1 = 1
        AND ( att_insrd.insrd_legal_nm <> 'Uncoded'
              OR att_insrd.insrd_cd = '-9999'
            )
        AND att_insrd.end_date = CAST('9999-12-31 00:00:00.000' AS DATE)
