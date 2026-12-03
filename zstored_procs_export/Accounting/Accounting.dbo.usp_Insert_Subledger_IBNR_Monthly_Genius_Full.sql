-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_IBNR_Monthly_Genius_Full











CREATE Procedure [dbo].[usp_Insert_Subledger_IBNR_Monthly_Genius_Full] 

	 

				
as				

Begin Try 
/**********************************************************************************
**     Name:    [dbo].[usp_Insert_Subledger_IBNR_Monthly_Genius_full]  for a given periods
**     Desc:    Inserts to the dbo Sub Ledger table from Genius Source Tables
**                 By Accounting Period = the month to be loaded
** 
**     Tables: dbo.SubLedger, admin.AccountingTreatment, admin.AccountingTreatmentCustomizations
**                admin.AccountingTreatmentControl  These are the same AccountingTreatmentID values
**                used by DRAGON so be sure to include Source System ID when looking at these 
**  
**      IBNR Gross Monthly Payments					Treatment ID 33   US and Internaltional Business  
**      Monthly Gross ALAE IBNR Payments			Treatment ID 34   US Business   
**		  Monthly IBNR ALEA Payments					Treatment ID 61   US Business  
**      Monthly CEDED IBNR Payments					Treatment ID 35   US and Internaltional Business   
**      Monthly IBNR CEDED ALAE						Treatment ID 60   US Business   
**      Monthly Ceded ALAE								Treatment ID 62   US Business   
**      Monthly ULAE IBNR									Treatment ID 36   US and Internaltional Business  
** 
** 33,34,35,36,60,61,62 and SourceSytem = 'GENIUS'
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**     01/12/2011   CJ                        Updated for Source System
**
**********************************************************************************/
Declare @ErrorMessage varchar(2000)
		  ,@ErrorSeverity 	int 
		  ,@ErrorState	    int
		  ,@Accounting_Period datetime
		  
Set @ErrorMessage =  '  '  
Set @ErrorSeverity = 0
Set @ErrorState = 0	 

--------------------  Insert IBNR Gross Monthly Payments --Treatment ID 33 US Business -----------------------------------------

INSERT INTO [Accounting].[dbo].[SubLedger]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           ,[ConversionRate]
           ,[OtherAmount]
           ,[JournalType]
           ,[JournalSource]
           ,[TransactionReference]
           ,[Description]
           ,[LegalEntity]
           ,[ANAL_T0]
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
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,ibnr.Period
     ,admn.AccountCode as AccountCode
     ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
     ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)				as Amount
     ,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit ELSE admn.ContraCreditDebit END as CreditDebit                      
     ,'USD'																		as CurrencyCode -- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00)										as ConverstionRate -- This will always be 1 for IBNR
     ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)		as OtherAmount -- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	 end																		   as JournalType                                                                              
    ,admn.JournalSource													   as JournalSource
    ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as TransactionReference
    ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as Description
    ,case when ibnr.SourceLegalEntity = 'AWTC' and ANAL_T7 = 'LONDON' 	THEN 'AWL' 
				ELSE ibnr.LegalEntity
	 END																			as LegalEntity  -- Legal Entity is a key field when creating the extract files, it determins the files name
    ,case when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
      end																			as ANAL_T0 -- State Code
     ,ibnr.ANAL_T1																as ANAL_T1  -- Business Type 
     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
     ,cast(' ' as varchar(15))                                               as ANAL_T3   -- Analysis Code T3 is not use for Premium Booking
     ,cast(' ' as varchar(15))												as ANAL_T4    
     ,cast(' ' as varchar(15))												as ANAL_T5                                                                                        -- Analysis Code T4 is not use for Premium Booking
     ,cast(' ' as varchar(15))												as ANAL_T6                                                                                         -- Analysis Code T6 is not use for Premium Booking
     ,ibnr.ANAL_T7																as ANAL_T7 --Branch 
     ,Case 
			When  ibnr.AssumedDirectFlag = '-9999' then ' '
       		Else	 ibnr.AssumedDirectFlag 
       	end																		AS ANAL_T8                                                            
       ,aslob.aslobcode														as ANAL_T9                                                                 
       ,0																			as SubjectToPooling
       ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded
	   ,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number              	
		FROM (SELECT Period, 
							PolicySource, 
							legalmap.LegalEntityCode						as LegalEntity,
							LegalEntity											as SourceLegalEntity,
							Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, GrossIBNRChange_Total,  CededIBNRChange_Total, PolicyYear
						from  IBNR.dbo.IBNR_Monthly_SunGL_Staging 		-- Fact table
						 join  [DM_DataStandard].[SunGL].[LegalEntityMap] legalmap
						   on   legalmap.EDWLegalEntityCode = LegalEntity 
						   and legalmap.active = 1						
       				WHERE PolicySource = 'GENIUS' 
            --            and PERIOD = @PERIOD                        
						AND ANAL_T1 <> 'I'   -- Only include US busuiness (I == International)
                        and (GrossIBNRChange_Total <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								'USD' AS CONVERSIONCODE, 
								1.00 AS CONVERSIONRATE, 
								cus.JournalType, 
								cus.JournalTypeYE, 
								cus.JournalSource,
								cus.SourceSystem,  
								cnt.SunGardAccountCode,
								cus.LegalEntity as legalEntity,
								legal.EdwLegalEntityCode	as SourceLegalEntity
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.SunGL.LegalEntityMap legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.LegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = legal.LegalEntityCode   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Monthly Gross IBNR'
								)  admn --  AccountingTreatmentid = 33 
				ON ibnr.Legalentity = admn.LegalEntity		
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   
			Left JOIN
					DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
						ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
			Left JOIN
				 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode    

If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for table dbo.Subledger Treatment 33 US Business Genius  dbo.[SunGL].[usp_Subledger_IBNRMonthly Genius] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	        
--------------------  Insert IBNR Gross Monthly Payments --Treatment ID 33 International Business -----------------------------------------

INSERT INTO [Accounting].[dbo].[SubLedger]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           ,[ConversionRate]
           ,[OtherAmount]
           ,[JournalType]
           ,[JournalSource]
           ,[TransactionReference]
           ,[Description]
           ,[LegalEntity]
           ,[ANAL_T0]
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
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,ibnr.Period
     ,admn.AccountCode as AccountCode
     ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
     ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)				as Amount
     ,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit ELSE admn.ContraCreditDebit END as CreditDebit                      
     ,'USD'																		as CurrencyCode -- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00)										as ConverstionRate -- This will always be 1 for IBNR
     ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)		as OtherAmount -- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	 end																		   as JournalType                                                                              
    ,admn.JournalSource													   as JournalSource
    ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as TransactionReference
    ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as Description
    ,case when ibnr.SourceLegalEntity = 'AWTC' and ANAL_T7 = 'LONDON' 	THEN 'AWL' 
				ELSE ibnr.LegalEntity
			 END					    											       as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name
    ,cast(' ' as varchar(15))												as ANAL_T0 -- State Code
    ,cast(' ' as varchar(15))  												as ANAL_T1  -- Business Type 
     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
     ,cast(' ' as varchar(15))                                               as ANAL_T3   -- Analysis Code T3 is not use for Premium Booking
     ,cast(' ' as varchar(15))		                                        as ANAL_T4    
     ,cast(' ' as varchar(15))												as ANAL_T5                                                                                        -- Analysis Code T4 is not use for Premium Booking
     ,cast(' ' as varchar(15))												as ANAL_T6                                                                                         -- Analysis Code T6 is not use for Premium Booking
     ,cast(' ' as varchar(15))												as ANAL_T7  
     ,cast(' ' as varchar(15))												AS ANAL_T8                                                            
     ,cast(' ' as varchar(15))												as ANAL_T9                                                                 
     ,0																			as SubjectToPooling
     ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
     ,GETDATE() as DateAdded
	 ,admn.SourceSystem                                                  as SourceSystem
	 ,cast(' ' as varchar(75))                                              as Policy_Number              
	FROM (SELECT Period, 
							PolicySource, 
							legalmap.LegalEntityCode						as LegalEntity,		--legalmap.LegalEntityCode as LegalEntity, 
							LegalEntity  as SourceLegalEntity,
							Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, GrossIBNRChange_Total,  CededIBNRChange_Total, PolicyYear
						from  IBNR.dbo.IBNR_Monthly_SunGL_Staging 		-- Fact table
						  join  [DM_DataStandard].[SunGL].[LegalEntityMap] legalmap
						   on   legalmap.EDWLegalEntityCode = LegalEntity 
						   and legalmap.active = 1						
       				WHERE PolicySource = 'GENIUS' 
         --               and PERIOD = @PERIOD                        
						AND ANAL_T1 = 'I'   -- Only include Intl busuiness (I == International)
                        and (GrossIBNRChange_Total <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								'USD' AS CONVERSIONCODE, 
								1.00 AS CONVERSIONRATE, 
								cus.JournalType, 
								cus.JournalTypeYE, 
								cus.JournalSource,
								cus.SourceSystem,  
								cnt.SunGardAccountCode,
								cus.LegalEntity as legalEntity,
								legal.EdwLegalEntityCode	as SourceLegalEntity
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.SunGL.LegalEntityMap legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.LegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = legal.LegalEntityCode   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Monthly Gross IBNR'
								)  admn --  AccountingTreatmentid = 33 
				ON ibnr.Legalentity = admn.LegalEntity		
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   
		

If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_IBNRMonthly Genius Insert1] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	        
	       	       
