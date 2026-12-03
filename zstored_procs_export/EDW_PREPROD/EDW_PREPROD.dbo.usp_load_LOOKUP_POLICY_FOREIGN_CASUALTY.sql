-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_FOREIGN_CASUALTY


    
CREATE PROCEDURE [dbo].[usp_load_LOOKUP_POLICY_FOREIGN_CASUALTY]
     AS
     
/************************************************************************************************************************************

**		Name:	 EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_FOREIGN_CASUALTY
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_FOREIGN_CASUALTY Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		06/13/2016	 Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_POLICY_FOREIGN_CASUALTY];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_POLICY_FOREIGN_CASUALTY]
        (
			PLCY_NBR,	 
			SUBID,
			DRAGON_OBJECT_ID,
			USER_SESSION_ID,
			TRANSACTION_ID,
			TIMESTAMP,
			PRIMARY_COUNTRY,
			FGL_IND,
			FVWC_IND,
			CA_IND,
			ADD_IND,
			FGL_GEN_AGG_LMT,
			FGL_PROD_COMPOPS_AGG_LMT,
			FGL_EACH_OCC_LMT,
			FGL_PERS_ADV_INJ_LMT,
			FGL_DMG_PREM_RENTED_LMT,
			FGL_MED_EXPENSE_LMT,
			FGL_EMP_BEN_EACH_EMP_LMT,
			FGL_EMP_BEN_AGG_LMT,
			FGL_EMP_BEN_DED,
			FGL_MAX_AGG_LMT,
			FGL_ADDTL_PREM,
			FGL_TOTAL_PREM,
			CA_AUTO_LIAB_PER_OCC_LMT,
			CA_AUTO_LIAB_AGG_LMT,
			CA_AUTO_MED_PAY_SUBLMT,
			CA_HIRED_AUTO_PHYS_DAM_LMT,
			CA_HIRED_AUTO_PHYS_DAM_DED,
			CA_EXPOSURE_BASE,
			CA_EXPOSURE,
			CA_EXPOSURE_RATE,
			CA_EXPOSURE_PREM,
			CA_ADDTL_PREM,
			CA_TOTAL_PREM,
			FVWC_BOD_INJ_ACC_LMT,
			FVWC_BOD_INJ_DIS_LMT,
			FVWC_BOD_INJ_DIS_EE_LMT,
			FVWC_REPAT_EE_LMT,
			FVWC_MED_EVAC_EE_LMT,
			FVWC_REPAT_MED_AGG_LMT,
			FVWC_MARITIME_EMPL_LMT,
			FVWC_NUM_TRIPS,
			FVWC_NUM_EES_TRIP,
			FVWC_TRIP_RATE,
			FVWC_TRIP_PREM,
			--FVWC_MARITIME_EMP_TYPE,
			--FVWC_MARITIME_PAYROLL,
			--FVWC_MARITIME_RATE,
			FVWC_MARITIME_PREM,
			FVWC_ADDTL_PREM,
			FVWC_TOTAL_PREM,
			ADD_NONOCC_LMT,
			ADD_NONOCC_SPOUSE,
			ADD_NONOCC_CHILD,
			ADD_NONOCC_MED_LMT,
			ADD_NONOCC_MED_SPOUSE,
			ADD_NONOCC_MED_CHILD,
			ADD_NONOCC_AGG_LMT,
			ADD_OCC_LMT,
			ADD_OCC_SPOUSE,
			ADD_OCC_CHILD,
			ADD_OCC_MED_LMT,
			ADD_OCC_MED_SPOUSE,
			ADD_OCC_MED_CHILD,
			ADD_OCC_AGG_LMT,
			ADD_ED_SRV_LMT,
			ADD_ED_SRV_MED_LMT,
			ADD_ED_SRV_AGG_LMT,
			ADD_NUM_TRIPS,
			ADD_AVG_DAYS_TRIP,
			ADD_NUM_EES_TRIP,
			ADD_NUM_SPOUSE_TRIP,
			ADD_NUM_CHILD_TRIP,
			ADD_ED_SRV_NUM_TRIPS,
			ADD_ED_SRV_AVG_DAY_TRIP,
			ADD_ED_SRV_NUM_STUD_CHAP,
			ADD_TOTAL_PREM,
			COVERAGE_WAIVER,
			DBA_TYPE,
			INTERIM_ADJS_PREMIUM
   
		)
		SELECT 
			att_plcy.PLCY_NBR,
			st.SUBID,
			st.DRAGON_OBJECT_ID,
			st.USER_SESSION_ID,
			st.TRANSACTION_ID,
			st.TIMESTAMP,
			st.PRIMARY_COUNTRY,
			st.FGL_IND,
			st.FVWC_IND,
			st.CA_IND,
			st.ADD_IND,
			st.FGL_GEN_AGG_LMT,
			st.FGL_PROD_COMPOPS_AGG_LMT,
			st.FGL_EACH_OCC_LMT,
			st.FGL_PERS_ADV_INJ_LMT,
			st.FGL_DMG_PREM_RENTED_LMT,
			st.FGL_MED_EXPENSE_LMT,
			st.FGL_EMP_BEN_EACH_EMP_LMT,
			st.FGL_EMP_BEN_AGG_LMT,
			st.FGL_EMP_BEN_DED,
			st.FGL_MAX_AGG_LMT,
			st.FGL_ADDTL_PREM,
			st.FGL_TOTAL_PREM,
			st.CA_AUTO_LIAB_PER_OCC_LMT,
			st.CA_AUTO_LIAB_AGG_LMT,
			st.CA_AUTO_MED_PAY_SUBLMT,
			st.CA_HIRED_AUTO_PHYS_DAM_LMT,
			st.CA_HIRED_AUTO_PHYS_DAM_DED,
			st.CA_EXPOSURE_BASE,
			st.CA_EXPOSURE,
			st.CA_EXPOSURE_RATE,
			st.CA_EXPOSURE_PREM,
			st.CA_ADDTL_PREM,
			st.CA_TOTAL_PREM,
			st.FVWC_BOD_INJ_ACC_LMT,
			st.FVWC_BOD_INJ_DIS_LMT,
			st.FVWC_BOD_INJ_DIS_EE_LMT,
			st.FVWC_REPAT_EE_LMT,
			st.FVWC_MED_EVAC_EE_LMT,
			st.FVWC_REPAT_MED_AGG_LMT,
			st.FVWC_MARITIME_EMPL_LMT,
			st.FVWC_NUM_TRIPS,
			st.FVWC_NUM_EES_TRIP,
			st.FVWC_TRIP_RATE,
			st.FVWC_TRIP_PREM,
			--st.FVWC_MARITIME_EMP_TYPE,
			--st.FVWC_MARITIME_PAYROLL,
			--st.FVWC_MARITIME_RATE,
			st.FVWC_MARITIME_PREM,
			st.FVWC_ADDTL_PREM,
			st.FVWC_TOTAL_PREM,
			st.ADD_NONOCC_LMT,
			st.ADD_NONOCC_SPOUSE,
			st.ADD_NONOCC_CHILD,
			st.ADD_NONOCC_MED_LMT,
			st.ADD_NONOCC_MED_SPOUSE,
			st.ADD_NONOCC_MED_CHILD,
			st.ADD_NONOCC_AGG_LMT,
			st.ADD_OCC_LMT,
			st.ADD_OCC_SPOUSE,
			st.ADD_OCC_CHILD,
			st.ADD_OCC_MED_LMT,
			st.ADD_OCC_MED_SPOUSE,
			st.ADD_OCC_MED_CHILD,
			st.ADD_OCC_AGG_LMT,
			st.ADD_ED_SRV_LMT,
			st.ADD_ED_SRV_MED_LMT,
			st.ADD_ED_SRV_AGG_LMT,
			st.ADD_NUM_TRIPS,
			st.ADD_AVG_DAYS_TRIP,
			st.ADD_NUM_EES_TRIP,
			st.ADD_NUM_SPOUSE_TRIP,
			st.ADD_NUM_CHILD_TRIP,
			st.ADD_ED_SRV_NUM_TRIPS,
			st.ADD_ED_SRV_AVG_DAY_TRIP,
			st.ADD_ED_SRV_NUM_STUD_CHAP,
			st.ADD_TOTAL_PREM,
			st.COVERAGE_WAIVER,
			st.DBA_TYPE,
			st.INTERIM_ADJS_PREMIUM

		  FROM [AW_SRC].[darwin].[DW_POLICY_FOREIGN_CASUALTY] as st
		  LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
			ON att_plcy.DR_SUBMISSIONID = st.SUBID
			AND att_plcy.END_DATE = '12/31/9999'

			WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
								FROM  [AW_SRC].[darwin].DW_POLICY_FOREIGN_CASUALTY y
								WHERE st.SUBID = y.SUBID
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
     


