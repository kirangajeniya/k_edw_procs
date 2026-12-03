


CREATE   VIEW  [at].[vw_SunGL_JournalEntries]

AS 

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
      ,CAST(DebitCredit AS CHAR(01))						AS 'DR\CR'						 
      ,CAST(' ' AS CHAR(01))									AS 'Alloc Mark'					 
      ,CAST(sub.JournalType	AS		CHAR(05))					AS 'Journal Type'				 
      ,CAST(sub.JournalSource AS CHAR(05))					AS 'Journal Source'			 
      ,CAST(sub.TransactionReference AS CHAR(30))			AS 'Trans Ref'					 
      ,CAST(' ' AS CHAR(05))									AS 'Filler4'	
      ,CASE WHEN sub.Description IS NULL THEN CAST(' ' AS CHAR(50)) ELSE 					 
       CAST(RTRIM(sub.Description) AS CHAR(50)) END 		AS 'Description'					 
       ,CAST(' ' AS CHAR(08))									AS 'Filler_Entry Date'					 
        ,CAST(' ' AS CHAR(07))									AS 'Filler_Entry Period'		
		,CAST(' ' AS CHAR(08))									AS 'Filler_Due_Date'		 
  --    ,Case 
		--	When DueDate is Null then CAST(' ' as CHAR(08)) 
		--Else 
		--	CAST(DueDate as CHAR(08))															 
		--End							    						as 'Due Date'   
      ,CAST(' ' AS CHAR(06))								AS 'Payment'						 
      ,CAST(' ' AS CHAR(09))								AS 'Alloc ref'						 
      ,CAST(' ' AS CHAR(08))								AS 'P\A date'						 
      ,CAST(' ' AS CHAR(07))								AS 'P\A Period'						 
      ,CAST(' ' AS CHAR(01))								AS 'Filler7'							 
     -- ,CAST(' ' as CHAR(10))								as 'Asset Code'
	  ,CAST(ISNULL(GD9,' ')	AS CHAR(10)) AS 'GD9'					 
      ,CAST(ISNULL(sub.GD7,'') AS CHAR(05))					AS 'Filler5'							 
      ,CAST(ConversionCode AS CHAR(05))				AS 'Conversion Code'
      ,CASE WHEN ConversionRate IS NULL THEN CAST(' ' AS CHAR(09))
		ELSE
		CAST(REPLACE(REPLACE(REPLICATE('0',11 - LEN(ConversionRate * 10)) + CAST((ConversionRate * 10) AS CHAR(12)),'.',''),'-','0') AS CHAR(09)) 
		END AS  [Conversion Rate]  --192			 
      ,CAST(' ' AS CHAR(09))								AS 'Filler8'                             
      ,CAST(REPLACE(REPLACE(REPLICATE('0',19 - LEN(SUM(OtherAmount))) + CAST((SUM(OtherAmount)) AS CHAR(18)),'.',''),'-','0') AS CHAR(18)) AS [Other Amount]  --210
      ,CAST(' ' AS CHAR(06))								AS 'Filler10'							 
	  ,CAST(' ' AS CHAR(01))								AS 'Dec Places'						 
	  ,CAST(' ' AS CHAR(03))								AS 'Operator ID'					 
	  ,CAST(' ' AS CHAR(01))								AS 'Nxt Pd Rev'						 
	  ,CAST(' ' AS CHAR(01))								AS 'text linked'						 
	  ,CAST(' ' AS CHAR(01))								AS 'Rough'							 
	  ,CAST(' ' AS CHAR(01))								AS 'In Use'							 
	  ,CAST(ISNULL(L_01,' ')	AS CHAR(15))						AS 'Analysis Code 0'				 
	  ,CAST(ISNULL(L_02,' ')	AS CHAR(15))						AS 'Analysis Code 1'				 
	  ,CAST(ISNULL(L_03,' ')	AS CHAR(15))						AS 'Analysis Code 2'				 
	  ,CAST(ISNULL(L_04,' ')	AS CHAR(15))						AS 'Analysis Code 3'				 
	  ,CAST(ISNULL(L_05,' ')	AS CHAR(15))						AS 'Analysis Code 4'				 
	  ,CAST(ISNULL(L_06,' ')	AS CHAR(15))						AS 'Analysis Code 5'				  		
	  ,CAST(ISNULL(L_07,' ')	AS CHAR(15))						AS 'Analysis Code 6'						
	  ,CAST(ISNULL(L_08,' ')	AS CHAR(15))						AS 'Analysis Code 7'								
	  ,CAST(ISNULL(L_09,' ')	AS CHAR(15))						AS 'Analysis Code 8'				
	  ,CAST(ISNULL(L_10,' ')	AS CHAR(15))						AS 'Analysis Code 9'				
      ,CAST(' ' AS CHAR(08))	AS 'Filler_Post_Date'			
      ,CAST(' ' AS CHAR(113))								AS 'Filler6'											
      ,sub.LegalEntity	
      ,SubjectArea
      ,Period
      ,FileSuffix
      ,SUM(Amount) AS Amount_decimal
      ,SUM(OtherAmount) AS OtherAmount_Decimal
      --,act.Treatment											as Treatment
      --,act.AccountingTreatmentID                        as AccountingTreatmentID
     -- ,CASE WHEN SUB.SOURCESYSTEM IN ('DRAGON','IVOS') THEN 'DRAGON' ELSE SUB.SOURCESYSTEM END as SourceSystem 	 
      ,SUB.SOURCESYSTEM AS SourceSystem
	  ,cct.Frequency    AS Frequency
      ,sub.PaymentMethod
	 -- ,Cast(Replace(Replace(REPLICATE('0',19 - LEN(SUM(Amount))) + CAST((Sum(Amount)) as char(18)),'.',''),'-','0') as CHAR(18))  as Amount  --65
	  ,CAST(REPLACE(REPLACE(REPLICATE('0',21 - LEN(SUM(ISNULL([ReportingAmount_3],0)))) + CAST((SUM(ISNULL([ReportingAmount_3],0))) AS CHAR(20)),'.',''),'-','0') AS CHAR(20)) AS [CURR_3]
	  ,CAST(REPLACE(REPLACE(REPLICATE('0',21 - LEN(SUM(ISNULL([ReportingAmount_4],0)))) + CAST((SUM(ISNULL([ReportingAmount_4],0))) AS CHAR(20)),'.',''),'-','0') AS CHAR(20)) AS [CURR_4]
	  ,CAST(generaldesc	AS CHAR(20)) AS 'GD1'
	  ,SUM(ReportingAmount_3) AS reportingamount3_decimal
	  ,SUM(ReportingAmount_4) AS reportingamount4_decimal
	  ,CAST(sub.AT_RECON_ID AS CHAR(20)) AS 'GD3'
	  ,CAST(sub.GD8 AS CHAR(20)) AS 'GD8'
