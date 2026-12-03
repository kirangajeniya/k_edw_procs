-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MMU

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MMU
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MMU
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_MMU Table
**
**		Date:	      Author:            Description:
**		----------	-----------------  ---------------------------------------
**		06/30/2015	Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MMU];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MMU]
		    (
			[PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[MMU_AGGREGATE_LIMIT]
			   ,[MMU_ATTACHMENT_POINT]
			   ,[MMU_OTHER_IND_LIMIT]
			   ,[MMU_OTHER_AGG_LIMIT]
			   ,[MMU_AGG_PRO_LMT_OF_LIAB]
			   ,[MMU_IND_PRO_LMT_OF_LIAB]
			   ,[TRANSACTION_ID]
			   ,[USER_SESSION_ID]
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
			   ,[CLASS_5_RESIDENTS]
			   ,[CLASS_6_RESIDENTS]
			   ,[CLASS_7_RESIDENTS]
			   ,[CLASS_8_RESIDENTS]
			   ,[CLASS_9_RESIDENTS]
			   ,[CLASS_4_RESIDENTS]
			   ,[ERP_PERIOD_YEARS]
			   ,[ERP_PCT]
			   ,[ERP_PERIOD_YEARS_2]
			   ,[ERP_PCT_2]
			   ,[RETAINED_AMOUNT]
			   ,[ACTUAL_NUMBER_OF_BEDS]
			   ,[MMU_MED_PROF_LIAB_IND]
			   ,[MMU_OCC_GEN_LIAB_IND]
			   ,[MMU_CLAIMS_GEN_LIAB_IND]
			   ,[MMU_EXCESS_FF_LIAB_IND]
			   ,[MMU_POL_AGG_LMT_ALL_INS_AGR]
			   ,[MMU_RETAINED_AMOUNT_IB]
			)
		SELECT 
			 att_plcy.PLCY_NBR as PLCY_NBR 
			  , st.[MMU_SUBID] as SUBID
			  , st.[DRAGON_OBJECT_ID]
			  , st.[MMU_AGGREGATE_LIMIT]
			  , st.[MMU_ATTACHMENT_POINT]
			  , st.[MMU_OTHER_IND_LIMIT]
			  , st.[MMU_OTHER_AGG_LIMIT]
			  , st.[MMU_AGG_PRO_LMT_OF_LIAB]
			  , st.[MMU_IND_PRO_LMT_OF_LIAB]
			  , st.[TRANSACTION_ID]
			  , st.[USER_SESSION_ID]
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
			  , st.[CLASS_5_RESIDENTS]
			  , st.[CLASS_6_RESIDENTS]
			  , st.[CLASS_7_RESIDENTS]
			  , st.[CLASS_8_RESIDENTS]
			  , st.[CLASS_9_RESIDENTS]
			  , st.[CLASS_4_RESIDENTS]
			  , st.[ERP_PERIOD_YEARS]
			  , st.[ERP_PCT]
			  , st.[ERP_PERIOD_YEARS_2]
			  , st.[ERP_PCT_2]
			  , st.[RETAINED_AMOUNT]
			  , st.[ACTUAL_NUMBER_OF_BEDS]
			  , st.[MMU_MED_PROF_LIAB_IND]
			  , st.[MMU_OCC_GEN_LIAB_IND]
			  , st.[MMU_CLAIMS_GEN_LIAB_IND]
			  , st.[MMU_EXCESS_FF_LIAB_IND]
			  , st.[MMU_POL_AGG_LMT_ALL_INS_AGR]
			  , st.[MMU_RETAINED_AMOUNT_IB]

		  FROM [AW_SRC].[darwin].[DW_POLICY_MMU] as st
					LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
							ON att_plcy.DR_SUBMISSIONID = st.MMU_SUBID
							AND att_plcy.END_DATE = '12/31/9999'

		  WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
							FROM  [AW_SRC].[darwin].[DW_POLICY_MMU] y
							WHERE st.MMU_SUBID = y.MMU_SUBID
						)
				 AND att_plcy.PLCY_NBR IS NOT NULL ;



--
		
		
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
     
