-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_RATING_SMEPKG_KRE

    
CREATE PROCEDURE [dbo].[usp_load_LOOKUP_RATING_SMEPKG_KRE]
     AS
     
/************************************************************************************************************************************

**		Name:	 EDW_PREPROD.dbo.usp_load_LOOKUP_RATING_SMEPKG_KRE
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_RATING_SMEPKG_KRE Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		05/12/2016	 Edwin I		 Initial version.  
**                               Created as individual stored procedure for Policy Lookup tables in EDW_PREPROD.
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
     
			TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_RATING_SMEPKG_KRE];	

			INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_RATING_SMEPKG_KRE]
					   ([PLCY_NBR]
					   ,[SUBID]
					   ,[POLICY_QUOTE_ID]
					   ,[TIMESTAMP]
					   ,[DRAGON_OBJECT_ID]
					   ,[USER_SESSION_ID]
					   ,[TRANSACTION_ID]
					   ,[LOC_OF_RISK]
					   ,[COUNTRIES_TRAV_LOC]
					   ,[INSURED_OUTSIDE_NAM_YN]
					   ,[PLANNED_TRAV_OUTSIDE_NAM_YN]
					   ,[PREVENT_MEAS_YN]
					   ,[ANY_KR_YN]
					   ,[BRAND_EXPOSURE_DEGREE]
					   ,[SCHED_RATING_TEXT]
					   ,[SCHED_RATING_FCTR]
					   ,[NUMBER_KR_CLAIMS_TEXT]
					   ,[NUMBER_KR_CLAIMS_FCTR]
					   ,[LOC_OF_RISK_TEXT]
					   ,[LOC_OF_RISK_FCTR]
					   ,[SALES_MOD_REV_TEXT]
					   ,[SALES_MOD_REV_FCTR]
					   ,[BRAND_EXPOSURE_TEXT]
					   ,[BRAND_EXPOSURE_FCTR]
					   ,[PREVENT_MEAS_TEXT]
					   ,[PREVENT_MEAS_FCTR]
					   ,[KRE_LMT]
					   ,[KRE_AGG_LMT]
					   ,[KRE_RET]
					   ,[IN_TRANS_LMT]
					   ,[IN_TRANS_AGG_LMT]
					   ,[IN_TRANS_RET]
					   ,[EXPENSES_LMT]
					   ,[EXPENSES_AGG_LMT]
					   ,[EXPENSES_RET]
					   ,[PERS_LOSS_LMT]
					   ,[PERS_LOSS_AGG_LMT]
					   ,[PERS_LOSS_RET]
					   ,[LEGAL_COSTS_LMT]
					   ,[LEGAL_COSTS_AGG_LMT]
					   ,[LEGAL_COSTS_RET]
					   ,[COMPLEXITY_OF_RISK]
					   ,[CURR_PREM])

			SELECT 
				att_plcy.PLCY_NBR as PLCY_NBR
				, st.[SMEPKG_SUBID] AS SUBID
				, st.[POLICY_QUOTE_ID]
				, st.[TIMESTAMP]
				, st.[DRAGON_OBJECT_ID]
				, st.[USER_SESSION_ID]
				, st.[TRANSACTION_ID]
				, st.[LOC_OF_RISK]
				, st.[COUNTRIES_TRAV_LOC]
				, st.[INSURED_OUTSIDE_NAM_YN]
				, st.[PLANNED_TRAV_OUTSIDE_NAM_YN]
				, st.[PREVENT_MEAS_YN]
				, st.[ANY_KR_YN]
				, st.[BRAND_EXPOSURE_DEGREE]
				, st.[SCHED_RATING_TEXT]
				, st.[SCHED_RATING_FCTR]
				, st.[NUMBER_KR_CLAIMS_TEXT]
				, st.[NUMBER_KR_CLAIMS_FCTR]
				, st.[LOC_OF_RISK_TEXT]
				, st.[LOC_OF_RISK_FCTR]
				, st.[SALES_MOD_REV_TEXT]
				, st.[SALES_MOD_REV_FCTR]
				, st.[BRAND_EXPOSURE_TEXT]
				, st.[BRAND_EXPOSURE_FCTR]
				, st.[PREVENT_MEAS_TEXT]
				, st.[PREVENT_MEAS_FCTR]
				, st.[KRE_LMT]
				, st.[KRE_AGG_LMT]
				, st.[KRE_RET]
				, st.[IN_TRANS_LMT]
				, st.[IN_TRANS_AGG_LMT]
				, st.[IN_TRANS_RET]
				, st.[EXPENSES_LMT]
				, st.[EXPENSES_AGG_LMT]
				, st.[EXPENSES_RET]
				, st.[PERS_LOSS_LMT]
				, st.[PERS_LOSS_AGG_LMT]
				, st.[PERS_LOSS_RET]
				, st.[LEGAL_COSTS_LMT]
				, st.[LEGAL_COSTS_AGG_LMT]
				, st.[LEGAL_COSTS_RET]
				, st.[COMPLEXITY_OF_RISK]
				, st.[CURR_PREM]

			FROM [AW_SRC].[darwin].[DW_RATING_SMEPKG_KRE] AS st
  				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
						ON att_plcy.DR_SUBMISSIONID = st.SMEPKG_SUBID
						AND att_plcy.END_DATE = '12/31/9999'
		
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

