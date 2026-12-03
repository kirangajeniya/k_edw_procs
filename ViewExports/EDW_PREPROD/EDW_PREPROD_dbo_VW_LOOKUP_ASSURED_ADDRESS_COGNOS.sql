
/*****************************************************************************
      **
      **          Date:       Author:       Description:
      **          ----------  ------------  ---------------------------------------
      **          10/21/15    Mohamamd Mahmood	Convert columns to Varchar 4000 from Varchar Max.
     
      ******************************************************************************/
CREATE VIEW [dbo].[VW_LOOKUP_ASSURED_ADDRESS_COGNOS]
AS 
select MAP_TRANSACTION_ASSURED.*,LOOKUP_POLICY_ASSURED_ADDRESS.* From 
    [EDW_PREPROD].dbo.MAP_TRANSACTION_ASSURED as MAP_TRANSACTION_ASSURED 
left OUTER JOIN [EDW_PREPROD].dbo.LOOKUP_POLICY_ASSURED_ADDRESS
        ON LOOKUP_POLICY_ASSURED_ADDRESS.Assured_Code=MAP_TRANSACTION_ASSURED.TRANSACTION_ASSURED_CODE
Where 
    MAP_TRANSACTION_ASSURED.start_date <= getdate() 
    and MAP_TRANSACTION_ASSURED.end_date > getdate()
