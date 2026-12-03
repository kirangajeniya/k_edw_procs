

CREATE VIEW [lkp].[LLOYDS_PMD_CURRENCY_EXCHANGE_RATE]
AS

SELECT
YOA_Code as YOA,
[Currency From_Code] as CURRENCY_CODE_FROM,
[Currency To_Code] as CURRENCY_CODE_TO,
[Exchange Rate] as PMD_EXCHANGE_RATE
FROM 
[MDS].[mdm].[Lloyds_PMD_Currency_Exchange_Rate]
WHERE 
[ValidationStatus] = 'Validation Succeeded'


