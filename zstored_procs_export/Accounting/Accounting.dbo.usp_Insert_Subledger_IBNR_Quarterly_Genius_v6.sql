-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_IBNR_Quarterly_Genius_v6



CREATE  PROCEDURE  [dbo].[usp_Insert_Subledger_IBNR_Quarterly_Genius_v6]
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
**     10/31/2015   RP                        SUN6 Changes incorporated in code.L-codes/MBU columns added.
**********************************************************************************/

Begin Try 

Declare @ErrorMessage varchar(2000)
		  ,@ErrorSeverity 	int 
		  ,@ErrorState	    int
		  ,@Accounting_Period datetime
		  
Set @ErrorMessage =  '  '  
Set @ErrorSeverity = 0
Set @ErrorState = 0	 

-----------------------  Insert IBNR Gross Quarterly --Treatment ID 37  -----------------------------------------

INSERT INTO [Accounting].[dbo].[SubLedger_v6]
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
           ,[L_01]
		   ,[L_02]
           ,[L_03]
           ,[L_04]
           ,[L_05]
           ,[L_06]
           ,[L_07]
           ,[L_08]
           ,[L_09]
           ,[L_10]
           ,[SubjectToPooling] 
           ,[SubjectToICP]
           ,[SubjectToICPAssumption]      
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number]
           ,[ReportingAmount_3]
           ,[ReportingAmount_4]
           ,[GeneralDesc]
            ) 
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
     ,ibnr.OrigCurCode					-- Original Currency Code
      ,NULL										as ConverstionRate				-- This will always be 1 for IBNR
     ,Round( ibnr.GrossIBNRChange_Total_OrigCur * admn.Multiplier,2)		as OtherAmount					-- other amount will be calculated based on currency exchange rate for the period.
     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	 end																			as JournalType                                                                              
     ,admn.JournalSource	as JournalSource
	 
	 ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							CASE admn.AccountCode
								When '20301' THEN '20125'
								When '50901' THEN '50125'
							END
							Else  'IBNR'
					  End as TransactionReference
					  ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							ibnr.Description 
							Else  'Quarterly Gross - IBNR '
					  End as Description
		  

 ,ibnr.mbu as LegalEntity             
 ,L01 as [L_01]
 ,L02 as [L_02]
 ,L03 as [L_03]
 ,L04 as [L_04]
 ,L05 as [L_05]
 ,L06 as [L_06]
 ,L07 as [L_07]
 ,L08 as [L_08]
 ,L09 as [L_09]
 ,L10 as [L_10] 
 ,0 as SubjectToPooling	            --not needed Genius
 ,0	 as SubjectToICP		            -- not needed for Genius           
 ,0	as SubjectToICPAssumption	-- not needed for US Business           
 ,null   as DueDate							-- not needed Genius
 ,GETDATE() as DateAdded						-- Today	
 ,admn.SourceSystem  as SourceSystem					-- Genius
 ,cast(' ' as varchar(75))   as Policy_Number					-- not needed Genius
 ,NULL AS [ReportingAmount_3]
 ,NULL AS [ReportingAmount_4]
 ,GD1 AS [GeneralDesc]    
									   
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
							GrossIBNRChange_Total_OrigCur, 
							CATCODE,
							PolicyYear,
							origcurcode,
							IBNR.dbo.IBNR_Quarterly_SunGL_Staging.mbu,
							isnull(L01,'') L01,
							isnull(L02,'') L02,
							isnull(L03,'') L03,
							isnull(L04,'') L04,
							isnull(L05,'') L05,
							isnull(L06,'') L06,
							isnull(L07,'') L07,
							isnull(L08,'') L08,
							isnull(L09,'') L09,
							isnull(L10,'') L10,
							isnull(GD1,'') GD1 
						from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging 												-- Fact table
						  join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
						   on   legalmap.LegalEntityCode = LegalEntity 
						   and legalmap.branchcode = ANAL_T7
						   and legalmap.active = 1
						WHERE PolicySource = 'GENIUS' 
                        and PERIOD = @PERIOD
                       -- and SUBSTRING(ANAL_T1,1,1) <>  'I'		-- Only include US Business (I == International)
						--and USACompany = 1
                        and (GrossIBNRChange_Total <> 0 OR GrossIBNRChange_Total_ORIGCUR <> 0 )
                        ) ibnr														-- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT Distinct  
							    AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								cus.JournalType, 
								cus.JournalTypeYE, 
								cus.JournalSource, 
								cus.SourceSystem,
								cnt.SunGardAccountCode,
								cus.LegalEntity	as legalEntity
							FROM  admin.AccountingTreatmentCustomizations_v6 cus
							--inner join DM_DataStandard.Genius.LegalEntityMapSunGL legal						-- Map Legal Entity Codes between EDW & SunGL
								---	ON legal.SUNGLLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl_v6 cnt										-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									----and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment_v6 at													-- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Quarterly Gross IBNR'
								--AND cus.LegalEntity <> 'LYC'
							)  admn									--  AccountingTreatmentid = 37 
				ON ibnr.mbu collate database_default = admn.LegalEntity collate database_default		
				--and ibnr.SourceLegalEntity = admn.SourceLegalEntity   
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
	        

