-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_SHORT_LINE_RR

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_SHORT_LINE_RR
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_SHORT_LINE_RR
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_SHORT_LINE_RR Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/14/2015	 Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_SHORT_LINE_RR];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_SHORT_LINE_RR]
		   (		
			[PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[TRANSACTION_ID]
			   ,[USER_SESSION_ID]
			   ,[TIMESTAMP]
			   ,[POLICYNUMBER]
			   ,[EFFECTIVEDATE]
			   ,[EXPIRATIONDATE]
			   ,[RETRO_DATE]
			   ,[CARRIER]
			   ,[PREMIUM]
			   ,[BROKER_COMMISSION_PCT]
			   ,[BROKER_COMMISSION_AMOUNT]
			   ,[RCSI_FEE_PCT]
			   ,[RCSI_FEE_AMOUNT]
			   ,[CURRENT_YEAR_GROSS_REVENUES]
			   ,[EACH_OCCURRENCE_LIMIT]
			   ,[GENERAL_AGG_LIMIT]
			   ,[PROD_COMP_AGG_LIMIT]
			   ,[PERSONAL_INJURY_LIMIT]
			   ,[FIRE_DAMAGE_LIMIT]
			   ,[PUNITIVE_DAMAGES_LIMIT]
			   ,[SIR]
			   ,[SUBPRIMARYEXCESS]
			   ,[PRIORPENDINGLITIGATIONDATE]
			   ,[YEARS_PRIOR_ACT_COVERAGE]
			   ,[TYPE_OF_OPERATIONS]
			   ,[CURRENT_YR_PAYROLL]
			   ,[TOTAL_MILES_CONT_TRACK]
			   ,[BILL_OF_LADING_CVG]
			   ,[FOREIGN_ROLLING_STOCK_CVG]
			   ,[HIRED_NON_OWNED_AUTO]
			   ,[SCHEDULE_RATING]
			   ,[STATE_SURCHARGES]
			   ,[SURPLUS_LINES_TAX]
			   ,[SURPLUS_LINES_FEES]
			   ,[SURPLUS_LINES_AGNCY_INDIVIDUAL]
			   ,[SURPLUS_LINES_AGNCY]
			   ,[SURPLUS_LINES_ADDRESS_1]
			   ,[SURPLUS_LINES_ADDRESS_2]
			   ,[SURPLUS_LINES_CITY]
			   ,[SURPLUS_LINES_STATE]
			   ,[SURPLUS_LINES_ZIP]
			   ,[SURPLUS_LINES_LICENSE_NUMBER]
			   ,[SURPLUS_LINES_NJ_TRX_NUMBER]
			   ,[SURPLUS_LINES_NH_EMP_ID_NUMBER]
			   ,[OPTIONALENDORSEMENT1]
			   ,[OPTIONALENDORSEMENT2]
			   ,[OPTIONALENDORSEMENT3]
			   ,[OPTIONALENDORSEMENT4]
			   ,[OPTIONALENDORSEMENT5]
			   ,[OPTIONALENDORSEMENT6]
			   ,[OPTIONALENDORSEMENT7]
			   ,[OPTIONALENDORSEMENT8]
			   ,[OPTIONALENDORSEMENT9]
			   ,[OPTIONALENDORSEMENT10]
			   ,[ENDREASON]
			   ,[CANCEL_TYPE]
			   ,[ENDORSEMENTCANCELLATIONDATE]
			   ,[PREMIUM_BASIS]
			   ,[RATE]
			   ,[TRANSACTION_EFF_DATE]
			)

		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
			, st.[EMPIRE_SUBID] AS SUBID
			, st.[DRAGON_OBJECT_ID]
			, st.[TRANSACTION_ID]
			, st.[USER_SESSION_ID]
			, st.[TIMESTAMP]     
			, st.[POLICYNUMBER]
			, st.[EFFECTIVEDATE]
			, st.[EXPIRATIONDATE]
			, st.[RETRO_DATE]
			, st.[CARRIER]
			, st.[PREMIUM]
			, st.[BROKER_COMMISSION_PCT]
			, st.[BROKER_COMMISSION_AMOUNT]
			, st.[RCSI_FEE_PCT]
			, st.[RCSI_FEE_AMOUNT]
			, st.[CURRENT_YEAR_GROSS_REVENUES]
			, st.[EACH_OCCURRENCE_LIMIT]
			, st.[GENERAL_AGG_LIMIT]
			, st.[PROD_COMP_AGG_LIMIT]
			, st.[PERSONAL_INJURY_LIMIT]
			, st.[FIRE_DAMAGE_LIMIT]
			, st.[PUNITIVE_DAMAGES_LIMIT]
			, st.[SIR]
			, st.[SUBPRIMARYEXCESS]
			, st.[PRIORPENDINGLITIGATIONDATE]
			, st.[YEARS_PRIOR_ACT_COVERAGE]
			, st.[TYPE_OF_OPERATIONS]
			, st.[CURRENT_YR_PAYROLL]
			, st.[TOTAL_MILES_CONT_TRACK]
			, st.[BILL_OF_LADING_CVG]
			, st.[FOREIGN_ROLLING_STOCK_CVG]
			, st.[HIRED_NON_OWNED_AUTO]
			, st.[SCHEDULE_RATING]
			, st.[STATE_SURCHARGES]
			, st.[SURPLUS_LINES_TAX]
			, st.[SURPLUS_LINES_FEES]
			, st.[SURPLUS_LINES_AGNCY_INDIVIDUAL]
			, st.[SURPLUS_LINES_AGNCY]
			, st.[SURPLUS_LINES_ADDRESS_1]
			, st.[SURPLUS_LINES_ADDRESS_2]
			, st.[SURPLUS_LINES_CITY]
			, st.[SURPLUS_LINES_STATE]
			, st.[SURPLUS_LINES_ZIP]
			, st.[SURPLUS_LINES_LICENSE_NUMBER]
			, st.[SURPLUS_LINES_NJ_TRX_NUMBER]
			, st.[SURPLUS_LINES_NH_EMP_ID_NUMBER]
			, st.[OPTIONALENDORSEMENT1]
			, st.[OPTIONALENDORSEMENT2]
			, st.[OPTIONALENDORSEMENT3]
			, st.[OPTIONALENDORSEMENT4]
			, st.[OPTIONALENDORSEMENT5]
			, st.[OPTIONALENDORSEMENT6]
			, st.[OPTIONALENDORSEMENT7]
			, st.[OPTIONALENDORSEMENT8]
			, st.[OPTIONALENDORSEMENT9]
			, st.[OPTIONALENDORSEMENT10]
			, st.[ENDREASON]
			, st.[CANCEL_TYPE]
			, st.[ENDORSEMENTCANCELLATIONDATE]
			, st.[PREMIUM_BASIS]
			, st.[RATE]
			, st.[TRANSACTION_EFF_DATE]

		FROM [AW_SRC].[darwin].[DW_POLICY_SHORT_LINE_RR] as st

			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.EMPIRE_SUBID
				AND att_plcy.END_DATE = '12/31/9999'
		WHERE att_plcy.PLCY_NBR IS NOT NULL ;  

		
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
     
