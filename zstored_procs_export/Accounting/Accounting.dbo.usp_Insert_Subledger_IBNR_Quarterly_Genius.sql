-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_IBNR_Quarterly_Genius





CREATE Procedure [dbo].[usp_Insert_Subledger_IBNR_Quarterly_Genius]
		@Period varchar(07)
as				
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
**                 'Quarterly Gross IBNR'				AccountingTreatmentid = 37  US and International
**                 'Quarterly Gross IBNR ALAE'		AccountingTreatmentid = 64  US Business
**                 'Quarterly ALAE IBNR'				AccountingTreatmentid = 38  US Business
**                 'Quarterly Ceded IBNR'              AccountingTreatmentid = 39  US and International 
**                 'Quarterly Ceded IBNR ALAE'      AccountingTreatmentid = 63  US Business
**                 'Quarterly Ceded ALAE'				AccountingTreatmentid = 65  US Business
**                 'Quarterly ULAE IBNR'               AccountingTreatmentid = 40  - Not used for Genius 
**                 'Quarterly Profit Sharing'           AccountingTreatmentid = 76  - Not used for Genius
**                 'Quarterly Swing Rated Treaty'  AccountingTreatmentid = 78   - Not Used for Genius
**				--	 'Quarterly Cat Cover'               AccountingTreatmentid = 98  --  Moved to it's own package
**
** 37, 38, 39, 40, 63, 64, 65, 76, 78
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**     10/01/2010   CJ                        Monthly ULAE has both the Monthly and Quarterly balances included
**     12-14-2010  CJ                        T7 Branch Code is for US Business only should be not be included for
**                                                  Legal Entities AWD, AWR, ARS, AHK, ARL, ASP, AWA, AWL  
**     01-13-2011  CJ                        Updated for SourceSystem
**     02-27-2011  CJ                        Split out Cat Cover to it's own procedure 
**     03-03-2011  CJ                        T4 should be blank when accident year is equal to the period year       
**     04/25/2011   VB                        As advised by Business, the below Accounting Treatment SQL Blocks for GENIUS have been commented out for April Month-End run.
**												38 - Quarterly ALAE IBNR
**												63 - Quarterly Ceded IBNR ALAE
**												64 - Quarterly Gross IBNR ALAE
**												65 - Quarterly Ceded ALAE
**     02/08/2011   VB                        As advised by Business, the below Accounting Treatment SQL Blocks for GENIUS have been UN-COMMENTED for FEB Month-End run.
**												38 - Quarterly ALAE IBNR
**												63 - Quarterly Ceded IBNR ALAE
**												64 - Quarterly Gross IBNR ALAE
**												65 - Quarterly Ceded ALAE
**     03/05/2012   VB                        Removed T0 for 38, 64, 63, 65
**     03/09/2012   VB                        Removed T8 for 63, 65
**     01/22/2013   VB                        Fixed the join ibnr.statecode = st.LocationCode to ibnr.statecode = st.EDWLocationCode as it was causing duplicates for CANADA
**     05/30/2013   VB						  Added AWW logic where Appropriate and also removed T0 from everywhere
**     04/07/2014   DP						  Added logic for Genius LSS Lloyd's Data for AT = 37 and AT = 39
**     09/11/2014   DP	                      Added logic for AWA Retro session.
**     10/24/2014   DP	                      Added logic for LSL Delta.
**     1/14/2015    DZ                        Add left join branchcode instead of geting branch from IBNR staging table
**     9/28/2015    DZ                        Added AAO logic
**********************************************************************************/

Begin Try 

Declare @ErrorMessage varchar(2000)
		  ,@ErrorSeverity 	int 
		  ,@ErrorState	    int
		  ,@Accounting_Period datetime
		  
Set @ErrorMessage =  '  '  
Set @ErrorSeverity = 0
Set @ErrorState = 0	 

 declare @ex_hkd varchar(255)
 declare @ex_sgd varchar(255)

Select @ex_hkd = ExchangeRate From EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC Where ISOCode='HKD' and REPLACE(JoinMonth, '/', '0' )= @Period
Select @ex_sgd = ExchangeRate From EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC Where ISOCode='SGD' and REPLACE(JoinMonth, '/', '0' )= @Period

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
           ,[SubjectToICP]
           ,[SubjectToICPAssumption]      
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,ibnr.Period
     ,admn.AccountCode														as AccountCode
     ,Convert(Varchar(10), getdate(),112)																		-- YYYYMMDD of current date
     ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)		as Amount
     ,CASE WHEN ibnr.GrossIBNRChange_Total > 0 
			 THEN admn.CreditDebit 
			 ELSE admn.ContraCreditDebit 
			 END																	as CreditDebit                      
     ,'USD'																		as CurrencyCode					-- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00)										as ConverstionRate				-- This will always be 1 for IBNR
     ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)		as OtherAmount					-- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	 end																			as JournalType                                                                              
     ,admn.JournalSource													as JournalSource
    , RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as TransactionReference
    , RIGHT(Period,2) + '.' + 
	  RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ'			as Description
     ,ibnr.LegalEntity															as LegalEntity							-- Legal Entity is a key 
      ,'' as ANAL_T0							-- State Code
     ,ibnr.ANAL_T1																 as ANAL_T1							-- Business Type 
     ,Case when ibnr.ANAL_T2 = 'P1' 
			  then 'GEN' 
			  else ibnr.ANAL_T2	end										 as ANAL_T2							-- Line of Business
     ,cast(' ' as varchar(15))												 as ANAL_T3							-- not used 
      ,Case when cast(AccidentYear as varchar(04)) = substring(@Period,1,4)   then ' '
		       else cast(AccidentYear as varchar(04)) 
     End																		      as ANAL_T4							-- Accident Year
     ,Case when ibnr.CATCODE is null then ' ' else ibnr.CATCODE end as ANAL_T5						-- Catastrophe Code
     ,cast(' ' as varchar(15))	                                              as ANAL_T6							-- not used 
     -- ,ibnr.ANAL_T7															      as ANAL_T7							-- Branch 
	 ,branch.branchcode   as ANAL_T7							-- Branch 
     ,Case 
			When  ibnr.AssumedDirectFlag = '-9999' then ' '
			When  ibnr.AssumedDirectFlag is null then ' '
       		Else	 ibnr.AssumedDirectFlag 
       	end																		    AS ANAL_T8						--AssumedDirect                                            
      ,Case when (ANAL_T1 not in ('B', 'S')) then ' ' 
			  when aslob.aslobcode is null then ' ' 
					Else aslob.aslobcode								
       end																			    as ANAL_T9			                --aslob                                                  
       ,0																			    as SubjectToPooling	            --not needed Genius
       ,0																			    as SubjectToICP		            -- not needed for Genius           
       ,0																			    as SubjectToICPAssumption	-- not needed for US Business           
       ,null																			as DueDate							-- not needed Genius
       ,GETDATE()																	as DateAdded						-- Today	
	   ,admn.SourceSystem                                                     as SourceSystem					-- Genius
	   ,cast(' ' as varchar(75))                                                 as Policy_Number					-- not needed Genius
		FROM (SELECT Distinct Period, 
							PolicySource, 
							legalmap.SUNGLLegalEntityCode					as LegalEntity, 
							LegalEntity												as SourceLegalEntity,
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
						from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging 												-- Fact table
						  join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
						   on   legalmap.LegalEntityCode = LegalEntity 
						   and legalmap.branchcode = ANAL_T7
						   and legalmap.active = 1
						WHERE PolicySource = 'GENIUS' 
                        and PERIOD = @PERIOD
                        --and SUBSTRING(ANAL_T1,1,1) <>  'I'		-- Only include US Business (I == International)
						and USACompany = 1
                        and (GrossIBNRChange_Total <> 0)
                        ) ibnr														-- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT Distinct  
							    AT.AccountingTreatmentID, 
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
								cus.LegalEntity										as legalEntity,
								legal.LegalEntityCode								as SourceLegalEntity
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.Genius.LegalEntityMapSunGL legal						-- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt										-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment at													-- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Quarterly Gross IBNR'
								AND cus.LegalEntity NOT IN ('LSS','LSL','AHO', 'ASG') )  admn									--  AccountingTreatmentid = 37 
				ON ibnr.Legalentity = admn.LegalEntity		
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   
			--Left JOIN
			--		DM_DataStandard.Genius.LocationCodeMap st													-- Uses the Data Standard's State Mapping Tables
			--			ON ibnr.statecode = st.EDWLocationCode														-- Based on EDW's all cap State Name
			Left JOIN
				 DM_DataStandard.SunGL.ASLOBMap aslob															-- Uses the Data Standard's State Mapping Tables
						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode    
			Left Join ( select distinct  EdwBranchCode,    BranchCode	
						FROM DM_DataStandard.SunGL.BranchMap Where Active = 1) Branch 
						on ibnr.anal_T7 = branch.EDWBRANCHCODE 

If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Subledger_IBNR Quarterly Gross IBNR'   
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	        
-----------------------  Insert IBNR Gross Quarterly --Treatment ID 37 International Business No Lloyds and no AAO Data -----------------------------------------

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
           ,[SubjectToICP]
           ,[SubjectToICPAssumption]      
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,ibnr.Period
     ,admn.AccountCode														as AccountCode
     ,Convert(Varchar(10), getdate(),112)															-- YYYYMMDD of current date
     ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)		as Amount
     ,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit ELSE admn.ContraCreditDebit END as CreditDebit                      
     ,'USD'																		as CurrencyCode		-- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00)										as ConverstionRate	-- This will always be 1 for IBNR
     ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)		as OtherAmount		-- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	 end																			as JournalType                                                                              
     ,admn.JournalSource													as JournalSource
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as TransactionReference
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ' as Description
     ,ibnr.LegalEntity															as LegalEntity					-- Legal Entity is a key 
     ,cast(' ' as varchar(15))												as ANAL_T0						-- not used International
    -- ,cast(' ' as varchar(15))												as ANAL_T1						-- not used International 
			,CASE
						When ibnr.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
							cast(' ' as varchar(15))
						When ibnr.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
							ibnr.ANAL_T1
						When len(rtrim(ibnr.ANAL_T1)) = 3 AND SUBSTRING(ibnr.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
							ibnr.ANAL_T1
						When ibnr.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
						Else cast(' ' as varchar(15))
			end as ANAL_T1 
			     
     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' 
              else ibnr.ANAL_T2	end										as ANAL_T2						-- Line of Business
     ,cast(' ' as varchar(15))												as ANAL_T3						-- not used international 
      ,Case when cast(AccidentYear as varchar(04)) = substring(@Period,1,4)   then ' '
		       else cast(AccidentYear as varchar(04)) 
     End																		     as ANAL_T4						-- not used international
    ,Case when ibnr.CATCODE is null then ' ' else ibnr.CATCODE end as ANAL_T5				     -- Catastrophe Code
     ,cast(' ' as varchar(15)) as ANAL_T6						-- not used international 
     ,cast(' ' as varchar(15)) as ANAL_T7						-- not used international 
     ,CASE WHEN ibnr.LegalEntity NOT IN ('LSS' , 'ASP') THEN ''
	       WHEN ibnr.LegalEntity IN ('LSS' , 'ASP') AND OnShoreFlag = 'SIF' THEN 'SGTF'
		   WHEN ibnr.LegalEntity IN ('LSS' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
		   WHEN OnShoreFlag = 'Uncoded' THEN ''
		   ELSE COALESCE(OnShoreFlag,'')
	  END AS ANAL_T8
     --,cast(' ' as varchar(15))												 as ANAL_T8						-- not used international                                                        
     ,cast(' ' as varchar(15)) as ANAL_T9						-- not used international                                                           
     ,0 as SubjectToPooling				-- not used international
     ,0 as SubjectToICP					-- not used international           
     ,0 as SubjectToICPAssumption  -- not used international            
     ,null as DueDate                        -- not used international                                                        -- not used international
     ,GETDATE() as DateAdded
	 ,admn.SourceSystem as SourceSystem				--not used international
	 ,cast(' ' as varchar(75)) as Policy_Number               --not used international 
	 FROM (SELECT Distinct Period, 
							PolicySource, 
							legalmap.SUNGLLegalEntityCode as LegalEntity, 
							LegalEntity as SourceLegalEntity,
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
							PolicyYear,
							OnShoreFlag
						from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging 						-- Fact table
						  join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
						   on   legalmap.LegalEntityCode = LegalEntity 
						   and legalmap.branchcode = ANAL_T7
						   and legalmap.active = 1										
						WHERE PolicySource = 'GENIUS' 
                        and PERIOD = @PERIOD
                        --and SUBSTRING(ANAL_T1,1,1) = 'I'					-- Only include International (I == International)
						and USACompany <> 1
                        and (GrossIBNRChange_Total <> 0)                      -- This removes any $0 entries, we only process movements) AS  ibnr 
                        and LloydsFlag = 0) ibnr								
			JOIN (SELECT Distinct AT.AccountingTreatmentID, 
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
								cus.LegalEntity										as legalEntity,
								legal.LegalEntityCode	     						as SourceLegalEntity
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.Genius.LegalEntityMAPSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Quarterly Gross IBNR'
								AND cus.LegalEntity NOT IN ('LSS','LSL', 'AHO', 'ASG') )  admn --  AccountingTreatmentid = 37 
				ON ibnr.Legalentity = admn.LegalEntity		
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity  

		 

If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Subledger_IBNR Quarterly Gross IBNR'   
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 

-----------------------  Insert IBNR Gross Quarterly --Treatment ID 37 International Business Lloyds Data -----------------------------------------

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
           ,[SubjectToICP]
           ,[SubjectToICPAssumption]      
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,ibnr.Period
     ,admn.AccountCode														as AccountCode
     ,Convert(Varchar(10), getdate(),112)															-- YYYYMMDD of current date
     ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)		as Amount
     ,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit ELSE admn.ContraCreditDebit END as CreditDebit                      
     ,'USD'																		as CurrencyCode		-- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00)										as ConverstionRate	-- This will always be 1 for IBNR
     ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)		as OtherAmount		-- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	 end as JournalType                                                                              
     ,admn.JournalSource													as JournalSource
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as TransactionReference
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ' as Description
     ,ibnr.LegalEntity															as LegalEntity					-- Legal Entity is a key 
     ,cast(ibnr.PolicyYear as varchar(15)) as ANAL_T0
     ,CASE
		When ibnr.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
			cast(' ' as varchar(15))
		When ibnr.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
			ibnr.ANAL_T1
		When len(rtrim(ibnr.ANAL_T1)) = 3 AND SUBSTRING(ibnr.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
			ibnr.ANAL_T1
		When ibnr.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
		Else cast(' ' as varchar(15))
	  end as ANAL_T1 
			     
     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' 
              else ibnr.ANAL_T2	end as ANAL_T2						-- Line of Business
     ,cast(' ' as varchar(15)) as ANAL_T3						-- not used international 
      ,Case when cast(AccidentYear as varchar(04)) = substring(@Period,1,4)   then ' '
		       else cast(AccidentYear as varchar(04)) 
     End as ANAL_T4						
    ,Case when ibnr.CATCODE is null then ' ' else ibnr.CATCODE end as ANAL_T5				     -- Catastrophe Code
     ,cast(' ' as varchar(15)) as ANAL_T6						-- not used international 
     ,CASE WHEN ibnr.LegalEntity = 'LSL' THEN ibnr.ANAL_T7
           ELSE cast(' ' as varchar(15)) 
           END AS ANAL_T7						-- not used international 
     ,CASE WHEN ibnr.LegalEntity NOT IN ('LSS' , 'ASP') THEN ''
	       WHEN ibnr.LegalEntity IN ('LSS' , 'ASP') AND OnShoreFlag = 'SIF' THEN 'SGTF'
		   WHEN ibnr.LegalEntity IN ('LSS' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
		   WHEN OnShoreFlag = 'Uncoded' THEN ''
		   ELSE COALESCE(OnShoreFlag,'')
	 END AS ANAL_T8
     --,cast(OnShoreFlag as varchar(15)) as ANAL_T8						                                                    
     ,cast(PropCasFlag as varchar(15)) as ANAL_T9						                                                          
     ,0 as SubjectToPooling				-- not used international
     ,0																				 as SubjectToICP					-- not used international           
     ,0																				 as SubjectToICPAssumption  -- not used international            
     ,null																			 as DueDate                        -- not used international                                                        -- not used international
     ,GETDATE() as DateAdded
	 ,admn.SourceSystem                                                     as SourceSystem				--not used international
	 ,cast(' ' as varchar(75))                                                 as Policy_Number               --not used international 
	 FROM (SELECT Distinct Period, 
							PolicySource, 
							legalmap.SUNGLLegalEntityCode				  as LegalEntity, 
							LegalEntity											  as SourceLegalEntity,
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
							PolicyYear,
							OnShoreFlag,
							PropCasFlag
						from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging 						-- Fact table
						  join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
						   on   legalmap.LegalEntityCode = LegalEntity 
						   and legalmap.branchcode = ANAL_T7
						   and legalmap.active = 1										
						WHERE PolicySource = 'GENIUS' 
                        and PERIOD = @PERIOD
                        --and SUBSTRING(ANAL_T1,1,1) = 'I'			-- Only include International (I == International)
						and USACompany <> 1
                        and (GrossIBNRChange_Total <> 0)
                        and LloydsFlag = 1 
						  ) ibnr								
			JOIN (SELECT Distinct AT.AccountingTreatmentID, 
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
								cus.LegalEntity										as legalEntity,
								legal.LegalEntityCode	     						as SourceLegalEntity
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.Genius.LegalEntityMAPSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Quarterly Gross IBNR'
								AND cus.LegalEntity IN ('LSS','LSL') )  admn --  AccountingTreatmentid = 37 
				ON ibnr.Legalentity = admn.LegalEntity		
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   
		 

If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Subledger_IBNR Quarterly Gross IBNR'   
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	       	
		
-----------------------  Insert IBNR Gross Quarterly --Treatment ID 37 International Business AAO Data -----------------------------------------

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
           ,[SubjectToICP]
           ,[SubjectToICPAssumption]      
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,ibnr.Period
     ,admn.AccountCode														as AccountCode
     ,Convert(Varchar(10), getdate(),112)															-- YYYYMMDD of current date
    -- ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)		as Amount

	,Round( Case when ibnr.LegalEntity = 'AHO' Then ibnr.GrossIBNRChange_Total * admn.Multiplier/@ex_hkd
			when ibnr.LegalEntity = 'ASG' Then ibnr.GrossIBNRChange_Total * admn.Multiplier/@ex_sgd
	  Else  ibnr.GrossIBNRChange_Total * admn.Multiplier 	End ,2) as Amount

     ,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit ELSE admn.ContraCreditDebit END as CreditDebit                      
     ,'USD'																		as CurrencyCode		-- This will always be USD for IBNR
     ,null										as ConverstionRate	-- This will always be 1 for IBNR
     ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)		as OtherAmount		-- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	 end as JournalType                                                                              
     ,admn.JournalSource													as JournalSource
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as TransactionReference
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ' as Description
     ,ibnr.LegalEntity															as LegalEntity					-- Legal Entity is a key 
     ,cast(' ' as varchar(15)) as ANAL_T0
     ,CASE
		When ibnr.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
			cast(' ' as varchar(15))
		When ibnr.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
			ibnr.ANAL_T1
		When len(rtrim(ibnr.ANAL_T1)) = 3 AND SUBSTRING(ibnr.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
			ibnr.ANAL_T1
		When ibnr.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
		Else cast(' ' as varchar(15))
	  end as ANAL_T1 
			     
     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' 
              else ibnr.ANAL_T2	end as ANAL_T2						-- Line of Business
     ,cast(' ' as varchar(15)) as ANAL_T3						-- not used international 
      ,Case when cast(AccidentYear as varchar(04)) = substring(@Period,1,4)   then ' '
		       else cast(AccidentYear as varchar(04)) 
     End as ANAL_T4						
    ,Case when ibnr.CATCODE is null then ' ' else ibnr.CATCODE end as ANAL_T5				     -- Catastrophe Code
     ,cast(' ' as varchar(15)) as ANAL_T6						-- not used international
	 /* 
     ,CASE WHEN ibnr.LegalEntity = 'LSL' THEN ibnr.ANAL_T7
           ELSE cast(' ' as varchar(15)) 
           END AS ANAL_T7 -- not used international 
		   */
	, iSNULL( branch.branchcode ,ibnr.anal_T7 ) as ANAL_T7					
     ,CASE WHEN ibnr.LegalEntity NOT IN ('AHO' , 'ASG') THEN ''
	       WHEN ibnr.LegalEntity IN ('AHO' , 'ASG') AND OnShoreFlag = 'SIF' THEN 'SGTF'
		   WHEN ibnr.LegalEntity IN ('AHO' , 'ASG') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
		   WHEN OnShoreFlag = 'Uncoded' THEN ''
		   ELSE COALESCE(OnShoreFlag,'')
	 END AS ANAL_T8
     --,cast(OnShoreFlag as varchar(15)) as ANAL_T8						                                                    
     ,cast(PropCasFlag as varchar(15)) as ANAL_T9						                                                          
     ,0 as SubjectToPooling				-- not used international
     ,0																				 as SubjectToICP					-- not used international           
     ,0																				 as SubjectToICPAssumption  -- not used international            
     ,null																			 as DueDate                        -- not used international                                                        -- not used international
     ,GETDATE() as DateAdded
	 ,admn.SourceSystem                                                     as SourceSystem				--not used international
	 ,cast(' ' as varchar(75))                                                 as Policy_Number               --not used international 
	 FROM (SELECT Distinct Period, 
							PolicySource, 
							legalmap.SUNGLLegalEntityCode				  as LegalEntity, 
							LegalEntity											  as SourceLegalEntity,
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
							PolicyYear,
							OnShoreFlag,
							PropCasFlag
						from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging 						-- Fact table
						  join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
						   on   legalmap.LegalEntityCode = LegalEntity 
						   and legalmap.branchcode = ANAL_T7
						   and legalmap.active = 1										
						WHERE PolicySource = 'GENIUS' 
                        and PERIOD = @PERIOD
                        --and SUBSTRING(ANAL_T1,1,1) = 'I'			-- Only include International (I == International)
						and USACompany <> 1
                        and (GrossIBNRChange_Total <> 0)
                        and LloydsFlag = 0
						  ) ibnr								
			JOIN (SELECT Distinct AT.AccountingTreatmentID, 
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
								cus.LegalEntity										as legalEntity,
								legal.LegalEntityCode	     						as SourceLegalEntity
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.Genius.LegalEntityMAPSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Quarterly Gross IBNR'
								AND cus.LegalEntity IN ('AHO','ASG') )  admn --  AccountingTreatmentid = 37 
				ON ibnr.Legalentity = admn.LegalEntity		
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   
		 Left Join ( select distinct  EdwBranchCode,    BranchCode	
						FROM DM_DataStandard.SunGL.BranchMap Where Active = 1) Branch 
						on ibnr.anal_T7 = branch.EDWBRANCHCODE 

If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Subledger_IBNR Quarterly Gross IBNR'   
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	       		       
-------------------  Insert Quarterly Gross ALAE IBNR Payments - 64 US Business-------------------------------------
--COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.	
--COMMENT: Enabled back on 08-FEB-2012 as advised by Business to completely revamp STAT Data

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
           ,[SubjectToICP]
           ,[SubjectToICPAssumption]      
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,Period
     ,admn.AccountCode														as AccountCode
     ,Convert(Varchar(10), getdate(),112)													-- YYYYMMDD of current date
     ,Round(GROSS_ALAE_AMT * admn.Multiplier,2)					as Amount
     ,CASE WHEN GROSS_ALAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
     ,'USD'																		as CurrencyCode	-- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00) as ConverstionRate									-- This will always be 1 for IBNR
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
      /*,case when st.LocationCode = '-9999' then '  ' 
			  when st.LocationCode is null then ' ' 
			  else   st.LocationCode 
      end																						as ANAL_T0    -- State Code*/
      ,'  ' as ANAL_T0  -- T0 not required by business
     ,ibnr.ANAL_T1																			as ANAL_T1    -- Business Type 
     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end	as ANAL_T2    -- Line of Business
     ,cast(' ' as varchar(15))															as ANAL_T3    -- T3 not used 
      ,Case when cast(AccidentYear as varchar(04)) = substring(@Period,1,4)   then ' '
			    else cast(AccidentYear as varchar(04)) 
     End																						as ANAL_T4     -- Accident Year
     ,Case when ibnr.CATCODE is null then ' ' else ibnr.CATCODE end as ANAL_T5		-- Catastrophe Code
     ,cast(' ' as varchar(15))															as ANAL_T6     -- T6 not used 
     ,Case when (ANAL_T1 not in ('B', 'S')) then ' ' 
			else ibnr.ANAL_T7															
	 end																						as ANAL_T7     --Branch 
     ,Case 
			When  ibnr.AssumedDirectFlag = '-9999' then ' '
			When  ibnr.AssumedDirectFlag is null then ' '
       		Else	 ibnr.AssumedDirectFlag 
       	end																					AS ANAL_T8                                                            
      ,Case when aslob.aslobcode is null then ' ' 
			  Else aslob.aslobcode								
       end																						as ANAL_T9     
      ,0																						as SubjectToPooling
      ,0																						as SubjectToICP       -- not needed for US Business           
      ,0																						as SubjectToICPAssumption  -- not needed for US Business           
      ,null																						as DueDate				-- not Null
      ,GETDATE() as DateAdded
	  ,admn.SourceSystem																as SourceSystem     --  Genius 
	  ,cast(' ' as varchar(75))															as Policy_Number     -- not used 
	FROM (SELECT Distinct Period, 
							PolicySource, 
							legalmap.STATLegalEntityCode				as LegalEntity, 
							LegalEntity											as SourceLegalEntity,
							FinProdGroup										as Description, 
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
						 join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
						   on   legalmap.LegalEntityCode = LegalEntity 
						    and legalmap.branchcode = ANAL_T7
						   and legalmap.active = 1					
					WHERE PolicySource = 'GENIUS' 
                         and PERIOD = @PERIOD
                       -- and SUBSTRING(ANAL_T1,1,1) <> 'I'         --  US Business Only (I = International)  
					    and USACompany = 1 
                        and (GROSS_ALAE_AMT <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT Distinct AT.AccountingTreatmentID, 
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
								cus.LegalEntity										as LegalEntity,
								legal.LegalEntityCode								as SourceLegalEntity	
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.Genius.LegalEntityMapSUNGL legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.STATLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Quarterly Gross IBNR ALAE')  admn --  AccountingTreatmentid = 64 
				ON ibnr.Legalentity = admn.LegalEntity	
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
			--Left JOIN
			--		DM_DataStandard.Genius.LocationCodeMap st                                                      -- Uses the Data Standard's State Mapping Tables
			--			ON ibnr.statecode = st.EDWLocationCode                          -- Based on EDW's all cap State Name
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
--END COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.	



----------------------------------------  Insert Quarterly IBNR ALAE Payments - 38 US BUSINESS --------------------------------------
--COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.	
--COMMENT: Enabled back on 08-FEB-2012 as advised by Business to completely revamp STAT Data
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
           ,[SubjectToICP]
           ,[SubjectToICPAssumption]      
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,Period
     ,admn.AccountCode														as AccountCode
     ,Convert(Varchar(10), getdate(),112)													-- YYYYMMDD of current date
     ,Round(GROSS_ALAE_AMT * admn.Multiplier, 2)				as Amount
     ,CASE WHEN GROSS_ALAE_AMT > 0 THEN CreditDebit 
               ELSE ContraCreditDebit END								as CreditDebit                      
     ,'USD' as CurrencyCode																	-- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00)										as ConverstionRate	-- This will always be 1 for IBNR
     ,Round(Cast(GROSS_ALAE_AMT as decimal(19,2)) * admn.Multiplier, 2)					
																					as OtherAmount -- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	 end																			as JournalType                                                                                          
     ,admn.JournalSource
     , 'ALAE IBNR'   														    as TransactionReference
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ'  as Description
	  ,ibnr.LegalEntity															as LegalEntity   -- Legal Entity is a key field when creating the extract files, it determins the files name
      /*,case when st.LocationCode = '-9999'      then '  ' 
			  when st.LocationCode is null           then ' ' 
			  else st.LocationCode 
      end																			as ANAL_T0 -- State Code*/
     ,'  ' as ANAL_T0  -- T0 not required by business
     ,ibnr.ANAL_T1																as ANAL_T1  -- Business Type 
     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' 
			    else ibnr.ANAL_T2	  end										as ANAL_T2  -- Line of Business
     ,cast('  ' as varchar(15))												as ANAL_T3    -- T3 not used 
     ,Case when cast(AccidentYear as varchar(04)) = substring(@Period,1,4)   then ' '
		       else cast(AccidentYear as varchar(04)) 
     End																			as ANAL_T4     -- Accident Year
     ,Case when ibnr.CATCODE is null then ' ' else ibnr.CATCODE end as ANAL_T5						-- Catastrophe Code
     ,cast (' ' as varchar(15))												as ANAL_T6     -- T6 not used 
    -- ,ibnr.ANAL_T7															    as ANAL_T7 --Branch 
	 ,branch.branchcode   as ANAL_T7							-- Branch 
     ,Case 
			When  ibnr.AssumedDirectFlag = '-9999' then ' '
			When  ibnr.AssumedDirectFlag is null then ' '
       		Else	 ibnr.AssumedDirectFlag 
       	end																		AS ANAL_T8                                                            
      ,Case  when aslob.aslobcode is null then ' ' 
					Else aslob.aslobcode								
       end																			as ANAL_T9     
      ,0                      														as SubjectToPooling				-- not used international
      ,0																			as SubjectToICP					-- not used international           
      ,0																			as SubjectToICPAssumption  -- not used international            
      ,null																			as DueDate  -- not used
      ,GETDATE()																as DateAdded
	  ,admn.SourceSystem		                                           as SourceSystem
	  ,cast(' ' as varchar(75))                                             as Policy_Number  
	FROM (SELECT Distinct Period, 
							PolicySource, 
							legalmap.STATLegalEntityCode				as LegalEntity, 
							LegalEntity											as SourceLegalEntity,
							FinProdGroup										as Description, 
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
						 join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
						   on   legalmap.LegalEntityCode = LegalEntity 
						   and legalmap.branchcode = ANAL_T7       
						   and legalmap.active = 1
						  -- and SUBSTRING(ANAL_T1,1,1) <> 'I'                             --US Business only (I = International)
						  and USACompany = 1
			WHERE PolicySource = 'GENIUS' 
                        and PERIOD = @PERIOD
                        and (GROSS_ALAE_AMT <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT Distinct AT.AccountingTreatmentID, 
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
								legal.LegalEntityCode	as SourceLegalEntity		
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.Genius.LegalEntityMapSUNGL legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.STATLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Quarterly ALAE IBNR')  admn --  AccountingTreatmentid = 38 
				ON ibnr.Legalentity = admn.LegalEntity	
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity      
			--Left JOIN
			--		DM_DataStandard.Genius.LocationCodeMap st                                                      -- Uses the Data Standard's State Mapping Tables
			--			ON ibnr.statecode = st.EDWLocationCode                          -- Based on EDW's all cap State Name
			Left JOIN
				 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode    
			Left Join ( select distinct  EdwBranchCode,    BranchCode	
						FROM DM_DataStandard.SunGL.BranchMap Where Active = 1) Branch 
						on ibnr.anal_T7 = branch.EDWBRANCHCODE  
If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Subledger_IBNR Quarterly ALAE IBNR'   
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      
--END COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.	
	      	      

 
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
           ,[SubjectToICP]
           ,[SubjectToICPAssumption]       
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,Period
     ,admn.AccountCode															as AccountCode
     ,Convert(Varchar(10), getdate(),112)											-- YYYYMMDD of current date
     ,Round(CededIBNRChange_Total * admn.Multiplier, 2)				as Amount
     ,CASE WHEN CededIBNRChange_Total > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
     ,'USD' as CurrencyCode															-- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00) as ConverstionRate						-- This will always be 1 for IBNR
     ,Round(Cast(CededIBNRChange_Total as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	  end																					as JournalType                                                                              
     ,admn.JournalSource
      ,'CEDE IBNR'   																	as TransactionReference
     ,RIGHT(Period,2) + '.' + 
      RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ'					as Description
      ,ibnr.LegalEntity as LegalEntity																-- Legal Entity is a key field when creating the extract files, it determins the files name
     ,'' as ANAL_T0 -- State Code
     ,ibnr.ANAL_T1																		as ANAL_T1  -- Business Type 
     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
     ,cast(' ' as varchar(15))														as ANAL_T3                                                                              -- T3 not used 
     ,Case when cast(AccidentYear as varchar(04)) = substring(@Period,1,4)   then ' '
		       else cast(AccidentYear as varchar(04)) 
     End																					as ANAL_T4     -- Accident Year
    ,Case when ibnr.CATCODE is null then ' ' else ibnr.CATCODE end   as ANAL_T5	-- Catastrophe Code
     ,cast(' ' as varchar(15))														as ANAL_T6    -- T6 not used 
    -- ,ibnr.ANAL_T7	 																	as ANAL_T7 --Branch 
	  ,branch.branchcode   as ANAL_T7							-- Branch 
     ,Case 
			When  ibnr.AssumedDirectFlag = '-9999' then ' '
			When  ibnr.AssumedDirectFlag is null then ' '
       		Else	 ibnr.AssumedDirectFlag 
       	end																				AS ANAL_T8                                                            
      ,Case when aslob.aslobcode is null then ' ' 
					Else aslob.aslobcode								
       end																					as ANAL_T9     
     ,0                      																as SubjectToPooling				-- not used international
     ,0																						as SubjectToICP					-- not used international           
     ,0																						as SubjectToICPAssumption  -- not used international            
     ,null																				    as DueDate      -- not used
     ,GETDATE() as DateAdded
     ,admn.SourceSystem														    as SourceSystem
	 ,cast(' ' as varchar(75))														as Policy_Number     
	FROM (SELECT Distinct Period, 
							PolicySource, 
							legalmap.SUNGLLegalEntityCode						as LegalEntity, 
							LegalEntity													as SourceLegalEntity,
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
								  join  [DM_DataStandard].[Genius].[LegalEntityMapSUNGL] legalmap
						   on   legalmap.LegalEntityCode = LegalEntity 
						   and legalmap.branchcode = ANAL_T7
						   and legalmap.active = 1
						   --and SUBSTRING(ANAL_T1,1,1) <> 'I'									-- US Business (I == International)
						   and USACompany = 1
			WHERE PolicySource = 'GENIUS' 
                        and PERIOD = @PERIOD
                        and (CededIBNRChange_Total <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT Distinct AT.AccountingTreatmentID, 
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
								cus.LegalEntity										as LegalEntity,
								legal.LegalEntityCode							   as SourceLegalEntity		
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.Genius.LegalEntityMapSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Quarterly Ceded IBNR'
								AND cus.LegalEntity NOT IN ('LSS','LSL','AHO','ASG') )  admn --  AccountingTreatmentid = 39 
				ON ibnr.Legalentity = admn.LegalEntity	
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
			--Left JOIN
			--		DM_DataStandard.Genius.LocationCodeMap st                                                      -- Uses the Data Standard's State Mapping Tables
			--			ON ibnr.statecode = st.EDWlocationCode                          -- Based on EDW's all cap State Name
			Left JOIN
				 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
						 ON ibnr.TransactionASLOB = aslob.edwASLOBCode   
			Left Join ( select distinct  EdwBranchCode,    BranchCode	
						FROM DM_DataStandard.SunGL.BranchMap Where Active = 1) Branch 
						on ibnr.anal_T7 = branch.EDWBRANCHCODE   
    

If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Subledger_IBNR Quarterly Ceded IBNR'  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      

---
 
--------------------------- Insert Quarterly CEDED IBNR Payments --- 39 Intl Business No Lloyds Data and No AWA and No AAO Data ----------------------------------------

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
           ,[SubjectToICP]
           ,[SubjectToICPAssumption]      
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,Period
     ,admn.AccountCode															as AccountCode
     ,Convert(Varchar(10), getdate(),112)										-- YYYYMMDD of current date
     ,Round(CededIBNRChange_Total * admn.Multiplier, 2)				as Amount
     ,CASE WHEN CededIBNRChange_Total > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
     ,'USD' as CurrencyCode														-- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00) as ConverstionRate					-- This will always be 1 for IBNR
     ,Round(Cast(CededIBNRChange_Total as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	  end																					 as JournalType                                                                              
     ,admn.JournalSource
      ,'CEDE IBNR'   																	 as TransactionReference
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ'  as Description
      ,ibnr.LegalEntity																	  as LegalEntity	-- Legal Entity is a key field when creating the extract files, it determins the files name
     ,cast(' ' as varchar(15))														  as ANAL_T0 -- not needed international
     --,cast(' ' as varchar(15))														  as ANAL_T1  -- not needed international 
			,CASE
						When ibnr.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
							cast(' ' as varchar(15))
						When ibnr.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
							ibnr.ANAL_T1
						When len(rtrim(ibnr.ANAL_T1)) = 3 AND SUBSTRING(ibnr.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
							ibnr.ANAL_T1
						When ibnr.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
						Else cast(' ' as varchar(15))
			end as ANAL_T1      
     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
     ,cast(' ' as varchar(15))														  as ANAL_T3  -- not needed international                                                                            -- T3 not used 
    ,Case when cast(AccidentYear as varchar(04)) = substring(@Period,1,4)   then ' '
		       else cast(AccidentYear as varchar(04)) 
     End																					  as ANAL_T4     -- Accident Year
     ,Case when ibnr.CATCODE is null then ' ' else ibnr.CATCODE end    as ANAL_T5	  -- Catastrophe Code
     ,cast(' ' as varchar(15))														  as ANAL_T6    -- not needed 
     ,cast(' ' as varchar(15))														  as ANAL_T7    -- not needed 
     ,CASE WHEN ibnr.LegalEntity NOT IN ('ALB' , 'ASP') THEN ''
	       WHEN ibnr.LegalEntity IN ('ALB' , 'ASP') AND OnShoreFlag = 'SIF' THEN 'SGTF'
		   WHEN ibnr.LegalEntity IN ('ALB' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
		   WHEN OnShoreFlag = 'Uncoded' THEN ''
		   ELSE COALESCE(OnShoreFlag,'')
	  END AS ANAL_T8
     --,cast(' ' as varchar(15))														  as ANAL_T8    -- not needed                                                        
     ,cast(' ' as varchar(15))														  as ANAL_T9    -- not needed 
     ,0                      																  as SubjectToPooling				-- not used international
     ,0																				          as SubjectToICP					-- not used international           
     ,0																				          as SubjectToICPAssumption  -- not used international            
     ,null																					  as DueDate           
     ,GETDATE()																		  as DateAdded
     ,admn.SourceSystem															  as SourceSystem
	 ,cast(' ' as varchar(75))                                                         as Policy_Number  
	FROM (SELECT Distinct Period, 
							PolicySource, 
							legalmap.SUNGLLegalEntityCode                         as LegalEntity, 
							LegalEntity                                                    as SourceLegalEntity,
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
							PolicyYear,
							OnShoreFlag
						from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging 		-- Fact table
						 join  [DM_DataStandard].[Genius].[LegalEntityMapSUNGL] legalmap
						   on   legalmap.LegalEntityCode = LegalEntity 
						   and legalmap.branchcode = ANAL_T7
						   and legalmap.active = 1
						  -- and SUBSTRING(ANAL_T1,1,1) = 'I'                                       -- I = International
						  and USACompany <> 1
			WHERE PolicySource = 'GENIUS' 
                        and PERIOD = @PERIOD
                        and (CededIBNRChange_Total <> 0)
                        and LloydsFlag = 0
                        ) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT Distinct AT.AccountingTreatmentID, 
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
								legal.LegalEntityCode	as SourceLegalEntity		
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.Genius.LegalEntityMapSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Quarterly Ceded IBNR'
								AND cus.LegalEntity NOT IN ('LSS','AWA','LSL','AHO', 'ASG') )  admn --  AccountingTreatmentid = 39 
				ON ibnr.Legalentity = admn.LegalEntity	
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
		
    

If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Subledger_IBNR Quarterly Ceded IBNR'  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 

--------------------------- Insert Quarterly CEDED IBNR Payments --- 39 Intl Business AWA Data ----------------------------------------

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
           ,[SubjectToICP]
           ,[SubjectToICPAssumption]      
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,Period
     ,admn.AccountCode															as AccountCode
     ,Convert(Varchar(10), getdate(),112)										-- YYYYMMDD of current date
     ,Round(CededIBNRChange_Total * admn.Multiplier, 2) as Amount
     ,CASE WHEN CededIBNRChange_Total > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
     ,'USD' as CurrencyCode														-- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00) as ConverstionRate					-- This will always be 1 for IBNR
     ,Round(Cast(CededIBNRChange_Total as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	  end as JournalType                                                                              
     ,admn.JournalSource
      ,'CEDE IBNR' as TransactionReference
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ'  as Description
      ,ibnr.LegalEntity as LegalEntity	-- Legal Entity is a key field when creating the extract files, it determins the files name
     ,cast(' ' as varchar(15)) as ANAL_T0 -- not needed international
 	 ,CASE
						When ibnr.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
							cast(' ' as varchar(15))
						When ibnr.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
							ibnr.ANAL_T1
						When len(rtrim(ibnr.ANAL_T1)) = 3 AND SUBSTRING(ibnr.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
							ibnr.ANAL_T1
						When ibnr.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
						Else cast(' ' as varchar(15))
			end as ANAL_T1      
     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2 end as ANAL_T2  -- Line of Business
     ,cast(' ' as varchar(15)) as ANAL_T3  -- not needed international                                                                            -- T3 not used 
    ,Case when cast(AccidentYear as varchar(04)) = substring(@Period,1,4)   then ' '
		       else cast(AccidentYear as varchar(04)) 
     End as ANAL_T4     -- Accident Year
     ,cast(' ' as varchar(15)) as ANAL_T5	 
     ,cast(' ' as varchar(15)) as ANAL_T6    -- not needed 
     --,cast(ibnr.ANAL_T7 as varchar(15)) as ANAL_T7  
	 ,cast(branch.branchcode  as varchar(15))  as ANAL_T7							-- Branch   
     ,CASE WHEN ibnr.LegalEntity NOT IN ('ALB' , 'ASP') THEN ''
	       WHEN ibnr.LegalEntity IN ('ALB' , 'ASP') AND OnShoreFlag = 'SIF' THEN 'SGTF'
		   WHEN ibnr.LegalEntity IN ('ALB' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
		   WHEN OnShoreFlag = 'Uncoded' THEN ''
		   ELSE COALESCE(OnShoreFlag,'')
	  END AS ANAL_T8
     ,cast(' ' as varchar(15)) as ANAL_T9    -- not needed 
     ,0 as SubjectToPooling				-- not used international
     ,0 as SubjectToICP					-- not used international           
     ,0 as SubjectToICPAssumption  -- not used international            
     ,null as DueDate           
     ,GETDATE() as DateAdded
     ,admn.SourceSystem as SourceSystem
	 ,cast(' ' as varchar(75)) as Policy_Number  
	FROM (
				SELECT Distinct Period, 
							PolicySource, 
							legalmap.SUNGLLegalEntityCode as LegalEntity, 
							LegalEntity as SourceLegalEntity,
							Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							BM.BranchCode as ANAL_T7, 
							GrossIBNRChange_Total,  
							CededIBNRChange_Total, 
							CATCODE,
							PolicyYear,
							OnShoreFlag
				from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging 		-- Fact table
				join  [DM_DataStandard].[Genius].[LegalEntityMapSUNGL] legalmap
					on   legalmap.LegalEntityCode = LegalEntity 
					and legalmap.branchcode = ANAL_T7
					and legalmap.active = 1
				Join (Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
					on BM.EdwBranchCode = ANAL_T7						   
				WHERE PolicySource = 'GENIUS' 
					--and SUBSTRING(ANAL_T1,1,1) = 'I'   -- I = International
					and USACompany <> 1
					and PERIOD = @PERIOD
					and (CededIBNRChange_Total <> 0)  -- This removes any $0 entries, we only process movements
					AND legalmap.SUNGLLegalEntityCode = 'AWA'  
					and LloydsFlag = 0
		 ) ibnr
						          
		INNER JOIN (
							SELECT Distinct AT.AccountingTreatmentID, 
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
								legal.LegalEntityCode	as SourceLegalEntity		
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.Genius.LegalEntityMapSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Quarterly Ceded IBNR'
								AND cus.LegalEntity = 'AWA' 
						)  admn --  AccountingTreatmentid = 39 
				ON ibnr.Legalentity = admn.LegalEntity	
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
		Left Join ( select distinct  EdwBranchCode,    BranchCode	
						FROM DM_DataStandard.SunGL.BranchMap Where Active = 1) Branch 
						on ibnr.anal_T7 = branch.EDWBRANCHCODE  
 
    

If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Subledger_IBNR Quarterly Ceded IBNR'  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
 
--------------------------- Insert Quarterly CEDED IBNR Payments --- 39 Intl Business Lloyds Data ----------------------------------------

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
           ,[SubjectToICP]
           ,[SubjectToICPAssumption]      
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,Period
     ,admn.AccountCode															as AccountCode
     ,Convert(Varchar(10), getdate(),112)										-- YYYYMMDD of current date
     ,Round(CededIBNRChange_Total * admn.Multiplier, 2)				as Amount
     ,CASE WHEN CededIBNRChange_Total > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
     ,'USD' as CurrencyCode														-- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00) as ConverstionRate					-- This will always be 1 for IBNR
     ,Round(Cast(CededIBNRChange_Total as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	  end																					 as JournalType                                                                              
     ,admn.JournalSource
      ,'CEDE IBNR'   																	 as TransactionReference
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ'  as Description
      ,ibnr.LegalEntity																	  as LegalEntity	-- Legal Entity is a key field when creating the extract files, it determins the files name
     ,CAST(CASE WHEN ibnr.LegalEntity = 'AWA' THEN ''
			       ELSE  cast(PolicyYear as varchar(15)) 
				   END AS VARCHAR(15)) AS ANAL_T0
    ,CASE
		When ibnr.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
			cast(' ' as varchar(15))
		When ibnr.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
			ibnr.ANAL_T1
		When len(rtrim(ibnr.ANAL_T1)) = 3 AND SUBSTRING(ibnr.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
			ibnr.ANAL_T1
		When ibnr.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
		Else cast(' ' as varchar(15))
	  end as ANAL_T1      
     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2 end as ANAL_T2  -- Line of Business
     ,cast(' ' as varchar(15)) as ANAL_T3  -- not needed international T3 not used 
    ,Case when cast(AccidentYear as varchar(04)) = substring(@Period,1,4)   then ' '
		       else cast(AccidentYear as varchar(04)) 
     End as ANAL_T4     -- Accident Year
     ,Case WHEN ibnr.LegalEntity = 'AWA' THEN ''
	       when ibnr.CATCODE is null then ' ' 
		   else ibnr.CATCODE 
		   end as ANAL_T5	  -- Catastrophe Code
     ,cast(' ' as varchar(15)) as ANAL_T6    -- not needed 
     ,CAST(CASE WHEN ibnr.LegalEntity IN ('AWA','LSL') THEN branch.branchcode 
			       ELSE '' 
				   END AS VARCHAR(15)) AS ANAL_T7 
     ,CASE WHEN ibnr.LegalEntity NOT IN ('LSS' , 'ASP') THEN ''
	       WHEN ibnr.LegalEntity IN ('LSS' , 'ASP') AND OnShoreFlag = 'SIF' THEN 'SGTF'
           WHEN ibnr.LegalEntity IN ('LSS' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
		   WHEN OnShoreFlag = 'Uncoded' THEN ''
	       ELSE COALESCE(OnShoreFlag,'')
      END AS ANAL_T8
     --,cast(OnShoreFlag as varchar(15)) AS ANAL_T8  
	  ,CAST(CASE WHEN ibnr.LegalEntity = 'AWA' THEN  '' 
			       ELSE PropCasFlag 
				   END AS VARCHAR(15)) AS ANAL_T9   
     ,0 as SubjectToPooling				-- not used international
     ,0 as SubjectToICP					-- not used international           
     ,0 as SubjectToICPAssumption  -- not used international            
     ,null as DueDate           
     ,GETDATE() as DateAdded
     ,admn.SourceSystem as SourceSystem
	 ,cast(' ' as varchar(75)) as Policy_Number  
	FROM (SELECT Distinct Period, 
							PolicySource, 
							legalmap.SUNGLLegalEntityCode                         as LegalEntity, 
							LegalEntity                                                    as SourceLegalEntity,
							Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							BM.BranchCode as ANAL_T7, 
							GrossIBNRChange_Total,  
							CededIBNRChange_Total, 
							CATCODE,
							PolicyYear,
							OnShoreFlag,
							PropCasFlag
						from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging 		-- Fact table
						inner join  [DM_DataStandard].[Genius].[LegalEntityMapSUNGL] legalmap
						   on   legalmap.LegalEntityCode = LegalEntity 
						   and legalmap.branchcode = ANAL_T7
						   and legalmap.active = 1
						inner join (Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
							on BM.EdwBranchCode = ANAL_T7	
						   
			WHERE PolicySource = 'GENIUS' 
                        and PERIOD = @PERIOD
						--and SUBSTRING(ANAL_T1,1,1) = 'I'  -- I = International
						and USACompany <> 1
                        and (CededIBNRChange_Total <> 0)  
                        and LloydsFlag = 1
						 ) ibnr           
			JOIN (SELECT Distinct AT.AccountingTreatmentID, 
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
								legal.LegalEntityCode	as SourceLegalEntity		
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.Genius.LegalEntityMapSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Quarterly Ceded IBNR'
								AND cus.LegalEntity IN ('AWA','LSS','LSL') )  admn --  AccountingTreatmentid = 39 
				ON ibnr.Legalentity = admn.LegalEntity	
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
			Left Join ( select distinct  EdwBranchCode,    BranchCode	
						FROM DM_DataStandard.SunGL.BranchMap Where Active = 1) Branch 
						on ibnr.anal_T7 = branch.EDWBRANCHCODE  
    

If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Subledger_IBNR Quarterly Ceded IBNR'  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      


--------------------------- Insert Quarterly CEDED IBNR Payments --- 39 Intl Business AAO  Data ----------------------------------------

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
           ,[SubjectToICP]
           ,[SubjectToICPAssumption]      
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,Period
     ,admn.AccountCode															as AccountCode
     ,Convert(Varchar(10), getdate(),112)										-- YYYYMMDD of current date
    -- ,Round(CededIBNRChange_Total * admn.Multiplier, 2)				as Amount
	,Round( Case when ibnr.LegalEntity = 'AHO' Then ibnr.CededIBNRChange_Total * admn.Multiplier/@ex_hkd
			     when ibnr.LegalEntity = 'ASG' Then ibnr.CededIBNRChange_Total * admn.Multiplier/@ex_sgd
            Else  ibnr.CededIBNRChange_Total * admn.Multiplier 	End ,2) as Amount
     ,CASE WHEN CededIBNRChange_Total > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
     ,'USD' as CurrencyCode														-- This will always be USD for IBNR
     ,null AS ConverstionRate					-- This will always be 1 for IBNR
     ,Round(Cast(CededIBNRChange_Total as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	  end																					 as JournalType                                                                              
     ,admn.JournalSource
      ,'CEDE IBNR'   																	 as TransactionReference
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ'  as Description
      ,ibnr.LegalEntity																	  as LegalEntity	-- Legal Entity is a key field when creating the extract files, it determins the files name
     ,cast(' ' as varchar(15))AS ANAL_T0
    ,CASE
		When ibnr.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
			cast(' ' as varchar(15))
		When ibnr.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
			ibnr.ANAL_T1
		When len(rtrim(ibnr.ANAL_T1)) = 3 AND SUBSTRING(ibnr.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
			ibnr.ANAL_T1
		When ibnr.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
		Else cast(' ' as varchar(15))
	  end as ANAL_T1      
     ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2 end as ANAL_T2  -- Line of Business
     ,cast(' ' as varchar(15)) as ANAL_T3  -- not needed international T3 not used 
    ,Case when cast(AccidentYear as varchar(04)) = substring(@Period,1,4)   then ' '
		       else cast(AccidentYear as varchar(04)) 
     End as ANAL_T4     -- Accident Year
     ,Case WHEN ibnr.LegalEntity = 'AWA' THEN ''
	       when ibnr.CATCODE is null then ' ' 
		   else ibnr.CATCODE 
		   end as ANAL_T5	  -- Catastrophe Code
     ,cast(' ' as varchar(15)) as ANAL_T6    -- not needed 
	 /*
     ,CAST(CASE WHEN ibnr.LegalEntity IN ('AWA','LSL') THEN branch.branchcode 
			       ELSE '' 
				   END AS VARCHAR(15)) AS ANAL_T7 
	*/
	,  iSNULL( branch.branchcode ,ibnr.anal_T7 ) as ANAL_T7
     ,CASE WHEN ibnr.LegalEntity NOT IN ('AHO' , 'ASG') THEN ''
	       WHEN ibnr.LegalEntity IN ('AHO' , 'ASG') AND OnShoreFlag = 'SIF' THEN 'SGTF'
           WHEN ibnr.LegalEntity IN ('AHO' , 'ASG') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
		   WHEN OnShoreFlag = 'Uncoded' THEN ''
	       ELSE COALESCE(OnShoreFlag,'')
      END AS ANAL_T8
     --,cast(OnShoreFlag as varchar(15)) AS ANAL_T8  
	  ,CAST(CASE WHEN ibnr.LegalEntity = 'AWA' THEN  '' 
			       ELSE PropCasFlag 
				   END AS VARCHAR(15)) AS ANAL_T9   
	 
     ,0 as SubjectToPooling				-- not used international
     ,0 as SubjectToICP					-- not used international           
     ,0 as SubjectToICPAssumption  -- not used international            
     ,null as DueDate           
     ,GETDATE() as DateAdded
     ,admn.SourceSystem as SourceSystem
	 ,cast(' ' as varchar(75)) as Policy_Number  
	FROM (SELECT Distinct Period, 
							PolicySource, 
							legalmap.SUNGLLegalEntityCode                         as LegalEntity, 
							LegalEntity                                                    as SourceLegalEntity,
							Description, 
							ANAL_T1, 
							ANAL_T2, 
							AccidentYear, 
							AssumedDirectFlag, 
							StateCode, 
							TransactionASLOB, 
							BM.BranchCode as ANAL_T7, 
							GrossIBNRChange_Total,  
							CededIBNRChange_Total, 
							CATCODE,
							PolicyYear,
							OnShoreFlag,
							PropCasFlag
						from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging 		-- Fact table
						inner join  [DM_DataStandard].[Genius].[LegalEntityMapSUNGL] legalmap
						   on   legalmap.LegalEntityCode = LegalEntity 
						   and legalmap.branchcode = ANAL_T7
						   and legalmap.active = 1
						inner join (Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
							on BM.EdwBranchCode = ANAL_T7	
						   
			WHERE PolicySource = 'GENIUS' 
                        and PERIOD = @PERIOD
						--and SUBSTRING(ANAL_T1,1,1) = 'I'  -- I = International
						and USACompany <> 1
                        and (CededIBNRChange_Total <> 0)  
                        and LloydsFlag = 0
						 ) ibnr           
			JOIN (SELECT Distinct AT.AccountingTreatmentID, 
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
								legal.LegalEntityCode	as SourceLegalEntity		
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.Genius.LegalEntityMapSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Quarterly Ceded IBNR'
								AND cus.LegalEntity IN ('AHO','ASG') )  admn --  AccountingTreatmentid = 39 
				ON ibnr.Legalentity = admn.LegalEntity	
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
			Left Join ( select distinct  EdwBranchCode,    BranchCode	
						FROM DM_DataStandard.SunGL.BranchMap Where Active = 1) Branch 
						on ibnr.anal_T7 = branch.EDWBRANCHCODE  
    

If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Subledger_IBNR Quarterly Ceded IBNR'  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      
		      
	      
 ---------------------  Insert Quarterly CEDED IBNR Payments --- 63 US Business ----------------------------------------
--END COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.	
--COMMENT: Enabled back on 08-FEB-2012 as advised by Business to completely revamp STAT Data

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
           ,[SubjectToICP]
           ,[SubjectToICPAssumption]      
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,Period
     ,admn.AccountCode															as AccountCode
     ,Convert(Varchar(10), getdate(),112)															-- YYYYMMDD of current date
     ,Round(CEDED_ALAE_AMT * admn.Multiplier, 2)						as Amount
     ,CASE WHEN CEDED_ALAE_AMT  > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
     ,'USD' as CurrencyCode																			-- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00) as ConverstionRate										-- This will always be 1 for IBNR
     ,Round(Cast(CEDED_ALAE_AMT as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	 end																					as JournalType                                                                        
     ,admn.JournalSource
     ,'CEDE ALAE'        																as TransactionReference
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ'   as Description
      ,ibnr.LegalEntity as LegalEntity                                             -- Legal Entity is a key field when creating the extract files, it determins the files name
   /*,case 	when st.LocationCode = '-9999' then '  ' 
			when st.LocationCode is null then ' ' 
			else st.LocationCode 
      end																					as ANAL_T0 -- State Code*/
      ,'  ' as ANAL_T0  -- T0 not required by business
     ,ibnr.ANAL_T1																		as ANAL_T1  -- Business Type 
    ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
     ,cast(' ' as varchar(15))													as ANAL_T3   -- T3 not used 
     ,Case when cast(AccidentYear as varchar(04)) = substring(@Period,1,4)   then ' '
			   else cast(AccidentYear as varchar(04)) 
     End																				as ANAL_T4    -- Accident Year
     ,Case when ibnr.CATCODE is null then ' ' else ibnr.CATCODE end as ANAL_T5	-- Catastrophe Code
     ,cast(' ' as varchar(15))													as ANAL_T6    --T6 not used 
     ,ibnr.ANAL_T7		     														as ANAL_T7 --Branch 
     /*,Case 
			When  ibnr.AssumedDirectFlag = '-9999' then ' '
			When  ibnr.AssumedDirectFlag is null then ' '
       		Else	 ibnr.AssumedDirectFlag 
       	end																		AS ANAL_T8*/
       ,'  ' as ANAL_T8  -- T8 not required by business        	                                                          
      ,Case  when aslob.aslobcode is null then ' ' 
					Else aslob.aslobcode								
       end																			as ANAL_T9     
     ,0                      														as SubjectToPooling				-- not used international
     ,0																				as SubjectToICP					-- not used international           
     ,0																				as SubjectToICPAssumption  -- not used international   
     ,NULL                                                                        as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
     ,GETDATE()                                                                as DateAdded
	 ,admn.SourceSystem                                                    as SourceSystem
	 ,cast(' ' as varchar(75))                                                as Policy_Number  
FROM (SELECT Distinct Period, 
							PolicySource, 
							legalmap.STATLegalEntityCode					as LegalEntity, 
							LegalEntity												as SourceLegalEntity,
							FinProdGroup											as Description, 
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
								  join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
						   on   legalmap.LegalEntityCode = LegalEntity
						   and legalmap.branchcode = ANAL_T7 
						   and legalmap.active = 1
						  -- and SUBSTRING(ANAL_T1,1,1) <> 'I'                           -- International Business 
						  and  USACompany = 1
		WHERE PolicySource = 'GENIUS' 
                        and PERIOD = @PERIOD
                        and (CEDED_ALAE_AMT <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT Distinct AT.AccountingTreatmentID, 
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
								cus.LegalEntity												as LegalEntity,
								legal.LegalEntityCode										as SourceLegalEntity		
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.Genius.LegalEntityMapSUNGL legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.STATLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Quarterly Ceded IBNR ALAE')  admn --  AccountingTreatmentid = 63 
				ON ibnr.Legalentity = admn.LegalEntity	
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
			--Left JOIN
			--		DM_DataStandard.Genius.LocationCodeMap st                                                      -- Uses the Data Standard's State Mapping Tables
			--			ON ibnr.statecode = st.EDWLocationCode                          -- Based on EDW's all cap State Name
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
--END COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.	

 ----------------- Insert Quarterly CEDED ALAE IBNR Payments ----- 65 US Business --------------------------------------

--COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.	
--COMMENT: Enabled back on 08-FEB-2012 as advised by Business to completely revamp STAT Data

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
           ,[SubjectToICP]
           ,[SubjectToICPAssumption]      
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] ) 
 SELECT 
     admn.AccountingTreatmentID
     ,ibnr.Period
     ,admn.AccountCode															as AccountCode
     ,Convert(Varchar(10), getdate(),112)														-- YYYYMMDD of current date
     ,Round(CEDED_ALAE_AMT * admn.Multiplier, 2)						as Amount
     ,CASE WHEN CEDED_ALAE_AMT  > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
     ,'USD' as CurrencyCode																		-- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00)											as ConverstionRate -- This will always be 1 for IBNR
     ,Round(Cast(CEDED_ALAE_AMT as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	 end																				as JournalType                                                                       
     ,admn.JournalSource
     ,'CEDE ALAE'        															as TransactionReference
     ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR ACTUARIAL ADJ'   as Description
     ,admn.LegalEntity															as LegalEntity                                        -- Legal Entity is a key field when creating the extract files, it determins the files name
    /*,case when st.LocationCode = '-9999' then '  ' 
			when st.LocationCode is null then ' ' 
			  else st.LocationCode 
      end																				as ANAL_T0 -- State Code*/
       ,'  ' as ANAL_T0  -- T0 not required by business
     ,ibnr.ANAL_T1																	as ANAL_T1  -- Business Type 
   ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
   ,cast(' ' as varchar(15))														as ANAL_T3    -- T3 not used 
   ,Case when cast(AccidentYear as varchar(04)) = substring(@Period,1,4)   then ' '
		       else cast(AccidentYear as varchar(04)) 
     End																				as ANAL_T4     -- Accident Year
    ,Case when ibnr.CATCODE is null then ' ' else ibnr.CATCODE end as ANAL_T5	-- Catastrophe Code
    ,cast(' ' as varchar(15))													as ANAL_T6     -- T6 not used 
    ,ibnr.ANAL_T7					     											as ANAL_T7 --Branch 
    /*,Case 
			When  ibnr.AssumedDirectFlag = '-9999' then ' '
			When  ibnr.AssumedDirectFlag is null then ' '
       		Else	 ibnr.AssumedDirectFlag 
       	end																			AS ANAL_T8*/ 
       ,'  ' as ANAL_T8  -- T8 not required by business        	                                                           
      ,Case when aslob.aslobcode is null then ' ' 
					Else aslob.aslobcode								
       end	  																			as ANAL_T9     
     ,0            																		as SubjectToPooling				-- not used international
     ,0  																				as SubjectToICP					-- not used international           
     ,0	    																			as SubjectToICPAssumption  -- not used international   
     ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
     ,GETDATE() as DateAdded
	 ,admn.SourceSystem														as SourceSystem
	 ,cast(' ' as varchar(75))                                                   as Policy_Number  
FROM (SELECT Distinct Period, 
							PolicySource, 
							legalmap.STATLegalEntityCode				as LegalEntity, 
							LegalEntity											as SourceLegalEntity,
							FinProdGroup										as Description, 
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
						  join  [DM_DataStandard].[Genius].[LegalEntityMapSUNGL] legalmap
						   on   legalmap.LegalEntityCode = LegalEntity 
						   and legalmap.branchcode = ANAL_T7 
						   and legalmap.active = 1
						  -- and SUBSTRING(ANAL_T1,1,1)   <> 'I'                         -- US Business Only (I == International)  
						  and USACompany = 1
			WHERE PolicySource = 'GENIUS' 
                        and PERIOD = @PERIOD
                        and (CEDED_ALAE_AMT <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT Distinct AT.AccountingTreatmentID, 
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
								cus.LegalEntity											as LegalEntity,
								legal.LegalEntityCode								as SourceLegalEntity		
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.Genius.LegalEntityMapSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
									ON legal.STATLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Quarterly Ceded ALAE')  admn --  AccountingTreatmentid = 65 
				ON ibnr.Legalentity = admn.LegalEntity		
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity      
			--Left JOIN
			--		DM_DataStandard.Genius.LocationCodeMap st                                                      -- Uses the Data Standard's State Mapping Tables
			--			ON ibnr.statecode = st.EDWLocationCode                          -- Based on EDW's all cap State Name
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
--END COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.	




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
	   	   
---------------------------------------------------------------------------------------------------------------------------------------------	  	  
------------------------------------------  Insert Quarterly  Cat Cover  --- US Business -------------------------------------------------------------------
   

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
--           ,[SubjectToICP]
--           ,[SubjectToICPAssumption]       
--           ,[DueDate]
--           ,[DateAdded]
--           ,[SourceSystem]
--           ,[Policy_Number] ) 
-- SELECT 
--      admn.AccountingTreatmentID
--     ,Period
--     ,admn.AccountCode													as AccountCode
--     ,Convert(Varchar(10), getdate(),112)  						as TransactionDate
--     ,Round(Amount * admn.Multiplier, 2)							as Amount
--     ,CASE WHEN Amount > 0 
--				 THEN CreditDebit ELSE ContraCreditDebit 
--	  END																		as CreditDebit                      
--     ,'USD'																	as CurrencyCode		-- This will always be USD for IBNR
--     ,CONVERT(decimal(10,8),1.00)									as ConverstionRate	-- This will always be 1 for IBNR
--     ,Round(Amount * admn.Multiplier, 2)							as OtherAmount		-- Same as above, no need to calculate currency exchange
--     ,admn.JournalType                                                  as JournalType                             
--     ,admn.JournalSource												as JournalSource
--     ,admn.TransactionReference  									as TransactionReference				
--     ,'ActuarialAdj' +  Substring(Period,6,2) + '.' + substring(Period,3,2) as Description 
--     ,ibnr.BranchCode														as LegalEntity   -- Legal Entity is a key field when creating the extract files, it determins the files name
--     ,Cast(' ' as varchar(15))                                           as ANAL_T0 --  not used
--     ,Sun_T1_Code														as ANAL_T1  -- Business Type 
--     ,Case when Sun_T2_Code = 'P1' then 'GEN'  Else Sun_T2_Code End																		as ANAL_T2  -- Line of Business
--     ,cast(' ' as varchar(15))											as ANAL_T3   -- T3 not used 
--     ,case when ibnr.AccidentYear is null then ' '  else ibnr.AccidentYear end 
--																				as ANAL_T4   -- Accident Year
--     ,Case when ibnr.CatCode is null then ' '  else ibnr.CatCode end	
--																				 as ANAL_T5   -- T5 not used
--     ,cast(' ' as varchar(15))											 as ANAL_T6   -- T6 not used 
--     ,ibnr.branch 															as ANAL_T7   --Branch 
--     ,case when ibnr.AssumedDIrectFlag is null then ' ' else ibnr.branch  	end										
--																				as ANAL_T8                                                           
--     ,case when ibnr.ASLOB is null then ' ' else ibnr.ASLOB end 															
--																				as ANAL_T9     
--      ,0                         												as SubjectToPooling				-- not used international
--     ,0																			as SubjectToICP					-- not used international           
--     ,0																			as SubjectToICPAssumption  -- not used international    
--	 ,null																		as DueDate  -- We don't use Due Date for Premium, will use it for claims
--     ,GETDATE()															as DateAdded	       
--	 ,admn.SourceSystem                                               as SourceSystem
--	 ,cast(' ' as varchar(75))                                           as Policy_Number  
--FROM (SELECT Distinct  substring(ADJPeriod,1,4) + '0' + substring(ADJPeriod,6,2)                        
--																				as Period, 
--					legalmap.SUNGLLegalEntityCode					as LegalEntity, 
--					Company												as SourceLegalEntity,
--					AccidentYear,
--					PolicySource,
--					a.branch,
--					a.branchsubcode                                     as BranchCode,
--					CatCode,
--					StateCode,
--					AssumedDIrectFlag,
--					Amount													 as Amount,
--					ASLOB						                             as ASLOB ,
--					Sun_T1_Code,																							-- UA Business Type
--					Sun_T2_Code
--			from IBNR.dbo.stg_ADJ_Cat_Cover a																	-- Fact table	
--					  join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
--						   on   legalmap.SUNGLLegalEntityCode = a.BranchCode
--						   and legalmap.BranchCode = a.branchsubcode
--						   and legalmap.active = 1
--						   and Sun_T1_Code <> 'I'																		-- US Business Only 		
--			WHERE Amount <> 0 
--			    and PolicySource = 'GENIUS'
--			    and Branch =  'US' 
--                        and substring(ADJPeriod,1,4) + '0' + substring(ADJPeriod,6,2) = @PERIOD
--                      ) ibnr           
--			JOIN (SELECT Distinct AT.AccountingTreatmentID, 
--								cnt.AccountCode, 
--								cnt.Multiplier, 
--								cnt.CreditDebit, 
--								cnt.ContraCreditDebit,
--								'USD' AS CONVERSIONCODE, 
--								1.00 AS CONVERSIONRATE, 
--								cus.JournalType, 
--								cus.JournalTypeYE, 
--								cus.JournalSource, 
--								cus.SourceSystem,
--								cnt.SunGardAccountCode,
--								cus.TransactionReference,
--								cus.LegalEntity								as LegalEntity,
--								legal.LegalEntityCode						as SourceLegalEntity		
--							FROM  admin.AccountingTreatmentCustomizations cus
--							inner join DM_DataStandard.Genius.LegalEntityMapSunGL legal                -- Map Legal Entity Codes between EDW & SunGL
--									ON legal.SUNGLLegalEntityCode = cus.LegalEntity  	
--							Inner Join  admin.AccountingTreatmentControl cnt						          -- Load our accounting treatment
--									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
--									and    cnt.LegalEntity = cus.LegalEntity   
--							inner join  admin.AccountingTreatment at                                           -- Accounting Treatment
--									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
--							where  at.SubjectArea     = 'IBNR'
--								AND cus.SourceSystem = 'GENIUS'	
--								AND at.Treatment = 'CAT COVER')  admn --  AccountingTreatmentid = 76
--	ON ibnr.LegalEntity = admn.LegalEntity		 
----	and ibnr.Company = admn.SourceLegalEntity     
		
------------------------------------------  Insert Quarterly  Cat Cover  --- International Business -------------------------------------------------------------------
   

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
--           ,[SubjectToICP]
--           ,[SubjectToICPAssumption]       
--           ,[DueDate]
--           ,[DateAdded]
--           ,[SourceSystem]
--           ,[Policy_Number] ) 
-- SELECT 
--      admn.AccountingTreatmentID
--     ,Period
--     ,admn.AccountCode													as AccountCode
--     ,Convert(Varchar(10), getdate(),112)  						as TransactionDate
--     ,Round(Amount * admn.Multiplier, 2)							as Amount
--     ,CASE WHEN Amount > 0 
--				 THEN CreditDebit ELSE ContraCreditDebit 
--	  END																		as CreditDebit                      
--     ,'USD'																	as CurrencyCode		-- This will always be USD for IBNR
--     ,CONVERT(decimal(10,8),1.00)									as ConverstionRate	-- This will always be 1 for IBNR
--     ,Round(Amount * admn.Multiplier, 2)							as OtherAmount		-- Same as above, no need to calculate currency exchange
--     ,admn.JournalType                                                  as JournalType                             
--     ,admn.JournalSource												as JournalSource
--     ,admn.TransactionReference  									as TransactionReference				
--     ,'ActuarialAdj' +  Substring(Period,6,2) + '.' + substring(Period,3,2) as Description 
--     ,ibnr.BranchCode														as LegalEntity   -- Legal Entity is a key field when creating the extract files, it determins the files name
--     ,Cast(' ' as varchar(15))                                           as ANAL_T0 --  not used
--     ,Sun_T1_Code														as ANAL_T1  -- Business Type 
--     ,Case when Sun_T2_Code = 'P1' then 'GEN'  Else Sun_T2_Code End																		as ANAL_T2  -- Line of Business
--     ,cast(' ' as varchar(15))											as ANAL_T3   -- T3 not used 
--     ,case when ibnr.AccidentYear is null then ' '  else ibnr.AccidentYear end 
--																				as ANAL_T4   -- Accident Year
--     ,Case when ibnr.CatCode is null then ' '  else ibnr.CatCode end	
--																				 as ANAL_T5   -- T5 not used
--     ,cast(' ' as varchar(15))											 as ANAL_T6   -- T6 not used 
--     ,ibnr.branch 															as ANAL_T7   --Branch 
--     ,case when ibnr.AssumedDIrectFlag is null then ' ' else ibnr.branch  	end										
--																				as ANAL_T8                                                           
--     ,case when ibnr.ASLOB is null then ' ' else ibnr.ASLOB end 															
--																				as ANAL_T9     
--     ,0                         												as SubjectToPooling				-- not used international
--     ,0																			as SubjectToICP					-- not used international           
--     ,0																			as SubjectToICPAssumption  -- not used international    
--	 ,null																		as DueDate  -- We don't use Due Date for Premium, will use it for claims
--     ,GETDATE()															as DateAdded	       
--	 ,admn.SourceSystem                                               as SourceSystem
--	 ,cast(' ' as varchar(75))                                           as Policy_Number  
--     FROM (SELECT Distinct  substring(ADJPeriod,1,4) + '0' + substring(ADJPeriod,6,2)                        
--																				as Period, 
--					legalmap.SUNGLLegalEntityCode					as LegalEntity, 
--					Company												as SourceLegalEntity,
--					AccidentYear,
--					PolicySource,
--					a.branch,
--					a.branchcode                                         as BranchCode,
--					CatCode,
--					StateCode,
--					AssumedDIrectFlag,
--					Amount													 as Amount,
--					ASLOB						                             as ASLOB ,
--					Sun_T1_Code,																							-- UA Business Type
--					Sun_T2_Code
--			from IBNR.dbo.stg_ADJ_Cat_Cover a																	-- Fact table	
--					  join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
--						   on   legalmap.SUNGLLegalEntityCode = Upper(a.BranchCode)
--						  -- and legalmap.BranchCode = upper(a.branch)
--						   and legalmap.active = 1
--			WHERE Amount <> 0 
--			    and PolicySource = 'GENIUS'
--			    and Branch <>  'US' 
--                and substring(ADJPeriod,1,4) + '0' + substring(ADJPeriod,6,2) = @PERIOD
--                      ) ibnr           
--			JOIN (SELECT Distinct AT.AccountingTreatmentID, 
--								cnt.AccountCode, 
--								cnt.Multiplier, 
--								cnt.CreditDebit, 
--								cnt.ContraCreditDebit,
--								'USD' AS CONVERSIONCODE, 
--								1.00 AS CONVERSIONRATE, 
--								cus.JournalType, 
--								cus.JournalTypeYE, 
--								cus.JournalSource, 
--								cus.SourceSystem,
--								cnt.SunGardAccountCode,
--								cus.TransactionReference,
--								cus.LegalEntity								as LegalEntity,
--								legal.LegalEntityCode						as SourceLegalEntity		
--							FROM  admin.AccountingTreatmentCustomizations cus
--							inner join DM_DataStandard.Genius.LegalEntityMapSunGL legal                -- Map Legal Entity Codes between EDW & SunGL
--									ON legal.SUNGLLegalEntityCode = cus.LegalEntity  	
--							Inner Join  admin.AccountingTreatmentControl cnt						          -- Load our accounting treatment
--									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
--									and    cnt.LegalEntity = cus.LegalEntity   
--							inner join  admin.AccountingTreatment at                                           -- Accounting Treatment
--									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
--							where  at.SubjectArea     = 'IBNR'
--								AND cus.SourceSystem = 'GENIUS'	
--								AND at.Treatment = 'CAT COVER')  admn --  AccountingTreatmentid = 76
--	ON ibnr.LegalEntity = admn.LegalEntity		 
----	and ibnr.Company = admn.SourceLegalEntity     		
		
--If @@Error <> 0 
--      Begin 
--  		Set @ErrorMessage =  'Insert Failed dbo.SunGL.usp_Subledger_IBNR Quarterly Cat Cover '  
--		Set @ErrorSeverity = 16
--		Set @ErrorState = 1	
--		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
--end 	      
	   	  	   
-------------------------------------------------------------------------------------------------------------------------------------------	  	  
	        
 End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch




