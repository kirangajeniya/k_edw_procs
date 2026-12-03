-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_IBNR_Monthly_Full






CREATE  Procedure [dbo].[usp_Insert_Subledger_IBNR_Monthly_Full]
		 
	 

				
as				

Begin Try 
/**********************************************************************************
**     Name:    [dbo].[usp_Insert_Subledger_IBNR_Monthlyl_Full]  for a given periods
**     Desc:    Inserts to the dbo Sub Ledger table 
**                 By Accounting Period = the month to be loaded
** 
**     Tables: dbo.SubLedger, admin.AccountingTreatment, admin.AccountingTreatmentCustomizations
**                admin.AccountingTreatmentControl
**  
**      IBNR Gross Monthly Payments					Treatment ID 33   
**      Monthly Gross ALAE IBNR Payments			Treatment ID 34  
**		  Monthly IBNR ALEA Payments					Treatment ID 61
**      Monthly CEDED IBNR Payments					Treatment ID 35 
**      Monthly IBNR CEDED ALAE						Treatment ID 60 
**      Monthly Ceded ALAE								Treatment ID 62 
**      Monthly ULAE IBNR									Treatment ID 36 
** 
** 33,34,35,36,60,61,62
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**     10/01/2010   CJ                        Monthly ULAE has both the Monthly and Quarterly balances included
**     12/01/2010   CJ                        Profit Sharing will be split off into it's own procedure due to run schedule
**     12/01/2010   CJ						  Subject to Pooling Flag will include DCI DCS and DPR from DCI	
**     01/12/2011   CJ                        Updated for Source System 
**     02/08/2011   JB                        Updated Subject To Pooling Flag for DSI
**
**********************************************************************************/
Declare @ErrorMessage varchar(2000)
		  ,@ErrorSeverity 	int 
		  ,@ErrorState	    int
		  ,@Accounting_Period datetime
		  
Set @ErrorMessage =  '  '  
Set @ErrorSeverity = 0
Set @ErrorState = 0	 

----------------------------------------  Insert IBNR Gross Monthly Payments --Treatment ID 33 -----------------------------------------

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
           ,[CATA_LOB]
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
     ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)			as OtherAmount -- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	 end																			as JournalType                                                                              
     ,admn.JournalSource													as JournalSource
    , Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') then admn.SunGardAccountCode  --Cata Companies
              Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   
      End																	        as TransactionReference
    ,Case when  ibnr.PolicySource = 'DRAGON' then ibnr.Description
			Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
     End																		    as Description
     ,ibnr.LegalEntity													 as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name
     ,case when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
      end																			as ANAL_T0 -- State Code
     ,ibnr.ANAL_T1																as ANAL_T1  -- Business Type 
     ,Case when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then ibnr.Description
			  when ibnr.ANAL_T2 = 'P1' then 'GEN' 
			  else ibnr.ANAL_T2	
       end																		    as ANAL_T2  -- Line of Business / Finprod for Cata 
     ,cast(' ' as varchar(15))                                               as ANAL_T3   -- Analysis Code T3 is not use for Premium Booking
     ,cast(' ' as varchar(15))												as ANAL_T4                                                                                         -- Analysis Code T4 is not use for Premium Booking
     ,cast(' ' as varchar(15))												as ANAL_T5                                                                                         -- Analysis Code T5 is not use for Premium Booking
     ,cast(' ' as varchar(15))												as ANAL_T6                                                                                         -- Analysis Code T6 is not use for Premium Booking
     ,ibnr.ANAL_T7																as ANAL_T7 --Branch 
     ,Case 
			When  ibnr.AssumedDirectFlag = '-9999' then ' '
       		Else	 ibnr.AssumedDirectFlag 
       	end																		as ANAL_T8                                                            
       ,aslob.aslobcode														as ANAL_T9          
       ,CASE WHEN ibnr.LegalEntity = 'DSI'  and ibnr.PolicyYear < 2010
				THEN 1 
				ELSE  0
			END																	as SubjectToPooling
       ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded
       ,ibnr.ANAL_T2                                                           as CATA_LOB
	   ,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number              
		FROM (SELECT Period, 
							PolicySource, 
							legal.LegalEntityCode as LegalEntity, 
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
						Join DM_DataStandard.SunGL.LegalEntityMap legal                                        -- Map Legal Entity Codes between EDW & SunGL
									ON legal.EDWLegalEntityCode = LegalEntity  		
						WHERE PolicySource = 'DRAGON' 
              --          and PERIOD = @PERIOD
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
								AND cus.SourceSystem = 'DRAGON'	
								AND at.Treatment = 'Monthly Gross IBNR')  admn --  AccountingTreatmentid = 33 
				ON ibnr.Legalentity = admn.LegalEntity		
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   
			JOIN
					DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
						ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
			JOIN
				 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode    

