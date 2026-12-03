-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MGMTLIAB_DO_FACTOR

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_DO_FACTOR
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MGMTLIAB_DO_FACTOR
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_MGMTLIAB_DO_FACTOR Table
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB_DO_FACTOR];			 

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB_DO_FACTOR]
		    (
			[PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[USER_SESSION_ID]
			   ,[TRANSACTION_ID]
			   ,[TIMESTAMP]
			   ,[DO_ACTIVITIES_SERV_FACTOR]
			   ,[DO_ACTIVITIES_SERV_FACTOR_MAX]
			   ,[DO_ACTIVITIES_SERV_FACTOR_MIN]
			   ,[DO_CHANGE_AUDITORS_FACTOR]
			   ,[DO_CHANGE_AUDITORS_FACTOR_MAX]
			   ,[DO_CHANGE_AUDITORS_FACTOR_MIN]
			   ,[DO_CHGMGT_CONVERSION_FACTOR]
			   ,[DO_CLAIMS_CONVERSION_FACTOR]
			   ,[DO_CLAIMS_FACTOR]
			   ,[DO_CLAIMS_FACTOR_MAX]
			   ,[DO_CLAIMS_FACTOR_MIN]
			   ,[DO_CLASS_BUSINESS_FACTOR]
			   ,[DO_CLASS_BUSINESS_FACTOR_MAX]
			   ,[DO_CLASS_BUSINESS_FACTOR_MIN]
			   ,[DO_CONSULTING_SERV_FACTOR]
			   ,[DO_CONSULTING_SERV_FACTOR_MAX]
			   ,[DO_CONSULTING_SERV_FACTOR_MIN]
			   ,[DO_FINANCIAL_STATE_FACTOR]
			   ,[DO_FINANCIAL_STATE_FACTOR_MAX]
			   ,[DO_FINANCIAL_STATE_FACTOR_MIN]
			   ,[DO_LVL1_NEXT12_CHGS_FACTOR]
			   ,[DO_LVL1_NEXT12_CHGS_FACTOR_MAX]
			   ,[DO_LVL1_NEXT12_CHGS_FACTOR_MIN]
			   ,[DO_LVL1_PAST12_CHGS_FACTOR]
			   ,[DO_LVL1_PAST12_CHGS_FACTOR_MAX]
			   ,[DO_LVL1_PAST12_CHGS_FACTOR_MIN]
			   ,[DO_LVL1_PAST18_CHGS_FACTOR]
			   ,[DO_LVL1_PAST18_CHGS_FACTOR_MAX]
			   ,[DO_LVL1_PAST18_CHGS_FACTOR_MIN]
			   ,[DO_LVL2_NEXT12_CHGS_FACTOR]
			   ,[DO_LVL2_NEXT12_CHGS_FACTOR_MAX]
			   ,[DO_LVL2_NEXT12_CHGS_FACTOR_MIN]
			   ,[DO_LVL2_PAST12_CHGS_FACTOR]
			   ,[DO_LVL2_PAST12_CHGS_FACTOR_MAX]
			   ,[DO_LVL2_PAST12_CHGS_FACTOR_MIN]
			   ,[DO_LVL2_PAST18_CHGS_FACTOR]
			   ,[DO_LVL2_PAST18_CHGS_FACTOR_MAX]
			   ,[DO_LVL2_PAST18_CHGS_FACTOR_MIN]
			   ,[DO_MATERIAL_WEAK_FACTOR]
			   ,[DO_MATERIAL_WEAK_FACTOR_MAX]
			   ,[DO_MATERIAL_WEAK_FACTOR_MIN]
			   ,[DO_NTEE_ELIGIBILITY_FACTOR]
			   ,[DO_NTEE_ELIGIBILITY_FACTOR_MAX]
			   ,[DO_NTEE_ELIGIBILITY_FACTOR_MIN]
			   ,[DO_PRIVATE_PLACE_FACTOR]
			   ,[DO_PRIVATE_PLACE_FACTOR_MAX]
			   ,[DO_PRIVATE_PLACE_FACTOR_MIN]
			   ,[DO_SUBSIDIARIES_FACTOR]
			   ,[DO_SUBSIDIARIES_FACTOR_MAX]
			   ,[DO_SUBSIDIARIES_FACTOR_MIN]
			   ,[DO_UNUSUAL_RISK_FACTOR]
			   ,[DO_UNUSUAL_RISK_FACTOR_MAX]
			   ,[DO_UNUSUAL_RISK_FACTOR_MIN]
			   ,[DO_UW_INTENSITY_FACTOR]
			   ,[DO_UW_INTENSITY_FACTOR_MAX]
			   ,[DO_UW_INTENSITY_FACTOR_MIN]
			   ,[NAICS_DO_CODE_FACTOR]
			   ,[NAICS_DO_CODE_FACTOR_MAX]
			   ,[NAICS_DO_CODE_FACTOR_MIN]
			)
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
			, st.[MGMTLIAB_SUBID] as SUBID
			, st.[DRAGON_OBJECT_ID]
			, st.[USER_SESSION_ID]
			, st.[TRANSACTION_ID]
			, st.[TIMESTAMP]
			, st.[DO_ACTIVITIES_SERV_FACTOR]
			, st.[DO_ACTIVITIES_SERV_FACTOR_MAX]
			, st.[DO_ACTIVITIES_SERV_FACTOR_MIN]
			, st.[DO_CHANGE_AUDITORS_FACTOR]
			, st.[DO_CHANGE_AUDITORS_FACTOR_MAX]
			, st.[DO_CHANGE_AUDITORS_FACTOR_MIN]
			, st.[DO_CHGMGT_CONVERSION_FACTOR]
			, st.[DO_CLAIMS_CONVERSION_FACTOR]
			, st.[DO_CLAIMS_FACTOR]
			, st.[DO_CLAIMS_FACTOR_MAX]
			, st.[DO_CLAIMS_FACTOR_MIN]
			, st.[DO_CLASS_BUSINESS_FACTOR]
			, st.[DO_CLASS_BUSINESS_FACTOR_MAX]
			, st.[DO_CLASS_BUSINESS_FACTOR_MIN]
			, st.[DO_CONSULTING_SERV_FACTOR]
			, st.[DO_CONSULTING_SERV_FACTOR_MAX]
			, st.[DO_CONSULTING_SERV_FACTOR_MIN]
			, st.[DO_FINANCIAL_STATE_FACTOR]
			, st.[DO_FINANCIAL_STATE_FACTOR_MAX]
			, st.[DO_FINANCIAL_STATE_FACTOR_MIN]
			, st.[DO_LVL1_NEXT12_CHGS_FACTOR]
			, st.[DO_LVL1_NEXT12_CHGS_FACTOR_MAX]
			, st.[DO_LVL1_NEXT12_CHGS_FACTOR_MIN]
			, st.[DO_LVL1_PAST12_CHGS_FACTOR]
			, st.[DO_LVL1_PAST12_CHGS_FACTOR_MAX]
			, st.[DO_LVL1_PAST12_CHGS_FACTOR_MIN]
			, st.[DO_LVL1_PAST18_CHGS_FACTOR]
			, st.[DO_LVL1_PAST18_CHGS_FACTOR_MAX]
			, st.[DO_LVL1_PAST18_CHGS_FACTOR_MIN]
			, st.[DO_LVL2_NEXT12_CHGS_FACTOR]
			, st.[DO_LVL2_NEXT12_CHGS_FACTOR_MAX]
			, st.[DO_LVL2_NEXT12_CHGS_FACTOR_MIN]
			, st.[DO_LVL2_PAST12_CHGS_FACTOR]
			, st.[DO_LVL2_PAST12_CHGS_FACTOR_MAX]
			, st.[DO_LVL2_PAST12_CHGS_FACTOR_MIN]
			, st.[DO_LVL2_PAST18_CHGS_FACTOR]
			, st.[DO_LVL2_PAST18_CHGS_FACTOR_MAX]
			, st.[DO_LVL2_PAST18_CHGS_FACTOR_MIN]
			, st.[DO_MATERIAL_WEAK_FACTOR]
			, st.[DO_MATERIAL_WEAK_FACTOR_MAX]
			, st.[DO_MATERIAL_WEAK_FACTOR_MIN]
			, st.[DO_NTEE_ELIGIBILITY_FACTOR]
			, st.[DO_NTEE_ELIGIBILITY_FACTOR_MAX]
			, st.[DO_NTEE_ELIGIBILITY_FACTOR_MIN]
			, st.[DO_PRIVATE_PLACE_FACTOR]
			, st.[DO_PRIVATE_PLACE_FACTOR_MAX]
			, st.[DO_PRIVATE_PLACE_FACTOR_MIN]
			, st.[DO_SUBSIDIARIES_FACTOR]
			, st.[DO_SUBSIDIARIES_FACTOR_MAX]
			, st.[DO_SUBSIDIARIES_FACTOR_MIN]
			, st.[DO_UNUSUAL_RISK_FACTOR]
			, st.[DO_UNUSUAL_RISK_FACTOR_MAX]
			, st.[DO_UNUSUAL_RISK_FACTOR_MIN]
			, st.[DO_UW_INTENSITY_FACTOR]
			, st.[DO_UW_INTENSITY_FACTOR_MAX]
			, st.[DO_UW_INTENSITY_FACTOR_MIN]
			, st.[NAICS_DO_CODE_FACTOR]
			, st.[NAICS_DO_CODE_FACTOR_MAX]
			, st.[NAICS_DO_CODE_FACTOR_MIN]
			
		 FROM [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB_DO_FACTOR] as st

				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
					ON att_plcy.DR_SUBMISSIONID = st.MGMTLIAB_SUBID
					AND att_plcy.END_DATE = '12/31/9999'
		WHERE   
			st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
				FROM  [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB_DO_FACTOR] y
				WHERE st.MGMTLIAB_SUBID = y.MGMTLIAB_SUBID 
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
     
