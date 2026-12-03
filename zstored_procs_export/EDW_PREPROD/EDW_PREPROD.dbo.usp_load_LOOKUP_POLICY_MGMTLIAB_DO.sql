-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MGMTLIAB_DO

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_DO
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_DO
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_MGMTLIAB_DO Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/01/2015	 Edwin I		 Initial version.  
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
     

		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB_DO];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB_DO]
		     (		
			[PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[USER_SESSION_ID]
			   ,[TRANSACTION_ID]
			   ,[TIMESTAMP]
			   ,[NUM_OWNERS]
			   ,[NUM_OWNERSHIP_UNITS]
			   ,[NUM_OWNER_UNITS_HELD_BY_MGMT]
			   ,[PCT_OWNER_UNITS_HELD_BY_MGMT]
			   ,[NON_DO_OWN_5_PCT_OWNER_UNITS]
			   ,[ANY_NON_ACTIVE_OWNER_OF_5_PCT]
			   ,[CHANGE_SENIOR_MGMT_PAST_24]
			   ,[CHANGE_SENIOR_MGMT_NEXT_12]
			   ,[PRIVATE_PLACEMENT_PAST_12]
			   ,[PRIVATE_PLACEMENT_NEXT_12]
			   ,[TRX_MAKES_OWNER_OF_OVER_35_PCT]
			   ,[NEW_OWNER_HAS_BOARD_REP]
			   ,[REGISTER_1933_SECURITIES_ACT]
			   ,[REGISTER_SECURITIES_EXPLAIN]
			   ,[MATERIAL_WEAKNESSES]
			   ,[GOING_CONCERN_FINANCIAL_STMTS]
			   ,[CHANGE_OUTSIDE_AUDITOR_PAST_24]
			   ,[CHANGE_OUTSIDE_AUDITOR_NEXT_12]
			   ,[CHANGE_OUTSIDE_AUDITOR_EXPLAIN]
			   ,[BREACH_OF_DEBT_OR_LOAN]
			   ,[BREACH_OF_DEBT_OR_LOAN_EXPLAIN]
			   ,[PARTY_TO_LITIGATION]
			   ,[PARTY_TO_REG_OR_GOV_ACTION]
			   ,[DO_ELABORATE_INDICATOR]
			   ,[DO_ELABORATE1]
			   ,[DO_ELABORATE2]
			   ,[DO_ELABORATE3]
			   ,[DO_ELABORATE4]
			   ,[DO_ELABORATE5]
			   ,[DO_ELABORATE6]
			   ,[DO_ELABORATE7]
			   ,[DO_ELABORATE8]
			   ,[DO_ELABORATE9]
			   ,[ARE_ANY_OWNERS_FAMILY_MEMBERS]
			   ,[CONSULT_COMPUTER_TECHNOLOGY]
			   ,[CONSULT_LEGAL]
			   ,[CONSULT_ACCOUNTING]
			   ,[CONSULT_INVESTMENTS]
			   ,[CONSULT_MEDICAL_MANAGED_CARE]
			   ,[CONSULT_INSURANCE]
			   ,[CONSULT_REAL_ESTATE]
			   ,[ACTIVITY_RESEACH_DEVELOPMENT]
			   ,[ACTIVITY_ACCREDITATION]
			   ,[ACTIVITY_PUBLISH_MANUALS]
			   ,[ACTIVITY_DISPLINARY_OR_ETHICS]
			   ,[ACTIVITY_TESTING]
			   ,[ACTIVITY_STANDARD_SETTING]
			   ,[ACTIVITY_PEER_REVIEW]
			   ,[CONSULT_ANY]
			   ,[ACTIVITY_ANY]
			   ,[FACTOR_CLASS_OF_BIZ]
			   ,[FACTOR_COMB_SCHEDULE]
			   ,[FACTOR_UNUSUAL_RISK]
			   ,[FACTOR_UW_INTENSITY]
			)
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
			, st.[MGMTLIAB_SUBID] AS SUBID
			, st.[DRAGON_OBJECT_ID]
			, st.[USER_SESSION_ID]
			, st.[TRANSACTION_ID]
			, st.[TIMESTAMP]
			, st.[NUM_OWNERS]
			, st.[NUM_OWNERSHIP_UNITS]
			, st.[NUM_OWNER_UNITS_HELD_BY_MGMT]
			, st.[PCT_OWNER_UNITS_HELD_BY_MGMT]
			, st.[NON_DO_OWN_5_PCT_OWNER_UNITS]
			, st.[ANY_NON_ACTIVE_OWNER_OF_5_PCT]
			, st.[CHANGE_SENIOR_MGMT_PAST_24]
			, st.[CHANGE_SENIOR_MGMT_NEXT_12]
			, st.[PRIVATE_PLACEMENT_PAST_12]
			, st.[PRIVATE_PLACEMENT_NEXT_12]
			, st.[TRX_MAKES_OWNER_OF_OVER_35_PCT]
			, st.[NEW_OWNER_HAS_BOARD_REP]
			, st.[REGISTER_1933_SECURITIES_ACT]
			, st.[REGISTER_SECURITIES_EXPLAIN]
			, st.[MATERIAL_WEAKNESSES]
			, st.[GOING_CONCERN_FINANCIAL_STMTS]
			, st.[CHANGE_OUTSIDE_AUDITOR_PAST_24]
			, st.[CHANGE_OUTSIDE_AUDITOR_NEXT_12]
			, st.[CHANGE_OUTSIDE_AUDITOR_EXPLAIN]
			, st.[BREACH_OF_DEBT_OR_LOAN]
			, st.[BREACH_OF_DEBT_OR_LOAN_EXPLAIN]
			, st.[PARTY_TO_LITIGATION]
			, st.[PARTY_TO_REG_OR_GOV_ACTION]
			, st.[DO_ELABORATE_INDICATOR]
			, st.[DO_ELABORATE1]
			, st.[DO_ELABORATE2]
			, st.[DO_ELABORATE3]
			, st.[DO_ELABORATE4]
			, st.[DO_ELABORATE5]
			, st.[DO_ELABORATE6]
			, st.[DO_ELABORATE7]
			, st.[DO_ELABORATE8]
			, st.[DO_ELABORATE9]
			, st.[ARE_ANY_OWNERS_FAMILY_MEMBERS]
			, st.[CONSULT_COMPUTER_TECHNOLOGY]
			, st.[CONSULT_LEGAL]
			, st.[CONSULT_ACCOUNTING]
			, st.[CONSULT_INVESTMENTS]
			, st.[CONSULT_MEDICAL_MANAGED_CARE]
			, st.[CONSULT_INSURANCE]
			, st.[CONSULT_REAL_ESTATE]
			, st.[ACTIVITY_RESEACH_DEVELOPMENT]
			, st.[ACTIVITY_ACCREDITATION]
			, st.[ACTIVITY_PUBLISH_MANUALS]
			, st.[ACTIVITY_DISPLINARY_OR_ETHICS]
			, st.[ACTIVITY_TESTING]
			, st.[ACTIVITY_STANDARD_SETTING]
			, st.[ACTIVITY_PEER_REVIEW]
			, st.[CONSULT_ANY]
			, st.[ACTIVITY_ANY]
			, st.[FACTOR_CLASS_OF_BIZ]
			, st.[FACTOR_COMB_SCHEDULE]
			, st.[FACTOR_UNUSUAL_RISK]
			, st.[FACTOR_UW_INTENSITY]

		FROM [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB_DO] as st

				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.MGMTLIAB_SUBID
				AND att_plcy.END_DATE = '12/31/9999'

		WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
							FROM  [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB_DO] y
							WHERE st.MGMTLIAB_SUBID = y.MGMTLIAB_SUBID
						)
				AND att_plcy.PLCY_NBR IS NOT NULL ; 

		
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
     
