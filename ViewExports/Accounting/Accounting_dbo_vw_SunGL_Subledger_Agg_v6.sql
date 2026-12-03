

CREATE  VIEW [dbo].[vw_SunGL_Subledger_Agg_v6]


AS 

SELECT  sub.[AccountingTreatmentID]
       ,[Period]
      , AccountCode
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
      --CASE WHEN sub.[LegalEntity] IN('AWD','AWR') THEN 'ADU'
            --      WHEN sub.[LegalEntity] IN('AWL','ARL') THEN 'ALO'
           --ELSE 
	   ,sub.[LegalEntity]
      ,[L_01]
      ,[L_02]
      ,[L_03]
      ,[L_04]
      ,[L_05]
      ,[L_06]
      ,[L_07]
      ,[L_08]
      ,[L_09]
	  ,[L_10]
	  ,[GeneralDesc]
      ,[SubjectToPooling]
      ,[SubjectToICP]
      ,[SubjectToICPAssumption]
      ,[DueDate]
      ,[DateAdded]
      ,[CATA_LOB]
      ,sub.[SourceSystem]
      ,[Policy_Number]
      ,[PaymentMethod]
	  ,SUM([ReportingAmount_3]) AS ReportingAmount_3
	  ,SUM([ReportingAmount_4]) AS ReportingAmount_4
      ,cct.Frequency
	  ,GD9
      ,CASE WHEN sub.SourceSystem IN ('DRAGON','IVOS') Then 'DRAGON' ELSE sub.SourceSystem END useSourceSystem
FROM [Accounting].[dbo].[SubLedger_v6_sign] sub
INNER JOIN  admin.AccountingTreatmentCustomizations_v6 cct 
	on sub.AccountingTreatmentID = cct.AccountingTreatmentID  
	AND sub.SourceSystem = cct.SourceSystem 
	--and sub.LegalEntity = cct.LegalEntity
GROUP BY  sub.[AccountingTreatmentID]
      ,[Period]
      ,AccountCode
      ,[TransactionDate]
      ,[DebitCredit]
      ,[ConversionCode]
      ,[ConversionRate]     
      ,sub.[JournalType]
      ,sub.[JournalSource]
      ,sub.[TransactionReference]
      ,sub.[Description]
      ,sub.[LegalEntity]
      ,[L_01]
      ,[L_02]
      ,[L_03]
      ,[L_04]
      ,[L_05]
      ,[L_06]
      ,[L_07]
      ,[L_08]
      ,[L_09]
	  ,[L_10]
	  ,[GeneralDesc]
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
	  ,GD9
 










