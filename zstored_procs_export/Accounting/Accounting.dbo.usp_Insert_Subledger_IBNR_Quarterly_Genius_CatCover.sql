-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_IBNR_Quarterly_Genius_CatCover

CREATE Procedure [dbo].[usp_Insert_Subledger_IBNR_Quarterly_Genius_CatCover]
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
**                DM_DataStandards.Genius.LegalEntityMapSunGL	
**					IBNR.dbo.stg_ADJ_Cat_Cover 
**
**      Treatments:
**					 'Quarterly Cat Cover'               AccountingTreatmentid = 98  US Business Only
**
** AccountingTreatmentid =  98
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     02/18/2011   CJ				          Initial Version
**     04/19/2011   VB						  DISABLED THE DATA QUALITY CHECKS
**     05/09/2011   VB						  The Query was picking "a.branchsubcode as BranchCode" for Legal Entity though we are mapping the data to Legal Entity
											  in the IBNR Query. Updated to use the Legal Entity from Sub Query
											  Changed the Else from ibnr.branch to ibnr.AssumedDIrectFlag for T8.
**     05/15/2013   VB						  Updated the Query for International to shift T1 from T1 to T0 to accomodate AWW Project.
**     05/30/2013   VB						  Added AWW logic where Appropriate and also removed T0 from everywhere
**     9/29/2015    DZ                        Add AAO logic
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

-------------------------------------------  Edit the Incomming Legal Entity and Branch Codes ----------------

---  The key fields for Cat cover need to be edited to ensure that the LegalEntity and Branch 
---  are valid.  If one row is not valid then exit the process and return an error 

-------------------------------------------------- US Business -----------------------------------------------------
----------------------------------------------  Edit US Sub Branch Code -----------------------------------------------		

--DISABLED BY VIKRAM ON 19-APR-2011			
		--Declare @BranchCodeUSCount int 					
		--Select @BranchCodeUSCount = count(*)  
		--from IBNR.dbo.stg_ADJ_Cat_Cover 	
		--Where PolicySource = 'Genius'
		--	and Branch = 'US'
		--   and  BranchSubCode not in 
		--   (Select Distinct BranchCode 
		--	   from  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] 
		--	  where active = 1)
			  
		--If (@@Error <> 0 )  
		--	  Begin 
  --				Set @ErrorMessage =  'Select1 Failed dbo.SunGL.usp_Subledger_IBNR Quarterly Cat Cover '  
		--		Set @ErrorSeverity = 16
		--		Set @ErrorState = 1	
		--		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
		--end 	      
			   	  	  
		--If ( @BranchCodeUSCount <> 0 )  
		--	  Begin 
  --				Set @ErrorMessage =  'Branch Code US Incorrectly Coded  dbo.SunGL.usp_Subledger_IBNR Quarterly Cat Cover '  
		--		Set @ErrorSeverity = 16
		--		Set @ErrorState = 1	
		--		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
		--end 	      	   	  	  
						   					  
------------------------------------------ Edit US Legal Entity -----------------------------------------------------

--DISABLED BY VIKRAM ON 19-APR-2011	

			--Declare @LegalEntityUSCount int
			--Select @LegalEntityUSCount = count(*)  
			--from IBNR.dbo.stg_ADJ_Cat_Cover 	
			--Where PolicySource = 'Genius'
			--	and Branch = 'US'
			--   and  BranchCode not in 
			--   (Select Distinct SUNGLLegalEntityCode 
			--	   from  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
			--	  where active = 1)

			--If (@@Error <> 0 )  
			--	  Begin 
  	--				Set @ErrorMessage =  'Select2 Failed dbo.SunGL.usp_Subledger_IBNR Quarterly Cat Cover '  
			--		Set @ErrorSeverity = 16
			--		Set @ErrorState = 1	
			--		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
			--end 	      
				   	  	  
			--If ( @LegalEntityUSCount <> 0 )  
			--	  Begin 
  	--				Set @ErrorMessage =  'Legal Entity US Incorrectly Coded  dbo.SunGL.usp_Subledger_IBNR Quarterly Cat Cover '  
			--		Set @ErrorSeverity = 16
			--		Set @ErrorState = 1	
			--		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
			--end 	      	   	  	  
						   			
-------------------------------------------------- International Business -----------------------------------------------------
----------------------------------------------  Edit International Branch Code -----------------------------------------------					