FROM 
       --dbo.SubLedger_NTT sub
       --at.SubLedger_Details sub
       --AT.SubLedger sub
       
(SELECT DISTINCT AccountingTreatmentID
      ,Period
      ,AccountCode
      ,TransactionDate
      ,Amount
      ,DebitCredit
      ,ConversionCode
      ,ConversionRate
      ,OtherAmount
      ,JournalType
      ,JournalSource
      ,TransactionReference
      ,Description
      ,LegalEntity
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
      ,SubjectToPooling
      ,SubjectToICP
      ,SubjectToICPAssumption
      ,DueDate
      --,DateAdded
      ,CATA_LOB
      ,SourceSystem
      ,Policy_Number
      ,PaymentMethod
      ,ICPPercentage
      ,CommissionICPPercent
      ,FETICPPercent
      ,ReportingAmount_3
      ,ReportingAmount_4
      ,GeneralDesc
      ,GD9
      ,GD8
	  ,GD7
      ,AT_RECON_ID
  FROM AT.SubLedger_Sign
)sub
INNER JOIN
at.AccountingTreatment act
ON sub.AccountingTreatmentID = act.AccountingTreatmentID
INNER JOIN
		(SELECT DISTINCT SourceSystem,Frequency,AccountingTreatmentID 			
		FROM at.AccountingTreatmentCustomizations cct) cct
			ON sub.AccountingTreatmentID = cct.AccountingTreatmentID 
          AND sub.SourceSystem = cct.SourceSystem
WHERE Amount <> 0.00
			AND act.Active = 1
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
	  ,GeneralDesc
	  ,sub.LegalEntity
      ,SubjectArea
      ,Period
      ,FileSuffix
      ,sub.Sourcesystem
      --,act.Treatment
     --,act.AccountingTreatmentID 
     ,cct.Frequency
     ,sub.PaymentMethod
	 ,GD9
	 ,sub.AT_RECON_ID
	 ,sub.GD8,sub.GD7

