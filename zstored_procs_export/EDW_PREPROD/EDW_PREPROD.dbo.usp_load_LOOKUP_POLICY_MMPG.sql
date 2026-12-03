-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MMPG

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MMPG
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MMPG
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_MMPG Table
**
**		Date:	      Author:            Description:
**		----------	-----------------  ---------------------------------------
**		06/29/2015	Edwin I		 Initial version.  
**                               Created individual stored procedure for Policy Lookup tables in EDW_PREPROD.
**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all.

**		04/25/2016	Edwin I.	Added 15 new columns to this source and Lookup columns

      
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MMPG];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MMPG]
			(
				[PLCY_NBR]
				,[SUBID]
				,[DRAGON_OBJECT_ID]
				,[MMPPG_AGG_LMT_OF_LIAB]
				,[MMPPG_AGG_LMT_PROF_PER_DOC]
				,[MMPPG_AGG_LMT_PROF_PER_ENT]
				,[MMPPG_DED_IND_PROF_PER_CLAIM]
				,[MMPPG_DED_IND_PROF_PER_DOC]
				,[MMPPG_DED_IND_PROF_PER_ENT]
				,[MMPPG_IND_LMT_PROF_PER_DOC]
				,[MMPPG_IND_LMT_PROF_PER_ENT]
				,[MMPPG_PROF_PER_CLAIM_LMT]
				,[TRANSACTION_ID]
				,[USER_SESSION_ID]
				,[TIMESTAMP]
				,[PHYSICIAN_ASSISTANTS]
				,[NURSE_MIDWIVES]
				,[NURSE_ANESTHETISTS]
				,[EMPLOYED_PHYSICIANS_1A]
				,[EMPLOYED_PHYSICIANS_1]
				,[EMPLOYED_PHYSICIANS_2A]
				,[EMPLOYED_PHYSICIANS_2B]
				,[EMPLOYED_PHYSICIANS_3]
				,[EMPLOYED_PHYSICIANS_4]
				,[EMPLOYED_PHYSICIANS_5]
				,[EMPLOYED_PHYSICIANS_6]
				,[EMPLOYED_PHYSICIANS_7]
				,[EMPLOYED_PHYSICIANS_8]
				,[EMPLOYED_PHYSICIANS_9]
				,[WRITTEN_DEMAND_VS_INC_RPTING]
				,[ERP_PERIOD_YEARS]
				,[ERP_PCT]
				,[ERP_PERIOD_YEARS_2]
				,[ERP_PCT_2]
				,[ERP_PERIOD_YEARS_3]
				,[ERP_PCT_3]
				,[EMPLOYED_PHYSICIANS_1A_CM2]
				,[EMPLOYED_PHYSICIANS_1_CM2]
				,[EMPLOYED_PHYSICIANS_2A_CM2]
				,[EMPLOYED_PHYSICIANS_2B_CM2]
				,[EMPLOYED_PHYSICIANS_3_CM2]
				,[EMPLOYED_PHYSICIANS_4_CM2]
				,[EMPLOYED_PHYSICIANS_5_CM2]
				,[EMPLOYED_PHYSICIANS_6_CM2]
				,[EMPLOYED_PHYSICIANS_7_CM2]
				,[EMPLOYED_PHYSICIANS_8_CM2]
				,[EMPLOYED_PHYSICIANS_9_CM2]
				,[EMPLOYED_PHYSICIANS_1A_CM3]
				,[EMPLOYED_PHYSICIANS_1_CM3]
				,[EMPLOYED_PHYSICIANS_2A_CM3]
				,[EMPLOYED_PHYSICIANS_2B_CM3]
				,[EMPLOYED_PHYSICIANS_3_CM3]
				,[EMPLOYED_PHYSICIANS_4_CM3]
				,[EMPLOYED_PHYSICIANS_5_CM3]
				,[EMPLOYED_PHYSICIANS_6_CM3]
				,[EMPLOYED_PHYSICIANS_7_CM3]
				,[EMPLOYED_PHYSICIANS_8_CM3]
				,[EMPLOYED_PHYSICIANS_9_CM3]
				,[EMPLOYED_PHYSICIANS_1A_CM4]
				,[EMPLOYED_PHYSICIANS_1_CM4]
				,[EMPLOYED_PHYSICIANS_2A_CM4]
				,[EMPLOYED_PHYSICIANS_2B_CM4]
				,[EMPLOYED_PHYSICIANS_3_CM4]
				,[EMPLOYED_PHYSICIANS_4_CM4]
				,[EMPLOYED_PHYSICIANS_5_CM4]
				,[EMPLOYED_PHYSICIANS_6_CM4]
				,[EMPLOYED_PHYSICIANS_7_CM4]
				,[EMPLOYED_PHYSICIANS_8_CM4]
				,[EMPLOYED_PHYSICIANS_9_CM4]
				,[EMPLOYED_PHYSICIANS_1A_CM5]
				,[EMPLOYED_PHYSICIANS_1_CM5]
				,[EMPLOYED_PHYSICIANS_2A_CM5]
				,[EMPLOYED_PHYSICIANS_2B_CM5]
				,[EMPLOYED_PHYSICIANS_3_CM5]
				,[EMPLOYED_PHYSICIANS_4_CM5]
				,[EMPLOYED_PHYSICIANS_5_CM5]
				,[EMPLOYED_PHYSICIANS_6_CM5]
				,[EMPLOYED_PHYSICIANS_7_CM5]
				,[EMPLOYED_PHYSICIANS_8_CM5]
				,[EMPLOYED_PHYSICIANS_9_CM5]
				,[BED_EQUIVALENTS]
				,[SUPP_LMT_PER_DISP_PROC]
				,[SUPP_LMT_AGG_ALL_DISP_PROC]
				,[SUPP_LMT_AGG_ALL_DEP_SUBP_PROC]
				,[SUPP_LMT_PER_DAY_INSURED_PHYS]
				,[SUPP_LMT_PER_DAY_OTH_THAN_PHYS]
				,[SUPP_LMT_PER_CLAIM_ALL_INSURED]
				,[SUPP_LMT_AGG_ALL_LOST_EARN_EXP]
				,[ADDITIONAL_DEFENSE_TOWER]
				,[ADDITIONAL_DEFENSE_TOWER_AMT]
				,[DEFENSE_OUTSIDE_UNLMTD]
				,[DEFENSE_OUTSIDE_CAPPED]
				,[DEFENSE_OUTSIDE_CAPPED_PER]
				,[DEFENSE_OUTSIDE_CAPPED_AGG_ALL]
				,[AGG_LIMIT_ALL_CLAIMS_ALL_INS]
				,[MIN_EARNED_PREM_PCT]

			)
			SELECT 
				att_plcy.PLCY_NBR as PLCY_NBR 
				, st.[MMPPG_SUBID] AS SUBID
				, st.[DRAGON_OBJECT_ID]
				, st.[MMPPG_AGG_LMT_OF_LIAB]
				, st.[MMPPG_AGG_LMT_PROF_PER_DOC]
				, st.[MMPPG_AGG_LMT_PROF_PER_ENT]
				, st.[MMPPG_DED_IND_PROF_PER_CLAIM]
				, st.[MMPPG_DED_IND_PROF_PER_DOC]
				, st.[MMPPG_DED_IND_PROF_PER_ENT]
				, st.[MMPPG_IND_LMT_PROF_PER_DOC]
				, st.[MMPPG_IND_LMT_PROF_PER_ENT]
				, st.[MMPPG_PROF_PER_CLAIM_LMT]     
				, st.[TRANSACTION_ID]
				, st.[USER_SESSION_ID]
				, st.[TIMESTAMP]
				, st.[PHYSICIAN_ASSISTANTS]
				, st.[NURSE_MIDWIVES]
				, st.[NURSE_ANESTHETISTS]
				, st.[EMPLOYED_PHYSICIANS_1A]
				, st.[EMPLOYED_PHYSICIANS_1]
				, st.[EMPLOYED_PHYSICIANS_2A]
				, st.[EMPLOYED_PHYSICIANS_2B]
				, st.[EMPLOYED_PHYSICIANS_3]
				, st.[EMPLOYED_PHYSICIANS_4]
				, st.[EMPLOYED_PHYSICIANS_5]
				, st.[EMPLOYED_PHYSICIANS_6]
				, st.[EMPLOYED_PHYSICIANS_7]
				, st.[EMPLOYED_PHYSICIANS_8]
				, st.[EMPLOYED_PHYSICIANS_9]
				, st.[WRITTEN_DEMAND_VS_INC_RPTING]
				, st.[ERP_PERIOD_YEARS]
				, st.[ERP_PCT]
				, st.[ERP_PERIOD_YEARS_2]
				, st.[ERP_PCT_2]
				, st.[ERP_PERIOD_YEARS_3]
				, st.[ERP_PCT_3]
				, st.[EMPLOYED_PHYSICIANS_1A_CM2]
				, st.[EMPLOYED_PHYSICIANS_1_CM2]
				, st.[EMPLOYED_PHYSICIANS_2A_CM2]
				, st.[EMPLOYED_PHYSICIANS_2B_CM2]
				, st.[EMPLOYED_PHYSICIANS_3_CM2]
				, st.[EMPLOYED_PHYSICIANS_4_CM2]
				, st.[EMPLOYED_PHYSICIANS_5_CM2]
				, st.[EMPLOYED_PHYSICIANS_6_CM2]
				, st.[EMPLOYED_PHYSICIANS_7_CM2]
				, st.[EMPLOYED_PHYSICIANS_8_CM2]
				, st.[EMPLOYED_PHYSICIANS_9_CM2]
				, st.[EMPLOYED_PHYSICIANS_1A_CM3]
				, st.[EMPLOYED_PHYSICIANS_1_CM3]
				, st.[EMPLOYED_PHYSICIANS_2A_CM3]
				, st.[EMPLOYED_PHYSICIANS_2B_CM3]
				, st.[EMPLOYED_PHYSICIANS_3_CM3]
				, st.[EMPLOYED_PHYSICIANS_4_CM3]
				, st.[EMPLOYED_PHYSICIANS_5_CM3]
				, st.[EMPLOYED_PHYSICIANS_6_CM3]
				, st.[EMPLOYED_PHYSICIANS_7_CM3]
				, st.[EMPLOYED_PHYSICIANS_8_CM3]
				, st.[EMPLOYED_PHYSICIANS_9_CM3]
				, st.[EMPLOYED_PHYSICIANS_1A_CM4]
				, st.[EMPLOYED_PHYSICIANS_1_CM4]
				, st.[EMPLOYED_PHYSICIANS_2A_CM4]
				, st.[EMPLOYED_PHYSICIANS_2B_CM4]
				, st.[EMPLOYED_PHYSICIANS_3_CM4]
				, st.[EMPLOYED_PHYSICIANS_4_CM4]
				, st.[EMPLOYED_PHYSICIANS_5_CM4]
				, st.[EMPLOYED_PHYSICIANS_6_CM4]
				, st.[EMPLOYED_PHYSICIANS_7_CM4]
				, st.[EMPLOYED_PHYSICIANS_8_CM4]
				, st.[EMPLOYED_PHYSICIANS_9_CM4]
				, st.[EMPLOYED_PHYSICIANS_1A_CM5]
				, st.[EMPLOYED_PHYSICIANS_1_CM5]
				, st.[EMPLOYED_PHYSICIANS_2A_CM5]
				, st.[EMPLOYED_PHYSICIANS_2B_CM5]
				, st.[EMPLOYED_PHYSICIANS_3_CM5]
				, st.[EMPLOYED_PHYSICIANS_4_CM5]
				, st.[EMPLOYED_PHYSICIANS_5_CM5]
				, st.[EMPLOYED_PHYSICIANS_6_CM5]
				, st.[EMPLOYED_PHYSICIANS_7_CM5]
				, st.[EMPLOYED_PHYSICIANS_8_CM5]
				, st.[EMPLOYED_PHYSICIANS_9_CM5]
				, st.[BED_EQUIVALENTS]
				, st.[SUPP_LMT_PER_DISP_PROC]
				, st.[SUPP_LMT_AGG_ALL_DISP_PROC]
				, st.[SUPP_LMT_AGG_ALL_DEP_SUBP_PROC]
				, st.[SUPP_LMT_PER_DAY_INSURED_PHYS]
				, st.[SUPP_LMT_PER_DAY_OTH_THAN_PHYS]
				, st.[SUPP_LMT_PER_CLAIM_ALL_INSURED]
				, st.[SUPP_LMT_AGG_ALL_LOST_EARN_EXP]
				, st.[ADDITIONAL_DEFENSE_TOWER]
				, st.[ADDITIONAL_DEFENSE_TOWER_AMT]
				, st.[DEFENSE_OUTSIDE_UNLMTD]
				, st.[DEFENSE_OUTSIDE_CAPPED]
				, st.[DEFENSE_OUTSIDE_CAPPED_PER]
				, st.[DEFENSE_OUTSIDE_CAPPED_AGG_ALL]
				, st.[AGG_LIMIT_ALL_CLAIMS_ALL_INS]
				, st.[MIN_EARNED_PREM_PCT]

			FROM [AW_SRC].[darwin].[DW_POLICY_MMPG] as st

						LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
						ON att_plcy.DR_SUBMISSIONID = st.MMPPG_SUBID
						AND att_plcy.END_DATE = '12/31/9999'

			WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
							FROM  [AW_SRC].[darwin].[DW_POLICY_MMPG] y
							WHERE st.MMPPG_SUBID = y.MMPPG_SUBID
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
     
