

CREATE  VIEW  [dbo].[vw_SunGL_Subledger_AR_Agg_v6]


AS 


SELECT  sub.[AccountingTreatmentID]
      ,[Period]
     --The accountcode mappings for the below accounts are the same for v6 --
	 --,CASE 
      --      WHEN AccountCode IN ('49104','49106') THEN '49104'
      --      WHEN AccountCode IN ('4405','4407') THEN '4405'
      --      WHEN AccountCode IN ('49107','49108') THEN '49107'
      --      WHEN AccountCode IN ('4406','4408') THEN '4406'
      --      ELSE AccountCode
      --      END AS AccountCode
	  ,ACCOUNTCODE
      ,[TransactionDate]
      ,SUM(Amount) AS Amount 
      ,[DebitCredit]
      ,[ConversionCode]
      ,[ConversionRate]
      ,SUM(OtherAmount) AS OtherAmount
      ,sub.[JournalType]
      ,sub.[JournalSource]
      ,sub.[TransactionReference]
      ,sub.[Description]
      -- All the below L01'S map in EUC IN SUN6
	  --,CASE WHEN sub.[LegalEntity] IN('AWD','AWR') THEN 'ADU'
      --            WHEN sub.[LegalEntity] IN('AWL','ARL') THEN 'ALO'
      --      ELSE sub.[LegalEntity]
      -- END AS [LegalEntity]
	  ,sub.[LegalEntity] AS [LegalEntity]
      ,[L01]
      ,[L02]
      ,[L03]
      ,[L04]
      ,[L05]
      ,[L06]
      ,[L07]
      ,[L08]
      ,[L09]
	  ,[L10]
	  ,[GeneralDesc]
      ,[SubjectToPooling]
      ,[DueDate]
      ,[DateAdded]
      ,Payment_Deposit_Date
      ,Payment_Entered_Date
      ,Bank_Acct_Name
      ,Company
      ,QueryID
      ,Payment_ID
      ,Payment_Applied_Date
      ,sub.[SourceSystem]
      ,[Policy_Number]
      ,cct.Frequency
	  ,SUM([ReportingAmount_3]) AS ReportingAmount_3
	  ,SUM([ReportingAmount_4]) AS ReportingAmount_4
      ,GD9
FROM [Accounting].[dbo].[SubLedger_AR_V6]  sub
INNER JOIN	admin.AccountingTreatmentCustomizations_V6 cct 
	on sub.AccountingTreatmentID = cct.AccountingTreatmentID  
	AND sub.SourceSystem = cct.SourceSystem 
	--and sub.LegalEntity = cct.LegalEntity

GROUP BY  sub.[AccountingTreatmentID]
      ,[Period]
      --,CASE 
      --      WHEN AccountCode IN ('49104','49106') THEN '49104'
      --      WHEN AccountCode IN ('4405','4407') THEN '4405'
      --      WHEN AccountCode IN ('49107','49108') THEN '49107'
      --      WHEN AccountCode IN ('4406','4408') THEN '4406'
      --      ELSE AccountCode
      --      END 
	  ,ACCOUNTCODE
      ,[TransactionDate]
      ,[DebitCredit]
      ,[ConversionCode]
      ,[ConversionRate]
      ,sub.[JournalType]
      ,sub.[JournalSource]
      ,sub.[TransactionReference]
      ,sub.[Description]
      --,CASE WHEN sub.[LegalEntity] IN('AWD','AWR') THEN 'ADU'
      --            WHEN sub.[LegalEntity] IN('AWL','ARL') THEN 'ALO'
      --      ELSE sub.[LegalEntity]
      -- END
	  , sub.[LegalEntity]
      ,[L01]
      ,[L02]
      ,[L03]
      ,[L04]
      ,[L05]
      ,[L06]
      ,[L07]
      ,[L08]
      ,[L09]
	  ,[L10]
	  ,GENERALDESC
      ,[SubjectToPooling]
      ,[DueDate]
      ,[DateAdded]
      ,Payment_Deposit_Date
      ,Payment_Entered_Date
      ,Bank_Acct_Name
      ,Company
      ,QueryID
      ,Payment_ID
      ,Payment_Applied_Date
      ,sub.[SourceSystem]
      ,[Policy_Number]
      ,cct.Frequency
	  ,GD9
   