-------------------  Insert Quarterly Gross ALAE IBNR Payments - 64 US Business-------------------------------------
--COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.	
--COMMENT: Enabled back on 08-FEB-2012 as advised by Business to completely revamp STAT Data

INSERT INTO [Accounting].[dbo].[SubLedger_v6]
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
            ,[L_01]
  ,[L_02]
  ,[L_03]
  ,[L_04]
  ,[L_05]
  ,[L_06]
  ,[L_07]
  ,[L_08]
  ,[L_09]
  ,[L_10]
  ,[ReportingAmount_3]
  ,[ReportingAmount_4]
  ,[GeneralDesc]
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
     ,ibnr.OrigCurCode					-- Original Currency Code
	 ,NULL										as ConverstionRate				-- This will always be 1 for IBNR
      ,Round([GROSS_ALAE_AMT_OrigCur] * admn.Multiplier,2)		as OtherAmount					-- other amount will be calculated based on currency
	  ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	  end																			as JournalType                                                                                
     ,admn.JournalSource
,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							CASE admn.AccountCode
								When '20301' THEN '20125'
								When '50901' THEN '50125'
							END
							Else  'IBNR'
					  End as TransactionReference
					  ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							ibnr.Description 
							Else  'Quarterly Gross IBNR ALAE - IBNR '
					  End as Description
		  ,ibnr.mbu as LegalEntity             
 ,L01 as [L_01]
 ,L02 as [L_02]
 ,L03 as [L_03]
 ,L04 as [L_04]
 ,L05 as [L_05]
 ,L06 as [L_06]
 ,L07 as [L_07]
 ,L08 as [L_08]
 ,L09 as [L_09]
 ,L10 as [L_10] 
 ,NULL AS [ReportingAmount_3]
 ,NULL AS [ReportingAmount_4]
 ,GD1 AS [GeneralDesc]    
  
      ,0 as SubjectToPooling
      ,0	as SubjectToICP       -- not needed for US Business           
      ,0	as SubjectToICPAssumption  -- not needed for US Business           
      ,null	as DueDate				-- not Null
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
                           [GROSS_ALAE_AMT_OrigCur],
							--CEDED_ALAE_AMT, 
							CATCODE,
							PolicyYear,
							OrigCurCode,
							IBNR.dbo.ALAE_Quarterly_SunGL_Staging.mbu,
							isnull(L01,'') L01,
							isnull(L02,'') L02,
							isnull(L03,'') L03,
							isnull(L04,'') L04,
							isnull(L05,'') L05,
							isnull(L06,'') L06,
							isnull(L07,'') L07,
							isnull(L08,'') L08,
							isnull(L09,'') L09,
							isnull(L10,'') L10,
							isnull(GD1,'') GD1 
						from   IBNR.dbo.ALAE_Quarterly_SunGL_Staging 		-- Fact table
						 join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
						   on   legalmap.LegalEntityCode = LegalEntity 
						    and legalmap.branchcode = ANAL_T7
						   and legalmap.active = 1					
					WHERE PolicySource = 'GENIUS' 
                         and PERIOD = @PERIOD
                       -- and SUBSTRING(ANAL_T1,1,1) <> 'I'         --  US Business Only (I = International)  
					    and USACompany = 1 
                        and (GROSS_ALAE_AMT <> 0 OR GROSS_ALAE_AMT_ORIGCUR <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT Distinct AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								cus.JournalType, 
								cus.JournalTypeYE, 
								cus.JournalSource, 
								cus.SourceSystem,
								cnt.SunGardAccountCode,
								cus.LegalEntity										as LegalEntity
							FROM  admin.AccountingTreatmentCustomizations_v6 cus
							--inner join DM_DataStandard.Genius.LegalEntityMapSUNGL legal              -- Map Legal Entity Codes between EDW & SunGL
								--	ON legal.STATLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl_v6 cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									--and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment_v6 at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Quarterly Gross IBNR ALAE')  admn --  AccountingTreatmentid = 64 
				ON ibnr.mbu collate database_default = admn.LegalEntity	collate database_default

				--and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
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
INSERT INTO [Accounting].[dbo].[SubLedger_v6]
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
          ,[L_01]
  ,[L_02]
  ,[L_03]
  ,[L_04]
  ,[L_05]
  ,[L_06]
  ,[L_07]
  ,[L_08]
  ,[L_09]
  ,[L_10]
  ,[ReportingAmount_3]
  ,[ReportingAmount_4]
  ,[GeneralDesc]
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
    ,ibnr.OrigCurCode					-- Original Currency Code
    ,NULL										as ConverstionRate				-- This will always be 1 for IBNR
    ,Round([GROSS_ALAE_AMT_OrigCur] * admn.Multiplier,2)		as OtherAmount					-- other amount will be calculated based on currency

     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	 end																			as JournalType                                                                                          
     ,admn.JournalSource as journalsource
	 ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							CASE admn.AccountCode
								When '20352' THEN '21125'
								When '50952' THEN '51125'
							END
							Else  'IBNR'
					  End as TransactionReference
					  ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							ibnr.Description 
							Else  'Quarterly Gross IBNR ALAE - IBNR '
					  End as Description
		  
		  

 ,ibnr.mbu as LegalEntity             
 ,L01 as [L_01]
 ,L02 as [L_02]
 ,L03 as [L_03]
 ,L04 as [L_04]
 ,L05 as [L_05]
 ,L06 as [L_06]
 ,L07 as [L_07]
 ,L08 as [L_08]
 ,L09 as [L_09]
 ,L10 as [L_10] 
 ,NULL AS [ReportingAmount_3]
 ,NULL AS [ReportingAmount_4]
 ,GD1 AS [GeneralDesc]    
        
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
							[GROSS_ALAE_AMT_OrigCur] ,
							--CEDED_ALAE_AMT, 
							CATCODE,
							PolicyYear,
							origcurcode,
							IBNR.dbo.ALAE_Quarterly_SunGL_Staging.mbu,
							isnull(L01,'') L01,
							isnull(L02,'') L02,
							isnull(L03,'') L03,
							isnull(L04,'') L04,
							isnull(L05,'') L05,
							isnull(L06,'') L06,
							isnull(L07,'') L07,
							isnull(L08,'') L08,
							isnull(L09,'') L09,
							isnull(L10,'') L10,
							isnull(GD1,'') GD1 
						from   IBNR.dbo.ALAE_Quarterly_SunGL_Staging 		-- Fact table
						 join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
						   on   legalmap.LegalEntityCode = LegalEntity 
						   and legalmap.branchcode = ANAL_T7       
						   and legalmap.active = 1
						  -- and SUBSTRING(ANAL_T1,1,1) <> 'I'                             --US Business only (I = International)
						  and USACompany = 1
			WHERE PolicySource = 'GENIUS' 
                        and PERIOD = @PERIOD
                        and (GROSS_ALAE_AMT <> 0 OR GROSS_ALAE_AMT_OrigCur <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT Distinct AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								cus.JournalType, 
								cus.JournalTypeYE, 
								cus.JournalSource, 
								cus.SourceSystem,
								cnt.SunGardAccountCode,
								cus.LegalEntity as LegalEntity	
							FROM  admin.AccountingTreatmentCustomizations_v6 cus
							--inner join DM_DataStandard.Genius.LegalEntityMapSUNGL legal              -- Map Legal Entity Codes between EDW & SunGL
								---	ON legal.STATLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl_v6 cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									--and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment_v6 at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Quarterly ALAE IBNR')  admn --  AccountingTreatmentid = 38 
				ON ibnr.mbu collate database_default = admn.LegalEntity	collate database_default
				--and ibnr.SourceLegalEntity = admn.SourceLegalEntity      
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

INSERT INTO [Accounting].[dbo].[SubLedger_v6]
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
           ,[L_01]
  ,[L_02]
  ,[L_03]
  ,[L_04]
  ,[L_05]
  ,[L_06]
  ,[L_07]
  ,[L_08]
  ,[L_09]
  ,[L_10]
  ,[ReportingAmount_3]
  ,[ReportingAmount_4]
  ,[GeneralDesc]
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
    ,ibnr.OrigCurCode					-- Original Currency Code
   ,NULL										as ConverstionRate				-- This will always be 1 for IBNR
   ,Round(CededIBNRChange_Total_Origcur * admn.Multiplier,2)		as OtherAmount					-- other amount will be calculated based on currency
   ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	  end																					as JournalType                                                                              
     ,admn.JournalSource
	 ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							CASE admn.AccountCode
								When '14801' THEN '20335'
								When '51101' THEN '50335'
							END
							Else  'IBNR'
					  End as TransactionReference
					  ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							ibnr.Description 
							Else  'Quarterly Ceded - IBNR'
							end as description
							
	,ibnr.mbu as LegalEntity             
 ,L01 as [L_01]
 ,L02 as [L_02]
 ,L03 as [L_03]
 ,L04 as [L_04]
 ,L05 as [L_05]
 ,L06 as [L_06]
 ,L07 as [L_07]
 ,L08 as [L_08]
 ,L09 as [L_09]
 ,L10 as [L_10] 
 ,NULL AS [ReportingAmount_3]
 ,NULL AS [ReportingAmount_4]
 ,GD1 AS [GeneralDesc]    
,0  as SubjectToPooling				-- not used international
     ,0 as SubjectToICP					-- not used international           
     ,0	 as SubjectToICPAssumption  -- not used international            
     ,null  as DueDate      -- not used
     ,GETDATE() as DateAdded
     ,admn.SourceSystem   as SourceSystem
	 ,cast(' ' as varchar(75)) as Policy_Number     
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
							--GrossIBNRChange_Total,  
							CededIBNRChange_Total, 
							CededIBNRChange_Total_OrigCur,
							CATCODE,
							PolicyYear,
							origcurcode,
							IBNR.dbo.IBNR_Quarterly_SunGL_Staging.mbu,
							isnull(L01,'') L01,
							isnull(L02,'') L02,
							isnull(L03,'') L03,
							isnull(L04,'') L04,
							isnull(L05,'') L05,
							isnull(L06,'') L06,
							isnull(L07,'') L07,
							isnull(L08,'') L08,
							isnull(L09,'') L09,
							isnull(L10,'') L10,
							isnull(GD1,'') GD1 
						from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging 		-- Fact table
								  join  [DM_DataStandard].[Genius].[LegalEntityMapSUNGL] legalmap
						   on   legalmap.LegalEntityCode = LegalEntity 
						   and legalmap.branchcode = ANAL_T7
						   and legalmap.active = 1
						   --and SUBSTRING(ANAL_T1,1,1) <> 'I'									-- US Business (I == International)
						   --and USACompany = 1
			WHERE PolicySource = 'GENIUS' 
                        and PERIOD = @PERIOD
                        and (CededIBNRChange_Total <> 0 OR CededIBNRChange_Total_ORIGCUR <> 0 )) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT Distinct AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								cus.JournalType, 
								cus.JournalTypeYE, 
								cus.JournalSource, 
								cus.SourceSystem,
								cnt.SunGardAccountCode,
								cus.LegalEntity										as LegalEntity	
							FROM  admin.AccountingTreatmentCustomizations_v6 cus
							--inner join DM_DataStandard.Genius.LegalEntityMapSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
								--	ON legal.SUNGLLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl_v6 cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
							--		and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment_v6 at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Quarterly Ceded IBNR' ) admn
							---	AND cus.LegalEntity NOT IN ('LSS','LSL') )  admn --  AccountingTreatmentid = 39 
				ON ibnr.mbu collate database_default = admn.LegalEntity	collate database_default
				--and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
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


 ---------------------  Insert Quarterly CEDED IBNR Payments --- 63 US Business ----------------------------------------
