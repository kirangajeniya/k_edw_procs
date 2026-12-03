-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_MiscFees

CREATE Procedure [dbo].[usp_Insert_Subledger_MiscFees]
	@Period varchar(07) 
 
				
as				
/**********************************************************************************
**     Name:    [dbo].[usp_Insert_Subledger_MiscFees_Full]  
**     Desc:    Inserts to the dbo Sub Ledger table 
**                 By Subject Area.  Subject Area is passed in as a variable. 
**                 By Accounting Period = the month to be loaded
** 
**     Tables: DARWIN..DW_ST.DARWIN_TRX, admin.AccountingTreatment, admin.AccountingTreatmentCustomizations
**                admin.AccountingTreatmentControl
**
**     Views:	
**					dbo.vw_AR_Payments_By_Account - Main View that calls the other views below:
**                      
**		Used By the SUNGL_Claim_Entries and SUNGL_Journal_Entries SSIS Packages    
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**     12/28/2010   CJ                        Removed Premium Tax DAC - Now run in it's own package  
**     01/13/2011   CJ                        Updated for Source System
**     07/01/2013   VB	                      Added AWW Logic for T1 Code
**     06/18/2014   VB	                      Included ASLOB Mapping to standerdize the ASLOB Codes
**
**********************************************************************************/

Begin Try 

Declare @ErrorMessage varchar(2000)
		  ,@ErrorSeverity 	int 
		  ,@ErrorState	    int
		  ,@Accounting_Period datetime
		  
Set @ErrorMessage =  '  '  
Set @ErrorSeverity = 0
Set @ErrorState = 0					  
----------------------------------------------------------------------------------------
--  Use this procedure to Insert New Darwin Misc Fees entries to the Accounting Database dbo.Subledger table
--  Pass in the Subject Area and AccountingPeriod.
--  Insert the rows from Darwin using the following views:
--  Insert the rows from Darwin using the following views:
-- 
--			dbo.vw_SunGL_Misc_Fees_By_Account_DRW
--			dbo.vw_SunGL_Commamt_By_Account_DRW
--         dbo.vw_SunGL_Premamt_By_Account_DRW
--			dbo.vw_SunGL_Surcharge_By_Account_DRW
--         dbo.vw_SunGL_Taxamt_By_Account_DRW
--         dbo.vw_SunGL_HandlingFees_By_Account_DRW
--
--        AccountingTreatmentID	SubjectArea	Treatment
--			23									Premium		Brokerage
--			24									Premium		Surcharges
--			26									Premium		Handling Fees
--			27									Premium		State Tax
--         28                                 Premium      MCare
--			29									Claims		Misc Fees
--
--
--  Pass back the SQLCode returned
----------------------------------------------------------------------------------------
--**     07/19/2012   VB	Added the Original Currency Columns for Misc, Surcharge and State Tax to come from Original Views
--**     09/25/2012   VB	Specifically excluded AWL data for State Tax as this amounts are to be picked up by IPT in a different accounting Treatment
--**     05/06/2012   VB	Added AWW Updates
------------------------------------------------   Misc Fees --------------------------------------------------			      


