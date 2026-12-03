



CREATE VIEW [dbo].[vw_SunGL_JournalEntries_Procede_Cash_SUM]
AS 
/**********************************************************************************
**     Name:  [dbo].[vw_SunGL_JournalEntries_Procede_Cash_SUM] 
**     Desc:   Process Procede CASH Account          
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/01/2013   VB				          Initial Version
**     04/24/2012   VB				          CASH Account does not need T2 codes, so removed T2 from Group by and sending BLANK for T2
**
**********************************************************************************/

SELECT CAST(AccountCode	AS CHAR(10))	AS 'Account Code'		 
	  ,CAST(' ' AS CHAR(05))					AS 'Filler1'										 
	  ,CAST(Period	AS VARCHAR(07))   		AS 'Account Period'							 
      ,CAST(TransactionDate	AS CHAR(08)) AS 'Transaction Date'						 							
      ,CAST(' ' AS CHAR(02))					AS 'Filler2'										 
      ,CAST('L' AS CHAR(01))					AS 'Record Type'								 
      ,CAST(' ' AS CHAR(02))					AS 'Source'										 
      ,CAST(' ' AS CHAR(05))					AS 'Journal #'									 
      ,CAST(' ' AS CHAR(05))					AS 'Line'											 
      ,CAST(' ' AS CHAR(02))					AS 'Filler3'										 
      ,CAST(REPLACE(REPLACE(REPLICATE('0',19 - LEN(SUM(Amount))) + CAST((SUM(Amount)) AS CHAR(18)),'.',''),'-','0') AS CHAR(18))  AS Amount  --65
      ,CAST(CASE 
		WHEN SUM(Amount) > 0 THEN 'D' 
		WHEN SUM(Amount) < 0 THEN 'C'
		ELSE 'C'
	   END AS CHAR(01)) AS 'DR\CR'
      --,CAST(DebitCredit as CHAR(01))						as 'DR\CR'						 
      ,CAST(' ' AS CHAR(01))									AS 'Alloc Mark'
      ,CAST(sub.JournalType	AS		CHAR(05))					AS 'Journal Type'				 
      ,CAST(sub.JournalSource AS CHAR(05))					AS 'Journal Source'			 
      ,CAST(sub.TransactionReference AS CHAR(10))			AS 'Trans Ref'					 
      ,CAST(' ' AS CHAR(05))									AS 'Filler4'	
      ,CASE WHEN sub.Description IS NULL THEN CAST(' ' AS CHAR(25)) ELSE 					 
       CAST(RTRIM(sub.Description) AS CHAR(25)) END 		AS 'Description'					 
      ,CAST(' ' AS CHAR(08))									AS 'Entry Date'	
      ,CAST(CONVERT(NUMERIC(8,0),CONVERT(VARCHAR(15),GETDATE(),112))AS CHAR(08)) AS 'Entry Date A'	
      ,CAST(' ' AS CHAR(07))									AS 'Entry Period'
      ,CAST(Period	AS CHAR(07))							AS 'Entry Period A'
      ,CASE 
			WHEN DueDate IS NULL THEN CAST(' ' AS CHAR(08)) 
		ELSE 
			CAST(DueDate AS CHAR(08))															 
		END							    						AS 'Due Date'   
       ,CAST(' ' AS CHAR(06))								AS 'Payment'						 
       ,CAST(' ' AS CHAR(09))								AS 'Alloc ref'
       --,Cast('9' + Replace(Replace(REPLICATE('0',8 - LEN(Policy_Number)) + CAST((Policy_Number) as char(8)),'.',''),'-','0') as CHAR(09))  as 'Alloc ref A'
       ,CONVERT(VARCHAR(4),YEAR(GETDATE())) + '0' + RIGHT('0' + CONVERT(VARCHAR(2),MONTH(GETDATE())),2) + RIGHT('0' + CONVERT(VARCHAR(2),DAY(GETDATE())),2) AS 'Alloc ref A'
      ,CAST(' ' AS CHAR(08))								AS 'P\A date'
      ,CAST(CONVERT(NUMERIC(8,0),CONVERT(VARCHAR(15),GETDATE(),112))AS CHAR(08)) AS 'P\A date A'
      ,CAST(' ' AS CHAR(07))								AS 'P\A Period'	
      ,CONVERT(VARCHAR(4),YEAR(GETDATE())) + '0' + RIGHT('0' + CONVERT(VARCHAR(2),MONTH(GETDATE())),2) AS 'P\A Period A'
      --,CAST(Period	as CHAR(07))							as 'P\A Period A'	
      ,CAST(' ' AS CHAR(01))								AS 'Filler7'							 
      ,CAST(' ' AS CHAR(10))								AS 'Asset Code'					 
      ,CAST(' ' AS CHAR(05))								AS 'Filler5'							 
      ,CAST(ConversionCode AS CHAR(05))				AS 'Conversion Code'
      ,CASE 
		WHEN ConversionRate IS NULL THEN CAST(' ' AS CHAR(10))
		ELSE	
		CAST(REPLACE(REPLACE(REPLICATE('0',11 - LEN(ConversionRate * 10)) + CAST((ConversionRate * 10) AS CHAR(11)),'.',''),'-','0') AS CHAR(10)) 
	  END AS  [Conversion Rate]  --192			 
      ,CAST(' ' AS CHAR(08))								AS 'Filler8'                             
      --,CAST(REPLACE(REPLACE(REPLICATE('0',19 - LEN(SUM(OtherAmount))) + CAST((SUM(OtherAmount)) AS CHAR(18)),'.',''),'-','0') AS CHAR(18)) AS [Other Amount]  --210
	  ,CASE WHEN CAST(REPLACE(REPLACE(REPLICATE('0',19 - LEN( SUM(OtherAmount)  )) + CAST((SUM(OtherAmount)) AS CHAR(18)),'.',''),'-','0') AS CHAR(18))='000000000000000000' THEN '                  ' 
	   ELSE CAST(REPLACE(REPLACE(REPLICATE('0',19 - LEN( SUM(OtherAmount)  )) + CAST((SUM(OtherAmount)) AS CHAR(18)),'.',''),'-','0') AS CHAR(18)) 
	   END
	  AS [Other Amount]  --210
      ,CAST(' ' AS CHAR(06))								AS 'Filler10'							 
	  ,CAST(' ' AS CHAR(01))								AS 'Dec Places'						 
	  ,CAST(' ' AS CHAR(03))								AS 'Operator ID'					 
	  ,CAST(' ' AS CHAR(01))								AS 'Nxt Pd Rev'						 
	  ,CAST(' ' AS CHAR(01))								AS 'text linked'						 
	  ,CAST(' ' AS CHAR(01))								AS 'Rough'							 
	  ,CAST(' ' AS CHAR(01))								AS 'In Use'							 
	  ,CAST(ANAL_T0	AS CHAR(15))						AS 'Analysis Code 0'				 
	  ,CAST(ANAL_T1	AS CHAR(15))						AS 'Analysis Code 1'				 
	  --,CAST(ANAL_T2	AS CHAR(15))						as 'Analysis Code 2'				 
	  ,CAST(ANAL_T9	AS CHAR(15))						AS 'Analysis Code 2'	-- CASH Account does not need T2, so, using T9 to send BLANK			 
	  ,CAST(ANAL_T3	AS CHAR(15))						AS 'Analysis Code 3'				 
	  ,CAST(ANAL_T4	AS CHAR(15))						AS 'Analysis Code 4'				 
	  ,CAST(ANAL_T5	AS CHAR(15))						AS 'Analysis Code 5'				  		
	  ,CAST(ANAL_T6	AS CHAR(15))						AS 'Analysis Code 6'						
	  ,CAST(ANAL_T7	AS CHAR(15))						AS 'Analysis Code 7'								
	  ,CAST(ANAL_T8	AS CHAR(15))						AS 'Analysis Code 8'				
	  ,CAST(ANAL_T9	AS CHAR(15))						AS 'Analysis Code 9'				
      ,CAST(CONVERT(CHAR(08),GETDATE(),112) AS CHAR(08))	AS 'Post Date'			
      ,CAST(' ' AS CHAR(113))								AS 'Filler6'											
      ,sub.LegalEntity	
      ,SubjectArea
      ,Period
      ,FileSuffix
      ,SUM(Amount) AS Amount_decimal
      ,SUM(OtherAmount) AS OtherAmount_Decimal
      ,act.Treatment											AS Treatment
      ,act.AccountingTreatmentID                        AS AccountingTreatmentID
      ,cct.SourceSystem										AS SourceSystem 	 
      ,cct.Frequency                                          AS Frequency
      ,CASE 
		WHEN sub.PaymentMethod IS NULL THEN CAST(' ' AS CHAR(1))
		ELSE
		CAST(PaymentMethod AS CHAR(1))	
	  END AS PaymentMethod
      ,sub.Policy_Number
      ,CATA_LOB
