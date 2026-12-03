-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_IBNR_Quarterly_Genius_Full








CREATE Procedure [dbo].[usp_Insert_Subledger_IBNR_Quaterly_Genius_Full]
		 
	 

				
as				

Begin Try 
/**********************************************************************************
**     Name:    [dbo].[usp_Insert_Subledger_IBNR_Quaterly_Genius]  for a specific period
**     Desc:    Inserts to the dbo Sub Ledger table 
**                 By Accounting Period = the Quater to be loaded
**                 Schedule Quaterly Day 5
** 
**     Tables: Accounting.dbo.SubLedger
**                Accounting.admin.AccountingTreatment 
**                Accounting.admin.AccountingTreatmentCustomizations
**                Accounting.admin.AccountingTreatmentControl
**                IBNR.dbo.IBNR_Quarterly_SunGL_Staging 
**                IBNR.dbo.ALAE_Quarterly_SunGL_Staging 
**      --- not used          IBNR.dbo.ULAE_Quarterly_SunGL_Staging	
**                SRC_DRW_DB.dbo.DW_PROFIT_SHARING_CALCS
**                IBNR.dbo.V_EDW_SUNGL_CEDED_ADJUSTMENTS 	
**					IBNR.dbo.stg_ADJ_Cat_Cover 
**
**      Treatments:
**                 'Quarterly Gross IBNR'				AccountingTreatmentid = 37 US and International
**                 'Quarterly Gross IBNR ALAE'		AccountingTreatmentid = 64  US Business
**                 'Quarterly ALAE IBNR'				AccountingTreatmentid = 38  US Business
**                 'Quarterly Ceded IBNR'              AccountingTreatmentid = 39  US and International 
**                 'Quarterly Ceded IBNR ALAE'      AccountingTreatmentid = 63  US Business
**                 'Quarterly Ceded ALAE'				AccountingTreatmentid = 65  US Business
**                 'Quarterly ULAE IBNR'               AccountingTreatmentid = 40  - Commented Out 
**                 'Quarterly Profit Sharing'           AccountingTreatmentid = 76  - Removed into it's own procedure
**                 'Quarterly Swing Rated Treaty'  AccountingTreatmentid = 78   
**					 'Quarterly Cat Cover'               AccountingTreatmentid = 98 
**
** 37, 38, 39, 40, 63, 64, 65, 76, 78, 98
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**     10/01/2010   CJ                        Monthly ULAE has both the Monthly and Quarterly balances included
**     12-14-2010  CJ                        T7 Branch Code is for US Business only should be not be included for
**                                                  Legal Entities AWD, AWR, ARS, AHK, ARL, ASP, AWA, AWL  
**     01-13-2011  CJ                        Updated for SourceSystem  
**
**********************************************************************************/
Declare @ErrorMessage varchar(2000)
		  ,@ErrorSeverity 	int 
		  ,@ErrorState	    int
		  ,@Accounting_Period datetime
		  
Set @ErrorMessage =  '  '  
Set @ErrorSeverity = 0
Set @ErrorState = 0	 

-----------------------  Insert IBNR Gross Quarterly --Treatment ID 37 US Business -----------------------------------------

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
     ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)		as Amount
     ,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit ELSE admn.ContraCreditDebit END as CreditDebit                      
     ,'USD'																		as CurrencyCode -- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00)										as ConverstionRate -- This will always be 1 for IBNR
     ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)		as OtherAmount -- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	 end																			as JournalType                                                                              
     ,admn.JournalSource													as JournalSource
    , RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as TransactionReference
    , RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ' as Description
     ,ibnr.LegalEntity															as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name
      ,case when (ANAL_T1 not in ('B', 'S')) then ' '
			when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
      end																			 as ANAL_T0 -- State Code
     ,ibnr.ANAL_T1																 as ANAL_T1  -- Business Type 
     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
     ,cast(' ' as varchar(15))												 as ANAL_T3  -- T3 not used 
      ,Case when cast(AccidentYear as varchar(04)) = Cast(Datepart(year,getdate()) as varchar(04))  then ' '
		       else cast(AccidentYear as varchar(04)) 
     End																		 as ANAL_T4     -- Accident Year
     ,cast(' ' as varchar(15))	     									 as ANAL_T5    -- CAT Code
     ,cast(' ' as varchar(15))	                                         as ANAL_T6                      -- T6 not used 
     ,Case when (ANAL_T1 not in ('B', 'S')) then '               ' 
			else ibnr.ANAL_T7															
	 end																			as ANAL_T7 --Branch 
     ,Case 
			When  ibnr.AssumedDirectFlag = '-9999' then ' '
			When  ibnr.AssumedDirectFlag is null then ' '
       		Else	 ibnr.AssumedDirectFlag 
       	end																		AS ANAL_T8                                                            
      ,Case when (ANAL_T1 not in ('B', 'S')) then ' ' 
			  when aslob.aslobcode is null then ' ' 
					Else aslob.aslobcode								
       end																			as ANAL_T9                                                              
       ,CASE WHEN ibnr.LegalEntity = 'DSI' and ibnr.PolicyYear >= 2010
				THEN 0 
				ELSE  1
			END															as SubjectToPooling
       ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded
	   ,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number  
		FROM (SELECT Period, 
							PolicySource, 
							legalmap.LegalEntityCode as LegalEntity, 
							LegalEntity  as SourceLegalEntity,
							Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 	
							StateCode,						
							TransactionASLOB, 
							ANAL_T7, 
							GrossIBNRChange_Total,  
							CededIBNRChange_Total, 
							CATCODE,
							PolicyYear
						from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging 		-- Fact table
						  join  [DM_DataStandard].[SunGL].[LegalEntityMap] legalmap
						   on   legalmap.EDWLegalEntityCode = LegalEntity 
						   and legalmap.active = 1
						  join  [DM_DataStandard].[SunGL].[EDWSegment] segment
									on legalmap.edwsegmentid = segment.edwsegmentid
				        			and Segment = 'US Insurance'   -- Map Legal Entity Codes between EDW & SunGL for US Business
						WHERE PolicySource = 'GENIUS' 
                    --   and PERIOD = @PERIOD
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
								AND at.Treatment = 'Quarterly Gross IBNR')  admn --  AccountingTreatmentid = 37 
				ON ibnr.Legalentity = admn.LegalEntity		
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   
			Left JOIN
					DM_DataStandard.SunGL.StateMap st                         -- Uses the Data Standard's State Mapping Tables
						ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
			Left JOIN
				 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode    

If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Subledger_IBNR Quarterly Gross IBNR'   
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	        
-----------------------  Insert IBNR Gross Quarterly --Treatment ID 37 International Business -----------------------------------------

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
     ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)		as Amount
     ,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit ELSE admn.ContraCreditDebit END as CreditDebit                      
     ,'USD'																		as CurrencyCode -- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00)										as ConverstionRate -- This will always be 1 for IBNR
     ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)		as OtherAmount -- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	 end																			as JournalType                                                                              
     ,admn.JournalSource													as JournalSource
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as TransactionReference
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ' as Description
     ,ibnr.LegalEntity															as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name
     ,cast(' ' as varchar(15))												as ANAL_T0 -- State Code
     ,cast(' ' as varchar(15))												as ANAL_T1  -- Business Type 
     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
     ,cast(' ' as varchar(15))												 as ANAL_T3  -- T3 not used 
      ,Case when cast(AccidentYear as varchar(04)) = Cast(Datepart(year,getdate()) as varchar(04))  then ' '
		       else cast(AccidentYear as varchar(04)) 
     End																		     as ANAL_T4     -- Accident Year
     ,cast(' ' as varchar(15))	     									     as ANAL_T5    -- CAT Code
     ,cast(' ' as varchar(15))	                                             as ANAL_T6                      -- T6 not used 
     ,cast(' ' as varchar(15))											     as ANAL_T7 --Branch 
     ,cast(' ' as varchar(15))												AS ANAL_T8                                                            
     ,cast(' ' as varchar(15))												as ANAL_T9                                                              
       ,CASE WHEN ibnr.LegalEntity = 'DSI' and ibnr.PolicyYear >= 2010
				THEN 0 
				ELSE  1
			END															as SubjectToPooling
       ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded
	   ,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number  
		FROM (SELECT Period, 
							PolicySource, 
							legalmap.LegalEntityCode as LegalEntity, 
							LegalEntity  as SourceLegalEntity,
							Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 	
							StateCode,						
							TransactionASLOB, 
							ANAL_T7, 
							GrossIBNRChange_Total,  
							CededIBNRChange_Total, 
							CATCODE,
							PolicyYear
						from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging 		-- Fact table
						  join  [DM_DataStandard].[SunGL].[LegalEntityMap] legalmap
						   on   legalmap.EDWLegalEntityCode = LegalEntity 
						   and legalmap.active = 1
						  join  [DM_DataStandard].[SunGL].[EDWSegment] segment
									on legalmap.edwsegmentid = segment.edwsegmentid
				        			and Segment = 'Intl Insurance'   -- Map Legal Entity Codes between EDW & SunGL for US Business
						WHERE PolicySource = 'GENIUS' 
                      --  and PERIOD = @PERIOD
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
								AND at.Treatment = 'Quarterly Gross IBNR')  admn --  AccountingTreatmentid = 37 
				ON ibnr.Legalentity = admn.LegalEntity		
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   
			Left JOIN
					DM_DataStandard.SunGL.StateMap st                         -- Uses the Data Standard's State Mapping Tables
						ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
			Left JOIN
				 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode    

If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Subledger_IBNR Quarterly Gross IBNR'   
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	       	       
-------------------  Insert Quarterly Gross ALAE IBNR Payments - 64 US Business-------------------------------------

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
	  end																			as JournalType                                                                                
     ,admn.JournalSource
    , 'ALAE IBNR'   														        as TransactionReference
    ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ'  as Description
      ,ibnr.LegalEntity as LegalEntity                                             -- Legal Entity is a key field when creating the extract files, it determins the files name
   --   ,ibnr.statecode
      ,case when (ANAL_T1 not in ('B', 'S')) then ' '
			when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
      end																						as ANAL_T0 -- State Code
     ,ibnr.ANAL_T1																			as ANAL_T1  -- Business Type 
     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end	as ANAL_T2  -- Line of Business
     ,cast(' ' as varchar(15))															as ANAL_T3  -- T3 not used 
      ,Case when cast(AccidentYear as varchar(04)) = Cast(Datepart(year,getdate()) as varchar(04))  then ' '
		       else cast(AccidentYear as varchar(04)) 
     End																						as ANAL_T4     -- Accident Year
     ,cast(' ' as varchar(15))															as ANAL_T5    -- CAT Code
     ,cast(' ' as varchar(15))															as ANAL_T6   -- T6 not used 
     ,Case when (ANAL_T1 not in ('B', 'S')) then ' ' 
			else ibnr.ANAL_T7															
	 end																			as ANAL_T7 --Branch 
     ,Case 
			When  ibnr.AssumedDirectFlag = '-9999' then ' '
			When  ibnr.AssumedDirectFlag is null then ' '
       		Else	 ibnr.AssumedDirectFlag 
       	end																		AS ANAL_T8                                                            
      ,Case when (ANAL_T1 not in ('B', 'S')) then ' ' 
			  when aslob.aslobcode is null then ' ' 
					Else aslob.aslobcode								
       end																			as ANAL_T9     
   ,CASE WHEN ibnr.LegalEntity = 'DSI' and ibnr.PolicyYear >= 2010
				THEN 0 
				ELSE  1
			END															as SubjectToPooling
       ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded
		,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number  
	FROM (SELECT Period, 
							PolicySource, 
							legalmap.ALAELegalEntityCode as LegalEntity, 
							LegalEntity  as SourceLegalEntity,
							FinProdGroup as Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, 
							GROSS_ALAE_AMT,  
							CEDED_ALAE_AMT, 
							CATCODE,
							PolicyYear
						from   IBNR.dbo.ALAE_Quarterly_SunGL_Staging 		-- Fact table
						 join  [DM_DataStandard].[SunGL].[LegalEntityMap] legalmap
						   on   legalmap.EDWLegalEntityCode = LegalEntity 
						   and legalmap.active = 1
						  join  [DM_DataStandard].[SunGL].[EDWSegment] segment
									on legalmap.edwsegmentid = segment.edwsegmentid
				        			and Segment = 'US Insurance'   -- Map Legal Entity Codes between EDW & SunGL for US Business	
					WHERE PolicySource = 'GENIUS' 
                    --     and PERIOD = @PERIOD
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
								AND at.Treatment = 'Quarterly Gross IBNR ALAE')  admn --  AccountingTreatmentid = 64 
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
  		Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Insert Subledger_IBNR Quarterly Gross IBNR ALAE'  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      
	      