INSERT INTO [Accounting].[dbo].[SubLedger]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           --,[ConversionRate]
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
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number] )
select 
		CT.AccountingTreatmentID,
		CR.Accounting_Period                                 as AccountingPeriod,
		CT.AccountCode,
       Convert(int,(Convert(Varchar(08),GETDATE(),112))	)		as TransactionDate,  --convert today to an int date
       CR.Amount	* CT.Multiplier												as Amount,							--Misc Fee Amt
       case when CR.Amount  > 0 
			   then CT.CreditDebit 
			   else CT.ContraCreditDebit 
		end															as CreditDebit,
		--'USD'															as ConvesrionCode,			--This isn't multi currency yet, so this is hard coded
		CR.ConversionCode,
		
       --1.00															as ConverationRate,			--same as above,
       
       CR.OtherAmount * CT.Multiplier								as OtherAmount,				--Misc Fee Other Amount
       CT.JournalType                                            as JournalType,				--From Accounting customizations
       CT.JournalSource											as JournalSource,				--From Accounting customizations 
       CT.SunGardAccountCode								as TransactionReference,	--From Accounting Customizations	
       FinProdGrpCd												as Description,					--From Darwin based on SUBID
       CR.company													as LegalEntity,					--Derrived from Account Treatment table
	   Case 
				when CR.Company in ('DCI', 'DCS', 'DPR')  then CR.PolicyState 
				Else  '' 				
	   end as [ANAL_T0],					--State from policy Darwin Derrived from SUBID
	   CR.USE_ANAL_T1 as [ANAL_T1],					--US Business Type Darwin Derrived from SubID
	   Case 
				when CR.Company in ('DCI', 'DCS', 'DPR')  then CR.FinProdGrpCd 
				Else   REPLACE(Line_Of_Business,'P1','GEN') 				
	   end																as [ANAL_T2],					--Line of Business Non-Cata FinProd for Cata
	   ' '																as [ANAL_T3],					--Stays blank
       ' '																as [ANAL_T4],   --Stays blank
       ' '																as [ANAL_T5],   --Stays blank
       ' '																as [ANAL_T6],   --Stays blank
        BranchCD  	     											as [ANAL_T7],   --Branch/office
        AssumedDirect                                             as [ANAL_T8],   --Assumed/Direct
       isNULL(ASLOB,'')															as [ANAL_T9],   -- ASLOB Code
       null																as DueDate,		-- We don't need to use this field
      GETDATE()													as DateAdded,
      CT.SourceSystem                                          as SourceSystem,
      null                                                             as Policy_Number 
	 FROM (SELECT Accounting_Period, AR.FinProdGrpCd, ar.BranchCD, asmap.ASLOBCode as ASLOB, 
						 ar.PolicyState, ar.BusinessType, ar.AssumedDirect, ar.Line_Of_Business, ar.Company, ar.Amount,ar.OtherAmount,ar.ConversionCode
						 ,USE_ANAL_T1,AWWFLAG
						from  Accounting.dbo.vw_SunGL_Misc_Fees_By_Account_DRW ar			-- Fact table
							Left Outer Join DM_DataStandard.sungl.ASLOBMap ASMap on ASmap.EdwASLOBCode = rtrim(ltrim(ar.ASLOB))
						WHERE ACCOUNTING_PERIOD = @PERIOD 
						) AS  CR 
				JOIN (SELECT AT.AccountingTreatmentID, 
							cnt.AccountCode, 
							cnt.Multiplier, 
							cnt.CreditDebit, 
							cnt.ContraCreditDebit,
								'USD' AS CONVERSIONCODE, 1.00 AS CONVERSIONRATE, 
								cus.JournalType, 
								cus.JournalSource,
								cus.SourceSystem,  
								cnt.SunGardAccountCode,
								cus.LegalEntity	
							FROM admin.AccountingTreatmentCustomizations cus
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
					where  at.SubjectArea     = 'Claims'
					AND cus.SourceSystem = 'IVOS'		
					AND at.Treatment = 'Misc Fees') CT  -- Misc Fees
					ON CR.Company = CT.LegalEntity									--  The Accounting Period being loaded

 If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for Misc Fees table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_DRW] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	     										 
 

