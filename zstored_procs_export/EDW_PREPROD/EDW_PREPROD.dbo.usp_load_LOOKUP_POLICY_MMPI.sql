-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MMPI

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MMPI
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MMPI
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_MMPI Table
**
**		Date:	      Author:            Description:
**		----------	-----------------  ---------------------------------------
**		06/29/2015	Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MMPI];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MMPI]
		     (
			    [PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[MMPI_AGG_LMT_OF_LIAB]
			   ,[MMPI_AGG_EMP_BEN_LMT_OF_LIAB]
			   ,[MMPI_IND_EMP_BEN_LMT_OF_LIAB]
			   ,[MMPI_DED_AGG_GEN_LIAB]
			   ,[MMPI_AGG_GEN_LMT_OF_LIAB]
			   ,[MMPI_DED_AGG_IND_GEN_LIAB]
			   ,[MMPI_IND_GEN_LMT_OF_LIAB]
			   ,[MMPI_AGG_PROF_LMT_OF_LIAB]
			   ,[MMPI_DED_IND_PROF_LIAB]
			   ,[MMPI_IND_PROF_LMT_OF_LIAB]
			   ,[MMPI_DED_AGG_SEXUAL_ABUSE]
			   ,[MMPI_AGG_SEX_ABUSE_LIMIT]
			   ,[MMPI_DED_IND_SEXUAL_ABUSE]
			   ,[MMPI_IND_SEX_ABUSE_LIMIT]
			   ,[TRANSACTION_ID]
			   ,[USER_SESSION_ID]
			   ,[MMPI_DED_EMP_BEN_AGG_LIAB]
			   ,[MMPI_DED_EMP_BEN_IND_LIAB]
			   ,[MMPI_DED_AGG_PRO_LIAB]
			   ,[TIMESTAMP]
			   ,[ACUTE_CARE_BEDS]
			   ,[BASSINETS]
			   ,[LONG_TERM_CARE_BEDS]
			   ,[REHAB_BEDS]
			   ,[PSYCHIATRIC_BEDS]
			   ,[CHEMICAL_DEP_BEDS]
			   ,[BED_EQUIVALENTS]
			   ,[ER_VISITS]
			   ,[OTHER_OP_VISITS]
			   ,[PSYCHIATRIC_VISITS]
			   ,[HOME_HEALTH_VISITS]
			   ,[INPATIENT_SURGERY]
			   ,[OP_SURGERY]
			   ,[DELIVERIES]
			   ,[PHYSICIAN_ASSISTANTS]
			   ,[NURSE_MIDWIVES]
			   ,[NURSE_ANESTHETISTS]
			   ,[CLASS_1A_EMPLOYED_PHYSICIANS]
			   ,[CLASS_1_EMPLOYED_PHYSICIANS]
			   ,[CLASS_2A_EMPLOYED_PHYSICIANS]
			   ,[CLASS_2B_EMPLOYED_PHYSICIANS]
			   ,[CLASS_3_EMPLOYED_PHYSICIANS]
			   ,[CLASS_4_EMPLOYED_PHYSICIANS]
			   ,[CLASS_5_EMPLOYED_PHYSICIANS]
			   ,[CLASS_6_EMPLOYED_PHYSICIANS]
			   ,[CLASS_7_EMPLOYED_PHYSICIANS]
			   ,[CLASS_8_EMPLOYED_PHYSICIANS]
			   ,[CLASS_9_EMPLOYED_PHYSICIANS]
			   ,[CLASS_1A_RESIDENTS]
			   ,[CLASS_1_RESIDENTS]
			   ,[CLASS_2A_RESIDENTS]
			   ,[CLASS_2B_RESIDENTS]
			   ,[CLASS_3_RESIDENTS]
			   ,[CLASS_4_RESIDENTS]
			   ,[CLASS_5_RESIDENTS]
			   ,[CLASS_6_RESIDENTS]
			   ,[CLASS_7_RESIDENTS]
			   ,[CLASS_8_RESIDENTS]
			   ,[CLASS_9_RESIDENTS]
			   ,[ACTUAL_NUMBER_OF_BEDS]
			   ,[GL_COVERAGE]
			   ,[GEN_FIRE_IND_LMT_OF_LIAB]
			   ,[PRIV_IND_LMT_OF_LIAB]
			   ,[PRIV_AGG_LMT_OF_LIAB]
			   ,[PRIV_IND_DED]
			   ,[PROF_RETRO_DATE]
			   ,[GEN_RETRO_DATE]
			   ,[EMP_RETRO_DATE]
			   ,[PRIV_RETRO_DATE]
			   ,[MIN_EARNED_PCT]
			   ,[DEF_OUTSIDE_AGG_LMT]
			   ,[DEF_OUTSIDE_PER_CLAIM_LMT]
			)
		SELECT 
		       att_plcy.PLCY_NBR as PLCY_NBR 
		     , st.[MMPI_SUBID] AS SUBID
		     , st.[DRAGON_OBJECT_ID]
		     , st.[MMPI_AGG_LMT_OF_LIAB]
		     , st.[MMPI_AGG_EMP_BEN_LMT_OF_LIAB]
		     , st.[MMPI_IND_EMP_BEN_LMT_OF_LIAB]
		     , st.[MMPI_DED_AGG_GEN_LIAB]
		     , st.[MMPI_AGG_GEN_LMT_OF_LIAB]
		     , st.[MMPI_DED_AGG_IND_GEN_LIAB]
		     , st.[MMPI_IND_GEN_LMT_OF_LIAB]
		     , st.[MMPI_AGG_PROF_LMT_OF_LIAB]
		     , st.[MMPI_DED_IND_PROF_LIAB]
		     , st.[MMPI_IND_PROF_LMT_OF_LIAB]
		     , st.[MMPI_DED_AGG_SEXUAL_ABUSE]
		     , st.[MMPI_AGG_SEX_ABUSE_LIMIT]
		     , st.[MMPI_DED_IND_SEXUAL_ABUSE]
		     , st.[MMPI_IND_SEX_ABUSE_LIMIT]
		     , st.[TRANSACTION_ID]
		     , st.[USER_SESSION_ID]
		     , st.[MMPI_DED_EMP_BEN_AGG_LIAB]
		     , st.[MMPI_DED_EMP_BEN_IND_LIAB]
		     , st.[MMPI_DED_AGG_PRO_LIAB]
		     , st.[TIMESTAMP]
		     , st.[ACUTE_CARE_BEDS]
		     , st.[BASSINETS]
		     , st.[LONG_TERM_CARE_BEDS]
		     , st.[REHAB_BEDS]
		     , st.[PSYCHIATRIC_BEDS]
		     , st.[CHEMICAL_DEP_BEDS]
		     , st.[BED_EQUIVALENTS]
		     , st.[ER_VISITS]
		     , st.[OTHER_OP_VISITS]
		     , st.[PSYCHIATRIC_VISITS]
		     , st.[HOME_HEALTH_VISITS]
		     , st.[INPATIENT_SURGERY]
		     , st.[OP_SURGERY]
		     , st.[DELIVERIES]
		     , st.[PHYSICIAN_ASSISTANTS]
		     , st.[NURSE_MIDWIVES]
		     , st.[NURSE_ANESTHETISTS]
		     , st.[CLASS_1A_EMPLOYED_PHYSICIANS]
		     , st.[CLASS_1_EMPLOYED_PHYSICIANS]
		     , st.[CLASS_2A_EMPLOYED_PHYSICIANS]
		     , st.[CLASS_2B_EMPLOYED_PHYSICIANS]
		     , st.[CLASS_3_EMPLOYED_PHYSICIANS]
		     , st.[CLASS_4_EMPLOYED_PHYSICIANS]
		     , st.[CLASS_5_EMPLOYED_PHYSICIANS]
		     , st.[CLASS_6_EMPLOYED_PHYSICIANS]
		     , st.[CLASS_7_EMPLOYED_PHYSICIANS]
		     , st.[CLASS_8_EMPLOYED_PHYSICIANS]
		     , st.[CLASS_9_EMPLOYED_PHYSICIANS]
		     , st.[CLASS_1A_RESIDENTS]
		     , st.[CLASS_1_RESIDENTS]
		     , st.[CLASS_2A_RESIDENTS]
		     , st.[CLASS_2B_RESIDENTS]
		     , st.[CLASS_3_RESIDENTS]
		     , st.[CLASS_4_RESIDENTS]
		     , st.[CLASS_5_RESIDENTS]
		     , st.[CLASS_6_RESIDENTS]
		     , st.[CLASS_7_RESIDENTS]
		     , st.[CLASS_8_RESIDENTS]
		     , st.[CLASS_9_RESIDENTS]
		     , st.[ACTUAL_NUMBER_OF_BEDS]
		     , st.[GL_COVERAGE]
		     , st.[GEN_FIRE_IND_LMT_OF_LIAB]
		     , st.[PRIV_IND_LMT_OF_LIAB]
		     , st.[PRIV_AGG_LMT_OF_LIAB]
		     , st.[PRIV_IND_DED]
		     , st.[PROF_RETRO_DATE]
		     , st.[GEN_RETRO_DATE]
		     , st.[EMP_RETRO_DATE]
		     , st.[PRIV_RETRO_DATE]
		     , st.[MIN_EARNED_PCT]
		     , st.[DEF_OUTSIDE_AGG_LMT]
		     , st.[DEF_OUTSIDE_PER_CLAIM_LMT]

		 FROM [AW_SRC].[darwin].[DW_POLICY_MMPI] as st

				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.MMPI_SUBID
					AND att_plcy.END_DATE = '12/31/9999'

		WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
						FROM  [AW_SRC].[darwin].[DW_POLICY_MMPI] y
						WHERE st.MMPI_SUBID = y.MMPI_SUBID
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
     