If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_IBNRMonthly Insert1] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	        
	       
----------------------------------------  Insert Monthly Gross ALAE IBNR Payments ---Treatment ID 34 ----------------------------------------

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
           ,[CATA_LOB]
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
	  end																			as JournalType                                                                                
     ,admn.JournalSource
    , Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') then admn.SunGardAccountCode  --Cata Companies
              Else  'ALAE IBNR'   
      End																	        as TransactionReference
    ,Case when  PolicySource = 'DRAGON' then ibnr.Description
			Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
     End																		    as Description
      ,ibnr.LegalEntity as LegalEntity                                             -- Legal Entity is a key field when creating the extract files, it determins the files name
	  ,case when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
       end																			as ANAL_T0 -- State Code     
       ,ibnr.ANAL_T1                                                        as ANAL_T1   -- Business Type
      ,Case when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then ibnr.Description
			  when ibnr.ANAL_T2 = 'P1' then 'GEN' 
			  else ibnr.ANAL_T2	
       end																		 as ANAL_T2  -- Line of Business / Finprod for Cata 
       ,cast(' ' as varchar(15))										     as ANAL_T3                 -- Analysis Code T3 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T4                 -- Analysis Code T4 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T5                 -- Analysis Code T5 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T6                    -- Analysis Code T6 is not use for Premium Booking
       ,ibnr.ANAL_T7                                                       as ANAL_T7   -- Branch
       ,Case 
			When  AssumedDirectFlag = '-9999' then ' '
       		Else	 AssumedDirectFlag 
       	end																		as ANAL_T8                                                            
		,aslob.aslobcode															as ANAL_T9            
         ,CASE WHEN ibnr.LegalEntity = 'DSI'  and ibnr.PolicyYear < 2010
				THEN 1 
				ELSE  0
			END																	as SubjectToPooling
       ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded
       ,ibnr.ANAL_T2                                                           as CATA_LOB
	  ,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number              
	FROM (SELECT Period, 
							PolicySource, 
							legal.ALAELegalEntityCode as LegalEntity, 
							LegalEntity  as SourceLegalEntity,
							FinProdGroup as Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, GROSS_ALAE_AMT,  CEDED_ALAE_AMT, PolicyYear
						from   IBNR.dbo.ALAE_Monthly_SunGL_Staging 		-- Fact table
						Join DM_DataStandard.SunGL.LegalEntityMap legal                                        -- Map Legal Entity Codes between EDW & SunGL
									ON legal.EDWLegalEntityCode = LegalEntity  			
					WHERE PolicySource = 'DRAGON' 
      --                  and PERIOD = @PERIOD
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
								AND cus.SourceSystem = 'DRAGON'	
								AND at.Treatment = 'Monthly Gross IBNR ALAE')  admn --  AccountingTreatmentid = 34 
				ON ibnr.Legalentity = admn.LegalEntity	
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
			JOIN
					DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
						ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
			JOIN
				 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode    
       
If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_IBNRMonthly Insert2] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      
	      