---------------------------------------  Surcharge ----------------------------------------------------
INSERT INTO [Accounting].[dbo].[SubLedger]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           --,[ConversionRate]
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
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number]  )
select 
		CT.AccountingTreatmentID,
		CR.Accounting_Period                                 as AccountingPeriod,
		CT.AccountCode,
       Convert(int,(Convert(Varchar(08),GETDATE(),112))	)		as TransactionDate,  --convert today to an int date
       CR.Amount	* CT.Multiplier												as Amount,							--Misc Fee Amt
       case when CR.Amount  > 0 
			   then CT.CreditDebit 
			   else CT.ContraCreditDebit 
		end															as CreditDebit,
		--'USD'															as ConvesrionCode,			--This isn't multi currency yet, so this is hard coded
		CR.ConversionCode,
       --1.00															as ConverationRate,			--same as above,
       CR.OtherAmount * CT.Multiplier								as OtherAmount,				--Misc Fee Other Amount
       CT.JournalType                                            as JournalType,				--From Accounting customizations
       CT.JournalSource											as JournalSource,				--From Accounting customizations 
       CT.SunGardAccountCode								as TransactionReference,	--From Accounting Customizations	
       FinProdGrpCd												as Description,					--From Darwin based on SUBID
       CR.company													as LegalEntity,					--Derrived from Account Treatment table
	   Case 
				when CR.Company in ('DCI', 'DCS', 'DPR')  then CR.PolicyState 
				Else  '' 				
	   end as [ANAL_T0],					--State from policy Darwin Derrived from SUBID
	   CR.USE_ANAL_T1 as [ANAL_T1],					--US Business Type Darwin Derrived from SubID
	   Case 
				when CR.Company in ('DCI', 'DCS', 'DPR')  then CR.FinProdGrpCd 
				Else   REPLACE(Line_Of_Business,'P1','GEN') 				
	   end																as [ANAL_T2],					--Line of Business Non-Cata FinProd for Cata
       ' '																as [ANAL_T3],					--Stays blank
       ' '																as [ANAL_T4],   --Stays blank
       ' '																as [ANAL_T5],   --Stays blank
       ' '																as [ANAL_T6],   --Stays blank
        BranchCD  	     											as [ANAL_T7],   --Branch/office
        AssumedDirect                                             as [ANAL_T8],   --Assumed/Direct
       isNULL(ASLOB,'')															as [ANAL_T9],   -- ASLOB Code
       null																as DueDate,		-- We don't need to use this field
      GETDATE()													as DateAdded,
      CT.SourceSystem                                          as SourceSystem,
      null                                                             as Policy_Number   
	 FROM (SELECT Accounting_Period, 
						 AR.FinProdGrpCd, 
						 ar.BranchCD, 
						 asmap.ASLOBCode as ASLOB, 
						 ar.PolicyState, 
						 ar.BusinessType, 
						 ar.AssumedDirect, 
						 ar.Line_Of_Business, 
						 ar.Company, 
						 ar.Amount,
						 ar.OtherAmount,
						 ar.ConversionCode
						 ,USE_ANAL_T1,AWWFLAG
						from  Accounting.dbo.vw_SunGL_Surcharge_By_Account_DRW	 ar -- Fact table
						Left Outer Join DM_DataStandard.sungl.ASLOBMap ASMap on ASmap.EdwASLOBCode = rtrim(ltrim(ar.ASLOB))
						WHERE ACCOUNTING_PERIOD = @PERIOD 
						) AS  CR 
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
								cus.LegalEntity	
							from  admin.AccountingTreatment at                                  -- Accounting Treatment
							Join  admin.AccountingTreatmentControl cnt						   -- Accounting Treatment Control	
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
							--join DM_DataStandard.SunGL.LegalEntityMap legal    			  --  Legal Entity Mapping for SunGL is being done in the view above	
							--		on    cnt.LegalEntity = legal.LegalEntityCode 									
		  					join admin.AccountingTreatmentCustomizations cus			 --  Accounting Treatment Customizations	
		  							on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and   cus.LegalEntity = cnt.LegalEntity						
					where  at.SubjectArea     = 'Premium'
					AND cus.SourceSystem = 'DRAGON'		
					AND at.Treatment = 'Surcharges'
					) CT  -- Surcharges
					ON CR.Company = CT.LegalEntity
					
					
 If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for Surcharges dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_DRW] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	      


