




CREATE VIEW [dbo].[vw_SunGL_JournalEntries_AR]
AS 



SELECT CAST(sub.AccountCode	as CHAR(10))	as 'Account Code'		 
	  ,CAST(' ' as CHAR(05))					as 'Filler1'										 
	  ,CAST(Period	as VARCHAR(07))   		as 'Account Period'							 
      ,CAST(TransactionDate	AS CHAR(08)) as 'Transaction Date'						 							
      ,CAST(' ' as CHAR(02))					as 'Filler2'										 
      ,CAST('L' as CHAR(01))					as 'Record Type'								 
      ,CAST(' ' as CHAR(02))					as 'Source'										 
      ,CAST(' ' as CHAR(05))					as 'Journal #'									 
      ,CAST(' ' as CHAR(05))					as 'Line'											 
      ,CAST(' ' as CHAR(02))					as 'Filler3'										 
      ,Cast(Replace(Replace(REPLICATE('0',19 - LEN(SUM(Amount))) + CAST((Sum(Amount)) as char(18)),'.',''),'-','0') as CHAR(18))  as Amount  --65
      ,CAST(DebitCredit as CHAR(01))						as 'DR\CR'						 
      ,CAST(' ' as CHAR(01))									as 'Alloc Mark'					 
      ,CAST(sub.JournalType	AS		CHAR(05))					as 'Journal Type'				 
      ,CAST(sub.JournalSource AS CHAR(05))					as 'Journal Source'			 
      ,Case when sub.TransactionReference = Null then ' '
				else CAST(sub.TransactionReference AS CHAR(10))			
		End															as 'Trans Ref'					 
      ,CAST(' ' as CHAR(05))									as 'Filler4'						 
      ,Case when sub.Description is null then ' ' 
				Else CAST(Rtrim(sub.Description) AS CHAR(25))	
	   End	    														as 'Description'					 
      ,CAST(' ' as CHAR(08))									as 'Entry Date'					 
      ,CAST(' ' as CHAR(07))									as 'Entry Period'				 
      ,Case 
			When DueDate is Null then CAST(' ' as CHAR(08)) 
		Else 
			CAST(DueDate as CHAR(08))															 
		End							    						as 'Due Date'   
      ,CAST(' ' as CHAR(06))								as 'Payment'						 
      ,CAST(' ' as CHAR(09))								as 'Alloc ref'						 
      ,CAST(' ' as CHAR(08))								as 'P\A date'						 
      ,CAST(' ' as CHAR(07))								as 'P\A Period'						 
      ,CAST(' ' as CHAR(01))								as 'Filler7'							 
      ,CAST(' ' as CHAR(10))								as 'Asset Code'					 
      ,CAST(' ' as CHAR(05))								as 'Filler5'
      
      ,CASE
			WHEN Treatment = 'SME AR' OR Treatment = 'CANADA AR' THEN
				CAST(isNULL(ConversionCode,'') AS CHAR(05))
			Else 							 
				CAST(ConversionCode AS CHAR(05))
		END as 'Conversion Code'
	  
	  ,CASE
			WHEN Treatment = 'SME AR' OR Treatment = 'CANADA AR' THEN
					CAST(' ' as CHAR(10))
			ELSE			 
				Cast(Replace(Replace(REPLICATE('0',11 - LEN(ConversionRate * 10)) + CAST((ConversionRate * 10) as char(11)),'.',''),'-','0') as CHAR(10)) 
		END as  [Conversion Rate]  --192
		
      ,CAST(' ' as CHAR(08))								as 'Filler8'  
      
      ,CASE
			WHEN Treatment = 'SME AR' THEN
				Cast(Replace(Replace(REPLICATE('0',19 - LEN(SUM(isNull(OtherAmount,0)))) + CAST((Sum(isNull(OtherAmount,0))) as char(18)),'.',''),'-','0') as CHAR(18))
			ELSE
				Cast(Replace(Replace(REPLICATE('0',19 - LEN(SUM(OtherAmount))) + CAST((Sum(OtherAmount)) as char(18)),'.',''),'-','0') as CHAR(18)) 
	   END as [Other Amount]  --210
      
      ,CAST(' ' as CHAR(06))								as 'Filler10'							 
	  ,CAST(' ' as CHAR(01))								as 'Dec Places'						 
	  ,CAST(' ' as CHAR(03))								as 'Operator ID'					 
	  ,CAST(' ' as CHAR(01))								as 'Nxt Pd Rev'						 
	  ,CAST(' ' as CHAR(01))								as 'text linked'						 
	  ,CAST(' ' as CHAR(01))								as 'Rough'							 
	  ,CAST(' ' as CHAR(01))								as 'In Use'							 
	  ,Case when ANAL_T0 is Null then ' '   
			  Else CAST(ANAL_T0	AS CHAR(15))	
	   End										  					as 'Analysis Code 0'				 
	  ,Case when ANAL_T1 is Null then ' '   
			   Else CAST(ANAL_T1	AS CHAR(15))
		End														as 'Analysis Code 1'				 
	  ,Case when ANAL_T2 is Null then ' '   
				Else CAST(ANAL_T2	AS CHAR(15))		
		End														as 'Analysis Code 2'				 
	  ,Case when ANAL_T3 is Null then ' '   
				Else CAST(ANAL_T3	AS CHAR(15))	
		End														as 'Analysis Code 3'				 
	  ,Case when ANAL_T4 is Null then ' '  
				Else CAST(ANAL_T4	AS CHAR(15))		
		End														as 'Analysis Code 4'		  						 
	  ,Case when ANAL_T5 is Null then ' '  
				Else CAST(ANAL_T5	AS CHAR(15))		
		End														as 'Analysis Code 5'				  		
	  ,Case when ANAL_T6 is Null then ' '   
			Else CAST(ANAL_T6	AS CHAR(15))			
		End														as 'Analysis Code 6'							
	  ,Case when ANAL_T7 is Null then ' '   
				Else CAST(ANAL_T7	AS CHAR(15))		
		End														as 'Analysis Code 7'								
	  ,Case when ANAL_T8 is Null then ' '   
				Else CAST(ANAL_T8	AS CHAR(15))		
	  	End														as 'Analysis Code 8'	  				
	  ,Case when ANAL_T9 is Null then ' '  
	  		Else CAST(ANAL_T9	AS CHAR(15))		
	   End															as 'Analysis Code 9'				
      ,CAST(CONVERT(char(08),GETDATE(),112) as CHAR(08))	as 'Post Date'			
      ,CAST(' ' as CHAR(113))								as 'Filler6'											
      ,sub.LegalEntity
      ,sub.Bank_Acct_Name
      ,sub.Company																										
      ,SubjectArea
      ,Period
      ,FileSuffix
      ,Sum(Amount) as Amount_decimal
      ,Sum(OtherAmount) as OtherAmount_Decimal
      ,act.Treatment											as Treatment
      ,act.AccountingTreatmentID 
      ,cct.SourceSystem										as SourceSystem
FROM 
       dbo.SubLedger_AR_Agg sub
INNER JOIN
       admin.AccountingTreatment act
              on sub.AccountingTreatmentID = act.AccountingTreatmentID
              and  Treatment in( 'AR Receipts', 'AR Allocations','AR Write Off','SME AR','CANADA AR')
 INNER JOIN
       admin.AccountingTreatmentCustomizations cct
              on sub.AccountingTreatmentID = cct.AccountingTreatmentID   
              and sub.legalentity = CASE WHEN cct.[LegalEntity] IN('AWD','AWR') THEN 'ADU'
										WHEN cct.[LegalEntity] IN('AWL','ARL') THEN 'ALO'
										ELSE cct.[LegalEntity]
										END                    
where sub.Amount <> 0.00

   GROUP BY
       Period
      ,sub.AccountCode
      ,TransactionDate
      ,DebitCredit       
      ,sub.JournalType
      ,sub.JournalSource
      ,sub.TransactionReference
      ,sub.Description
      ,DueDate
      ,ConversionCode
      ,ConversionRate   
      ,ANAL_T0
      ,ANAL_T1
      ,ANAL_T2
      ,ANAL_T3
      ,ANAL_T4
      ,ANAL_T5
      ,ANAL_T6
      ,ANAL_T7
      ,ANAL_T8
      ,ANAL_T9
      ,sub.LegalEntity
      ,sub.Bank_Acct_Name
      ,sub.Company			
      ,SubjectArea
      ,Period
      ,FileSuffix
      ,cct.SourceSystem
      ,act.Treatment
      ,act.AccountingTreatmentID 