----------------------------------------  Insert Monthly IBNR ALEA Payments ----Accounting Treatment 61 ---------------------------------------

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
           ,[CATA_LOB] 
           ,[SourceSystem]
           ,[Policy_Number]  ) 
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
     ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') then admn.SunGardAccountCode  --Cata Companies
              Else  'ALAE IBNR'   
      End																	        as TransactionReference
     ,Case when  PolicySource = 'DRAGON' then ibnr.Description 
			Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
     End																		    as Description
	  ,ibnr.LegalEntity									as LegalEntity                                             -- Legal Entity is a key field when creating the extract files, it determins the files name
      ,case when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
      end																			as ANAL_T0 -- State Code
       ,ibnr.ANAL_T1															as ANAL_T1       -- Business Type
       ,Case when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then ibnr.Description
			  when ibnr.ANAL_T2 = 'P1' then 'GEN' 
			  else ibnr.ANAL_T2	
       end																		    as ANAL_T2  -- Line of Business / Finprod for Cata 
       ,cast(' ' as varchar(15))												as ANAL_T3                 -- Analysis Code T3 is not use for Premium Booking
       ,cast(' ' as varchar(15))												as ANAL_T4                 -- Analysis Code T4 is not use for Premium Booking
       ,cast(' ' as varchar(15))												as ANAL_T5                 -- Analysis Code T5 is not use for Premium Booking
       ,cast(' ' as varchar(15))												as ANAL_T6                    -- Analysis Code T6 is not use for Premium Booking
       ,ibnr.ANAL_T7															as ANAL_T7	       --Branch
      ,Case 
			When  AssumedDirectFlag = '-9999' then ' '
       		Else	 AssumedDirectFlag 
       	end																		AS ANAL_T8                                                            
         ,aslob.aslobcode														as ANAL_T9      
         ,CASE WHEN ibnr.LegalEntity = 'DSI'  and ibnr.PolicyYear < 2010
				THEN 1 
				ELSE  0
			END																	as SubjectToPooling
       ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded
       ,ibnr.ANAL_T2                                                           as CATA_LOB
	  ,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number              
	FROM (SELECT Period, 
							PolicySource, 
							legal.ALAELegalEntityCode as LegalEntity, 
							LegalEntity  as SourceLegalEntity,
							FinProdGroup as Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, GROSS_ALAE_AMT,  CEDED_ALAE_AMT, PolicyYear
						from   IBNR.dbo.ALAE_Monthly_SunGL_Staging 		-- Fact table
						Join DM_DataStandard.SunGL.LegalEntityMap legal                                        -- Map Legal Entity Codes between EDW & SunGL
									ON legal.EDWLegalEntityCode = LegalEntity  		
			WHERE PolicySource = 'DRAGON' 
    --                    and PERIOD = @PERIOD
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
								AND cus.SourceSystem = 'DRAGON'	
								AND at.Treatment = 'Monthly IBNR ALAE')  admn --  AccountingTreatmentid = 61 
				ON ibnr.Legalentity = admn.LegalEntity	
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity      
			JOIN
					DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
						ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
			JOIN
				 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode    
If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_IBNRMonthly Insert3] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      
	      	      
 
----------------------------------------  Insert Monthly CEDED IBNR Payments ----Teratment ID 35 ---------------------------------------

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
           ,[CATA_LOB]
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
      ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') then admn.SunGardAccountCode  --Cata Companies
              Else  'CEDE IBNR'   
      End																	        as TransactionReference
     ,Case when  PolicySource = 'DRAGON' then ibnr.Description
			Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
     End																		    as Description
      ,ibnr.LegalEntity as LegalEntity                                             -- Legal Entity is a key field when creating the extract files, it determins the files name
    ,case when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
      end																			as ANAL_T0 -- State Code
       ,ibnr.ANAL_T1															as ANAL_T1   -- Business Type
       ,Case when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then ibnr.Description
			  when ibnr.ANAL_T2 = 'P1' then 'GEN' 
			  else ibnr.ANAL_T2	
       end																		    as ANAL_T2  -- Line of Business / Finprod for Cata 
       ,cast(' ' as varchar(15))												as ANAL_T3                 -- Analysis Code T3 is not use for Premium Booking
       ,cast(' ' as varchar(15))												as ANAL_T4                 -- Analysis Code T4 is not use for Premium Booking
       ,cast(' ' as varchar(15))												as ANAL_T5                 -- Analysis Code T5 is not use for Premium Booking
       ,cast(' ' as varchar(15))												as ANAL_T6                    -- Analysis Code T6 is not use for Premium Booking
       ,ibnr.ANAL_T7															as ANAL_T7   -- Branch
      ,Case 
			When  AssumedDirectFlag = '-9999' then ' '
       		Else	 AssumedDirectFlag 
       	end																		AS ANAL_T8                                                            
        ,aslob.aslobcode														as ANAL_T9         
         ,CASE WHEN ibnr.LegalEntity = 'DSI'  and ibnr.PolicyYear < 2010
				THEN 1 
				ELSE  0
			END																	as SubjectToPooling
       ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded
       ,ibnr.ANAL_T2                                                           as CATA_LOB
	  ,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number              
	FROM (SELECT Period, 
							PolicySource, 
							legal.LegalEntityCode as LegalEntity, 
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
						Join DM_DataStandard.SunGL.LegalEntityMap legal                                        -- Map Legal Entity Codes between EDW & SunGL
									ON legal.EDWLegalEntityCode = LegalEntity  		
			WHERE PolicySource = 'DRAGON' 
    --                    and PERIOD = @PERIOD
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
								AND cus.SourceSystem = 'DRAGON'	
								AND at.Treatment = 'Monthly Ceded IBNR')  admn --  AccountingTreatmentid = 35 
				ON ibnr.Legalentity = admn.LegalEntity	
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
			JOIN
					DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
						ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
			JOIN
				 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode    
    