-----------------------------------------  Prem Amt ----------------------------------------------------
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
--           ,[DueDate]
--           ,[DateAdded]
--           ,CATA_LOB)
--select 
--		CT.AccountingTreatmentID,
--		CR.Accounting_Period                                 as AccountingPeriod,
--		CT.AccountCode,
--       Convert(int,(Convert(Varchar(08),GETDATE(),112))	)		as TransactionDate,  --convert today to an int date
--       CR.Amount	* CT.Multiplier												as Amount,							--Misc Fee Amt
--       case when CR.Amount  > 0 
--			   then CT.CreditDebit 
--			   else CT.ContraCreditDebit 
--		end															as CreditDebit,
--		'USD'															as ConvesrionCode,			--This isn't multi currency yet, so this is hard coded
--       1.00															as ConverationRate,			--same as above,
--       CR.Amount * CT.Multiplier								as OtherAmount,				--Misc Fee Other Amount
--       CT.JournalType                                            as JournalType,				--From Accounting customizations
--       CT.JournalSource											as JournalSource,				--From Accounting customizations 
--       CT.SunGardAccountCode								as TransactionReference,	--From Accounting Customizations	
--       Case when FinProdGrpCd is null then ' ' else FinProdGrpCd end as Description,	--From Darwin based on SUBID
--       CR.company													as LegalEntity,					--Derrived from Account Treatment table
--	   PolicyState													as [ANAL_T0],					--State from policy Darwin Derrived from SUBID
--	   BusinessType    											as [ANAL_T1],					--US Business Type Darwin Derrived from SubID
--	  Case 
--				when CR.Company in ('DCI', 'DCS', 'DPR')  then CR.FinProdGrpCd 
--				Else   REPLACE(Line_Of_Business,'P1','GEN') 				
--	   end																as [ANAL_T2],					--Line of Business Non-Cata FinProd for Cata
--       ' '																as [ANAL_T3],					--Stays blank
--       ' '																as [ANAL_T4],   --Stays blank
--       ' '																as [ANAL_T5],   --Stays blank
--       ' '																as [ANAL_T6],   --Stays blank
--        BranchCD  	     											as [ANAL_T7],   --Branch/office
--        AssumedDirect                                             as [ANAL_T8],   --Assumed/Direct
--       ASLOB															as [ANAL_T9],   -- ASLOB Code
--       null																as DueDate,		-- We don't need to use this field
--      GETDATE()													as DateAdded,
--  REPLACE(Line_Of_Business,'P1','GEN')							as CATA_LOB
--	 FROM (SELECT Accounting_Period, AR.FinProdGrpCd, ar.BranchCD, asmap.ASLOBCode as ASLOB, 
--						 ar.PolicyState, ar.BusinessType, ar.AssumedDirect, ar.Line_Of_Business, ar.Company, ar.Amount
--						from  Accounting.dbo.vw_SunGL_Premamt_By_Account_DRW	 ar -- Fact table
--							Left Outer Join DM_DataStandard.sungl.ASLOBMap ASMap on ASmap.EdwASLOBCode = rtrim(ltrim(ar.ASLOB))
--						WHERE ACCOUNTING_PERIOD = @PERIOD 
--						) AS  CR 
--				JOIN (SELECT AT.AccountingTreatmentID, cnt.AccountCode, cnt.Multiplier, cnt.CreditDebit, cnt.ContraCreditDebit,
--								'USD' AS CONVERSIONCODE, 1.00 AS CONVERSIONRATE, cus.JournalType, cus.JournalSource, cnt.SunGardAccountCode,
--								cus.LegalEntity	
--							FROM admin.AccountingTreatmentCustomizations cus
--							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
--									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
--							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
--									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
--					where  at.SubjectArea     = 'Premium'
--					AND cus.SourceSystem = 'DRAGON'		
--					AND at.Treatment = 'Premium Tax DAC'
--					 ) CT  -- Premium Tax Dac
--					ON CR.Company = CT.LegalEntity
 
-- If @@Error <> 0 
--      Begin 
--  		Set @ErrorMessage =  'Insert Failed for Premium  Tax DAC table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_DRW] '  
--		Set @ErrorSeverity = 16
--		Set @ErrorState = 1	
--		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
--end 
	     


------------------------------------------- State Tax Code -----------------------------------------------------------
INSERT INTO [Accounting].[dbo].[SubLedger]
           ([AccountingTreatmentID]
           ,[Period]
           ,[AccountCode]
           ,[TransactionDate]
           ,[Amount]
           ,[DebitCredit]
           ,[ConversionCode]
           --,[ConversionRate]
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
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number]  )

SELECT 	CT.AccountingTreatmentID,
		CR.Accounting_Period,
		CT.AccountCode,
		Convert(int,(Convert(Varchar(08),GETDATE(),112))	)		as TransactionDate,
		       Case WHEN (PolicyState = 'KY') THEN  CR.Amount * CT.Multiplier * -1
			  WHEN (PolicyState <> 'KY') THEN  CR.Amount * CT.Multiplier * 1
		END															as Amount,	 
		       case  when (CR.Amount > 0 and (PolicyState	= 'KY'))    then ContraCreditDebit 
			   when (CR.Amount < 0 and (PolicyState	= 'KY'))    then CreditDebit 	
			   when (CR.Amount > 0 and (PolicyState	<> 'KY'))  then CreditDebit
			   when (CR.Amount < 0 and (PolicyState	<> 'KY'))  then ContraCreditDebit 
			   Else CreditDebit 	  	 
 		end		as CreditDebit,
 		CR.CONVERSIONCODE,
 		--CT.CONVERSIONRATE,
 		       Case WHEN (PolicyState = 'KY') THEN  CR.OtherAmount * CT.Multiplier	* -1
			  WHEN (PolicyState <> 'KY') THEN  CR.OtherAmount * CT.Multiplier	* 1
		END															as OtherAmount,
	   JournalType													as JournalType,				--From Accounting customizations
       JournalSource												as JournalSource,				--From Accounting customizations 
       Case WHEN (PolicyState = 'KY') THEN '91115'
				Else SunGardAccountCode 							    
	   End																as TransactionReference,	--From Accounting Customizations	
       FinProdGrpCd												as Description,					--From Darwin based on SUBID
       CR.company													as LegalEntity,					--Derrived from Account Treatment table
	   Case 
				when CR.Company in ('DCI', 'DCS', 'DPR')  then CR.PolicyState 
				Else  '' 				
	   end as [ANAL_T0],					--State from policy Darwin Derrived from SUBID
	   CR.USE_ANAL_T1 as [ANAL_T1],					--US Business Type Darwin Derrived from SubID
	   Case 
				when CR.Company in ('DCI', 'DCS', 'DPR')  then CR.FinProdGrpCd 
				Else   REPLACE(Line_Of_Business,'P1','GEN') 				
	   end																as [ANAL_T2],					--Line of Business Non-Cata FinProd for Cata
       ' '																as [ANAL_T3],					--Stays blank
       ' '																as [ANAL_T4],   --Stays blank
       ' '																as [ANAL_T5],   --Stays blank
       ' '																as [ANAL_T6],   --Stays blank
       CASE
			WHEN CR.Company in ('AWU','AUR','NUI','ARM','DPU','DEU','DSI','DVP','DNA','DCI', 'DCS', 'DPR') THEN BranchCD
			Else ''
		END as [ANAL_T7],   --Branch/office
		CASE
			WHEN CR.Company in ('AWU','AUR','NUI','ARM','DPU','DEU','DSI','DVP','DNA','DCI', 'DCS', 'DPR') THEN AssumedDirect
			Else ''
		END  as [ANAL_T8],   --Assumed/Direct
       isNULL(ASLOB,'')														as [ANAL_T9],   -- ASLOB Code
       null																as DueDate,		-- We don't need to use this field
      GETDATE()													as DateAdded,
      CT.SourceSystem                                          as SourceSystem,
      null                                                             as Policy_Number 
		 FROM (SELECT Accounting_Period, AR.FinProdGrpCd, ar.BranchCD, asmap.ASLOBCode as ASLOB, ar.PolicyState, ar.BusinessType, ar.AssumedDirect
						, ar.Line_Of_Business, ar.Company, ar.Amount,ar.OtherAmount,ar.ConversionCode,USE_ANAL_T1,AWWFLAG
						from  Accounting.dbo.vw_SunGL_Taxamt_By_Account_DRW  ar		-- Fact table
						Left Outer Join DM_DataStandard.sungl.ASLOBMap ASMap on ASmap.EdwASLOBCode = rtrim(ltrim(ar.ASLOB))
						WHERE ACCOUNTING_PERIOD = @PERIOD 
						AND ar.Company !='AWL'
						) AS  CR 
					JOIN (SELECT AT.AccountingTreatmentID, 
									cnt.AccountCode, 
									cnt.Multiplier, 
									cnt.CreditDebit, 
									cnt.ContraCreditDebit,
								     --'USD' AS CONVERSIONCODE, 
								     --1.00 AS CONVERSIONRATE, 
								     cus.JournalType, 
								     cus.JournalSource, 
								     cus.SourceSystem,   
								     cnt.SunGardAccountCode,
								cus.LegalEntity	
							FROM admin.AccountingTreatmentCustomizations cus
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
					where  at.SubjectArea     = 'Premium'
					AND cus.SourceSystem = 'DRAGON'		
					AND at.Treatment = 'State Tax') CT
					ON CR.Company = CT.LegalEntity
				
		 
 If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for State Tax table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_DRW] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	     		 
 