--DISABLED BY VIKRAM ON 19-APR-2011	
		--Declare @BranchCodeITCount int 					
		--Select @BranchCodeITCount = count(*)  
		--from IBNR.dbo.stg_ADJ_Cat_Cover 	
		--Where PolicySource = 'Genius'
		--	and Branch <> 'US'
		--   and  Branch not in 
		--   (Select Distinct BranchCode 
		--	   from  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] 
		--	  where active = 1)
			  
		--If (@@Error <> 0 )  
		--	  Begin 
  --				Set @ErrorMessage =  'Select3 Failed dbo.SunGL.usp_Subledger_IBNR Quarterly Cat Cover '  
		--		Set @ErrorSeverity = 16
		--		Set @ErrorState = 1	
		--		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
		--end 	      
			   	  	  
		--If ( @BranchCodeITCount <> 0 )  
		--	  Begin 
  --				Set @ErrorMessage =  'Branch Code ITNL Incorrectly Coded  dbo.SunGL.usp_Subledger_IBNR Quarterly Cat Cover '  
		--		Set @ErrorSeverity = 16
		--		Set @ErrorState = 1	
		--		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
		--end 	      	   	  	  
						   					  
------------------------------------------ Edit International Legal Entity -----------------------------------------------------

--DISABLED BY VIKRAM ON 19-APR-2011	
		--Declare @LegalEntityITCount int
		--Select @LegalEntityITCount = count(*)  
		--from IBNR.dbo.stg_ADJ_Cat_Cover 	
		--Where PolicySource = 'Genius'
		--	and Branch <> 'US'
		--   and  BranchCode not in 
		--   (Select Distinct SUNGLLegalEntityCode 
		--	   from  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
		--	  where active = 1)

		--If (@@Error <> 0 )  
		--	  Begin 
  --				Set @ErrorMessage =  'Select4 Failed dbo.SunGL.usp_Subledger_IBNR Quarterly Cat Cover '  
		--		Set @ErrorSeverity = 16
		--		Set @ErrorState = 1	
		--		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
		--end 	      
			   	  	  
		--If ( @LegalEntityITCount <> 0 )  
		--	  Begin 
  --				Set @ErrorMessage =  'Legal Entity INTL Incorrectly Coded  dbo.SunGL.usp_Subledger_IBNR Quarterly Cat Cover '  
		--		Set @ErrorSeverity = 16
		--		Set @ErrorState = 1	
		--		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
		--end 	      	   	  	  
						   		
-------------------------------------------------------------------------------------------------------------------------------------------	  	  
----------------------------------------  Insert Quarterly  Cat Cover  --- US Business -------------------------------------------------------------------
   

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
     ,admn.AccountCode													as AccountCode
     ,Convert(Varchar(10), getdate(),112)  						as TransactionDate
     ,Round(Amount * admn.Multiplier, 2)							as Amount
     ,CASE WHEN Amount > 0 
				 THEN CreditDebit ELSE ContraCreditDebit 
	  END																		as CreditDebit                      
     ,'USD'																	as CurrencyCode		-- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00)									as ConverstionRate	-- This will always be 1 for IBNR
     ,Round(Amount * admn.Multiplier, 2)							as OtherAmount		-- Same as above, no need to calculate currency exchange
     ,admn.JournalType                                                  as JournalType                             
     ,admn.JournalSource												as JournalSource
     ,admn.TransactionReference  									as TransactionReference				
     --,'ActuarialAdj' +  Substring(Period,6,2) + '.' + substring(Period,3,2) as Description 
     ,'IBNR ActuarialAdj ' +  Substring(Period,6,2) + substring(Period,3,2) as Description -- Updated Description
     --,ibnr.BranchCode														as LegalEntity   -- Legal Entity is a key field when creating the extract files, it determins the files name
     ,ibnr.LegalEntity as LegalEntity   -- Legal Entity is a key field when creating the extract files, it determins the files name
     ,Cast(' ' as varchar(15))                                           as ANAL_T0 --  not used
     ,Sun_T1_Code														as ANAL_T1  -- Business Type 
     ,Case when Sun_T2_Code = 'P1' then 'GEN'  Else Sun_T2_Code End																		as ANAL_T2  -- Line of Business
     ,cast(' ' as varchar(15))											as ANAL_T3   -- T3 not used 
     --,case when ibnr.AccidentYear is null then ' '  else ibnr.AccidentYear end as ANAL_T4   -- Accident Year
	--06/17/2011 : VB : As per Spec, if the Accident Year != Period, we should pass Accident Year as the T4 Code
	--,CASE
	--	When Convert(Varchar(15),AccidentYear) = LEFT(@PERIOD,4)  Then ' '
	--	Else Convert(Varchar(15),AccidentYear)
	--END AS ANAL_T4
	 ,Case when cast(AccidentYear as varchar(04)) = substring(@Period,1,4)   then ' '
		       else cast(AccidentYear as varchar(04)) 
     End AS ANAL_T4
     ,Case when ibnr.CatCode is null then ' '  else ibnr.CatCode end	
																				 as ANAL_T5   -- T5 not used
     ,cast(' ' as varchar(15))											 as ANAL_T6   -- T6 not used 
     ,UPPER(ibnr.BranchCode) 															as ANAL_T7   --Branch 
     --,case when ibnr.AssumedDIrectFlag is null then ' ' else ibnr.branch  end	as ANAL_T8  
     ,case when ibnr.AssumedDIrectFlag is null then ' ' else ibnr.AssumedDIrectFlag end	as ANAL_T8 --Changed the Else from ibnr.branch to ibnr.AssumedDIrectFlag
     --,case when ibnr.ASLOB is null then ' ' else ibnr.ASLOB end as ANAL_T9     
     ,' ' as ANAL_T9
      ,0                         												as SubjectToPooling				-- not used international
     ,0																			as SubjectToICP					-- not used international           
     ,0																			as SubjectToICPAssumption  -- not used international    
	 ,null																		as DueDate  -- We don't use Due Date for Premium, will use it for claims
     ,GETDATE()															as DateAdded	       
	 ,admn.SourceSystem                                               as SourceSystem
	 ,cast(' ' as varchar(75))                                           as Policy_Number  