----------------------------------------  Insert Quarterly IBNR ALAE Payments - 38 US BUSINESS --------------------------------------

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
     , 'ALAE IBNR'   														    as TransactionReference
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ'  as Description
	  ,ibnr.LegalEntity															as LegalEntity   -- Legal Entity is a key field when creating the extract files, it determins the files name
      ,case when (ANAL_T1 not in ('B', 'S')) then ' '
			when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
      end																		as ANAL_T0 -- State Code
     ,ibnr.ANAL_T1															as ANAL_T1  -- Business Type 
     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
     ,cast('  ' as varchar(15))											 as ANAL_T3    -- T3 not used 
     ,Case when cast(AccidentYear as varchar(04)) = Cast(Datepart(year,getdate()) as varchar(04))  then ' '
		       else cast(AccidentYear as varchar(04)) 
     End																		 as ANAL_T4     -- Accident Year
     ,cast (' ' as varchar(15))											 as ANAL_T5    -- CAT Code
     ,cast (' ' as varchar(15))											 as ANAL_T6                                                                              -- T6 not used 
     ,Case when (ANAL_T1 not in ('B', 'S')) then ' ' 
			else ibnr.ANAL_T7															
	 end																			as ANAL_T7 --Branch 
     ,Case 
			When  ibnr.AssumedDirectFlag = '-9999' then ' '
			When  ibnr.AssumedDirectFlag is null then ' '
       		Else	 ibnr.AssumedDirectFlag 
       	end																		AS ANAL_T8                                                            
      ,Case when (ANAL_T1 not in ('B', 'S')) then ' ' 
			  when aslob.aslobcode is null then ' ' 
					Else aslob.aslobcode								
       end																			as ANAL_T9     
       ,CASE WHEN ibnr.LegalEntity = 'DSI' and ibnr.PolicyYear >= 2010
				THEN 0 
				ELSE  1
			END															as SubjectToPooling
       ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded
		   ,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number  
	FROM (SELECT Period, 
							PolicySource, 
							legalmap.ALAELegalEntityCode as LegalEntity, 
							LegalEntity  as SourceLegalEntity,
							FinProdGroup as Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, 
							GROSS_ALAE_AMT,  
							CEDED_ALAE_AMT, 
							CATCODE,
							PolicyYear
						from   IBNR.dbo.ALAE_Quarterly_SunGL_Staging 		-- Fact table
						 join  [DM_DataStandard].[SunGL].[LegalEntityMap] legalmap
						   on   legalmap.EDWLegalEntityCode = LegalEntity 
						   and legalmap.active = 1
						  join  [DM_DataStandard].[SunGL].[EDWSegment] segment
									on legalmap.edwsegmentid = segment.edwsegmentid
				        			and Segment = 'US Insurance'   -- Map Legal Entity Codes between EDW & SunGL for US Business
			WHERE PolicySource = 'GENIUS' 
                    --    and PERIOD = @PERIOD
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
								AND at.Treatment = 'Quarterly ALAE IBNR')  admn --  AccountingTreatmentid = 38 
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
  		Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Subledger_IBNR Quarterly ALAE IBNR'   
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      
	      	      
 
----------------------------------------  Insert Quarterly CEDED IBNR Payments --- 39 US Business ----------------------------------------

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
      ,'CEDE IBNR'   													        as TransactionReference
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ'  as Description
      ,ibnr.LegalEntity as LegalEntity                                             -- Legal Entity is a key field when creating the extract files, it determins the files name
     ,case when (ANAL_T1 not in ('B', 'S')) then ' '
			when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
      end																			as ANAL_T0 -- State Code
     ,ibnr.ANAL_T1															as ANAL_T1  -- Business Type 
     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
     ,cast(' ' as varchar(15))											 as ANAL_T3                                                                              -- T3 not used 
     ,Case when cast(AccidentYear as varchar(04)) = Cast(Datepart(year,getdate()) as varchar(04))  then ' '
		       else cast(AccidentYear as varchar(04)) 
     End																		 as ANAL_T4     -- Accident Year
     ,cast(' ' as varchar(15))											 as ANAL_T5    -- CAT Code
     ,cast(' ' as varchar(15))											 as ANAL_T6    -- T6 not used 
     ,Case When ibnr.LegalEntity in ('AWD', 'AWR', 'ARS', 'AHK', 'ARL', 'ASP', 'AWA', 'AWL')   then '               '
             when (ANAL_T1 not in ('B', 'S')) then ' ' 
			else ibnr.ANAL_T7															
	 end																			as ANAL_T7 --Branch 
     ,Case 
			When  ibnr.AssumedDirectFlag = '-9999' then ' '
			When  ibnr.AssumedDirectFlag is null then ' '
       		Else	 ibnr.AssumedDirectFlag 
       	end																		AS ANAL_T8                                                            
      ,Case when (ANAL_T1 not in ('B', 'S')) then ' ' 
               when aslob.aslobcode is null then ' ' 
					Else aslob.aslobcode								
       end																			as ANAL_T9     
   ,CASE WHEN ibnr.LegalEntity = 'DSI' and ibnr.PolicyYear >= 2010
				THEN 0 
				ELSE  1
			END															as SubjectToPooling
       ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded
    	,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number     
	FROM (SELECT Period, 
							PolicySource, 
							legalmap.LegalEntityCode as LegalEntity, 
							LegalEntity  as SourceLegalEntity,
							Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, 
							GrossIBNRChange_Total,  
							CededIBNRChange_Total, 
							CATCODE,
							PolicyYear
						from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging 		-- Fact table
								  join  [DM_DataStandard].[SunGL].[LegalEntityMap] legalmap
						   on   legalmap.EDWLegalEntityCode = LegalEntity 
						   and legalmap.active = 1
						  join  [DM_DataStandard].[SunGL].[EDWSegment] segment
									on legalmap.edwsegmentid = segment.edwsegmentid
				        			and Segment = 'US Insurance'   -- Map Legal Entity Codes between EDW & SunGL for US Business
			WHERE PolicySource = 'GENIUS' 
                    --    and PERIOD = @PERIOD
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
								AND at.Treatment = 'Quarterly Ceded IBNR')  admn --  AccountingTreatmentid = 39 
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
  		Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Subledger_IBNR Quarterly Ceded IBNR'  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      

---
 
--------------------------- Insert Quarterly CEDED IBNR Payments --- 39 Intl Business ----------------------------------------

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
      ,'CEDE IBNR'   													        as TransactionReference
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ'  as Description
      ,ibnr.LegalEntity as LegalEntity                                             -- Legal Entity is a key field when creating the extract files, it determins the files name
     ,cast(' ' as varchar(15))											as ANAL_T0 -- State Code
     ,cast(' ' as varchar(15))														as ANAL_T1  -- Business Type 
     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
     ,cast(' ' as varchar(15))											 as ANAL_T3                                                                              -- T3 not used 
     ,Case when cast(AccidentYear as varchar(04)) = Cast(Datepart(year,getdate()) as varchar(04))  then ' '
		       else cast(AccidentYear as varchar(04)) 
     End																		 as ANAL_T4     -- Accident Year
     ,cast(' ' as varchar(15))											 as ANAL_T5    -- CAT Code
     ,cast(' ' as varchar(15))											 as ANAL_T6    -- T6 not used 
     ,cast(' ' as varchar(15))											as ANAL_T7 --Branch 
     ,cast(' ' as varchar(15))											AS ANAL_T8                                                            
     ,cast(' ' as varchar(15))											as ANAL_T9     
   ,CASE WHEN ibnr.LegalEntity = 'DSI' and ibnr.PolicyYear >= 2010
				THEN 0 
				ELSE  1
			END															as SubjectToPooling
       ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded
       ,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number  
	FROM (SELECT Period, 
							PolicySource, 
							legalmap.LegalEntityCode as LegalEntity, 
							LegalEntity  as SourceLegalEntity,
							Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, 
							GrossIBNRChange_Total,  
							CededIBNRChange_Total, 
							CATCODE,
							PolicyYear
						from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging 		-- Fact table
								  join  [DM_DataStandard].[SunGL].[LegalEntityMap] legalmap
						   on   legalmap.EDWLegalEntityCode = LegalEntity 
						   and legalmap.active = 1
						  join  [DM_DataStandard].[SunGL].[EDWSegment] segment
									on legalmap.edwsegmentid = segment.edwsegmentid
				        			and Segment = 'Intl Insurance'   -- Map Legal Entity Codes between EDW & SunGL for US Business
			WHERE PolicySource = 'GENIUS' 
                    --    and PERIOD = @PERIOD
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
								AND at.Treatment = 'Quarterly Ceded IBNR')  admn --  AccountingTreatmentid = 39 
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
  		Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Subledger_IBNR Quarterly Ceded IBNR'  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      
	      
	      
 ---------------------  Insert Quarterly CEDED IBNR Payments --- 63 US Business ----------------------------------------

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
     ,'CEDE ALAE'        												        as TransactionReference
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ'   as Description
      ,ibnr.LegalEntity as LegalEntity                                             -- Legal Entity is a key field when creating the extract files, it determins the files name
   ,case when (ANAL_T1 not in ('B', 'S')) then ' '
			when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
      end																		as ANAL_T0 -- State Code
     ,ibnr.ANAL_T1															as ANAL_T1  -- Business Type 
    ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
     ,cast(' ' as varchar(15))											 as ANAL_T3   -- T3 not used 
     ,Case when cast(AccidentYear as varchar(04)) = Cast(Datepart(year,getdate()) as varchar(04))  then ' '
		       else cast(AccidentYear as varchar(04)) 
     End																		 as ANAL_T4    -- Accident Year
     ,cast(' ' as varchar(15))	 										 as ANAL_T5    -- CAT Code
     ,cast(' ' as varchar(15))											 as ANAL_T6    --T6 not used 
     ,Case When ibnr.LegalEntity in ('AWD', 'AWR', 'ARS', 'AHK', 'ARL', 'ASP', 'AWA', 'AWL')   then '               '
           when (ANAL_T1 not in ('B', 'S')) then ' ' 
			else ibnr.ANAL_T7															
	 end																			as ANAL_T7 --Branch 
     ,Case 
			When  ibnr.AssumedDirectFlag = '-9999' then ' '
			When  ibnr.AssumedDirectFlag is null then ' '
       		Else	 ibnr.AssumedDirectFlag 
       	end																		AS ANAL_T8                                                            
      ,Case when (ANAL_T1 not in ('B', 'S')) then ' ' 
              when aslob.aslobcode is null then ' ' 
					Else aslob.aslobcode								
       end																			as ANAL_T9     
   ,CASE WHEN ibnr.LegalEntity = 'DSI' and ibnr.PolicyYear >= 2010
				THEN 0 
				ELSE  1
			END															as SubjectToPooling
       ,NULL as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded
	   ,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number  
FROM (SELECT Period, 
							PolicySource, 
							legalmap.ALAELegalEntityCode as LegalEntity, 
							LegalEntity  as SourceLegalEntity,
							FinProdGroup as Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, 
							GROSS_ALAE_AMT,  
							CEDED_ALAE_AMT, 
							CATCODE,
							PolicyYear
						from   IBNR.dbo.ALAE_Quarterly_SunGL_Staging 		-- Fact table
								  join  [DM_DataStandard].[SunGL].[LegalEntityMap] legalmap
						   on   legalmap.EDWLegalEntityCode = LegalEntity 
						   and legalmap.active = 1
						  join  [DM_DataStandard].[SunGL].[EDWSegment] segment
									on legalmap.edwsegmentid = segment.edwsegmentid
				        			and Segment = 'US Insurance'   -- Map Legal Entity Codes between EDW & SunGL for US Business
		WHERE PolicySource = 'GENIUS' 
                   --     and PERIOD = @PERIOD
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
								AND at.Treatment = 'Quarterly Ceded IBNR ALAE')  admn --  AccountingTreatmentid = 63 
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
  		Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Insert_Subledger_IBNR Quarterly Ceded IBNR ALAE '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      

----
 ----------------- Insert Quarterly CEDED ALAE IBNR Payments ----- 65 US Business --------------------------------------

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
     ,'CEDE ALAE'        												        as TransactionReference
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ'   as Description
     ,admn.LegalEntity										as LegalEntity                                        -- Legal Entity is a key field when creating the extract files, it determins the files name
    ,case when (ANAL_T1 not in ('B', 'S')) then ' '
			when st.StateCode = '-9999' then '  ' 
			when st.StateCode is null then ' ' 
			else st.StateCode 
      end																			as ANAL_T0 -- State Code
     ,ibnr.ANAL_T1															as ANAL_T1  -- Business Type 
   ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
   ,cast(' ' as varchar(15))											 as ANAL_T3    -- T3 not used 
   ,Case when cast(AccidentYear as varchar(04)) = Cast(Datepart(year,getdate()) as varchar(04))  then ' '
		       else cast(AccidentYear as varchar(04)) 
     End																		 as ANAL_T4     -- Accident Year
    ,cast(' ' as varchar(15))											 as ANAL_T5    -- CAT Code
     ,cast(' ' as varchar(15))											 as ANAL_T6     -- T6 not used 
     ,Case  When ibnr.LegalEntity in ('AWD', 'AWR', 'ARS', 'AHK', 'ARL', 'ASP', 'AWA', 'AWL')   then '               '
             when (ANAL_T1 not in ('B', 'S')) then ' ' 
			else ibnr.ANAL_T7															
	 end																			as ANAL_T7 --Branch 
     ,Case 
			When  ibnr.AssumedDirectFlag = '-9999' then ' '
			When  ibnr.AssumedDirectFlag is null then ' '
       		Else	 ibnr.AssumedDirectFlag 
       	end																		AS ANAL_T8                                                            
      ,Case when (ANAL_T1 not in ('B', 'S')) then ' ' 
              when aslob.aslobcode is null then ' ' 
					Else aslob.aslobcode								
       end																			as ANAL_T9     
   ,CASE WHEN ibnr.LegalEntity = 'DSI' and ibnr.PolicyYear >= 2010
				THEN 0 
				ELSE  1
			END															as SubjectToPooling
       ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
       ,GETDATE() as DateAdded
	   ,admn.SourceSystem                                                  as SourceSystem
	   ,cast(' ' as varchar(75))                                              as Policy_Number  
FROM (SELECT Period, 
							PolicySource, 
							legalmap.ALAELegalEntityCode as LegalEntity, 
							LegalEntity  as SourceLegalEntity,
							FinProdGroup as Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							ANAL_T7, 
							GROSS_ALAE_AMT,  
							CEDED_ALAE_AMT, 
							CATCODE,
							PolicyYear
						from   IBNR.dbo.ALAE_Quarterly_SunGL_Staging 		-- Fact table
						  join  [DM_DataStandard].[SunGL].[LegalEntityMap] legalmap
						   on   legalmap.EDWLegalEntityCode = LegalEntity 
						   and legalmap.active = 1
						  join  [DM_DataStandard].[SunGL].[EDWSegment] segment
									on legalmap.edwsegmentid = segment.edwsegmentid
				        			and Segment = 'US Insurance'   -- Map Legal Entity Codes between EDW & SunGL for US Business
			WHERE PolicySource = 'GENIUS' 
                    --    and PERIOD = @PERIOD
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
								AND at.Treatment = 'Quarterly Ceded ALAE')  admn --  AccountingTreatmentid = 65 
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
  		Set @ErrorMessage =  'Insert Failed dbo.SunGL.usp_Insert Subledger IBNR Quarterly Ceded ALAE '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	     

------------------------------------------  Insert Quarterly ULAE IBNR Payments -------------------------------------------

--INSERT INTO [Accounting].[dbo].[SubLedger]
--           ([AccountingTreatmentID]
--           ,[Period]
--           ,[AccountCode]
--           ,[TransactionDate]
--           ,[Amount]
--           ,[DebitCredit]
--           ,[ConversionCode]
--           ,[ConversionRate]
--           ,[OtherAmount]
--           ,[JournalType]
--           ,[JournalSource]
--           ,[TransactionReference]
--           ,[Description]
--           ,[LegalEntity]
--           ,[ANAL_T0]
--           ,[ANAL_T1]
--           ,[ANAL_T2]
--           ,[ANAL_T3]
--           ,[ANAL_T4]
--           ,[ANAL_T5]
--           ,[ANAL_T6]
--           ,[ANAL_T7]
--           ,[ANAL_T8]
--           ,[ANAL_T9]
--           ,[SubjectToPooling]  
--           ,[DueDate]
--           ,[DateAdded]) 
-- SELECT 
--     admn.AccountingTreatmentID
--     ,Period
--     ,admn.AccountCode as AccountCode
--     ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
--     ,Round(ULAE_AMT * admn.Multiplier, 2)					as Amount
--     ,CASE WHEN ULAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
--     ,'USD' as CurrencyCode -- This will always be USD for IBNR
--     ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
--     ,Round(ULAE_AMT * admn.Multiplier, 2)					 as OtherAmount -- Same as above, no need to calculate currency exchange
--     ,admn.JournalType                                                                               
--     ,admn.JournalSource
--    ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') then admn.SunGardAccountCode  --Cata Companies
--            Else    RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ULAE'   
--      End																	        as TransactionReference
--     ,Case when  PolicySource = 'GENIUS' then ibnr.Description
--    	Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
--     End																		    as Description
--      ,ibnr.LegalEntity as LegalEntity                                              -- Legal Entity is a key field when creating the extract files, it determins the files name
--    ,case when (ANAL_T1 not in ('B', 'S')) then ' '
--			when st.StateCode = '-9999' then '  ' 
--			when st.StateCode is null then ' ' 
--			else st.StateCode 
--      end																			as ANAL_T0 -- State Code
--     ,ibnr.ANAL_T1															as ANAL_T1  -- Business Type 
--     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
--     ,'  ' as ANAL_T3                                                                              -- T3 not used 
--     ,Case when cast(AccidentYear as varchar(04)) = Cast(Datepart(year,getdate()) as varchar(04))  then ' '
--		       else cast(AccidentYear as varchar(04)) 
--     End																		 as ANAL_T4     -- Accident Year
--       ,Case when ibnr.CATCODE is null then ' '
--				else ibnr.CATCODE 
--	  End																		 as ANAL_T5    -- CAT Code
--     ,'  ' as ANAL_T6                                                                              -- T6 not used 
--     ,Case when (ANAL_T1 not in ('B', 'S')) then ' ' 
--			else ibnr.ANAL_T7															
--	 end																			as ANAL_T7 --Branch 
--     ,Case 
--			When  ibnr.AssumedDirectFlag = '-9999' then ' '
--			When  ibnr.AssumedDirectFlag is null then ' '
--       		Else	 ibnr.AssumedDirectFlag 
--       	end																		AS ANAL_T8                                                            
--      ,Case when (ANAL_T1 not in ('B', 'S')) then ' ' 
--              when aslob.aslobcode is null then ' ' 
--					Else aslob.aslobcode								
--       end																			as ANAL_T9     
--       ,CASE WHEN ibnr.LegalEntity = 'DSI' and ibnr.PolicyYear >= 2010
--				THEN 0 
--				ELSE  1
--			END															as SubjectToPooling
--		,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
--       ,GETDATE() as DateAdded	
       
