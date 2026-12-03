-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Insert_Subledger_IBNR_Monthly_Genius



CREATE Procedure [dbo].[usp_Insert_Subledger_IBNR_Monthly_Genius] 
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
**     9/28/2015    DZ  Add AAO logic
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

 declare @ex_hkd varchar(255)
 declare @ex_sgd varchar(255)

Select @ex_hkd = ExchangeRate From EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC Where ISOCode='HKD' and REPLACE(JoinMonth, '/', '0' )= @Period
Select @ex_sgd = ExchangeRate From EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC Where ISOCode='SGD' and REPLACE(JoinMonth, '/', '0' )= @Period
    
Begin Try 

	BEGIN TRANSACTION

		--------------------  Insert IBNR Gross Monthly Payments --Treatment ID 33 US Business -----------------------------------------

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
			 ,admn.AccountCode as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			 ,SUM(Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)) as Amount
			 ,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit   ELSE admn.ContraCreditDebit END as CreditDebit           
			 ,'USD' as CurrencyCode -- This will always be USD for IBNR
			 ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
			 ,SUM(Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)) as OtherAmount -- no need to calculate currency exchange
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			 end as JournalType          
			,admn.JournalSource as JournalSource
			,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR' as TransactionReference
			,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR' as Description
			,ibnr.LegalEntity as LegalEntity	-- Legal Entity is a key field 
			,'' as ANAL_T0	   -- Location Code is no longer needed
			,ibnr.ANAL_T1 as ANAL_T1   -- Business Type 
			,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2   -- Line of Business
			,cast(' ' as varchar(15)) as ANAL_T3   -- not needed for US Business
			,cast(' ' as varchar(15)) as ANAL_T4   -- not needed for US Business 
			,cast(' ' as varchar(15)) as ANAL_T5   -- not needed for US Business  -- Analysis Code T4 is not use for Premium Booking
			,cast(' ' as varchar(15)) as ANAL_T6   -- not needed for US Business  -- Analysis Code T6 is not use for Premium Booking
			,ibnr.ANAL_T7 as ANAL_T7   -- Branch 
			,Case 
				When  ibnr.AssumedDirectFlag = '-9999' then ' '
       			Else	 ibnr.AssumedDirectFlag 
       		end	 AS ANAL_T8   -- Assumed Direct 
			,aslob.aslobcode as ANAL_T9    -- ASLOB Code     
			,0 as SubjectToPooling  -- not needed for US Business           
			,0 as SubjectToICP       -- not needed for US Business           
			,0 as SubjectToICPAssumption  -- not needed for US Business           
			,null as DueDate    -- not needed for US Business
			,GETDATE() as DateAdded
			,admn.SourceSystem as SourceSystem -- always Genius 
			,cast(' ' as varchar(75)) as Policy_Number   --not needed for US Business           	
			FROM (SELECT Period, -- This select gets the IBNR Side of the Transaction 1 row returned per transaction
									PolicySource, 
									legalmap.SUNGLLegalEntityCode as LegalEntity, --  key field for join to second select below  
									LegalEntity as SourceLegalEntity, -- key field for join to second select below 
									Description, 
									ANAL_T1, 
									ANAL_T2, 
									AccidentYear, 
									AssumedDirectFlag, 
									StateCode, 
									TransactionASLOB, 
									BM.BranchCode as ANAL_T7, GrossIBNRChange_Total,  CededIBNRChange_Total, PolicyYear
								from  IBNR.dbo.IBNR_Monthly_SunGL_Staging -- IBNR Fact table
								 join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity -- match on legal Entity from IBNR Fact Table 
								   and legalmap.BranchCode = ANAL_T7  -- match on Branch  from IBNR Fact Table 
								   and legalmap.active = 1 -- match only to active legal entities
								  Join 
											(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
													on BM.EdwBranchCode = ANAL_T7	
						WHERE PolicySource = 'GENIUS' -- IBNR FactTable has multiple source systems get Genius only   
								and PERIOD = @PERIOD
								--AND SUBSTRING(ANAL_T1,1,1) <> 'I'  -- Only include US busuiness (I == International)
								and USACompany =1 
								and (GrossIBNRChange_Total <> 0)
								and LloydsFlag = 0 ) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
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
								cus.LegalEntity as legalEntity,
								legal.LegalEntityCode as SourceLegalEntity    
					  FROM  admin.AccountingTreatmentCustomizations cus
								inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity	 -- Match legal entities on the Legal Entity Map and Custom tables
									and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment at  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
							where  at.SubjectArea     = 'IBNR' -- Filter for IBNR
								AND cus.SourceSystem = 'GENIUS'	 -- Filter for Genius
								AND at.Treatment = 'Monthly Gross IBNR'	
								AND cus.LegalEntity NOT IN ('LSS','LSL','AHO','ASG') )  admn --AccountingTreatmentid = 33 Monthly Gross IBNR 
					ON ibnr.Legalentity = admn.LegalEntity		
					and ibnr.SourceLegalEntity = admn.SourceLegalEntity   
					Left JOIN
							DM_DataStandard.Genius.LocationCodeMap st -- Uses the Data Standard's State Mapping Tables
								ON ibnr.statecode = st.EDWLocationCOde 
								and st.Active = 1 -- Based on EDW's all cap State Name
					Left JOIN
						 DM_DataStandard.SunGL.ASLOBMap aslob -- Uses the Data Standard's State Mapping Tables
								 ON ibnr.TransactionASLOB = aslob.edwASLOBCode    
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
			,ibnr.LegalEntity -- LegalEntity  
			--,case when st.LocationCode = '-9999' then '  ' 
			--		when st.LocationCode is null then ' ' 
			--		else st.LocationCode 
			--  end -- Location Code ANAL_T0
			,ibnr.ANAL_T1 -- Business Type  ANAL_T1 
			,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end -- Line of Business ANAL_T2
			,ibnr.ANAL_T7 -- Branch  ANAL_T7
			,Case 
					When  ibnr.AssumedDirectFlag = '-9999' then ' '
       				Else	 ibnr.AssumedDirectFlag 
       			end -- Assumed Direct ANAL_T8   
			,aslob.aslobcode -- ASLOB ANAL_T9        
			,admn.SourceSystem -- SourceSystem
			
		        
		--------------------  Insert IBNR Gross Monthly Payments --Treatment ID 33 International Business No Lloyds and AAO Data -----------------------------------------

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
			,admn.AccountCode as AccountCode
			,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			,SUM(Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2))	 as Amount
			,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit ELSE admn.ContraCreditDebit END as CreditDebit           
			,'USD' as CurrencyCode -- This will always be USD for IBNR
			,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
			,SUM(Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)) as OtherAmount -- Same as above, no need to calculate currency exchange
			,Case when substring(ibnr.Period,5,3) = '012'
				then admn.JournalTypeYE
				else  admn.JournalType	
			end    as JournalType          
			,admn.JournalSource  as JournalSource
			,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as TransactionReference
			,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as Description
			,ibnr.LegalEntity as LegalEntity  -- Legal Entity is a key field when creating the extract files, it determins the files name
			,cast(' ' as varchar(15)) as ANAL_T0 -- not needed for International 
			--,cast(' ' as varchar(15))   as ANAL_T1 -- not needed for International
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
			,cast(' ' as varchar(15)) as ANAL_T3 --not needed for International 
			,cast(' ' as varchar(15)) as ANAL_T4 --not needed for International  
			,cast(' ' as varchar(15)) as ANAL_T5 --not needed for International  -- Analysis Code T4 is not use for Premium Booking
			,cast(' ' as varchar(15)) as ANAL_T6 --not needed for International  -- Analysis Code T6 is not use for Premium Booking
			,cast(' ' as varchar(15)) as ANAL_T7 --not needed for International 
			,CASE WHEN ibnr.LegalEntity NOT IN ('ALB' , 'ASP') THEN ''
			      WHEN ibnr.LegalEntity = 'ALB' AND OnShoreFlag IN ('SIF','SGTF') THEN 'MYTF'
				  WHEN ibnr.LegalEntity = 'ASP' AND OnShoreFlag = 'SIF' THEN 'SGTF'
				  WHEN ibnr.LegalEntity IN ('ALB' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
				 --WHEN m.SunGLLegalEntityCode = 'LSS' AND OnShoreFlag = 'OFSG' THEN 'OFGTF'
				  WHEN OnShoreFlag = 'Uncoded' THEN ''
				  ELSE COALESCE(OnShoreFlag,'')
			END AS ANAL_T8
			--,cast(' ' as varchar(15)) AS ANAL_T8 --not needed for International   
			,cast(' ' as varchar(15)) as ANAL_T9 --not needed for International       
			,0 	    as SubjectToPooling
			,0        as SubjectToICP  
			,0        as SubjectToICPAssumption 
			,null as DueDate -- We don't use Due Date for Premium, will use it for claims
			,GETDATE() as DateAdded
			,admn.SourceSystem    as SourceSystem
			,cast(' ' as varchar(75))  as Policy_Number   
		FROM (SELECT Period, 
									PolicySource, 
									legalmap.SunGLLegalEntityCode as LegalEntity, --legalmap.LegalEntityCode as LegalEntity, 
									LegalEntity as SourceLegalEntity,
									Description, 
									ANAL_T1, 
									ANAL_T2, 
									AccidentYear, 
									AssumedDirectFlag, 
									StateCode, 
									TransactionASLOB, 
									ANAL_T7, GrossIBNRChange_Total,  CededIBNRChange_Total, PolicyYear , OnShoreFlag
								from  IBNR.dbo.IBNR_Monthly_SunGL_Staging  -- Fact table
								 join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity -- match on legal Entity from IBNR 
								   and legalmap.BranchCode = ANAL_T7 -- match on Branch  
								   and legalmap.active = 1						
					WHERE PolicySource = 'GENIUS' 
								and PERIOD = @Period          
								--AND SUBSTRING(ANAL_T1,1,1) = 'I'   -- Only include Intl busuiness (I == International)
								and USACompany <> 1 
								and (GrossIBNRChange_Total <> 0)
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
								legal.LegalEntityCode as SourceLegalEntity    
					  FROM  admin.AccountingTreatmentCustomizations cus
								inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity
									and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
								where  at.SubjectArea     = 'IBNR'
									AND cus.SourceSystem = 'GENIUS'	
									AND at.Treatment = 'Monthly Gross IBNR'
									AND cus.LegalEntity NOT IN ('LSS','LSL','AHO','ASG')
										)  admn --  AccountingTreatmentid = 33 
						ON ibnr.Legalentity = admn.LegalEntity		
						and ibnr.SourceLegalEntity = admn.SourceLegalEntity   
		GROUP BY
			 admn.AccountingTreatmentID
			 ,ibnr.Period
			 ,admn.AccountCode -- AccountCode
			 ,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit ELSE admn.ContraCreditDebit END -- CreditDebit           
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			 end    -- JournalType          
			 ,admn.JournalSource 	   -- JournalSource
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   -- TransactionReference
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   -- Description
			 ,ibnr.LegalEntity -- LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end -- ANAL_T2  -- Line of Business
			 ,ibnr.ANAL_T1
			 ,admn.SourceSystem    -- SourceSystem
			 ,CASE WHEN ibnr.LegalEntity NOT IN ('ALB' , 'ASP') THEN ''
			      WHEN ibnr.LegalEntity = 'ALB' AND OnShoreFlag IN ('SIF','SGTF') THEN 'MYTF'
				  WHEN ibnr.LegalEntity = 'ASP' AND OnShoreFlag = 'SIF' THEN 'SGTF'
				  WHEN ibnr.LegalEntity IN ('ALB' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
				 --WHEN m.SunGLLegalEntityCode = 'LSS' AND OnShoreFlag = 'OFSG' THEN 'OFGTF'
				  WHEN OnShoreFlag = 'Uncoded' THEN ''
				  ELSE COALESCE(OnShoreFlag,'')
			  END
				
		--------------------  Insert IBNR Gross Monthly Payments --Treatment ID 33 International Business Lloyds Only -----------------------------------------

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
			,admn.AccountCode as AccountCode
			,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			,SUM(Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2))	 as Amount
			,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit ELSE admn.ContraCreditDebit END as CreditDebit           
			,'USD' as CurrencyCode -- This will always be USD for IBNR
			,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
			,SUM(Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)) as OtherAmount -- Same as above, no need to calculate currency exchange
			,Case when substring(ibnr.Period,5,3) = '012'
				then admn.JournalTypeYE
				else  admn.JournalType	
			end    as JournalType          
			,admn.JournalSource  as JournalSource
			,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as TransactionReference
			,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as Description
			,ibnr.LegalEntity as LegalEntity  -- Legal Entity is a key field when creating the extract files, it determins the files name
			
			
			
			,cast(ibnr.PolicyYear as varchar(15)) as ANAL_T0 -- not needed for International 
			--,cast(' ' as varchar(15))   as ANAL_T1 -- not needed for International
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
			,cast(' ' as varchar(15)) as ANAL_T3 --not needed for International 
			,cast(' ' as varchar(15)) as ANAL_T4 --not needed for International  
			,cast(' ' as varchar(15)) as ANAL_T5 --not needed for International  -- Analysis Code T4 is not use for Premium Booking
			,cast(' ' as varchar(15)) as ANAL_T6 --not needed for International  -- Analysis Code T6 is not use for Premium Booking
			,CASE WHEN ibnr.LegalEntity = 'LSL' THEN ibnr.ANAL_T7 
			      ELSE cast('' as varchar(15)) 
			      END AS ANAL_T7 --not needed for International 
			,CASE WHEN ibnr.LegalEntity NOT IN ('LSS' , 'ASP') THEN ''
			      WHEN ibnr.LegalEntity IN ('LSS' , 'ASP') AND OnShoreFlag = 'SIF' THEN 'SGTF'
				  WHEN ibnr.LegalEntity IN ('LSS' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
				 --WHEN m.SunGLLegalEntityCode = 'LSS' AND OnShoreFlag = 'OFSG' THEN 'OFGTF'
				  WHEN OnShoreFlag = 'Uncoded' THEN ''
				 ELSE COALESCE(OnShoreFlag,'')
			 END AS ANAL_T8
			--,cast(OnShoreFlag as varchar(15)) AS ANAL_T8 --not needed for International   
			,cast(PropCasFlag as varchar(15)) as ANAL_T9 --not needed for International       
			,0 	    as SubjectToPooling
			,0        as SubjectToICP  
			,0        as SubjectToICPAssumption 
			,null as DueDate -- We don't use Due Date for Premium, will use it for claims
			,GETDATE() as DateAdded
			,admn.SourceSystem    as SourceSystem
			,cast(' ' as varchar(75))  as Policy_Number   
		FROM (SELECT Period, 
									PolicySource, 
									legalmap.SunGLLegalEntityCode as LegalEntity, --legalmap.LegalEntityCode as LegalEntity, 
									LegalEntity 	as SourceLegalEntity,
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
									PolicyYear,
									OnShoreFlag,
									PropCasFlag																	
								from  IBNR.dbo.IBNR_Monthly_SunGL_Staging  -- Fact table
								 join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity -- match on legal Entity from IBNR 
								   and legalmap.BranchCode = ANAL_T7 -- match on Branch  
								   and legalmap.active = 1						
					WHERE PolicySource = 'GENIUS' 
								and PERIOD = @Period          
								--AND SUBSTRING(ANAL_T1,1,1) = 'I'   -- Only include Intl busuiness (I == International)
								and USACompany <> 1 
								and (GrossIBNRChange_Total <> 0)
								and LloydsFlag = 1 
								  ) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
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
								legal.LegalEntityCode as SourceLegalEntity    
					  FROM  admin.AccountingTreatmentCustomizations cus
								inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity
									and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
								where  at.SubjectArea     = 'IBNR'
									AND cus.SourceSystem = 'GENIUS'	
									AND at.Treatment = 'Monthly Gross IBNR'
									AND cus.LegalEntity IN ('LSS','LSL')
										)  admn --  AccountingTreatmentid = 33 
						ON ibnr.Legalentity = admn.LegalEntity		
						and ibnr.SourceLegalEntity = admn.SourceLegalEntity   
		GROUP BY
			 admn.AccountingTreatmentID
			 ,ibnr.Period
			 ,admn.AccountCode -- AccountCode
			 ,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit ELSE admn.ContraCreditDebit END -- CreditDebit           
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			 end    -- JournalType          
			 ,admn.JournalSource 	   -- JournalSource
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   -- TransactionReference
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   -- Description
			 ,ibnr.LegalEntity -- LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end -- ANAL_T2  -- Line of Business
			 ,ibnr.ANAL_T1
			 ,admn.SourceSystem    -- SourceSystem
			 ,cast(ibnr.PolicyYear as varchar(15)) 
			 ,CASE
						When ibnr.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
							cast(' ' as varchar(15))
						When ibnr.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
							ibnr.ANAL_T1
						When len(rtrim(ibnr.ANAL_T1)) = 3 AND SUBSTRING(ibnr.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
							ibnr.ANAL_T1
						When ibnr.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
						Else cast(' ' as varchar(15))
			 end 
			,CASE WHEN ibnr.LegalEntity = 'LSL' THEN ibnr.ANAL_T7 
			      ELSE cast('' as varchar(15)) 
			      END
			 ,CASE WHEN ibnr.LegalEntity NOT IN ('LSS' , 'ASP') THEN ''
			      WHEN ibnr.LegalEntity IN ('LSS' , 'ASP') AND OnShoreFlag = 'SIF' THEN 'SGTF'
				  WHEN ibnr.LegalEntity IN ('LSS' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
				 --WHEN m.SunGLLegalEntityCode = 'LSS' AND OnShoreFlag = 'OFSG' THEN 'OFGTF'
				  WHEN OnShoreFlag = 'Uncoded' THEN ''
				 ELSE COALESCE(OnShoreFlag,'')
			 END 
			 ,cast(PropCasFlag as varchar(15)) 
				

		--------------------  Insert IBNR Gross Monthly Payments --Treatment ID 33 International Business AAO Only -----------------------------------------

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
			,admn.AccountCode as AccountCode
			,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			-- Select ExchangeRate From EDW_PREPROD.dbo.LOOKUP_ISO_CURRENCYRATES GC Where CurrencyCode='SGD' and REPLACE(JoinMonth, '/', '0') = @Period
			,SUM(Round( Case when ibnr.LegalEntity = 'AHO' Then ibnr.GrossIBNRChange_Total * admn.Multiplier/@ex_hkd
			                 when ibnr.LegalEntity = 'ASG' Then ibnr.GrossIBNRChange_Total * admn.Multiplier/@ex_sgd
                        Else  ibnr.GrossIBNRChange_Total * admn.Multiplier 	End ,2)) as Amount
			,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit ELSE admn.ContraCreditDebit END as CreditDebit           
			,'USD' as CurrencyCode -- This will always be USD for IBNR
			,null  AS ConverstionRate -- This will always be 1 for IBNR
			,SUM(Round(ibnr.GrossIBNRChange_Total * admn.Multiplier,2)) as OtherAmount -- Same as above, no need to calculate currency exchange
			,Case when substring(ibnr.Period,5,3) = '012'
				then admn.JournalTypeYE
				else  admn.JournalType	
			end    as JournalType          
			,admn.JournalSource  as JournalSource
			,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as TransactionReference
			,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   as Description
			,ibnr.LegalEntity as LegalEntity  -- Legal Entity is a key field when creating the extract files, it determins the files name
			
			
			
			,cast(' ' as varchar(15)) as ANAL_T0 -- not needed for International 
			--,cast(' ' as varchar(15))   as ANAL_T1 -- not needed for International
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
			,cast(' ' as varchar(15)) as ANAL_T3 --not needed for International 
			,cast(' ' as varchar(15)) as ANAL_T4 --not needed for International  
			,cast(' ' as varchar(15)) as ANAL_T5 --not needed for International  -- Analysis Code T4 is not use for Premium Booking
			,cast(' ' as varchar(15)) as ANAL_T6 --not needed for International  -- Analysis Code T6 is not use for Premium Booking
			/*
			,CASE WHEN ibnr.LegalEntity = 'LSL' THEN ibnr.ANAL_T7 
			      ELSE cast('' as varchar(15)) 
			      END AS ANAL_T7 --not needed for International 
			*/
			--,ibnr.ANAL_T7  as ANAL_T7
			,branch.branchcode   as ANAL_T7	
			,CASE WHEN ibnr.LegalEntity NOT IN ('AHO' , 'ASG') THEN ''
			      WHEN ibnr.LegalEntity IN ('AHO' , 'ASG') AND OnShoreFlag = 'SIF' THEN 'SGTF'
				  WHEN ibnr.LegalEntity IN ('AHO' , 'ASG') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
				 --WHEN m.SunGLLegalEntityCode = 'LSS' AND OnShoreFlag = 'OFSG' THEN 'OFGTF'
				  WHEN OnShoreFlag = 'Uncoded' THEN ''
				 ELSE COALESCE(OnShoreFlag,'')
			 END AS ANAL_T8
			--,cast(OnShoreFlag as varchar(15)) AS ANAL_T8 --not needed for International   
			,cast(PropCasFlag as varchar(15)) as ANAL_T9 --not needed for International       
			,0 	      as SubjectToPooling
			,0        as SubjectToICP  
			,0        as SubjectToICPAssumption 
			,null as DueDate -- We don't use Due Date for Premium, will use it for claims
			,GETDATE() as DateAdded
			,admn.SourceSystem    as SourceSystem
			,cast(' ' as varchar(75))  as Policy_Number   
		FROM (SELECT Period, 
									PolicySource, 
									legalmap.SunGLLegalEntityCode as LegalEntity, --legalmap.LegalEntityCode as LegalEntity, 
									LegalEntity 	as SourceLegalEntity,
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
									PolicyYear,
									OnShoreFlag,
									PropCasFlag																	
								from  IBNR.dbo.IBNR_Monthly_SunGL_Staging  -- Fact table
								 join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity -- match on legal Entity from IBNR 
								   and legalmap.BranchCode = ANAL_T7 -- match on Branch  
								   and legalmap.active = 1						
					WHERE PolicySource = 'GENIUS' 
								and PERIOD = @Period          
								--AND SUBSTRING(ANAL_T1,1,1) = 'I'   -- Only include Intl busuiness (I == International)
								and USACompany <> 1 
								and (GrossIBNRChange_Total <> 0)
								and LloydsFlag = 0 
								  ) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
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
								legal.LegalEntityCode as SourceLegalEntity    
					  FROM  admin.AccountingTreatmentCustomizations cus
								inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity
									and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
								where  at.SubjectArea     = 'IBNR'
									AND cus.SourceSystem = 'GENIUS'	
									AND at.Treatment = 'Monthly Gross IBNR'
									AND cus.LegalEntity IN ('AHO','ASG')
										)  admn --  AccountingTreatmentid = 33 
						ON ibnr.Legalentity = admn.LegalEntity		
						and ibnr.SourceLegalEntity = admn.SourceLegalEntity   
						
Left Join ( select distinct  EdwBranchCode,    BranchCode	
						FROM DM_DataStandard.SunGL.BranchMap Where Active = 1) Branch 
						on ibnr.anal_T7 = branch.EDWBRANCHCODE 
		GROUP BY
			 admn.AccountingTreatmentID
			 ,ibnr.Period
			 ,admn.AccountCode -- AccountCode
			 ,CASE WHEN ibnr.GrossIBNRChange_Total > 0 THEN admn.CreditDebit ELSE admn.ContraCreditDebit END -- CreditDebit           
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			 end    -- JournalType          
			 ,admn.JournalSource 	   -- JournalSource
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   -- TransactionReference
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   -- Description
			 ,ibnr.LegalEntity -- LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end -- ANAL_T2  -- Line of Business
			 ,ibnr.ANAL_T1
			 ,admn.SourceSystem    -- SourceSystem
			 ,cast(ibnr.PolicyYear as varchar(15)) 
			 ,CASE
						When ibnr.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
							cast(' ' as varchar(15))
						When ibnr.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
							ibnr.ANAL_T1
						When len(rtrim(ibnr.ANAL_T1)) = 3 AND SUBSTRING(ibnr.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
							ibnr.ANAL_T1
						When ibnr.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
						Else cast(' ' as varchar(15))
			 end 
			,ibnr.ANAL_T7 
			 ,CASE WHEN ibnr.LegalEntity NOT IN ('AHO' , 'ASG') THEN ''
			      WHEN ibnr.LegalEntity IN ('AHO' , 'ASG') AND OnShoreFlag = 'SIF' THEN 'SGTF'
				  WHEN ibnr.LegalEntity IN ('AHO' , 'ASG') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
				 --WHEN m.SunGLLegalEntityCode = 'LSS' AND OnShoreFlag = 'OFSG' THEN 'OFGTF'
				  WHEN OnShoreFlag = 'Uncoded' THEN ''
				 ELSE COALESCE(OnShoreFlag,'')
			 END 
			 ,cast(PropCasFlag as varchar(15)) 
			 ,branch.branchcode
				
	                
			       	       
		--------------  Insert Monthly Gross ALAE IBNR Payments ---Treatment ID 34 US Business Type ----------------------------------------
		
		--COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.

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
			 ,admn.AccountCode as AccountCode
			 ,Convert(Varchar(10), getdate(),112) -- YYYYMMDD of current date
			 ,SUM(Round(GROSS_ALAE_AMT * admn.Multiplier,2)) as Amount
			 ,CASE WHEN GROSS_ALAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit           
			 ,'USD' as CurrencyCode  			-- This will always be USD for IBNR
			 ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
			 ,SUM(Round(Cast(GROSS_ALAE_AMT as decimal(19,2)) * admn.Multiplier, 2))			as OtherAmount -- Same as above, no need to calculate currency exchange
			 ,Case when substring(ibnr.Period,5,3) = '012' 		-- Year End Journal Types are not Accruals 
					then admn.JournalTypeYE
					else  admn.JournalType	
			  end  			as JournalType            
			 ,admn.JournalSource
			 ,'ALAE IBNR'  	as TransactionReference
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR' as Description
			 ,ibnr.LegalEntity  		     		as LegalEntity    -- Legal Entity is a key field  
			 --,case when st.LocationCode = '-9999' then '  ' 
			--		when st.LocationCode is null then ' ' 
			--		else st.LocationCode 
			 --end  			as ANAL_T0 -- State Code 
			  ,'  ' as ANAL_T0  -- T0 not required by business   
			 ,ibnr.ANAL_T1 					as ANAL_T1 -- Business Type
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2 end as ANAL_T2 -- Line of Business
			 ,cast(' ' as varchar(15)) 		as ANAL_T3 -- not needed US Business 
			 ,cast(' ' as varchar(15)) 		as ANAL_T4 -- not needed US Business  
			 ,cast(' ' as varchar(15)) 		as ANAL_T5 -- not needed US Business 
			 ,cast(' ' as varchar(15)) 		as ANAL_T6 -- not needed US Business 
			 ,ibnr.ANAL_T7 					as ANAL_T7 -- Branch
			 ,Case 
				When  AssumedDirectFlag = '-9999' then ' '
       			Else	 AssumedDirectFlag 
       		  end  		as ANAL_T8 --Assumed Direct   
			 ,aslob.aslobcode 					as ANAL_T9 --ASLOB           
			 ,0  				as SubjectToPooling  --not needed US Business
			 ,0  				as SubjectToICP       --not needed US Business 
			 ,0  				as SubjectToICPAssumption --not needed US Business
			 ,null  			as DueDate  --not needed US Business            
			 ,GETDATE()  	as DateAdded  --today 
			 ,admn.SourceSystem 			as SourceSystem  --Always Genius
			 ,cast(' ' as varchar(75)) 		as Policy_Number  --not needed 
		FROM (SELECT Period, 
									PolicySource, 
									legalmap.STATLegalEntityCode as LegalEntity,		
									LegalEntity as SourceLegalEntity,
									FinProdGroup as Description, 
									ANAL_T1, 
									ANAL_T2, 
									AccidentYear, 
									AssumedDirectFlag, 
									StateCode, 
									TransactionASLOB, 
									ANAL_T7, GROSS_ALAE_AMT,  CEDED_ALAE_AMT, PolicyYear
								from   IBNR.dbo.ALAE_Monthly_SunGL_Staging -- Fact table
								  join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity -- match on legal Entity from IBNR 
								   and legalmap.BranchCode = ANAL_T7     -- match on Branch  
								   and legalmap.active = 1			 
							WHERE PolicySource = 'GENIUS' 
								and PERIOD = @PERIOD  
								--AND SUBSTRING(ANAL_T1,1,1) <> 'I' -- Only include US busuiness (I == International)
								and USACompany =1 
								and (GROSS_ALAE_AMT <> 0)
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
								legal.LegalEntityCode as SourceLegalEntity    
								FROM  admin.AccountingTreatmentCustomizations cus
								inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal -- Map Legal Entity Codes between EDW & SunGL
									ON legal.StatLegalEntityCode = cus.LegalEntity
									and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
										AND at.Treatment = 'Monthly Gross IBNR ALAE')  admn --  AccountingTreatmentid = 34 
						ON ibnr.Legalentity = admn.LegalEntity	
						and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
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
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ALAE IBNR' -- TransactionReference
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR' -- Description
			 ,ibnr.LegalEntity  		     			-- LegalEntity    -- Legal Entity is a key  
			 ,ibnr.ANAL_T1  	-- ANAL_T1   -- Business Type
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end -- ANAL_T2  -- Line of Business
			 ,ibnr.ANAL_T7  	-- ANAL_T7   -- Branch
			 ,Case 
				When  AssumedDirectFlag = '-9999' then ' '
       			Else	 AssumedDirectFlag 
       		  end  				-- ANAL_T8   
		     ,aslob.aslobcode  	-- ANAL_T9 
			 ,admn.SourceSystem  -- SourceSystem
		  
      
		--END COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.
		



		-------------- Insert Monthly IBNR ALEA Payments ----Accounting Treatment 61 US Business Type---------------------------------------
		--COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.	
		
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
			 ,admn.AccountCode as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			 ,SUM(Round(GROSS_ALAE_AMT * admn.Multiplier, 2)) as Amount
			 ,CASE WHEN GROSS_ALAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit           
			 ,'USD' as CurrencyCode -- This will always be USD for IBNR
			 ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
			 ,SUM(Round(Cast(GROSS_ALAE_AMT as decimal(19,2)) * admn.Multiplier, 2)) as OtherAmount -- Same as above, no need to calculate currency exchange
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			 end  	as JournalType           
			 ,admn.JournalSource
			 ,'ALAE IBNR' as TransactionReference
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR' as Description
			 ,ibnr.LegalEntity as LegalEntity    -- Legal Entity is a key 
			 --,case when st.LocationCode = '-9999' then '  ' 
				  --when st.LocationCode is null then ' ' 
				  --else   st.LocationCode 
			  --end  	as ANAL_T0   -- State Code
			   ,'  ' as ANAL_T0  -- T0 not required by business
			 ,ibnr.ANAL_T1 			as ANAL_T1   -- Business Type
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2   -- Line of Business
			 ,cast(' ' as varchar(15)) as ANAL_T3    -- not needed for US Business 
			 ,cast(' ' as varchar(15)) as ANAL_T4    -- not needed for US Business
			 ,cast(' ' as varchar(15)) as ANAL_T5    -- not needed for US Business
			 ,cast(' ' as varchar(15)) as ANAL_T6    -- not needed for US Business
			 ,ibnr.ANAL_T7 as ANAL_T7		--Branch
			 ,Case 
				When  AssumedDirectFlag = '-9999' then ' '
       			Else	 AssumedDirectFlag 
       		  end  AS ANAL_T8   
			 ,aslob.aslobcode as ANAL_T9      
			 ,0  	as SubjectToPooling
			 ,0  	as SubjectToICP  
			 ,0  	as SubjectToICPAssumption 
			 ,null  as DueDate  -- not needed for US Business
			 ,GETDATE() 				as DateAdded
			 ,admn.SourceSystem 	as SourceSystem
			 ,cast(' ' as varchar(75)) as Policy_Number   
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
									ANAL_T7, GROSS_ALAE_AMT,  CEDED_ALAE_AMT, PolicyYear
								 from   IBNR.dbo.ALAE_Monthly_SunGL_Staging -- IBNR Fact table
								 join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity -- match on legal Entity from IBNR and translate to SUNGL 
								   and legalmap.BranchCode = ANAL_T7 -- match on Branch  
								   and legalmap.active = 1		
					WHERE PolicySource = 'GENIUS' -- Filter for Genius Only 
								--AND SUBSTRING(ANAL_T1,1,1) <> 'I' -- Only include US busuiness (I == International)
								and USACompany =1 
								and PERIOD = @PERIOD 		-- Filter for Specific Period 
								and (GROSS_ALAE_AMT <> 0)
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
								legal.LegalEntityCode as SourceLegalEntity    
					  FROM  admin.AccountingTreatmentCustomizations cus
								inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal -- Map Legal Entity Codes between EDW & SunGL
									ON legal.STATLegalEntityCode = cus.LegalEntity
									and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
										AND at.Treatment = 'Monthly IBNR ALAE')  admn --  AccountingTreatmentid = 61 
						ON ibnr.Legalentity = admn.LegalEntity	
						and ibnr.SourceLegalEntity = admn.SourceLegalEntity      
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
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ALAE IBNR' -- TransactionReference
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'         -- Description
			 ,ibnr.LegalEntity 		 -- LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name
			 ,ibnr.ANAL_T1     -- ANAL_T1       -- Business Type
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end -- ANAL_T2  -- Line of Business
			 ,ibnr.ANAL_T7 	  -- ANAL_T7	       --Branch
			 ,Case 
				When  AssumedDirectFlag = '-9999' then ' '
       			Else	 AssumedDirectFlag 
       		  end -- ANAL_T8   
			 ,aslob.aslobcode 		-- ANAL_T9      
			 ,admn.SourceSystem    -- SourceSystem
	      

		--END COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.	

			      
		 
		------------  Insert Monthly CEDED IBNR Payments ----Treatment ID 35  US Business ---------------------------------------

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
			 ,admn.AccountCode  as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			 ,SUM(Round(CededIBNRChange_Total * admn.Multiplier, 2)) as Amount
			 ,CASE WHEN CededIBNRChange_Total > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit           
			 ,'USD' as CurrencyCode -- This will always be USD for IBNR
			 ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
			 ,SUM(Round(Cast(CededIBNRChange_Total as decimal(19,2)) * admn.Multiplier, 2))	 as OtherAmount -- Same as above, no need to calculate currency exchange
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			  end  					as JournalType          
			 ,admn.JournalSource
			 ,'CEDE IBNR' as TransactionReference
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'	 as Description
			 ,ibnr.LegalEntity 	     					as LegalEntity    -- Legal Entity is a key  
			 ,'' as ANAL_T0 -- State Code
			 ,ibnr.ANAL_T1  	as ANAL_T1   -- Business Type
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
			 ,cast(' ' as varchar(15)) 				as ANAL_T3  -- not needed for US Business
			 ,cast(' ' as varchar(15)) 				as ANAL_T4  -- not needed for US Business
			 ,cast(' ' as varchar(15)) 				as ANAL_T5  -- Not Needed for US Business 
			 ,cast(' ' as varchar(15)) 				as ANAL_T6  -- Analysis Code T6 is not use for Premium Booking
			 ,ibnr.ANAL_T7  	as ANAL_T7 -- Branch
			 ,Case 
					When  AssumedDirectFlag = '-9999' then ' '
       				Else	 AssumedDirectFlag 
       			end  				as ANAL_T8  --assumed direct   
			 ,aslob.aslobcode  	as ANAL_T9  --aslobcode        
			 ,0  as SubjectToPooling  --not needed for US 
			 ,0  as SubjectToICP --not needed for US 
			 ,0  as SubjectToICPAssumption --not needed for US 
			 ,null  					as DueDate   --not needed         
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
									BM.BranchCode as ANAL_T7, GrossIBNRChange_Total,  CededIBNRChange_Total, PolicyYear
								from  IBNR.dbo.IBNR_Monthly_SunGL_Staging 		-- IBNR Fact table
								join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity       -- match on legal Entity from IBNR 
								   and legalmap.BranchCode = ANAL_T7     -- match on Branch  
								   and legalmap.active = 1		
								  Join 
											(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
													on BM.EdwBranchCode = ANAL_T7									   
					WHERE PolicySource = 'GENIUS' 
								and PERIOD = @PERIOD
								--AND SUBSTRING(ANAL_T1,1,1) <> 'I'   -- Only include US busuiness (I == International)
								and USACompany =1 
								and (CededIBNRChange_Total <> 0)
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
								legal.LegalEntityCode as SourceLegalEntity    
					  FROM  admin.AccountingTreatmentCustomizations cus
								inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity
									and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
							where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
										AND at.Treatment = 'Monthly Ceded IBNR'
										AND cus.LegalEntity NOT IN ('LSS','LSL','AHO', 'ASG') )  admn --AccountingTreatmentid = 35 
						ON ibnr.Legalentity = admn.LegalEntity	
						and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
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
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR' -- TransactionReference
			 ,ibnr.LegalEntity  -- LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name  
			 ,ibnr.ANAL_T1   -- ANAL_T1   -- Business Type
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2 end -- ANAL_T2  -- Line of Business
			 ,ibnr.ANAL_T7          -- ANAL_T7   -- Branch
			 ,Case 
				When  AssumedDirectFlag = '-9999' then ' '
       			Else	 AssumedDirectFlag 
       		  end -- ANAL_T8   
			 ,aslob.aslobcode -- ANAL_T9         
			 ,admn.SourceSystem -- SourceSystem
		      
			    
		------------  Insert Monthly CEDED IBNR Payments ----Treatment ID 35  International No Lloyds Data and No AWA and No AAO Data ---------------------------------------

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
			 ,admn.AccountCode as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			 ,SUM(Round(CededIBNRChange_Total * admn.Multiplier, 2))  as Amount
			 ,CASE WHEN CededIBNRChange_Total > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit           
			 ,'USD' as CurrencyCode -- This will always be USD for IBNR
			 ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
			 ,SUM(Round(Cast(CededIBNRChange_Total as decimal(19,2)) * admn.Multiplier, 2)) as OtherAmount -- Same as above, no need to calculate currency exchange
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			  end 	as JournalType          
			 ,admn.JournalSource
			 ,'CEDE IBNR' 					as TransactionReference
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'		as Description
			 ,ibnr.LegalEntity        		as LegalEntity -- Legal Entity is a key field  
			 ,cast(' ' as varchar(15)) 	as ANAL_T0 -- not needed for Internaltional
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
			 --,cast(' ' as varchar(15)) 	as ANAL_T1 -- not needed for Internaltional
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2           -- needed for Internaltional
			 ,cast(' ' as varchar(15)) 	as ANAL_T3      -- not needed for Internaltional
			 ,cast(' ' as varchar(15)) 	as ANAL_T4      -- not needed for Internaltional
			 ,cast(' ' as varchar(15)) 	as ANAL_T5      -- not needed for Internaltional
			 ,cast(' ' as varchar(15)) 	as ANAL_T6      -- not needed for Internaltional
			 ,cast(' ' as varchar(15)) 	as ANAL_T7      -- not needed for Internaltional
			 ,CASE WHEN ibnr.LegalEntity NOT IN ('ALB' , 'ASP') THEN ''
			       WHEN ibnr.LegalEntity = 'ALB' AND OnShoreFlag IN ('SIF','SGTF') THEN 'MYTF'
				   WHEN ibnr.LegalEntity = 'ASP' AND OnShoreFlag = 'SIF' THEN 'SGTF'
			       WHEN ibnr.LegalEntity IN ('ALB' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
				   WHEN OnShoreFlag = 'Uncoded' THEN ''
				   ELSE COALESCE(OnShoreFlag,'')
			  END AS ANAL_T8
			 --,cast(' ' as varchar(15))  AS ANAL_T8      -- not needed for Internaltional           
			 ,cast(' ' as varchar(15))  as ANAL_T9      -- not needed for Internaltional 
			 ,0 			as SubjectToPooling      -- not needed for Internaltional
			 ,0 			as SubjectToICP           -- not needed for Internaltional 
			 ,0 			as SubjectToICPAssumption -- not needed for Internaltional
			 ,null 		as DueDate        -- not needed for International  
			 ,GETDATE() as DateAdded
			 ,admn.SourceSystem 		as SourceSystem
			 ,cast(' ' as varchar(75)) 	as Policy_Number           -- not needed for Internaltional   
			FROM (SELECT Period, 
									PolicySource, 
									legalmap.SUNGLLegalEntityCode						as LegalEntity,		
									LegalEntity											as SourceLegalEntity,
									Description, 
									ANAL_T1, 
									ANAL_T2, 
									AccidentYear, 
									AssumedDirectFlag, 
									StateCode, 
									TransactionASLOB, 
									ANAL_T7, GrossIBNRChange_Total,  CededIBNRChange_Total, PolicyYear , OnShoreFlag
								from  IBNR.dbo.IBNR_Monthly_SunGL_Staging -- Fact table
								join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity  -- match on legal Entity from IBNR 
								   and legalmap.BranchCode = ANAL_T7 -- match on Branch  
								   and legalmap.active = 1					
					WHERE PolicySource = 'GENIUS' 
								--AND SUBSTRING(ANAL_T1,1,1) = 'I' -- Only include US busuiness (I == International)
								and USACompany <> 1 
								and PERIOD = @PERIOD
								and (CededIBNRChange_Total <> 0)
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
								legal.LegalEntityCode as SourceLegalEntity    
								FROM  admin.AccountingTreatmentCustomizations cus
								inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal  -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity
									and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
								where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Monthly Ceded IBNR'
								AND cus.LegalEntity NOT IN ('AWA','LSS', 'AHO', 'ASG'))  admn --  AccountingTreatmentid = 35 
						ON ibnr.Legalentity = admn.LegalEntity	
						and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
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
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   -- TransactionReference
			 ,ibnr.LegalEntity  -- LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name 
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2 end -- ANAL_T2  -- Line of Business
			 ,ibnr.ANAL_T1
			 ,admn.SourceSystem    -- SourceSystem
			 ,CASE WHEN ibnr.LegalEntity NOT IN ('ALB' , 'ASP') THEN ''
			       WHEN ibnr.LegalEntity = 'ALB' AND OnShoreFlag IN ('SIF','SGTF') THEN 'MYTF'
				   WHEN ibnr.LegalEntity = 'ASP' AND OnShoreFlag = 'SIF' THEN 'SGTF'
				   WHEN ibnr.LegalEntity IN ('ALB' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
				   WHEN OnShoreFlag = 'Uncoded' THEN ''
				   ELSE COALESCE(OnShoreFlag,'')
			  END 

------------  Insert Monthly CEDED IBNR Payments ----Treatment ID 35  International Data for AWA only ---------------------------------------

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
			 ,admn.AccountCode as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			 ,SUM(Round(CededIBNRChange_Total * admn.Multiplier, 2))  as Amount
			 ,CASE WHEN CededIBNRChange_Total > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit           
			 ,'USD' as CurrencyCode -- This will always be USD for IBNR
			 ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
			 ,SUM(Round(Cast(CededIBNRChange_Total as decimal(19,2)) * admn.Multiplier, 2)) as OtherAmount -- Same as above, no need to calculate currency exchange
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			  end 	as JournalType          
			 ,admn.JournalSource
			 ,'CEDE IBNR' as TransactionReference
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR' as Description
			 ,ibnr.LegalEntity as LegalEntity -- Legal Entity is a key field  
			 ,cast(' ' as varchar(15)) 	as ANAL_T0 -- not needed for Internaltional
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
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2 end as ANAL_T2          
			 ,cast(' ' as varchar(15)) 	as ANAL_T3      
			 ,cast(' ' as varchar(15)) 	as ANAL_T4      
			 ,cast(' ' as varchar(15)) 	as ANAL_T5     
			 ,cast(' ' as varchar(15)) 	as ANAL_T6      
			 ,ANAL_T7   
			 ,cast(' ' as varchar(15))  AS ANAL_T8                 
			 ,cast(' ' as varchar(15))  as ANAL_T9     
			 ,0 as SubjectToPooling     
			 ,0 as SubjectToICP          
			 ,0 as SubjectToICPAssumption 
			 ,null as DueDate        
			 ,GETDATE() as DateAdded
			 ,admn.SourceSystem as SourceSystem
			 ,cast(' ' as varchar(75)) 	as Policy_Number           
			FROM (SELECT Period, 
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
									BM.BranchCode AS ANAL_T7, GrossIBNRChange_Total,  CededIBNRChange_Total, PolicyYear , OnShoreFlag
								from  IBNR.dbo.IBNR_Monthly_SunGL_Staging -- Fact table
								join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
									on   legalmap.LegalEntityCode = LegalEntity  -- match on legal Entity from IBNR 
									and legalmap.BranchCode = ANAL_T7 -- match on Branch  
									and legalmap.active = 1
								Join (Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
									on BM.EdwBranchCode = ANAL_T7						
					WHERE PolicySource = 'GENIUS' 
								--AND SUBSTRING(ANAL_T1,1,1) = 'I' -- Only include US busuiness (I == International)
								and USACompany <> 1 
								and PERIOD = @PERIOD
								and (CededIBNRChange_Total <> 0)
								and LloydsFlag = 0
								AND legalmap.SUNGLLegalEntityCode = 'AWA' ) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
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
								legal.LegalEntityCode as SourceLegalEntity    
								FROM  admin.AccountingTreatmentCustomizations cus
								inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal  -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity
									and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
								where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Monthly Ceded IBNR'
								AND cus.LegalEntity <> 'LSS'
								AND cus.LegalEntity = 'AWA' )  admn --  AccountingTreatmentid = 35 
						ON ibnr.Legalentity = admn.LegalEntity	
						and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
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
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   -- TransactionReference
			 ,ibnr.LegalEntity  -- LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name 
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2 end -- ANAL_T2  -- Line of Business
			 ,ibnr.ANAL_T1 , IBNR.ANAL_T7
			 ,admn.SourceSystem    -- SourceSystem
			 ,CASE WHEN ibnr.LegalEntity NOT IN ('ALB' , 'ASP') THEN ''
			       WHEN ibnr.LegalEntity IN ('ALB' , 'ASP') AND OnShoreFlag = 'SIF' THEN 'SGTF'
				   WHEN ibnr.LegalEntity IN ('ALB' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
				   WHEN OnShoreFlag = 'Uncoded' THEN ''
				   ELSE COALESCE(OnShoreFlag,'')
			  END 

	      	   
		------------  Insert Monthly CEDED IBNR Payments ----Treatment ID 35  International Lloyds Data ---------------------------------------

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
			 ,admn.AccountCode as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			 ,SUM(Round(CededIBNRChange_Total * admn.Multiplier, 2))  as Amount
			 ,CASE WHEN CededIBNRChange_Total > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit           
			 ,'USD' as CurrencyCode -- This will always be USD for IBNR
			 ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
			 ,SUM(Round(Cast(CededIBNRChange_Total as decimal(19,2)) * admn.Multiplier, 2)) as OtherAmount -- Same as above, no need to calculate currency exchange
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			  end 	as JournalType          
			 ,admn.JournalSource
			 ,'CEDE IBNR' 					as TransactionReference
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'		as Description
			 ,ibnr.LegalEntity as LegalEntity -- Legal Entity is a key field  
			 ,CAST(CASE WHEN ibnr.LegalEntity = 'AWA' THEN ''
			       ELSE  cast(PolicyYear as varchar(15)) 
				   END AS VARCHAR(15)) AS ANAL_T0 -- not needed for Internaltional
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
			 --,cast(' ' as varchar(15)) 	as ANAL_T1 -- not needed for Internaltional
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2           -- needed for Internaltional
			 ,cast(' ' as varchar(15)) 	as ANAL_T3      -- not needed for Internaltional
			 ,cast(' ' as varchar(15)) 	as ANAL_T4      -- not needed for Internaltional
			 ,cast(' ' as varchar(15)) 	as ANAL_T5      -- not needed for Internaltional
			 ,cast(' ' as varchar(15)) 	as ANAL_T6      -- not needed for Internaltional
			 ,CAST(CASE WHEN ibnr.LegalEntity IN ('AWA','LSL') THEN ibnr.ANAL_T7 
			       ELSE '' 
				   END AS VARCHAR(15)) AS ANAL_T7      -- not needed for Internaltional
			 ,CASE WHEN ibnr.LegalEntity NOT IN ('LSS' , 'ASP') THEN ''
			       WHEN ibnr.LegalEntity IN ('LSS' , 'ASP') AND OnShoreFlag = 'SIF' THEN 'SGTF'
				   WHEN ibnr.LegalEntity IN ('LSS' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
				   WHEN OnShoreFlag = 'Uncoded' THEN ''
				   ELSE COALESCE(OnShoreFlag,'')
			  END AS ANAL_T8
			 --,cast(OnShoreFlag as varchar(15))  AS ANAL_T8      -- not needed for Internaltional  
			  ,CAST(CASE WHEN ibnr.LegalEntity = 'AWA' THEN  '' 
			       ELSE PropCasFlag 
				   END AS VARCHAR(15)) AS ANAL_T9		
			 ,0 as SubjectToPooling      -- not needed for Internaltional
			 ,0 as SubjectToICP           -- not needed for Internaltional 
			 ,0 as SubjectToICPAssumption -- not needed for Internaltional
			 ,null as DueDate        -- not needed for International  
			 ,GETDATE() as DateAdded
			 ,admn.SourceSystem as SourceSystem
			 ,cast(' ' as varchar(75)) 	as Policy_Number           -- not needed for Internaltional   
			FROM (SELECT Period, 
									PolicySource, 
									legalmap.SUNGLLegalEntityCode						as LegalEntity,		
									LegalEntity											as SourceLegalEntity,
									Description, 
									ANAL_T1, 
									ANAL_T2, 
									AccidentYear, 
									AssumedDirectFlag, 
									StateCode, 
									TransactionASLOB, 
									BM.BranchCode as ANAL_T7, GrossIBNRChange_Total,  CededIBNRChange_Total, PolicyYear,
									OnShoreFlag,
									PropCasFlag
								from  IBNR.dbo.IBNR_Monthly_SunGL_Staging -- Fact table
								join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity  -- match on legal Entity from IBNR 
								   and legalmap.BranchCode = ANAL_T7 -- match on Branch  
								   and legalmap.active = 1	
								Join (Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
									on BM.EdwBranchCode = ANAL_T7					
					WHERE PolicySource = 'GENIUS' 
								--AND SUBSTRING(ANAL_T1,1,1) = 'I' -- Only include US busuiness (I == International)
								and USACompany <> 1 
								and PERIOD = @PERIOD
								and (CededIBNRChange_Total <> 0)
								and LloydsFlag = 1
								  ) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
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
								legal.LegalEntityCode as SourceLegalEntity    
								FROM  admin.AccountingTreatmentCustomizations cus
								inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal  -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity
									and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
								where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Monthly Ceded IBNR'
								AND cus.LegalEntity IN ('AWA','LSS','LSL') )  admn --  AccountingTreatmentid = 35 
						ON ibnr.Legalentity = admn.LegalEntity	
						and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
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
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   -- TransactionReference
			 ,ibnr.LegalEntity  -- LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name 
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2 end -- ANAL_T2  -- Line of Business
			 ,ibnr.ANAL_T1
			 ,admn.SourceSystem    -- SourceSystem	
			 	 ,cast(ibnr.PolicyYear as varchar(15)) 
			,CASE
						When ibnr.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
							cast(' ' as varchar(15))
						When ibnr.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
							ibnr.ANAL_T1
						When len(rtrim(ibnr.ANAL_T1)) = 3 AND SUBSTRING(ibnr.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
							ibnr.ANAL_T1
						When ibnr.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
						Else cast(' ' as varchar(15))
			end 
			,CAST(CASE WHEN ibnr.LegalEntity IN ('AWA','LSL') THEN ibnr.ANAL_T7 
			       ELSE '' 
				   END AS VARCHAR(15)) 
			,CASE WHEN ibnr.LegalEntity NOT IN ('LSS' , 'ASP') THEN ''
			       WHEN ibnr.LegalEntity IN ('LSS' , 'ASP') AND OnShoreFlag = 'SIF' THEN 'SGTF'
				   WHEN ibnr.LegalEntity IN ('LSS' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
				   WHEN OnShoreFlag = 'Uncoded' THEN ''
				   ELSE COALESCE(OnShoreFlag,'')
			  END    
			,CAST(CASE WHEN ibnr.LegalEntity = 'AWA' THEN  '' 
			       ELSE PropCasFlag 
				   END AS VARCHAR(15)) 
			       
			   
		------------  Insert Monthly CEDED IBNR Payments ----Treatment ID 35  International AAO Data ---------------------------------------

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
			 ,admn.AccountCode as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			 --,SUM(Round(CededIBNRChange_Total * admn.Multiplier, 2))  as Amount
			,SUM(Round( Case when ibnr.LegalEntity = 'AHO' Then ibnr.CededIBNRChange_Total * admn.Multiplier/@ex_hkd
			                 when ibnr.LegalEntity = 'ASG' Then ibnr.CededIBNRChange_Total * admn.Multiplier/@ex_sgd
                        Else  ibnr.CededIBNRChange_Total * admn.Multiplier 	End ,2)) as Amount
			 ,CASE WHEN CededIBNRChange_Total > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit           
			 ,'USD' as CurrencyCode -- This will always be USD for IBNR
			 ,Null as ConverstionRate -- This will always be 1 for IBNR
			 ,SUM(Round(Cast(CededIBNRChange_Total as decimal(19,2)) * admn.Multiplier, 2)) as OtherAmount -- Same as above, no need to calculate currency exchange
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			  end 	as JournalType          
			 ,admn.JournalSource
			 ,'CEDE IBNR' 					as TransactionReference
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'		as Description
			 ,ibnr.LegalEntity as LegalEntity -- Legal Entity is a key field  
			 /*
			 ,CAST(CASE WHEN ibnr.LegalEntity = 'AWA' THEN ''
			       ELSE  cast(PolicyYear as varchar(15)) 
				   END AS VARCHAR(15)) AS ANAL_T0 -- not needed for Internaltional
			 */
			 , cast(' ' as varchar(15)) as ANAL_T0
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
			 --,cast(' ' as varchar(15)) 	as ANAL_T1 -- not needed for Internaltional
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2           -- needed for Internaltional
			 ,cast(' ' as varchar(15)) 	as ANAL_T3      -- not needed for Internaltional
			 ,cast(' ' as varchar(15)) 	as ANAL_T4      -- not needed for Internaltional
			 ,cast(' ' as varchar(15)) 	as ANAL_T5      -- not needed for Internaltional
			 ,cast(' ' as varchar(15)) 	as ANAL_T6      -- not needed for Internaltional
			 ,CAST(CASE WHEN ibnr.LegalEntity IN ('AHO','ASG') THEN ibnr.ANAL_T7
			       ELSE '' 
				   END AS VARCHAR(15)) AS ANAL_T7      -- not needed for Internaltional
			 ,CASE WHEN ibnr.LegalEntity NOT IN ('AHO' , 'ASG') THEN ''
			       WHEN ibnr.LegalEntity IN ('AHO' , 'ASG') AND OnShoreFlag = 'SIF' THEN 'SGTF'
				   WHEN ibnr.LegalEntity IN ('AHO' , 'ASG') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
				   WHEN OnShoreFlag = 'Uncoded' THEN ''
				   ELSE COALESCE(OnShoreFlag,'')
			  END AS ANAL_T8
			 --,cast(OnShoreFlag as varchar(15))  AS ANAL_T8      -- not needed for Internaltional  
			 /*
			  ,CAST(CASE WHEN ibnr.LegalEntity = 'AWA' THEN  '' 
			       ELSE PropCasFlag 
				   END AS VARCHAR(15)) AS ANAL_T9
			 */	
			  ,CAST(	PropCasFlag AS VARCHAR(15)) AS ANAL_T9	
			 ,0 as SubjectToPooling      -- not needed for Internaltional
			 ,0 as SubjectToICP           -- not needed for Internaltional 
			 ,0 as SubjectToICPAssumption -- not needed for Internaltional
			 ,null as DueDate        -- not needed for International  
			 ,GETDATE() as DateAdded
			 ,admn.SourceSystem as SourceSystem
			 ,cast(' ' as varchar(75)) 	as Policy_Number           -- not needed for Internaltional   
			FROM (SELECT Period, 
									PolicySource, 
									legalmap.SUNGLLegalEntityCode						as LegalEntity,		
									LegalEntity											as SourceLegalEntity,
									Description, 
									ANAL_T1, 
									ANAL_T2, 
									AccidentYear, 
									AssumedDirectFlag, 
									StateCode, 
									TransactionASLOB, 
									BM.BranchCode as ANAL_T7, GrossIBNRChange_Total,  CededIBNRChange_Total, PolicyYear,
									OnShoreFlag,
									PropCasFlag
								from  IBNR.dbo.IBNR_Monthly_SunGL_Staging -- Fact table
								join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity  -- match on legal Entity from IBNR 
								   and legalmap.BranchCode = ANAL_T7 -- match on Branch  
								   and legalmap.active = 1	
								Join (Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
									on BM.EdwBranchCode = ANAL_T7					
					WHERE PolicySource = 'GENIUS' 
								--AND SUBSTRING(ANAL_T1,1,1) = 'I' -- Only include US busuiness (I == International)
								and USACompany <> 1 
								and PERIOD = @PERIOD
								and (CededIBNRChange_Total <> 0)
								and LloydsFlag = 0
								  ) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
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
								legal.LegalEntityCode as SourceLegalEntity    
								FROM  admin.AccountingTreatmentCustomizations cus
								inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal  -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity
									and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
								where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
								AND at.Treatment = 'Monthly Ceded IBNR'
								AND cus.LegalEntity IN ('AHO','ASG') )  admn --  AccountingTreatmentid = 35 
						ON ibnr.Legalentity = admn.LegalEntity	
						and ibnr.SourceLegalEntity = admn.SourceLegalEntity   
						
 
							   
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
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   -- TransactionReference
			 ,ibnr.LegalEntity  -- LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name 
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2 end -- ANAL_T2  -- Line of Business
			 ,ibnr.ANAL_T1
			 ,admn.SourceSystem    -- SourceSystem	
			 	 ,cast(ibnr.PolicyYear as varchar(15)) 
			,CASE
						When ibnr.ANAL_T1 IN ('B','S','I','X','R') THEN -- NOT AWW POLICY
							cast(' ' as varchar(15))
						When ibnr.ANAL_T1 IN ('BM','SM','IM','XM','RM') THEN -- AWW MASTER POLICY
							ibnr.ANAL_T1
						When len(rtrim(ibnr.ANAL_T1)) = 3 AND SUBSTRING(ibnr.ANAL_T1,1,1) IN ('B','S','I','X','R') THEN -- AWW AFFILIATE POLICY
							ibnr.ANAL_T1
						When ibnr.ANAL_T1 ='ZZZ' THEN 'ZZZ' -- Invalid Combination in AWW Master/Affiliate Policy
						Else cast(' ' as varchar(15))
			end 
			,CAST(CASE WHEN ibnr.LegalEntity IN ('AHO','ASG') THEN ibnr.ANAL_T7 
			       ELSE '' 
				   END AS VARCHAR(15)) 
			,CASE WHEN ibnr.LegalEntity NOT IN ('AHO','ASG') THEN ''
			       WHEN ibnr.LegalEntity IN ('AHO','ASG') AND OnShoreFlag = 'SIF' THEN 'SGTF'
				   WHEN ibnr.LegalEntity IN ('AHO','ASG') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
				   WHEN OnShoreFlag = 'Uncoded' THEN ''
				   ELSE COALESCE(OnShoreFlag,'')
			  END    
		    /*
			  ,CAST(CASE WHEN ibnr.LegalEntity = 'AWA' THEN  '' 
			       ELSE PropCasFlag 
				   END AS VARCHAR(15)) AS ANAL_T9
			 */	
			  ,CAST(	PropCasFlag AS VARCHAR(15))
			 
		 ---------------  Insert 'Monthly IBNR CEDED ALAE - Treatment ID 60 US Business Only ------------------------------------------

		--COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.
		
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
			 ,admn.AccountCode 				as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			 ,SUM(Round(CEDED_ALAE_AMT * admn.Multiplier, 2)) as Amount
			 ,CASE WHEN CEDED_ALAE_AMT  > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit           
			 ,'USD' as CurrencyCode -- This will always be USD for IBNR
			 ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
			 ,SUM(Round(Cast(CEDED_ALAE_AMT as decimal(19,2)) * admn.Multiplier, 2)) as OtherAmount -- Same as above, no need to calculate currency exchange
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			 end  			as JournalType    
			 ,admn.JournalSource
			 ,'CEDE ALAE'  as TransactionReference
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR' as Description
			 ,ibnr.LegalEntity        			as LegalEntity    -- Legal Entity is a key  
			 --,case when st.LocationCode = '-9999' then '  ' 
					--when st.LocationCode is null then ' ' 
					--else st.LocationCode 
			  --end  			as ANAL_T0 -- State Code
			   ,'  ' as ANAL_T0  -- T0 not required by business
			 ,ibnr.ANAL_T1 					as ANAL_T1   -- Business Type
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
			 ,cast(' ' as varchar(15)) as ANAL_T3 -- not needed
			 ,cast(' ' as varchar(15)) as ANAL_T4 -- not needed
			 ,cast(' ' as varchar(15)) as ANAL_T5 -- not needed
			 ,cast(' ' as varchar(15)) as ANAL_T6 -- not needed
			 ,ibnr.ANAL_T7 as ANAL_T7   -- Branch
			 --,Case 
			--	When  AssumedDirectFlag = '-9999' then ' '
       		--	Else	 AssumedDirectFlag 
       		 -- end            AS ANAL_T8
       		 ,'  ' as ANAL_T8  -- T8 not required by business       		    
			 ,aslob.aslobcode as ANAL_T9    
			 ,0 	           as SubjectToPooling
			 ,0    as SubjectToICP  
			 ,0    as SubjectToICPAssumption 
			 ,null as DueDate     -- not needed
			 ,GETDATE() as DateAdded
			 ,admn.SourceSystem as SourceSystem
			 ,cast(' ' as varchar(75)) as Policy_Number   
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
									ANAL_T7, GROSS_ALAE_AMT,  CEDED_ALAE_AMT, PolicyYear
								from   IBNR.dbo.ALAE_Monthly_SunGL_Staging 		-- Fact table
								   join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity -- match on legal Entity from IBNR 
								   and legalmap.BranchCode = ANAL_T7 -- match on Branch  
								   and legalmap.active = 1					
				WHERE PolicySource = 'GENIUS' 
								and PERIOD = @PERIOD
								--AND SUBSTRING(ANAL_T1,1,1) <> 'I' -- Only include US busuiness (I == International)
								and USACompany =1 
								and (CEDED_ALAE_AMT <> 0)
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
								legal.LegalEntityCode as SourceLegalEntity    
					  FROM  admin.AccountingTreatmentCustomizations cus
								inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal   -- Map Legal Entity Codes between EDW & SunGL
									ON legal.STATLegalEntityCode = cus.LegalEntity
									and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment at  -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
								where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
										AND at.Treatment = 'Monthly IBNR CEDED ALAE')  admn --  AccountingTreatmentid = 60 
						ON ibnr.Legalentity = admn.LegalEntity	
						and ibnr.SourceLegalEntity = admn.SourceLegalEntity   	   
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
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   -- Description
			 ,ibnr.LegalEntity  -- LegalEntity Legal Entity is a key field when creating the extract files, it determins the files name  
			 --,case when st.LocationCode = '-9999' then '  ' 
					--when st.LocationCode is null then ' ' 
					--else st.LocationCode 
			  --end 	-- ANAL_T0 -- State Code
			    --,'  ' as ANAL_T0  -- T0 not required by business
			 ,ibnr.ANAL_T1          -- ANAL_T1   -- Business Type
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end -- ANAL_T2  -- Line of Business
			 ,ibnr.ANAL_T7          -- ANAL_T7   -- Branch
			 --,Case 
			--		When  AssumedDirectFlag = '-9999' then ' '
       		--		Else	 AssumedDirectFlag 
       		--	end -- ANAL_T8   
			 ,aslob.aslobcode 		-- ANAL_T9    
			 ,admn.SourceSystem    -- SourceSystem        

      

		--END COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.

		


		----
		 ------------------  Insert Monthly Ceded ALAE'   Treatment ID 62 US Business Only -------------------------------------------
		 --END COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.	
		 
		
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
			 ,admn.AccountCode 				as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			 ,SUM(Round(CEDED_ALAE_AMT * admn.Multiplier, 2)) as Amount
			 ,CASE WHEN CEDED_ALAE_AMT  > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit           
			 ,'USD' as CurrencyCode -- This will always be USD for IBNR
			 ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
			 ,SUM(Round(Cast(CEDED_ALAE_AMT as decimal(19,2)) * admn.Multiplier, 2)) as OtherAmount -- Same as above, no need to calculate currency exchange
			 ,Case when substring(ibnr.Period,5,3) = '012'
					then admn.JournalTypeYE
					else  admn.JournalType	
			 end  		as JournalType   
			 ,admn.JournalSource
			 ,'CEDE ALAE'    				as TransactionReference
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'	 as Description
			 ,ibnr.LegalEntity       		as LegalEntity    -- Legal Entity is a key field 
			 --,case when st.LocationCode = '-9999' then '  ' 
					--when st.LocationCode is null then ' ' 
					--else st.LocationCode 
			  --end  		as ANAL_T0  -- State Code
			   ,'  ' as ANAL_T0  -- T0 not required by business
			 ,ibnr.ANAL_T1 as ANAL_T1 -- Business Type
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end	 as ANAL_T2  -- Line of Business
			 ,cast(' ' as varchar(15)) 	as ANAL_T3        -- not needed US Business
			 ,cast(' ' as varchar(15)) 	as ANAL_T4        -- not needed US Business 
			 ,cast(' ' as varchar(15)) 	as ANAL_T5        -- not needed US Business 
			 ,cast(' ' as varchar(15)) 	as ANAL_T6        -- not needed US Business 
			 ,ibnr.ANAL_T7 				as ANAL_T7        -- Branch
			 --,Case 
			--		When  AssumedDirectFlag = '-9999' then ' '
       		--		Else	 AssumedDirectFlag 
       		--	end  	AS ANAL_T8       -- Assumed Direct   
       		  ,'  ' as ANAL_T8  -- T8 not required by business       			     
			 ,aslob.aslobcode  as ANAL_T9 -- ASLOB 
			 ,0  		as SubjectToPooling
			 ,0  		as SubjectToICP  
			 ,0  		as SubjectToICPAssumption 
			 ,null as DueDate -- We don't use Due Date for Premium, will use it for claims
			 ,GETDATE() as DateAdded
			 ,admn.SourceSystem 		as SourceSystem
			 ,cast(' ' as varchar(75)) 	as Policy_Number   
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
									ANAL_T7, GROSS_ALAE_AMT,  CEDED_ALAE_AMT, PolicyYear
								from   IBNR.dbo.ALAE_Monthly_SunGL_Staging 		-- Fact table
								  join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity       -- match on legal Entity from IBNR 
								   and legalmap.BranchCode = ANAL_T7     -- match on Branch  
								   and legalmap.active = 1		
					WHERE PolicySource = 'GENIUS' 
								--AND SUBSTRING(ANAL_T1,1,1) <> 'I'   -- Only include US busuiness (I == International)
								and USACompany =1 
								and PERIOD = @PERIOD
								and (CEDED_ALAE_AMT <> 0)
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
								legal.LegalEntityCode as SourceLegalEntity    
					  FROM  admin.AccountingTreatmentCustomizations cus
								inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal -- Map Legal Entity Codes between EDW & SunGL
									ON legal.STATLegalEntityCode = cus.LegalEntity
									and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
								where  at.SubjectArea  = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
										AND at.Treatment = 'Monthly Ceded ALAE')  admn --  AccountingTreatmentid = 62 
						ON ibnr.Legalentity = admn.LegalEntity		
						and ibnr.SourceLegalEntity = admn.SourceLegalEntity      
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
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' IBNR'   -- Description
			 ,ibnr.LegalEntity  -- LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name
			 --,case when st.LocationCode = '-9999' then '  ' 
					--when st.LocationCode is null then ' ' 
					--else st.LocationCode 
			  --end 	-- ANAL_T0 -- State Code
			    --,'  ' as ANAL_T0  -- T0 not required by business
			 ,ibnr.ANAL_T1         -- ANAL_T1   -- Business Type
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2 end -- ANAL_T2  -- Line of Business
			 ,ibnr.ANAL_T7 -- ANAL_T7   -- Branch
			 --,Case 
			--	When  AssumedDirectFlag = '-9999' then ' '
       		--	Else	 AssumedDirectFlag 
       		 -- end -- ANAL_T8   
			 ,aslob.aslobcode 		-- ANAL_T9     
			 ,admn.SourceSystem    -- SourceSystem

		--END COMMENTS: Commented on 25-Apr-2011 as advised by Business for April Month-End Run. This cannot be disabled at the Admin Table Level and need to be done by commenting out the Code here.	

		 

		--------------------  Insert Monthly ULAE IBNR -- Treatment ID 36  US Business -----------------------------------------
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
			 ,admn.AccountCode as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			 ,SUM(Round(ULAE_AMT * admn.Multiplier, 2)) as Amount
			 ,CASE WHEN ULAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit           
			 ,'USD' as CurrencyCode -- This will always be USD for IBNR
			 ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
			 ,SUM(Round(ULAE_AMT * admn.Multiplier, 2)) as OtherAmount -- Same as above, no need to calculate currency exchange
			 ,admn.JournalType as JournalType -- Updated Journal Type here on 30-DEC-2011 for YE
			 ,admn.JournalSource
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ULAE' as TransactionReference
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ULAE' as Description
			 ,ibnr.LegalEntity 	     		as LegalEntity    -- Legal Entity is a key   
			 ,'' as ANAL_T0 -- State Code
			 ,ibnr.ANAL_T1 				as ANAL_T1       -- Business Type
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2	end as ANAL_T2  -- Line of Business
			 ,cast(' ' as varchar(15)) 	as ANAL_T3  -- not used
			 ,cast(' ' as varchar(15)) 	as ANAL_T4  -- not used
			 ,cast(' ' as varchar(15)) 	as ANAL_T5  -- not used
			 ,cast(' ' as varchar(15)) 	as ANAL_T6  -- not used
			 ,ibnr.ANAL_T7 				as ANAL_T7   --Branch
			 ,Case 
				When  AssumedDirectFlag = '-9999' then ' '
       			Else	 AssumedDirectFlag 
       		  end  	AS ANAL_T8   
			 ,aslob.aslobcode as ANAL_T9   
			 ,0  		as SubjectToPooling
			 ,0  		as SubjectToICP  
			 ,0  		as SubjectToICPAssumption 
			 ,null as DueDate  -- We don't use Due Date for Premium, will use it for claims
			 ,GETDATE() as DateAdded	
			 ,admn.SourceSystem 	as SourceSystem
			 ,cast(' ' as varchar(75)) 	as Policy_Number    
		FROM (SELECT Period, 
									PolicySource, 
									legalmap.SUNGLLegalEntityCode as LegalEntity,		
									LegalEntity as SourceLegalEntity,
									FinProdGroup as Description, 
									ANAL_T1, 
									ANAL_T2, 
									AccidentYear, 
									AssumedDirectFlag, 
									StateCode, 
									TransactionASLOB, 
									BM.BranchCode as ANAL_T7, ULAE_AMT, PolicyYear
								from   IBNR.dbo.ULAE_Monthly_SunGL_Staging	-- Fact table
								  join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity -- match on legal Entity from IBNR 
								   and legalmap.BranchCode = ANAL_T7 -- match on Branch  
								   and legalmap.active = 1	
								  Join 
											(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
													on BM.EdwBranchCode = ANAL_T7								   				
						WHERE PolicySource = 'GENIUS' 
								and PERIOD = @PERIOD
								--AND SUBSTRING(ANAL_T1,1,1) <> 'I' -- Only include US busuiness (I == International)
								and USACompany =1 
								and (ULAE_AMT <> 0)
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
								legal.LegalEntityCode as SourceLegalEntity    
								FROM  admin.AccountingTreatmentCustomizations cus
								inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity
									and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
								where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
										AND at.Treatment = 'Monthly ULAE IBNR'
										AND cus.LegalEntity NOT IN ('LSS','LSL','AHO', 'ASG') )  admn --  AccountingTreatmentid = 36
						ON ibnr.Legalentity = admn.LegalEntity		 
						and ibnr.SourceLegalEntity = admn.SourceLegalEntity     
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
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ULAE'   -- TransactionReference
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ULAE'    -- Description
			 ,ibnr.LegalEntity  -- LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name   
			 ,ibnr.ANAL_T1         -- ANAL_T1       -- Business Type
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2 end -- ANAL_T2  -- Line of Business
			 ,ibnr.ANAL_T7 	     -- ANAL_T7	       --Branch
			 ,Case 
				When  AssumedDirectFlag = '-9999' then ' '
       			Else	 AssumedDirectFlag 
       		  end -- ANAL_T8   
			 ,aslob.aslobcode 		-- ANAL_T9   
			 ,admn.SourceSystem    -- SourceSystem
								 
      
			      	      
		 --------------------  Insert Monthly ULAE IBNR -- Treatment ID 36  Intl Business No Lloyds and No AAO Data -----------------------------------------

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
			 ,admn.AccountCode as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			 ,Round(ULAE_AMT * admn.Multiplier, 2) 	as Amount
			 ,CASE WHEN ULAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit           
			 ,'USD' as CurrencyCode -- This will always be USD for IBNR
			 ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
			 ,Round(ULAE_AMT * admn.Multiplier, 2) 	as OtherAmount -- Same as above, no need to calculate currency exchange
			 ,admn.JournalType as JournalType -- Updated Journal Type here on 30-DEC-2011 for YE
			 ,admn.JournalSource
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ULAE' as TransactionReference
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ULAE'	as Description
			 ,ibnr.LegalEntity       		as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name  
			 ,cast(' ' as varchar(15)) as ANAL_T0 -- State Code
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
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2 end	 as ANAL_T2  -- Line of Business
			 ,cast(' ' as varchar(15)) as ANAL_T3  -- not used
			 ,cast(' ' as varchar(15)) as ANAL_T4  -- not used
			 ,cast(' ' as varchar(15)) as ANAL_T5  -- not used
			 ,cast(' ' as varchar(15)) as ANAL_T6  -- not used
			 ,cast(' ' as varchar(15)) as ANAL_T7	  --Branch
			 ,CASE WHEN ibnr.LegalEntity NOT IN ('ALB' , 'ASP') THEN ''
			       WHEN ibnr.LegalEntity = 'ALB' AND OnShoreFlag IN ('SIF','SGTF') THEN 'MYTF'
				   WHEN ibnr.LegalEntity = 'ASP' AND OnShoreFlag = 'SIF' THEN 'SGTF'
				   WHEN ibnr.LegalEntity IN ('ALB' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF'
				   WHEN OnShoreFlag = 'Uncoded' THEN ''
				   ELSE COALESCE(OnShoreFlag,'')
			  END AS ANAL_T8
			 --,cast(' ' as varchar(15)) AS ANAL_T8 -- not used  
			 ,cast(' ' as varchar(15)) as ANAL_T9  -- not used 
			 ,0  	as SubjectToPooling  -- not used
			 ,0  	as SubjectToICP  -- not used 
			 ,0  	as SubjectToICPAssumption  --not used
			 ,null  as DueDate  --not used            
			 ,GETDATE() 				as DateAdded	--not used
			 ,admn.SourceSystem    as SourceSystem
			 ,cast(' ' as varchar(75)) as Policy_Number   
		FROM (SELECT Period, 
									PolicySource,
									legalmap.SUNGLLegalEntityCode as LegalEntity,		 
									LegalEntity	 as SourceLegalEntity,
									FinProdGroup as Description, 
									ANAL_T1, 
									ANAL_T2, 
									AccidentYear, 
									AssumedDirectFlag, 
									StateCode, 
									TransactionASLOB, 
									BM.BranchCode as ANAL_T7, ULAE_AMT, PolicyYear , OnShoreFlag
								from   IBNR.dbo.ULAE_Monthly_SunGL_Staging	-- Fact table
								  join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity       -- match on legal Entity from IBNR 
								   and legalmap.BranchCode = ANAL_T7     -- match on Branch  
								   and legalmap.active = 1	
								 Join 
											(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
													on BM.EdwBranchCode = ANAL_T7					
						WHERE PolicySource = 'GENIUS' 
								and PERIOD = @PERIOD
								--AND SUBSTRING(ANAL_T1,1,1) = 'I'   -- Only include Intl busuiness (I == International)
								and USACompany <> 1 
								and (ULAE_AMT <> 0)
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
								legal.LegalEntityCode as SourceLegalEntity    
								FROM  admin.AccountingTreatmentCustomizations cus
								inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal   -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity
									and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
								where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
										AND at.Treatment = 'Monthly ULAE IBNR'
										AND cus.LegalEntity NOT IN ('LSS','LSL','AHO', 'ASG') )  admn --  AccountingTreatmentid = 36
						ON ibnr.Legalentity = admn.LegalEntity		 
						and ibnr.SourceLegalEntity = admn.SourceLegalEntity     


	 --------------------  Insert Monthly ULAE IBNR -- Treatment ID 36  Intl Business Lloyds Data -----------------------------------------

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
			 ,admn.AccountCode as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			 ,Round(ULAE_AMT * admn.Multiplier, 2) 	as Amount
			 ,CASE WHEN ULAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit           
			 ,'USD' as CurrencyCode -- This will always be USD for IBNR
			 ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
			 ,Round(ULAE_AMT * admn.Multiplier, 2) 	as OtherAmount -- Same as above, no need to calculate currency exchange
			 ,admn.JournalType as JournalType -- Updated Journal Type here on 30-DEC-2011 for YE
			 ,admn.JournalSource
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ULAE' as TransactionReference
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ULAE'	as Description
			 ,ibnr.LegalEntity       		as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name  
			 ,cast(PolicyYear as varchar(15)) as ANAL_T0 -- State Code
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
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2 end	 as ANAL_T2  -- Line of Business
			 ,cast(' ' as varchar(15)) as ANAL_T3  -- not used
			 ,cast(' ' as varchar(15)) as ANAL_T4  -- not used
			 ,cast(' ' as varchar(15)) as ANAL_T5  -- not used
			 ,cast(' ' as varchar(15)) as ANAL_T6  -- not used
			 ,CASE WHEN ibnr.LegalEntity = 'LSL' THEN ibnr.ANAL_T7
			       ELSE cast('' as varchar(15)) 
			       END AS ANAL_T7	  --Branch			 
			 ,CASE WHEN ibnr.LegalEntity NOT IN ('LSS' , 'ASP') THEN ''
			       WHEN ibnr.LegalEntity IN ('LSS' , 'ASP') AND OnShoreFlag = 'SIF' THEN 'SGTF'
				   WHEN ibnr.LegalEntity IN ('LSS' , 'ASP') AND OnShoreFlag = 'OIF' THEN 'OFGTF' 
				   WHEN OnShoreFlag = 'Uncoded' THEN ''
				   ELSE COALESCE(OnShoreFlag,'')
			  END AS ANAL_T8
			 --,cast(OnShoreFlag as varchar(15)) AS ANAL_T8 -- not used  
			 ,cast(PropCasFlag as varchar(15)) as ANAL_T9  -- not used 
			 ,0  	as SubjectToPooling  -- not used
			 ,0  	as SubjectToICP  -- not used 
			 ,0  	as SubjectToICPAssumption  --not used
			 ,null  as DueDate  --not used            
			 ,GETDATE() 				as DateAdded	--not used
			 ,admn.SourceSystem    as SourceSystem
			 ,cast(' ' as varchar(75)) as Policy_Number   
		FROM (SELECT Period, 
									PolicySource,
									legalmap.SUNGLLegalEntityCode as LegalEntity,		 
									LegalEntity	 as SourceLegalEntity,
									FinProdGroup as Description, 
									ANAL_T1, 
									ANAL_T2, 
									AccidentYear, 
									AssumedDirectFlag, 
									StateCode, 
									TransactionASLOB, 
									BM.BranchCode as ANAL_T7, ULAE_AMT, PolicyYear,
									OnShoreFlag,
									PropCasFlag
								from   IBNR.dbo.ULAE_Monthly_SunGL_Staging	-- Fact table
								  join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity       -- match on legal Entity from IBNR 
								   and legalmap.BranchCode = ANAL_T7     -- match on Branch  
								   and legalmap.active = 1	
								 Join 
											(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
													on BM.EdwBranchCode = ANAL_T7					
						WHERE PolicySource = 'GENIUS' 
								and PERIOD = @PERIOD
								--AND SUBSTRING(ANAL_T1,1,1) = 'I'   -- Only include Intl busuiness (I == International)
								and USACompany <> 1 
								and (ULAE_AMT <> 0)
								and LloydsFlag = 1
								  ) ibnr  -- This removes any $0 entries, we only process movements) AS  ibnr 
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
								legal.LegalEntityCode as SourceLegalEntity    
								FROM  admin.AccountingTreatmentCustomizations cus
								inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal   -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity
									and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
								where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
										AND at.Treatment = 'Monthly ULAE IBNR'
										AND cus.LegalEntity IN ('LSS','LSL'))  admn --  AccountingTreatmentid = 36
						ON ibnr.Legalentity = admn.LegalEntity		 
						and ibnr.SourceLegalEntity = admn.SourceLegalEntity     
						
			 --------------------  Insert Monthly ULAE IBNR -- Treatment ID 36  Intl Business AAO Data -----------------------------------------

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
			 ,admn.AccountCode as AccountCode
			 ,Convert(Varchar(10), getdate(),112)  -- YYYYMMDD of current date
			-- ,Round(ULAE_AMT * admn.Multiplier, 2) 	as Amount
			,Round( Case when ibnr.LegalEntity = 'AHO' Then ibnr.ULAE_AMT * admn.Multiplier/@ex_hkd
			                 when ibnr.LegalEntity = 'ASG' Then ibnr.ULAE_AMT * admn.Multiplier/@ex_sgd
                        Else  ibnr.ULAE_AMT * admn.Multiplier 	End ,2) as Amount
			 ,CASE WHEN ULAE_AMT > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit           
			 ,'USD' as CurrencyCode -- This will always be USD for IBNR
			 ,null as ConverstionRate -- This will always be 1 for IBNR
			 ,Round(ULAE_AMT * admn.Multiplier, 2) 	as OtherAmount -- Same as above, no need to calculate currency exchange
			 ,admn.JournalType as JournalType -- Updated Journal Type here on 30-DEC-2011 for YE
			 ,admn.JournalSource
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ULAE' as TransactionReference
			 ,RIGHT(Period,2) + '.' + RIGHT(LEFT(Period,4),2) + ' ULAE'	as Description
			 ,ibnr.LegalEntity       		as LegalEntity    -- Legal Entity is a key field when creating the extract files, it determins the files name  
			 ,cast(' ' as varchar(15)) as ANAL_T0 -- State Code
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
			 ,Case when ibnr.ANAL_T2 = 'P1' then 'GEN' else ibnr.ANAL_T2 end	 as ANAL_T2  -- Line of Business
			 ,cast(' ' as varchar(15)) as ANAL_T3  -- not used
			 ,cast(' ' as varchar(15)) as ANAL_T4  -- not used
			 ,cast(' ' as varchar(15)) as ANAL_T5  -- not used
			 ,cast(' ' as varchar(15)) as ANAL_T6  -- not used
			 /*
			 ,CASE WHEN ibnr.LegalEntity = 'LSL' THEN ibnr.ANAL_T7
			       ELSE cast('' as varchar(15)) 
			       END AS ANAL_T7	  --Branch	
			*/
			,ibnr.ANAL_T7   as ANAL_T7		 
			 ,CASE WHEN ibnr.LegalEntity NOT IN ('AHO' , 'ASG') THEN ''
			       WHEN ibnr.LegalEntity IN ('AHO' , 'ASG') AND OnShoreFlag = 'SIF' THEN 'SGTF'
				   WHEN ibnr.LegalEntity IN ('AHO' , 'ASG') AND OnShoreFlag = 'OIF' THEN 'OFGTF' 
				   WHEN OnShoreFlag = 'Uncoded' THEN ''
				   ELSE COALESCE(OnShoreFlag,'')
			  END AS ANAL_T8
			 --,cast(OnShoreFlag as varchar(15)) AS ANAL_T8 -- not used  
			 ,cast(PropCasFlag as varchar(15)) as ANAL_T9  -- not used 
			 ,0  	as SubjectToPooling  -- not used
			 ,0  	as SubjectToICP  -- not used 
			 ,0  	as SubjectToICPAssumption  --not used
			 ,null  as DueDate  --not used            
			 ,GETDATE() 				as DateAdded	--not used
			 ,admn.SourceSystem    as SourceSystem
			 ,cast(' ' as varchar(75)) as Policy_Number   
		FROM (SELECT Period, 
									PolicySource,
									legalmap.SUNGLLegalEntityCode as LegalEntity,		 
									LegalEntity	 as SourceLegalEntity,
									FinProdGroup as Description, 
									ANAL_T1, 
									ANAL_T2, 
									AccidentYear, 
									AssumedDirectFlag, 
									StateCode, 
									TransactionASLOB, 
									BM.BranchCode as ANAL_T7, ULAE_AMT, PolicyYear,
									OnShoreFlag,
									PropCasFlag
								from   IBNR.dbo.ULAE_Monthly_SunGL_Staging	-- Fact table
								  join  [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legalmap
								   on   legalmap.LegalEntityCode = LegalEntity       -- match on legal Entity from IBNR 
								   and legalmap.BranchCode = ANAL_T7     -- match on Branch  
								   and legalmap.active = 1	
								 Join 
											(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
													on BM.EdwBranchCode = ANAL_T7					
						WHERE PolicySource = 'GENIUS' 
								and PERIOD = @PERIOD
								--AND SUBSTRING(ANAL_T1,1,1) = 'I'   -- Only include Intl busuiness (I == International)
								and USACompany <> 1 
								and (ULAE_AMT <> 0)
								and LloydsFlag = 0
								  ) ibnr  -- This removes any $0 entries, we only process movements) AS  ibnr 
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
								legal.LegalEntityCode as SourceLegalEntity    
								FROM  admin.AccountingTreatmentCustomizations cus
								inner join [DM_DataStandard].[Genius].[LegalEntityMapSunGL] legal   -- Map Legal Entity Codes between EDW & SunGL
									ON legal.SUNGLLegalEntityCode = cus.LegalEntity
									and legal.Active = 1 
								Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
									on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
									and    cnt.LegalEntity = cus.LegalEntity 	
								inner join  admin.AccountingTreatment at -- Accounting Treatment
									on   cnt.AccountingTreatmentID = at.AccountingTreatmentID	
									and at.Active = 1 
								where  at.SubjectArea     = 'IBNR'
								AND cus.SourceSystem = 'GENIUS'	
										AND at.Treatment = 'Monthly ULAE IBNR'
										AND cus.LegalEntity IN ('AHO','ASG'))  admn --  AccountingTreatmentid = 36
						ON ibnr.Legalentity = admn.LegalEntity		 
						and ibnr.SourceLegalEntity = admn.SourceLegalEntity 
					
 	
							      
--------------------------------------------------------------------------------------------	  	  
	        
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
    