---------------------------------------  Comm Amt ----------------------------------------------------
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
--           ,[DueDate]
--           ,[DateAdded])
--select 
--		CT.AccountingTreatmentID,
--		CR.Accounting_Period                                 as AccountingPeriod,
--		CT.AccountCode,
--       Convert(int,(Convert(Varchar(08),GETDATE(),112))	)		as TransactionDate,  --convert today to an int date
--       CR.Amount	* CT.Multiplier												as Amount,							--Misc Fee Amt
--       case when CR.Amount  > 0 
--			   then CT.CreditDebit 
--			   else CT.ContraCreditDebit 
--		end															as CreditDebit,
--		'USD'															as ConvesrionCode,			--This isn't multi currency yet, so this is hard coded
--       1.00															as ConverationRate,			--same as above,
--       CR.Amount * CT.Multiplier								as OtherAmount,				--Misc Fee Other Amount
--       CT.JournalType                                            as JournalType,				--From Accounting customizations
--       CT.JournalSource											as JournalSource,				--From Accounting customizations 
--       CT.SunGardAccountCode								as TransactionReference,	--From Accounting Customizations	
--       case when FinProdGrpCd	is null then ' ' else FinProdGrpCd end as Description,	--From Darwin based on SUBID
--       CR.company													as LegalEntity,					--Derrived from Account Treatment table
--	   PolicyState													as [ANAL_T0],					--State from policy Darwin Derrived from SUBID
--	   BusinessType    											as [ANAL_T1],					--US Business Type Darwin Derrived from SubID
--	   Case 
--				when CR.Company in ('DCI', 'DCS', 'DPR')  then CR.FinProdGrpCd 
--				Else   REPLACE(Line_Of_Business,'P1','GEN') 				
--	   end																as [ANAL_T2],					--Line of Business Non-Cata FinProd for Cata
--       ' '																as [ANAL_T3],					--Stays blank
--       ' '																as [ANAL_T4],   --Stays blank
--       ' '																as [ANAL_T5],   --Stays blank
--       ' '																as [ANAL_T6],   --Stays blank
--        BranchCD  	     											as [ANAL_T7],   --Branch/office
--        AssumedDirect                                             as [ANAL_T8],   --Assumed/Direct
--       ASLOB															as [ANAL_T9],   -- ASLOB Code
--       null																as DueDate,		-- We don't need to use this field
--      GETDATE()													as DateAdded
  
--	 FROM (SELECT Accounting_Period, AR.FinProdGrpCd, ar.BranchCD, asmap.ASLOBCode as ASLOB, 
--						 ar.PolicyState, ar.BusinessType, ar.AssumedDirect, ar.Line_Of_Business, ar.Company, ar.Amount
--						from   Accounting.dbo.vw_SunGL_Commamt_By_Account_DRW 	ar -- Fact table
--							Left Outer Join DM_DataStandard.sungl.ASLOBMap ASMap on ASmap.EdwASLOBCode = rtrim(ltrim(ar.ASLOB))
--						WHERE ACCOUNTING_PERIOD = @PERIOD 
--						) AS  CR 
--				JOIN (SELECT AT.AccountingTreatmentID, cnt.AccountCode, cnt.Multiplier, cnt.CreditDebit, cnt.ContraCreditDebit,
--								'USD' AS CONVERSIONCODE, 1.00 AS CONVERSIONRATE, cus.JournalType, cus.JournalSource, cnt.SunGardAccountCode,
--								cus.LegalEntity	
--							FROM admin.AccountingTreatmentCustomizations cus
--							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
--									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
--							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
--									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
--					where  at.SubjectArea     = 'Premium'
--					AND cus.SourceSystem = 'DRAGON'		
--					AND  at.Treatment = 'Brokerage') CT  -- Brokerage Commission
--					ON CR.Company = CT.LegalEntity
 
--  If @@Error <> 0 
--      Begin 
--  		Set @ErrorMessage =  'Insert Failed for Brokerage table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_DRW] '  
--		Set @ErrorSeverity = 16
--		Set @ErrorState = 1	
--		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
--end 
	     

 
 --------------------------------------------------------  Handling Fees -------------------------------------------------------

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
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number]  )
select 
		CT.AccountingTreatmentID,
		CR.Accounting_Period                                 as AccountingPeriod,
		CT.AccountCode,
       Convert(int,(Convert(Varchar(08),GETDATE(),112))	)		as TransactionDate,  --convert today to an int date
       CR.Amount	* CT.Multiplier												as Amount,							--Misc Fee Amt
       case when CR.Amount  > 0 
			   then CT.CreditDebit 
			   else CT.ContraCreditDebit 
		end															as CreditDebit,
		'USD'															as ConvesrionCode,			--This isn't multi currency yet, so this is hard coded
       1.00															as ConverationRate,			--same as above,
       CR.Amount * CT.Multiplier								as OtherAmount,				--Misc Fee Other Amount
       CT.JournalType                                            as JournalType,				--From Accounting customizations
       CT.JournalSource											as JournalSource,				--From Accounting customizations 
       CT.SunGardAccountCode								as TransactionReference,	--From Accounting Customizations	
       FinProdGrpCd												as Description,					--From Darwin based on SUBID
       CR.company													as LegalEntity,					--Derrived from Account Treatment table
	   	   Case 
				when CR.Company in ('DCI', 'DCS', 'DPR')  then CR.PolicyState 
				Else  '' 				
	   end as [ANAL_T0],
	   CR.USE_ANAL_T1 as [ANAL_T1],					--US Business Type Darwin Derrived from SubID
	   Case 
				when CR.Company in ('DCI', 'DCS', 'DPR')  then CR.FinProdGrpCd 
				Else   REPLACE(Line_Of_Business,'P1','GEN') 				
	   end																as [ANAL_T2],					--Line of Business Non-Cata FinProd for Cata 
	   ' '																as [ANAL_T3],					--Stays blank
       ' '																as [ANAL_T4],   --Stays blank
       ' '																as [ANAL_T5],   --Stays blank
       ' '																as [ANAL_T6],   --Stays blank
        BranchCD  	     											as [ANAL_T7],   --Branch/office
        AssumedDirect                                             as [ANAL_T8],   --Assumed/Direct
       isNULL(ASLOB,'')															as [ANAL_T9],   -- ASLOB Code
       null																as DueDate,		-- We don't need to use this field
      GETDATE()													as DateAdded,
      CT.SourceSystem                                          as SourceSystem,
      null                                                             as Policy_Number
  
	 FROM (SELECT Accounting_Period, AR.FinProdGrpCd, ar.BranchCD, asmap.ASLOBCode as ASLOB, 
						 ar.PolicyState, ar.BusinessType, ar.AssumedDirect, ar.Line_Of_Business, ar.Company, ar.Amount,USE_ANAL_T1,AWWFLAG
						from   Accounting.dbo.vw_SunGL_HandlingFee_By_Account_DRW 	ar	 -- Fact table
						Left Outer Join DM_DataStandard.sungl.ASLOBMap ASMap on ASmap.EdwASLOBCode = rtrim(ltrim(ar.ASLOB))
						WHERE ACCOUNTING_PERIOD = @PERIOD 
						) AS  CR 
				JOIN (SELECT AT.AccountingTreatmentID, 
									cnt.AccountCode, 
									cnt.Multiplier, 
									cnt.CreditDebit, 
									cnt.ContraCreditDebit,
								'USD' AS CONVERSIONCODE, 
								1.00 AS CONVERSIONRATE, 
								cus.JournalType, 
								cus.JournalSource, 
								cus.SourceSystem,  
								cnt.SunGardAccountCode,
								cus.LegalEntity	
							FROM admin.AccountingTreatmentCustomizations cus
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
					where  at.SubjectArea     = 'Premium'
					AND cus.SourceSystem = 'DRAGON'		
					AND  at.Treatment = 'Handling Fees') CT  -- Brokerage Commission
					ON CR.Company = CT.LegalEntity
					
         
 If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for Handling Fees table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_DRW] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 					

 --------------------------------------------------------  MCare -------------------------------------------------------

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
           ,[DueDate]
           ,[DateAdded]
           ,[SourceSystem]
           ,[Policy_Number]  )
