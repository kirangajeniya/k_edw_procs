


CREATE  VIEW [dbo].[vw_SunGL_JournalEntries_AR_v6]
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
      ,CAST(sub.TransactionReference AS CHAR(30)) as 'Trans Ref'				
																	 
      ,CAST(' ' as CHAR(05))									as 'Filler4'						 
      ,Case when sub.Description is null then cast(' ' AS CHAR(50)) 
				Else CAST(Rtrim(sub.Description) AS CHAR(50))	
	   End	    														as 'Description'					 
      ,CAST(' ' as CHAR(08))									as 'Filler_Entry_Date'					 
      ,CAST(' ' as CHAR(07))									as 'Filler_Entry_Period'
	  ,CAST(' ' as CHAR(08))									as 'Filler_Due_Date'					 
  --    ,Case 
		--	When DueDate is Null then CAST(' ' as CHAR(08)) 
		--Else 
		--	CAST(DueDate as CHAR(08))															 
		--End							    						as 'Due Date'   
      ,CAST(' ' as CHAR(06))								as 'Payment'						 
      ,CAST(' ' as CHAR(09))								as 'Alloc ref'						 
      ,CAST(' ' as CHAR(08))								as 'P\A date'						 
      ,CAST(' ' as CHAR(07))								as 'P\A Period'						 
      ,CAST(' ' as CHAR(01))								as 'Filler7'							 
      --,CAST(' ' as CHAR(10))								as 'Asset Code'		
	  ,CAST(ISNULL(GD9,' ') as CHAR(10))	                as 'GD9'				 
      ,CAST(' ' as CHAR(05))								as 'Filler5'
      
      ,CASE
			WHEN Treatment = 'SME AR' OR Treatment = 'CANADA AR' THEN
				CAST(isNULL(ConversionCode,'') AS CHAR(05))
			Else 							 
				CAST(ConversionCode AS CHAR(05))
		END as 'Conversion Code'
	  
	  ,CASE
			WHEN Treatment = 'SME AR' OR Treatment = 'CANADA AR' OR Treatment ='Dragon AR-Refund' THEN
					CAST(' ' as CHAR(09))
			ELSE			 
				Cast(Replace(Replace(REPLICATE('0',11 - LEN(ConversionRate * 10)) + CAST((ConversionRate * 10) as char(12)),'.',''),'-','0') as CHAR(09)) 
		END as  [Conversion Rate]  --192
		
      ,CAST(' ' as CHAR(09))								as 'Filler8'  
      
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
	 ,CAST(ISNULL(L01,' ')	AS CHAR(15))						as 'Analysis Code 0'				 
	  ,CAST(ISNULL(L02,' ')	AS CHAR(15))						as 'Analysis Code 1'				 
	  ,CAST(ISNULL(L03,' ')	AS CHAR(15))						as 'Analysis Code 2'				 
	  ,CAST(ISNULL(L04,' ')	AS CHAR(15))						as 'Analysis Code 3'				 
	  ,CAST(ISNULL(L05,' ')	AS CHAR(15))						as 'Analysis Code 4'				 
	  ,CAST(ISNULL(L06,' ')	AS CHAR(15))						as 'Analysis Code 5'				  		
	  ,CAST(ISNULL(L07,' ')	AS CHAR(15))						as 'Analysis Code 6'						
	  ,CAST(ISNULL(L08,' ')	AS CHAR(15))						as 'Analysis Code 7'								
	  ,CAST(ISNULL(L09,' ')	AS CHAR(15))						as 'Analysis Code 8'				
	  ,CAST(ISNULL(L10,' ')	AS CHAR(15))						as 'Analysis Code 9'				
      ,CAST(' ' as CHAR(08))	as 'Filler_Post_Date'			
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
      --,act.AccountingTreatmentID 
      ,cct.SourceSystem										as SourceSystem
	  ,Cast(Replace(Replace(REPLICATE('0',21 - LEN(SUM(ISNULL([ReportingAmount_3],0)))) + CAST((Sum(ISNULL([ReportingAmount_3],0))) as char(20)),'.',''),'-','0') as CHAR(20)) as [CURR_3]
	  ,Cast(Replace(Replace(REPLICATE('0',21 - LEN(SUM(ISNULL([ReportingAmount_4],0)))) + CAST((Sum(ISNULL([ReportingAmount_4],0))) as char(20)),'.',''),'-','0') as CHAR(20)) as [CURR_4]
	  ,CAST(generaldesc	AS CHAR(20)) as 'GD1'
	  ,sum(ReportingAmount_3) as reportingamount3_decimal
	  ,sum(ReportingAmount_4) as reportingamount4_decimal
FROM 
       dbo.[SubLedger_AR_V6_2020008] sub
INNER JOIN
       Accounting.admin.AccountingTreatment_V6 act
              on sub.AccountingTreatmentID = act.AccountingTreatmentID
              and  Treatment in( 'AR Receipts', 'AR Allocations','AR Write Off','SME AR','CANADA AR','Dragon AR-Refund')
 INNER JOIN
 (Select distinct SourceSystem,Frequency,AccountingTreatmentID 
		/*--distinct CASE WHEN cct.[LegalEntity] IN('AWD','AWR') THEN 'ADU'
					--WHEN cct.[LegalEntity] IN('AWL','ARL') THEN 'ALO'
					--ELSE cct.[LegalEntity]
					--END as LegalEntity */
			
		From Accounting.admin.AccountingTreatmentCustomizations_v6 cct) cct
			on sub.AccountingTreatmentID = cct.AccountingTreatmentID 
			 /*
			 and sub.LegalEntity = CASE WHEN cct.[LegalEntity] IN('AWD','AWR') THEN 'ADU'
												WHEN cct.[LegalEntity] IN('AWL','ARL') THEN 'ALO'
												ELSE cct.[LegalEntity]
												END */
          and sub.SourceSystem = cct.SourceSystem 

       --admin.AccountingTreatmentCustomizations_V6 cct
       --       on sub.AccountingTreatmentID = cct.AccountingTreatmentID   
       --   --    and sub.legalentity = CASE WHEN cct.[LegalEntity] IN('AWD','AWR') THEN 'ADU'
							--			--WHEN cct.[LegalEntity] IN('AWL','ARL') THEN 'ALO'
							--			--ELSE cct.[LegalEntity]
							--			--END                    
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
      ,L01
      ,L02
      ,L03
      ,L04
      ,L05
      ,L06
      ,L07
      ,L08
      ,L09
      ,L10
      ,sub.LegalEntity
      ,sub.Bank_Acct_Name
      ,sub.Company			
      ,SubjectArea
      ,Period
      ,FileSuffix
      ,cct.SourceSystem
      ,act.Treatment
      --,act.AccountingTreatmentID 
	  ,GD9
	  ,generaldesc