--------------  Insert Monthly Gross ALAE IBNR Payments ---Treatment ID 34 US Business Type ----------------------------------------

INSERT INTO [Accounting].[dbo].[SubLedger]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           ,[ConversionRate]
           ,[OtherAmount]
           ,[JournalType]
           ,[JournalSource]
           ,[TransactionReference]
           ,[Description]
           ,[LegalEntity]
           ,[ANAL_T0]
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
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,Period
     ,admn.AccountCode as AccountCode
     ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
     ,Round(GROSS_ALAE_AMT * admn.Multiplier,2) as Amount
     ,CASE WHEN GROSS_ALAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
     ,'USD' as CurrencyCode -- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
     ,Round(Cast(GROSS_ALAE_AMT as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	  end																			     as JournalType                                                                                
     ,admn.JournalSource
    ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ALAE IBNR' as TransactionReference
    ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'         as Description
    ,case when ibnr.SourceLegalEntity = 'AWTC' and ANAL_T7 = 'LONDON' 	THEN 'AWL' 
				ELSE ibnr.LegalEntity
	 END					    											       as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name 
    ,case when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
       end																			as ANAL_T0 -- State Code     
       ,ibnr.ANAL_T1                                                        as ANAL_T1   -- Business Type
       ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
       ,cast(' ' as varchar(15))										     as ANAL_T3                 -- Analysis Code T3 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T4                 -- Analysis Code T4 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T5                 -- Analysis Code T5 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T6                    -- Analysis Code T6 is not use for Premium Booking
       ,ibnr.ANAL_T7                                                       as ANAL_T7   -- Branch
       ,Case 
			When  AssumedDirectFlag = '-9999' then ' '
       		Else	 AssumedDirectFlag 
       	end																	as ANAL_T8                                                            
   ,aslob.aslobcode														as ANAL_T9            
   ,0																		    as SubjectToPooling
    ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
    ,GETDATE() as DateAdded
	,admn.SourceSystem                                                  as SourceSystem
	,cast(' ' as varchar(75))                                              as Policy_Number              
	FROM (SELECT Period, 
							PolicySource, 
							legalmap.ALAELegalEntityCode     		as LegalEntity,		
							LegalEntity										as SourceLegalEntity,
							FinProdGroup									as Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, GROSS_ALAE_AMT,  CEDED_ALAE_AMT, PolicyYear
						from   IBNR.dbo.ALAE_Monthly_SunGL_Staging 		-- Fact table
						  join  [DM_DataStandard].[SunGL].[LegalEntityMap] legalmap
						   on   legalmap.EDWLegalEntityCode = LegalEntity 
						   and legalmap.active = 1						 
					WHERE PolicySource = 'GENIUS' 
     --                   and PERIOD = @PERIOD                        
						AND ANAL_T1 <> 'I'   -- Only include US busuiness (I == International)
                        and (GROSS_ALAE_AMT <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								'USD' AS CONVERSIONCODE, 
								1.00 AS CONVERSIONRATE, 
								cus.JournalType, 
								cus.JournalTypeYE, 
								cus.JournalSource, 
								cus.SourceSystem, 
								cnt.SunGardAccountCode,
								cus.LegalEntity as LegalEntity,
								legal.EdwLegalEntityCode	as SourceLegalEntity	
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.SunGL.LegalEntityMap legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.ALAELegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = legal.ALAELegalEntityCode   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Monthly Gross IBNR ALAE')  admn --  AccountingTreatmentid = 34 
				ON ibnr.Legalentity = admn.LegalEntity	
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
			left JOIN
					DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
						ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
			Left JOIN
				 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode    
       
If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_IBNRMonthly Genius Insert2] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      


-------------- Insert Monthly IBNR ALEA Payments ----Accounting Treatment 61 US Business Type---------------------------------------

INSERT INTO [Accounting].[dbo].[SubLedger]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           ,[ConversionRate]
           ,[OtherAmount]
           ,[JournalType]
           ,[JournalSource]
           ,[TransactionReference]
           ,[Description]
           ,[LegalEntity]
           ,[ANAL_T0]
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
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,Period
     ,admn.AccountCode as AccountCode
     ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
     ,Round(GROSS_ALAE_AMT * admn.Multiplier, 2) as Amount
     ,CASE WHEN GROSS_ALAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
     ,'USD' as CurrencyCode -- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
     ,Round(Cast(GROSS_ALAE_AMT as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	 end																			as JournalType                                                                                          
     ,admn.JournalSource
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ALAE IBNR' as TransactionReference
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'         as Description
	 ,case when ibnr.SourceLegalEntity = 'AWTC' and ANAL_T7 = 'LONDON' 	THEN 'AWL' 
				ELSE ibnr.LegalEntity
		END					    											       as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name                                      -- Legal Entity is a key field when creating the extract files, it determins the files name
      ,case when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
      end																	 as ANAL_T0 -- State Code
       ,ibnr.ANAL_T1                                                   as ANAL_T1       -- Business Type
       ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
       ,cast(' ' as varchar(15))										     as ANAL_T3                 -- Analysis Code T3 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T4                 -- Analysis Code T4 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T5                 -- Analysis Code T5 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T6                    -- Analysis Code T6 is not use for Premium Booking
       ,ibnr.ANAL_T7													  as ANAL_T7	       --Branch
      ,Case 
			When  AssumedDirectFlag = '-9999' then ' '
       		Else	 AssumedDirectFlag 
       	end																		AS ANAL_T8                                                            
         ,aslob.aslobcode														as ANAL_T9      
       ,0																			as SubjectToPooling
       ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded
	   ,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number              
	FROM (SELECT Period, 
							PolicySource, 
							legalmap.ALAELegalEntityCode				as LegalEntity,		
							LegalEntity											as SourceLegalEntity,
							FinProdGroup										as Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, GROSS_ALAE_AMT,  CEDED_ALAE_AMT, PolicyYear
						from   IBNR.dbo.ALAE_Monthly_SunGL_Staging 		-- Fact table
						  join  [DM_DataStandard].[SunGL].[LegalEntityMap] legalmap
						   on   legalmap.EDWLegalEntityCode = LegalEntity 
						   and legalmap.active = 1
			WHERE PolicySource = 'GENIUS' 
						AND ANAL_T1 <> 'I'   -- Only include US busuiness (I == International)
  --                      and PERIOD = @PERIOD
                        and (GROSS_ALAE_AMT <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								'USD' AS CONVERSIONCODE, 
								1.00 AS CONVERSIONRATE, 
								cus.JournalType, 
								cus.JournalTypeYE, 
								cus.JournalSource, 
								cus.SourceSystem, 
								cnt.SunGardAccountCode,
								cus.LegalEntity as LegalEntity,
								legal.EdwLegalEntityCode	as SourceLegalEntity		
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.SunGL.LegalEntityMap legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.ALAELegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = legal.ALAELegalEntityCode   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Monthly IBNR ALAE')  admn --  AccountingTreatmentid = 61 
				ON ibnr.Legalentity = admn.LegalEntity	
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity      
			Left JOIN
					DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
						ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
			Left JOIN
				 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode    
If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_IBNRMonthly Insert3] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      
	      	      
 
------------  Insert Monthly CEDED IBNR Payments ----Teratment ID 35  US Business ---------------------------------------

INSERT INTO [Accounting].[dbo].[SubLedger]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           ,[ConversionRate]
           ,[OtherAmount]
           ,[JournalType]
           ,[JournalSource]
           ,[TransactionReference]
           ,[Description]
           ,[LegalEntity]
           ,[ANAL_T0]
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
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,Period
     ,admn.AccountCode as AccountCode
     ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
     ,Round(CededIBNRChange_Total * admn.Multiplier, 2)  as Amount
     ,CASE WHEN CededIBNRChange_Total > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
     ,'USD' as CurrencyCode -- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
     ,Round(Cast(CededIBNRChange_Total as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	  end																			as JournalType                                                                              
     ,admn.JournalSource
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as TransactionReference
     ,'CEDE IBNR'																as Description
     ,case when ibnr.SourceLegalEntity = 'AWTC' and ANAL_T7 = 'LONDON' 	THEN 'AWL' 
				ELSE ibnr.LegalEntity
	 END					    											       as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name  
    ,case when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
      end																		  as ANAL_T0 -- State Code
       ,ibnr.ANAL_T1                                                        as ANAL_T1   -- Business Type
      ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
       ,cast(' ' as varchar(15))										     as ANAL_T3                 -- Analysis Code T3 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T4                 -- Analysis Code T4 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T5                 -- Analysis Code T5 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T6                    -- Analysis Code T6 is not use for Premium Booking
       ,ibnr.ANAL_T7                                                        as ANAL_T7   -- Branch
      ,Case 
			When  AssumedDirectFlag = '-9999' then ' '
       		Else	 AssumedDirectFlag 
       	end																		AS ANAL_T8                                                            
        ,aslob.aslobcode														as ANAL_T9         
   ,0																				as SubjectToPooling
    ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
    ,GETDATE() as DateAdded
    ,admn.SourceSystem                                                  as SourceSystem
	,cast(' ' as varchar(75))                                              as Policy_Number                 
	FROM (SELECT Period, 
							PolicySource, 
							legalmap.LegalEntityCode						as LegalEntity,		
							LegalEntity											as SourceLegalEntity,
							Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, GrossIBNRChange_Total,  CededIBNRChange_Total, PolicyYear
						from  IBNR.dbo.IBNR_Monthly_SunGL_Staging 		-- Fact table
						  join  [DM_DataStandard].[SunGL].[LegalEntityMap] legalmap
						   on   legalmap.EDWLegalEntityCode = LegalEntity 
						   and legalmap.active = 1					
			WHERE PolicySource = 'GENIUS' 
     --                   and PERIOD = @PERIOD
                        AND ANAL_T1 <> 'I'   -- Only include US busuiness (I == International)
                        and (CededIBNRChange_Total <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								'USD' AS CONVERSIONCODE, 
								1.00 AS CONVERSIONRATE, 
								cus.JournalType, 
								cus.JournalTypeYE, 
								cus.JournalSource, 
								cus.SourceSystem, 
								cnt.SunGardAccountCode,
								cus.LegalEntity as LegalEntity,
								legal.EdwLegalEntityCode	as SourceLegalEntity		
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.SunGL.LegalEntityMap legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.LegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = legal.LegalEntityCode   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Monthly Ceded IBNR')  admn --  AccountingTreatmentid = 35 
				ON ibnr.Legalentity = admn.LegalEntity	
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
			Left JOIN
					DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
						ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
			Left JOIN
				 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode    
    

If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_IBNRMonthly Insert4] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      
	    
------------  Insert Monthly CEDED IBNR Payments ----Teratment ID 35  International ---------------------------------------

INSERT INTO [Accounting].[dbo].[SubLedger]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           ,[ConversionRate]
           ,[OtherAmount]
           ,[JournalType]
           ,[JournalSource]
           ,[TransactionReference]
           ,[Description]
           ,[LegalEntity]
           ,[ANAL_T0]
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
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,Period
     ,admn.AccountCode as AccountCode
     ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
     ,Round(CededIBNRChange_Total * admn.Multiplier, 2)  as Amount
     ,CASE WHEN CededIBNRChange_Total > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
     ,'USD' as CurrencyCode -- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
     ,Round(Cast(CededIBNRChange_Total as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	  end																			as JournalType                                                                              
     ,admn.JournalSource
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as TransactionReference
     ,'CEDE IBNR'																as Description
     ,case when ibnr.SourceLegalEntity = 'AWTC' and ANAL_T7 = 'LONDON' 	THEN 'AWL' 
				ELSE ibnr.LegalEntity
	 END					    											       as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name 
     ,cast(' ' as varchar(15))											  as ANAL_T0 -- State Code
     ,cast(' ' as varchar(15))                                             as ANAL_T1   -- Business Type
     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
     ,cast(' ' as varchar(15))										     as ANAL_T3                 -- Analysis Code T3 is not use for Premium Booking
     ,cast(' ' as varchar(15))											 as ANAL_T4                 -- Analysis Code T4 is not use for Premium Booking
     ,cast(' ' as varchar(15))											 as ANAL_T5                 -- Analysis Code T5 is not use for Premium Booking
     ,cast(' ' as varchar(15))											 as ANAL_T6                    -- Analysis Code T6 is not use for Premium Booking
     ,cast(' ' as varchar(15))                                           as ANAL_T7   -- Branch
     ,cast(' ' as varchar(15))    										AS ANAL_T8                                                            
     ,cast(' ' as varchar(15)) 	     									as ANAL_T9         
   ,0																			as SubjectToPooling
    ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
    ,GETDATE() as DateAdded
    ,admn.SourceSystem                                                  as SourceSystem
    ,cast(' ' as varchar(75))                                              as Policy_Number                 
	FROM (SELECT Period, 
							PolicySource, 
							legalmap.LegalEntityCode						as LegalEntity,		
							LegalEntity											as SourceLegalEntity,
							Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, GrossIBNRChange_Total,  CededIBNRChange_Total, PolicyYear
						from  IBNR.dbo.IBNR_Monthly_SunGL_Staging 		-- Fact table
						  join  [DM_DataStandard].[SunGL].[LegalEntityMap] legalmap
						   on   legalmap.EDWLegalEntityCode = LegalEntity 
						   and legalmap.active = 1						
			WHERE PolicySource = 'GENIUS' 
						AND ANAL_T1 = 'I'   -- Only include US busuiness (I == International)
      --                  and PERIOD = @PERIOD
                        and (CededIBNRChange_Total <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								'USD' AS CONVERSIONCODE, 
								1.00 AS CONVERSIONRATE, 
								cus.JournalType, 
								cus.JournalTypeYE, 
								cus.JournalSource, 
								cus.SourceSystem, 
								cnt.SunGardAccountCode,
								cus.LegalEntity as LegalEntity,
								legal.EdwLegalEntityCode	as SourceLegalEntity		
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.SunGL.LegalEntityMap legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.LegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = legal.LegalEntityCode   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Monthly Ceded IBNR')  admn --  AccountingTreatmentid = 35 
				ON ibnr.Legalentity = admn.LegalEntity	
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
		

If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_IBNRMonthly Insert4] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      	   
	      
 ---------------  Insert 'Monthly IBNR CEDED ALAE - Treatment ID 60 US Business Only ------------------------------------------

INSERT INTO [Accounting].[dbo].[SubLedger]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           ,[ConversionRate]
           ,[OtherAmount]
           ,[JournalType]
           ,[JournalSource]
           ,[TransactionReference]
           ,[Description]
           ,[LegalEntity]
           ,[ANAL_T0]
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
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,Period
     ,admn.AccountCode as AccountCode
     ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
     ,Round(CEDED_ALAE_AMT * admn.Multiplier, 2) as Amount
     ,CASE WHEN CEDED_ALAE_AMT  > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
     ,'USD' as CurrencyCode -- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
     ,Round(Cast(CEDED_ALAE_AMT as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	 end																			as JournalType                                                                        
     ,admn.JournalSource
     ,'CEDE ALAE'       												        as TransactionReference
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as Description
     ,case when ibnr.SourceLegalEntity = 'AWTC' and ANAL_T7 = 'LONDON' THEN 'AWL' 
				ELSE ibnr.LegalEntity
	 END					    											       as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name  
    ,case when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
      end																			as ANAL_T0 -- State Code
       ,ibnr.ANAL_T1                                                        as ANAL_T1   -- Business Type
       ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
       ,cast(' ' as varchar(15))										     as ANAL_T3                 -- Analysis Code T3 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T4                 -- Analysis Code T4 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T5                 -- Analysis Code T5 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T6                    -- Analysis Code T6 is not use for Premium Booking
       ,ibnr.ANAL_T7                                                        as ANAL_T7   -- Branch
    ,Case 
			When  AssumedDirectFlag = '-9999' then ' '
       		Else	 AssumedDirectFlag 
       	end																		AS ANAL_T8                                                            
       ,aslob.aslobcode														as ANAL_T9    
   ,0																				as SubjectToPooling
       ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded
        ,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number              
FROM (SELECT Period, 
							PolicySource, 
							legalmap.ALAELegalEntityCode				as LegalEntity,		
							LegalEntity											as SourceLegalEntity,
							FinProdGroup										as Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, GROSS_ALAE_AMT,  CEDED_ALAE_AMT, PolicyYear
						from   IBNR.dbo.ALAE_Monthly_SunGL_Staging 		-- Fact table
						  join  [DM_DataStandard].[SunGL].[LegalEntityMap] legalmap
						   on   legalmap.EDWLegalEntityCode = LegalEntity 
						   and legalmap.active = 1					
		WHERE PolicySource = 'GENIUS' 
--                        and PERIOD = @PERIOD
                   AND ANAL_T1 <> 'I'   -- Only include US busuiness (I == International)
                        and (CEDED_ALAE_AMT <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								'USD' AS CONVERSIONCODE, 
								1.00 AS CONVERSIONRATE, 
								cus.JournalType, 
								cus.JournalTypeYE, 
								cus.JournalSource, 
								cus.SourceSystem, 
								cnt.SunGardAccountCode,
								cus.LegalEntity as LegalEntity,
								legal.EdwLegalEntityCode	as SourceLegalEntity		
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.SunGL.LegalEntityMap legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.ALAELegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = legal.ALAELegalEntityCode   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Monthly IBNR CEDED ALAE')  admn --  AccountingTreatmentid = 60 
				ON ibnr.Legalentity = admn.LegalEntity	
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
			Left JOIN
					DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
						ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
			Left JOIN
				 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode           
        

If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_IBNRMonthly Genius Insert5] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      

----
 ------------------  Insert Monthly Ceded ALAE'   Treatment ID 62 US Business Only -------------------------------------------

INSERT INTO [Accounting].[dbo].[SubLedger]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           ,[ConversionRate]
           ,[OtherAmount]
           ,[JournalType]
           ,[JournalSource]
           ,[TransactionReference]
           ,[Description]
           ,[LegalEntity]
           ,[ANAL_T0]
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
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,ibnr.Period
     ,admn.AccountCode as AccountCode
     ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
     ,Round(CEDED_ALAE_AMT * admn.Multiplier, 2) as Amount
     ,CASE WHEN CEDED_ALAE_AMT  > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
     ,'USD' as CurrencyCode -- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
     ,Round(Cast(CEDED_ALAE_AMT as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	 end																			as JournalType                                                                       
     ,admn.JournalSource
     ,'CEDE ALAE'   													        as TransactionReference
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as Description
     ,case when ibnr.SourceLegalEntity = 'AWTC' and ANAL_T7 = 'LONDON' 	THEN 'AWL' 
				ELSE ibnr.LegalEntity
	 END					    											       as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name                                        -- Legal Entity is a key field when creating the extract files, it determins the files name
	,case when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
      end																			as ANAL_T0 -- State Code
       ,ibnr.ANAL_T1                                                       as ANAL_T1   -- Business Type
      ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
       ,cast(' ' as varchar(15))										     as ANAL_T3                 -- Analysis Code T3 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T4                 -- Analysis Code T4 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T5                 -- Analysis Code T5 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T6                    -- Analysis Code T6 is not use for Premium Booking
       ,ibnr.ANAL_T7                                                        as ANAL_T7   -- Branch
     ,Case 
			When  AssumedDirectFlag = '-9999' then ' '
       		Else	 AssumedDirectFlag 
       	end																		AS ANAL_T8                                                            
       ,aslob.aslobcode														as ANAL_T9     
   ,0																				as SubjectToPooling
       ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded
       ,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number              
FROM (SELECT Period, 
							PolicySource, 
							legalmap.ALAELegalEntityCode				as LegalEntity,		
							LegalEntity											as SourceLegalEntity,
							FinProdGroup										as Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, GROSS_ALAE_AMT,  CEDED_ALAE_AMT, PolicyYear
						from   IBNR.dbo.ALAE_Monthly_SunGL_Staging 		-- Fact table
						  join  [DM_DataStandard].[SunGL].[LegalEntityMap] legalmap
						   on   legalmap.EDWLegalEntityCode = LegalEntity 
						   and legalmap.active = 1
			WHERE PolicySource = 'GENIUS' 
						AND ANAL_T1 <> 'I'   -- Only include US busuiness (I == International)
      --                  and PERIOD = @PERIOD
                        and (CEDED_ALAE_AMT <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								'USD' AS CONVERSIONCODE, 
								1.00 AS CONVERSIONRATE, 
								cus.JournalType, 
								cus.JournalTypeYE, 
								cus.JournalSource, 
								cus.SourceSystem, 
								cnt.SunGardAccountCode,
								cus.LegalEntity as LegalEntity,
								legal.EdwLegalEntityCode	as SourceLegalEntity		
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.SunGL.LegalEntityMap legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.ALAELegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = legal.ALAELegalEntityCode   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Monthly Ceded ALAE')  admn --  AccountingTreatmentid = 62 
				ON ibnr.Legalentity = admn.LegalEntity		
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity      
			Left JOIN
					DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
						ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
			Left JOIN
				 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode           
        



If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_IBNRMonthly Genius Insert6] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	     

--------------------  Insert Monthly ULAE IBNR -- Treatment ID 36  US Business -----------------------------------------

INSERT INTO [Accounting].[dbo].[SubLedger]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           ,[ConversionRate]
           ,[OtherAmount]
           ,[JournalType]
           ,[JournalSource]
           ,[TransactionReference]
           ,[Description]
           ,[LegalEntity]
           ,[ANAL_T0]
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
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,Period
     ,admn.AccountCode as AccountCode
     ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
     ,Round(ULAE_AMT * admn.Multiplier, 2)					as Amount
     ,CASE WHEN ULAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
     ,'USD' as CurrencyCode -- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
     ,Round(ULAE_AMT * admn.Multiplier, 2)					 as OtherAmount -- Same as above, no need to calculate currency exchange
     ,admn.JournalType                                                                               
     ,admn.JournalSource
    ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ULAE'   as TransactionReference
    ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ULAE'    as Description
    ,case when ibnr.SourceLegalEntity = 'AWTC' and ANAL_T7 = 'LONDON' 	THEN 'AWL' 
				ELSE ibnr.LegalEntity
	 END					    											       as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name   
     ,case when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
      end																		 as ANAL_T0 -- State Code
       ,ibnr.ANAL_T1                                                       as ANAL_T1       -- Business Type
       ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
       ,cast(' ' as varchar(15))										     as ANAL_T3                 -- Analysis Code T3 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T4                 -- Analysis Code T4 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T5                 -- Analysis Code T5 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T6                    -- Analysis Code T6 is not use for Premium Booking
       ,ibnr.ANAL_T7													     as ANAL_T7	       --Branch
      ,Case 
			When  AssumedDirectFlag = '-9999' then ' '
       		Else	 AssumedDirectFlag 
       	end																		AS ANAL_T8                                                            
        ,aslob.aslobcode														as ANAL_T9   
       ,0																			as SubjectToPooling
		,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded	
         ,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number               
FROM (SELECT Period, 
							PolicySource, 
							legalmap.LegalEntityCode						as LegalEntity,		
							LegalEntity											as SourceLegalEntity,
							FinProdGroup										as Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, ULAE_AMT, PolicyYear
						from   IBNR.dbo.ULAE_Monthly_SunGL_Staging	-- Fact table
						  join  [DM_DataStandard].[SunGL].[LegalEntityMap] legalmap
						   on   legalmap.EDWLegalEntityCode = LegalEntity 
						   and legalmap.active = 1					
	WHERE PolicySource = 'GENIUS' 
   --                     and PERIOD = @PERIOD
                        AND ANAL_T1 <> 'I'   -- Only include US busuiness (I == International)
                        and (ULAE_AMT <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								'USD' AS CONVERSIONCODE, 
								1.00 AS CONVERSIONRATE, 
								cus.JournalType, 
								cus.JournalTypeYE, 
								cus.JournalSource,
								cus.SourceSystem,  
								cnt.SunGardAccountCode,
								cus.LegalEntity as LegalEntity,
								legal.EdwLegalEntityCode	as SourceLegalEntity		
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.SunGL.LegalEntityMap legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.LegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = legal.LegalEntityCode   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Monthly ULAE IBNR')  admn --  AccountingTreatmentid = 36
				ON ibnr.Legalentity = admn.LegalEntity		 
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity     
			Left JOIN
					DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
						ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
			Left JOIN
				 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode               
If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_IBNR Monthly Genius Insert7] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      
	      	      
 --------------------  Insert Monthly ULAE IBNR -- Treatment ID 36  Intl Business -----------------------------------------

INSERT INTO [Accounting].[dbo].[SubLedger]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           ,[ConversionRate]
           ,[OtherAmount]
           ,[JournalType]
           ,[JournalSource]
           ,[TransactionReference]
           ,[Description]
           ,[LegalEntity]
           ,[ANAL_T0]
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
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,Period
     ,admn.AccountCode as AccountCode
     ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
     ,Round(ULAE_AMT * admn.Multiplier, 2)					as Amount
     ,CASE WHEN ULAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
     ,'USD' as CurrencyCode -- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
     ,Round(ULAE_AMT * admn.Multiplier, 2)					 as OtherAmount -- Same as above, no need to calculate currency exchange
     ,admn.JournalType                                                                               
     ,admn.JournalSource
    ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ULAE'   as TransactionReference
    ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ULAE'    as Description
    ,case when ibnr.SourceLegalEntity = 'AWTC' and ANAL_T7 = 'LONDON' 	THEN 'AWL' 
				ELSE ibnr.LegalEntity
	 END					    											       as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name  
       ,cast(' ' as varchar(15))											 as ANAL_T0 -- State Code
       ,cast(' ' as varchar(15))                                          as ANAL_T1       -- Business Type
       ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
       ,cast(' ' as varchar(15))										     as ANAL_T3                 -- Analysis Code T3 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T4                 -- Analysis Code T4 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T5                 -- Analysis Code T5 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T6                    -- Analysis Code T6 is not use for Premium Booking
       ,cast(' ' as varchar(15))  									     as ANAL_T7	       --Branch
       ,cast(' ' as varchar(15))											AS ANAL_T8                                                            
       ,cast(' ' as varchar(15))		     								as ANAL_T9   
       ,0																		as SubjectToPooling
		,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded	
       ,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number              
FROM (SELECT Period, 
							PolicySource,
							legalmap.LegalEntityCode						as LegalEntity,		 
							LegalEntity											as SourceLegalEntity,
							FinProdGroup										as Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, ULAE_AMT, PolicyYear
						from   IBNR.dbo.ULAE_Monthly_SunGL_Staging	-- Fact table
						  join  [DM_DataStandard].[SunGL].[LegalEntityMap] legalmap
						   on   legalmap.EDWLegalEntityCode = LegalEntity 
						   and legalmap.active = 1						
	WHERE PolicySource = 'GENIUS' 
    --                    and PERIOD = @PERIOD
                        AND ANAL_T1 = 'I'   -- Only include Intl busuiness (I == International)
                        and (ULAE_AMT <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								'USD' AS CONVERSIONCODE, 
								1.00 AS CONVERSIONRATE, 
								cus.JournalType, 
								cus.JournalTypeYE, 
								cus.JournalSource, 
								cus.SourceSystem, 
								cnt.SunGardAccountCode,
								cus.LegalEntity as LegalEntity,
								legal.EdwLegalEntityCode	as SourceLegalEntity		
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.SunGL.LegalEntityMap legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.LegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = legal.LegalEntityCode   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Monthly ULAE IBNR')  admn --  AccountingTreatmentid = 36
				ON ibnr.Legalentity = admn.LegalEntity		 
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity     
		        
If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_IBNR Monthly Genius Insert7] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      
	      	      
--------------------------------------------------------------------------------------------	  	  
	        
 End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch 

































