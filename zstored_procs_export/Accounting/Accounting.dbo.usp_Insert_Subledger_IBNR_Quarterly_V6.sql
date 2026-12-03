-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_IBNR_Quarterly_V6



CREATE  PROCEDURE  [dbo].[usp_Insert_Subledger_IBNR_Quarterly_V6]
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
**     01/22/2013   VB                        Added the CASE statement for T7 as "WHEN ibnr.LegalEntity  in (‘DNA’,’DSI’,’AWU’,’NUI’) Then ibnr.ANAL_T7"
**     05/30/2013   VB						  Added AWW logic where Appropriate and also removed T0 from everywhere
**     08/14/2013   VB						  Updated the join to BranchMap to remove the join on US business type as T1 no longer has Business type only.
**     09/11/2014   DP	                      Added logic for AWA Retro session.
**     10/30/2014   DP	                      Added logic to process sunguardaccountcode for CATA companies (AT=37)
**     10/30/2015   RP                        SUN6 CHANGES MADE TO INCORPORATE L-CODES,MBU,REPORTING AMT(3,4),GD1 FIELDS.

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
			  ,[L_01] /* ADDING NEW L-CODES FROM SUN6*/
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
			   ,[DueDate]
			   ,[DateAdded]
			   ,[CATA_LOB]
			   ,[SourceSystem]
			   ,[Policy_Number]
			   ,[ReportingAmount_3] /* ADDING NEW REPORTING AMOUNT 3 COLUMN FROM SUN6*/
						   ,[ReportingAmount_4] /* ADDING NEW REPORTING AMOUNT 4 COLUMN FROM SUN6*/
						   ,[GeneralDesc] /* ADDING NEW REPORTING GENERAL DESC FROM SUN6*/
						     ) 
	 SELECT 
		 admn.AccountingTreatmentID

		 ,ibnr.Period
		 
		 ,admn.AccountCode as AccountCode
		 
		 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
		 
		 ,ROUND(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)	AS Amount
		 
		 ,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit ELSE admn.ContraCreditDebit END as CreditDebit                      
		 ,ibnr.OrigCurCode					-- Original Currency Code
         ,NULL	as ConverstionRate				-- This will always be 1 for IBNR
		 ,Round( ibnr.GrossIBNRChange_Total_OrigCur * admn.Multiplier,2)		as OtherAmount	 -- Same as above, no need to calculate currency exchange
		 ,Case when substring(ibnr.Period,5,3) = '012'
				then admn.JournalTypeYE
				else  admn.JournalType	
		 end																			as JournalType                                                                              
		 ,admn.JournalSource													as JournalSource
		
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
		  
		 ,ibnr.mbu	as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name
		 ,L01 as [L_01] /*SELECTING MBU & L CODES FROM IBNR.dbo.IBNR_Quarterly_SunGL_Staging */
					 ,L02 as [L_02]
					 ,L03 as [L_03]
					 ,L04 as [L_04]
					 ,L05 as [L_05]
					 ,L06 as [L_06]
					 ,L07 as [L_07]
					 ,L08 as [L_08]
					 ,L09 as [L_09]
					 ,L10 as [L_10]
														
		   ,CASE    WHEN ibnr.legalentity IN ( 'DSI' ) 
						AND ibnr.policyyear < 2010 THEN 1 
				   ELSE 0 
			 END	as SubjectToPooling
		   ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
		   ,GETDATE() as DateAdded
			 ,ibnr.ANAL_T2																as CATA_LOB
		   ,admn.SourceSystem                                                  as SourceSystem
		   ,cast(' ' as varchar(75))                                              as Policy_Number    
		    ,NULL AS [ReportingAmount_3],
					 NULL AS [ReportingAmount_4],
					 GD1 AS [GeneralDesc]            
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
								GrossIBNRChange_Total_origcur, 
								CATCODE,
								PolicyYear,
								RiskLocationCountry,
								origcurcode,
								IBNR.dbo.IBNR_Quarterly_SunGL_Staging.MBU /*SELECTING MBU & L CODES FROM IBNR.dbo.IBNR_Quarterly_SunGL_Staging */
											,L01 
											,L02
											,L03
											,L04
											,L05
											,L06
											,L07
											,L08
											,L09
											,L10,
											GD1
							from  IBNR.dbo.IBNR_Quarterly_SunGL_Staging 		-- Fact table
							Join DM_DataStandard.SunGL.LegalEntityMap legal                                        -- Map Legal Entity Codes between EDW & SunGL
										ON legal.EDWLegalEntityCode = LegalEntity
							Join 
								(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
										on BM.EdwBranchCode = ANAL_T7								
							WHERE PolicySource = 'DRAGON' 
							and PERIOD = @PERIOD
							and (GrossIBNRChange_Total <> 0 OR GrossIBNRChange_Total_OrigCur <> 0 )) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
				JOIN (SELECT AT.AccountingTreatmentID, 
									cnt.AccountCode, 
									cnt.Multiplier, 
									cnt.CreditDebit, 
									cnt.ContraCreditDebit,
									cus.JournalType, 
									cus.JournalTypeYE, 
									cus.JournalSource, 
									cus.SourceSystem,
									cnt.SunGardAccountCode,
									cus.LegalEntity as legalEntity
									--legal.EdwLegalEntityCode	as SourceLegalEntity
								FROM  admin.AccountingTreatmentCustomizations_v6 cus
								Inner Join  admin.AccountingTreatmentControl_v6 cnt						-- Load our accounting treatment
										on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
										--and    cnt.LegalEntity = legal.LegalEntityCode   
								inner join  admin.AccountingTreatment_v6 at                                  -- Accounting Treatment
										on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
								where  at.SubjectArea     = 'IBNR'
									AND cus.SourceSystem = 'DRAGON'	
									AND at.Treatment = 'Quarterly Gross IBNR')  admn --  AccountingTreatmentid = 37 
					ON ibnr.mbu COLLATE DATABASE_DEFAULT = admn.LegalEntity	COLLATE DATABASE_DEFAULT	
				--	and ibnr.SourceLegalEntity = admn.SourceLegalEntity   
				Left JOIN
						DM_DataStandard.SunGL.StateMap st                         -- Uses the Data Standard's State Mapping Tables
							ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
				Left JOIN
					 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
							 ON ibnr.TransactionASLOB = aslob.edwASLOBCode  
				
				--Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
				--				       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
				--				       and GC.CurrencyCode ='CAD'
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
			   ,[DueDate]
			   ,[DateAdded]
			   ,[CATA_LOB] 
			   ,[SourceSystem]
			   ,[Policy_Number]
			   ,[ReportingAmount_3]
						   ,[ReportingAmount_4]
						   ,[GeneralDesc]    ) 
	 SELECT 
		 admn.AccountingTreatmentID
		 ,Period
		 ,admn.AccountCode as AccountCode
		 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
		 ,Round(GROSS_ALAE_AMT * admn.Multiplier,2) as Amount
		 ,CASE WHEN GROSS_ALAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
		 ,origcurcode as CurrencyCode -- This will always be USD for IBNR
		 ,NULL as  ConverstionRate -- This will always be 1 for IBNR
		 ,Round(Cast(GROSS_ALAE_AMT_origcur as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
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
		  
		 ,ibnr.mbu	as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name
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
		     
		 ,CASE    WHEN ibnr.legalentity IN ( 'DSI' ) 
						AND ibnr.policyyear < 2010 THEN 1 
				   ELSE 0 
			 END	as SubjectToPooling
		   ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
		   ,GETDATE() as DateAdded
		   ,ibnr.ANAL_T2															as CATA_LOB
		   ,admn.SourceSystem                                                  as SourceSystem
		   ,cast(' ' as varchar(75))                                              as Policy_Number    
		   ,NULL AS [ReportingAmount_3],
					 NULL AS [ReportingAmount_4],
					 GD1 AS [GeneralDesc]              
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
								GROSS_ALAE_AMT_origcur, 
								CATCODE,
								PolicyYear,
								RiskLocationCountry,
								origcurcode,
								 IBNR.dbo.ALAE_Quarterly_SunGL_Staging .MBU
											,L01
											,L02
											,L03
											,L04
											,L05
											,L06
											,L07
											,L08
											,L09
											,L10,
											GD1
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
							and (GROSS_ALAE_AMT <> 0 OR GROSS_ALAE_AMT_ORIGCUR <> 0 )) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
				JOIN (SELECT AT.AccountingTreatmentID, 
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
									--legal.EdwLegalEntityCode	as SourceLegalEntity	
								FROM  admin.AccountingTreatmentCustomizations_v6 cus
								
								Inner Join  admin.AccountingTreatmentControl_v6 cnt						-- Load our accounting treatment
										on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
								
								inner join  admin.AccountingTreatment_v6 at                                  -- Accounting Treatment
										on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
								where  at.SubjectArea     = 'IBNR'
									AND cus.SourceSystem = 'DRAGON'	
									AND cnt.active = 1 -- Only get Active Entries. Disabled the ZSTAT entries for CATA entities in the Control Table. Adding this Active Flag for Procedure to take care.
									AND at.Treatment = 'Quarterly Gross IBNR ALAE')  admn --  AccountingTreatmentid = 64 
					ON ibnr.mbu collate database_default = admn.LegalEntity	collate database_default
						   
				Left JOIN
						DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
							ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
				Left JOIN
					 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
							 ON ibnr.TransactionASLOB = aslob.edwASLOBCode 
				
				--Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
				--				       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
				--				       and GC.CurrencyCode ='CAD'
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
			   ,[DueDate]
			   ,[DateAdded]
			   ,[CATA_LOB] 
			   ,[SourceSystem]
			   ,[Policy_Number]  
			   ,[ReportingAmount_3]
						   ,[ReportingAmount_4]
						   ,[GeneralDesc]  ) 
	 SELECT 
		 admn.AccountingTreatmentID
		 ,Period
		 ,admn.AccountCode as AccountCode
		 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
		 ,Round(GROSS_ALAE_AMT * admn.Multiplier, 2) as Amount
		 ,CASE WHEN GROSS_ALAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
		 ,origcurcode as CurrencyCode -- This will always be USD for IBNR
		 ,null as ConverstionRate -- This will always be 1 for IBNR
		 ,Round(Cast(GROSS_ALAE_AMT_origcur as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
		 ,Case when substring(ibnr.Period,5,3) = '012'
				then admn.JournalTypeYE
				else  admn.JournalType	
		 end																			as JournalType                                                                                          
		 ,admn.JournalSource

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
		  
		   ,ibnr.mbu			as LegalEntity                                             -- Legal Entity is a key field when creating the extract files, it determins the files name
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
			,CASE    WHEN ibnr.legalentity IN ( 'DSI' ) 
						AND ibnr.policyyear < 2010 THEN 1 
				   ELSE 0 
			 END																			as SubjectToPooling
		   ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
		   ,GETDATE() as DateAdded
			 ,ibnr.ANAL_T2																as CATA_LOB
		   ,admn.SourceSystem                                                  as SourceSystem
		   ,cast(' ' as varchar(75))                                              as Policy_Number 
		  ,NULL AS [ReportingAmount_3],
					 NULL AS [ReportingAmount_4],
					 GD1 AS [GeneralDesc]                 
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
								GROSS_ALAE_AMT_origcur, 
								CATCODE,
								PolicyYear,
								RiskLocationCountry,
								origcurcode,
								IBNR.dbo.ALAE_Quarterly_SunGL_Staging.MBU,
											L01,
											L02,
											L03,
											L04,
											L05,
											L06,
											L07,
											L08,
											L09,
											L10,
											GD1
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
							and (GROSS_ALAE_AMT <> 0 OR GROSS_ALAE_AMT_ORIGCUR <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
				JOIN (SELECT AT.AccountingTreatmentID, 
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
									--legal.EdwLegalEntityCode	as SourceLegalEntity		
								FROM  admin.AccountingTreatmentCustomizations_v6 cus
								--inner join DM_DataStandard.SunGL.LegalEntityMap legal              -- Map Legal Entity Codes between EDW & SunGL
									--	ON legal.ALAELegalEntityCode = cus.LegalEntity  	
								Inner Join  admin.AccountingTreatmentControl_v6 cnt						-- Load our accounting treatment
										on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
										--and    cnt.LegalEntity = legal.ALAELegalEntityCode   
								inner join  admin.AccountingTreatment_v6 at                                  -- Accounting Treatment
										on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
								where  at.SubjectArea     = 'IBNR'
									AND cus.SourceSystem = 'DRAGON'
									AND cnt.active = 1 -- Only get Active Entries. Disabled the ZSTAT entries for CATA entities in the Control Table. Adding this Active Flag for Procedure to take care.
									AND at.Treatment = 'Quarterly ALAE IBNR')  admn --  AccountingTreatmentid = 38  
					ON ibnr.mbu collate database_default = admn.LegalEntity	collate database_default
					--and ibnr.SourceLegalEntity = admn.SourceLegalEntity      
				Left JOIN
						DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
							ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
				Left JOIN
					 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
							 ON ibnr.TransactionASLOB = aslob.edwASLOBCode  
				
				--Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
				--				       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
				--				       and GC.CurrencyCode ='CAD'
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
			   ,[DueDate]
			   ,[DateAdded]
			   ,[CATA_LOB] 
			   ,[SourceSystem]
			   ,[Policy_Number]
			   ,[ReportingAmount_3]
			   ,[ReportingAmount_4]
			   ,[GeneralDesc]  ) 
	 SELECT 
		 admn.AccountingTreatmentID
		 ,Period
		 ,admn.AccountCode as AccountCode
		 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
		 ,Round(CededIBNRChange_Total * admn.Multiplier, 2) as Amount
		 ,CASE WHEN CededIBNRChange_Total > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
		 ,origcurcode as CurrencyCode -- This will always be USD for IBNR
		 ,null as ConverstionRate -- This will always be 1 for IBNR
		 ,Round(Cast(CededIBNRChange_Total_origcur as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
		 ,Case when substring(ibnr.Period,5,3) = '012'
				then admn.JournalTypeYE
				else  admn.JournalType	
		  end																			as JournalType                                                                              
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

 
					  End as Description    
		     
		    ,ibnr.mbu			as LegalEntity                                             -- Legal Entity is a key field when creating the extract files, it determins the files name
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
					  ,CASE    WHEN ibnr.legalentity IN ( 'DSI' ) 
						AND ibnr.policyyear < 2010 THEN 1 
				   ELSE 0  
				   END as SubjectToPooling
		   ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
		   ,GETDATE() as DateAdded
			 ,ibnr.ANAL_T2                                                           as CATA_LOB
		   ,admn.SourceSystem                                                  as SourceSystem
		   ,cast(' ' as varchar(75))                                              as Policy_Number 
					 ,NULL AS [ReportingAmount_3],
					 NULL AS [ReportingAmount_4],
					 GD1 AS [GeneralDesc]        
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
								CededIBNRChange_Total,  
								CededIBNRChange_Total_origcur, 
								CATCODE,
								PolicyYear,
								RiskLocationCountry,
								origcurcode,
								IBNR.dbo.IBNR_Quarterly_SunGL_Staging.MBU,
											L01,
											L02,
											L03,
											L04,
											L05,
											L06,
											L07,
											L08,
											L09,
											L10,
											GD1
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
							and (CededIBNRChange_Total <> 0 OR CededIBNRChange_Total_ORIGCUR <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
				JOIN (SELECT AT.AccountingTreatmentID, 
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
									
								Inner Join  admin.AccountingTreatmentControl_v6 cnt						-- Load our accounting treatment
										on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
								   
								inner join  admin.AccountingTreatment_v6 at                                  -- Accounting Treatment
										on   cnt.AccountingTreatmentID = at.AccountingTreatmentID  
								where  at.SubjectArea     = 'IBNR'
									AND cus.SourceSystem = 'DRAGON'	
									AND at.Treatment = 'Quarterly Ceded IBNR') admn
							--		AND cus.LegalEntity <> 'AWA' )  admn --  AccountingTreatmentid = 39 
					ON ibnr.mbu collate database_default = admn.LegalEntity	collate database_default
					--and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
				Left JOIN
						DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
							ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
				Left JOIN
					 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
							 ON ibnr.TransactionASLOB = aslob.edwASLOBCode
							 
				--Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
				--				       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
				--				       and GC.CurrencyCode ='CAD' 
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

	INSERT INTO [Accounting].[dbo].[SubLedger_V6]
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
   ,[DueDate]
   ,[DateAdded]
   ,[CATA_LOB]
   ,[SourceSystem]
   ,[Policy_Number]
  ,[ReportingAmount_3]
  ,[ReportingAmount_4]
  ,[GeneralDesc]
  			     ) 
	 SELECT 
		 admn.AccountingTreatmentID
		 ,Period
		 ,admn.AccountCode as AccountCode
		 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
		 ,Round(CEDED_ALAE_AMT * admn.Multiplier, 2) as Amount
		 ,CASE WHEN CEDED_ALAE_AMT  > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
		 ,origcurcode as CurrencyCode -- This will always be USD for IBNR
		 ,null as ConverstionRate -- This will always be 1 for IBNR
		 ,Round(Cast(CEDED_ALAE_AMT_origcur as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
		 ,Case when substring(ibnr.Period,5,3) = '012'
				then admn.JournalTypeYE
				else  admn.JournalType	
		 end																			as JournalType                                                                        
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
  ,CASE    WHEN ibnr.legalentity IN ( 'DSI' ) 
						AND ibnr.policyyear < 2010 THEN 1 
				   ELSE 0 
			 END																			as SubjectToPooling
		   ,NULL as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
		   ,GETDATE() as DateAdded
			 ,ibnr.ANAL_T2                                                           as CATA_LOB
			,admn.SourceSystem                                                  as SourceSystem
		   ,cast(' ' as varchar(75))                                              as Policy_Number 
 ,NULL AS [ReportingAmount_3]
 ,NULL AS [ReportingAmount_4]
 ,GD1 AS [GeneralDesc]    

		             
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
								CEDED_ALAE_AMT,  
								CEDED_ALAE_AMT_origcur, 
								CATCODE,
								PolicyYear,
								RiskLocationCountry,
								origcurcode,
								IBNR.dbo.ALAE_Quarterly_SunGL_Staging.MBU,
								L01,
								L02,
								L03,
								L04,
								L05,
								L06,
								L07,
								L08,
								L09,
								L10,
								GD1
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
							and (CEDED_ALAE_AMT <> 0 OR CEDED_ALAE_AMT_ORIGCUR <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
				JOIN (SELECT AT.AccountingTreatmentID, 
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
								FROM  admin.AccountingTreatmentCustomizations_V6 cus
									
								Inner Join  admin.AccountingTreatmentControl_V6 cnt						-- Load our accounting treatment
										on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
										 
								inner join  admin.AccountingTreatment_V6 at                                  -- Accounting Treatment
										on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
								where  at.SubjectArea     = 'IBNR'
									AND cus.SourceSystem = 'DRAGON'	
									AND cnt.active = 1 -- Only get Active Entries. Disabled the ZSTAT entries for CATA entities in the Control Table. Adding this Active Flag for Procedure to take care.
									AND at.Treatment = 'Quarterly Ceded IBNR ALAE')  admn --  AccountingTreatmentid = 63 
					ON ibnr.MBU = admn.LegalEntity	
					  	   
				Left JOIN
						DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
							ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
				Left JOIN
					 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
							 ON ibnr.TransactionASLOB = aslob.edwASLOBCode  
							 
				--Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
				--				       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
				--				       and GC.CurrencyCode ='CAD'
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

	INSERT INTO [Accounting].[dbo].[SubLedger_V6]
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
   ,[DueDate]
   ,[DateAdded]
   ,[CATA_LOB]
   ,[SourceSystem]
   ,[Policy_Number]
  ,[ReportingAmount_3]
  ,[ReportingAmount_4]
  ,[GeneralDesc]
			     ) 
	 SELECT 
		 admn.AccountingTreatmentID
		 ,ibnr.Period
		 ,admn.AccountCode as AccountCode
		 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
		 ,Round(CEDED_ALAE_AMT * admn.Multiplier, 2) as Amount
		 ,CASE WHEN CEDED_ALAE_AMT  > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
		 ,origcurcode as CurrencyCode -- This will always be USD for IBNR
		 ,null as ConverstionRate -- This will always be 1 for IBNR
		 ,Round(Cast(CEDED_ALAE_AMT_origcur as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
		 ,Case when substring(ibnr.Period,5,3) = '012'
				then admn.JournalTypeYE
				else  admn.JournalType	
		 end																			as JournalType                                                                       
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
  ,CASE    WHEN ibnr.legalentity IN ( 'DSI' ) 
						AND ibnr.policyyear < 2010 THEN 1 
				   ELSE 0 
			 END																			as SubjectToPooling
		   ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
		   ,GETDATE() as DateAdded
		   ,ibnr.ANAL_T2                                                           as CATA_LOB
		   ,admn.SourceSystem                                                  as SourceSystem
		   ,cast(' ' as varchar(75))                                              as Policy_Number     
 ,NULL AS [ReportingAmount_3]
 ,NULL AS [ReportingAmount_4]
 ,GD1 AS [GeneralDesc]    
		         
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
								CEDED_ALAE_AMT, 
								CEDED_ALAE_AMT_origcur, 
								CATCODE,
								PolicyYear,
								RiskLocationCountry,
								origcurcode,
								IBNR.dbo.ALAE_Quarterly_SunGL_Staging.MBU,
								L01,
								L02,
								L03,
								L04,
								L05,
								L06,
								L07,
								L08,
								L09,
								L10,
								GD1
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
							and (CEDED_ALAE_AMT <> 0 OR CEDED_ALAE_AMT_ORIGCUR <> 0)) ibnr           -- This removes any $0 entries, we only process movements) AS  ibnr 
				JOIN (SELECT AT.AccountingTreatmentID, 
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
								FROM  admin.AccountingTreatmentCustomizations_V6 cus
								
								Inner Join  admin.AccountingTreatmentControl_V6 cnt						-- Load our accounting treatment
										on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
										  
								inner join  admin.AccountingTreatment_V6 at                                  -- Accounting Treatment
										on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
								where  at.SubjectArea     = 'IBNR'
									AND cus.SourceSystem = 'DRAGON'	
									AND cnt.active = 1 -- Only get Active Entries. Disabled the ZSTAT entries for CATA entities in the Control Table. Adding this Active Flag for Procedure to take care.
									AND at.Treatment = 'Quarterly Ceded ALAE')  admn --  AccountingTreatmentid = 65 
					ON ibnr.MBU = admn.LegalEntity		
					--and ibnr.SourceLegalEntity = admn.SourceLegalEntity      
				Left JOIN
						DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
							ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
				Left JOIN
					 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
							 ON ibnr.TransactionASLOB = aslob.edwASLOBCode  
							 
				--Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC
				--				       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
				--				       and GC.CurrencyCode ='CAD'
				LEFT OUTER JOIN DM_DataStandard.SunGL.CanadaProvinceMap CP
							ON CP.EDWLocationCode = IBNR.StateCode				                 
	        



	If @@Error <> 0 
		  Begin 
  			Set @ErrorMessage =  'Insert Failed Accounting.dbo.SunGL.usp_Insert_Subledger_IBNR Quarterly Ceded ALAE '  
			Set @ErrorSeverity = 16
			Set @ErrorState = 1	
			RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)

			end
	
	-----------------------------------------------------------------------	   
----------------------------------------  Insert Quarterly  Swing Rated Treaty -------------------------------------------Treatment # 78

	INSERT INTO [Accounting].[dbo].[SubLedger_V6]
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
			   ,[DueDate]
			   ,[DateAdded]
			   ,[CATA_LOB]
			  ,[SourceSystem]
			   ,[Policy_Number]  
  ,[ReportingAmount_3]
  ,[ReportingAmount_4]
  ,[GeneralDesc]
			   ) 
	 SELECT 
		  admn.AccountingTreatmentID
		 ,Period
		 ,admn.AccountCode as AccountCode
		 ,Convert(Varchar(10), getdate(),112)  as TransactionDate
		 ,Round(cededpremiumchange * admn.Multiplier, 2) as Amount
		 ,CASE WHEN cededpremiumchange > 0 
					 THEN CreditDebit ELSE ContraCreditDebit 
		  END	as CreditDebit                      
		 ,origcurcode	as CurrencyCode -- This will always be USD for IBNR
		 ,null as ConverstionRate -- This will always be 1 for IBNR
		 ,Round(cededpremiumchangeorigcur * admn.Multiplier, 2)as OtherAmount -- Same as above, no need to calculate currency exchange
		 ,admn.JournalType  as JournalType                             
		 ,admn.JournalSource as JournalSource
		 
		 ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							CASE admn.AccountCode
								When '23001' THEN '28315'
								When '40301' THEN '43015'
							END
							Else  'IBNR'
					  End as TransactionReference
					 ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							ibnr.finprodgroup 
							Else  'Swing Rated Treaty - IBNR '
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
  ,CASE    WHEN ibnr.legalentity IN ( 'DSI' ) 
						AND ibnr.policyyear < 2010 THEN 1 
				   ELSE 0 
			 END as SubjectToPooling
		 ,null	as DueDate  -- We don't use Due Date for Premium, will use it for claims
		 ,GETDATE() As DateAdded	  
		 ,SUN_T2_Code as CATA_LOB      
		 ,admn.SourceSystem as SourceSystem
		 ,cast(' ' as varchar(75))  as Policy_Number      
 ,NULL AS [ReportingAmount_3]
 ,NULL AS [ReportingAmount_4]
 ,GD1 AS [GeneralDesc]    

		        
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
						cededpremiumchange	,
						cededpremiumchangeorigcur,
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
								Sun_T2_Code,
								origcurcode,
								MBU,
L01,
L02,
L03,
L04,
L05,
L06,
L07,
L08,
L09,
L10,
GD1
				from IBNR.dbo.V_EDW_SUNGL_CEDED_ADJUSTMENTS  a -- Fact table	
				Join DM_DataStandard.SunGL.LegalEntityMap			legal     -- Map Legal Entity Codes between EDW & SunGL
						ON legal.EDWLegalEntityCode = InsurerCode
				WHERE (cededpremiumchange <> 0 OR cededpremiumchangeORIGCUR <> 0 )
							and PERIOD = @Period
						  ) ibnr           
				JOIN (SELECT AT.AccountingTreatmentID, 
									cnt.AccountCode, 
									cnt.Multiplier, 
									cnt.CreditDebit, 
									cnt.ContraCreditDebit,
									cus.JournalType, 
									cus.JournalTypeYE, 
									cus.JournalSource, 
									cus.SourceSystem,
									cnt.SunGardAccountCode,
									cus.TransactionReference,
									cus.LegalEntity as LegalEntity		
								FROM  admin.AccountingTreatmentCustomizations_V6 cus
								--inner join DM_DataStandard.SunGL.LegalEntityMap legal              -- Map Legal Entity Codes between EDW & SunGL
									---	ON legal.LegalEntityCode = cus.LegalEntity  	
								Inner Join  admin.AccountingTreatmentControl_V6 cnt						-- Load our accounting treatment
										on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
										--and    cnt.LegalEntity = legal.LegalEntityCode   
								inner join  admin.AccountingTreatment_V6 at                                  -- Accounting Treatment
										on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
								where  at.SubjectArea     = 'IBNR'
									AND cus.SourceSystem = 'DRAGON'	
									AND at.Treatment = 'Swing Rated Treaty' )  admn --  AccountingTreatmentid = 78
		ON ibnr.MBU = admn.LegalEntity		 
		--and ibnr.SourceLegalEntity = admn.SourceLegalEntity
		Where (cededpremiumchange <> 0 OR cededpremiumchangeORIGCUR <> 0 )
			
	If @@Error <> 0 
		  Begin 
  			Set @ErrorMessage =  'Insert Failed dbo.SunGL.usp_Subledger_IBNR Quarterly Swing Rated Treaty '  
			Set @ErrorSeverity = 16
			Set @ErrorState = 1	
			RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
	end 	      
		   	
	-------------------------------------------------------------------------------------------------------------------------------------------	  	  
	----------------------------------------  Insert Quarterly  Cat Cover  ----------------------------------------------------------------------# TREATMENT 98
	   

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
                        ,[DueDate]
                        ,[DateAdded]
                        ,[CATA_LOB] 
                       ,[SourceSystem]
                        ,[Policy_Number]
  ,[ReportingAmount_3]
  ,[ReportingAmount_4]
  ,[GeneralDesc]
                         ) 
       SELECT 
               admn.AccountingTreatmentID
              ,Period
              ,admn.AccountCode as AccountCode
              ,Convert(Varchar(10), getdate(),112)                                      as TransactionDate
              ,Round(Amount * admn.Multiplier, 2)                                              as Amount
              ,CASE WHEN Amount > 0 
                                  THEN CreditDebit ELSE ContraCreditDebit 
                END                                                                                                                      as CreditDebit                      
              ,origcurcode                                                                                                       as CurrencyCode -- This will always be USD for IBNR
              ,null                                                        as ConverstionRate -- This will always be 1 for IBNR
              ,Round(Amountorigcur * admn.Multiplier, 2)                                              as OtherAmount -- Same as above, no need to calculate currency exchange
              ,admn.JournalType                                                  as JournalType                             
              ,admn.JournalSource                                                                            as JournalSource
              ,admn.TransactionReference                                                              as TransactionReference 
              ,'CAT COVER - IBNR '  as Description                  
              --,'ActuarialAdj' +  Substring(Period,6,2) + '.' + substring(Period,3,2) 
              ,ibnr.mbu                                                                                             as LegalEntity   -- Legal Entity is a key field when creating the extract files, it determins the files name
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
,0    as SubjectToPooling
              ,null        as DueDate  -- We don't use Due Date for Premium, will use it for claims
              ,GETDATE() as DateAdded   
              ,NULL   as CATA_LOB        
              ,admn.SourceSystem as SourceSystem
              ,cast(' ' as varchar(75)) as Policy_Number     
,NULL AS [ReportingAmount_3]
,NULL AS [ReportingAmount_4]
,GD1 AS [GeneralDesc]     
                        

       FROM (SELECT substring(ADJPeriod,1,4) + '0' + substring(ADJPeriod,6,2)                                               
                                                                                                                                                as Period, 
                                         legal.legalEntityCode                                                              as LegalEntity, 
                                         --Company                                                                                as SourceLegalEntity,
                                         --AccidentYear,
                                         PolicySource,
--                                       branch,
                                         branchcode,
--                                       CatCode,
--                                       StateCode,
--                                       AssumedDIrectFlag,
                                         Amount as Amount,
                                         amountorigcur,
--                                       ASLOB                                                                 as ASLOB ,
--                                       Sun_T1_Code,                                    -- UA Business Type
--                                       Sun_T2_Code,
                                         origcurcode,
                                         mbu,
                                         L01,
L02,
L03,
L04,
L05,
L06,
L07,
L08,
L09,
L10,
GD1
                           from IBNR.dbo.stg_ADJ_Cat_Cover a -- Fact table 
                           Join DM_DataStandard.SunGL.LegalEntityMap                     legal     -- Map Legal Entity Codes between EDW & SunGL
                                         ON legal.LegalEntityCode = BranchCode                         
                           WHERE Amount <> 0 
                                  and PolicySource = 'DRAGON'
                                                and substring(ADJPeriod,1,4) + '0' + substring(ADJPeriod,6,2) =  @PERIOD -- '2016006'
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
                                                              cus.LegalEntity as LegalEntity    
                                                       FROM  admin.AccountingTreatmentCustomizations_v6 cus
                                                       --inner join DM_DataStandard.SunGL.LegalEntityMap legal              -- Map Legal Entity Codes between EDW & SunGL
                                                              --     ON legal.LegalEntityCode = cus.LegalEntity      
                                                       Inner Join  admin.AccountingTreatmentControl_v6 cnt                                         -- Load our accounting treatment
                                                                     on     cus.AccountingTreatmentID = cnt.AccountingTreatmentID
                                                                     --and    cnt.LegalEntity = legal.LegalEntityCode   
                                                       inner join  admin.AccountingTreatment_v6 at                                  -- Accounting Treatment
                                                                     on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
                                                       where  at.SubjectArea     = 'IBNR'
                                                              AND cus.SourceSystem = 'DRAGON'   
                                                              AND at.Treatment = 'CAT COVER' )  admn --  AccountingTreatmentid = 76
              ON ibnr.mbu = admn.LegalEntity           
       --     and ibnr.Company = admn.SourceLegalEntity     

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