FROM (SELECT Distinct  substring(ADJPeriod,1,4) + '0' + substring(ADJPeriod,6,2)                        
																				as Period, 
					legalmap.SUNGLLegalEntityCode					as LegalEntity, 
					Company												as SourceLegalEntity,
					AccidentYear,
					PolicySource,
					a.branch,
					a.branchsubcode                                     as BranchCode,
					CatCode,
					StateCode,
					AssumedDIrectFlag,
					Amount													 as Amount,
					ASLOB						                             as ASLOB ,
					Sun_T1_Code,																							-- UA Business Type
					Sun_T2_Code
			from IBNR.dbo.stg_ADJ_Cat_Cover a																	-- Fact table	
				 join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
						   on   legalmap.SUNGLLegalEntityCode = a.BranchCode
						   and legalmap.BranchCode = a.branchsubcode
						   and legalmap.active = 1
																	
			WHERE Amount <> 0 
			    and PolicySource = 'GENIUS'
			    and Branch =  'US'                                -- US Business Only 		
                        and substring(ADJPeriod,1,4) + '0' + substring(ADJPeriod,6,2) = @PERIOD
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
								cus.TransactionReference,
								cus.LegalEntity								as LegalEntity
								--,legal.LegalEntityCode						as SourceLegalEntity		
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.Genius.LegalEntityMapSunGL legal                -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						          -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment at                                           -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'CAT COVER')  admn --  AccountingTreatmentid = 76
	ON ibnr.LegalEntity = admn.LegalEntity		 
--	and ibnr.Company = admn.SourceLegalEntity     
If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed US Business Type dbo.SunGL.usp_Subledger_IBNR Quarterly Cat Cover '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      
	   	  		