--END COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.	
--COMMENT: Enabled back on 08-FEB-2012 as advised by Business to completely revamp STAT Data

INSERT INTO [Accounting].[dbo].[SubLedger_v6]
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
           ,[L_01]
  ,[L_02]
  ,[L_03]
  ,[L_04]
  ,[L_05]
  ,[L_06]
  ,[L_07]
  ,[L_08]
  ,[L_09]
  ,[L_10]
  ,[ReportingAmount_3]
  ,[ReportingAmount_4]
  ,[GeneralDesc]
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
     ,ibnr.OrigCurCode					-- Original Currency Code
	 ,NULL										as ConverstionRate				-- This will always be 1 for IBNR
     ,Round(CEDED_ALAE_AMT_Origcur * admn.Multiplier,2)		as OtherAmount					-- other amount will be calculated based on currency
	 ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	 end																					as JournalType                                                                        
     ,admn.JournalSource

	 ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							CASE admn.AccountCode
								When '14801' THEN '20125'
								When '51101' THEN '50125'
							END
							Else  'IBNR'
					  End as TransactionReference
					  ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							ibnr.Description 
							Else  'Quarterly Ceded ALAE - IBNR '

 
					  End as Description

		  
		  

 ,ibnr.mbu as LegalEntity             
 ,L01 as [L_01]
 ,L02 as [L_02]
 ,L03 as [L_03]
 ,L04 as [L_04]
 ,L05 as [L_05]
 ,L06 as [L_06]
 ,L07 as [L_07]
 ,L08 as [L_08]
 ,L09 as [L_09]
 ,L10 as [L_10] 
 ,NULL AS [ReportingAmount_3]
 ,NULL AS [ReportingAmount_4]
 ,GD1 AS [GeneralDesc]    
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
							--GROSS_ALAE_AMT,  
							CEDED_ALAE_AMT, 
							CEDED_ALAE_AMT_origcur,
							CATCODE,
							PolicyYear,
							OrigCurCode,
							IBNR.dbo.ALAE_Quarterly_SunGL_Staging.mbu,
							isnull(L01,'') L01,
							isnull(L02,'') L02,
							isnull(L03,'') L03,
							isnull(L04,'') L04,
							isnull(L05,'') L05,
							isnull(L06,'') L06,
							isnull(L07,'') L07,
							isnull(L08,'') L08,
							isnull(L09,'') L09,
							isnull(L10,'') L10,
							isnull(GD1,'') GD1 
						from   IBNR.dbo.ALAE_Quarterly_SunGL_Staging 		-- Fact table
								  join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
						   on   legalmap.LegalEntityCode = LegalEntity
						   and legalmap.branchcode = ANAL_T7 
						   and legalmap.active = 1
						  -- and SUBSTRING(ANAL_T1,1,1) <> 'I'                           -- International Business 
						  and  USACompany = 1
		WHERE PolicySource = 'GENIUS' 
                        and PERIOD = @PERIOD
                        and (CEDED_ALAE_AMT <> 0 OR CEDED_ALAE_AMT_ORIGCUR <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT Distinct AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								cus.JournalType, 
								cus.JournalTypeYE, 
								cus.JournalSource,
								cus.SourceSystem, 
								cnt.SunGardAccountCode,
								cus.LegalEntity												as LegalEntity		
							FROM  admin.AccountingTreatmentCustomizations_v6 cus
							--inner join DM_DataStandard.Genius.LegalEntityMapSUNGL legal              -- Map Legal Entity Codes between EDW & SunGL
								---	ON legal.STATLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl_v6 cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									--and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment_v6 at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Quarterly Ceded IBNR ALAE')  admn --  AccountingTreatmentid = 63 
				ON ibnr.mbu collate database_default = admn.LegalEntity	collate database_default
				--and ibnr.SourceLegalEntity = admn.SourceLegalEntity   
				
					   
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

INSERT INTO [Accounting].[dbo].[SubLedger_v6]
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
           ,[L_01]
  ,[L_02]
  ,[L_03]
  ,[L_04]
  ,[L_05]
  ,[L_06]
  ,[L_07]
  ,[L_08]
  ,[L_09]
  ,[L_10]
  ,[ReportingAmount_3]
  ,[ReportingAmount_4]
  ,[GeneralDesc]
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
    ,ibnr.OrigCurCode					-- Original Currency Code
    ,NULL										as ConverstionRate				-- This will always be 1 for IBNR
    ,Round(CEDED_ALAE_AMT_origcur * admn.Multiplier,2)		as OtherAmount					-- other amount will be calculated based on currency


     ,Case when substring(ibnr.Period,5,3) = '012'
			then admn.JournalTypeYE
			else  admn.JournalType	
	 end																				as JournalType                                                                       
     ,admn.JournalSource
     
	 ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							CASE admn.AccountCode
								When '14851' THEN '21325'
								When '51151' THEN '51325'
							END
							Else  'IBNR'
					  End as TransactionReference
					  ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							ibnr.Description 
							Else  'Quarterly Ceded ALAE - IBNR '

 
					  End as Description
		  
		  

 ,ibnr.mbu as LegalEntity             
 ,L01 as [L_01]
 ,L02 as [L_02]
 ,L03 as [L_03]
 ,L04 as [L_04]
 ,L05 as [L_05]
 ,L06 as [L_06]
 ,L07 as [L_07]
 ,L08 as [L_08]
 ,L09 as [L_09]
 ,L10 as [L_10] 
 ,NULL AS [ReportingAmount_3]
 ,NULL AS [ReportingAmount_4]
 ,GD1 AS [GeneralDesc]        
     ,0 as SubjectToPooling				-- not used international
     ,0  as SubjectToICP					-- not used international           
     ,0	 as SubjectToICPAssumption  -- not used international   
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
							--GROSS_ALAE_AMT,  
							CEDED_ALAE_AMT, 
							CEDED_ALAE_AMT_OrigCur,
							CATCODE,
							PolicyYear,
							OrigCurCode,
							IBNR.dbo.ALAE_Quarterly_SunGL_Staging.mbu,
							isnull(L01,'') L01,
							isnull(L02,'') L02,
							isnull(L03,'') L03,
							isnull(L04,'') L04,
							isnull(L05,'') L05,
							isnull(L06,'') L06,
							isnull(L07,'') L07,
							isnull(L08,'') L08,
							isnull(L09,'') L09,
							isnull(L10,'') L10,
							isnull(GD1,'') GD1 
						from   IBNR.dbo.ALAE_Quarterly_SunGL_Staging 		-- Fact table
						  join  [DM_DataStandard].[Genius].[LegalEntityMapSUNGL] legalmap
						   on   legalmap.LegalEntityCode = LegalEntity 
						   and legalmap.branchcode = ANAL_T7 
						   and legalmap.active = 1
						  -- and SUBSTRING(ANAL_T1,1,1)   <> 'I'                         -- US Business Only (I == International)  
						  and USACompany = 1
			WHERE PolicySource = 'GENIUS' 
                        and PERIOD = @PERIOD
                        and (CEDED_ALAE_AMT <> 0 OR CEDED_ALAE_AMT_ORIGCUR <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
			JOIN (SELECT Distinct AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,								
								cus.JournalType, 
								cus.JournalTypeYE, 
								cus.JournalSource, 
								cus.SourceSystem,
								cnt.SunGardAccountCode,
								cus.LegalEntity	as LegalEntity		
							FROM  admin.AccountingTreatmentCustomizations_v6 cus
							--inner join DM_DataStandard.Genius.LegalEntityMapSunGL legal              -- Map Legal Entity Codes between EDW & SunGL
								--	ON legal.STATLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl_v6 cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									--and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment_v6 at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Quarterly Ceded ALAE')  admn --  AccountingTreatmentid = 65 
				ON ibnr.mbu collate database_default = admn.LegalEntity collate database_default		
				
				    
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




-------------------------------------------------------------------------------------------------------------	  	  
	        
 End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch
