select 
		CT.AccountingTreatmentID,
		CR.Accounting_Period                                 as AccountingPeriod,
		CT.AccountCode,
       Convert(int,(Convert(Varchar(08),GETDATE(),112))	)		as TransactionDate,  --convert today to an int date
       CR.Amount	* CT.Multiplier												as Amount,							--Misc Fee Amt
       case when CR.Amount  > 0 
			   then CT.CreditDebit 
			   else CT.ContraCreditDebit 
		end															as CreditDebit,
		'USD'															as ConvesrionCode,			--This isn't multi currency yet, so this is hard coded
       1.00															as ConverationRate,			--same as above,
       CR.Amount * CT.Multiplier								as OtherAmount,				--Misc Fee Other Amount
       CT.JournalType                                            as JournalType,				--From Accounting customizations
       CT.JournalSource											as JournalSource,				--From Accounting customizations 
       CT.SunGardAccountCode								as TransactionReference,	--From Accounting Customizations	
       FinProdGrpCd												as Description,					--From Darwin based on SUBID
       CR.company													as LegalEntity,					--Derrived from Account Treatment table
	   Case 
				when CR.Company in ('DCI', 'DCS', 'DPR')  then CR.PolicyState 
				Else  '' 				
	   end as [ANAL_T0],
	   CR.USE_ANAL_T1 as [ANAL_T1],					--US Business Type Darwin Derrived from SubID
	   Case 
				when CR.Company in ('DCI', 'DCS', 'DPR')  then CR.FinProdGrpCd 
				Else   REPLACE(Line_Of_Business,'P1','GEN') 				
	   end																as [ANAL_T2],					--Line of Business Non-Cata FinProd for Cata
       ' '																as [ANAL_T3],					--Stays blank
       ' '																as [ANAL_T4],   --Stays blank
       ' '																as [ANAL_T5],   --Stays blank
       ' '																as [ANAL_T6],   --Stays blank
        BranchCD  	     											as [ANAL_T7],   --Branch/office
        AssumedDirect                                             as [ANAL_T8],   --Assumed/Direct
       isNULL(ASLOB,'')															as [ANAL_T9],   -- ASLOB Code
       null																as DueDate,		-- We don't need to use this field
      GETDATE()													as DateAdded,
      CT.SourceSystem                                          as SourceSystem,
      null                                                             as Policy_Number
  
	 FROM (SELECT Accounting_Period, AR.FinProdGrpCd, ar.BranchCD, asmap.ASLOBCode as ASLOB, 
						 ar.PolicyState, ar.BusinessType, ar.AssumedDirect, ar.Line_Of_Business, ar.Company, ar.Amount,USE_ANAL_T1,AWWFLAG
						from   Accounting.dbo.vw_SunGL_MCare_By_Account_DRW 	ar	 -- Fact table
							Left Outer Join DM_DataStandard.sungl.ASLOBMap ASMap on ASmap.EdwASLOBCode = rtrim(ltrim(ar.ASLOB))
						WHERE ACCOUNTING_PERIOD = @PERIOD 
						) AS  CR 
				JOIN (SELECT AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								'USD' AS CONVERSIONCODE, 
								1.00 AS CONVERSIONRATE, 
								cus.JournalType, 
								cus.JournalSource, 
								cus.SourceSystem,
								cnt.SunGardAccountCode,
								cus.LegalEntity	
							FROM admin.AccountingTreatmentCustomizations cus
							Inner Join  admin.AccountingTreatmentControl cnt						-- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
							inner join  admin.AccountingTreatment at                                  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
					where  at.SubjectArea     = 'Premium'
					AND cus.SourceSystem = 'DRAGON'		
					AND  at.Treatment = 'Mcare') CT  -- MCare Treatmentid = 28 
			ON CR.Company = CT.LegalEntity


          
 If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed for Mcare table dbo.Subledger in the Accounting Database from proc  dbo.[SunGL].[usp_Subledger_DRW] '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 
	        
 End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch
