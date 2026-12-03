
/*****************************************************************************
      **
      **          Date:       Author:       Description:
      **          ----------  ------------  ---------------------------------------
      **          01/09/2017    Mohamamd Mahmood       add feed type name.
           
      ******************************************************************************/
CREATE VIEW  dbo.vw_InternationalRiskMarine
AS
SELECT [ReportingDate]
           ,[UniqueMarketReference]
           ,[CoverholderName]
           ,[SectionClassRiskcode]
           ,[OriginalCurrencyCode]
           ,[TypeofInsurance]
           ,[AWACPremiumGrossOriginalCurrency]
           ,[AWACPremiumNetOriginalCurrency]
           ,[NewRenewalAPRP]
           ,[MasterPolicyRef]
           ,[DeclarationRef]
           ,[InceptionDate]
           ,[ExipryDate]
           ,[InsuredName]
           ,[InsuredDomicile]
           ,[RiskCountry]
           ,[SumInsuredCurrencyCode]
           ,[TotalSumInsured]
           ,[DeductableOriginalCurrency]
           ,[EffectiveDate]
           ,[CoverholderCommissionPercentage]
           ,[CoverholderCommissionOriginalCurrency]
           ,rsk.[FeedInternalId]
      ,fr.FeedTypeName
  FROM      EDW_PREPROD.[aorta].[InternationalRiskMarine] rsk
INNER JOIN edw_preprod.aorta.v_Feedrange fr ON fr.FeedInternalId = rsk.FeedInternalId


