-- Database: Accounting
-- Schema: dbo
-- Procedure: usp_Get_ICP_IBNR_ULAE_ByPeriod




CREATE PROCEDURE [dbo].[usp_Get_ICP_IBNR_ULAE_ByPeriod] @Period VARCHAR(7) 
AS 
/**********************************************************************************
**     Name:    usp_Get_ICP_IBNR_ULAE_ByPeriod
**     Desc:    Loads ICP IBNR ULAE for DSI and DNA from Section 2.3.7 of the spec
**			    Also Loads ICP IBNR ULAE for AWU and NUI
**     Tables:  
**			Treatment 18
** 		dbo.SubLedger
** 			Source Fact table of all direct and ceded premium subject to ICP
**
**		admin.AccountingTreatment
**			Contains definition of all accounting treatments
**
**		admin.AccountingTreatmentControl
**			Contains Account Codes for all accounting treatments
**
**		admin.AccountingTreatmentCustomizations
**			Contains Journal Customizations for SunGL entires for all treatments
**
**		IBNR ULAE					Treatment ID 18 for DRAGON
**
**		Date:       Author:         Description:
**		----------  ------------    -------------------------------------
**		02/11/2011  Jeff Devine     Initial Version
**		03/10/2011	Jeff Devine		Added in ANAL_T1 per Finance
**		03/30/2011	Jeff Devine		Added in Case Reserves
**		03/31/2011	Jeff Devine		Fixed multi-row return from Case Reserve Sub Query
**		04/01/2011	Jeff Devine		Fixed D/C issue
**		05/17/2011	Jeff Devine		Fixed Date Range issue for OSLR
**		07/08/2011	Jeff Devine		Swithced to ALTER, removed GRANT, limited to Dragon
**		07/14/2011	Vikram Bade		Added a where condition to remove records where the amount = 0
**		08/23/2011	Vikram Bade		Exclude AWU and NUI from Step 1 Query below as it only applies to DNA
**									Implement a new piece of code to generate the ICP ULAE numbers for AWU and NUI.
**		09/03/2011	Vikram Bade		The Debit/Credit sign for AWU and NUI was not working properly. Fixed it.
**		09/27/2011	Vikram Bade		Exclude ICP for AWU and NUI
**      12/30/2011  Vikram Bade     Updated the Logic for Journal Type to pick up the YE Journal Type from Admin table for Treatment ID 18
**      02/10/2012  Vikram Bade     Completely trashed the OLD logic and re-wrote the treatment based on Treatment 36 after Gray updated the IBNR DATA.
**      02/13/2012  Vikram Bade     Changed Journal Type to always have DWRA. Removed the logic to look for YE.
**									Also Transaction Reference changed to ALWAYS be DRAGON
**		02/14/2012	Vikram Bade		Formatted Procedure as per Template
**		02/17/2012	Vikram Bade		Applied the change to FORCE all CATA Companies to DNA in the 1st Query.
**									Also put in a Logic if DSI and ICP % is .63 or .45, put it to DNA.
**		03/20/2012	Scott			Added AUR in the Exclusion List of 1st Query and added AUR in the 2nd Query
**		10/03/2012	Scott			Added the Branch Mapping to IBNR Query to take care of DNA/LONDON issue.
**									Also added entries for AWL into CUST and CONT tables and made the Query for AT below a UNION
**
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
    
BEGIN TRY
	
	BEGIN TRANSACTION	
		
		/*
		--* Step 1 - Calculate ICP IBNR ULAE for DNA and all the Legal Entities it assumes except AWU and NUI and AUR
		*/
			SELECT 
					 admn.AccountingTreatmentID
					 ,Convert(Varchar(7),Period) Period
					 ,admn.AccountCode as AccountCode
					 ,admn.SourceSystem as TransactionReference
					 ,CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate
					 ,Round(ULAE_AMT_ICP_VERSION * admn.Multiplier, 2) as Amount
					 ,CASE WHEN ULAE_AMT_ICP_VERSION > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
					 ,'USD' as CurrencyCode -- This will always be USD for IBNR
					 ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
					 ,Round(ULAE_AMT_ICP_VERSION * admn.Multiplier, 2)  as OtherAmount -- Same as above, no need to calculate currency exchange
					 ,admn.JournalType as JournalType                                                                             
					 ,admn.JournalSource
					 ,ibnr.Description as Description
					 --,ibnr.LegalEntity as LegalEntity -- Legal Entity is a key field when creating the extract files, it determins the files name
					 ,CASE 
						WHEN ibnr.LegalEntity in ('DCS','DPR','DCI') THEN 'DNA' -- ALL CATA goes to DNA.
						WHEN ibnr.LegalEntity in ('DSI') AND TransactionICP in (.63) THEN 'DNA' -- For DSI, if the ICP% is 63, assign it to DNA.
						--WHEN ibnr.LegalEntity in ('DSI') AND TransactionICP in (.45) THEN 'DNA' -- ALL CATA goes to DNA.
						ELSE ibnr.LegalEntity -- Else use LegalEntity					 
					  END as LegalEntity
					 ,'' AS ANAL_T0 -- State Code
					 ,Convert(Varchar(15),ibnr.ANAL_T1) as ANAL_T1       -- Business Type
					 ,Convert(Varchar(15),ibnr.ANAL_T2) as ANAL_T2
					 ,cast(' ' as varchar(15)) as ANAL_T3 -- Analysis Code T3 is not use for Premium Booking
					 ,cast(' ' as varchar(15)) as ANAL_T4 -- Analysis Code T4 is not use for Premium Booking
					 ,cast(' ' as varchar(15)) as ANAL_T5 -- Analysis Code T5 is not use for Premium Booking
					 ,cast(' ' as varchar(15)) as ANAL_T6 -- Analysis Code T6 is not use for Premium Booking
					 ,Convert(Varchar(15),ibnr.ANAL_T7) as ANAL_T7	       --Branch
					 ,'' AS ANAL_T8                                                            
					 ,'' AS ANAL_T9  
					 ,0 AS SubjectToPooling -- Because this is ICP, we hard code to 0, can't ever be subject to
					 ,0 AS SubjectToICP -- Because this is ICP, we hard code to 0, can't ever be subject to
					 ,0 AS SubjectToICPAssumptoion -- Because this is ICP, we hard code to 0, can't ever be subject to 
					 ,null as DueDate                                                                                -- We don't use Due Date for Premium, will use it for claims
					 ,admn.SourceSystem as SourceSystem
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
											BM.BranchCode as ANAL_T7, ULAE_AMT_ICP_VERSION, PolicyYear,
											TransactionICP
										from   IBNR.dbo.ULAE_Monthly_SunGL_Staging STG -- Fact table
										Join DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
													ON legal.EDWLegalEntityCode = LegalEntity
										Join 
											(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
													on BM.EdwBranchCode = ANAL_T7													  		
								WHERE PolicySource = 'DRAGON' 
										and PERIOD = @Period
										and (ULAE_AMT_ICP_VERSION <> 0)
										AND STG.RiskLocationCountry <> 'CANADA') ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
							LEFT OUTER JOIN (SELECT AT.AccountingTreatmentID, 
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
												cus.TransactionReference
											FROM  admin.AccountingTreatmentCustomizations cus
											Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
													on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
											inner join  admin.AccountingTreatment at  -- Accounting Treatment
													on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
											where  at.SubjectArea     = 'ICP'
												AND cus.SourceSystem = 'DRAGON'	
												AND at.Treatment = 'IBNR ULAE'
												And cnt.LegalEntity !='AWL' and cus.LegalEntity !='AWL'
										UNION
										SELECT AT.AccountingTreatmentID, 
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
												cus.TransactionReference
											FROM  admin.AccountingTreatmentCustomizations cus
											Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
													on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
													And cus.LegalEntity = cnt.LegalEntity
											inner join  admin.AccountingTreatment at  -- Accounting Treatment
													on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
											where  at.SubjectArea     = 'ICP'
												AND cus.SourceSystem = 'DRAGON'	
												AND at.Treatment = 'IBNR ULAE'
												And cnt.LegalEntity ='AWL' and cus.LegalEntity ='AWL')  admn --  AccountingTreatmentid = 18
								ON ibnr.Legalentity = admn.LegalEntity --and ibnr.SourceLegalEntity = admn.SourceLegalEntity     
							LEFT OUTER JOIN
									DM_DataStandard.SunGL.StateMap st -- Uses the Data Standard's State Mapping Tables
										ON ibnr.statecode = st.StateCode  -- Based on EDW's all cap State Name
							LEFT OUTER JOIN
								 DM_DataStandard.SunGL.ASLOBMap aslob -- Uses the Data Standard's State Mapping Tables
										 ON ibnr.TransactionASLOB = aslob.edwASLOBCode 
							Where ibnr.LegalEntity NOT IN  ('AWU','NUI','AUR') 
									
		/*
		* Step 2 - Calculate ICP IBNR ULAE for AWU and NUI and AUR
		*/
		UNION
		SELECT 
					 admn.AccountingTreatmentID
					 ,Convert(Varchar(7),Period) Period
					 ,admn.AccountCode as AccountCode
					 ,admn.SourceSystem as TransactionReference
					 ,CONVERT(CHAR(8), GETDATE(), 112) AS TransactionDate
					 ,Round(ULAE_AMT_ICP_VERSION * admn.Multiplier, 2) as Amount
					 ,CASE WHEN ULAE_AMT_ICP_VERSION > 0 THEN CreditDebit ELSE ContraCreditDebit END as CreditDebit                      
					 ,'USD' as CurrencyCode -- This will always be USD for IBNR
					 ,CONVERT(decimal(10,8),1.00) as ConverstionRate -- This will always be 1 for IBNR
					 ,Round(ULAE_AMT_ICP_VERSION * admn.Multiplier, 2)  as OtherAmount -- Same as above, no need to calculate currency exchange
					 ,admn.JournalType as JournalType                                                                             
					 ,admn.JournalSource
					 ,ibnr.Description as Description
					 ,ibnr.LegalEntity as LegalEntity -- Legal Entity is a key field when creating the extract files, it determins the files name
					 ,'' AS ANAL_T0 -- State Code
					 ,Convert(Varchar(15),ibnr.ANAL_T1) as ANAL_T1       -- Business Type
					 ,Convert(Varchar(15),ibnr.ANAL_T2) as ANAL_T2
					 ,cast(' ' as varchar(15)) as ANAL_T3 -- Analysis Code T3 is not use for Premium Booking
					 ,cast(' ' as varchar(15)) as ANAL_T4 -- Analysis Code T4 is not use for Premium Booking
					 ,cast(' ' as varchar(15)) as ANAL_T5 -- Analysis Code T5 is not use for Premium Booking
					 ,cast(' ' as varchar(15)) as ANAL_T6 -- Analysis Code T6 is not use for Premium Booking
					 ,Convert(Varchar(15),ibnr.ANAL_T7) as ANAL_T7	       --Branch
					 ,'' AS ANAL_T8                                                            
					 ,'' AS ANAL_T9  
					 ,0 AS SubjectToPooling -- Because this is ICP, we hard code to 0, can't ever be subject to
					 ,0 AS SubjectToICP -- Because this is ICP, we hard code to 0, can't ever be subject to
					 ,0 AS SubjectToICPAssumptoion -- Because this is ICP, we hard code to 0, can't ever be subject to 
					 ,null as DueDate -- We don't use Due Date for Premium, will use it for claims
					 ,admn.SourceSystem as SourceSystem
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
											BM.BranchCode as ANAL_T7, ULAE_AMT_ICP_VERSION, PolicyYear
										from   IBNR.dbo.ULAE_Monthly_SunGL_Staging STG -- Fact table
										Join DM_DataStandard.SunGL.LegalEntityMap legal -- Map Legal Entity Codes between EDW & SunGL
													ON legal.EDWLegalEntityCode = LegalEntity
										Join 
											(Select Distinct BranchCode,EDWBranchCode From DM_DataStandard.SunGL.BranchMap) BM
													on BM.EdwBranchCode = ANAL_T7													 		
								WHERE PolicySource = 'DRAGON' 
										and PERIOD = @Period
										and (ULAE_AMT_ICP_VERSION <> 0)) ibnr -- This removes any $0 entries, we only process movements) AS  ibnr 
							LEFT OUTER JOIN (SELECT AT.AccountingTreatmentID, 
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
												cus.TransactionReference
											FROM  admin.AccountingTreatmentCustomizations cus
											Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
													on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
											inner join  admin.AccountingTreatment at  -- Accounting Treatment
													on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
											where  at.SubjectArea     = 'ICP'
												AND cus.SourceSystem = 'DRAGON'	
												AND at.Treatment = 'IBNR ULAE'
												And cnt.LegalEntity !='AWL' and cus.LegalEntity !='AWL'
										UNION
										SELECT AT.AccountingTreatmentID, 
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
												cus.TransactionReference
											FROM  admin.AccountingTreatmentCustomizations cus
											Inner Join  admin.AccountingTreatmentControl cnt -- Load our accounting treatment
													on 	cus.AccountingTreatmentID = cnt.AccountingTreatmentID
													And cus.LegalEntity = cnt.LegalEntity
											inner join  admin.AccountingTreatment at  -- Accounting Treatment
													on   cnt.AccountingTreatmentID = at.AccountingTreatmentID
											where  at.SubjectArea     = 'ICP'
												AND cus.SourceSystem = 'DRAGON'	
												AND at.Treatment = 'IBNR ULAE'
												And cnt.LegalEntity ='AWL' and cus.LegalEntity ='AWL')  admn --  AccountingTreatmentid = 18
								ON ibnr.Legalentity = admn.LegalEntity --and ibnr.SourceLegalEntity = admn.SourceLegalEntity     
							LEFT OUTER JOIN
									DM_DataStandard.SunGL.StateMap st -- Uses the Data Standard's State Mapping Tables
										ON ibnr.statecode = st.StateCode  -- Based on EDW's all cap State Name
							LEFT OUTER JOIN
								 DM_DataStandard.SunGL.ASLOBMap aslob -- Uses the Data Standard's State Mapping Tables
										 ON ibnr.TransactionASLOB = aslob.edwASLOBCode 
							Where ibnr.LegalEntity IN  ('AWU','NUI','AUR')
	
		/*Gather info for etl_controller*/
			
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
    

