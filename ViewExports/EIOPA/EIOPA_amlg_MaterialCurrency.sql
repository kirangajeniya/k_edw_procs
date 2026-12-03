

CREATE VIEW [amlg].[MaterialCurrency]
AS

SELECT [brdgMaterialCurrencyKey]
      ,[InsertAuditKey]
      ,[UpdateAuditKey]
      ,[IsCurrent]
      ,[src_Code]
      ,[CurrencyKey]
      ,[MaterialCurrencyKey]
      ,[JurisdictionKey]
      ,[HashValue]
  FROM [EIOPA].[amlg].[brdgMaterialCurrency]
WHERE [IsCurrent] = 1



