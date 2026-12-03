-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_RATING_SMEEO

    
CREATE PROCEDURE [dbo].[usp_load_LOOKUP_RATING_SMEEO]
     AS
     
/************************************************************************************************************************************

**		Name:	 EDW_PREPROD.dbo.usp_load_LOOKUP_RATING_SMEEO
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_RATING_SMEEO Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		05/12/2016	 Edwin I		 Initial version.  
**                               Created as individual stored procedure for Policy Lookup tables in EDW_PREPROD.
**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all.

**		12/20/2016	Edwin I.		AWAC_SHARE_PCT column added
**		05/09/2017	Tom Pickrell	Add 6 new factor columns
      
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
     
			TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_RATING_SMEEO];	
			INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_RATING_SMEEO]
					   ([PLCY_NBR]
					   ,[SUBID]
					   ,[POLICY_QUOTE_ID]
					   ,[DRAGON_OBJECT_ID]
					   ,[USER_SESSION_ID]
					   ,[TRANSACTION_ID]
					   ,[TIMESTAMP]
					   ,[STATUS]
					   ,[EXCHANGE_RATE]
					   ,[APPLICANT_TYPE]
					   ,[NEW_BUSINESS_RUNOFF]
					   ,[BROKERAGE_TYPE]
					   ,[TOTAL_FEES_COMPLETED]
					   ,[TOTAL_FEES_CURRENT_YEAR]
					   ,[TOTAL_FEES_PRIOR]
					   ,[FEES_FOR_CURRENT_YEAR_UK]
					   ,[FEES_FOR_CURRENT_YEAR_USA]
					   ,[FEES_FOR_CURRENT_YEAR_OTHER]
					   ,[ESTIMATED_FEES_UK]
					   ,[ESTIMATED_FEES_USA]
					   ,[ESTIMATED_FEES_OTHER]
					   ,[PRIOR_YEAR_FEES]
					   ,[PRIOR_2_YEAR_FEES]
					   ,[CLASS_OF_BUSINESS]
					   ,[PROFESSIONAL_ACTIVITY]
					   ,[CLIENT_TYPE]
					   ,[NOTIONAL_FEE_ADJUSTMENT]
					   ,[DEFENSE_TYPE]
					   ,[COMP_FOR_ATTENDANCE]
					   ,[COMP_FOR_ATTE_PER_P]
					   ,[COMP_FOR_ATTE_PER_E]
					   ,[LOSS_OF_DOCS]
					   ,[SUB_CONSULTANTS]
					   ,[CRIMINAL_PROCEEDINGS]
					   ,[CONST_DESIGN_TOTAL_L]
					   ,[CONST_DESIGN_EACH_CLAIM]
					   ,[ASBESTOS]
					   ,[MOULD]
					   ,[POLLUTION]
					   ,[YEAR_OF_ESTABLISHMENTT]
					   ,[NUMBER_OF_YEARS_OF_CLAIMS_FREE]
					   ,[PRINCIPLALS_YEARS_OF_E]
					   ,[AVERAGE_CONTRACT_SIZE]
					   ,[PRIOR_ACTS]
					   ,[OTHER_UNDERWRITER_ADJUSTMENT]
					   ,[AWAC_SHARE]
					   ,[STRUCTURE]
					   ,[LIMIT_TYPE]
					   ,[LIMIT]
					   ,[RETENTION]
					   ,[ATTACHMENT]
					   ,[BROKERAGE]
					   ,[PREMIUM_CURRENT]
					   ,[PREMIUM_OVERRIDE]
					   ,[CURRENCY]
					   ,[JURISDICTIONAL_LIMITS]
					   ,[GEOGRAPHICAL_LIMITS]
					   ,[AWAC_SHARE_PCT]
					   ,[NUMBER_OF_YRS_CLAIMS_FREE_FCTR]
					   ,[PRINCIPALS_YRS_EXPERIENCE_FCTR]
					   ,[PRIOR_ACTS_FCTR]
					   ,[DEFENSE_TYPE_FCTR]
					   ,[PRO_RATA_ADJ_FCTR]
					   ,[PRO_RATA_FCTR]
					   
					   )
					SELECT	
						att_plcy.PLCY_NBR as PLCY_NBR
						, st.[SMEEO_SUBID] AS SUBID
						, st.[POLICY_QUOTE_ID]
						, st.[DRAGON_OBJECT_ID]
						, st.[USER_SESSION_ID]
						, st.[TRANSACTION_ID]
						, st.[TIMESTAMP]
						, st.[STATUS]
						, st.[EXCHANGE_RATE]
						, st.[APPLICANT_TYPE]
						, st.[NEW_BUSINESS_RUNOFF]
						, st.[BROKERAGE_TYPE]
						, st.[TOTAL_FEES_COMPLETED]
						, st.[TOTAL_FEES_CURRENT_YEAR]
						, st.[TOTAL_FEES_PRIOR]
						, st.[FEES_FOR_CURRENT_YEAR_UK]
						, st.[FEES_FOR_CURRENT_YEAR_USA]
						, st.[FEES_FOR_CURRENT_YEAR_OTHER]
						, st.[ESTIMATED_FEES_UK]
						, st.[ESTIMATED_FEES_USA]
						, st.[ESTIMATED_FEES_OTHER]
						, st.[PRIOR_YEAR_FEES]
						, st.[PRIOR_2_YEAR_FEES]
						, st.[CLASS_OF_BUSINESS]
						, st.[PROFESSIONAL_ACTIVITY]
						, st.[CLIENT_TYPE]
						, st.[NOTIONAL_FEE_ADJUSTMENT]
						, st.[DEFENSE_TYPE]
						, st.[COMP_FOR_ATTENDANCE]
						, st.[COMP_FOR_ATTE_PER_P]
						, st.[COMP_FOR_ATTE_PER_E]
						, st.[LOSS_OF_DOCS]
						, st.[SUB_CONSULTANTS]
						, st.[CRIMINAL_PROCEEDINGS]
						, st.[CONST_DESIGN_TOTAL_L]
						, st.[CONST_DESIGN_EACH_CLAIM]
						, st.[ASBESTOS]
						, st.[MOULD]
						, st.[POLLUTION]
						, st.[YEAR_OF_ESTABLISHMENTT]
						, st.[NUMBER_OF_YEARS_OF_CLAIMS_FREE]
						, st.[PRINCIPLALS_YEARS_OF_E]
						, st.[AVERAGE_CONTRACT_SIZE]
						, st.[PRIOR_ACTS]
						, st.[OTHER_UNDERWRITER_ADJUSTMENT]
						, st.[AWAC_SHARE]
						, st.[STRUCTURE]
						, st.[LIMIT_TYPE]
						, st.[LIMIT]
						, st.[RETENTION]
						, st.[ATTACHMENT]
						, st.[BROKERAGE]
						, st.[PREMIUM_CURRENT]
						, st.[PREMIUM_OVERRIDE]
						, st.[CURRENCY]
						, st.[JURISDICTIONAL_LIMITS]
						, st.[GEOGRAPHICAL_LIMITS]
						, st.AWAC_SHARE_PCT
						, st.NUMBER_OF_YRS_CLAIMS_FREE_FCTR
						, st.PRINCIPALS_YRS_EXPERIENCE_FCTR
						, st.PRIOR_ACTS_FCTR
						, st.DEFENSE_TYPE_FCTR
						, st.PRO_RATA_ADJ_FCTR
						, st.PRO_RATA_FCTR

					FROM [AW_SRC].[darwin].[DW_RATING_SMEEO] AS st
					LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
							ON att_plcy.DR_SUBMISSIONID = st.SMEEO_SUBID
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
     
