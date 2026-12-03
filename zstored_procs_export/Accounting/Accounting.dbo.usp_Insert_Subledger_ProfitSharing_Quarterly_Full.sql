-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_ProfitSharing_Quarterly_Full










CREATE Procedure [dbo].[usp_Insert_Subledger_ProfitSharing_Quaterly_Full]
		
		
		 
	
	 

				
as				

Begin Try 
/**********************************************************************************
**     Name:    [dbo].[usp_Insert_Subledger_ProfitSharing_Quarterly]  for a specific period
**     Desc:    Inserts to the dbo Sub Ledger table 
**                 By Accounting Period = the Quater to be loaded
**                 Schedule Quaterly Day 5
** 
**     Tables:  SRC_DRW_DB.dbo.DW_PROFIT_SHARING_CALCS
**
**      Treatments:
**                 'Quarterly Profit Sharing'           AccountingTreatmentid = 76  
**
**
**     Date:         Author:              Description:
**     ----------    ------------         -------------------------------------
**     12/01/2010   CJ                        Created Procedure  
**     12/01/2010   CJ                        Subtract last quarter from current Quarter for Amount and Other Amount
**     01-13-2011   CJ                        Updaetd for SourceSystem
**
**********************************************************************************/
Declare @ErrorMessage varchar(2000)
		  ,@ErrorSeverity 	int 
		  ,@ErrorState	    int
		  ,@Accounting_Period datetime
		  
Set @ErrorMessage =  '  '  
Set @ErrorSeverity = 0
Set @ErrorState = 0	 

  	      
----------------------------------------  Insert Quarterly Profit Sharing -------------------------------------------
----------------  Right now Profit Sharing will only use Legal Entity DNA  -------------------------------------------        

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
    ,Cast(Datepart(year,ibnr.Period) as Char(04))  + '0' +	
	  REPLICATE('0',2 - LEN(Datepart(month,ibnr.Period))) +  Cast(Datepart(month,ibnr.Period) as char(02)) 
																												as AccountingPeriod
     ,admn.AccountCode																					as AccountCode
     ,Convert(Varchar(10), getdate(),112)  														as TransactionDate
     ,Round((ibnr.PROFITSHARINGAMT  - ibnr.PSAMTLASTQUARTER) * admn.Multiplier, 2)			as Amount
     ,CASE WHEN Round((ibnr.PROFITSHARINGAMT  - ibnr.PSAMTLASTQUARTER),2) > 0 
				 THEN CreditDebit ELSE ContraCreditDebit 
	  END																										as CreditDebit                      
     ,'USD'																									as CurrencyCode -- This will always be USD for IBNR
     ,CONVERT(decimal(10,8),1.00)																	as ConverstionRate -- This will always be 1 for IBNR
     ,Round((ibnr.PROFITSHARINGAMT  - ibnr.PSAMTLASTQUARTER) * admn.Multiplier, 2)	as OtherAmount -- Same as above, no need to calculate currency exchange
     ,admn.JournalType                                                                               
     ,admn.JournalSource
     ,Substring(PERIOD,5,2) + '.' + substring(PERIOD,3,2) + 'CNTCO' 							as TransactionReference
     ,ibnr.FINANCIAL_PRODUCT_GRP																	as Description
     ,ibnr.LegalEntity as LegalEntity                                              -- Legal Entity is a key field when creating the extract files, it determins the files name
     ,case when admn.AccountCode = '76131' then  'DE'	else ' ' end						as ANAL_T0 -- State Code
     ,'S'																										as ANAL_T1  -- Business Type 
	 ,'C5'																										as ANAL_T2  -- Line of Business
     ,cast(' ' as varchar(15))											as ANAL_T3   -- T3 not used 
     ,cast(' ' as varchar(15))											as ANAL_T4   -- Accident Year
     ,cast(' ' as varchar(15))											as ANAL_T5   -- T5 not used
     ,cast(' ' as varchar(15))											as ANAL_T6   -- T6 not used 
     ,'FARMGTN'																								as ANAL_T7 --Branch 
     ,'D'  																										AS ANAL_T8                                                            
     ,ibnr.ASLOB																							as ANAL_T9     
     ,0																										as SubjectToPooling
	 ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
     ,GETDATE() as DateAdded	
     ,'C5'                                                                                                 as CATA_LOB  
	 ,admn.SourceSystem                                                                          as SourceSystem
	 ,null                                                                                                 as Policy_Number 
FROM (SELECT Convert(Varchar(10), ACCOUTING_PERIOD,112) Period,   
				    ACCOUTING_PERIOD,
					'DNA'																							 as LegalEntity, 
					'DNA'																							 as SourceLegalEntity,
					a.FINANCIAL_PRODUCT_GRP,
					case  when a.FINANCIAL_PRODUCT_GRP is null then '  '
							when a.FINANCIAL_PRODUCT_GRP in ('MEDPL','PSYCH','LIFESCI','MMLTC') then 110
						    when a.FINANCIAL_PRODUCT_GRP in ('MEDIAOCC','PGUOCC',
																				'ALLIEDAPA','GLHARTANC',
																				'CASGLOCCS','CASGLOCCB',
																				'CASPROCCS','CASPROCCB',
																				'CASGLOCCSP','CASGLOCCBP',
																				'CASPROCCSP','CASPROCCBP') then 171
						    when a.FINANCIAL_PRODUCT_GRP in ('CASDBAB','CASFVWCB','CASDBAS','CASFVWCS') then 340
						    when a.FINANCIAL_PRODUCT_GRP in ('FIRES','FIREB') then 10
						    when a.FINANCIAL_PRODUCT_GRP in ('ALLIEDS','ALLIEDB') then 20
						    when a.FINANCIAL_PRODUCT_GRP in ('EARTHQS','EARTHQB') then 120
						    when a.FINANCIAL_PRODUCT_GRP in ('MACHINES','MACHINEB') then 270
						    when a.FINANCIAL_PRODUCT_GRP in ('INLANDS','INLANDB') then 90
						    when a.FINANCIAL_PRODUCT_GRP in ('APDS','APDB') then 212
							else 172 end																		as ASLOB,  
					cast(PROFITSHARINGAMT as decimal(19,2))										 as PROFITSHARINGAMT,
					cast(PSAMTLASTQUARTER as decimal(19,2))                                      as PSAMTLASTQUARTER
			from SRC_DRW_DB.dbo.DW_PROFIT_SHARING_CALCS a  -- Fact table	
	--		WHERE PERIOD = @PERIOD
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
								AND at.Treatment = 'Profit Sharing'
								and legal.legalentitycode = 'DNA'
								and cnt.legalentity = 'DNA'
								and cus.Legalentity = 'DNA')  admn --  AccountingTreatmentid = 76
							ON ibnr.Legalentity = admn.LegalEntity		 
				and ibnr.SourceLegalEntity = admn.SourceLegalEntity     
		
If @@Error <> 0 
      Begin 
  		Set @ErrorMessage =  'Insert Failed dbo.SunGL.usp_Insert Subledger_IBNR Quarterly Profit Sharing '  
		Set @ErrorSeverity = 16
		Set @ErrorState = 1	
		RAISERROR (@ErrorMessage, @ErrorSeverity, @ErrorState)
end 	      
	   

	   	  	   
-------------------------------------------------------------------------------------------------------------------------------------------	  	  
	        
 End Try
 
Begin Catch     
         EXEC etl.dbo.usp_SSIS_Raise_Error_Message @ErrorMessage 
End Catch 







































