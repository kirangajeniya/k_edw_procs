-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_IBNR_Monthly_Genius_V6



CREATE  PROCEDURE   [dbo].[usp_Insert_Subledger_IBNR_Monthly_Genius_V6] 
	@Period varchar(07)
as				
/**********************************************************************************
**     Name:    [dbo].[usp_Insert_Subledger_IBNR_Monthly_Genius]  for a given periods
**     Desc:    Inserts to the dbo Sub Ledger table from Genius Source Tables
**      By Accounting Period = the month to be loaded
** 
**     Tables: dbo.SubLedger, admin.AccountingTreatment, admin.AccountingTreatmentCustomizations
**     admin.AccountingTreatmentControl  These are the same AccountingTreatmentID values
**     used by DRAGON so be sure to include Source System ID when looking at these 
**  
**      IBNR Gross Monthly Payments					Treatment ID 33   US and Internaltional Business  
**      Monthly Gross ALAE IBNR Payments			Treatment ID 34   US Business   
**		  Monthly IBNR ALEA Payments					Treatment ID 61   US Business  
**      Monthly CEDED IBNR Payments					Treatment ID 35   US and Internaltional Business   
**      Monthly IBNR CEDED ALAE						Treatment ID 60   US Business   
**      Monthly Ceded ALAE								Treatment ID 62   US Business   
**      Monthly ULAE IBNR									Treatment ID 36   US and Internaltional Business  
** 
** 33,34,35,36,60,61,62 and SourceSytem = 'GENIUS'
**
**     Date:         Author:   Description:
**     ----------    ------------         -------------------------------------
**     03/29/2010   CJ				          Initial Version
**     01/12/2011   CJ  Updated for Source System
**     04/25/2011   VB  As advised by Business, the below Accounting Treatment SQL Blocks for GENIUS have been commented out for April Month-End run.
						** 34 - Monthly Gross IBNR ALAE
						** 60 - Monthly IBNR CEDED ALAE
						** 61 - Monthly IBNR ALAE
						** 62 - Monthly Ceded ALAE
**     12/30/2011   VB  Updated the Logic for Journal Type to pick up the YE Journal Type from Admin table for Treatment ID 36
**     01/09/2011   VB  Reversed the update made for YE Journal Type for Treatment ID 36 after business came back to us
**     01/19/2011   VB  Modified the Query to AWAC SQL Procedure Template
**     03/09/2012   VB  Removed T8 for 60 and 62
**     06/13/2012   VB  Enabled the Code for 34, 61, 60, 62
**     05/14/2013   VB  Added AWW logic where Appropriate and also removed T0 from everywhere
**     08/14/2013   VB	Updated the join to BranchMap to remove the join on US business type as T1 no longer has Business type only.
**     03/11/2014   DP	Added where LloydsFlag = 0 and legalentity <> 'LSS' for Non-Lloyds Data
**     03/11/2014   DP	Added where LloydsFlag = 0   along with legalentity = 'LSS' for Lloyds Data
**     09/11/2014   DP	Added logic for AWA Retro session.
**     10/24/2014   DP	Added logic for LSL Delta.
**     12/08/2014   DP	Added logic for T8 = MYTF for ALB.
**     1/26/2015    DZ  Change Logic for identifing International or Non International LE (USACompany: 1 for USA company, 0 for everything else )
**     10/29/2015   RAMANPREET,SEKHAR,SRIKANT,PAWAN CHANGES MADE TO ALL TREATMENT FOR SUN6 L-CODES/MBU.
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

		--------------------  Insert IBNR Gross Monthly Payments --Treatment ID 33 US Business -----------------------------------------
/*CHANGES MADE BY SEKHAR FOR SUN6 */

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
				   ,[SubjectToPooling] 
				   ,[SubjectToICP]
				   ,[SubjectToICPAssumption] 
				   ,[DueDate]
				   ,[DateAdded]
				   ,[SourceSystem]
				   ,[Policy_Number],L_01,
							L_02,
							L_03,
							L_04,
							L_05,
							L_06,
							L_07,
							L_08,
							L_09,
							L_10,
							GeneralDesc ) 
		SELECT 
			 admn.AccountingTreatmentID
			 ,ibnr.Period
			 ,admn.AccountCode as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			 ,SUM(Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)) as Amount
			 ,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit   ELSE admn.ContraCreditDebit END as CreditDebit           
			 ,OrigCurCode   as CurrencyCode,
			 null as ConverstionRate 
			 ,SUM(Round(ibnr.GrossIBNRChange_Total_OrigCur  * admn.Multiplier,2))	 as OtherAmount  -- no need to calculate currency exchange
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			 end as JournalType          
			,admn.JournalSource as JournalSource
				 ,Case when IBNR.L01 in ('DPR','DCI','DCS') and admn.AccountCode='20301'   then '20125'   
					       when IBNR.L01 in ('DPR','DCI','DCS') and admn.AccountCode='50901'   then '50125'                    
							Else   'IBNR'   
					  End as TransactionReference,  
		  
					 Case when IBNR.L01 in ('DPR','DCI','DCS')    then   ibnr.Description                   
							Else 'Monthly Gross IBNR - IBNR'     
					  
					 End as Description
			,ibnr.LegalEntity as LegalEntity	-- Legal Entity is a key field 
			  
			,0 as SubjectToPooling  -- not needed for US Business           
			,0 as SubjectToICP       -- not needed for US Business           
			,0 as SubjectToICPAssumption  -- not needed for US Business           
			,null as DueDate    -- not needed for US Business
			,GETDATE() as DateAdded 			
			,admn.SourceSystem as SourceSystem -- always Genius 
			,cast(' ' as varchar(75)) as Policy_Number   --not needed for US Business 
			,	ibnr.L01,
					ibnr.L02,
					ibnr.L03,
					ibnr.L04,
					ibnr.L05,
					ibnr.L06,
					ibnr.L07,
					ibnr.L08,
					ibnr.L09,
					ibnr.L10,
					ibnr.GD1	              	
			FROM (SELECT Period, -- This select gets the IBNR Side of the Transaction 1 row returned per transaction
									PolicySource, 
									IBNR.dbo.IBNR_Monthly_SunGL_Staging.MBU as LegalEntity, --  key field for join to second select below  
									IBNR.dbo.IBNR_Monthly_SunGL_Staging.MBU as SourceLegalEntity, -- key field for join to second select below 
									Description as [Description], 									
									AccidentYear, 
									AssumedDirectFlag, 
									StateCode, 
									TransactionASLOB, OrigCurCode, 
									 GrossIBNRChange_Total,GrossIBNRChange_Total_OrigCur,CededIBNRChange_Total, PolicyYear,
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
								from  IBNR.dbo.IBNR_Monthly_SunGL_Staging  -- IBNR Fact table
								 
						WHERE PolicySource = 'GENIUS' -- IBNR FactTable has multiple source systems get Genius only   
								and PERIOD = @Period							
								and (GrossIBNRChange_Total <> 0 OR GrossIBNRChange_Total_ORIGCUR <> 0)
								and LloydsFlag = 0 AND l01 NOT IN ('LSS','LSL')  --Only include US busuiness (I == International)
								 ) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
					JOIN (SELECT  Distinct --  This Select gets the Admin Table Entries 2 rows returned Debit and Credit sides for each 1 returned inthe select from IBNR Above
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
								cus.LegalEntity as legalEntity
								--legal.LegalEntityCode as SourceLegalEntity    
					  FROM  admin.AccountingTreatmentCustomizations_v6 cus
								
								
								Inner Join  admin.AccountingTreatmentControl_v6 cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									
								inner join  admin.AccountingTreatment_V6 at  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
							where  at.SubjectArea     = 'IBNR' -- Filter for IBNR
								AND cus.SourceSystem = 'GENIUS'	 -- Filter for Genius
								AND at.Treatment = 'Monthly Gross IBNR'	
								 and SunGardAccountCode =''
                              )  admn --AccountingTreatmentid = 33 Monthly Gross IBNR 
					 ON  ibnr.SourceLegalEntity = admn.legalEntity  
					Left JOIN
							DM_DataStandard.Genius.LocationCodeMap st -- Uses the Data Standard's State Mapping Tables
								ON ibnr.statecode = st.EDWLocationCOde 
								and st.Active = 1 -- Based on EDW's all cap State Name
					Left JOIN
						 DM_DataStandard.SunGL.ASLOBMap aslob -- Uses the Data Standard's State Mapping Tables
								 ON ibnr.TransactionASLOB = aslob.edwASLOBCode      
								 Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC -- CADUSD fx rate
								       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
								       and GC.ISOCode COLLATE SQL_Latin1_General_CP1_CI_AS  =IBNR.OrigCurCode  
                   		   

		GROUP BY
			admn.AccountingTreatmentID
			,ibnr.Period
			,admn.AccountCode -- AccountCode
			,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit ELSE admn.ContraCreditDebit END -- CreditDebit           
			,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			 end -- JournalType          
			,admn.JournalSource -- JournalSource
			,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   -- TransactionReference
			,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   -- Description
			,ibnr.LegalEntity
			,admn.SourceSystem -- SourceSystem
			,admn.SunGardAccountCode
			,ibnr.L01,
					ibnr.L02,
					ibnr.L03,
					ibnr.L04,
					ibnr.L05,
					ibnr.L06,
					ibnr.L07,
					ibnr.L08,
					ibnr.L09,
					ibnr.L10,
					ibnr.GD1,
					ibnr.Description,OrigCurCode,GC.ExchangeRate	


		union all 


				SELECT 
			 admn.AccountingTreatmentID
			 ,ibnr.Period
			 ,admn.AccountCode as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			 ,SUM(Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)) as Amount
			 ,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit   ELSE admn.ContraCreditDebit END as CreditDebit           
			 ,OrigCurCode   as CurrencyCode,
			 null as ConverstionRate 
			 ,SUM(Round(ibnr.GrossIBNRChange_Total_OrigCur  * admn.Multiplier,2)) as OtherAmount -- no need to calculate currency exchange
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			 end as JournalType          
			,admn.JournalSource as JournalSource
				 ,Case when IBNR.L01 in ('DPR','DCI','DCS') and admn.AccountCode='20301'   then '20125'   
					       when IBNR.L01 in ('DPR','DCI','DCS') and admn.AccountCode='50901'   then '50125'                    
							Else   'IBNR'   
					  End as TransactionReference,  
		  
					 Case when IBNR.L01 in ('DPR','DCI','DCS')    then   ibnr.Description                   
							Else 'Monthly Gross IBNR - IBNR'     
					  
					 End as Description
			,ibnr.LegalEntity as LegalEntity	-- Legal Entity is a key field 
			  
			,0 as SubjectToPooling  -- not needed for US Business           
			,0 as SubjectToICP       -- not needed for US Business           
			,0 as SubjectToICPAssumption  -- not needed for US Business           
			,null as DueDate    -- not needed for US Business
			,GETDATE() as DateAdded 			
			,admn.SourceSystem as SourceSystem -- always Genius 
			,cast(' ' as varchar(75)) as Policy_Number   --not needed for US Business 
			,	ibnr.L01,
					ibnr.L02,
					ibnr.L03,
					ibnr.L04,
					ibnr.L05,
					ibnr.L06,
					ibnr.L07,
					ibnr.L08,
					ibnr.L09,
					ibnr.L10,
					ibnr.GD1	              	
			FROM (SELECT Period, -- This select gets the IBNR Side of the Transaction 1 row returned per transaction
									PolicySource, 
									IBNR.dbo.IBNR_Monthly_SunGL_Staging.MBU as LegalEntity, --  key field for join to second select below  
									IBNR.dbo.IBNR_Monthly_SunGL_Staging.MBU as SourceLegalEntity, -- key field for join to second select below 
									Description as [Description], 									
									AccidentYear, 
									AssumedDirectFlag, 
									StateCode, 
									TransactionASLOB, OrigCurCode, 
									 GrossIBNRChange_Total,  CededIBNRChange_Total,GrossIBNRChange_Total_OrigCur,
                               PolicyYear,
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
					from  IBNR.dbo.IBNR_Monthly_SunGL_Staging  -- IBNR Fact table
								 
						WHERE PolicySource = 'GENIUS' -- IBNR FactTable has multiple source systems get Genius only   
								and PERIOD = @Period							
								and (GrossIBNRChange_Total <> 0 OR GrossIBNRChange_Total_ORIGCUR <> 0) and USACompany <> 1 
								and LloydsFlag = 1 AND l01  IN ('LSS','LSL')  
								 ) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
					JOIN (SELECT  Distinct --  This Select gets the Admin Table Entries 2 rows returned Debit and Credit sides for each 1 returned inthe select from IBNR Above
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
								cus.LegalEntity as legalEntity
								--legal.LegalEntityCode as SourceLegalEntity    
					  FROM  admin.AccountingTreatmentCustomizations_v6 cus
								
								
								Inner Join  admin.AccountingTreatmentControl_v6 cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									
								inner join  admin.AccountingTreatment_V6 at  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
							where  at.SubjectArea     = 'IBNR' -- Filter for IBNR
								AND cus.SourceSystem = 'GENIUS'	 -- Filter for Genius
								AND at.Treatment = 'Monthly Gross IBNR'	
								 and SunGardAccountCode =''
                              )  admn --AccountingTreatmentid = 33 Monthly Gross IBNR 
					 ON  ibnr.SourceLegalEntity = admn.legalEntity  
					Left JOIN
							DM_DataStandard.Genius.LocationCodeMap st -- Uses the Data Standard's State Mapping Tables
								ON ibnr.statecode = st.EDWLocationCOde 
								and st.Active = 1 -- Based on EDW's all cap State Name
					Left JOIN
						 DM_DataStandard.SunGL.ASLOBMap aslob -- Uses the Data Standard's State Mapping Tables
								 ON ibnr.TransactionASLOB = aslob.edwASLOBCode      
								 Left outer join  EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC -- CADUSD fx rate
								       on REPLACE(JoinMonth, '/', '0') = ibnr.Period
								       and GC.ISOCode COLLATE SQL_Latin1_General_CP1_CI_AS  =IBNR.OrigCurCode  
                   		   

		GROUP BY
			admn.AccountingTreatmentID
			,ibnr.Period
			,admn.AccountCode -- AccountCode
			,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit ELSE admn.ContraCreditDebit END -- CreditDebit           
			,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			 end -- JournalType          
			,admn.JournalSource -- JournalSource
			,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   -- TransactionReference
			,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   -- Description
			,ibnr.LegalEntity
			,admn.SourceSystem -- SourceSystem
			,admn.SunGardAccountCode
			,ibnr.L01,
					ibnr.L02,
					ibnr.L03,
					ibnr.L04,
					ibnr.L05,
					ibnr.L06,
					ibnr.L07,
					ibnr.L08,
					ibnr.L09,
					ibnr.L10,
					ibnr.GD1,
					ibnr.Description,OrigCurCode,GC.ExchangeRate	


	


		--------------  Insert Monthly Gross ALAE IBNR Payments ---Treatment ID 34 US Business Type ----------------------------------------
		
		--COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.

