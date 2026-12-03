-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_IBNR_Monthly







CREATE Procedure [dbo].[usp_Insert_Subledger_IBNR_Monthly]
		@Period Varchar(07) 
AS				
/**********************************************************************************
**     Name:    [dbo].[usp_Insert_Subledger_IBNR_Monthlyl]  for a given periods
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
**     05/27/2011   VB                        Disable the Code for the following Accounting Treatments as per Email from Jeff Dated 05/26/2011
**     07/18/2011   VB                        Disable the accounting treatment ID's 60, 62, as requested by Jenn by using Active Flag
**     07/28/2011   VB                        Updated the Logic for T0 to only send Stage for CATA and send BLANKS for NON-CATA
**     12/30/2011   VB                        Updated the Logic for Journal Type to pick up the YE Journal Type from Admin table for Treatment ID 36
**     01/09/2011   VB                        Reversed the update made for YE Journal Type for Treatment ID 36 after business came back to us
**     01/10/2011   VB                        Updated the Join to State Mapping and ASLOB Mapping to LEFT OUTER Join. Had issue with State for Canadian Business
**     01/19/2011   VB                        Modified the Query to AWAC SQL Procedure Template
**     02/17/2012   VB                        As requested by Peg, we put a Hardcoded Logic to pick the Sungard Account Code based on Account Code and T8. This cannot
**											  be done using Admin table due to T8 Code.
**     03/09/2012   VB                        Removed T8 for 60 and 62
											  Also for Treatments 61 and 34, put a Custom Logic to send the SunGard account codes for CATA in Transaction Reference.
											  Also for Treatments 61,34,60 and 62, for CATA Companies, send in the Accident Year in T4. For everything else, its BLANK
**     06/13/2012   VB						  Enabled the Code for 34, 61											  
**     09/01/2012   VB						  Added Code for Dragon International.
**     09/26/2012   VB                        Updated Treatment 33 and 36 for SME to send blanks to all T codes except T2 for AWL and Commented Dragon International For now.
**     10/03/2012   VB                        For DNA/LONDON, we were just passing from IBNR Table. Added Branch Map to pick LON instead of LONDON.
**     05/14/2013   VB						  Added AWW logic where Appropriate and also removed T0 from everywhere
**     08/14/2013   VB						  Updated the join to BranchMap to remove the join on US business type as T1 no longer has Business type only.
**     04/01/2011   VB						  Removed out the Exchange  logic
**     07/17/2014   DP						  Changes for the AccidentYear logic
**     09/11/2014   DP	                      Added logic for AWA Retro session.
**     10/30/2014   DP	                      Added logic to process sunguardaccountcode for CATA companies (AT=33)

**********************************************************************************/

	SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
    
Begin Try 

	BEGIN TRANSACTION
	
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
					 
					 , case when RiskLocationCountry ='CANADA' and ibnr.LegalEntity ='DNA' Then  Round(ibnr.GrossIBNRChange_Total/GC.ExchangeRate * admn.Multiplier,2)
					   Else 
							Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)				
					   End as Amount
					 ,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit ELSE admn.ContraCreditDebit END as CreditDebit 
					                      
					 ,'USD'  as CurrencyCode -- This will always be USD for IBNR
					  
					 ,case when RiskLocationCountry ='CANADA' and ibnr.LegalEntity ='DNA' Then NULL --GC.ExchangeRate
					  Else CONVERT(decimal(10,8),1.00) 
					  End as ConverstionRate -- This will always be 1 for IBNR
					 ,Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)	 as OtherAmount -- Same as above, no need to calculate currency exchange
					 ,Case when substring(ibnr.Period,5,3) = '012'
							then admn.JournalTypeYE
							else  admn.JournalType	
					 end as JournalType                                                                              
					 ,admn.JournalSource as JournalSource
					 --,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') then admn.SunGardAccountCode  --Cata Companies
						--	  Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   
					 -- End as TransactionReference
					  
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
					 End as Description
					 ,ibnr.LegalEntity	 as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name
					 ,case when RiskLocationCountry ='CANADA' and ibnr.LegalEntity ='DNA' Then  CP.Province_CD --ibnr.StateCode
					 Else 
						Case 
							when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then
								case when st.StateCode = '-9999' then '  ' 
										when st.StateCode is null then ' ' 
										else st.StateCode 
								end
							Else ' '
						End
					 End	as ANAL_T0 -- State Code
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
					 --,CASE WHEN ibnr.LegalEntity  ='AWL' THEN ''
					 --ELSE ibnr.ANAL_T1	 
					 --END as ANAL_T1  -- Business Type 
					 ,Case when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then ibnr.Description
							  when ibnr.ANAL_T2 = 'P1' then 'GEN' 
							  else ibnr.ANAL_T2	
					   end as ANAL_T2  -- Line of Business / Finprod for Cata 
					 ,cast(' ' as varchar(15)) as ANAL_T3 -- Analysis Code T3 is not use for Premium Booking
					 ,cast(' ' as varchar(15)) as ANAL_T4 -- Analysis Code T4 is not use for Premium Booking
					 ,cast(' ' as varchar(15)) as ANAL_T5 -- Analysis Code T5 is not use for Premium Booking
					 ,cast(' ' as varchar(15)) as ANAL_T6 -- Analysis Code T6 is not use for Premium Booking
					 ,CASE WHEN ibnr.LegalEntity  ='AWL' THEN ''
						Else ibnr.ANAL_T7 
					  END as ANAL_T7 --Branch 
					 ,CASE WHEN ibnr.LegalEntity  ='AWL' THEN ''
						 ELSE
							Case 
								When  ibnr.AssumedDirectFlag = '-9999' then ' '
       							Else	 ibnr.AssumedDirectFlag 
       						end	 
       					 END as ANAL_T8                                                            
				     ,CASE WHEN ibnr.LegalEntity  ='AWL' THEN ''
				       ELSE aslob.aslobcode 
				       END as ANAL_T9          
				     ,CASE WHEN ibnr.LegalEntity = 'DSI'  and ibnr.PolicyYear < 2010
							THEN 1 
							ELSE  0
						END	 as SubjectToPooling
				     ,null as DueDate -- We don't use Due Date for Premium, will use it for claims
				     ,GETDATE() as DateAdded
				     ,ibnr.ANAL_T2 as CATA_LOB
				     ,admn.SourceSystem  as SourceSystem
				     ,cast(' ' as varchar(75)) as Policy_Number              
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
											BM.BranchCode as ANAL_T7, GrossIBNRChange_Total,  CededIBNRChange_Total, PolicyYear
											,RiskLocationCountry
										from  IBNR.dbo.IBNR_Monthly_SunGL_Staging -- Fact table
										Join DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
													ON legal.EDWLegalEntityCode = LegalEntity 
										--Join DM_DataStandard.SunGL.BranchMap BM
										--			on BM.EdwBranchCode = ANAL_T7 And Upper(SubString(BM.EdwBusinessType,1,1)) = ANAL_T1															
										Join 
											(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
													on BM.EdwBranchCode = ANAL_T7										
										WHERE PolicySource = 'DRAGON' 
										and PERIOD = @PERIOD
										and (GrossIBNRChange_Total <> 0)) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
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
											inner join DM_DataStandard.SunGL.LegalEntityMap legal  -- Map Legal Entity Codes between EDW & SunGL
													ON legal.LegalEntityCode = cus.LegalEntity  	
											Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
													on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
													and    cnt.LegalEntity = legal.LegalEntityCode   
											inner join  admin.AccountingTreatment at -- Accounting Treatment
													on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
											where  at.SubjectArea     = 'IBNR'
												AND cus.SourceSystem = 'DRAGON'	
												AND at.Treatment = 'Monthly Gross IBNR')  admn --  AccountingTreatmentid = 33 
										ON ibnr.Legalentity = admn.LegalEntity	and ibnr.SourceLegalEntity = admn.SourceLegalEntity   
								LEFT OUTER JOIN
										DM_DataStandard.SunGL.StateMap st  -- Uses the Data Standard's State Mapping Tables
											ON ibnr.statecode = st.StateCode  -- Based on EDW's all cap State Name
								LEFT OUTER JOIN
									 DM_DataStandard.SunGL.ASLOBMap aslob  -- Uses the Data Standard's State Mapping Tables
											 ON ibnr.TransactionASLOB = aslob.edwASLOBCode 
											 
								Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC -- CADUSD fx rate
								       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
								       and GC.CurrencyCode ='CAD'   
								LEFT OUTER JOIN  DM_DataStandard.SunGL.CanadaProvinceMap CP
										ON CP.EDWLocationCode = IBNR.StateCode

					       
				----------------------------------------  Insert Monthly Gross ALAE IBNR Payments ---Treatment ID 34 ----------------------------------------
				
				--Disabled on 05/27/2011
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
					 
					 , case when RiskLocationCountry ='CANADA' and ibnr.LegalEntity ='DNA' Then Round(GROSS_ALAE_AMT/GC.ExchangeRate * admn.Multiplier,2)
					   Else 
					   Round(GROSS_ALAE_AMT * admn.Multiplier,2)
					   End as Amount
					 ,CASE WHEN GROSS_ALAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
					 ,'USD' as CurrencyCode -- This will always be USD for IBNR
					 
					 ,case when RiskLocationCountry ='CANADA' and ibnr.LegalEntity ='DNA' Then NULL -- GC.ExchangeRate
					 Else  CONVERT(decimal(10,8),1.00) 
					 End as ConverstionRate -- This will always be 1 for IBNR
					 ,Round(Cast(GROSS_ALAE_AMT as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
					 ,Case when substring(ibnr.Period,5,3) = '012'
							then admn.JournalTypeYE
							else  admn.JournalType	
					  end as JournalType                                                                                
					 ,admn.JournalSource
					 --,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') then admn.SunGardAccountCode  --Cata Companies
					--		  Else  'ALAE IBNR'   
					  --End as TransactionReference
					  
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
					  End as Description
					 ,ibnr.LegalEntity as LegalEntity -- Legal Entity is a key field when creating the extract files, it determins the files name
					 ,case when RiskLocationCountry ='CANADA' and ibnr.LegalEntity ='DNA' Then CP.Province_CD --ibnr.StateCode
					 Else 
					 Case 
						when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then
								case when st.StateCode = '-9999' then '  ' 
										when st.StateCode is null then ' ' 
										else st.StateCode 
								end
						Else ' '
					 End 
					 End as ANAL_T0 -- State Code     
					 --,ibnr.ANAL_T1 as ANAL_T1   -- Business Type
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
					  end as ANAL_T2  -- Line of Business / Finprod for Cata 
					 ,cast(' ' as varchar(15)) as ANAL_T3                 -- Analysis Code T3 is not use for Premium Booking
					 --,cast(' ' as varchar(15)) as ANAL_T4                 -- Analysis Code T4 is not use for Premium Booking
					 ,cast(
						Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') AND ibnr.AccidentYear = LEFT(@PERIOD,4)  Then '' --Cata Companies
						     when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') then ibnr.AccidentYear  --Cata Companies
							 Else  ''   
						End
					 as varchar(15)) as ANAL_T4 -- Analysis Code T4 gets accident year if its CATA	
					 ,cast(' ' as varchar(15)) as ANAL_T5                 -- Analysis Code T5 is not use for Premium Booking
					 ,cast(' ' as varchar(15)) as ANAL_T6                    -- Analysis Code T6 is not use for Premium Booking
					 ,CASE WHEN ibnr.LegalEntity  ='AWL' THEN ''
						Else ibnr.ANAL_T7 
					  END as ANAL_T7 --Branch 
					 ,CASE WHEN ibnr.LegalEntity  ='AWL' THEN ''
						 ELSE
							Case 
								When  ibnr.AssumedDirectFlag = '-9999' then ' '
       							Else	 ibnr.AssumedDirectFlag 
       						end	 
       					 END as ANAL_T8                                                            
				     ,CASE WHEN ibnr.LegalEntity  ='AWL' THEN ''
				       ELSE aslob.aslobcode 
				       END as ANAL_T9
					 --,ibnr.ANAL_T7 -as ANAL_T7   -- Branch
					 --,Case 
					--		When  AssumedDirectFlag = '-9999' then ' '
       				--		Else	 AssumedDirectFlag 
       				  --end as ANAL_T8                                                            
					 --,aslob.aslobcode as ANAL_T9            
					 ,CASE WHEN ibnr.LegalEntity = 'DSI'  and ibnr.PolicyYear < 2010
							THEN 1 
							ELSE  0
					  END as SubjectToPooling
					 ,null as DueDate -- We don't use Due Date for Premium, will use it for claims
					 ,GETDATE() as DateAdded
					 ,ibnr.ANAL_T2 as CATA_LOB
					 ,admn.SourceSystem as SourceSystem
					 ,cast(' ' as varchar(75)) as Policy_Number              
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
											BM.BranchCode as ANAL_T7, GROSS_ALAE_AMT,  CEDED_ALAE_AMT, PolicyYear
											,RiskLocationCountry
										from   IBNR.dbo.ALAE_Monthly_SunGL_Staging -- Fact table
										Join DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
													ON legal.EDWLegalEntityCode = LegalEntity
										--Join DM_DataStandard.SunGL.BranchMap BM
										--			on BM.EdwBranchCode = ANAL_T7 And Upper(SubString(BM.EdwBusinessType,1,1)) = ANAL_T1													 			
										Join 
											(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
													on BM.EdwBranchCode = ANAL_T7											
									WHERE PolicySource = 'DRAGON' 
										and PERIOD = @PERIOD
										and (GROSS_ALAE_AMT <> 0)) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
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
											inner join DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
													ON legal.ALAELegalEntityCode = cus.LegalEntity  	
											Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
													on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
													and    cnt.LegalEntity = legal.ALAELegalEntityCode   
											inner join  admin.AccountingTreatment at -- Accounting Treatment
													on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
											where  at.SubjectArea     = 'IBNR'
												AND cus.SourceSystem = 'DRAGON'	
												AND at.Treatment = 'Monthly Gross IBNR ALAE')  admn --  AccountingTreatmentid = 34 
								ON ibnr.Legalentity = admn.LegalEntity and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
							LEFT OUTER JOIN
									DM_DataStandard.SunGL.StateMap st -- Uses the Data Standard's State Mapping Tables
										ON ibnr.statecode = st.StateCode -- Based on EDW's all cap State Name
							LEFT OUTER JOIN
								 DM_DataStandard.SunGL.ASLOBMap aslob -- Uses the Data Standard's State Mapping Tables
										 ON ibnr.TransactionASLOB = aslob.edwASLOBCode   
										 
							Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC -- CADUSD fx rate
								       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
								       and GC.CurrencyCode ='CAD'
							LEFT OUTER JOIN  DM_DataStandard.SunGL.CanadaProvinceMap CP
										ON CP.EDWLocationCode = IBNR.StateCode   
 
				

				----------------------------------------  Insert Monthly IBNR ALEA Payments ----Accounting Treatment 61 ---------------------------------------
				
				--Disabled on 05/27/2011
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
					 
					 ,case when RiskLocationCountry ='CANADA' and ibnr.LegalEntity ='DNA'  Then Round(GROSS_ALAE_AMT/Gc.ExchangeRate * admn.Multiplier, 2)
					  Else Round(GROSS_ALAE_AMT * admn.Multiplier, 2) 
					  End as Amount
					  
					 ,CASE WHEN GROSS_ALAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
					 ,'USD' as CurrencyCode -- This will always be USD for IBNR
					 ,case when RiskLocationCountry ='CANADA' and ibnr.LegalEntity ='DNA' Then NULL --GC.ExchangeRate
					 Else  CONVERT(decimal(10,8),1.00) 
					 End as ConverstionRate -- This will always be 1 for IBNR
					 ,Round(Cast(GROSS_ALAE_AMT as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
					 ,Case when substring(ibnr.Period,5,3) = '012'
							then admn.JournalTypeYE
							else  admn.JournalType	
					  end as JournalType                                                                                          
					 ,admn.JournalSource
					 --,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') then admn.SunGardAccountCode  --Cata Companies
					--		  Else  'ALAE IBNR'   
					  --End as TransactionReference
					  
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
					  End as Description
					 ,ibnr.LegalEntity as LegalEntity -- Legal Entity is a key field when creating the extract files, it determins the files name
					 ,case when RiskLocationCountry ='CANADA' Then CP.Province_CD  --ibnr.StateCode
					 Else 
					 Case 
						when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then
								case when st.StateCode = '-9999' then '  ' 
										when st.StateCode is null then ' ' 
										else st.StateCode 
								end
					 	Else ' '
					  End 
					  End as ANAL_T0 -- State Code
					 --,ibnr.ANAL_T1 as ANAL_T1       -- Business Type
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
					  end as ANAL_T2  -- Line of Business / Finprod for Cata 
					 ,cast(' ' as varchar(15)) as ANAL_T3 -- Analysis Code T3 is not use for Premium Booking
					 --,cast(' ' as varchar(15)) as ANAL_T4 -- Analysis Code T4 is not use for Premium Booking
					 ,cast(
						Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') AND ibnr.AccidentYear = LEFT(@PERIOD,4)  Then '' --Cata Companies
						     when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') then ibnr.AccidentYear  --Cata Companies
							 Else  ''   
						End
					 as varchar(15)) as ANAL_T4 -- Analysis Code T4 gets accident year if its CATA					 					 
					 ,cast(' ' as varchar(15)) as ANAL_T5 -- Analysis Code T5 is not use for Premium Booking
					 ,cast(' ' as varchar(15)) as ANAL_T6 -- Analysis Code T6 is not use for Premium Booking
					 ,CASE WHEN ibnr.LegalEntity  ='AWL' THEN ''
						Else ibnr.ANAL_T7 
					  END as ANAL_T7 --Branch 
					 ,CASE WHEN ibnr.LegalEntity  ='AWL' THEN ''
						 ELSE
							Case 
								When  ibnr.AssumedDirectFlag = '-9999' then ' '
       							Else	 ibnr.AssumedDirectFlag 
       						end	 
       					 END as ANAL_T8                                                            
				     ,CASE WHEN ibnr.LegalEntity  ='AWL' THEN ''
				       ELSE aslob.aslobcode 
				       END as ANAL_T9
					 ,CASE WHEN ibnr.LegalEntity = 'DSI'  and ibnr.PolicyYear < 2010
							THEN 1 
							ELSE  0
					  END as SubjectToPooling
					 ,null as DueDate  -- We don't use Due Date for Premium, will use it for claims
					 ,GETDATE() as DateAdded
					 ,ibnr.ANAL_T2 as CATA_LOB
					 ,admn.SourceSystem as SourceSystem
					 ,cast(' ' as varchar(75))as Policy_Number              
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
											BM.BranchCode as ANAL_T7, GROSS_ALAE_AMT,  CEDED_ALAE_AMT, PolicyYear
											,RiskLocationCountry
										from   IBNR.dbo.ALAE_Monthly_SunGL_Staging -- Fact table
										Join DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
													ON legal.EDWLegalEntityCode = LegalEntity
										--Join DM_DataStandard.SunGL.BranchMap BM
										--			on BM.EdwBranchCode = ANAL_T7 And Upper(SubString(BM.EdwBusinessType,1,1)) = ANAL_T1													  		
										Join 
											(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
													on BM.EdwBranchCode = ANAL_T7											
							WHERE PolicySource = 'DRAGON' 
										and PERIOD = @PERIOD
										and (GROSS_ALAE_AMT <> 0)) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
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
											inner join DM_DataStandard.SunGL.LegalEntityMap legal  -- Map Legal Entity Codes between EDW & SunGL
													ON legal.ALAELegalEntityCode = cus.LegalEntity  	
											Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
													on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
													and    cnt.LegalEntity = legal.ALAELegalEntityCode   
											inner join  admin.AccountingTreatment at -- Accounting Treatment
													on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
											where  at.SubjectArea     = 'IBNR'
												AND cus.SourceSystem = 'DRAGON'	
												AND at.Treatment = 'Monthly IBNR ALAE')  admn --  AccountingTreatmentid = 61 
								ON ibnr.Legalentity = admn.LegalEntity and ibnr.SourceLegalEntity = admn.SourceLegalEntity      
							LEFT OUTER JOIN
									DM_DataStandard.SunGL.StateMap st -- Uses the Data Standard's State Mapping Tables
										ON ibnr.statecode = st.StateCode -- Based on EDW's all cap State Name
							LEFT OUTER JOIN
								 DM_DataStandard.SunGL.ASLOBMap aslob  -- Uses the Data Standard's State Mapping Tables
										 ON ibnr.TransactionASLOB = aslob.edwASLOBCode   
										 
							Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC -- CADUSD fx rate
								       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
								       and GC.CurrencyCode ='CAD' 
						    LEFT OUTER JOIN  DM_DataStandard.SunGL.CanadaProvinceMap CP
										ON CP.EDWLocationCode = IBNR.StateCode  
  
					      	      
				 
				----------------------------------------  Insert Monthly CEDED IBNR Payments ----Teratment ID 35 US Business (NO AWA Data) ---------------------------------------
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
					 
					 ,case when RiskLocationCountry='CANADA' and ibnr.LegalEntity ='DNA'  then  Round(CededIBNRChange_Total/GC.ExchangeRate * admn.Multiplier, 2)
					 Else Round(CededIBNRChange_Total * admn.Multiplier, 2)  
					 End as Amount
					 ,CASE WHEN CededIBNRChange_Total > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
					 ,'USD' as CurrencyCode -- This will always be USD for IBNR
					 
					 ,case when RiskLocationCountry='CANADA' and ibnr.LegalEntity ='DNA' then NULL --GC.ExchangeRate
					 Else  CONVERT(decimal(10,8),1.00) End as ConverstionRate -- This will always be 1 for IBNR if not canada data
					 ,Round(Cast(CededIBNRChange_Total as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
					 ,Case when substring(ibnr.Period,5,3) = '012'
							then admn.JournalTypeYE
							else  admn.JournalType	
					  end as JournalType                                                                              
					 ,admn.JournalSource
					  ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') then admn.SunGardAccountCode  --Cata Companies
							  Else  'CEDE IBNR'   
					  End as TransactionReference
					 ,Case when  PolicySource = 'DRAGON' then ibnr.Description
							Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
					 End as Description
					  ,ibnr.LegalEntity as LegalEntity -- Legal Entity is a key field when creating the extract files, it determins the files name
					 ,case when RiskLocationCountry='CANADA' and ibnr.LegalEntity ='DNA' then  CP.Province_CD --ibnr.StateCode
					 Else
					 Case 
						when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then
								case when st.StateCode = '-9999' then '  ' 
										when st.StateCode is null then ' ' 
										else st.StateCode 
								end
						Else ' '
					 End	
					 End as ANAL_T0 -- State Code
					 --,ibnr.ANAL_T1 as ANAL_T1   -- Business Type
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
					 end as ANAL_T2  -- Line of Business / Finprod for Cata 
					 ,cast(' ' as varchar(15)) as ANAL_T3                 -- Analysis Code T3 is not use for Premium Booking
					 ,cast(' ' as varchar(15)) as ANAL_T4                 -- Analysis Code T4 is not use for Premium Booking
					 ,cast(' ' as varchar(15)) as ANAL_T5                 -- Analysis Code T5 is not use for Premium Booking
					 ,cast(' ' as varchar(15)) as ANAL_T6                    -- Analysis Code T6 is not use for Premium Booking
					 ,CASE WHEN ibnr.LegalEntity  ='AWL' THEN ''
						Else ibnr.ANAL_T7 
					  END as ANAL_T7 --Branch 
					 ,CASE WHEN ibnr.LegalEntity  ='AWL' THEN ''
						 ELSE
							Case 
								When  ibnr.AssumedDirectFlag = '-9999' then ' '
       							Else	 ibnr.AssumedDirectFlag 
       						end	 
       					 END as ANAL_T8                                                            
				     ,CASE WHEN ibnr.LegalEntity  ='AWL' THEN ''
				       ELSE aslob.aslobcode 
				       END as ANAL_T9
					 ,CASE WHEN ibnr.LegalEntity = 'DSI'  and ibnr.PolicyYear < 2010
							THEN 1 
							ELSE  0
					 END as SubjectToPooling
					 ,null as DueDate -- We don't use Due Date for Premium, will use it for claims
					 ,GETDATE() as DateAdded
					 ,ibnr.ANAL_T2 as CATA_LOB
					 ,admn.SourceSystem as SourceSystem
					 ,cast(' ' as varchar(75)) as Policy_Number              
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
											BM.BranchCode as ANAL_T7, GrossIBNRChange_Total,  CededIBNRChange_Total, PolicyYear
											,RiskLocationCountry
										from  IBNR.dbo.IBNR_Monthly_SunGL_Staging -- Fact table
										Join DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
													ON legal.EDWLegalEntityCode = LegalEntity
										--Join DM_DataStandard.SunGL.BranchMap BM
										--			on BM.EdwBranchCode = ANAL_T7 And Upper(SubString(BM.EdwBusinessType,1,1)) = ANAL_T1													 		
										Join 
											(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
													on BM.EdwBranchCode = ANAL_T7											
								WHERE PolicySource = 'DRAGON' 
										and PERIOD = @PERIOD
										--AND ANAL_T1 <> 'I'   -- Only include US busuiness (I == International)
										and (CededIBNRChange_Total <> 0)) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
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
											inner join DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
													ON legal.LegalEntityCode = cus.LegalEntity  	
											Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
													on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
													and    cnt.LegalEntity = legal.LegalEntityCode   
											inner join  admin.AccountingTreatment at -- Accounting Treatment
													on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
											where  at.SubjectArea     = 'IBNR'
												AND cus.SourceSystem = 'DRAGON'	
												AND at.Treatment = 'Monthly Ceded IBNR'
												AND cus.LegalEntity <> 'AWA' )  admn --  AccountingTreatmentid = 35 
								ON ibnr.Legalentity = admn.LegalEntity and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
							LEFT OUTER JOIN
									DM_DataStandard.SunGL.StateMap st  -- Uses the Data Standard's State Mapping Tables
										ON ibnr.statecode = st.StateCode  -- Based on EDW's all cap State Name
							LEFT OUTER JOIN
								 DM_DataStandard.SunGL.ASLOBMap aslob  -- Uses the Data Standard's State Mapping Tables
										 ON ibnr.TransactionASLOB = aslob.edwASLOBCode  
										 
							Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC -- CADUSD fx rate
								       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
								       and GC.CurrencyCode ='CAD'  
						    LEFT OUTER JOIN  DM_DataStandard.SunGL.CanadaProvinceMap CP
										ON CP.EDWLocationCode = IBNR.StateCode 

			----------------------------------------  Insert Monthly CEDED IBNR Payments ----Teratment ID 35 US Business (AWA Data) ---------------------------------------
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
							 ,case when RiskLocationCountry='CANADA' and ibnr.LegalEntity ='DNA' then  Round(CededIBNRChange_Total/GC.ExchangeRate * admn.Multiplier, 2)
							 Else Round(CededIBNRChange_Total * admn.Multiplier, 2)  
							 End as Amount
							 ,CASE WHEN CededIBNRChange_Total > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
							 ,'USD' as CurrencyCode -- This will always be USD for IBNR					 
							 ,case when RiskLocationCountry='CANADA' and ibnr.LegalEntity ='DNA' then NULL --GC.ExchangeRate
							 Else  CONVERT(decimal(10,8),1.00) End as ConverstionRate -- This will always be 1 for IBNR if not canada data
							 ,Round(Cast(CededIBNRChange_Total as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
							 ,Case when substring(ibnr.Period,5,3) = '012'
									then admn.JournalTypeYE
									else  admn.JournalType	
							  end as JournalType                                                                              
							 ,admn.JournalSource
							  ,'CEDE IBNR'  as TransactionReference
							 ,Case when  PolicySource = 'DRAGON' then ibnr.Description
									Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
							 End as Description
							  ,ibnr.LegalEntity as LegalEntity -- Legal Entity is a key field when creating the extract files, it determins the files name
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
							 ,cast(' ' as varchar(15)) as ANAL_T3                 -- Analysis Code T3 is not use for Premium Booking
							 ,cast(' ' as varchar(15)) as ANAL_T4                 -- Analysis Code T4 is not use for Premium Booking
							 ,cast(' ' as varchar(15)) as ANAL_T5                 -- Analysis Code T5 is not use for Premium Booking
							 ,cast(' ' as varchar(15)) as ANAL_T6                    -- Analysis Code T6 is not use for Premium Booking
							 ,CASE WHEN ibnr.LegalEntity  ='AWL' THEN ''
								Else ibnr.ANAL_T7 
							  END as ANAL_T7 --Branch 
							 ,cast(' ' as varchar(15)) as ANAL_T8                                                            
							 ,cast(' ' as varchar(15)) as ANAL_T9          
							 ,0 as SubjectToPooling
							 ,null as DueDate -- We don't use Due Date for Premium, will use it for claims
							 ,GETDATE() as DateAdded
							 ,ibnr.ANAL_T2 as CATA_LOB
							 ,admn.SourceSystem as SourceSystem
							 ,cast(' ' as varchar(75)) as Policy_Number              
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
											BM.BranchCode as ANAL_T7, GrossIBNRChange_Total,  CededIBNRChange_Total, PolicyYear
											,RiskLocationCountry
										from  IBNR.dbo.IBNR_Monthly_SunGL_Staging -- Fact table
										Join DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
													ON legal.EDWLegalEntityCode = LegalEntity
										--Join DM_DataStandard.SunGL.BranchMap BM
										--			on BM.EdwBranchCode = ANAL_T7 And Upper(SubString(BM.EdwBusinessType,1,1)) = ANAL_T1													 		
										Join 
											(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
													on BM.EdwBranchCode = ANAL_T7											
								WHERE PolicySource = 'DRAGON' 
										and PERIOD = @PERIOD
										--AND ANAL_T1 <> 'I'   -- Only include US busuiness (I == International)
										and (CededIBNRChange_Total <> 0)) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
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
											inner join DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
													ON legal.LegalEntityCode = cus.LegalEntity  	
											Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
													on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
													and    cnt.LegalEntity = legal.LegalEntityCode   
											inner join  admin.AccountingTreatment at -- Accounting Treatment
													on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
											where  at.SubjectArea     = 'IBNR'
												AND cus.SourceSystem = 'DRAGON'	
												AND at.Treatment = 'Monthly Ceded IBNR'
												AND CUS.LegalEntity = 'AWA' )  admn --  AccountingTreatmentid = 35 
								ON ibnr.Legalentity = admn.LegalEntity and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
							LEFT OUTER JOIN
									DM_DataStandard.SunGL.StateMap st  -- Uses the Data Standard's State Mapping Tables
										ON ibnr.statecode = st.StateCode  -- Based on EDW's all cap State Name
							LEFT OUTER JOIN
								 DM_DataStandard.SunGL.ASLOBMap aslob  -- Uses the Data Standard's State Mapping Tables
										 ON ibnr.TransactionASLOB = aslob.edwASLOBCode  
										 
							Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC -- CADUSD fx rate
								       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
								       and GC.CurrencyCode ='CAD'  
						    LEFT OUTER JOIN  DM_DataStandard.SunGL.CanadaProvinceMap CP
										ON CP.EDWLocationCode = IBNR.StateCode 
				
				    
     
----------------------------------------  Insert Monthly CEDED IBNR Payments ----Teratment ID 35 INTERNATIONAL ---------------------------------------
/*				INSERT INTO [Accounting].[dbo].[SubLedger]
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
					  end as JournalType                                                                              
					 ,admn.JournalSource
					  ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') then admn.SunGardAccountCode  --Cata Companies
							  Else  'CEDE IBNR'   
					  End as TransactionReference
					 ,Case when  PolicySource = 'DRAGON' then ibnr.Description
							Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
					 End as Description
					  ,ibnr.LegalEntity as LegalEntity -- Legal Entity is a key field when creating the extract files, it determins the files name
					,cast(' ' as varchar(15)) 	as ANAL_T0 -- not needed for Internaltional
					,cast(' ' as varchar(15)) 	as ANAL_T1 -- not needed for Internaltional
					,Case when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then ibnr.Description
					  when ibnr.ANAL_T2 = 'P1' then 'GEN' 
					  else ibnr.ANAL_T2	
					 end as ANAL_T2  -- Line of Business / Finprod for Cata 
					,cast(' ' as varchar(15)) 	as ANAL_T3      -- not needed for Internaltional
					,cast(' ' as varchar(15)) 	as ANAL_T4      -- not needed for Internaltional
					,cast(' ' as varchar(15)) 	as ANAL_T5      -- not needed for Internaltional
					,cast(' ' as varchar(15)) 	as ANAL_T6      -- not needed for Internaltional
					,cast(' ' as varchar(15)) 	as ANAL_T7      -- not needed for Internaltional
					,cast(' ' as varchar(15))  AS ANAL_T8      -- not needed for Internaltional           
					,cast(' ' as varchar(15))  as ANAL_T9      -- not needed for Internaltional 
					 ,CASE WHEN ibnr.LegalEntity = 'DSI'  and ibnr.PolicyYear < 2010
							THEN 1 
							ELSE  0
					 END as SubjectToPooling
					 ,null as DueDate -- We don't use Due Date for Premium, will use it for claims
					 ,GETDATE() as DateAdded
					 ,ibnr.ANAL_T2 as CATA_LOB
					 ,admn.SourceSystem as SourceSystem
					 ,cast(' ' as varchar(75)) as Policy_Number              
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
											ANAL_T7, GrossIBNRChange_Total,  CededIBNRChange_Total, PolicyYear
										from  IBNR.dbo.IBNR_Monthly_SunGL_Staging -- Fact table
										join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
											on   legalmap.LegalEntityCode = LegalEntity  -- match on legal Entity from IBNR 
											and legalmap.BranchCode = ANAL_T7 -- match on Branch  
											and legalmap.active = 1				
								WHERE PolicySource = 'DRAGON' 
										and PERIOD = @PERIOD
										AND ANAL_T1 = 'I'   -- (I == International)
										and (CededIBNRChange_Total <> 0)) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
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
											inner join DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
													ON legal.LegalEntityCode = cus.LegalEntity  	
											Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
													on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
													and    cnt.LegalEntity = legal.LegalEntityCode   
											inner join  admin.AccountingTreatment at -- Accounting Treatment
													on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
											where  at.SubjectArea     = 'IBNR'
												AND cus.SourceSystem = 'DRAGON'	
												AND at.Treatment = 'Monthly Ceded IBNR')  admn --  AccountingTreatmentid = 35 
								ON ibnr.Legalentity = admn.LegalEntity and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
							LEFT OUTER JOIN
									DM_DataStandard.SunGL.StateMap st  -- Uses the Data Standard's State Mapping Tables
										ON ibnr.statecode = st.StateCode  -- Based on EDW's all cap State Name
							LEFT OUTER JOIN
								 DM_DataStandard.SunGL.ASLOBMap aslob  -- Uses the Data Standard's State Mapping Tables
										 ON ibnr.TransactionASLOB = aslob.edwASLOBCode 
*/
					      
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
					 ,Case when RiskLocationCountry = 'CANADA' and ibnr.LegalEntity ='DNA' Then Round(CEDED_ALAE_AMT/Gc.ExchangeRate * admn.Multiplier, 2)
					 Else Round(CEDED_ALAE_AMT * admn.Multiplier, 2) 
					 End as Amount
					 ,CASE WHEN CEDED_ALAE_AMT  > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
					 ,'USD' as CurrencyCode -- This will always be USD for IBNR
					 ,Case when RiskLocationCountry = 'CANADA' and ibnr.LegalEntity ='DNA' Then NULL --GC.ExchangeRate
					 Else CONVERT(decimal(10,8),1.00) 
					 End as ConverstionRate -- This will always be 1 for IBNR
					 ,Round(Cast(CEDED_ALAE_AMT as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
					 ,Case when substring(ibnr.Period,5,3) = '012'
							then admn.JournalTypeYE
							else  admn.JournalType	
					 end as JournalType                                                                        
					 ,admn.JournalSource
					 ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') then admn.SunGardAccountCode  --Cata Companies
							  Else  'CEDE ALAE'   
					  End as TransactionReference
					 ,Case when  PolicySource = 'DRAGON' then ibnr.Description
							Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
					 End as Description
					 ,ibnr.LegalEntity as LegalEntity  -- Legal Entity is a key field when creating the extract files, it determins the files name
					 ,Case when RiskLocationCountry = 'CANADA' and ibnr.LegalEntity ='DNA' Then CP.Province_CD --ibnr.StateCode
					  Else
					  Case 
						when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then
								case when st.StateCode = '-9999' then '  ' 
										when st.StateCode is null then ' ' 
										else st.StateCode 
								end
						Else ' '
					 End 
					 End as ANAL_T0 -- State Code
					 --,ibnr.ANAL_T1 as ANAL_T1   -- Business Type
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
					 end as ANAL_T2  -- Line of Business / Finprod for Cata 
					 ,cast(' ' as varchar(15)) as ANAL_T3 -- Analysis Code T3 is not use for Premium Booking
					 --,cast(' ' as varchar(15)) as ANAL_T4 -- Analysis Code T4 is not use for Premium Booking
					 
					 ,cast(
						Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') AND ibnr.AccidentYear = LEFT(@Period,4) THEN ''  --Cata Companies
							  when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN ibnr.AccidentYear
							  Else  ''   
						End
					 as varchar(15)) as ANAL_T4 -- Analysis Code T4 gets accident year if its CATA					  					 
					 ,cast(' ' as varchar(15)) as ANAL_T5 -- Analysis Code T5 is not use for Premium Booking
					 ,cast(' ' as varchar(15)) as ANAL_T6 -- Analysis Code T6 is not use for Premium Booking
					 ,CASE WHEN ibnr.LegalEntity  ='AWL' THEN ''
						Else ibnr.ANAL_T7 
					  END as ANAL_T7 --Branch 
					 ,'  ' as ANAL_T8  -- T8 not required by business                                                                                                                     
				     ,CASE WHEN ibnr.LegalEntity  ='AWL' THEN ''
				       ELSE aslob.aslobcode 
				       END as ANAL_T9  
					 ,CASE WHEN ibnr.LegalEntity = 'DSI'  and ibnr.PolicyYear < 2010
							THEN 1 
							ELSE  0
					 END as SubjectToPooling
					 ,null as DueDate -- We don't use Due Date for Premium, will use it for claims
					 ,GETDATE() as DateAdded
					 ,ibnr.ANAL_T2 as CATA_LOB
					 ,admn.SourceSystem as SourceSystem
					 ,cast(' ' as varchar(75)) as Policy_Number              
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
											BM.BranchCode as ANAL_T7, GROSS_ALAE_AMT,  CEDED_ALAE_AMT, PolicyYear
											,RiskLocationCountry
										from   IBNR.dbo.ALAE_Monthly_SunGL_Staging  -- Fact table
										Join DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
													ON legal.EDWLegalEntityCode = LegalEntity
										--Join DM_DataStandard.SunGL.BranchMap BM
										--			on BM.EdwBranchCode = ANAL_T7 And Upper(SubString(BM.EdwBusinessType,1,1)) = ANAL_T1															
										Join 
											(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
													on BM.EdwBranchCode = ANAL_T7											
							WHERE PolicySource = 'DRAGON' 
								  and PERIOD = @PERIOD
								  and (CEDED_ALAE_AMT <> 0)) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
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
											inner join DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
													ON legal.ALAELegalEntityCode = cus.LegalEntity  	
											Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
													on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
													and    cnt.LegalEntity = legal.ALAELegalEntityCode   
											inner join  admin.AccountingTreatment at -- Accounting Treatment
													on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
											where  at.SubjectArea     = 'IBNR'
												AND cus.SourceSystem = 'DRAGON'	
												AND cnt.active = 1 -- Only get Active Entries. Disabled the ZSTAT entries for CATA entities in the Control Table. Adding this Active Flag for Procedure to take care.
												AND at.Treatment = 'Monthly IBNR CEDED ALAE')  admn --  AccountingTreatmentid = 60 
										ON ibnr.Legalentity = admn.LegalEntity and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
							LEFT OUTER JOIN
									DM_DataStandard.SunGL.StateMap st -- Uses the Data Standard's State Mapping Tables
										ON ibnr.statecode = st.StateCode  -- Based on EDW's all cap State Name
							LEFT OUTER JOIN
								 DM_DataStandard.SunGL.ASLOBMap aslob  -- Uses the Data Standard's State Mapping Tables
										 ON ibnr.TransactionASLOB = aslob.edwASLOBCode 
						    
						    Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC -- CADUSD fx rate
								       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
								       and GC.CurrencyCode ='CAD'      
						    LEFT OUTER JOIN  DM_DataStandard.SunGL.CanadaProvinceMap CP
										ON CP.EDWLocationCode = IBNR.StateCode    
				        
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
					 
					 ,case when RiskLocationCountry ='CANADA' and ibnr.LegalEntity ='DNA' Then Round(CEDED_ALAE_AMT/GC.ExchangeRate * admn.Multiplier, 2)
					 Else Round(CEDED_ALAE_AMT * admn.Multiplier, 2) 
					 End as Amount
					 ,CASE WHEN CEDED_ALAE_AMT  > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
					 ,'USD' as CurrencyCode -- This will always be USD for IBNR
					 
					 ,case when RiskLocationCountry ='CANADA' and ibnr.LegalEntity ='DNA' Then NULL --GC.ExchangeRate
					 Else CONVERT(decimal(10,8),1.00) 
					 End as ConverstionRate -- This will always be 1 for IBNR
					 ,Round(Cast(CEDED_ALAE_AMT as decimal(19,2)) * admn.Multiplier, 2) as OtherAmount -- Same as above, no need to calculate currency exchange
					 ,Case when substring(ibnr.Period,5,3) = '012'
							then admn.JournalTypeYE
							else  admn.JournalType	
					 end as JournalType                                                                       
					 ,admn.JournalSource
					 ,Case when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then admn.SunGardAccountCode  --Cata Companies
							  Else  'CEDE ALAE'   
					  End as TransactionReference
					 ,Case when  PolicySource = 'DRAGON' then ibnr.Description
							Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
					 End as Description
					 ,admn.LegalEntity as LegalEntity -- Legal Entity is a key field when creating the extract files, it determins the files name
					 ,case when RiskLocationCountry ='CANADA' and ibnr.LegalEntity ='DNA' Then CP.Province_CD  --ibnr.StateCode
					 Else 
					 Case 
						when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then
								case when st.StateCode = '-9999' then '  ' 
										when st.StateCode is null then ' ' 
										else st.StateCode 
								end
						Else ' '
					 End 
					 End as ANAL_T0 -- State Code
					 --,ibnr.ANAL_T1 as ANAL_T1   -- Business Type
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
					 end as ANAL_T2  -- Line of Business / Finprod for Cata 
					 ,cast(' ' as varchar(15)) as ANAL_T3  -- Analysis Code T3 is not use for Premium Booking
					 --,cast(' ' as varchar(15)) as ANAL_T4  -- Analysis Code T4 is not use for Premium Booking
					 ,cast(
						Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') AND ibnr.AccidentYear = LEFT(@Period,4) THEN ''  --Cata Companies
							  when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN ibnr.AccidentYear
							  Else  ''   
						End
					 as varchar(15)) as ANAL_T4  -- Analysis Code T4 gets accident year if its CATA
					 					 
					 ,cast(' ' as varchar(15)) as ANAL_T5  -- Analysis Code T5 is not use for Premium Booking
					 ,cast(' ' as varchar(15)) as ANAL_T6  -- Analysis Code T6 is not use for Premium Booking
					 ,CASE WHEN ibnr.LegalEntity  ='AWL' THEN ''
						Else ibnr.ANAL_T7 
					  END as ANAL_T7 --Branch 
					 ,'  ' as ANAL_T8  -- T8 not required by business                                                                                                                      
				     ,CASE WHEN ibnr.LegalEntity  ='AWL' THEN ''
				       ELSE aslob.aslobcode 
				       END as ANAL_T9
					 ,CASE WHEN ibnr.LegalEntity = 'DSI'  and ibnr.PolicyYear < 2010
							THEN 1 
							ELSE  0
					 END as SubjectToPooling
					 ,null as DueDate  -- We don't use Due Date for Premium, will use it for claims
					 ,GETDATE() as DateAdded
					 ,ibnr.ANAL_T2  as CATA_LOB
					 ,admn.SourceSystem as SourceSystem
					 ,cast(' ' as varchar(75)) as Policy_Number              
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
											BM.BranchCode as ANAL_T7, GROSS_ALAE_AMT,  CEDED_ALAE_AMT, PolicyYear
											,RiskLocationCountry
										from   IBNR.dbo.ALAE_Monthly_SunGL_Staging -- Fact table
										Join DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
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
											inner join DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
													ON legal.ALAELegalEntityCode = cus.LegalEntity  	
											Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
													on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
													and    cnt.LegalEntity = legal.ALAELegalEntityCode   
											inner join  admin.AccountingTreatment at -- Accounting Treatment
													on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
											where  at.SubjectArea     = 'IBNR'
												AND cus.SourceSystem = 'DRAGON'	
												AND cnt.active = 1 -- Only get Active Entries. Disabled the ZSTAT entries for CATA entities in the Control Table. Adding this Active Flag for Procedure to take care.
												AND at.Treatment = 'Monthly Ceded ALAE')  admn --  AccountingTreatmentid = 62 
								ON ibnr.Legalentity = admn.LegalEntity and ibnr.SourceLegalEntity = admn.SourceLegalEntity      
							LEFT OUTER JOIN
									DM_DataStandard.SunGL.StateMap st                                                      -- Uses the Data Standard's State Mapping Tables
										ON ibnr.statecode = st.StateCode                          -- Based on EDW's all cap State Name
							LEFT OUTER JOIN
								 DM_DataStandard.SunGL.ASLOBMap aslob                                                      -- Uses the Data Standard's State Mapping Tables
										 ON ibnr.TransactionASLOB = aslob.edwASLOBCode  
										 
							Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC -- CADUSD fx rate
								       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
								       and GC.CurrencyCode ='CAD'  
							LEFT OUTER JOIN  DM_DataStandard.SunGL.CanadaProvinceMap CP
										ON CP.EDWLocationCode = IBNR.StateCode        
				        
 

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
					 
					 ,case when RiskLocationCountry = 'CANADA' and ibnr.LegalEntity ='DNA' Then Round(ULAE_AMT/GC.ExchangeRate * admn.Multiplier, 2)
					 Else  Round(ULAE_AMT * admn.Multiplier, 2)
					 End as Amount
					 
					 ,CASE WHEN ULAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
					 ,'USD' as CurrencyCode -- This will always be USD for IBNR
					 ,case when RiskLocationCountry = 'CANADA' and ibnr.LegalEntity ='DNA' Then NULL --GC.ExchangeRate
					  Else CONVERT(decimal(10,8),1.00) 
					  End as ConverstionRate -- This will always be 1 for IBNR
					 ,Round(ULAE_AMT * admn.Multiplier, 2)  as OtherAmount -- Same as above, no need to calculate currency exchange
					 ,admn.JournalType	as JournalType                                                                              
					 ,admn.JournalSource
					 ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							CASE admn.AccountCode
								When '31712' THEN
									Case
										WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'A' THEN '21416'
										WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'D' THEN '21415'
       								End
       							When '74712' THEN
									Case
										WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'A' THEN '51417'
										WHEN Case When  AssumedDirectFlag = '-9999' then ' ' Else AssumedDirectFlag End = 'D' THEN '51415'
       								End       							
							END
							Else    RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ULAE'   
					  End as TransactionReference
					 ,Case when  PolicySource = 'DRAGON' then ibnr.Description
    					Else  RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'  
					 End as Description
					 ,ibnr.LegalEntity as LegalEntity -- Legal Entity is a key field when creating the extract files, it determins the files name
					 ,case when RiskLocationCountry = 'CANADA' and ibnr.LegalEntity ='DNA' Then CP.Province_CD  --ibnr.StateCode
					 Else 
					 Case 
						when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then
								case when st.StateCode = '-9999' then '  ' 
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
					 --,CASE WHEN ibnr.LegalEntity='AWL' THEN ''
					 --ELSE ibnr.ANAL_T1 
					 --END as ANAL_T1       -- Business Type
					 ,Case when ibnr.LegalEntity in ('DCI', 'DCS', 'DPR') then ibnr.Description
						  when ibnr.ANAL_T2 = 'P1' then 'GEN' 
						  else ibnr.ANAL_T2	
					  end as ANAL_T2  -- Line of Business / Finprod for Cata 
					 ,cast(' ' as varchar(15)) as ANAL_T3 -- Analysis Code T3 is not use for Premium Booking
					 ,cast(' ' as varchar(15)) as ANAL_T4 -- Analysis Code T4 is not use for Premium Booking
					 ,cast(' ' as varchar(15)) as ANAL_T5 -- Analysis Code T5 is not use for Premium Booking
					 ,cast(' ' as varchar(15)) as ANAL_T6 -- Analysis Code T6 is not use for Premium Booking
					 ,CASE WHEN ibnr.LegalEntity='AWL' THEN ''
					 ELSE ibnr.ANAL_T7 
					 END as ANAL_T7	       --Branch
					 ,CASE WHEN ibnr.LegalEntity='AWL' THEN ''
					 ELSE
						Case 
							When  AssumedDirectFlag = '-9999' then ' '
       						Else	 AssumedDirectFlag 
       					end 
       				END as ANAL_T8                                                            
					 ,CASE WHEN ibnr.LegalEntity='AWL' THEN ''
					 ELSE aslob.aslobcode 
					 END as ANAL_T9   
					 ,CASE WHEN ibnr.LegalEntity = 'DSI'  and ibnr.PolicyYear < 2010
							THEN 1 
							ELSE  0
					  END as SubjectToPooling
					 ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
					 ,GETDATE() as DateAdded	
					 ,ibnr.ANAL_T2 as CATA_LOB
					 ,admn.SourceSystem as SourceSystem
					 ,cast(' ' as varchar(75))as Policy_Number              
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
											BM.BranchCode as ANAL_T7, ULAE_AMT, PolicyYear
											,RiskLocationCountry
										from   IBNR.dbo.ULAE_Monthly_SunGL_Staging -- Fact table
										Join DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
													ON legal.EDWLegalEntityCode = LegalEntity
										--Join DM_DataStandard.SunGL.BranchMap BM
										--			on BM.EdwBranchCode = ANAL_T7 And Upper(SubString(BM.EdwBusinessType,1,1)) = ANAL_T1													  		
										Join 
											(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
													on BM.EdwBranchCode = ANAL_T7											
								WHERE PolicySource = 'DRAGON' 
										and PERIOD = @PERIOD
										and (ULAE_AMT <> 0)) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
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
											inner join DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
													ON legal.LegalEntityCode = cus.LegalEntity  	
											Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
													on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
													and    cnt.LegalEntity = legal.LegalEntityCode   
											inner join  admin.AccountingTreatment at  -- Accounting Treatment
													on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
											where  at.SubjectArea     = 'IBNR'
												AND cus.SourceSystem = 'DRAGON'	
												AND at.Treatment = 'Monthly ULAE IBNR')  admn --  AccountingTreatmentid = 36
								ON ibnr.Legalentity = admn.LegalEntity and ibnr.SourceLegalEntity = admn.SourceLegalEntity     
							LEFT OUTER JOIN
									DM_DataStandard.SunGL.StateMap st -- Uses the Data Standard's State Mapping Tables
										ON ibnr.statecode = st.StateCode  -- Based on EDW's all cap State Name
							LEFT OUTER JOIN
								 DM_DataStandard.SunGL.ASLOBMap aslob -- Uses the Data Standard's State Mapping Tables
										 ON ibnr.TransactionASLOB = aslob.edwASLOBCode 
							
							Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC -- CADUSD fx rate
								       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
								       and GC.CurrencyCode ='CAD'
						    LEFT OUTER JOIN  DM_DataStandard.SunGL.CanadaProvinceMap CP
										ON CP.EDWLocationCode = IBNR.StateCode          
				                      

			      
		SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH




