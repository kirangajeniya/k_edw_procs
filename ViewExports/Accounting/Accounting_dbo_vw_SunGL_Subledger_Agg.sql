





CREATE VIEW [dbo].[vw_SunGL_Subledger_Agg]


AS 

SELECT  sub.[AccountingTreatmentID]
       ,[Period]
      ,CASE 
            WHEN AccountCode IN ('49104','49106') THEN '49104'
            WHEN AccountCode IN ('4405','4407') THEN '4405'
            WHEN AccountCode IN ('49107','49108') THEN '49107'
            WHEN AccountCode IN ('4406','4408') THEN '4406'
            ELSE AccountCode
            END AS AccountCode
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
      ,CASE WHEN sub.[LegalEntity] IN('AWD','AWR') THEN 'ADU'
                  WHEN sub.[LegalEntity] IN('AWL','ARL') THEN 'ALO'
            ELSE sub.[LegalEntity]
       END AS [LegalEntity]
      ,CASE WHEN sub.[LegalEntity] IN('AWD','AWR','AWL','ARL') THEN sub.[LegalEntity]
                  ELSE [ANAL_T0]
       END AS [ANAL_T0]
      ,[ANAL_T1]
      ,[ANAL_T2]
      ,[ANAL_T3]
      ,[ANAL_T4]
      ,[ANAL_T5]
      ,[ANAL_T6]
      ,[ANAL_T7]
      ,[ANAL_T8]
      ,[ANAL_T9]
      ,[SubjectToPooling]
      ,[SubjectToICP]
      ,[SubjectToICPAssumption]
      ,[DueDate]
      ,[DateAdded]
      ,[CATA_LOB]
      ,sub.[SourceSystem]
      ,[Policy_Number]
      ,[PaymentMethod]
      ,cct.Frequency
      ,CASE WHEN sub.SourceSystem IN ('DRAGON','IVOS') Then 'DRAGON' ELSE sub.SourceSystem END useSourceSystem
FROM [Accounting].[dbo].[SubLedger] sub
INNER JOIN  admin.AccountingTreatmentCustomizations cct 
	on sub.AccountingTreatmentID = cct.AccountingTreatmentID  
	AND sub.SourceSystem = cct.SourceSystem 
	and sub.LegalEntity = cct.LegalEntity
where sub.[LegalEntity] in ('AHO', 'ASG')
GROUP BY  sub.[AccountingTreatmentID]
      ,[Period]
      ,CASE 
            WHEN AccountCode IN ('49104','49106') THEN '49104'
            WHEN AccountCode IN ('4405','4407') THEN '4405'
            WHEN AccountCode IN ('49107','49108') THEN '49107'
            WHEN AccountCode IN ('4406','4408') THEN '4406'
            ELSE AccountCode
            END
      ,[TransactionDate]
      ,[DebitCredit]
      ,[ConversionCode]
      ,[ConversionRate]     
      ,sub.[JournalType]
      ,sub.[JournalSource]
      ,sub.[TransactionReference]
      ,sub.[Description]
      ,CASE WHEN sub.[LegalEntity] IN('AWD','AWR') THEN 'ADU'
                  WHEN sub.[LegalEntity] IN('AWL','ARL') THEN 'ALO'
            ELSE sub.[LegalEntity]
       END
      ,CASE WHEN sub.[LegalEntity] IN('AWD','AWR','AWL','ARL') THEN sub.[LegalEntity]
                  ELSE [ANAL_T0]
       END
      ,[ANAL_T1]
      ,[ANAL_T2]
      ,[ANAL_T3]
      ,[ANAL_T4]
      ,[ANAL_T5]
      ,[ANAL_T6]
      ,[ANAL_T7]
      ,[ANAL_T8]
      ,[ANAL_T9]
      ,[SubjectToPooling]
      ,[SubjectToICP]
      ,[SubjectToICPAssumption]
      ,[DueDate]
      ,[DateAdded]
      ,[CATA_LOB]
      ,sub.[SourceSystem]
      ,[Policy_Number]
      ,[PaymentMethod]
      ,cct.Frequency
 



