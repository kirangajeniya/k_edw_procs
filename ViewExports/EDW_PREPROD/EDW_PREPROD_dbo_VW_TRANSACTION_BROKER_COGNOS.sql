
/*****************************************************************************
      **
      **          Date:       Author:       Description:
      **          ----------  ------------  ---------------------------------------
      **          10/21/15    Mohamamd Mahmood	Convert columns to Varchar 4000 from Varchar Max.
     
      ******************************************************************************/
CREATE VIEW [dbo].[VW_TRANSACTION_BROKER_COGNOS]
AS 
Select abe.*,
    MAP_TRANSACTION_BROKER.BE_ID TRANSACTION_BROKER_BE_ID,
    MAP_TRANSACTION_BROKER.START_DATE TRANSACTION_BROKER_START_DATE,
    MAP_TRANSACTION_BROKER.END_DATE TRANSACTION_BROKER_END_DATE,
    MAP_TRANSACTION_BROKER.TRANSACTION_BROKER,
    MAP_TRANSACTION_BROKER.TRANSACTION_BROKER_NAME,
    MAP_TRANSACTION_BROKER.TRANSACTION_BROKER_CODE 
From 
    [EDW_PREPROD].dbo.MAP_TRANSACTION_BROKER_EDW as MAP_TRANSACTION_BROKER
    LEFT OUTER JOIN dbo.ATT_BRKR_EDW AS abe
    ON MAP_TRANSACTION_BROKER.TRANSACTION_BROKER_CODE = abe.BRKR_CD
Where 
    MAP_TRANSACTION_BROKER.start_date <= getdate() 
    and MAP_TRANSACTION_BROKER.end_date > getdate()