FROM 
       dbo.SubLedger_Agg sub
INNER JOIN
       admin.AccountingTreatment act
              ON sub.AccountingTreatmentID = act.AccountingTreatmentID
        
--INNER JOIN
--       admin.AccountingTreatmentCustomizations cct
--              on sub.AccountingTreatmentID = cct.AccountingTreatmentID 
INNER JOIN
		(SELECT DISTINCT CASE WHEN cct.[LegalEntity] IN('AWD','AWR') THEN 'ADU'
					WHEN cct.[LegalEntity] IN('AWL','ARL') THEN 'ALO'
					ELSE cct.[LegalEntity]
					END AS LegalEntity,SourceSystem,Frequency,AccountingTreatmentID 
		FROM admin.AccountingTreatmentCustomizations cct) cct
			ON sub.AccountingTreatmentID = cct.AccountingTreatmentID 
			 AND sub.LegalEntity = CASE WHEN cct.[LegalEntity] IN('AWD','AWR') THEN 'ADU'
												WHEN cct.[LegalEntity] IN('AWL','ARL') THEN 'ALO'
												ELSE cct.[LegalEntity]
												END
          AND sub.SourceSystem = cct.SourceSystem 
                      
WHERE Amount <> 0.00
			AND act.Active = 1
          --   and sub.LegalEntity = CASE WHEN cct.[LegalEntity] IN('AWD','AWR') THEN 'ADU'
										--WHEN cct.[LegalEntity] IN('AWL','ARL') THEN 'ALO'
										--ELSE cct.[LegalEntity]
										--END
          --    and sub.SourceSystem = cct.SourceSystem 
               AND AccountCode LIKE '10%'
               AND act.SubjectArea ='Cash'
	   GROUP BY
		   Period
		  ,AccountCode
		  ,TransactionDate
		  --,DebitCredit   
		  ,sub.JournalType
		  ,sub.JournalSource
		  ,sub.TransactionReference
		  ,sub.Description
		  ,DueDate
		  ,ConversionCode
		  ,ConversionRate   
		  ,ANAL_T0
		  ,ANAL_T1
		  --,ANAL_T2
		  ,ANAL_T3
		  ,ANAL_T4
		  ,ANAL_T5
		  ,ANAL_T6
		  ,ANAL_T7
		  ,ANAL_T8
		  ,ANAL_T9
		  ,sub.LegalEntity
		  ,SubjectArea
		  ,Period
		  ,FileSuffix
		  ,cct.Sourcesystem
		  ,act.Treatment
		 ,act.AccountingTreatmentID 
		 ,cct.Frequency
		 ,sub.PaymentMethod
		 ,sub.Policy_Number
		 ,CATA_LOB





