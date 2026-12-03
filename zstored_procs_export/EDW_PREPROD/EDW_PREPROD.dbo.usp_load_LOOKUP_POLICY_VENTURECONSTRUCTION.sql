-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_VENTURECONSTRUCTION


CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_VENTURECONSTRUCTION
AS

 /***************************************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_POLICY_VENTURECONSTRUCTION
	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_VENTURECONSTRUCTION.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		06/22/2015	Edwin I		 Initial version.  Separated each table load out of
	**                                   		EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   		into individual stored procs in EDW_PREPROD.
 
*************************************************************************************************************/
	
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


	-- LOOKUP_DRAGON_POLICY_VENTURECONSTRUCTION

	TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_VENTURECONSTRUCTION];
	INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_VENTURECONSTRUCTION]
	  (
			   [PLCY_NBR]
			   , [SUBID]
			   , [TIMESTAMP]
			   , [ISSUING_COMPANY]
			   , [PRODUCT_CODE]
			   , [SUBMISSION_ENTERED_DATE]
			   , [POLICY_NO]
			   , [EFFECTIVE_DATE]
			   , [EXPIRATION_DATE]
			   , [POLICY_RETRODATE]
			   , [POLICY_ISSUE_DATE]
			   , [EXPIRING_POLICY_NO]
			   , [INSURED_ID]
			   , [INSURED_NAME]
			   , [INSURED_ADDRESS_1]
			   , [INSURED_ADDRESS_2]
			   , [INSURED_ADDRESS_3]
			   , [INSURED_CITY]
			   , [INSURED_STATE]
			   , [INSURED_ZIP_CODE]
			   , [INSURED_COUNTY]
			   , [TRANSACTION_ID]
			   , [TRANSACTION_EFF_DATE]
			   , [TRANSACTION_PROC_DATE]
			   , [TRANSACTION_CODE]
			   , [VOID_INDICATOR]
			   , [CANCELLATION_TYPE]
			   , [CANCELLATION_DATE]
			   , [ENDORSEMENT_NO]
			   , [ENDORSEMENT_DATE]
			   , [ENDORSEMENT_REASON]
			   , [COVERAGE_LAYER]
			   , [STACKED_OVER_POLICY_NO]
			   , [STACKED_OVER_POLICY_ID]
			   , [ATTACHMENT_POINT]
			   , [PENDING_LITIGATION_IND]
			   , [PRIOR_PENDING_LITIGATON_DATE]
			   , [GROSS_WRITTEN_PREMIUM]
			   , [PA_COMMISSION_PCT]
			   , [PA_COMMISSION_AMT]
			   , [APP_SURCHARGES]
			   , [MISC_TAXES]
			   , [TRANS_PREMIUM]
			   , [GL_OCC_LIMIT]
			   , [DAMAGE_PREM_RENT_LIMIT]
			   , [MED_EXPENSES_LIMIT]
			   , [PERS_AD_INJURY_LIMIT]
			   , [GL_AGG_LIMIT]
			   , [GL_PROD_COMPL_OPS_LIMIT]
			   , [POL_DEDUCTIBLE]
			   , [GL_COOPCONDOSP22]
			   , [GL_LIQUORENDORSEMENT]
			   , [EBL_ENDORSEMENT]
			   , [EBL_EMPLOYEECOUNT]
			   , [EBL_RETRO_DATE]
			   , [EBL_EACH_EMPLOYEE_LIMIT]
			   , [EBL_AGG_LIMIT]
			   , [HIRED_NON_OWNED_INDICATOR]
			   , [HIRED_NON_OWNED_LIMIT]
			   , [HIRED_NON_OWNED_PREMIUM]
			   , [PRODUCER_TYPE]
			   , [NAICS_CODE]
			   , [DEFENSE_TYPE]
			   , [OCCURANCE_CLAIMS_MADE_FLAG]
			   , [PREMIUM_FINANCE]
			   , [AUDITABLE_POLICY]
			   , [SL_TAX_AGENT_NAME]
			   , [SL_TAX_AGENCY]
			   , [ST_TAX_ADDRESS]
			   , [SL_TAX_CITY]
			   , [SL_TAX_STATE]
			   , [SL_TAX_ZIP_CODE]
			   , [SL_LICENSE_NO]
			   , [SL_NJ_TRX_NO]
			   , [SL_NH_EMP_NO]
			   , [UNDERWRITER_FIRST_NAME]
			   , [UNDERWRITER_LAST_NAME]
			   , [BROKER_NAME]
			   , [BROKER_PHONE]
			   , [BROKER_EMAIL]
			   , [BILLING_FREQ]
			   , [GL_PREDOM_RISKSTATE]
			   , [GL_PREDOMCLASSCODE]
			   , [GL_PREDOMSIC]
			   , [ERP_PREM]
			   , [ERP_LENGTH]
			   , [ERP_SUPP_ENDT_IND]
			   , [GL_EXCLUDEPREMISES]
			   , [GL_EXCLUDEPRODUCTS]
			   , [GL_EXCLUDELEAD]
			   , [GL_PREMISESMOD]
			   , [GL_PRODUCTSMOD]
			   , [GL_STATECATEGORY]
			   , [GLRATE_PREMTOTAL_PREM]
			   , [GLRATE_STOPGAP_PREM]
			   , [GLRATE_PRODNETRATE]
			   , [GLRATE_PREMLCM]
			   , [GLRATE_PRODLCM]
			   , [GLRATE_PACKAGEMOD]
			   , [GLRATE_PREMNETRATE]
			   , [GLRATE_PRODTOTAL_PREMIUM]
			   , [MINPREM_LEVEL]
			   , [MINPREM_APPLIED]
			   , [TERRORISM_COV]
			   , [TERRORISM_PREM]
	  )

			SELECT 
				 att_plcy.PLCY_NBR as PLCY_NBR
				 , st.[SUBID]
				  , st.[TIMESTAMP]
				  , st.[ISSUING_COMPANY]
				  , st.[PRODUCT_CODE]
				  , st.[SUBMISSION_ENTERED_DATE]
				  , st.[POLICY_NO]
				  , st.[EFFECTIVE_DATE]
				  , st.[EXPIRATION_DATE]
				  , st.[POLICY_RETRODATE]
				  , st.[POLICY_ISSUE_DATE]
				  , st.[EXPIRING_POLICY_NO]
				  , st.[INSURED_ID]
				  , st.[INSURED_NAME]
				  , st.[INSURED_ADDRESS_1]
				  , st.[INSURED_ADDRESS_2]
				  , st.[INSURED_ADDRESS_3]
				  , st.[INSURED_CITY]
				  , st.[INSURED_STATE]
				  , st.[INSURED_ZIP_CODE]
				  , st.[INSURED_COUNTY]
				  , st.[TRANSACTION_ID]
				  , st.[TRANSACTION_EFF_DATE]
				  , st.[TRANSACTION_PROC_DATE]
				  , st.[TRANSACTION_CODE]
				  , st.[VOID_INDICATOR]
				  , st.[CANCELLATION_TYPE]
				  , st.[CANCELLATION_DATE]
				  , st.[ENDORSEMENT_NO]
				  , st.[ENDORSEMENT_DATE]
				  , st.[ENDORSEMENT_REASON]
				  , st.[COVERAGE_LAYER]
				  , st.[STACKED_OVER_POLICY_NO]
				  , st.[STACKED_OVER_POLICY_ID]
				  , st.[ATTACHMENT_POINT]
				  , st.[PENDING_LITIGATION_IND]
				  , st.[PRIOR_PENDING_LITIGATON_DATE]
				  , st.[GROSS_WRITTEN_PREMIUM]
				  , st.[PA_COMMISSION_PCT]
				  , st.[PA_COMMISSION_AMT]
				  , st.[APP_SURCHARGES]
				  , st.[MISC_TAXES]
				  , st.[TRANS_PREMIUM]
				  , st.[GL_OCC_LIMIT]
				  , st.[DAMAGE_PREM_RENT_LIMIT]
				  , st.[MED_EXPENSES_LIMIT]
				  , st.[PERS_AD_INJURY_LIMIT]
				  , st.[GL_AGG_LIMIT]
				  , st.[GL_PROD_COMPL_OPS_LIMIT]
				  , st.[POL_DEDUCTIBLE]
				  , st.[GL_COOPCONDOSP22]
				  , st.[GL_LIQUORENDORSEMENT]
				  , st.[EBL_ENDORSEMENT]
				  , st.[EBL_EMPLOYEECOUNT]
				  , st.[EBL_RETRO_DATE]
				  , st.[EBL_EACH_EMPLOYEE_LIMIT]
				  , st.[EBL_AGG_LIMIT]
				  , st.[HIRED_NON_OWNED_INDICATOR]
				  , st.[HIRED_NON_OWNED_LIMIT]
				  , st.[HIRED_NON_OWNED_PREMIUM]
				  , st.[PRODUCER_TYPE]
				  , st.[NAICS_CODE]
				  , st.[DEFENSE_TYPE]
				  , st.[OCCURANCE_CLAIMS_MADE_FLAG]
				  , st.[PREMIUM_FINANCE]
				  , st.[AUDITABLE_POLICY]
				  , st.[SL_TAX_AGENT_NAME]
				  , st.[SL_TAX_AGENCY]
				  , st.[ST_TAX_ADDRESS]
				  , st.[SL_TAX_CITY]
				  , st.[SL_TAX_STATE]
				  , st.[SL_TAX_ZIP_CODE]
				  , st.[SL_LICENSE_NO]
				  , st.[SL_NJ_TRX_NO]
				  , st.[SL_NH_EMP_NO]
				  , st.[UNDERWRITER_FIRST_NAME]
				  , st.[UNDERWRITER_LAST_NAME]
				  , st.[BROKER_NAME]
				  , st.[BROKER_PHONE]
				  , st.[BROKER_EMAIL]
				  , st.[BILLING_FREQ]
				  , st.[GL_PREDOM_RISKSTATE]
				  , st.[GL_PREDOMCLASSCODE]
				  , st.[GL_PREDOMSIC]
				  , st.[ERP_PREM]
				  , st.[ERP_LENGTH]
				  , st.[ERP_SUPP_ENDT_IND]
				  , st.[GL_EXCLUDEPREMISES]
				  , st.[GL_EXCLUDEPRODUCTS]
				  , st.[GL_EXCLUDELEAD]
				  , st.[GL_PREMISESMOD]
				  , st.[GL_PRODUCTSMOD]
				  , st.[GL_STATECATEGORY]
				  , st.[GLRATE_PREMTOTAL_PREM]
				  , st.[GLRATE_STOPGAP_PREM]
				  , st.[GLRATE_PRODNETRATE]
				  , st.[GLRATE_PREMLCM]
				  , st.[GLRATE_PRODLCM]
				  , st.[GLRATE_PACKAGEMOD]
				  , st.[GLRATE_PREMNETRATE]
				  , st.[GLRATE_PRODTOTAL_PREMIUM]
				  , st.[MINPREM_LEVEL]
				  , st.[MINPREM_APPLIED]
				  , st.[TERRORISM_COV]
				  , st.[TERRORISM_PREM]

			  FROM [AW_SRC].[darwin].[DW_POLICY_VENTURECONSTRUCTION] as st
				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
						ON att_plcy.DR_SUBMISSIONID = st.[SUBID]
						AND att_plcy.END_DATE = '12/31/9999'
				WHERE   st.transaction_id = ( SELECT     MAX(ISNULL(y.transaction_id, 0))
								FROM  [AW_SRC].[darwin].[DW_POLICY_VENTURECONSTRUCTION] y
								WHERE st.SUBID = y.SUBID
							)
						AND att_plcy.PLCY_NBR IS NOT NULL;

                        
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

