-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_IBNR_Quarterly






CREATE Procedure [dbo].[usp_Insert_Subledger_IBNR_Quarterly]
		@Period varchar(07)
AS				
/**********************************************************************************
**     Name:    [dbo].[usp_Insert_Subledger_IBNR_Quaterly_Full]  for a specific period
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
**                 'Quarterly Gross IBNR'				AccountingTreatmentid = 37 
**                 'Quarterly Gross IBNR ALAE'		AccountingTreatmentid = 64 
**                 'Quarterly ALAE IBNR'				AccountingTreatmentid = 38 
**                 'Quarterly Ceded IBNR'              AccountingTreatmentid = 39  
**                 'Quarterly Ceded IBNR ALAE'      AccountingTreatmentid = 63  
**                 'Quarterly Ceded ALAE'				AccountingTreatmentid = 65 
**                 'Quarterly ULAE IBNR'               AccountingTreatmentid = 40  - Commented Out 
**                 'Quarterly Profit Sharing'           AccountingTreatmentid = 76 -  Split out into it's own proc 
**                 'Quarterly Swing Rated Treaty'  AccountingTreatmentid = 78   
**					'Quarterly Cat Cover'               AccountingTreatmentid = 98 
**
** 
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**     10/01/2010   CJ                        Monthly ULAE has both the Monthly and Quarterly balances included
**	   12/01/2010   CJ                        Profit Sharing split off into it's own procedure due to run schedule
**     12/01/2010   CJ                        Subject to Pooling flag for DCI, DCS and DPR from  DCI  
**     01/13/2011   CJ                        Updated for SourceSystem  
**     01/28/2011   CJ                        Updated Subject to Pooling for DSI
**     03/04/2011   CJ                        Updated for T4 to be blank based on Period Year not Current Year 
**     07/11/2011   VB                        Added the Active = 1 Flag for Accounting Treatment ID 38 Insert Statement. The CATA Legal entities were set to Active = 0 in the control table too.
**											  Added the Active = 1 Flag for Accounting Treatment ID 64 Insert Statement. The CATA Legal entities were set to Active = 0 in the control table too.
**     07/13/2011   VB                        Updated the Description column to send FINPROD for all Companies instead of sending only for CATA Companies for Swing Rated Treaties
**     07/18/2011   VB                        Disable the accounting treatment ID's 63, 65, as requested by Jenn by using Active Flag
**     07/28/2011   VB                        Updated the Logic for T0 to only send Stage for CATA and send BLANKS for NON-CATA
**     03/05/2012   VB                        Removed T0 for 38, 64, 63, 65
**     03/09/2012   VB                        Removed T8 for 63, 65
											  Also for Treatments 64 and 38, put a Custom Logic to send the SunGard account codes for CATA in Transaction Reference.
**     04/04/2012   VB                        The Swing Rated Treaty created an issue in Quarterly Run due to the View changing. Updated the process and re-ran it.
**     09/26/2012   VB                        Updated Treatment 37 for SME to send blanks to all T codes except T2 for AWL.
**     10/03/2012   VB                        Added Branch Code Mapping to inner IBNR Query to handle DNA/LONDON Issue. Did not add this for Swing Rated and CAT Cover
**     01/22/2013   VB                        Added the CASE statement for T7 as "WHEN ibnr.LegalEntity  in (â€˜DNAâ€™,â€™DSIâ€™,â€™AWUâ€™,â€™NUIâ€™) Then ibnr.ANAL_T7"
**     05/30/2013   VB						  Added AWW logic where Appropriate and also removed T0 from everywhere
**     08/14/2013   VB						  Updated the join to BranchMap to remove the join on US business type as T1 no longer has Business type only.
**     09/11/2014   DP	                      Added logic for AWA Retro session.
**     10/30/2014   DP	                      Added logic to process sunguardaccountcode for CATA companies (AT=37)

**********************************************************************************/
Begin Try 

	Declare @ErrorMessage varchar(2000)
			  ,@ErrorSeverity 	int 
			  ,@ErrorState	    int
			  ,@Accounting_Period datetime
			  
	Set @ErrorMessage =  '  '  
	Set @ErrorSeverity = 0
	Set @ErrorState = 0	 

	----------------------------------------  Insert IBNR Gross Quarterly --Treatment ID 37 -----------------------------------------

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
		 ,case when RiskLocationCountry='CANADA' Then Round(ibnr.GrossIBNRChange_Total/GC.ExchangeRate * admn.Multiplier,2)
		 Else Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)				
		 End as Amount
		 ,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit ELSE admn.ContraCreditDebit END as CreditDebit                      
		 ,'USD'																		as CurrencyCode -- This will always be USD for IBNR
		 ,case when RiskLocationCountry='CANADA' Then NULL --GC.ExchangeRate
		  Else  CONVERT(decimal(10,8),1.00)		End								as ConverstionRate -- This will always be 1 for IBNR
		 ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)			as OtherAmount -- Same as above, no need to calculate currency exchange
		 ,Case when substring(ibnr.Period,5,3) = '012'
				then admn.JournalTypeYE
				else  admn.JournalType	
		 end																			as JournalType                                                                              
		 ,admn.JournalSource													as JournalSource
		--, Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') then admn.SunGardAccountCode  --Cata Companies
		--		  Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   
		--  End as TransactionReference
		  
		  ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
				CASE admn.AccountCode
					When '31711' THEN
						Case
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'A' THEN '20235'
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'D' THEN '20125'
						End
					When '317271' THEN
						Case
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'A' THEN '21215'
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'D' THEN '21125'
						End 
					When '74711' THEN
						Case
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'A' THEN '50235'
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'D' THEN '50125'
						End     
					When '747271' THEN
						Case
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'A' THEN '51215'
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'D' THEN '51125'
						End        								    								      							
				END
				Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
		  End as TransactionReference  
		  
		  
		,Case when  ibnr.PolicySource = 'DRAGON' then ibnr.Description
				Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
		 End																		    as Description
		 ,ibnr.LegalEntity															as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name
		  ,case when RiskLocationCountry='CANADA' Then CP.Province_CD  --ibnr.StateCode
		  Else 
		  Case 
				when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then
						  case when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' '
								when st.StateCode = '-9999' then '  ' 
								when st.StateCode is null then ' ' 
								else st.StateCode 
						  end																						
			Else ' '
			End	
			End as ANAL_T0 -- State Code
		 		 ,CASE
					When ibnr.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
						CASE When ibnr.LegalEntity = 'AWL' Then ''
						Else ibnr.ANAL_T1
						END
					When ibnr.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
						ibnr.ANAL_T1
					When len(rtrim(ibnr.ANAL_T1)) = 3 AND SUBSTRING(ibnr.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
						ibnr.ANAL_T1
					When ibnr.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
				 end as ANAL_T1	
		 ,Case when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then ibnr.Description
				  when ibnr.ANAL_T2 = 'P1' then 'GEN' 
				  else ibnr.ANAL_T2	
		   end																		    as ANAL_T2  -- Line of Business / Finprod for Cata 
		 ,'  ' as ANAL_T3
		 ,--CASE WHEN ibnr.LegalEntity ='AWL' Then ''  Remove logic set AWL to blank.
			--Else 
				Case when cast(AccidentYear as varchar(04)) =  substring(@Period,1,4)   then ' '
				   else cast(AccidentYear as varchar(04)) 
				End		as ANAL_T4    																		  
		   --End as ANAL_T4     -- Accident Year
		 ,CASE  
			WHEN ibnr.LegalEntity ='AWL' Then ''
			Else 
				Case when ibnr.CATCODE is null then ' '
					else ibnr.CATCODE 
				End																				  
		   End as ANAL_T5    -- CAT Code
		 ,'  ' as ANAL_T6                      -- T6 not used 
		 ,CASE 
			WHEN ibnr.LegalEntity ='AWL' Then ''
			WHEN ibnr.LegalEntity  in ('DNA','DSI','AWU','NUI') Then ibnr.ANAL_T7
			Else 
				--Case when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' ' 
				Case when (ANAL_T1= '') then ' ' 
					else ibnr.ANAL_T7															
				end																					  
		   End as ANAL_T7 --Branch 
		 ,CASE 
			WHEN ibnr.LegalEntity ='AWL' Then ''
			Else 
				Case 
					When  ibnr.AssumedDirectFlag = '-9999' then ' '
					When  ibnr.AssumedDirectFlag is null then ' '
       				Else	 ibnr.AssumedDirectFlag 
       			end																					  
		   End AS ANAL_T8
		 ,CASE 
			WHEN ibnr.LegalEntity ='AWL' Then ''
			Else 
				--Case when (ANAL_T1 not in ('B', 'S')) then ' ' 
				Case when (ANAL_T1= '') then ' ' 
				  when aslob.aslobcode is null then ' ' 
						Else aslob.aslobcode								
				end																					  
		   End as ANAL_T9		   
		   ,CASE    WHEN ibnr.legalentity IN ( 'DSI' ) 
						AND ibnr.policyyear < 2010 THEN 1 
				   ELSE 0 
			 END																			as SubjectToPooling
		   ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
		   ,GETDATE() as DateAdded
			 ,ibnr.ANAL_T2																as CATA_LOB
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
								BM.BranchCode as ANAL_T7, 
								GrossIBNRChange_Total,  
								CededIBNRChange_Total, 
								CATCODE,
								PolicyYear,
								RiskLocationCountry
							from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging 		-- Fact table
							Join DM_DataStandard.SunGL.LegalEntityMap legal                                        -- Map Legal Entity Codes between EDW & SunGL
										ON legal.EDWLegalEntityCode = LegalEntity
							--Join DM_DataStandard.SunGL.BranchMap BM
							--			on BM.EdwBranchCode = ANAL_T7 And Upper(SubString(BM.EdwBusinessType,1,1)) = ANAL_T1										  		
							Join 
								(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
										on BM.EdwBranchCode = ANAL_T7								
							WHERE PolicySource = 'DRAGON' 
							and PERIOD = @PERIOD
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
									AND at.Treatment = 'Quarterly Gross IBNR')  admn --  AccountingTreatmentid = 37 
					ON ibnr.Legalentity = admn.LegalEntity		
					and ibnr.SourceLegalEntity = admn.SourceLegalEntity   
				Left JOIN
						DM_DataStandard.SunGL.StateMap st                         -- Uses the Data Standard's State Mapping Tables
							ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
				Left JOIN
					 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
							 ON ibnr.TransactionASLOB = aslob.edwASLOBCode  
				
				Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
								       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
								       and GC.CurrencyCode ='CAD'
				LEFT OUTER JOIN DM_DataStandard.SunGL.CanadaProvinceMap CP
							ON CP.EDWLocationCode = IBNR.StateCode

	If @@Error <> 0 
		  Begin 
  			Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Subledger_IBNR Quarterly Gross IBNR'   
			Set @ErrorSeverity = 16
			Set @ErrorState = 1	
			RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
	end 
		        
		       
	----------------------------------------  Insert Quarterly Gross ALAE IBNR Payments (Accounting Treatment ID 64) -------------------------------------------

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
		 ,Case when RiskLocationCountry ='CANADA' Then Round(GROSS_ALAE_AMT/GC.ExchangeRate * admn.Multiplier,2)
		  Else Round(GROSS_ALAE_AMT * admn.Multiplier,2) End as Amount
		 ,CASE WHEN GROSS_ALAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
		 ,'USD' as CurrencyCode -- This will always be USD for IBNR
		 ,Case when RiskLocationCountry ='CANADA' Then NULL --GC.ExchangeRate
		  Else  CONVERT(decimal(10,8),1.00) End as ConverstionRate -- This will always be 1 for IBNR
		 ,Round(Cast(GROSS_ALAE_AMT as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
		 ,Case when substring(ibnr.Period,5,3) = '012'
				then admn.JournalTypeYE
				else  admn.JournalType	
		  end																			as JournalType                                                                                
		 ,admn.JournalSource
		 /*,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') then admn.SunGardAccountCode  --Cata Companies
				  Else  'ALAE IBNR'   
		  End																	        as TransactionReference*/
		  
		  ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
				CASE admn.AccountCode
					When '31711' THEN
						Case
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'A' THEN '20235'
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'D' THEN '20125'
						End
					When '317271' THEN
						Case
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'A' THEN '21215'
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'D' THEN '21125'
						End 
					When '74711' THEN
						Case
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'A' THEN '50235'
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'D' THEN '50125'
						End     
					When '747271' THEN
						Case
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'A' THEN '51215'
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'D' THEN '51125'
						End        								    								      							
				END
				Else  'ALAE IBNR'
		  End as TransactionReference
					  		  
		,Case when  PolicySource = 'DRAGON' then ibnr.Description
				Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
		 End																		    as Description
		  ,ibnr.LegalEntity as LegalEntity                                             -- Legal Entity is a key field when creating the extract files, it determins the files name
	   --   ,ibnr.statecode
		  ,Case when RiskLocationCountry ='CANADA' Then CP.Province_CD  --ibnr.StateCode
		  Else 
		  Case 
				when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then
						  case when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' '
								when st.StateCode = '-9999' then '  ' 
								when st.StateCode is null then ' ' 
								else st.StateCode 
						  end																						
			Else ' '
			End	
			End as ANAL_T0 -- State Code
		 -- ,'  ' as ANAL_T0  -- T0 not required by business
				 ,CASE
			When ibnr.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
				CASE When ibnr.LegalEntity = 'AWL' Then ''
				Else ibnr.ANAL_T1
				END
			When ibnr.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
				ibnr.ANAL_T1
			When len(rtrim(ibnr.ANAL_T1)) = 3 AND SUBSTRING(ibnr.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
				ibnr.ANAL_T1
			When ibnr.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
		 end as ANAL_T1	
		 ,Case when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then ibnr.Description
				  when ibnr.ANAL_T2 = 'P1' then 'GEN' 
				  else ibnr.ANAL_T2	
		   end																		    as ANAL_T2  -- Line of Business / Finprod for Cata      
		 ,'  ' as ANAL_T3                                                                              -- T3 not used 
		  ,Case when cast(AccidentYear as varchar(04)) =  substring(@Period,1,4)   then ' '
				   else cast(AccidentYear as varchar(04)) 
		 End																						as ANAL_T4     -- Accident Year
		   ,Case when ibnr.CATCODE is null then ' '
					else ibnr.CATCODE 
		  End																						as ANAL_T5    -- CAT Code
		 ,'  '																						as ANAL_T6   -- T6 not used 
		 --,Case when (ANAL_T1 not in ('B', 'S')) then ' ' 
		--		else ibnr.ANAL_T7															
		 --end																			as ANAL_T7 --Branch 
		 ,CASE 
			WHEN ibnr.LegalEntity ='AWL' Then ''
			WHEN ibnr.LegalEntity  in ('DNA','DSI','AWU','NUI') Then ibnr.ANAL_T7
			Else 
				--Case when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' ' 
				Case when (ANAL_T1= '') then ' ' 
					else ibnr.ANAL_T7															
				end																					  
		   End as ANAL_T7 --Branch 		 
		 ,Case 
				When  ibnr.AssumedDirectFlag = '-9999' then ' '
				When  ibnr.AssumedDirectFlag is null then ' '
       			Else	 ibnr.AssumedDirectFlag 
       		end																		AS ANAL_T8                                                            
		  ,Case when -- ( ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' ' 
		              (   ANAL_T1= '' ) then ' ' 
				  when aslob.aslobcode is null then ' ' 
						Else aslob.aslobcode								
		   end																			as ANAL_T9     
		 ,CASE    WHEN ibnr.legalentity IN ( 'DSI' ) 
						AND ibnr.policyyear < 2010 THEN 1 
				   ELSE 0 
			 END																			as SubjectToPooling
		   ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
		   ,GETDATE() as DateAdded
		   ,ibnr.ANAL_T2															as CATA_LOB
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
								BM.BranchCode as ANAL_T7, 
								GROSS_ALAE_AMT,  
								CEDED_ALAE_AMT, 
								CATCODE,
								PolicyYear,
								RiskLocationCountry
							from   IBNR.dbo.ALAE_Quarterly_SunGL_Staging 		-- Fact table
							Join DM_DataStandard.SunGL.LegalEntityMap legal                                        -- Map Legal Entity Codes between EDW & SunGL
										ON legal.EDWLegalEntityCode = LegalEntity
							--Join DM_DataStandard.SunGL.BranchMap BM
							--			on BM.EdwBranchCode = ANAL_T7 And Upper(SubString(BM.EdwBusinessType,1,1)) = ANAL_T1										  			
							Join 
								(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
										on BM.EdwBranchCode = ANAL_T7							
						WHERE PolicySource = 'DRAGON' 
							 and PERIOD = @PERIOD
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
									AND cnt.active = 1 -- Only get Active Entries. Disabled the ZSTAT entries for CATA entities in the Control Table. Adding this Active Flag for Procedure to take care.
									AND at.Treatment = 'Quarterly Gross IBNR ALAE')  admn --  AccountingTreatmentid = 64 
					ON ibnr.Legalentity = admn.LegalEntity	
					and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
				Left JOIN
						DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
							ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
				Left JOIN
					 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
							 ON ibnr.TransactionASLOB = aslob.edwASLOBCode 
				
				Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
								       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
								       and GC.CurrencyCode ='CAD'
				LEFT OUTER JOIN DM_DataStandard.SunGL.CanadaProvinceMap CP
							ON CP.EDWLocationCode = IBNR.StateCode    
	       
	If @@Error <> 0 
		  Begin 
  			Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Insert Subledger_IBNR Quarterly Gross IBNR ALAE'  
			Set @ErrorSeverity = 16
			Set @ErrorState = 1	
			RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
	end 	      
		      
	----------------------------------------  Insert Quarterly IBNR ALAE Payments (Accounting Treatment ID 38) -------------------------------------------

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
		 ,Case when RiskLocationCountry ='CANADA' Then Round(GROSS_ALAE_AMT/GC.ExchangeRate * admn.Multiplier, 2)
		  Else Round(GROSS_ALAE_AMT * admn.Multiplier, 2) End as Amount
		 ,CASE WHEN GROSS_ALAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
		 ,'USD' as CurrencyCode -- This will always be USD for IBNR
		 ,Case when RiskLocationCountry ='CANADA' Then NULL --GC.ExchangeRate
		  Else CONVERT(decimal(10,8),1.00) End as ConverstionRate -- This will always be 1 for IBNR
		 ,Round(Cast(GROSS_ALAE_AMT as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
		 ,Case when substring(ibnr.Period,5,3) = '012'
				then admn.JournalTypeYE
				else  admn.JournalType	
		 end																			as JournalType                                                                                          
		 ,admn.JournalSource
		 /*,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') then admn.SunGardAccountCode  --Cata Companies
				  Else  'ALAE IBNR'   
		  End																	        as TransactionReference*/
		  
		  ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
				CASE admn.AccountCode
					When '31711' THEN
						Case
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'A' THEN '20235'
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'D' THEN '20125'
						End
					When '317271' THEN
						Case
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'A' THEN '21215'
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'D' THEN '21125'
						End 
					When '74711' THEN
						Case
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'A' THEN '50235'
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'D' THEN '50125'
						End     
					When '747271' THEN
						Case
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'A' THEN '51215'
							WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'D' THEN '51125'
						End        								    								      							
				END
				Else  'ALAE IBNR'
		  End as TransactionReference
					  		  
		 ,Case when  PolicySource = 'DRAGON' then ibnr.Description 
				Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
		 End																		    as Description
		  ,ibnr.LegalEntity									as LegalEntity                                             -- Legal Entity is a key field when creating the extract files, it determins the files name
		  ,Case when RiskLocationCountry ='CANADA' Then CP.Province_CD  --ibnr.StateCode
		  Else 
		  Case 
				when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then
						  case when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' '
								when st.StateCode = '-9999' then '  ' 
								when st.StateCode is null then ' ' 
								else st.StateCode 
						  end																						
			Else ' '
			End	
			End as ANAL_T0 -- State Code
		 --,'  ' as ANAL_T0  -- T0 not required by business
		 		 ,CASE
					When ibnr.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
						CASE When ibnr.LegalEntity = 'AWL' Then ''
						Else ibnr.ANAL_T1
						END
					When ibnr.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
						ibnr.ANAL_T1
					When len(rtrim(ibnr.ANAL_T1)) = 3 AND SUBSTRING(ibnr.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
						ibnr.ANAL_T1
					When ibnr.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
				 end as ANAL_T1	
		 ,Case when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then ibnr.Description
				  when ibnr.ANAL_T2 = 'P1' then 'GEN' 
				  else ibnr.ANAL_T2	
		   end																		    as ANAL_T2  -- Line of Business / Finprod for Cata 
		 ,'  ' as ANAL_T3                                                                              -- T3 not used 
		 ,Case when cast(AccidentYear as varchar(04)) =  substring(@Period,1,4)   then ' '
				   else cast(AccidentYear as varchar(04)) 
		 End																		 as ANAL_T4     -- Accident Year
		  ,Case when ibnr.CATCODE is null then ' '
					else ibnr.CATCODE 
		  End																		 as ANAL_T5    -- CAT Code
		 ,'  ' as ANAL_T6                                                                              -- T6 not used 
		 --,Case when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' ' 
		--		else ibnr.ANAL_T7															
		-- end																			as ANAL_T7 --Branch 
		 ,CASE 
			WHEN ibnr.LegalEntity ='AWL' Then ''
			WHEN ibnr.LegalEntity  in ('DNA','DSI','AWU','NUI') Then ibnr.ANAL_T7
			Else 
				-- Case when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' ' 
				Case when (ANAL_T1= '') then ' ' 
					else ibnr.ANAL_T7															
				end																					  
		   End as ANAL_T7 --Branch 
		   		
		 ,Case 
				When  ibnr.AssumedDirectFlag = '-9999' then ' '
				When  ibnr.AssumedDirectFlag is null then ' '
       			Else	 ibnr.AssumedDirectFlag 
       		end																		AS ANAL_T8                                                            
		  ,Case when -- (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' ' 
		                (ANAL_T1= '') then ' ' 
				  when aslob.aslobcode is null then ' ' 
						Else aslob.aslobcode								
		   end																			as ANAL_T9     
			,CASE    WHEN ibnr.legalentity IN ( 'DSI' ) 
						AND ibnr.policyyear < 2010 THEN 1 
				   ELSE 0 
			 END																			as SubjectToPooling
		   ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
		   ,GETDATE() as DateAdded
			 ,ibnr.ANAL_T2																as CATA_LOB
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
								BM.BranchCode as ANAL_T7, 
								GROSS_ALAE_AMT,  
								CEDED_ALAE_AMT, 
								CATCODE,
								PolicyYear,
								RiskLocationCountry
							from   IBNR.dbo.ALAE_Quarterly_SunGL_Staging 		-- Fact table
							Join DM_DataStandard.SunGL.LegalEntityMap legal                                        -- Map Legal Entity Codes between EDW & SunGL
										ON legal.EDWLegalEntityCode = LegalEntity
							--Join DM_DataStandard.SunGL.BranchMap BM
							--			on BM.EdwBranchCode = ANAL_T7 And Upper(SubString(BM.EdwBusinessType,1,1)) = ANAL_T1										 		
							Join 
								(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
										on BM.EdwBranchCode = ANAL_T7							
				WHERE PolicySource = 'DRAGON' 
							and PERIOD = @PERIOD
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
									AND cnt.active = 1 -- Only get Active Entries. Disabled the ZSTAT entries for CATA entities in the Control Table. Adding this Active Flag for Procedure to take care.
									AND at.Treatment = 'Quarterly ALAE IBNR')  admn --  AccountingTreatmentid = 38  
					ON ibnr.Legalentity = admn.LegalEntity	
					and ibnr.SourceLegalEntity = admn.SourceLegalEntity      
				Left JOIN
						DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
							ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
				Left JOIN
					 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
							 ON ibnr.TransactionASLOB = aslob.edwASLOBCode  
				
				Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
								       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
								       and GC.CurrencyCode ='CAD'
				LEFT OUTER JOIN DM_DataStandard.SunGL.CanadaProvinceMap CP
							ON CP.EDWLocationCode = IBNR.StateCode				       
								         
	If @@Error <> 0 
		  Begin 
  			Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Subledger_IBNR Quarterly ALAE IBNR'   
			Set @ErrorSeverity = 16
			Set @ErrorState = 1	
			RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
	end 	      
		      	      
	 
	----------------------------------------  Insert Quarterly CEDED IBNR Payments -- TRMT 39 No AWA Data-------------------------------------------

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
		 ,Case when RiskLocationCountry ='CANADA' Then Round(CededIBNRChange_Total/GC.ExchangeRate * admn.Multiplier, 2)
		  Else Round(CededIBNRChange_Total * admn.Multiplier, 2) End  as Amount
		 ,CASE WHEN CededIBNRChange_Total > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
		 ,'USD' as CurrencyCode -- This will always be USD for IBNR
		 ,Case when RiskLocationCountry ='CANADA' Then NULL --GC.ExchangeRate
		  Else CONVERT(decimal(10,8),1.00) End as ConverstionRate -- This will always be 1 for IBNR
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
		  ,Case when RiskLocationCountry ='CANADA' Then CP.Province_CD  --ibnr.StateCode
		  Else 
		  Case 
				when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then
						  case when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' '
								when st.StateCode = '-9999' then '  ' 
								when st.StateCode is null then ' ' 
								else st.StateCode 
						  end																						
			Else ' '
			End	
			End as ANAL_T0 -- State Code
				 ,CASE
					When ibnr.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
						CASE When ibnr.LegalEntity = 'AWL' Then ''
						Else ibnr.ANAL_T1
						END
					When ibnr.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
						ibnr.ANAL_T1
					When len(rtrim(ibnr.ANAL_T1)) = 3 AND SUBSTRING(ibnr.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
						ibnr.ANAL_T1
					When ibnr.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
				 end as ANAL_T1	
		 ,Case when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then ibnr.Description
				  when ibnr.ANAL_T2 = 'P1' then 'GEN' 
				  else ibnr.ANAL_T2	
		   end																		    as ANAL_T2  -- Line of Business / Finprod for Cata 
		 ,'  ' as ANAL_T3                                                                              -- T3 not used 
		,Case when cast(AccidentYear as varchar(04)) =  substring(@Period,1,4)   then ' '
				   else cast(AccidentYear as varchar(04)) 
		 End																		 as ANAL_T4     -- Accident Year
		   ,Case when ibnr.CATCODE is null then ' '
					else ibnr.CATCODE 
		  End																		 as ANAL_T5    -- CAT Code
		 ,'  ' as ANAL_T6                                                                              -- T6 not used 
		 --,Case 
		--	WHEN ibnr.LegalEntity  in ('DNA','DSI','AWU','NUI') Then ibnr.ANAL_T7
		--	when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' ' 
		--	else ibnr.ANAL_T7															
		 --end																			as ANAL_T7 --Branch 
		 ,CASE 
			WHEN ibnr.LegalEntity ='AWL' Then ''
			WHEN ibnr.LegalEntity  in ('DNA','DSI','AWU','NUI') Then ibnr.ANAL_T7
			Else 
				--Case when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' ' 
				Case when (ANAL_T1= '') then ' ' 
					else ibnr.ANAL_T7															
				end																					  
		   End as ANAL_T7 --Branch 
		   		 
		 ,Case 
				When  ibnr.AssumedDirectFlag = '-9999' then ' '
				When  ibnr.AssumedDirectFlag is null then ' '
       			Else	 ibnr.AssumedDirectFlag 
       		end																		AS ANAL_T8                                                            
		  , --Case when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' ' 
		      Case when (ANAL_T1= '') then ' ' 
				   when aslob.aslobcode is null then ' ' 
						Else aslob.aslobcode								
		   end																			as ANAL_T9     
		  ,CASE    WHEN ibnr.legalentity IN ( 'DSI' ) 
						AND ibnr.policyyear < 2010 THEN 1 
				   ELSE 0 
			 END																			as SubjectToPooling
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
								BM.BranchCode as ANAL_T7, 
								GrossIBNRChange_Total,  
								CededIBNRChange_Total, 
								CATCODE,
								PolicyYear,
								RiskLocationCountry
							from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging 		-- Fact table
							Join DM_DataStandard.SunGL.LegalEntityMap legal                                        -- Map Legal Entity Codes between EDW & SunGL
										ON legal.EDWLegalEntityCode = LegalEntity
							--Join DM_DataStandard.SunGL.BranchMap BM
							--			on BM.EdwBranchCode = ANAL_T7 And Upper(SubString(BM.EdwBusinessType,1,1)) = ANAL_T1										  		
							Join 
								(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
										on BM.EdwBranchCode = ANAL_T7							
				WHERE PolicySource = 'DRAGON' 
							and PERIOD = @PERIOD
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
									AND at.Treatment = 'Quarterly Ceded IBNR'
									AND cus.LegalEntity <> 'AWA' )  admn --  AccountingTreatmentid = 39 
					ON ibnr.Legalentity = admn.LegalEntity	
					and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
				Left JOIN
						DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
							ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
				Left JOIN
					 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
							 ON ibnr.TransactionASLOB = aslob.edwASLOBCode
							 
				Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
								       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
								       and GC.CurrencyCode ='CAD' 
				LEFT OUTER JOIN DM_DataStandard.SunGL.CanadaProvinceMap CP
							ON CP.EDWLocationCode = IBNR.StateCode				   
	    

	If @@Error <> 0 
		  Begin 
  			Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Subledger_IBNR Quarterly Ceded IBNR'  
			Set @ErrorSeverity = 16
			Set @ErrorState = 1	
			RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
	end 	      
	
----------------------------------------  Insert Quarterly CEDED IBNR Payments -- TRMT 39 AWA RetroCession Data-------------------------------------------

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
				 ,Case when RiskLocationCountry ='CANADA' Then Round(CededIBNRChange_Total/GC.ExchangeRate * admn.Multiplier, 2)
				  Else Round(CededIBNRChange_Total * admn.Multiplier, 2) End  as Amount
				 ,CASE WHEN CededIBNRChange_Total > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
				 ,'USD' as CurrencyCode -- This will always be USD for IBNR
				 ,Case when RiskLocationCountry ='CANADA' Then NULL --GC.ExchangeRate
				  Else CONVERT(decimal(10,8),1.00) End as ConverstionRate -- This will always be 1 for IBNR
				 ,Round(Cast(CededIBNRChange_Total as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
				 ,Case when substring(ibnr.Period,5,3) = '012'
						then admn.JournalTypeYE
						else  admn.JournalType	
				  end as JournalType                                                                              
				 ,admn.JournalSource
				 ,'CEDE IBNR' as TransactionReference
				 ,Case when  PolicySource = 'DRAGON' then ibnr.Description
						Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
				  End as Description
				 ,ibnr.LegalEntity as LegalEntity                                             -- Legal Entity is a key field when creating the extract files, it determins the files name
				 ,cast(' ' as varchar(15)) as ANAL_T0
				,CASE
					When ibnr.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
						CASE When ibnr.LegalEntity = 'AWL' Then ''
						Else ibnr.ANAL_T1
						END
					When ibnr.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
						ibnr.ANAL_T1
					When len(rtrim(ibnr.ANAL_T1)) = 3 AND SUBSTRING(ibnr.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
						ibnr.ANAL_T1
					When ibnr.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
					end as ANAL_T1	
				,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' 
					  else ibnr.ANAL_T2	
				 end as ANAL_T2  -- Line of Business / Finprod for Cata 
				,cast(' ' as varchar(15)) as ANAL_T3                                                                              -- T3 not used 
				,Case when cast(AccidentYear as varchar(04)) =  substring(@Period,1,4)   then ' '
					  else cast(AccidentYear as varchar(04)) 
				 End as ANAL_T4     -- Accident Year
				,cast(' ' as varchar(15)) as ANAL_T5 
				,cast(' ' as varchar(15)) as ANAL_T6
				,CASE WHEN ibnr.LegalEntity ='AWL' Then ''
					   else ibnr.ANAL_T7
				 End as ANAL_T7 --Branch		   		 
				,cast(' ' as varchar(15)) as ANAL_T8                                                            
				,cast(' ' as varchar(15)) as ANAL_T9      
				,CASE WHEN ibnr.legalentity IN ( 'DSI' ) AND ibnr.policyyear < 2010 THEN 1 
					  ELSE 0 
				 END as SubjectToPooling
				,null as DueDate
				,GETDATE() as DateAdded
				,ibnr.ANAL_T2 as CATA_LOB
				,admn.SourceSystem as SourceSystem
				,cast(' ' as varchar(75)) as Policy_Number              
		FROM (			 SELECT Period, 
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
								BM.BranchCode as ANAL_T7, 
								GrossIBNRChange_Total,  
								CededIBNRChange_Total, 
								CATCODE,
								PolicyYear,
								RiskLocationCountry
							from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging 		-- Fact table
							Join DM_DataStandard.SunGL.LegalEntityMap legal                                        -- Map Legal Entity Codes between EDW & SunGL
							     ON legal.EDWLegalEntityCode = LegalEntity
							--Join DM_DataStandard.SunGL.BranchMap BM
							--			on BM.EdwBranchCode = ANAL_T7 And Upper(SubString(BM.EdwBusinessType,1,1)) = ANAL_T1										  		
							Join (Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
								 ON BM.EdwBranchCode = ANAL_T7							
							WHERE PolicySource = 'DRAGON' 
							and PERIOD = @PERIOD
							and (CededIBNRChange_Total <> 0)
				) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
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
									AND at.Treatment = 'Quarterly Ceded IBNR'
									AND cus.LegalEntity = 'AWA' )  admn --  AccountingTreatmentid = 39 
					ON ibnr.Legalentity = admn.LegalEntity	
					and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
				Left JOIN
						DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
							ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
				Left JOIN
					 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
							 ON ibnr.TransactionASLOB = aslob.edwASLOBCode
							 
				Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
								       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
								       and GC.CurrencyCode ='CAD' 
				LEFT OUTER JOIN DM_DataStandard.SunGL.CanadaProvinceMap CP
							ON CP.EDWLocationCode = IBNR.StateCode				   
	    

	If @@Error <> 0 
		  Begin 
  			Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Subledger_IBNR Quarterly Ceded IBNR'  
			Set @ErrorSeverity = 16
			Set @ErrorState = 1	
			RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
	end 
		      
	 ----------------------------------------  Insert Quarterly CEDED IBNR Payments TRMT 63 -------------------------------------------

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
			   ,[Policy_Number]   ) 
	 SELECT 
		 admn.AccountingTreatmentID
		 ,Period
		 ,admn.AccountCode as AccountCode
		 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
		 ,Case when RiskLocationCountry ='CANADA' Then Round(CEDED_ALAE_AMT/GC.ExchangeRate * admn.Multiplier, 2)
		  Else Round(CEDED_ALAE_AMT * admn.Multiplier, 2) End as Amount
		 ,CASE WHEN CEDED_ALAE_AMT  > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
		 ,'USD' as CurrencyCode -- This will always be USD for IBNR
		 ,Case when RiskLocationCountry ='CANADA' Then NULL --GC.ExchangeRate
		  Else CONVERT(decimal(10,8),1.00) End as ConverstionRate -- This will always be 1 for IBNR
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
		  ,Case when RiskLocationCountry ='CANADA' Then CP.Province_CD --ibnr.StateCode
		   Else 
		    Case 
				when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then
						  case when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' '
								when st.StateCode = '-9999' then '  ' 
								when st.StateCode is null then ' ' 
								else st.StateCode 
						  end																						
			Else ' '
			End	
			End as ANAL_T0 -- State Code
		  --,'  ' as ANAL_T0  -- T0 not required by business
		 		 ,CASE
					When ibnr.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
						CASE When ibnr.LegalEntity = 'AWL' Then ''
						Else ibnr.ANAL_T1
						END
					When ibnr.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
						ibnr.ANAL_T1
					When len(rtrim(ibnr.ANAL_T1)) = 3 AND SUBSTRING(ibnr.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
						ibnr.ANAL_T1
					When ibnr.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
				 end as ANAL_T1	
		 ,Case when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then ibnr.Description
				  when ibnr.ANAL_T2 = 'P1' then 'GEN' 
				  else ibnr.ANAL_T2	
		   end																		    as ANAL_T2  -- Line of Business / Finprod for Cata 
		 ,'  ' as ANAL_T3                                                                              -- T3 not used 
		 ,Case when cast(AccidentYear as varchar(04)) =  substring(@Period,1,4)   then ' '
				   else cast(AccidentYear as varchar(04)) 
		 End																		 as ANAL_T4     -- Accident Year
		  ,Case when ibnr.CATCODE is null then ' '
					else ibnr.CATCODE 
		  End																		 as ANAL_T5    -- CAT Code
		 ,'  ' as ANAL_T6                                                                              -- T6 not used 
		 --,Case when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' ' 
		--		else ibnr.ANAL_T7															
		 --end																			as ANAL_T7 --Branch 
		 ,CASE 
			WHEN ibnr.LegalEntity ='AWL' Then ''
			WHEN ibnr.LegalEntity  in ('DNA','DSI','AWU','NUI') Then ibnr.ANAL_T7
			Else 
				--Case when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' ' 
				Case when (ANAL_T1= '') then ' ' 
					else ibnr.ANAL_T7															
				end																					  
		   End as ANAL_T7 --Branch 		 
		 /*,Case 
				When  ibnr.AssumedDirectFlag = '-9999' then ' '
				When  ibnr.AssumedDirectFlag is null then ' '
       			Else	 ibnr.AssumedDirectFlag 
       		end																		AS ANAL_T8    */     
       	  ,'  ' as ANAL_T8  -- T8 not required by business                                                   
		  ,--Case when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' ' 
		     Case when (ANAL_T1= '') then ' ' 
				  when aslob.aslobcode is null then ' ' 
						Else aslob.aslobcode								
		   end																			as ANAL_T9     
		 ,CASE    WHEN ibnr.legalentity IN ( 'DSI' ) 
						AND ibnr.policyyear < 2010 THEN 1 
				   ELSE 0 
			 END																			as SubjectToPooling
		   ,NULL as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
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
								BM.BranchCode as ANAL_T7, 
								GROSS_ALAE_AMT,  
								CEDED_ALAE_AMT, 
								CATCODE,
								PolicyYear,
								RiskLocationCountry
							from   IBNR.dbo.ALAE_Quarterly_SunGL_Staging 		-- Fact table
							Join DM_DataStandard.SunGL.LegalEntityMap legal                                        -- Map Legal Entity Codes between EDW & SunGL
										ON legal.EDWLegalEntityCode = LegalEntity
							--Join DM_DataStandard.SunGL.BranchMap BM
							--			on BM.EdwBranchCode = ANAL_T7 And Upper(SubString(BM.EdwBusinessType,1,1)) = ANAL_T1										  		
							Join 
								(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
										on BM.EdwBranchCode = ANAL_T7							
			WHERE PolicySource = 'DRAGON' 
							and PERIOD = @PERIOD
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
									AND cnt.active = 1 -- Only get Active Entries. Disabled the ZSTAT entries for CATA entities in the Control Table. Adding this Active Flag for Procedure to take care.
									AND at.Treatment = 'Quarterly Ceded IBNR ALAE')  admn --  AccountingTreatmentid = 63 
					ON ibnr.Legalentity = admn.LegalEntity	
					and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
				Left JOIN
						DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
							ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
				Left JOIN
					 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
							 ON ibnr.TransactionASLOB = aslob.edwASLOBCode  
							 
				Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
								       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
								       and GC.CurrencyCode ='CAD'
				LEFT OUTER JOIN DM_DataStandard.SunGL.CanadaProvinceMap CP
							ON CP.EDWLocationCode = IBNR.StateCode				                
	        

	If @@Error <> 0 
		  Begin 
  			Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Insert_Subledger_IBNR Quarterly Ceded IBNR ALAE '  
			Set @ErrorSeverity = 16
			Set @ErrorState = 1	
			RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
	end 	      

	----
	 ----------------------------------------  Insert Quarterly CEDED ALAE IBNR Payments TRMT 65 -------------------------------------------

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
			   ,[Policy_Number]   ) 
	 SELECT 
		 admn.AccountingTreatmentID
		 ,ibnr.Period
		 ,admn.AccountCode as AccountCode
		 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
		 ,Case when RiskLocationCountry = 'CANADA' Then Round(CEDED_ALAE_AMT/GC.ExchangeRate * admn.Multiplier, 2)
		  Else Round(CEDED_ALAE_AMT * admn.Multiplier, 2) End as Amount
		 ,CASE WHEN CEDED_ALAE_AMT  > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
		 ,'USD' as CurrencyCode -- This will always be USD for IBNR
		 ,Case when RiskLocationCountry = 'CANADA' Then NULL --GC.ExchangeRate
		  Else CONVERT(decimal(10,8),1.00) End as ConverstionRate -- This will always be 1 for IBNR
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
		 ,Case when RiskLocationCountry = 'CANADA' Then CP.Province_CD  --ibnr.StateCode
		 Else 
		 Case 
				when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then
						  case when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' '
								when st.StateCode = '-9999' then '  ' 
								when st.StateCode is null then ' ' 
								else st.StateCode 
						  end																						
			Else ' '
			End	
		 End as ANAL_T0 -- State Code
		 -- ,'  ' as ANAL_T0  -- T0 not required by business
		 		 ,CASE
					When ibnr.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
						CASE When ibnr.LegalEntity = 'AWL' Then ''
						Else ibnr.ANAL_T1
						END
					When ibnr.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
						ibnr.ANAL_T1
					When len(rtrim(ibnr.ANAL_T1)) = 3 AND SUBSTRING(ibnr.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
						ibnr.ANAL_T1
					When ibnr.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
				 end as ANAL_T1	
		 ,Case when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then ibnr.Description
				  when ibnr.ANAL_T2 = 'P1' then 'GEN' 
				  else ibnr.ANAL_T2	
		   end																		    as ANAL_T2  -- Line of Business / Finprod for Cata 
		 ,'  ' as ANAL_T3                                                                              -- T3 not used 
	   ,Case when cast(AccidentYear as varchar(04)) =  substring(@Period,1,4)   then ' '
				   else cast(AccidentYear as varchar(04)) 
		 End																		 as ANAL_T4     -- Accident Year
		   ,Case when ibnr.CATCODE is null then ' '
					else ibnr.CATCODE 
		  End																		 as ANAL_T5    -- CAT Code
		 ,'  ' as ANAL_T6                                                                              -- T6 not used 
		 --,Case when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' ' 
		--		else ibnr.ANAL_T7															
		 --end																			as ANAL_T7 --Branch 
		 ,CASE 
			WHEN ibnr.LegalEntity ='AWL' Then ''
			WHEN ibnr.LegalEntity  in ('DNA','DSI','AWU','NUI') Then ibnr.ANAL_T7
			Else 
				--Case when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' ' 
				Case when (ANAL_T1= '') then ' ' 
					else ibnr.ANAL_T7															
				end																					  
		   End as ANAL_T7 --Branch 		 
		 /*,Case 
				When  ibnr.AssumedDirectFlag = '-9999' then ' '
				When  ibnr.AssumedDirectFlag is null then ' '
       			Else	 ibnr.AssumedDirectFlag 
       		end																		AS ANAL_T8*/
       	  ,'  ' as ANAL_T8  -- T8 not required by business                                                                                                               
		  , --Case when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' ' 
		     Case when (ANAL_T1= '') then ' ' 
				  when aslob.aslobcode is null then ' ' 
						Else aslob.aslobcode								
		   end																			as ANAL_T9     
		 ,CASE    WHEN ibnr.legalentity IN ( 'DSI' ) 
						AND ibnr.policyyear < 2010 THEN 1 
				   ELSE 0 
			 END																			as SubjectToPooling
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
								BM.BranchCode as ANAL_T7, 
								GROSS_ALAE_AMT,  
								CEDED_ALAE_AMT, 
								CATCODE,
								PolicyYear,
								RiskLocationCountry
							from   IBNR.dbo.ALAE_Quarterly_SunGL_Staging 		-- Fact table
							Join DM_DataStandard.SunGL.LegalEntityMap legal                                        -- Map Legal Entity Codes between EDW & SunGL
										ON legal.EDWLegalEntityCode = LegalEntity
							--Join DM_DataStandard.SunGL.BranchMap BM
							--			on BM.EdwBranchCode = ANAL_T7 And Upper(SubString(BM.EdwBusinessType,1,1)) = ANAL_T1										  		
							Join 
								(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
										on BM.EdwBranchCode = ANAL_T7							
				WHERE PolicySource = 'DRAGON' 
							and PERIOD = @PERIOD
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
									AND cnt.active = 1 -- Only get Active Entries. Disabled the ZSTAT entries for CATA entities in the Control Table. Adding this Active Flag for Procedure to take care.
									AND at.Treatment = 'Quarterly Ceded ALAE')  admn --  AccountingTreatmentid = 65 
					ON ibnr.Legalentity = admn.LegalEntity		
					and ibnr.SourceLegalEntity = admn.SourceLegalEntity      
				Left JOIN
						DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
							ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
				Left JOIN
					 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
							 ON ibnr.TransactionASLOB = aslob.edwASLOBCode  
							 
				Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
								       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
								       and GC.CurrencyCode ='CAD'
				LEFT OUTER JOIN DM_DataStandard.SunGL.CanadaProvinceMap CP
							ON CP.EDWLocationCode = IBNR.StateCode				                 
	        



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
	--     ,Case when  PolicySource = 'DRAGON' then ibnr.Description
	--    	Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
	--     End																		    as Description
	--      ,ibnr.LegalEntity as LegalEntity                                              -- Legal Entity is a key field when creating the extract files, it determins the files name
	--	  ,Case 
	--			when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then
	--					  case when (ANAL_T1 not in ('B', 'S', 'R', 'X')) then ' '
	--							when st.StateCode = '-9999' then '  ' 
	--							when st.StateCode is null then ' ' 
	--							else st.StateCode 
	--					  end																						
	--		Else ' '
	--		End	as ANAL_T0 -- State Code
	--     		 ,CASE
	--				When ibnr.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
	--					CASE When ibnr.LegalEntity = 'AWL' Then ''
	--					Else ibnr.ANAL_T1
	--					END
	--				When ibnr.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
	--					ibnr.ANAL_T1
	--				When len(rtrim(ibnr.ANAL_T1)) = 3 AND SUBSTRING(ibnr.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
	--					ibnr.ANAL_T1
	--				When ibnr.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
	--			 end as ANAL_T1	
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
	--	WHERE PolicySource = 'DRAGON' 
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
	--								AND cus.SourceSystem = 'DRAGON'	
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
		      	      
	------------------------------------------  Insert Quarterly Profit Sharing -------------------------------------------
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
	--           ,[DateAdded]
	--           ,[CATA_LOB] ) 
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
	--     ,'C5'                                                                                                 as CATA_LOB  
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
	--								AND cus.SourceSystem = 'DRAGON'	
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
		   
	----------------------------------------  Insert Quarterly  Swing Rated Treaty -------------------------------------------
	   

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
			   ,[Policy_Number]   ) 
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
		 ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') 
				  then admn.SunGardAccountCode  --Cata Companies
				  Else  Substring(Period,6,2) + '.' + substring(Period,3,2) + 'CPADJ' 	
		  End																	    as TransactionReference 
		  --,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR')  --Cata Companies
		  --		  then   ibnr.finprodgroup
		  --        Else    '            '	
		  --End																		as Description
		 ,ibnr.finprodgroup as Description -- Updated to send Fin Prod for all Legal Entities instead of just sending for CATA Companies -- VB - 07/13/2011
		 ,ibnr.LegalEntity														as LegalEntity   -- Legal Entity is a key field when creating the extract files, it determins the files name
		 
		 ,' '                                                                        as ANAL_T0 --  not used
		 
		 --,Sun_T1_Code														as ANAL_T1  -- Business Type
		 ,CASE
			When ibnr.Sun_T1_Code IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
				CASE When ibnr.LegalEntity = 'AWL' Then ''
				Else ibnr.Sun_T1_Code
				END
			When ibnr.Sun_T1_Code IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
				ibnr.Sun_T1_Code
			When len(rtrim(ibnr.Sun_T1_Code)) = 3 AND SUBSTRING(ibnr.Sun_T1_Code,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
				ibnr.Sun_T1_Code
			When ibnr.Sun_T1_Code ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
		 end as ANAL_T1	
		 		  
		 ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') --Cata Companies
							 then case when ibnr.finprodgroup is null then '        ' else ibnr.finprodgroup end  
				  when Sun_T2_Code = 'P1' then 'GEN'				  -- Line of Business 
				  Else Sun_T2_Code
		  End																		as ANAL_T2  -- Line of Business
		 ,cast(' ' as varchar(15))											as ANAL_T3   -- T3 not used 
		 ,cast(' ' as varchar(15))											as ANAL_T4   -- Accident Year
		 ,cast(' ' as varchar(15))											as ANAL_T5   -- T5 not used
		 ,cast(' ' as varchar(15))											as ANAL_T6   -- T6 not used 
		 --,case when ibnr.branch is null then ' ' else  ibnr.branch end	as ANAL_T7   --Branch 
		 ,CASE 
			WHEN ibnr.LegalEntity ='AWL' Then ''
			WHEN ibnr.LegalEntity  in ('DNA','DSI','AWU','NUI') Then ibnr.branch
			Else 
				-- Case when (Sun_T1_Code not in ('B', 'S', 'R', 'X')) then ' ' 
				Case when (Sun_T1_Code ='') then ' '
					 else ibnr.branch															
				end																					  
		   End as ANAL_T7 --Branch 
		   		 
		 ,' '  																		AS ANAL_T8  --not used                                                          
		  ,ibnr.ASLOB															as ANAL_T9     
			,CASE    WHEN ibnr.legalentity IN ( 'DSI' ) 
						AND ibnr.policyyear < 2010 THEN 1 
				   ELSE 0 
			 END																			as SubjectToPooling
		 ,null																		as DueDate  -- We don't use Due Date for Premium, will use it for claims
		 ,GETDATE()															as DateAdded	  
		 ,SUN_T2_Code														as CATA_LOB      
		 ,admn.SourceSystem                                                 as SourceSystem
		 ,cast(' ' as varchar(75))                                         as Policy_Number              
	FROM (SELECT Period, 
						legal.legalEntityCode									as LegalEntity, 
						InsurerCode												as SourceLegalEntity,
						finprodgroup, 
						accidentyear,
						PolicyYear,
						branchcode branch,
						swingrated,						
						layernum layer_num,						
						treatylayer,
						cededpremiumchange																			 as Amount,
						case  when finprodgroup is null then '  '
								when finprodgroup in ('MEDPL','PSYCH','LIFESCI','MMLTC') then 110
								when finprodgroup in ('MEDIAOCC','PGUOCC',
																					'ALLIEDAPA','GLHARTANC',
																					'CASGLOCCS','CASGLOCCB',
																					'CASPROCCS','CASPROCCB',
																					'CASGLOCCSP','CASGLOCCBP',
																					'CASPROCCSP','CASPROCCBP') then 171
								when finprodgroup in ('CASDBAB','CASFVWCB','CASDBAS','CASFVWCS') then 340
								when finprodgroup in ('FIRES','FIREB') then 10
								when finprodgroup in ('ALLIEDS','ALLIEDB') then 20
								when finprodgroup in ('EARTHQS','EARTHQB') then 120
								when finprodgroup in ('MACHINES','MACHINEB') then 270
								when finprodgroup in ('INLANDS','INLANDB') then 90
								when finprodgroup in ('APDS','APDB') then 212
								else 172 end																		as ASLOB ,
								Sun_T1_Code,
								Sun_T2_Code
				from IBNR.dbo.V_EDW_SUNGL_CEDED_ADJUSTMENTS  a -- Fact table	
				Join DM_DataStandard.SunGL.LegalEntityMap			legal     -- Map Legal Entity Codes between EDW & SunGL
						ON legal.EDWLegalEntityCode = InsurerCode
				WHERE cededpremiumchange <> 0 
							and PERIOD = @Period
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
									AND cus.SourceSystem = 'DRAGON'	
									AND at.Treatment = 'Swing Rated Treaty' )  admn --  AccountingTreatmentid = 76
		ON ibnr.Legalentity = admn.LegalEntity		 
		and ibnr.SourceLegalEntity = admn.SourceLegalEntity
		Where Round(Amount * admn.Multiplier, 2) <> 0
			
	If @@Error <> 0 
		  Begin 
  			Set @ErrorMessage =  'Insert Failed dbo.SunGL.usp_Subledger_IBNR Quarterly Swing Rated Treaty '  
			Set @ErrorSeverity = 16
			Set @ErrorState = 1	
			RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
	end 	      
		   	   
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
			   ,[CATA_LOB] 
			  ,[SourceSystem]
			   ,[Policy_Number]  ) 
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
		 
		-- ,Sun_T1_Code														as ANAL_T1  -- Business Type 
		 ,CASE
			When ibnr.Sun_T1_Code IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
				CASE When ibnr.LegalEntity = 'AWL' Then ''
				Else ibnr.Sun_T1_Code
				END
			When ibnr.Sun_T1_Code IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
				ibnr.Sun_T1_Code
			When len(rtrim(ibnr.Sun_T1_Code)) = 3 AND SUBSTRING(ibnr.Sun_T1_Code,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
				ibnr.Sun_T1_Code
			When ibnr.Sun_T1_Code ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
		 end as ANAL_T1		
		 ,Case when Sun_T2_Code = 'P1' then 'GEN'  Else Sun_T2_Code End																		as ANAL_T2  -- Line of Business
		 ,cast(' ' as varchar(15))											as ANAL_T3   -- T3 not used 
		 ,case when ibnr.AccidentYear is null then ' '  else ibnr.AccidentYear end 
																					as ANAL_T4   -- Accident Year
		 ,Case when ibnr.CatCode is null then ' '  else ibnr.CatCode end	
																					 as ANAL_T5   -- T5 not used
		 ,cast(' ' as varchar(15))											 as ANAL_T6   -- T6 not used 
		 --,case when ibnr.branch is null then ' ' else  ibnr.branch end	as ANAL_T7   --Branch 
		 ,CASE 
			WHEN ibnr.LegalEntity ='AWL' Then ''
			WHEN ibnr.LegalEntity  in ('DNA','DSI','AWU','NUI') Then ibnr.branch
			Else 
				-- Case when (Sun_T1_Code not in ('B', 'S', 'R', 'X')) then ' ' 
				Case when (Sun_T1_Code ='') then ' '
					else ibnr.branch															
				end																					  
		   End as ANAL_T7 --Branch 		 
		 ,case when ibnr.AssumedDIrectFlag is null then ' ' else ibnr.branch  	end										
																					as ANAL_T8                                                           
		 ,case when ibnr.ASLOB is null then ' ' else ibnr.ASLOB end 															
																					as ANAL_T9     
		 ,0			     															as SubjectToPooling
		 ,null																		as DueDate  -- We don't use Due Date for Premium, will use it for claims
		 ,GETDATE()															as DateAdded	
		 ,Sun_T2_Code                                                        as CATA_LOB        
		 ,admn.SourceSystem                                                  as SourceSystem
		 ,cast(' ' as varchar(75))                                              as Policy_Number              
	FROM (SELECT substring(ADJPeriod,1,4) + '0' + substring(ADJPeriod,6,2)                                               
																					as Period, 
						legal.legalEntityCode									as LegalEntity, 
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
				Join DM_DataStandard.SunGL.LegalEntityMap			legal     -- Map Legal Entity Codes between EDW & SunGL
						ON legal.LegalEntityCode = BranchCode				
				WHERE Amount <> 0 
					and PolicySource = 'DRAGON'
							and substring(ADJPeriod,1,4) + '0' + substring(ADJPeriod,6,2) = @PERIOD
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
									AND cus.SourceSystem = 'DRAGON'	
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




