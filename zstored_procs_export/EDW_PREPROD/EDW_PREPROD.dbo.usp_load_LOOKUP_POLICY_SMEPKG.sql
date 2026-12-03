-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_SMEPKG

     

     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_SMEPKG
     AS
     
      /**********************************************************************************************************************
     	**		Name:	EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_SMEPKG
     	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_SMEPKG.
     	**
     	**		Date:	      Author:            Description:
     	**		----------	-----------------  ---------------------------------------
     	**		12/17/2015	Edwin I		 Initial version.  Separated each table load out of
     	**                                   		EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
     	**                                   		into individual stored procs in EDW_PREPROD.
		**		01/15/2016  Edwin I.	Added two new columns (NUM_FTE, PLAN_ASSETS) to source and destination table
      
     **************************************************************************************************************************/
     	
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
     

		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_POLICY_SMEPKG];
		
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_POLICY_SMEPKG]
				(   [PLCY_NBR]
		           , [DRAGON_OBJECT_ID]
		           , [USER_SESSION_ID]
		           , [TRANSACTION_ID]
		           , [SMEPKG_SUBID]
		           , [TIMESTAMP]
		           , [DO_PREM]
		           , [EPL_PREM]
		           , [FPL_PREM]
		           , [CL_PREM]
		           , [CRIME_PREM]
		           , [KR_PREM]
		           , [ACQ_LMT_PCT]
		           , [DISC_PER_PREM_EXCL_TX]
		           , [TAX_FREE]
		           , [TOT_AMT_PAY]
		           , [DO_ADD_DEF_COSTS_LMT]
		           , [DO_ADD_DEF_COSTS_SUBLMT]
		           , [DO_BAIL_COSTS_SUBLMT]
		           , [DO_CIV_FINES_PEN_SUBLMT]
		           , [DO_SHARED_LMT_PCT_CALC]
		           , [DO_TOT_LMT_CALC]
		           , [DO_DERIV_CLMS_SUBLMT]
		           , [DO_EMRGNCY_COSTS_LMT]
		           , [DO_EMRGNCY_COSTS_SUBLMT]
		           , [DO_EXTRA_COSTS_SUBLMT]
		           , [DO_INVEST_COSTS_SUBLMT]
		           , [DO_LMT]
		           , [DO_NONIN_POL_DEF_SUBLMT]
		           , [DO_PUB_REL_EXP_LMT]
		           , [DO_PUB_REL_EXP_SUBLMT]
		           , [DO_RETENTION]
		           , [DO_SH_CLMS_POL_SUBLMT]
		           , [EPL_SHARED_LMT_PCT_CALC]
		           , [EPL_TOT_LMT_CALC]
		           , [EPL_EMRGNC_COSTS_SUBLMT]
		           , [EPL_LMT]
		           , [EPL_QS_CALC]
		           , [EPL_RETENTION]
		           , [FPL_SHARED_LMT_PCT_CALC]
		           , [FPL_TOT_LMT_CALC]
		           , [FPL_LMT]
		           , [FPL_PUB_REL_COSTS_SUBLMT]
		           , [FPL_QS_CALC]
		           , [FPL_RETENTION]
		           , [CL_ADD_DEF_COST]
		           , [CL_SHARED_LMT_PCT_CALC]
		           , [CL_TOT_LMT_CALC]
		           , [CL_CIV_FINES_PEN_SUBLMT]
		           , [CL_CONT_LIAB_LMT]
		           , [CL_CONT_LIAB_SUBLMT]
		           , [CL_CORP_MAN_PRO_LMT]
		           , [CL_CORP_MAN_PROC_SUBLMT]
		           , [CL_COURT_ATTEND_COSTS]
		           , [CL_EMRGNCY_COSTS_LMT]
		           , [CL_EMRGNCY_COSTS_SUBLMT]
		           , [CL_HL_SAFE_WORK_SUBLMT]
		           , [CL_LMT]
		           , [CL_PUB_REL_COSTS_LMT]
		           , [CL_PUB_REL_COSTS_SUBLMT]
		           , [CL_QS_CALC]
		           , [CL_RETENTION]
		           , [CL_SAFETY_LEG]
		           , [CL_SAFETY_LEG_LMT]
		           , [CRIME_AUTH_EXP_SUBLMT]
		           , [CRIME_SH_LMT_PCT_CALC]
		           , [CRIME_TOT_LMT_CALC]
		           , [CRIME_DED_A]
		           , [CRIME_DED_SINGLE_LOSS]
		           , [CRIME_FRAUD_INV_SUBLMT]
		           , [CRIME_LAYER_FACTOR]
		           , [CRIME_LMT]
		           , [CRIME_LMT_LIAB_LOSS]
		           , [CRIME_QS_CALC]
		           , [CRIME_REST_EXP_SUBLMT]
		           , [CRIME_RETENTION]
		           , [KR_SHARED_LMT_PCT_CALC]
		           , [KR_TOT_LMT_CALC]
		           , [KR_LAYER_FACTOR]
		           , [KR_LMT_INS_A_AN_AGG]
		           , [KR_LMT_INS_A_INS_EVENT]
		           , [KR_LMT_INS_B_AN_AGG]
		           , [KR_LMT_INS_B_INS_EVENT]
		           , [KR_LMT_INS_C_AN_AGG]
		           , [KR_LMT_INS_C_INS_EVENT]
		           , [KR_LMT_INS_D_AN_AGG]
		           , [KR_LMT_INS_D_INS_EVENT]
		           , [KR_LMT_INS_D_INS_PSN]
		           , [KR_LMT_INS_E_AN_AGG]
		           , [KR_LMT_INS_E_INS_EVENT]
		           , [KR_QS_CALC]
		           , [KR_RET_A_PER_INS_EVENT]
		           , [KR_RET_A_PER_INS_EVENTR]
		           , [KR_RET_B_PER_INS_EVENT]
		           , [KR_RET_C_PER_INS_EVENT]
		           , [KR_RET_D_PER_INS_EVENT]
		           , [KR_RET_E_PER_INS_EVENT]
		           , [TOTAL_REVENUE]
				   , [NUM_FTE]
				   , [PLAN_ASSETS]
				)
					SELECT 
							att_plcy.PLCY_NBR as PLCY_NBR  
							, st.[DRAGON_OBJECT_ID]
							, st.[USER_SESSION_ID]
							, st.[TRANSACTION_ID]
							, st.[SMEPKG_SUBID]
							, st.[TIMESTAMP]
							, st.[DO_PREM]
							, st.[EPL_PREM]
							, st.[FPL_PREM]
							, st.[CL_PREM]
							, st.[CRIME_PREM]
							, st.[KR_PREM]
							, st.[ACQ_LMT_PCT]
							, st.[DISC_PER_PREM_EXCL_TX]
							, st.[TAX_FREE]
							, st.[TOT_AMT_PAY]
							, st.[DO_ADD_DEF_COSTS_LMT]
							, st.[DO_ADD_DEF_COSTS_SUBLMT]
							, st.[DO_BAIL_COSTS_SUBLMT]
							, st.[DO_CIV_FINES_PEN_SUBLMT]
							, st.[DO_SHARED_LMT_PCT_CALC]
							, st.[DO_TOT_LMT_CALC]
							, st.[DO_DERIV_CLMS_SUBLMT]
							, st.[DO_EMRGNCY_COSTS_LMT]
							, st.[DO_EMRGNCY_COSTS_SUBLMT]
							, st.[DO_EXTRA_COSTS_SUBLMT]
							, st.[DO_INVEST_COSTS_SUBLMT]
							, st.[DO_LMT]
							, st.[DO_NONIN_POL_DEF_SUBLMT]
							, st.[DO_PUB_REL_EXP_LMT]
							, st.[DO_PUB_REL_EXP_SUBLMT]
							, st.[DO_RETENTION]
							, st.[DO_SH_CLMS_POL_SUBLMT]
							, st.[EPL_SHARED_LMT_PCT_CALC]
							, st.[EPL_TOT_LMT_CALC]
							, st.[EPL_EMRGNC_COSTS_SUBLMT]
							, st.[EPL_LMT]
							, st.[EPL_QS_CALC]
							, st.[EPL_RETENTION]
							, st.[FPL_SHARED_LMT_PCT_CALC]
							, st.[FPL_TOT_LMT_CALC]
							, st.[FPL_LMT]
							, st.[FPL_PUB_REL_COSTS_SUBLMT]
							, st.[FPL_QS_CALC]
							, st.[FPL_RETENTION]
							, st.[CL_ADD_DEF_COST]
							, st.[CL_SHARED_LMT_PCT_CALC]
							, st.[CL_TOT_LMT_CALC]
							, st.[CL_CIV_FINES_PEN_SUBLMT]
							, st.[CL_CONT_LIAB_LMT]
							, st.[CL_CONT_LIAB_SUBLMT]
							, st.[CL_CORP_MAN_PRO_LMT]
							, st.[CL_CORP_MAN_PROC_SUBLMT]
							, st.[CL_COURT_ATTEND_COSTS]
							, st.[CL_EMRGNCY_COSTS_LMT]
							, st.[CL_EMRGNCY_COSTS_SUBLMT]
							, st.[CL_HL_SAFE_WORK_SUBLMT]
							, st.[CL_LMT]
							, st.[CL_PUB_REL_COSTS_LMT]
							, st.[CL_PUB_REL_COSTS_SUBLMT]
							, st.[CL_QS_CALC]
							, st.[CL_RETENTION]
							, st.[CL_SAFETY_LEG]
							, st.[CL_SAFETY_LEG_LMT]
							, st.[CRIME_AUTH_EXP_SUBLMT]
							, st.[CRIME_SH_LMT_PCT_CALC]
							, st.[CRIME_TOT_LMT_CALC]
							, st.[CRIME_DED_A]
							, st.[CRIME_DED_SINGLE_LOSS]
							, st.[CRIME_FRAUD_INV_SUBLMT]
							, st.[CRIME_LAYER_FACTOR]
							, st.[CRIME_LMT]
							, st.[CRIME_LMT_LIAB_LOSS]
							, st.[CRIME_QS_CALC]
							, st.[CRIME_REST_EXP_SUBLMT]
							, st.[CRIME_RETENTION]
							, st.[KR_SHARED_LMT_PCT_CALC]
							, st.[KR_TOT_LMT_CALC]
							, st.[KR_LAYER_FACTOR]
							, st.[KR_LMT_INS_A_AN_AGG]
							, st.[KR_LMT_INS_A_INS_EVENT]
							, st.[KR_LMT_INS_B_AN_AGG]
							, st.[KR_LMT_INS_B_INS_EVENT]
							, st.[KR_LMT_INS_C_AN_AGG]
							, st.[KR_LMT_INS_C_INS_EVENT]
							, st.[KR_LMT_INS_D_AN_AGG]
							, st.[KR_LMT_INS_D_INS_EVENT]
							, st.[KR_LMT_INS_D_INS_PSN]
							, st.[KR_LMT_INS_E_AN_AGG]
							, st.[KR_LMT_INS_E_INS_EVENT]
							, st.[KR_QS_CALC]
							, st.[KR_RET_A_PER_INS_EVENT]
							, st.[KR_RET_A_PER_INS_EVENTR]
							, st.[KR_RET_B_PER_INS_EVENT]
							, st.[KR_RET_C_PER_INS_EVENT]
							, st.[KR_RET_D_PER_INS_EVENT]
							, st.[KR_RET_E_PER_INS_EVENT]
							, st.[TOTAL_REVENUE]
							, st.[NUM_FTE]
							, st.[PLAN_ASSETS]

						FROM [AW_SRC].[darwin].[DW_POLICY_SMEPKG] AS st
							LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
								ON att_plcy.DR_SUBMISSIONID = st.SMEPKG_SUBID
								AND att_plcy.END_DATE = '12/31/9999'
		
						WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.TRANSACTION_ID,  0))
														FROM  [AW_SRC].[darwin].[DW_POLICY_SMEPKG] y
														WHERE st.SMEPKG_SUBID = y.SMEPKG_SUBID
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
                 @pn_error_number = @vn_error,  @ps_comment = NULL, 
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
                 @pn_error_number = @vn_error,  @ps_comment = @vs_user_message, 
                 @pn_max_processed_event_id = @vn_max_event_id
                 
     		/*Log error in error_log table */
     
             EXEC etl.dbo.insert_error_log @process_name = @vs_process_name, 
                 @object_name = @vs_object_name,  @user_message = @vs_user_message, 
                 @status = 0,  @remedy = 'Contact EDW team'
     
     		/*Raise error to SQL Agent*/
     
             SET @vs_user_message = ERROR_MESSAGE();
             SET @vn_error_severity = ERROR_SEVERITY();
             SET @vn_error_state = ERROR_STATE();
     
             RAISERROR ( @vs_user_message,  @vn_error_severity,  @vn_error_state )
     
         END CATCH	
     