--FROM (SELECT Period, 
--							PolicySource, 
--							legal.LegalEntityCode as LegalEntity, 
--							LegalEntity  as SourceLegalEntity,
--							FinProdGroup as Description, 
--							ANAL_T1, 
--							ANAL_T2, 
--							AccidentYear, 
--							AssumedDirectFlag, 
--							StateCode, 
--							TransactionASLOB, 
--							ANAL_T7, 
--							ULAE_AMT, 
--							CATCODE,
--							PolicyYear
--						from   IBNR.dbo.ULAE_Quarterly_SunGL_Staging	-- Fact table
--						Join DM_DataStandard.SunGL.LegalEntityMap legal                                        -- Map Legal Entity Codes between EDW & SunGL
--									ON legal.EDWLegalEntityCode = LegalEntity  		
--	WHERE PolicySource = 'GENIUS' 
--                        and PERIOD = @PERIOD
--                        and (ULAE_AMT <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
--			JOIN (SELECT AT.AccountingTreatmentID, 
--								cnt.AccountCode, 
--								cnt.Multiplier, 
--								cnt.CreditDebit, 
--								cnt.ContraCreditDebit,
--								'USD' AS CONVERSIONCODE, 
--								1.00 AS CONVERSIONRATE, 
--								cus.JournalType, 
--								cus.JournalTypeYE, 
--								cus.JournalSource, 
--								cnt.SunGardAccountCode,
--								cus.LegalEntity as LegalEntity,
--								legal.EdwLegalEntityCode	as SourceLegalEntity		
--							FROM  admin.AccountingTreatmentCustomizations cus
--							inner join DM_DataStandard.SunGL.LegalEntityMap legal              -- Map Legal Entity Codes between EDW & SunGL
--									ON legal.LegalEntityCode = cus.LegalEntity  	
--							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
--									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
--									and    cnt.LegalEntity = legal.LegalEntityCode   
--							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
--									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
--							where  at.SubjectArea     = 'IBNR'
--								AND cus.SourceSystem = 'GENIUS'	
--								AND at.Treatment = 'Quarterly ULAE IBNR')  admn --  AccountingTreatmentid = 40
--				ON ibnr.Legalentity = admn.LegalEntity		 
--				and ibnr.SourceLegalEntity = admn.SourceLegalEntity     
--			Left JOIN
--					DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
--						ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
--			Left JOIN
--				 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
--						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode               
--If @@Error <> 0 
--      Begin 
--  		Set @ErrorMessage =  'Insert Failed dbo.SunGL.usp_Insert_Subledger_IBNR Quarterly ULAE IBNR '  
--		Set @ErrorSeverity = 16
--		Set @ErrorState = 1	
--		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
--end 	      
	      	      
----------------------------------------  Insert Quarterly Profit Sharing -------------------------------------------
------------------  Right now Profit Sharing will only use Legal Entity DNA  -------------------------------------------        

--INSERT INTO [Accounting].[dbo].[SubLedger]
--           ([AccountingTreatmentID]
--           ,[Period]
--           ,[AccountCode]
--           ,[TransactionDate]
--           ,[Amount]
--           ,[DebitCredit]
--           ,[ConversionCode]
--           ,[ConversionRate]
--           ,[OtherAmount]
--           ,[JournalType]
--           ,[JournalSource]
--           ,[TransactionReference]
--           ,[Description]
--           ,[LegalEntity]
--           ,[ANAL_T0]
--           ,[ANAL_T1]
--           ,[ANAL_T2]
--           ,[ANAL_T3]
--           ,[ANAL_T4]
--           ,[ANAL_T5]
--           ,[ANAL_T6]
--           ,[ANAL_T7]
--           ,[ANAL_T8]
--           ,[ANAL_T9]
--           ,[SubjectToPooling]  
--           ,[DueDate]
--           ,[DateAdded]) 
-- SELECT 
--      admn.AccountingTreatmentID
--    ,Cast(Datepart(year,ibnr.Period) as Char(04))  + '0' +	
--	  REPLICATE('0',2 - LEN(Datepart(month,ibnr.Period))) +  Cast(Datepart(month,ibnr.Period) as char(02)) 
--																												as AccountingPeriod
--     ,admn.AccountCode																					as AccountCode
--     ,Convert(Varchar(10), getdate(),112)  														as TransactionDate
--     ,Round(Cast(PROFITSHARINGAMT as decimal(19,2)) * admn.Multiplier, 2)			as Amount
--     ,CASE WHEN Cast(PROFITSHARINGAMT as decimal(19,2)) > 0 
--				 THEN CreditDebit ELSE ContraCreditDebit 
--	  END																										as CreditDebit                      
--     ,'USD'																									as CurrencyCode -- This will always be USD for IBNR
--     ,CONVERT(decimal(10,8),1.00)																	as ConverstionRate -- This will always be 1 for IBNR
--     ,Round(Cast(PROFITSHARINGAMT as decimal(19,2)) * admn.Multiplier, 2)			as OtherAmount -- Same as above, no need to calculate currency exchange
--     ,admn.JournalType                                                                               
--     ,admn.JournalSource
--     ,Substring(PERIOD,5,2) + '.' + substring(PERIOD,3,2) + 'CNTCO' 							as TransactionReference
--     ,ibnr.FINANCIAL_PRODUCT_GRP																	as Description
--     ,ibnr.LegalEntity as LegalEntity                                              -- Legal Entity is a key field when creating the extract files, it determins the files name
--     ,case when admn.AccountCode = '76131' then  'DE'	else ' ' end						as ANAL_T0 -- State Code
--     ,'S'																										as ANAL_T1  -- Business Type 
--	 ,'C5'																										as ANAL_T2  -- Line of Business
--     ,cast(' ' as varchar(15))											as ANAL_T3   -- T3 not used 
--     ,cast(' ' as varchar(15))											as ANAL_T4   -- Accident Year
--     ,cast(' ' as varchar(15))											as ANAL_T5   -- T5 not used
--     ,cast(' ' as varchar(15))											as ANAL_T6   -- T6 not used 
--     ,'FARMGTN'																								as ANAL_T7 --Branch 
--     ,'D'  																										AS ANAL_T8                                                            
--     ,ibnr.ASLOB																							as ANAL_T9     
--     ,0																										as SubjectToPooling
--	 ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
--     ,GETDATE() as DateAdded	
       
--FROM (SELECT Convert(Varchar(10), ACCOUTING_PERIOD,112) Period,   
--				    ACCOUTING_PERIOD,
--					'DNA'																							 as LegalEntity, 
--					'DNA'																							 as SourceLegalEntity,
--					a.FINANCIAL_PRODUCT_GRP,
--					case  when a.FINANCIAL_PRODUCT_GRP is null then '  '
--							when a.FINANCIAL_PRODUCT_GRP in ('MEDPL','PSYCH','LIFESCI','MMLTC') then 110
--						    when a.FINANCIAL_PRODUCT_GRP in ('MEDIAOCC','PGUOCC',
--																				'ALLIEDAPA','GLHARTANC',
--																				'CASGLOCCS','CASGLOCCB',
--																				'CASPROCCS','CASPROCCB',
--																				'CASGLOCCSP','CASGLOCCBP',
--																				'CASPROCCSP','CASPROCCBP') then 171
--						    when a.FINANCIAL_PRODUCT_GRP in ('CASDBAB','CASFVWCB','CASDBAS','CASFVWCS') then 340
--						    when a.FINANCIAL_PRODUCT_GRP in ('FIRES','FIREB') then 10
--						    when a.FINANCIAL_PRODUCT_GRP in ('ALLIEDS','ALLIEDB') then 20
--						    when a.FINANCIAL_PRODUCT_GRP in ('EARTHQS','EARTHQB') then 120
--						    when a.FINANCIAL_PRODUCT_GRP in ('MACHINES','MACHINEB') then 270
--						    when a.FINANCIAL_PRODUCT_GRP in ('INLANDS','INLANDB') then 90
--						    when a.FINANCIAL_PRODUCT_GRP in ('APDS','APDB') then 212
--							else 172 end																		as ASLOB,  
--					cast(PROFITSHARINGAMT as decimal(19,2))										 as PROFITSHARINGAMT
--			from SRC_DRW_DB.dbo.DW_PROFIT_SHARING_CALCS a  -- Fact table	
--			WHERE (cast(PROFITSHARINGAMT as decimal(19,2))) <> 0 
--                        and PERIOD = @PERIOD
--                      ) ibnr           
--			JOIN (SELECT AT.AccountingTreatmentID, 
--								cnt.AccountCode, 
--								cnt.Multiplier, 
--								cnt.CreditDebit, 
--								cnt.ContraCreditDebit,
--								'USD' AS CONVERSIONCODE, 
--								1.00 AS CONVERSIONRATE, 
--								cus.JournalType, 
--								cus.JournalTypeYE, 
--								cus.JournalSource, 
--								cnt.SunGardAccountCode,
--								cus.TransactionReference,
--								cus.LegalEntity as LegalEntity,
--								legal.EdwLegalEntityCode	as SourceLegalEntity		
--							FROM  admin.AccountingTreatmentCustomizations cus
--							inner join DM_DataStandard.SunGL.LegalEntityMap legal              -- Map Legal Entity Codes between EDW & SunGL
--									ON legal.LegalEntityCode = cus.LegalEntity  	
--							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
--									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
--									and    cnt.LegalEntity = legal.LegalEntityCode   
--							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
--									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
--							where  at.SubjectArea     = 'IBNR'
--								AND cus.SourceSystem = 'GENIUS'	
--								AND at.Treatment = 'Profit Sharing'
--								and legal.legalentitycode = 'DNA'
--								and cnt.legalentity = 'DNA'
--								and cus.Legalentity = 'DNA')  admn --  AccountingTreatmentid = 76
--							ON ibnr.Legalentity = admn.LegalEntity		 
--				and ibnr.SourceLegalEntity = admn.SourceLegalEntity     
		
--If @@Error <> 0 
--      Begin 
--  		Set @ErrorMessage =  'Insert Failed dbo.SunGL.usp_Insert Subledger_IBNR Quarterly Profit Sharing '  
--		Set @ErrorSeverity = 16
--		Set @ErrorState = 1	
--		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
--end 	      
	   
------------------------------------------  Insert Quarterly  Swing Rated Treaty -------------------------------------------
   

--INSERT INTO [Accounting].[dbo].[SubLedger]
--           ([AccountingTreatmentID]
--           ,[Period]
--           ,[AccountCode]
--           ,[TransactionDate]
--           ,[Amount]
--           ,[DebitCredit]
--           ,[ConversionCode]
--           ,[ConversionRate]
--           ,[OtherAmount]
--           ,[JournalType]
--           ,[JournalSource]
--           ,[TransactionReference]
--           ,[Description]
--           ,[LegalEntity]
--           ,[ANAL_T0]
--           ,[ANAL_T1]
--           ,[ANAL_T2]
--           ,[ANAL_T3]
--           ,[ANAL_T4]
--           ,[ANAL_T5]
--           ,[ANAL_T6]
--           ,[ANAL_T7]
--           ,[ANAL_T8]
--           ,[ANAL_T9]
--           ,[SubjectToPooling]  
--           ,[DueDate]
--           ,[DateAdded]) 
-- SELECT 
--      admn.AccountingTreatmentID
--     ,Period
--     ,admn.AccountCode as AccountCode
--     ,Convert(Varchar(10), getdate(),112)  						as TransactionDate
--     ,Round(Amount * admn.Multiplier, 2)							as Amount
--     ,CASE WHEN Amount > 0 
--				 THEN CreditDebit ELSE ContraCreditDebit 
--	  END																		as CreditDebit                      
--     ,'USD'																	as CurrencyCode -- This will always be USD for IBNR
--     ,CONVERT(decimal(10,8),1.00)									as ConverstionRate -- This will always be 1 for IBNR
--     ,Round(Amount * admn.Multiplier, 2)							as OtherAmount -- Same as above, no need to calculate currency exchange
--     ,admn.JournalType                                                  as JournalType                             
--     ,admn.JournalSource												as JournalSource
--     ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') 
--			  then admn.SunGardAccountCode  --Cata Companies
--              Else  Substring(Period,6,2) + '.' + substring(Period,3,2) + 'CPADJ' 	
--      End																	    as TransactionReference 
--      ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR')  --Cata Companies
--			  then   ibnr.finprodgroup
--              Else    '            '	
--      End																		as Description
--     ,ibnr.LegalEntity														as LegalEntity   -- Legal Entity is a key field when creating the extract files, it determins the files name
--     ,' '                                                                        as ANAL_T0 --  not used
--     ,Sun_T1_Code														as ANAL_T1  -- Business Type 
--       ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') --Cata Companies
--						 then case when ibnr.finprodgroup is null then '        ' else ibnr.finprodgroup end  
--			  when Sun_T2_Code = 'P1' then 'GEN'				  -- Line of Business 
--              Else Sun_T2_Code
--      End																		as ANAL_T2  -- Line of Business
--     ,cast(' ' as varchar(15))											as ANAL_T3   -- T3 not used 
--     ,cast(' ' as varchar(15))											as ANAL_T4   -- Accident Year
--     ,cast(' ' as varchar(15))											as ANAL_T5   -- T5 not used
--     ,cast(' ' as varchar(15))											as ANAL_T6   -- T6 not used 
--     ,case when ibnr.branch is null then ' ' else  ibnr.branch end	as ANAL_T7   --Branch 
--     ,' '  																		AS ANAL_T8  --not used                                                          
--      ,ibnr.ASLOB															as ANAL_T9     
--     ,0			     															as SubjectToPooling
--	 ,null																		as DueDate  -- We don't use Due Date for Premium, will use it for claims
--     ,GETDATE()															as DateAdded	       
--FROM (SELECT Period, 
--					legal.legalEntityCode									as LegalEntity, 
--					InsurerCode												as SourceLegalEntity,
--					finprodgroup, 
--					accidentyear,
--					PolicyYear,
--					branch,
--					swingrated,
--					treaty_id,
--					layer_num,
--					treatyname,
--					treatylayer,
--					cededpremiumchange																			 as Amount,
--					case  when finprodgroup is null then '  '
--							when finprodgroup in ('MEDPL','PSYCH','LIFESCI','MMLTC') then 110
--						    when finprodgroup in ('MEDIAOCC','PGUOCC',
--																				'ALLIEDAPA','GLHARTANC',
--																				'CASGLOCCS','CASGLOCCB',
--																				'CASPROCCS','CASPROCCB',
--																				'CASGLOCCSP','CASGLOCCBP',
--																				'CASPROCCSP','CASPROCCBP') then 171
--						    when finprodgroup in ('CASDBAB','CASFVWCB','CASDBAS','CASFVWCS') then 340
--						    when finprodgroup in ('FIRES','FIREB') then 10
--						    when finprodgroup in ('ALLIEDS','ALLIEDB') then 20
--						    when finprodgroup in ('EARTHQS','EARTHQB') then 120
--						    when finprodgroup in ('MACHINES','MACHINEB') then 270
--						    when finprodgroup in ('INLANDS','INLANDB') then 90
--						    when finprodgroup in ('APDS','APDB') then 212
--							else 172 end																		as ASLOB ,
--							Sun_T1_Code,
--							Sun_T2_Code
--			from IBNR.dbo.V_EDW_SUNGL_CEDED_ADJUSTMENTS  a -- Fact table	
--			Join DM_DataStandard.SunGL.LegalEntityMap			legal     -- Map Legal Entity Codes between EDW & SunGL
--					ON legal.EDWLegalEntityCode = InsurerCode 				
--			WHERE cededpremiumchange <> 0 
--                        and PERIOD = @PERIOD
--                      ) ibnr           
--			JOIN (SELECT AT.AccountingTreatmentID, 
--								cnt.AccountCode, 
--								cnt.Multiplier, 
--								cnt.CreditDebit, 
--								cnt.ContraCreditDebit,
--								'USD' AS CONVERSIONCODE, 
--								1.00 AS CONVERSIONRATE, 
--								cus.JournalType, 
--								cus.JournalTypeYE, 
--								cus.JournalSource, 
--								cnt.SunGardAccountCode,
--								cus.TransactionReference,
--								cus.LegalEntity as LegalEntity,
--								legal.EdwLegalEntityCode	as SourceLegalEntity		
--							FROM  admin.AccountingTreatmentCustomizations cus
--							inner join DM_DataStandard.SunGL.LegalEntityMap legal              -- Map Legal Entity Codes between EDW & SunGL
--									ON legal.LegalEntityCode = cus.LegalEntity  	
--							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
--									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
--									and    cnt.LegalEntity = legal.LegalEntityCode   
--							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
--									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
--							where  at.SubjectArea     = 'IBNR'
--								AND cus.SourceSystem = 'GENIUS'	
--								AND at.Treatment = 'Swing Rated Treaty' )  admn --  AccountingTreatmentid = 76
--	ON ibnr.Legalentity = admn.LegalEntity		 
--	and ibnr.SourceLegalEntity = admn.SourceLegalEntity     
		
--If @@Error <> 0 
--      Begin 
--  		Set @ErrorMessage =  'Insert Failed dbo.SunGL.usp_Subledger_IBNR Quarterly Swing Rated Treaty '  
--		Set @ErrorSeverity = 16
--		Set @ErrorState = 1	
--		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
--end 	      
	   	   
-------------------------------------------------------------------------------------------------------------------------------------------	  	  
----------------------------------------  Insert Quarterly  Cat Cover  ----------------------------------------------------------------------
   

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
     ,Convert(Varchar(10), getdate(),112)  						as TransactionDate
     ,Round(Amount * admn.Multiplier, 2)							as Amount
     ,CASE WHEN Amount > 0 
				 THEN CreditDebit ELSE ContraCreditDebit 
	  END																		as CreditDebit                      
     ,'USD'																	as CurrencyCode -- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00)									as ConverstionRate -- This will always be 1 for IBNR
     ,Round(Amount * admn.Multiplier, 2)							as OtherAmount -- Same as above, no need to calculate currency exchange
     ,admn.JournalType                                                  as JournalType                             
     ,admn.JournalSource												as JournalSource
     ,admn.TransactionReference  									as TransactionReference				
     ,'ActuarialAdj' +  Substring(Period,6,2) + '.' + substring(Period,3,2) as Description 
     ,ibnr.BranchCode														as LegalEntity   -- Legal Entity is a key field when creating the extract files, it determins the files name
     ,Cast(' ' as varchar(15))                                           as ANAL_T0 --  not used
     ,Sun_T1_Code														as ANAL_T1  -- Business Type 
     ,Case when Sun_T2_Code = 'P1' then 'GEN'  Else Sun_T2_Code End																		as ANAL_T2  -- Line of Business
     ,cast(' ' as varchar(15))											as ANAL_T3   -- T3 not used 
     ,case when ibnr.AccidentYear is null then ' '  else ibnr.AccidentYear end 
																				as ANAL_T4   -- Accident Year
     ,Case when ibnr.CatCode is null then ' '  else ibnr.CatCode end	
																				 as ANAL_T5   -- T5 not used
     ,cast(' ' as varchar(15))											 as ANAL_T6   -- T6 not used 
     ,case     When ibnr.LegalEntity in ('AWD', 'AWR', 'ARS', 'AHK', 'ARL', 'ASP', 'AWA', 'AWL')   then '               ' 
				  When ibnr.branch is null then '               ' else  ibnr.branch 
	 end																		as ANAL_T7   --Branch 
     ,case when ibnr.AssumedDIrectFlag is null then ' ' else ibnr.branch  	end										
																				as ANAL_T8                                                           
     ,case when ibnr.ASLOB is null then ' ' else ibnr.ASLOB end 															
																				as ANAL_T9     
     ,0			     															as SubjectToPooling
	 ,null																		as DueDate  -- We don't use Due Date for Premium, will use it for claims
     ,GETDATE()															as DateAdded	       
	 ,admn.SourceSystem                                               as SourceSystem
	 ,cast(' ' as varchar(75))                                           as Policy_Number  
FROM (SELECT substring(ADJPeriod,1,4) + '0' + substring(ADJPeriod,6,2)                                               
																				as Period, 
					legalmap.legalEntityCode									as LegalEntity, 
					Company												as SourceLegalEntity,
					AccidentYear,
					PolicySource,
					branch,
					branchcode,
					CatCode,
					StateCode,
					AssumedDIrectFlag,
					Amount													 as Amount,
					ASLOB						                             as ASLOB ,
					Sun_T1_Code,						 -- UA Business Type
					Sun_T2_Code
			from IBNR.dbo.stg_ADJ_Cat_Cover a -- Fact table	
					  join  [DM_DataStandard].[SunGL].[LegalEntityMap] legalmap
						   on   legalmap.EDWLegalEntityCode = a.BranchCode 
						   and legalmap.active = 1
					  join  [DM_DataStandard].[SunGL].[EDWSegment] segment
									on legalmap.edwsegmentid = segment.edwsegmentid
				        			and Segment = 'US Insurance'   -- Map Legal Entity Codes between EDW & SunGL for US Business			
			WHERE Amount <> 0 
			    and PolicySource = 'GENIUS'
                        --and substring(ADJPeriod,1,4) + '0' + substring(ADJPeriod,6,2) = @PERIOD
                      ) ibnr           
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
								cus.TransactionReference,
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
								AND at.Treatment = 'CAT COVER' )  admn --  AccountingTreatmentid = 76
	ON ibnr.BranchCode = admn.LegalEntity		 
--	and ibnr.Company = admn.SourceLegalEntity     
		
If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed dbo.SunGL.usp_Subledger_IBNR Quarterly Cat Cover '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      
	   	  	   
-------------------------------------------------------------------------------------------------------------------------------------------	  	  
	        
 End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch 






































