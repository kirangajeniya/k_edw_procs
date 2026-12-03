
CREATE VIEW [dbo].[vw_SunGL_JournalEntries_OB_JUL13FIX]
AS 


SELECT CAST(AccountCode	as CHAR(10))	as 'Account Code'		 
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
      ,CAST(sub.TransactionReference AS CHAR(10))			as 'Trans Ref'					 
      ,CAST(' ' as CHAR(05))									as 'Filler4'	
      ,Case when sub.Description is null then cast(' ' as char(25)) else 					 
       CAST(Rtrim(sub.Description) AS CHAR(25)) end 		as 'Description'					 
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
  --    ,
  --     Case
		--When FileSuffix = 'UE' Then
		--	CAST('USD' AS CHAR(05))
		--Else
		--	CAST(ConversionCode AS CHAR(05))			
		--End As 'Conversion Code'	
	 ,CAST(ConversionCode AS CHAR(05))				as 'Conversion Code'	
      --,Cast(Replace(Replace(REPLICATE('0',11 - LEN(ConversionRate * 10)) + CAST((ConversionRate * 10) as char(11)),'.',''),'-','0') as CHAR(10)) as  [Conversion Rate]  --192			 
      ,Cast(REPLICATE(' ',10) as CHAR(10)) as  [Conversion Rate]  --192			 
      ,CAST(' ' as CHAR(08)) as 'Filler8'                             
      --,Case
	--	When FileSuffix = 'UE' Then
	--		Cast(Replace(Replace(REPLICATE('0',19 - LEN(SUM(Amount))) + CAST((Sum(Amount)) as char(18)),'.',''),'-','0') as CHAR(18))
	--	Else
	--	Cast(Replace(Replace(REPLICATE('0',19 - LEN(SUM(OtherAmount))) + CAST((Sum(OtherAmount)) as char(18)),'.',''),'-','0') as CHAR(18))
	  --End
       --as [Other Amount]  --210
       ,Cast(Replace(Replace(REPLICATE('0',19 - LEN(SUM(OtherAmount))) + CAST((Sum(OtherAmount)) as char(18)),'.',''),'-','0') as CHAR(18)) as [Other Amount]  --210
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
      ,Sum(Amount) as Amount_decimal
      ,Sum(OtherAmount) as OtherAmount_Decimal
      --,act.Treatment											as Treatment
      --,act.AccountingTreatmentID                        as AccountingTreatmentID
      ,cct.SourceSystem										as SourceSystem 	
      --,Case When act.Treatment Like '%RI - OB%'	Then 'Assumed' Else 'Direct' End BusinessType
FROM 
       dbo.SubLedger sub
INNER JOIN
       admin.AccountingTreatment act
              on sub.AccountingTreatmentID = act.AccountingTreatmentID
INNER JOIN
       admin.AccountingTreatmentCustomizations cct
              on sub.AccountingTreatmentID = cct.AccountingTreatmentID 
              and sub.LegalEntity = cct.LegalEntity
              And sub.SourceSystem = cct.SourceSystem           
where Amount <> 0.00 And sub.SourceSystem = 'OPENBOX'
and CASE
		WHEN sub.AccountingTreatmentID = 315 and sub.Policy_Number = 'P01952B12A' Then 'NO'
		WHEN sub.AccountingTreatmentID = 317 and sub.Policy_Number = 'P01952B12A' Then 'NO'
		WHEN sub.AccountingTreatmentID = 320 and sub.Policy_Number = 'P01952B12A' Then 'NO'
		Else 'YES'
	END = 'YES'
   GROUP BY
       Period
      ,AccountCode
      ,TransactionDate
      ,DebitCredit   
      ,sub.JournalType
      ,sub.JournalSource
      ,sub.TransactionReference
      ,sub.Description
      ,DueDate
      ,ConversionCode
      --,ConversionRate   -- We do not need this Grouping as we do not use it to send to SUN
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
      ,SubjectArea
      ,Period
      ,FileSuffix
      ,cct.Sourcesystem
      --,act.Treatment -- We do not need this Grouping as we do not use it to send to SUN
     --,act.AccountingTreatmentID  -- We do not need this Grouping as we do not use it to send to SUN

