/*CHANGES FOR SUN6 MADE BY SRIKANT/RAMANPREET */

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
						   ,[SubjectToPooling] 
						   ,[DueDate]
						   ,[DateAdded]
						   ,[CATA_LOB]
						   ,[SourceSystem]
						   ,[Policy_Number],							
							L_01,
							L_02,
							L_03,
							L_04,
							L_05,
							L_06,
							L_07,
							L_08,
							L_09,
							L_10,
							GeneralDesc) 
SELECT 
			 admn.AccountingTreatmentID
			 ,Period
			 ,admn.AccountCode as AccountCode
			 ,Convert(Varchar(10), getdate(),112) -- YYYYMMDD of current date
			 ,SUM(Round(GROSS_ALAE_AMT * admn.Multiplier,2)) as Amount
			 ,CASE WHEN GROSS_ALAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit           
			 ,origcurcode as CurrencyCode  			-- This will always be USD for IBNR
			 ,null as ConverstionRate -- This will always be 1 for IBNR
			 ,SUM(Round(Cast(GROSS_ALAE_AMT_origcur as decimal(19,2)) * admn.Multiplier, 2)) as OtherAmount -- Same as above, no need to calculate currency exchange
			 ,Case when substring(ibnr.Period,5,3) = '012' 		-- Year End Journal Types are not Accruals 
					then admn.JournalTypeYE
					else  admn.JournalType	
			  end  			as JournalType            
			 ,admn.JournalSource
			,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN '21125'
							Else  'IBNR'
					        End as TransactionReference
					  ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							ibnr.Description 
							Else  'Monthly IBNR ALAE - IBNR'
					  End as Description
			 ,ibnr.LegalEntity  		     		as LegalEntity    -- Legal Entity is a key field  
			 ,0  				as SubjectToPooling  --not needed US Business
			 ,0  				as SubjectToICP       --not needed US Business 
			 ,0  				as SubjectToICPAssumption --not needed US Business
			 --,null  			as DueDate  --not needed US Business            
			 ,GETDATE()  	as DateAdded  --today 
			 ,admn.SourceSystem 			as SourceSystem  --Always Genius
		     ,cast(' ' as varchar(75)) as Policy_Number  --not needed
			      ,ibnr.L01,
					ibnr.L02,
					ibnr.L03,
					ibnr.L04,
					ibnr.L05,
					ibnr.L06,
					ibnr.L07,
					ibnr.L08,
					ibnr.L09,
					ibnr.L10,
					ibnr.GD1	 
		FROM (SELECT Period, 
									PolicySource, 
									IBNR.dbo.ALAE_Monthly_SunGL_Staging.MBU as LegalEntity,		
									IBNR.dbo.ALAE_Monthly_SunGL_Staging.MBU as SourceLegalEntity,
									FinProdGroup as Description,  
									AccidentYear, 
									AssumedDirectFlag, 
									StateCode, 
									TransactionASLOB, 
								    GROSS_ALAE_AMT,GROSS_ALAE_AMT_origcur, PolicyYear,
									origcurcode,
									IBNR.dbo.ALAE_Monthly_SunGL_Staging.mbu,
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

						from   IBNR.dbo.ALAE_Monthly_SunGL_Staging -- Fact table
								  --join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								  -- on   legalmap.LegalEntityCode = LegalEntity -- match on legal Entity from IBNR 
								  -- and legalmap.BranchCode = ANAL_T7     -- match on Branch  
								  -- and legalmap.active = 1			 
							WHERE PolicySource = 'GENIUS' 
								and PERIOD = @PERIOD 
								--AND SUBSTRING(ANAL_T1,1,1) <> 'I' -- Only include US busuiness (I == International)
								and USACompany =1 
								and (GROSS_ALAE_AMT <> 0 OR GROSS_ALAE_AMT_ORIGCUR <> 0 )
								and LloydsFlag = 0 ) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
					JOIN (SELECT  Distinct 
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
								cus.LegalEntity as legalEntity,
								cus.Description as Description
								--legal.LegalEntityCode as SourceLegalEntity    
								FROM  admin.AccountingTreatmentCustomizations_V6 cus
								--inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal -- Map Legal Entity Codes between EDW & SunGL
								--	ON legal.StatLegalEntityCode = cus.LegalEntity
								--	and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl_V6 cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									--and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment_V6 at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
										AND at.Treatment = 'Monthly Gross IBNR ALAE'
										AND SunGardAccountCode = '' )  admn --  AccountingTreatmentid = 34 
						 ON  ibnr.mbu = admn.legalEntity
				 	
						   	   
					left JOIN
								DM_DataStandard.Genius.LocationCodeMap st -- Uses the Data Standard's 
								ON ibnr.statecode = st.EDWLocationCOde  
								and st.Active = 1  -- Based on EDW's all cap State Name
					Left JOIN
						 DM_DataStandard.SunGL.ASLOBMap aslob  -- Uses the Data Standard's State Mapping Tables
								 ON ibnr.TransactionASLOB = aslob.edwASLOBCode 
		GROUP BY
			 admn.AccountingTreatmentID
			 ,Period
			 ,admn.AccountCode -- AccountCode
			 ,CASE WHEN GROSS_ALAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END -- CreditDebit           
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			  end  				-- JournalType            
			 ,admn.JournalSource
			 ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN '21125'
							Else  'IBNR'
					        End 
					  ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							ibnr.Description 
							Else  'Monthly IBNR ALAE - IBNR'
					  End 
			 ,ibnr.LegalEntity  		     			-- LegalEntity    -- Legal Entity is a key  
			 
			 ,Case 
				When  AssumedDirectFlag = '-9999' then ' '
       			Else	 AssumedDirectFlag 
       		  end  				-- ANAL_T8   
		     --,aslob.aslobcode  	-- ANAL_T9 
			 ,admn.SourceSystem  -- SourceSystem
			 ,ibnr.L01,
					ibnr.L02,
					ibnr.L03,
					ibnr.L04,
					ibnr.L05,
					ibnr.L06,
					ibnr.L07,
					ibnr.L08,
					ibnr.L09,
					ibnr.L10,
					ibnr.GD1,
					ibnr.OrigCurCode
					



		-------------- Insert Monthly IBNR ALEA Payments ----Accounting Treatment 61 US Business Type---------------------------------------
		--COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.	
		
	/* CHANGES FOR SUN6 MADE BY RAMANPREET */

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
						   ,[SubjectToICP]
						   ,[SubjectToICPAssumption]         
						   ,[DueDate]
						   ,[DateAdded]
						   ,[SourceSystem]
						   ,[Policy_Number] 
						   ,[ReportingAmount_3]
						   ,[ReportingAmount_4]
						   ,[GeneralDesc] ) 
		 SELECT 
		  admn.AccountingTreatmentID
			 ,Period
			 ,admn.AccountCode as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			 ,SUM(Round(GROSS_ALAE_AMT * admn.Multiplier, 2)) as Amount
			 ,CASE WHEN GROSS_ALAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit           
			 ,origcurcode as CurrencyCode -- This will always be USD for IBNR
			 ,null as ConverstionRate -- This will always be 1 for IBNR
			 ,SUM(Round(Cast(GROSS_ALAE_AMT_origcur as decimal(19,2)) * admn.Multiplier, 2)) as OtherAmount -- Same as above, no need to calculate currency exchange
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			 end  	as JournalType           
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
							Else  'Monthly IBNR ALAE - IBNR'
					  End as Description
					 ,ibnr.MBU as LegalEntity -- Legal Entity is a key field when creating the extract files, it determins the files name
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
			        ,0    as SubjectToICP  
			        ,0    as SubjectToICPAssumption 
					,null as DueDate  -- We don't use Due Date for Premium, will use it for claims
					,GETDATE() as DateAdded
					,admn.SourceSystem as SourceSystem
					,cast(' ' as varchar(75))as Policy_Number 
					 ,NULL as [ReportingAmount_3]  
					 ,NULL as [ReportingAmount_4]   
					 ,GD1 as  [GeneralDesc]
			 	
			 
			FROM (SELECT Period, 	--  Select returns 1 row per IBNR Table  	
									PolicySource, 
									legalmap.STATLegalEntityCode as LegalEntity, -- key used in join to second select	
									LegalEntity as SourceLegalEntity,  --key used in join to second select
  									FinProdGroup as Description, 
									ANAL_T1, 
									ANAL_T2, 
									AccidentYear, 
									AssumedDirectFlag, 
									StateCode, 
									TransactionASLOB, 
									ANAL_T7, GROSS_ALAE_AMT,  GROSS_ALAE_AMT_origcur, PolicyYear,
									origcurcode,
									IBNR.dbo.ALAE_Monthly_SunGL_Staging.MBU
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
								 from   IBNR.dbo.ALAE_Monthly_SunGL_Staging -- IBNR Fact table
								 join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity -- match on legal Entity from IBNR and translate to SUNGL 
								   and legalmap.BranchCode = ANAL_T7 -- match on Branch  
								   and legalmap.active = 1		
					WHERE PolicySource = 'GENIUS' -- Filter for Genius Only 
								--AND SUBSTRING(ANAL_T1,1,1) <> 'I' -- Only include US busuiness (I == International)
								and USACompany = 1 and LloydsFlag = 0
								and PERIOD = @PERIOD 
								-- Filter for Specific Period 
								and (GROSS_ALAE_AMT <> 0 OR GROSS_ALAE_AMT_ORIGCUR <> 0 )) ibnr
								-- ) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
					JOIN (SELECT  Distinct 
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
								cus.LegalEntity as legalEntity 
					  
					  FROM  admin.AccountingTreatmentCustomizations_V6 cus
						
								Inner Join  admin.AccountingTreatmentControl_V6 cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
								--	and    cnt.LegalEntity = cus.LegalEntity 	
						
								inner join  admin.AccountingTreatment_V6 at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
										AND at.Treatment = 'Monthly IBNR ALAE') admn --  AccountingTreatmentid = 61 
						ON ibnr.mbu = admn.LegalEntity	
						      
					Left Join DM_DataStandard.Genius.LocationCodeMap st -- Uses the Data Standard's State Mapping Tables
								ON ibnr.statecode = st.EDWLocationCOde  
								and st.Active = 1		
					Left JOIN
						 DM_DataStandard.SunGL.ASLOBMap aslob -- Uses the Data Standard's State Mapping Tables
								 ON ibnr.TransactionASLOB = aslob.edwASLOBCode    
		GROUP BY
			 admn.AccountingTreatmentID
			 ,Period
			 ,admn.AccountCode -- AccountCode
			 ,CASE WHEN GROSS_ALAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END -- CreditDebit           
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			 end 	-- JournalType           
			 ,admn.JournalSource
			 ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							CASE admn.AccountCode
								When '20301' THEN '20125'
								When '50901' THEN '50125'
							END
							Else  'IBNR'
					  End 
					  ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							ibnr.Description 
							Else  'Monthly IBNR ALAE - IBNR'
					  End      -- Description
			 ,ibnr.mbu 		 -- LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name
			   
			 ,admn.SourceSystem  -- SourceSystem
			 
			 ,L01 
					 ,L02 
					 ,L03 
					 ,L04 
					 ,L05 
					 ,L06 
					 ,L07 
					 ,L08 
					 ,L09 
					 ,L10 
					 ,CASE WHEN ibnr.LegalEntity = 'DSI'  and ibnr.PolicyYear < 2010
							THEN 1 
							ELSE  0
					  END
					  ,ibnr.ANAL_T2
					 ,gd1  
					 ,origcurcode
	      


