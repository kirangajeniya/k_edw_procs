-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_LPL_STANDARD

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_LPL_STANDARD
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_LPL_STANDARD
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_LPL_STANDARD Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/21/2015	 Edwin I		 Initial version.  
**                               Created individual stored procedure for Policy Lookup tables in EDW_PREPROD.
**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all.
      
***************************************************************************************************************************************/
     	
         SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
     	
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
         SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
             + OBJECT_NAME(@@PROCID)
         SET @vn_rows_processed = 0
         SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
     
         BEGIN TRY 
     
        	BEGIN TRANSACTION
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_LPL_STANDARD];	
		 
 		
		INSERT INTO  [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_LPL_STANDARD]
		     (
			[PLCY_NBR]
		           ,[SUBID]
		           ,[NUMBER_ACTIONS]
		           ,[ADMINISTRATIVE_LAW]
		           ,[ADMIRALTY_MARITIME]
		           ,[ANTITRUST_TRADE_REGULATION]
		           ,[ANY_ACTIONS_NO_TO_ALL]
		           ,[ANY_ACTIONS_YES_TO_ALL]
		           ,[ANY_ACTIONS_RES_ADMONISHMENT]
		           ,[ANY_ACTIONS_RES_DISBARMENT]
		           ,[ANY_ACTIONS_RES_LIMITATION]
		           ,[ANY_ACTIONS_RES_PROBATION]
		           ,[ANY_ACTIONS_RES_REPRIMAND]
		           ,[ANY_ACTIONS_RES_SUPERVISION]
		           ,[ANY_ACTIONS_RES_SUSPENSION]
		           ,[ANY_ACTIONS_STILL_PENDING]
		           ,[ANY_LAWYER_IN_HOUSE]
		           ,[ANY_LAWYER_SUBJECT_DISCIPLIN]
		           ,[BANKING_SAVINGS_LOAN]
		           ,[BANKRUPTCY]
		           ,[CIVIL_RIGHTS_DISCRIMINATION]
		           ,[COLLECTIONS_REPOSSESSIONS]
		           ,[COMMERCIAL_LAW_BUSINESS_TRAN]
		           ,[COMUNICATIONS_FCC]
		           ,[CORPORATE]
		           ,[CORPORATE_FORMATION]
		           ,[CORPORATE_GENERAL]
		           ,[CORPORATE_MERGERS_ACQUISITIONS]
		           ,[CRIMINAL]
		           ,[DEFENSE_LITIGATION]
		           ,[DEFENSE_LITIGATION_CLASS_ACT]
		           ,[DEFENSE_LITIGATION_INSURANCE]
		           ,[DEFENSE_LITIGATION_LEGAL_MAL]
		           ,[DEFENSE_LITIGATION_MEDICAL_MAL]
		           ,[DEFENSE_LITIGATION_OTHER]
		           ,[DEFENSE_LITIGATION_WORKERS_COM]
		           ,[ELIGIBILITY_ELABORATION_COM1]
		           ,[ELIGIBILITY_ELABORATION_COM2]
		           ,[ELIGIBILITY_ELABORATION_COM3]
		           ,[ELIGIBILITY_ELABORATION_COM4]
		           ,[ELIGIBILITY_ELABORATION_COM5]
		           ,[ELIGIBILITY_ELABORATION_COM6]
		           ,[ELIGIBILITY_ELABORATION_COM7]
		           ,[ELIGIBILITY_ELABORATION_COM8]
		           ,[ELIGIBILITY_ELABORATION_COM9]
		           ,[ELIGIBILITY_ELABORATION_REF]
		           ,[EMPLOYMENT]
		           ,[ENTERTAINMENT]
		           ,[ENVIRONMENTAL]
		           ,[ERISA_PENSION_SOCIAL_SECURITY]
		           ,[ESTATE_PLANNING]
		           ,[FAMILY_LAW]
		           ,[FIRM_HAS_1_LAWYER_7_YEARS_EXP]
		           ,[FIRM_LAWYER_SUPPORT_RED_TAXES]
		           ,[FULLTIME_LAWYERS_CURRENT_YEAR]
		           ,[FULLTIME_LAWYERS_PRIOR_YEAR]
		           ,[FULLTIME_LAWYERS_2_PRIOR_YEAR]
		           ,[GOVERNMENT]
		           ,[GOVERNMENT_FEDERAL_STATE]
		           ,[GOVERNMENT_MUNICIPAL]
		           ,[HOURS_PER_WEEK_PRACTICE_LAW]
		           ,[IMMIGRATION]
		           ,[INSURANCE_COVERAGE_OPINIONS]
		           ,[INTELLECTUAL_PROPERTY]
		           ,[INTELLECTUAL_PROP_DOMESTIC_PAT]
		           ,[INTELLECTUAL_PROP_FOREIGN_PAT]
		           ,[INTELLECTUAL_PROP_LITIGATION]
		           ,[INTELLECTUAL_PROP_PATENT_INFR]
		           ,[INTELLECTUAL_PROP_PATENTABILIT]
		           ,[INTELLECTUAL_PROP_DOMESTIC_TR]
		           ,[INTELLECTUAL_PROP_FOREIGN_TR]
		           ,[INTERNATIONAL_LAW]
		           ,[INVOLVEMENT_ACCTNG_REAL_ESTATE]
		           ,[LABOR_LAW]
		           ,[LABOR_LAW_MANGEMENT]
		           ,[LABOR_LAW_UNION]
		           ,[LITIGATION]
		           ,[LITIGATION_COMMERCIAL]
		           ,[LITIGATION_CONSTRUCTION]
		           ,[LITIGATION_OTHER]
		           ,[MEDIATION_ARBITRATION]
		           ,[OTHER_THAN_PRINCIPAL_OFFICE]
		           ,[PART_TIME_LAWYERS_CURRENT_YEAR]
		           ,[PART_TIME_LAWYERS_PRIOR_YEAR]
		           ,[PART_TIME_LAWYERS_2_PRIOR_YEAR]
		           ,[PLAINTIFF_LITIGATION]
		           ,[PLAINTIFF_LITIG_CLASS_ACTION]
		           ,[PLAINTIFF_LITIG_FEES_GT_50000]
		           ,[PLAINTIFF_LITIG_FEES_LT_50000]
		           ,[PLAINTIFF_LITIG_LEGAL_MALPR]
		           ,[PLAINTIFF_LITIG_MEDICAL_MALPR]
		           ,[PLAINTIFF_LITIG_OTHER]
		           ,[PLAINTIFF_LITIG_WORKERS_COMP]
		           ,[PREARRANGED_BACKUP_AGREEMENT]
		           ,[PUBLIC_UTILITIES]
		           ,[REAL_ESTATE]
		           ,[REAL_ESTATE_COMMERCIAL]
		           ,[REAL_ESTATE_RESIDENTIAL]
		           ,[SECURITIES]
		           ,[SECURITIES_BONDS]
		           ,[SECURITIES_FEDERAL]
		           ,[SECURITIES_PRIVATE_PLACEMENTS]
		           ,[SECURITIES_STATE]
		           ,[SINGLE_ATTORNEY_GT_3_COMPLAINT]
		           ,[TAXATION]
		           ,[TAXATION_GENERAL_CORPORATE]
		           ,[TAXATION_OPTIONS]
		           ,[TAXATION_PREPARATION]
		           ,[TIMESTAMP]
		           ,[TOTAL_NON_LAWYER_STAFF]
		           ,[YEAR_OF_ESTABLISHMENT]
		           ,[DRAGON_OBJECT_ID]
		           ,[USER_SESSION_ID]
		           ,[TRANSACTION_ID]
			)
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
			, st.[LPLSTANDARD_SUBID] as SUBID
			, st.[NUMBER_ACTIONS]
			, st.[ADMINISTRATIVE_LAW]
			, st.[ADMIRALTY_MARITIME]
			, st.[ANTITRUST_TRADE_REGULATION]
			, st.[ANY_ACTIONS_NO_TO_ALL]
			, st.[ANY_ACTIONS_YES_TO_ALL]
			, st.[ANY_ACTIONS_RES_ADMONISHMENT]
			, st.[ANY_ACTIONS_RES_DISBARMENT]
			, st.[ANY_ACTIONS_RES_LIMITATION]
			, st.[ANY_ACTIONS_RES_PROBATION]
			, st.[ANY_ACTIONS_RES_REPRIMAND]
			, st.[ANY_ACTIONS_RES_SUPERVISION]
			, st.[ANY_ACTIONS_RES_SUSPENSION]
			, st.[ANY_ACTIONS_STILL_PENDING]
			, st.[ANY_LAWYER_IN_HOUSE]
			, st.[ANY_LAWYER_SUBJECT_DISCIPLIN]
			, st.[BANKING_SAVINGS_LOAN]
			, st.[BANKRUPTCY]
			, st.[CIVIL_RIGHTS_DISCRIMINATION]
			, st.[COLLECTIONS_REPOSSESSIONS]
			, st.[COMMERCIAL_LAW_BUSINESS_TRAN]
			, st.[COMUNICATIONS_FCC]
			, st.[CORPORATE]
			, st.[CORPORATE_FORMATION]
			, st.[CORPORATE_GENERAL]
			, st.[CORPORATE_MERGERS_ACQUISITIONS]
			, st.[CRIMINAL]
			, st.[DEFENSE_LITIGATION]
			, st.[DEFENSE_LITIGATION_CLASS_ACT]
			, st.[DEFENSE_LITIGATION_INSURANCE]
			, st.[DEFENSE_LITIGATION_LEGAL_MAL]
			, st.[DEFENSE_LITIGATION_MEDICAL_MAL]
			, st.[DEFENSE_LITIGATION_OTHER]
			, st.[DEFENSE_LITIGATION_WORKERS_COM]
			, st.[ELIGIBILITY_ELABORATION_COM1]
			, st.[ELIGIBILITY_ELABORATION_COM2]
			, st.[ELIGIBILITY_ELABORATION_COM3]
			, st.[ELIGIBILITY_ELABORATION_COM4]
			, st.[ELIGIBILITY_ELABORATION_COM5]
			, st.[ELIGIBILITY_ELABORATION_COM6]
			, st.[ELIGIBILITY_ELABORATION_COM7]
			, st.[ELIGIBILITY_ELABORATION_COM8]
			, st.[ELIGIBILITY_ELABORATION_COM9]
			, st.[ELIGIBILITY_ELABORATION_REF]
			, st.[EMPLOYMENT]
			, st.[ENTERTAINMENT]
			, st.[ENVIRONMENTAL]
			, st.[ERISA_PENSION_SOCIAL_SECURITY]
			, st.[ESTATE_PLANNING]
			, st.[FAMILY_LAW]
			, st.[FIRM_HAS_1_LAWYER_7_YEARS_EXP]
			, st.[FIRM_LAWYER_SUPPORT_RED_TAXES]
			, st.[FULLTIME_LAWYERS_CURRENT_YEAR]
			, st.[FULLTIME_LAWYERS_PRIOR_YEAR]
			, st.[FULLTIME_LAWYERS_2_PRIOR_YEAR]
			, st.[GOVERNMENT]
			, st.[GOVERNMENT_FEDERAL_STATE]
			, st.[GOVERNMENT_MUNICIPAL]
			, st.[HOURS_PER_WEEK_PRACTICE_LAW]
			, st.[IMMIGRATION]
			, st.[INSURANCE_COVERAGE_OPINIONS]
			, st.[INTELLECTUAL_PROPERTY]
			, st.[INTELLECTUAL_PROP_DOMESTIC_PAT]
			, st.[INTELLECTUAL_PROP_FOREIGN_PAT]
			, st.[INTELLECTUAL_PROP_LITIGATION]
			, st.[INTELLECTUAL_PROP_PATENT_INFR]
			, st.[INTELLECTUAL_PROP_PATENTABILIT]
			, st.[INTELLECTUAL_PROP_DOMESTIC_TR]
			, st.[INTELLECTUAL_PROP_FOREIGN_TR]
			, st.[INTERNATIONAL_LAW]
			, st.[INVOLVEMENT_ACCTNG_REAL_ESTATE]
			, st.[LABOR_LAW]
			, st.[LABOR_LAW_MANGEMENT]
			, st.[LABOR_LAW_UNION]
			, st.[LITIGATION]
			, st.[LITIGATION_COMMERCIAL]
			, st.[LITIGATION_CONSTRUCTION]
			, st.[LITIGATION_OTHER]
			, st.[MEDIATION_ARBITRATION]
			, st.[OTHER_THAN_PRINCIPAL_OFFICE]
			, st.[PART_TIME_LAWYERS_CURRENT_YEAR]
			, st.[PART_TIME_LAWYERS_PRIOR_YEAR]
			, st.[PART_TIME_LAWYERS_2_PRIOR_YEAR]
			, st.[PLAINTIFF_LITIGATION]
			, st.[PLAINTIFF_LITIG_CLASS_ACTION]
			, st.[PLAINTIFF_LITIG_FEES_GT_50000]
			, st.[PLAINTIFF_LITIG_FEES_LT_50000]
			, st.[PLAINTIFF_LITIG_LEGAL_MALPR]
			, st.[PLAINTIFF_LITIG_MEDICAL_MALPR]
			, st.[PLAINTIFF_LITIG_OTHER]
			, st.[PLAINTIFF_LITIG_WORKERS_COMP]
			, st.[PREARRANGED_BACKUP_AGREEMENT]
			, st.[PUBLIC_UTILITIES]
			, st.[REAL_ESTATE]
			, st.[REAL_ESTATE_COMMERCIAL]
			, st.[REAL_ESTATE_RESIDENTIAL]
			, st.[SECURITIES]
			, st.[SECURITIES_BONDS]
			, st.[SECURITIES_FEDERAL]
			, st.[SECURITIES_PRIVATE_PLACEMENTS]
			, st.[SECURITIES_STATE]
			, st.[SINGLE_ATTORNEY_GT_3_COMPLAINT]     
			, st.[TAXATION]
			, st.[TAXATION_GENERAL_CORPORATE]
			, st.[TAXATION_OPTIONS]
			, st.[TAXATION_PREPARATION]
			, st.[TIMESTAMP]
			, st.[TOTAL_NON_LAWYER_STAFF]
			, st.[YEAR_OF_ESTABLISHMENT]
			, st.[DRAGON_OBJECT_ID]
			, st.[USER_SESSION_ID]
			, st.[TRANSACTION_ID]
		 
		FROM [AW_SRC].[darwin].[DW_POLICY_LPL_STANDARD] as st
				
						LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
						ON att_plcy.DR_SUBMISSIONID = st.LPLSTANDARD_SUBID
						AND att_plcy.END_DATE = '12/31/9999'
					WHERE   
						st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
									FROM  [AW_SRC].[darwin].[DW_POLICY_LPL_STANDARD] y
									WHERE st.LPLSTANDARD_SUBID = y.LPLSTANDARD_SUBID 
								) AND
							att_plcy.PLCY_NBR IS NOT NULL ; 
		

		
     		/*Gather info for etl_controller*/
     			
             SET @vn_rows_processed = ROWCOUNT_BIG()
             SET @vn_last_processed_event_id = SCOPE_IDENTITY()
             SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
             SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                               @vn_max_event_id)
                                              
             SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                            FROM     etl.dbo.DAY
                                            WHERE    today = 1
                                          )    
     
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
                     ROLLBACK TRANSACTION;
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
     
             SET @vs_user_message = ERROR_MESSAGE();
             SET @vn_error_severity = ERROR_SEVERITY();
             SET @vn_error_state = ERROR_STATE();
     
             RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
     
         END CATCH	
     