----------------------------------------  Insert Quarterly  Cat Cover  --- International Business -------------------------------------------------------------------
   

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
     ,admn.AccountCode													as AccountCode
     ,Convert(Varchar(10), getdate(),112)  						as TransactionDate
     -- ,Round(Amount * admn.Multiplier, 2)							as Amount changed for AAO amount

	 , Round( Case when ibnr.LegalEntity = 'AHO' Then ibnr.Amount * admn.Multiplier/@ex_hkd
			                 when ibnr.LegalEntity = 'ASG' Then ibnr.Amount * admn.Multiplier/@ex_sgd
                        Else  ibnr.Amount * admn.Multiplier 	End ,2)
     ,CASE WHEN Amount > 0 
				 THEN CreditDebit ELSE ContraCreditDebit 
	  END																		as CreditDebit                      
     ,'USD'																	as CurrencyCode		-- This will always be USD for IBNR
	 , Case when ibnr.LegalEntity in ('AHO', 'ASG') then '' Else '1.0' End	as ConverstionRate	-- This will always be 1 for IBNR
    
     ,Round(Amount * admn.Multiplier, 2)							as OtherAmount		-- Same as above, no need to calculate currency exchange
     ,admn.JournalType                                                  as JournalType                             
     ,admn.JournalSource												as JournalSource
     ,admn.TransactionReference  									as TransactionReference		
     --,'ActuarialAdj' +  Substring(Period,6,2) + '.' + substring(Period,3,2) as Description 		
     ,'IBNR ActuarialAdj ' +  Substring(Period,6,2) + substring(Period,3,2) as Description 
     --,ibnr.BranchCode														as LegalEntity   -- Legal Entity is a key field when creating the extract files, it determins the files name
     ,ibnr.LegalEntity as LegalEntity   -- Legal Entity is a key field when creating the extract files, it determins the files name
     --,Cast(' ' as varchar(15))                                           as ANAL_T0 --  not used
     --,Sun_T1_Code														as ANAL_T1  -- Business Type 
     --Shifted T1 to T0 for AWW Project -- 15-Apr-2013 - VB
    ,'' as ANAL_T0 --  not used
			,CASE
						When ibnr.Sun_T1_Code IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
							cast(' ' as varchar(15))
						When ibnr.Sun_T1_Code IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
							ibnr.Sun_T1_Code
						When len(rtrim(ibnr.Sun_T1_Code)) = 3 AND SUBSTRING(ibnr.Sun_T1_Code,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
							ibnr.Sun_T1_Code
						Else cast(' ' as varchar(15))
			end as ANAL_T1    
    --,Cast(' ' as varchar(15)) as ANAL_T1  -- Business Type      
     ,Case when Sun_T2_Code = 'P1' then 'GEN'  Else Sun_T2_Code End																		as ANAL_T2  -- Line of Business
     ,cast(' ' as varchar(15))											as ANAL_T3   -- T3 not used 
     --,case when ibnr.AccidentYear is null then ' '  else ibnr.AccidentYear end as ANAL_T4   -- Accident Year
	--06/17/2011 : VB : As per Spec, if the Accident Year != Period, we should pass Accident Year as the T4 Code
	--,CASE
	--	When Convert(Varchar(15),AccidentYear) = LEFT(@PERIOD,4)  Then ' '
	--	Else Convert(Varchar(15),AccidentYear)
	--END AS ANAL_T4
	 ,Case when cast(AccidentYear as varchar(04)) = substring(@Period,1,4)   then ' '
		       else cast(AccidentYear as varchar(04)) 
     End AS ANAL_T4
     ,Case when ibnr.CatCode is null then ' '  else ibnr.CatCode end	
																				 as ANAL_T5   -- T5 not used
     ,cast(' ' as varchar(15))											 as ANAL_T6   -- T6 not used 
     ,ISNULL(branch.branchcode, '') 															as ANAL_T7   --Branch 
     --,case when ibnr.AssumedDIrectFlag is null then ' ' else ibnr.branch  	end	as ANAL_T8                                                           
     ,case when ibnr.AssumedDIrectFlag is null then ' ' else ibnr.AssumedDIrectFlag end	as ANAL_T8     --Changed the Else from ibnr.branch to ibnr.AssumedDIrectFlag                                                       
     --,case when ibnr.ASLOB is null then ' ' else ibnr.ASLOB end as ANAL_T9     
     ,' ' as ANAL_T9
     ,0                         												as SubjectToPooling				-- not used international
     ,0																			as SubjectToICP					-- not used international           
     ,0																			as SubjectToICPAssumption  -- not used international    
	 ,null																		as DueDate  -- We don't use Due Date for Premium, will use it for claims
     ,GETDATE()															as DateAdded	       
	 ,admn.SourceSystem                                               as SourceSystem
	 ,cast(' ' as varchar(75))                                           as Policy_Number  
     FROM (SELECT Distinct  substring(ADJPeriod,1,4) + '0' + substring(ADJPeriod,6,2)                        
																				as Period, 
					legalmap.SUNGLLegalEntityCode					as LegalEntity, 
					Company												as SourceLegalEntity,
					AccidentYear,
					PolicySource,
					a.branch,
					a.branchcode                                         as BranchCode,
					a.BranchSubCode,
					CatCode,
					StateCode,
					AssumedDIrectFlag,
					Amount													 as Amount,
					ASLOB						                             as ASLOB ,
					Sun_T1_Code,																							-- UA Business Type
					Sun_T2_Code
			from IBNR.dbo.stg_ADJ_Cat_Cover a																	-- Fact table	
					  join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
						   on   legalmap.SUNGLLegalEntityCode = Upper(a.BranchCode)
						  -- and legalmap.BranchCode = upper(a.branch)
						   and legalmap.active = 1
			WHERE Amount <> 0 
			    and PolicySource = 'GENIUS'
			    and Branch <>  'US' 
                and substring(ADJPeriod,1,4) + '0' + substring(ADJPeriod,6,2) = @PERIOD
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
								cus.TransactionReference,
								cus.LegalEntity								as LegalEntity
								--,legal.LegalEntityCode						as SourceLegalEntity		
							FROM  admin.AccountingTreatmentCustomizations cus
							inner join DM_DataStandard.Genius.LegalEntityMapSunGL legal                -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity  	
							Inner Join  admin.AccountingTreatmentControl cnt						          -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity   
							inner join  admin.AccountingTreatment at                                           -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'CAT COVER')  admn --  AccountingTreatmentid = 76
	ON ibnr.LegalEntity = admn.LegalEntity		 
--	and ibnr.Company = admn.SourceLegalEntity    
Left Join ( select distinct  EdwBranchCode,    BranchCode	
						FROM DM_DataStandard.SunGL.BranchMap Where Active = 1) Branch 
						on ibnr.BranchSubCode = branch.EDWBRANCHCODE  		
		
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
