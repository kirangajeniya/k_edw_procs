-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_AWCYBER

     
CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_AWCYBER
AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_AWCYBER
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_AWCYBER Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/14/2015	 Tom Pickrell		 Initial version.  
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
     
		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_AWCYBER;


		INSERT INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_AWCYBER
		    (	
	       [PLCY_NBR]
	      ,[SUBID]
	      ,[DRAGON_OBJECT_ID]
	      ,[TRANSACTION_ID]
	      ,[USER_SESSION_ID]
		  ,[TIMESTAMP]
		  ,[AWCYBER_TYPE]
		  ,[AWCYBER_WEB_YN]
		  ,[AWCYBER_WEB_ADDRESS]
		  ,[AWCYBER_TOT_REV]
		  ,[AWCYBER_NUM_EMPLOYEES]
		  ,[AWCYBER_PRIVACY_INDUSTRY_GRP]
		  ,[AWCYBER_TYPE_ORG]
		  ,[AWCYBER_TOTAL_RECORDS]
		  ,[CVG_NETSEC_PRIVACY]
		  ,[CVG_MEDIA]
		  ,[CVG_PROF_SERVICES]
		  ,[CVG_TECH_SERVICES]
		  ,[CVG_INCIDENT_RESP_INSIDE]
		  ,[CVG_INCIDENT_RESP_ADDITION]
		  ,[CVG_PCI]
		  ,[CVG_FI]
		  ,[CVG_NETWORK_EXTORTION]
		  ,[CVG_CYBER_CRIME]
		  ,[CVG_DATA_REST]
		  ,[CVG_BI_EXTRA]
		  ,[CVG_SYSTEM_FAILURE]
		  ,[CVG_SUPP_EXP]
		  ,[CVG_CONTINGENT_BI]
		  ,[CVG_DISCPL_PROCEEDINGS]
		  ,[AWCYBER_PROF_SVC_CLASS]
		  ,[AWCYBER_PROF_SVC_REV]
		  ,[AWCYBER_TECH_SVC_CLASS]
		  ,[AWCYBER_TECH_SVC_REV]
		  ,[LIMIT_POL_AGG]
		  ,[NETSEC_LOI]
		  ,[NETSEC_RET]
		  ,[NETSEC_RETRO_DT]
		  ,[NETSEC_RETRO_DT_TEXT]
		  ,[NETSEC_PREM]
		  ,[MEDIA_LIAB_LOI]
		  ,[MEDIA_LIAB_RET]
		  ,[MEDIA_LIAB_RETRO_DT]
		  ,[MEDIA_LIAB_RETRO_DT_TEXT]
		  ,[MEDIA_LIAB_PREM]
		  ,[PROF_SVC_LOI]
		  ,[PROF_SVC_RET]
		  ,[PROF_SVC_RETRO_DT]
		  ,[PROF_SVC_RETRO_DT_TEXT]
		  ,[PROF_SVC_PREM]
		  ,[TECH_SVC_LOI]
		  ,[TECH_SVC_RET]
		  ,[TECH_SVC_RETRO_DT]
		  ,[TECH_SVC_RETRO_DT_TEXT]
		  ,[TECH_SVC_PREM]
		  ,[INC_RESP_ADD_LOI]
		  ,[INC_RESP_ADD_RET]
		  ,[INC_RESP_ADD_PREM]
		  ,[BREACH_CONS_LOI]
		  ,[BREACH_CONS_RET]
		  ,[DATA_FORENSICS_LOI]
		  ,[DATA_FORENSICS_RET]
		  ,[BREACH_RESPONSE_LOI]
		  ,[BREACH_RESPONSE_RET]
		  ,[BREACH_RESPONSE_HOURS]
		  ,[PUBLIC_REL_LOI]
		  ,[PUBLIC_REL_RET]
		  ,[PCI_EXP_LOI]
		  ,[PCI_EXP_RET]
		  ,[PCI_EXP_PREM]
		  ,[NETWORK_EXT_LOI]
		  ,[NETWORK_EXT_RET]
		  ,[NETWORK_EXT_PREM]
		  ,[CYBER_CRIME_LOI]
		  ,[CYBER_CRIME_RET]
		  ,[CYBER_CRIME_PREM]
		  ,[SOCIAL_ENG_FRAUD_LOI]
		  ,[SOCIAL_ENG_FRAUD_RET]
		  ,[TELECOMM_FRAUD_LOI]
		  ,[TELECOMM_FRAUD_RET]
		  ,[FUNDS_XFER_FRAUD_LOI]
		  ,[FUNDS_XFER_FRAUD_RET]
		  ,[DATA_REST_LOI]
		  ,[DATA_REST_RET]
		  ,[DATA_REST_PREM]
		  ,[BI_EXTRA_EXP_LOI]
		  ,[BI_EXTRA_EXP_WP]
		  ,[BI_EXTRA_EXP_PREM]
		  ,[BI_LOI]
		  ,[BI_WP]
		  ,[SYS_FAIL_BI_LOI]
		  ,[SYS_FAIL_BI_WP]
		  ,[SYS_FAIL_BI_PREM]
		  ,[CONTINGENT_BI_LOI]
		  ,[CONTINGENT_BI_WP]
		  ,[CONTINGENT_BI_PREM]
		  ,[SUPPL_EXP_LOI]
		  ,[SUPPL_EXP_PREM]
		  ,[DISCPL_PROCEEDINGS_LOI]
		  ,[DISCPL_PROCEEDINGS_PREM]
		  ,[TOTAL_PREM]
		  ,[COMMISSION]
		  ,[COMM_PERCENT]
		  ,[CYBER_COV_INCLUDED_YN]
		  ,[WAR_EXCLUDED_YN]
		  ,[NCBR_EXCLUDED_YN]
		  ,[RISK_MANAGEMENT_SERVICES]
		  ,[FRAMEWRX_FEE]
		  ,[FRAMEWRX_OVERRIDE]
		 )
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
		      , st.[AWCYBER_SUBID] as SUBID
		      , st.[DRAGON_OBJECT_ID]
		      , st.[TRANSACTION_ID]
		      , st.[USER_SESSION_ID]
		      , st.[TIMESTAMP]
		      , st.[AWCYBER_TYPE]
		      , st.[AWCYBER_WEB_YN]
		      , st.[AWCYBER_WEB_ADDRESS]
		      , st.[AWCYBER_TOT_REV]
		      , st.[AWCYBER_NUM_EMPLOYEES]
		      , st.[AWCYBER_PRIVACY_INDUSTRY_GRP]
		      , st.[AWCYBER_TYPE_ORG]
		      , st.[AWCYBER_TOTAL_RECORDS]
		      , st.[CVG_NETSEC_PRIVACY]
		      , st.[CVG_MEDIA]
		      , st.[CVG_PROF_SERVICES]
		      , st.[CVG_TECH_SERVICES]
		      , st.[CVG_INCIDENT_RESP_INSIDE]
		      , st.[CVG_INCIDENT_RESP_ADDITION]
		      , st.[CVG_PCI]
		      , st.[CVG_FI]
		      , st.[CVG_NETWORK_EXTORTION]
		      , st.[CVG_CYBER_CRIME]
		      , st.[CVG_DATA_REST]
		      , st.[CVG_BI_EXTRA]
		      , st.[CVG_SYSTEM_FAILURE]
		      , st.[CVG_SUPP_EXP]
		      , st.[CVG_CONTINGENT_BI]
		      , st.[CVG_DISCPL_PROCEEDINGS]
		      , st.[AWCYBER_PROF_SVC_CLASS]
		      , st.[AWCYBER_PROF_SVC_REV]
		      , st.[AWCYBER_TECH_SVC_CLASS]
		      , st.[AWCYBER_TECH_SVC_REV]
		      , st.[LIMIT_POL_AGG]
		      , st.[NETSEC_LOI]
		      , st.[NETSEC_RET]
		      , st.[NETSEC_RETRO_DT]
		      , st.[NETSEC_RETRO_DT_TEXT]
		      , st.[NETSEC_PREM]
		      , st.[MEDIA_LIAB_LOI]
		      , st.[MEDIA_LIAB_RET]
		      , st.[MEDIA_LIAB_RETRO_DT]
		      , st.[MEDIA_LIAB_RETRO_DT_TEXT]
		      , st.[MEDIA_LIAB_PREM]
		      , st.[PROF_SVC_LOI]
		      , st.[PROF_SVC_RET]
		      , st.[PROF_SVC_RETRO_DT]
		      , st.[PROF_SVC_RETRO_DT_TEXT]
		      , st.[PROF_SVC_PREM]
		      , st.[TECH_SVC_LOI]
		      , st.[TECH_SVC_RET]
		      , st.[TECH_SVC_RETRO_DT]
		      , st.[TECH_SVC_RETRO_DT_TEXT]
		      , st.[TECH_SVC_PREM]
		      , st.[INC_RESP_ADD_LOI]
		      , st.[INC_RESP_ADD_RET]
		      , st.[INC_RESP_ADD_PREM]
		      , st.[BREACH_CONS_LOI]
		      , st.[BREACH_CONS_RET]
		      , st.[DATA_FORENSICS_LOI]
		      , st.[DATA_FORENSICS_RET]
		      , st.[BREACH_RESPONSE_LOI]
		      , st.[BREACH_RESPONSE_RET]
		      , st.[BREACH_RESPONSE_HOURS]
		      , st.[PUBLIC_REL_LOI]
		      , st.[PUBLIC_REL_RET]
		      , st.[PCI_EXP_LOI]
		      , st.[PCI_EXP_RET]
		      , st.[PCI_EXP_PREM]
		      , st.[NETWORK_EXT_LOI]
		      , st.[NETWORK_EXT_RET]
		      , st.[NETWORK_EXT_PREM]
		      , st.[CYBER_CRIME_LOI]
		      , st.[CYBER_CRIME_RET]
		      , st.[CYBER_CRIME_PREM]
		      , st.[SOCIAL_ENG_FRAUD_LOI]
		      , st.[SOCIAL_ENG_FRAUD_RET]
		      , st.[TELECOMM_FRAUD_LOI]
		      , st.[TELECOMM_FRAUD_RET]
		      , st.[FUNDS_XFER_FRAUD_LOI]
		      , st.[FUNDS_XFER_FRAUD_RET]
		      , st.[DATA_REST_LOI]
		      , st.[DATA_REST_RET]
		      , st.[DATA_REST_PREM]
		      , st.[BI_EXTRA_EXP_LOI]
		      , st.[BI_EXTRA_EXP_WP]
		      , st.[BI_EXTRA_EXP_PREM]
		      , st.[BI_LOI]
		      , st.[BI_WP]
		      , st.[SYS_FAIL_BI_LOI]
		      , st.[SYS_FAIL_BI_WP]
		      , st.[SYS_FAIL_BI_PREM]
		      , st.[CONTINGENT_BI_LOI]
		      , st.[CONTINGENT_BI_WP]
		      , st.[CONTINGENT_BI_PREM]
		      , st.[SUPPL_EXP_LOI]
		      , st.[SUPPL_EXP_PREM]
		      , st.[DISCPL_PROCEEDINGS_LOI]
		      , st.[DISCPL_PROCEEDINGS_PREM]
		      , st.[TOTAL_PREM]
		      , st.[COMMISSION]
		      , st.[COMM_PERCENT]
		      , st.[CYBER_COV_INCLUDED_YN]
		      , st.[WAR_EXCLUDED_YN]
		      , st.[NCBR_EXCLUDED_YN]
		      , st.[RISK_MANAGEMENT_SERVICES]
		      , st.[FRAMEWRX_FEE]
		      , st.[FRAMEWRX_OVERRIDE]

		FROM AW_SRC.darwin.DW_POLICY_AWCYBER as st

			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.AWCYBER_SUBID
				AND att_plcy.END_DATE = '12/31/9999'
		WHERE   
			st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
							FROM  [AW_SRC].[darwin].[DW_POLICY_AWCYBER] y
							WHERE st.AWCYBER_SUBID = y.AWCYBER_SUBID 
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
     
