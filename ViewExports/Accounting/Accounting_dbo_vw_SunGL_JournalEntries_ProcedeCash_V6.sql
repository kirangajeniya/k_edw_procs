 
 
 CREATE  VIEW [dbo].[vw_SunGL_JournalEntries_ProcedeCash_V6]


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
      ,CAST(sub.TransactionReference AS CHAR(30))			as 'Trans Ref'					 
      ,CAST(' ' as CHAR(05))									as 'Filler4'	
      ,Case when sub.Description is null then cast(' ' as char(50)) else 					 
       CAST(Rtrim(sub.Description) AS CHAR(50)) end 		as 'Description'					 
      ,CAST(' ' as CHAR(08))									as 'Entry Date'	
      ,CAST(Convert(Numeric(8,0),Convert(Varchar(15),GETDATE(),112))as CHAR(08)) as 'Entry Date A'	
      ,CAST(' ' as CHAR(07))									as 'Entry Period'
      ,CAST(Period	as CHAR(07))							as 'Entry Period A'
	  ,CAST(' ' as CHAR(08))									as 'Filler_Due_Date'	
  --   /* V6 CHANGES START FOR DUE DATE
  -- ,Case When DueDate is Null then CAST(' ' as CHAR(08)) 
		--Else 
		--	CAST(DueDate as CHAR(08))															 
		--End							    						as 'Due Date'   
		--V6 CHANGES END FOR DUE DATE */
       ,CAST(' ' as CHAR(06))								as 'Payment'						 
       ,CAST(' ' as CHAR(09))								as 'Alloc ref'
       --,Cast('9' + Replace(Replace(REPLICATE('0',8 - LEN(Policy_Number)) + CAST((Policy_Number) as char(8)),'.',''),'-','0') as CHAR(09))  as 'Alloc ref A'
       ,Convert(Varchar(4),YEAR(GETDATE())) + '0' + Right('0' + Convert(Varchar(2),MONTH(GETDATE())),2) + Right('0' + Convert(Varchar(2),DAY(GETDATE())),2) as 'Alloc ref A'
      ,CAST(' ' as CHAR(08))								as 'P\A date'
      ,CAST(Convert(Numeric(8,0),Convert(Varchar(15),GETDATE(),112))as CHAR(08)) as 'P\A date A'
      ,CAST(' ' as CHAR(07))								as 'P\A Period'	
      ,Convert(Varchar(4),YEAR(GETDATE())) + '0' + Right('0' + Convert(Varchar(2),MONTH(GETDATE())),2) as 'P\A Period A'
      --,CAST(Period	as CHAR(07))							as 'P\A Period A'	
      ,CAST(' ' as CHAR(01))								as 'Filler7'							 
     /* ASSET CODE REPLACED BY GD9 IN V6 */ 
	   --,CAST(' ' as CHAR(10))								as 'Asset Code'	
	  ,CAST(ISNULL(GD9,' ') as CHAR(10))	as 'GD9'	
	  /* ASSET CODE CHANGE ENDS */				 
      ,CAST(' ' as CHAR(05))								as 'Filler5'							 
      ,CAST(ConversionCode AS CHAR(05))				as 'Conversion Code'
      ,CASE 
		When ConversionRate is NULL Then CAST(' ' as CHAR(09))
		Else	
		Cast(Replace(Replace(REPLICATE('0',11 - LEN(ConversionRate * 10)) + CAST((ConversionRate * 10) as char(12)),'.',''),'-','0') as CHAR(09)) 
	  End as  [Conversion Rate]  --192			 
      ,CAST(' ' as CHAR(09))								as 'Filler8'                             
      ,Cast(Replace(Replace(REPLICATE('0',19 - LEN(SUM(OtherAmount))) + CAST((Sum(OtherAmount)) as char(18)),'.',''),'-','0') as CHAR(18)) as [Other Amount]  --210
      ,CAST(' ' as CHAR(06))								as 'Filler10'							 
	  ,CAST(' ' as CHAR(01))								as 'Dec Places'						 
	  ,CAST(' ' as CHAR(03))								as 'Operator ID'					 
	  ,CAST(' ' as CHAR(01))								as 'Nxt Pd Rev'						 
	  ,CAST(' ' as CHAR(01))								as 'text linked'						 
	  ,CAST(' ' as CHAR(01))								as 'Rough'							 
	  ,CAST(' ' as CHAR(01))								as 'In Use'							 
	  ,CAST(ISNULL(L_01,' ')	AS CHAR(15))						as 'Analysis Code 0'				 
	  ,CAST(ISNULL(L_02,' ')	AS CHAR(15))						as 'Analysis Code 1'				 
	  ,CAST(ISNULL(L_03,' ')	AS CHAR(15))						as 'Analysis Code 2'				 
	  ,CAST(ISNULL(L_04,' ')	AS CHAR(15))						as 'Analysis Code 3'				 
	  ,CAST(ISNULL(L_05,' ')	AS CHAR(15))						as 'Analysis Code 4'				 
	  ,CAST(ISNULL(L_06,' ')	AS CHAR(15))						as 'Analysis Code 5'				  		
	  ,CAST(ISNULL(L_07,' ')	AS CHAR(15))						as 'Analysis Code 6'						
	  ,CAST(ISNULL(L_08,' ')	AS CHAR(15))						as 'Analysis Code 7'								
	  ,CAST(ISNULL(L_09,' ')	AS CHAR(15))						as 'Analysis Code 8'				
	  ,CAST(ISNULL(L_10,' ')	AS CHAR(15))						as 'Analysis Code 9'			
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
      ,cct.Frequency                                          as Frequency
      ,CASE 
		When sub.PaymentMethod is NULL Then CAST(' ' as CHAR(1))
		Else
		CAST(PaymentMethod as CHAR(1))	
	  End as PaymentMethod
      ,sub.Policy_Number
      ,CATA_LOB
	  ,Cast(Replace(Replace(REPLICATE('0',21 - LEN(SUM(ISNULL([ReportingAmount_3],0)))) + CAST((Sum(ISNULL([ReportingAmount_3],0))) as char(20)),'.',''),'-','0') as CHAR(20)) as [CURR_3]
	  ,Cast(Replace(Replace(REPLICATE('0',21 - LEN(SUM(ISNULL([ReportingAmount_4],0)))) + CAST((Sum(ISNULL([ReportingAmount_4],0))) as char(20)),'.',''),'-','0') as CHAR(20)) as [CURR_4]
	  ,CAST(generaldesc	AS CHAR(20)) as 'GD1'
	  ,CAST(ISNULL(GD8,' ')	 AS CHAR(20)) AS 'GD8'