-------------- Insert Monthly Ceded IBNR Payments ----Accounting Treatment 35 US Business Type---------------------------------------	

/* CHANGES FOR SUN6 MADE BY RAMANPREET  AT35 */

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
			 ,admn.AccountCode  as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			 ,SUM(Round(CededIBNRChange_Total * admn.Multiplier, 2)) as Amount
			 ,CASE WHEN CededIBNRChange_Total > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit           
			 ,origcurcode as CurrencyCode -- This will always be USD for IBNR
			 ,null as ConverstionRate -- This will always be 1 for IBNR
			 ,SUM(Round(Cast(CededIBNRChange_Total_origcur as decimal(19,2)) * admn.Multiplier, 2))	 as OtherAmount -- Same as above, no need to calculate currency exchange
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			  end  					as JournalType          
			 ,admn.JournalSource
			 ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN '20335'
							else  'IBNR'
					  End as TransactionReference
			  ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							ibnr.Description 
							Else  'Monthly Ceded - IBNR '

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
			 ,0  as SubjectToPooling  --not needed for US 
			 ,0  as SubjectToICP --not needed for US 
			 ,0  as SubjectToICPAssumption --not needed for US 
			 ,null as DueDate   --not needed         
			 ,GETDATE() as DateAdded
			 ,admn.SourceSystem  as SourceSystem  --Has to be Genius 
 			 ,cast(' ' as varchar(75)) as Policy_Number   --not needed   
			FROM (SELECT Period, --  Select 1 row per Transaction and match that to the select below			
									PolicySource, 
									legalmap.SUNGLLegalEntityCode  as LegalEntity,  --key for matching		
									LegalEntity  as SourceLegalEntity, --key for matching
									Description, 
									ANAL_T1, 
									ANAL_T2, 
									AccidentYear, 
									AssumedDirectFlag, 
									StateCode, 
									TransactionASLOB, 
									BM.BranchCode as ANAL_T7, CededIBNRChange_Total,CededIBNRChange_Total_origcur, PolicyYear,
									origcurcode,
									IBNR.dbo.IBNR_Monthly_SunGL_Staging.MBU,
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
								from  IBNR.dbo.IBNR_Monthly_SunGL_Staging 		-- IBNR Fact table
								join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity       -- match on legal Entity from IBNR 
								   and legalmap.BranchCode = ANAL_T7     -- match on Branch  
								   and legalmap.active = 1		
								  Join 
											(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
													on BM.EdwBranchCode = ANAL_T7									   
					WHERE PolicySource = 'GENIUS' 
								and PERIOD = @period and (CededIBNRChange_Total <> 0 OR CededIBNRChange_Total_ORIGCUR <> 0 ) ) ibnr
								--AND SUBSTRING(ANAL_T1,1,1) <> 'I'   -- Only include US busuiness (I == International)
								/* commented by Ramanpreet
								--and USACompany =1 /* all accounts */
								--and LloydsFlag = 0 ) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr */
					JOIN (SELECT  Distinct 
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
								cus.LegalEntity as legalEntity  
					  FROM  admin.AccountingTreatmentCustomizations_v6 cus
								--inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal -- Map Legal Entity Codes between EDW & SunGL
								--	ON legal.SUNGLLegalEntityCode = cus.LegalEntity
									--and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl_v6 cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									--and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment_v6 at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
										AND at.Treatment = 'Monthly Ceded IBNR') admn
										--AND cus.LegalEntity NOT IN ('LSS','LSL') )  admn --AccountingTreatmentid = 35 
						ON ibnr.mbu = admn.LegalEntity	
						--and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
					Left JOIN
								DM_DataStandard.Genius.LocationCodeMap st -- Uses the Data Standard's State Mapping Tables
								ON ibnr.statecode = st.EDWLocationCOde  
								and st.Active = 1		
					Left JOIN
						 DM_DataStandard.SunGL.ASLOBMap aslob -- Uses the Data Standard's State Mapping Tables
								 ON ibnr.TransactionASLOB = aslob.edwASLOBCode    
		GROUP BY
			 admn.AccountingTreatmentID
			 ,Period
			 ,admn.AccountCode -- AccountCode
			 ,CASE WHEN CededIBNRChange_Total > 0 THEN CreditDebit ELSE ContraCreditDebit END -- CreditDebit           
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			  end 	-- JournalType          
			 ,admn.JournalSource
			 ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN '20335'
							else  'IBNR'
					  End 
			  ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							ibnr.Description 
							Else  'Monthly Ceded - IBNR '

			  End 
		  
		     ,ibnr.mbu             
			 ,L01,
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
			  	   ,[SourceSystem]
				   ,origcurcode



			       
		 ---------------  Insert 'Monthly IBNR CEDED ALAE - Treatment ID 60 US Business Only ------------------------------------------

		--COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.
		
		/* CHANGES FOR SUN6 MADE BY PAWAN */

		INSERT INTO [Accounting].[dbo].[SubLedger_V6]
				(
					[AccountingTreatmentID]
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
				   ,[GeneralDesc]  ) 
		 SELECT 
			 admn.AccountingTreatmentID
			 ,Period
			 ,admn.AccountCode 				as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			 ,SUM(Round(CEDED_ALAE_AMT * admn.Multiplier, 2)) as Amount
			 ,CASE WHEN CEDED_ALAE_AMT  > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit           
			 ,origcurcode as CurrencyCode -- This will always be USD for IBNR
			 ,null as ConverstionRate -- This will always be 1 for IBNR
			 ,SUM(Round(Cast(CEDED_ALAE_AMT_origcur as decimal(19,2)) * admn.Multiplier, 2)) as OtherAmount -- Same as above, no need to calculate currency exchange
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			 end  			as JournalType    
			 ,admn.JournalSource
			 ,'IBNR'  as TransactionReference
			 ,ibnr.Description as Description
			 ,ibnr.MBU        			as LegalEntity    -- Legal Entity is a key  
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
			 ,0 	           as SubjectToPooling
			 ,0    as SubjectToICP  
			 ,0    as SubjectToICPAssumption 
			 ,null as DueDate     -- not needed
			 ,GETDATE() as DateAdded
			 ,admn.SourceSystem as SourceSystem
			 ,cast(' ' as varchar(75)) as Policy_Number 
			 ,NULL as [ReportingAmount_3]  
			 ,NULL as [ReportingAmount_4]   
			 ,GD1 as  [GeneralDesc]  
		FROM (SELECT Period, 
									PolicySource, 
									legalmap.StatLegalEntityCode 	as LegalEntity,		
									LegalEntity 	as SourceLegalEntity,
									FinProdGroup as Description, 
									ANAL_T1, 
									ANAL_T2, 
									AccidentYear, 
									AssumedDirectFlag, 
									StateCode, 
									TransactionASLOB, 
									ANAL_T7, CEDED_ALAE_AMT,CEDED_ALAE_AMT_origcur, PolicyYear,
									origcurcode
									,ALAE_Monthly_SunGL_Staging.MBU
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
								from   IBNR.dbo.ALAE_Monthly_SunGL_Staging 		-- Fact table
								   join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity -- match on legal Entity from IBNR 
								   and legalmap.BranchCode = ANAL_T7 -- match on Branch  
								   and legalmap.active = 1					
				WHERE PolicySource = 'GENIUS' 
								and PERIOD = @PERIOD
								--AND SUBSTRING(ANAL_T1,1,1) <> 'I' -- Only include US busuiness (I == International)
								and USACompany =1 
								and (CEDED_ALAE_AMT <> 0 OR CEDED_ALAE_AMT_ORIGCUR <> 0)
								and LloydsFlag = 0 ) ibnr  -- This removes any $0 entries, we only process movements) AS  ibnr 
					JOIN (SELECT  Distinct 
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
								cus.LegalEntity as legalEntity,
								cus.LegalEntity as SourceLegalEntity    
					  FROM  admin.AccountingTreatmentCustomizations_V6 cus
								Inner Join  admin.AccountingTreatmentControl_V6 cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
								inner join  admin.AccountingTreatment_V6 at  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
								where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
										AND at.Treatment = 'Monthly IBNR CEDED ALAE')  admn --  AccountingTreatmentid = 60 
						ON ibnr.MBU = admn.LegalEntity	

					Left JOIN
						 DM_DataStandard.Genius.LocationCodeMap st -- Uses the Data Standard's State Mapping Tables
								ON ibnr.statecode = st.EDWLocationCOde  and st.Active = 1 -- Based on EDW's all cap State Name
					Left JOIN
						 DM_DataStandard.SunGL.ASLOBMap aslob -- Uses the Data Standard's State Mapping Tables
								 ON ibnr.TransactionASLOB = aslob.edwASLOBCode           
		GROUP BY
			 admn.AccountingTreatmentID
			 ,Period
			 ,admn.AccountCode -- AccountCode
			 ,CASE WHEN CEDED_ALAE_AMT  > 0 THEN CreditDebit ELSE ContraCreditDebit END -- CreditDebit           
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			  end 	-- JournalType    
			 ,admn.JournalSource
			 ,ibnr.Description
			 ,ibnr.MBU  -- LegalEntity Legal Entity is a key field when creating the extract files, it determins the files name  
			 --,case when st.LocationCode = '-9999' then '  ' 
					--when st.LocationCode is null then ' ' 
					--else st.LocationCode 
			  --end 	-- ANAL_T0 -- State Code
			    --,'  ' as ANAL_T0  -- T0 not required by business
			 ,ibnr.L01
									,L02
									,L03
									,L04
									,L05
									,L06
									,L07
									,L08
									,L09
									,L10
									,GD1          -- ANAL_T1   -- Business Type
			         -- ANAL_T7   -- Branch
			 --,Case 
			--		When  AssumedDirectFlag = '-9999' then ' '
       		--		Else	 AssumedDirectFlag 
       		--	end -- ANAL_T8   
			 ,aslob.aslobcode 		-- ANAL_T9    
			 ,admn.SourceSystem 
			 ,origcurcode   -- SourceSystem        


		
		 ------------------  Insert Monthly Ceded ALAE'   Treatment ID 62 US Business Only -------------------------------------------
		 --END COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.	
		 
		/* SUN6 CHANGES MADE BY RAMANPREET */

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
				   ,[SubjectToICP]
				   ,[SubjectToICPAssumption]         
				   ,[DueDate]
				   ,[DateAdded]
				   ,[SourceSystem]
				   ,[Policy_Number]
						   ,[ReportingAmount_3]
						   ,[ReportingAmount_4]
						   ,[GeneralDesc] ) 
		 SELECT 
			 admn.AccountingTreatmentID
			 ,ibnr.Period
			 ,admn.AccountCode 				as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			 ,SUM(Round(CEDED_ALAE_AMT * admn.Multiplier, 2)) as Amount
			 ,CASE WHEN CEDED_ALAE_AMT  > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit           
			 ,origcurcode as CurrencyCode -- This will always be USD for IBNR
			 ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
			 ,SUM(Round(Cast(CEDED_ALAE_AMT_origcur as decimal(19,2)) * admn.Multiplier, 2)) as OtherAmount -- Same as above, no need to calculate currency exchange
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			 end  		as JournalType   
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
							Else  'Monthly Ceded ALAE - IBNR '
					  End as Description
			 ,admn.LegalEntity       		as LegalEntity    -- Legal Entity is a key field 
			 ,   L01 as [L_01]
					 ,L02 as [L_02]
					 ,L03 as [L_03]
					 ,L04 as [L_04]
					 ,L05 as [L_05]
					 ,L06 as [L_06]
					 ,L07 as [L_07]
					 ,L08 as [L_08]
					 ,L09 as [L_09]
					 ,L10 as [L_10]
			  
			-- ,0  		as SubjectToPooling
			  ,0  		as SubjectToPooling
			 ,0  		as SubjectToICP  
			 ,0  		as SubjectToICPAssumption 
			 ,null as DueDate -- We don't use Due Date for Premium, will use it for claims
			 ,GETDATE() as DateAdded
			 ,admn.SourceSystem 		as SourceSystem
			 ,cast(' ' as varchar(75)) 	as Policy_Number
			 
					  
					 ,NULL AS [ReportingAmount_3],
					 NULL AS [ReportingAmount_4],
					 GD1 AS [GeneralDesc]        
		FROM (SELECT Period, 
									PolicySource, 
									legalmap.STATLegalEntityCode as LegalEntity,		
									LegalEntity as SourceLegalEntity,
									FinProdGroup  as Description, 
									ANAL_T1, 
									ANAL_T2, 
									AccidentYear, 
									AssumedDirectFlag, 
									StateCode, 
									TransactionASLOB, 
									ANAL_T7,  CEDED_ALAE_AMT, CEDED_ALAE_AMT_origcur, PolicyYear
									,IBNR.dbo.ALAE_Monthly_SunGL_Staging.MBU
									,origcurcode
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
								from   IBNR.dbo.ALAE_Monthly_SunGL_Staging 		-- Fact table
								  join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity       -- match on legal Entity from IBNR 
								   and legalmap.BranchCode = ANAL_T7     -- match on Branch  
								   and legalmap.active = 1		
					WHERE PolicySource = 'GENIUS' 
								--AND SUBSTRING(ANAL_T1,1,1) <> 'I'   -- Only include US busuiness (I == International)
								and USACompany = 1 AND LloydsFlag = 0 
								and PERIOD = @period 
								and (CEDED_ALAE_AMT <> 0 OR CEDED_ALAE_AMT_ORIGCUR <> 0)) ibnr
								  -- This removes any $0 entries, we only process movements) AS  ibnr 
					JOIN (SELECT  Distinct 
								AT.AccountingTreatmentID, 
								cnt.AccountCode, 
								cnt.Multiplier, 
								cnt.CreditDebit, 
								cnt.ContraCreditDebit,
								cus.JournalType, 
								cus.JournalTypeYE, 
								cus.JournalSource,
								cus.SourceSystem,  
								cus.LegalEntity as legalEntity
								--legal.LegalEntityCode as SourceLegalEntity    
					  FROM  admin.AccountingTreatmentCustomizations_v6 cus
							--	inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal -- Map Legal Entity Codes between EDW & SunGL
								--	ON legal.STATLegalEntityCode = cus.LegalEntity
									--and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl_v6 cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									---and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment_v6 at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
								where  at.SubjectArea  = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
										AND at.Treatment = 'Monthly Ceded ALAE')  admn --  AccountingTreatmentid = 62 
						ON ibnr.MBU = admn.LegalEntity	
						   
					Left JOIN
							DM_DataStandard.Genius.LocationCodeMap st -- Uses the Data Standard's State Mapping Tables
								ON ibnr.statecode = st.EDWLocationCOde 
								and st.Active = 1 -- Based on EDW's all cap State Name
					Left JOIN
						 DM_DataStandard.SunGL.ASLOBMap aslob  -- Uses the Data Standard's State Mapping Tables
								 ON ibnr.TransactionASLOB = aslob.edwASLOBCode           
		GROUP BY
			 admn.AccountingTreatmentID
			 ,ibnr.Period
			 ,admn.AccountCode -- AccountCode
			 ,CASE WHEN CEDED_ALAE_AMT  > 0 THEN CreditDebit ELSE ContraCreditDebit END -- CreditDebit           
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			 end 	-- JournalType   
			 ,admn.JournalSource
			 ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							CASE admn.AccountCode
								When '14851' THEN '21325'
								When '51151' THEN '51325'
							END
							Else  'IBNR'
					  End 
					  ,Case when ibnr.LegalEntity	in ('DCI', 'DCS', 'DPR') THEN
							ibnr.Description 
							Else  'Monthly Ceded ALAE - IBNR '
					  End 
					  ,admn.LegalEntity 
			 ,ibnr.ANAL_T1         -- ANAL_T1   -- Business Type
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2 end -- ANAL_T2  -- Line of Business
			 ,ibnr.ANAL_T7 -- ANAL_T7   -- Branch
			 --,Case 
			--	When  AssumedDirectFlag = '-9999' then ' '
       		--	Else	 AssumedDirectFlag 
       		 -- end -- ANAL_T8   
			 ,aslob.aslobcode 		-- ANAL_T9     
			 ,admn.SourceSystem    -- SourceSystem
			 ,L01 
					 ,L02 
					 ,L03 
					 ,L04 
					 ,L05 
					 ,L06 
					 ,L07 
					 ,L08 
					 ,L09 
					 ,L10 
					 ,gd1
					 ,origcurcode

		
							      
--------------------------------------------------------------------------------------------	  
--ACCOUNTING TREATMENT 36-CODED BY RAMANPREET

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
						   ,[SubjectToPooling] 
						   ,[SubjectToICP]
						   ,[SubjectToICPAssumption]
						   ,[DueDate]
						   ,[DateAdded]
						   ,[SourceSystem]
						   ,[Policy_Number],							
							L_01,
							L_02,
							L_03,
							L_04,
							L_05,
							L_06,
							L_07,
							L_08,
							L_09,
							L_10,
							GeneralDesc) 
		 SELECT 
			 admn.AccountingTreatmentID
			 ,Period
			 ,admn.AccountCode as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			 ,SUM(Round(ULAE_AMT * admn.Multiplier, 2)) as Amount
			 ,CASE WHEN ULAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit           
			 ,ORIGCURCODE as CurrencyCode -- This will always be USD for IBNR
			 ,NULL as ConverstionRate -- This will always be 1 for IBNR
			 ,SUM(Round([ULAE_AMT_OrigCur] * admn.Multiplier, 2)) as OtherAmount -- Same as above, no need to calculate currency exchange
			 ,admn.JournalType as JournalType -- Updated Journal Type here on 30-DEC-2011 for YE
			 ,admn.JournalSource
			,Case when IBNR.L01 in ('DPR','DCI','DCS') and admn.AccountCode='20351'   then '21415'   
					       when IBNR.L01 in ('DPR','DCI','DCS') and admn.AccountCode='50951'   then '51515'                    
							Else   'IBNR'   
					  End as TransactionReference,  
		  
					 Case when IBNR.L01 in ('DPR','DCI','DCS')    then   ibnr.Description                   
							Else 'Monthly ULAE - IBNR'     
					  
					 End as Description
			 ,ibnr.MBU 	     		as LegalEntity    -- Legal Entity is a key   
			 ,0  		as SubjectToPooling
			 ,0  		as SubjectToICP  
			 ,0  		as SubjectToICPAssumption 
			 ,null as DueDate  -- We don't use Due Date for Premium, will use it for claims
			 ,GETDATE() as DateAdded	
			 ,admn.SourceSystem 	as SourceSystem
			 ,cast(' ' as varchar(75)) 	as Policy_Number    
			, ibnr.L01,
					ibnr.L02,
					ibnr.L03,
					ibnr.L04,
					ibnr.L05,
					ibnr.L06,
					ibnr.L07,
					ibnr.L08,
					ibnr.L09,
					ibnr.L10,
					ibnr.GD1	   
		FROM (SELECT Period, 
									PolicySource, 
									legalmap.SUNGLLegalEntityCode as LegalEntity,		
									LegalEntity as SourceLegalEntity,
									FinProdGroup as Description, 
									AccidentYear, 
									AssumedDirectFlag, 
									StateCode, 
									TransactionASLOB, 
									BM.BranchCode as ANAL_T7,
									[ULAE_AMT],origcurcode,[ULAE_AMT_OrigCur], PolicyYear,
									s.MBU,isnull(L01,'') L01,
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
								from   IBNR.dbo.ULAE_Monthly_SunGL_Staging s	-- Fact table
								  join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity -- match on legal Entity from IBNR 
								   and legalmap.BranchCode = ANAL_T7 -- match on Branch  
								   and legalmap.active = 1	
								  Join 
											(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
													on BM.EdwBranchCode = ANAL_T7								   				
						WHERE PolicySource = 'GENIUS' 
								and PERIOD = @period and ([ULAE_AMT] <> 0 OR [ULAE_AMT_OrigCur] <> 0)) ibnr
								--AND SUBSTRING(ANAL_T1,1,1) <> 'I' -- Only include US busuiness (I == International)
								--and USACompany =1 
								
								--and LloydsFlag = 0 ) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
					JOIN (SELECT  Distinct 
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
								cus.LegalEntity as legalEntity
								--legal.LegalEntityCode as SourceLegalEntity    
								
								FROM  admin.AccountingTreatmentCustomizations_v6 cus
								
								--inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal -- Map Legal Entity Codes between EDW & SunGL
								--	ON legal.SUNGLLegalEntityCode = cus.LegalEntity
								--	and legal.Active = 1 
								
								Inner Join  admin.AccountingTreatmentControl_v6 cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									--and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment_v6 at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
								where  at.SubjectArea = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	AND at.Treatment = 'Monthly ULAE IBNR') admn --  AccountingTreatmentid = 36
										--AND cus.LegalEntity NOT IN ('LSS','LSL','AHO', 'ASG') )  admn 
						ON ibnr.MBU = admn.LegalEntity		 
						--and ibnr.SourceLegalEntity = admn.SourceLegalEntity     
					Left Join DM_DataStandard.Genius.LocationCodeMap st -- Uses the Data Standard's State Mapping Tables
								ON ibnr.statecode = st.EDWLocationCOde 
								and st.Active = 1  -- Based on EDW's all cap State Name
					Left JOIN
						 DM_DataStandard.SunGL.ASLOBMap aslob -- Uses the Data Standard's State Mapping Tables
								 ON ibnr.TransactionASLOB = aslob.edwASLOBCode   
		GROUP BY
			 admn.AccountingTreatmentID
			 ,Period
			 ,admn.AccountCode -- AccountCode
			 ,CASE WHEN ULAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END -- CreditDebit           
			 ,admn.JournalType
			 ,admn.JournalTypeYE -- Added this here on 30-DEC-2011 for YE          
			 ,admn.JournalSource
			 ,Case when IBNR.L01 in ('DPR','DCI','DCS') and admn.AccountCode='20351'   then '21415'   
					       when IBNR.L01 in ('DPR','DCI','DCS') and admn.AccountCode='50951'   then '51515'                    
							Else   'IBNR'   
					  End ,  
		  
					 Case when IBNR.L01 in ('DPR','DCI','DCS')    then   ibnr.Description                   
							Else 'Monthly ULAE - IBNR'     
					  
					 End 
			 ,ibnr.mbu  -- LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name   
			 ,admn.SourceSystem    -- SourceSystem
			 ,origcurcode 
			 ,ibnr.L01,
					ibnr.L02,
					ibnr.L03,
					ibnr.L04,
					ibnr.L05,
					ibnr.L06,
					ibnr.L07,
					ibnr.L08,
					ibnr.L09,
					ibnr.L10,
					ibnr.GD1	   

								 	  
--------------------------------------------------------------	        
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
    























