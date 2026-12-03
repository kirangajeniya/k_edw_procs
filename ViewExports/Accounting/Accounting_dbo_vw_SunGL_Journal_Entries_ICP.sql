





CREATE View [dbo].[vw_SunGL_Journal_Entries_ICP] as 
SELECT 
	  CAST(sub.AccountCode	as CHAR(10))	as 'Account Code'		 
	  ,CAST(' ' as CHAR(05))					as 'Filler1'										 
	  ,CAST(Period	as VARCHAR(07))   		as 'Account Period'							 
      ,CAST(TransactionDate	AS CHAR(08)) as 'Transaction Date'						 							
      ,CAST(' ' as CHAR(02))					as 'Filler2'										 
      ,CAST('L' as CHAR(01))					as 'Record Type'								 
      ,CAST(' ' as CHAR(02))					as 'Source'										 
      ,CAST(' ' as CHAR(05))					as 'Journal #'									 
      ,CAST(' ' as CHAR(05))					as 'Line'											 
      ,CAST(' ' as CHAR(02))					as 'Filler3'										 
      ,CAST(Replace(Replace(REPLICATE('0',19 - LEN(SUM(Amount))) + CAST((Sum(Amount)) as char(18)),'.',''),'-','0') as CHAR(18))  as Amount 
      ,CAST(DebitCredit as CHAR(01))						as 'DR\CR'						 
      ,CAST(' ' as CHAR(01))									as 'Alloc Mark'					 
      ,CAST(JournalType	AS		CHAR(05))					as 'Journal Type'				 
      ,CAST(JournalSource AS CHAR(05))					as 'Journal Source'			 
      ,CAST(TransactionReference AS CHAR(10))			as 'Trans Ref'					 
      ,CAST(' ' as CHAR(05))									as 'Filler4'						 
      ,CAST((Rtrim(Description)) AS CHAR(25))			as 'Description'					 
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
      ,CAST(ConversionCode AS CHAR(05))				as 'Conversion Code'				 
      ,Cast(Replace(Replace(REPLICATE('0',11 - LEN(ConversionRate * 10)) + CAST((ConversionRate * 10) as char(11)),'.',''),'-','0') as CHAR(10)) as  [Conversion Rate]  --192
      ,CAST(' ' as CHAR(08))								as 'Filler8'   
      ,CAST(Replace(Replace(REPLICATE('0',19 - LEN(SUM(OtherAmount))) + CAST((Sum(OtherAmount)) as char(18)),'.',''),'-','0') as CHAR(18))  as 'Other Amount'	                    
      ,CAST(' ' as CHAR(06))								as 'Filler10'							 
	  ,CAST(' ' as CHAR(01))								as 'Dec Places'						 
	  ,CAST(' ' as CHAR(03))								as 'Operator ID'					 
	  ,CAST(' ' as CHAR(01))								as 'Nxt Pd Rev'						 
	  ,CAST(' ' as CHAR(01))								as 'text linked'						 
	  ,CAST(' ' as CHAR(01))								as 'Rough'							 
	  ,CAST(' ' as CHAR(01))								as 'In Use'							 
	  ,CAST(ANAL_T0	AS CHAR(15))						as 'Analysis Code 0'				 
	  ,CAST(ANAL_T1	AS CHAR(15))						as 'Analysis Code 1'				 
	  ,CAST(ANAL_T2	AS CHAR(15))						as 'Analysis Code 2'				 
	  ,CAST(ANAL_T3	AS CHAR(15))						as 'Analysis Code 3'				 
	  ,CAST(ANAL_T4	AS CHAR(15))						as 'Analysis Code 4'				 
	  ,CAST(ANAL_T5	AS CHAR(15))						as 'Analysis Code 5'				  		
	  ,CAST(ANAL_T6	AS CHAR(15))						as 'Analysis Code 6'						
	  ,CAST(ANAL_T7	AS CHAR(15))						as 'Analysis Code 7'								
	  ,CAST(ANAL_T8	AS CHAR(15))						as 'Analysis Code 8'				
	  ,CAST(ANAL_T9	AS CHAR(15))						as 'Analysis Code 9'				
      ,CAST(CONVERT(char(08),GETDATE(),112) as CHAR(08))	as 'Post Date'			
      ,CAST(' ' as CHAR(113))								as 'Filler6'											
      ,sub.LegalEntity																							
      ,SubjectArea
      ,Period
      ,FileSuffix       
 from 	dbo.SubLedger	 sub														-- subledger table 	
 JOIN admin.AccountingTreatment acct									-- Primary Table that describes an Accounting Treatment
			ON acct.AccountingTreatmentID = sub.AccountingTreatmentID
		  and  SubjectArea = 'ICP'                                             --Select only ICP Treatments	
JOIN 	admin.AccountingTreatmentControl cont							-- Ensures that onlythe expense side of the double entry on Sub Ledger is extracted  
			ON acct.AccountingTreatmentID = cont.AccountingTreatmentID  
where cont.Active = 1
Group by sub.AccountCode,
			Period,
			TransactionDate,
			DebitCredit,
			JournalType,
			JournalSource,
			TransactionReference,
			Description,
			DueDate,
			ConversionCode,
			ConversionRate,
			Anal_T0,
			Anal_T1,
			Anal_T2,
			Anal_T3,
			Anal_T4,
			Anal_T5,
			Anal_T6,
			Anal_T7,
			Anal_T8,
			Anal_T9,		
			sub.LegalEntity,																							
			SubjectArea,
		    FileSuffix       