FROM 
       dbo.SubLedger_V6 sub
INNER JOIN
       admin.AccountingTreatment_v6 act
              on sub.AccountingTreatmentID = act.AccountingTreatmentID
        
INNER JOIN
       (Select distinct SourceSystem,Frequency,AccountingTreatmentID 
				
		From admin.AccountingTreatmentCustomizations_v6 cct) CCT
              on sub.AccountingTreatmentID = cct.AccountingTreatmentID 
			  AND SUB.SOURCESYSTEM = CCT.SOURCESYSTEM
--INNER JOIN
--		(Select distinct CASE WHEN cct.[LegalEntity] IN('AWD','AWR') THEN 'ADU'
--					WHEN cct.[LegalEntity] IN('AWL','ARL') THEN 'ALO'
--					ELSE cct.[LegalEntity]
--					END as LegalEntity,SourceSystem,Frequency,AccountingTreatmentID 
--		From admin.AccountingTreatmentCustomizations cct) cct
--			on sub.AccountingTreatmentID = cct.AccountingTreatmentID 
--			 and sub.LegalEntity = CASE WHEN cct.[LegalEntity] IN('AWD','AWR') THEN 'ADU'
--												WHEN cct.[LegalEntity] IN('AWL','ARL') THEN 'ALO'
--												ELSE cct.[LegalEntity]
--												END
--          and sub.SourceSystem = cct.SourceSystem 
                      
where Amount <> 0.00 And AccountCode NOT Like '10%' AND AccountCode NOT Like '11%'
AND act.SubjectArea ='Cash'
			and act.Active = 1
               
          --   and sub.LegalEntity = CASE WHEN cct.[LegalEntity] IN('AWD','AWR') THEN 'ADU'
										--WHEN cct.[LegalEntity] IN('AWL','ARL') THEN 'ALO'
										--ELSE cct.[LegalEntity]
										--END 
          --    and sub.SourceSystem = cct.SourceSystem 
               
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
      ,ConversionRate   
	  ,L_01
      ,L_02
      ,L_03
      ,L_04
      ,L_05
      ,L_06
      ,L_07
      ,L_08
      ,L_09
      ,L_10
      ,sub.LegalEntity
      ,SubjectArea
      ,Period
      ,FileSuffix
      ,cct.Sourcesystem
     -- ,act.Treatment
    -- ,act.AccountingTreatmentID 
     ,cct.Frequency
     ,sub.PaymentMethod
     ,sub.Policy_Number
     ,CATA_LOB
	 ,GD9
	 ,Generaldesc
	 ,GD8