If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_IBNRMonthly Insert4] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      
	      
 ----------------------------------------  Insert 'Monthly IBNR CEDED ALAE - Treatment ID 60 ------------------------------------------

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
           ,[CATA_LOB] 
           ,[SourceSystem]
           ,[Policy_Number]  ) 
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
     ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') then admn.SunGardAccountCode  --Cata Companies
              Else  'CEDE ALAE'   
      End																	        as TransactionReference
     ,Case when  PolicySource = 'DRAGON' then ibnr.Description
			Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
     End																		    as Description
      ,ibnr.LegalEntity as LegalEntity                                             -- Legal Entity is a key field when creating the extract files, it determins the files name
    ,case when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
      end																		as ANAL_T0 -- State Code
       ,ibnr.ANAL_T1                                                       as ANAL_T1   -- Business Type
       ,Case when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then ibnr.Description
			  when ibnr.ANAL_T2 = 'P1' then 'GEN' 
			  else ibnr.ANAL_T2	
       end																		    as ANAL_T2  -- Line of Business / Finprod for Cata 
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
         ,CASE WHEN ibnr.LegalEntity = 'DSI'  and ibnr.PolicyYear < 2010
				THEN 1 
				ELSE  0
			END																	as SubjectToPooling
       ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded
       ,ibnr.ANAL_T2                                                           as CATA_LOB
       ,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number              
FROM (SELECT Period, 
							PolicySource, 
							legal.ALAELegalEntityCode as LegalEntity, 
							LegalEntity  as SourceLegalEntity,
							FinProdGroup as Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, GROSS_ALAE_AMT,  CEDED_ALAE_AMT, PolicyYear
						from   IBNR.dbo.ALAE_Monthly_SunGL_Staging 		-- Fact table
						Join DM_DataStandard.SunGL.LegalEntityMap legal                                        -- Map Legal Entity Codes between EDW & SunGL
									ON legal.EDWLegalEntityCode = LegalEntity  		
		WHERE PolicySource = 'DRAGON' 
--                       and PERIOD = @PERIOD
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
								AND cus.SourceSystem = 'DRAGON'	
								AND at.Treatment = 'Monthly IBNR CEDED ALAE')  admn --  AccountingTreatmentid = 60 
				ON ibnr.Legalentity = admn.LegalEntity	
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
			JOIN
					DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
						ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
			JOIN
				 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode           
        

If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_IBNRMonthly Insert5] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      

----
 ----------------------------------------  Insert Monthly Ceded ALAE'   Treatment ID 62 -------------------------------------------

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
           ,[CATA_LOB] 
           ,[SourceSystem]
           ,[Policy_Number]  ) 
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
     ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') then admn.SunGardAccountCode  --Cata Companies
              Else  'CEDE ALAE'   
      End																	        as TransactionReference
     ,Case when  PolicySource = 'DRAGON' then ibnr.Description
			Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
     End																	    as Description
     ,admn.LegalEntity										as LegalEntity                                        -- Legal Entity is a key field when creating the extract files, it determins the files name
	,case when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
      end																			as ANAL_T0 -- State Code
       ,ibnr.ANAL_T1															as ANAL_T1   -- Business Type
       ,Case when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then ibnr.Description
			  when ibnr.ANAL_T2 = 'P1' then 'GEN' 
			  else ibnr.ANAL_T2	
       end																		    as ANAL_T2  -- Line of Business / Finprod for Cata 
       ,cast(' ' as varchar(15))												as ANAL_T3                 -- Analysis Code T3 is not use for Premium Booking
       ,cast(' ' as varchar(15))												as ANAL_T4                 -- Analysis Code T4 is not use for Premium Booking
       ,cast(' ' as varchar(15))												as ANAL_T5                 -- Analysis Code T5 is not use for Premium Booking
       ,cast(' ' as varchar(15))												as ANAL_T6                    -- Analysis Code T6 is not use for Premium Booking
       ,ibnr.ANAL_T7															as ANAL_T7   -- Branch
     ,Case 
			When  AssumedDirectFlag = '-9999' then ' '
       		Else	 AssumedDirectFlag 
       	end																		AS ANAL_T8                                                            
       ,aslob.aslobcode														as ANAL_T9     
          ,CASE WHEN ibnr.LegalEntity = 'DSI'  and ibnr.PolicyYear < 2010
				THEN 1 
				ELSE  0
			END																	as SubjectToPooling
       ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded
       ,ibnr.ANAL_T2                                                           as CATA_LOB
       ,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number              
FROM (SELECT Period, 
							PolicySource, 
							legal.ALAELegalEntityCode as LegalEntity, 
							LegalEntity  as SourceLegalEntity,
							FinProdGroup as Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, GROSS_ALAE_AMT,  CEDED_ALAE_AMT, PolicyYear
						from   IBNR.dbo.ALAE_Monthly_SunGL_Staging 		-- Fact table
						Join DM_DataStandard.SunGL.LegalEntityMap legal                                        -- Map Legal Entity Codes between EDW & SunGL
									ON legal.EDWLegalEntityCode = LegalEntity  		
			WHERE PolicySource = 'DRAGON' 
    --                    and PERIOD = @PERIOD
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
								AND cus.SourceSystem = 'DRAGON'	
								AND at.Treatment = 'Monthly Ceded ALAE')  admn --  AccountingTreatmentid = 62 
				ON ibnr.Legalentity = admn.LegalEntity		
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity      
			JOIN
					DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
						ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
			JOIN
				 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode           
        



If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_IBNRMonthly Insert6] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	     

----------------------------------------  Insert Monthly ULAE IBNR -- Treatment ID 36 -----------------------------------------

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
           ,[CATA_LOB] 
           ,[SourceSystem]
           ,[Policy_Number]  ) 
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
    ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') then admn.SunGardAccountCode  --Cata Companies
            Else    RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ULAE'   
      End																	        as TransactionReference
     ,Case when  PolicySource = 'DRAGON' then ibnr.Description
    	Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
     End																		    as Description
      ,ibnr.LegalEntity as LegalEntity                                              -- Legal Entity is a key field when creating the extract files, it determins the files name
      ,case when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
      end																		 as ANAL_T0 -- State Code
       ,ibnr.ANAL_T1                                                       as ANAL_T1       -- Business Type
       ,Case when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then ibnr.Description
			  when ibnr.ANAL_T2 = 'P1' then 'GEN' 
			  else ibnr.ANAL_T2	
       end																		    as ANAL_T2  -- Line of Business / Finprod for Cata 
       ,cast(' ' as varchar(15))										     as ANAL_T3                 -- Analysis Code T3 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T4                 -- Analysis Code T4 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T5                 -- Analysis Code T5 is not use for Premium Booking
       ,cast(' ' as varchar(15))											 as ANAL_T6                    -- Analysis Code T6 is not use for Premium Booking
       ,ibnr.ANAL_T7													     as ANAL_T7	       --Branch
      ,Case 
			When  AssumedDirectFlag = '-9999' then ' '
       		Else	 AssumedDirectFlag 
       	end																	  as ANAL_T8                                                            
        ,aslob.aslobcode													  as ANAL_T9   
            ,CASE WHEN ibnr.LegalEntity = 'DSI'  and ibnr.PolicyYear < 2010
				THEN 1 
				ELSE  0
			END																	as SubjectToPooling
		,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded	
       ,ibnr.ANAL_T2                                                           as CATA_LOB
       ,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number              
FROM (SELECT Period, 
							PolicySource, 
							legal.LegalEntityCode as LegalEntity, 
							LegalEntity  as SourceLegalEntity,
							FinProdGroup as Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, ULAE_AMT, PolicyYear
						from   IBNR.dbo.ULAE_Monthly_SunGL_Staging	-- Fact table
						Join DM_DataStandard.SunGL.LegalEntityMap legal                                        -- Map Legal Entity Codes between EDW & SunGL
									ON legal.EDWLegalEntityCode = LegalEntity  		
	WHERE PolicySource = 'DRAGON' 
      --                  and PERIOD = @PERIOD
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
								AND cus.SourceSystem = 'DRAGON'	
								AND at.Treatment = 'Monthly ULAE IBNR')  admn --  AccountingTreatmentid = 36
				ON ibnr.Legalentity = admn.LegalEntity		 
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity     
			JOIN
					DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
						ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
			JOIN
				 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode               
If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_IBNR Monthly Insert7] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      
	      	      
 
	  	  
	        
 End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch 




























