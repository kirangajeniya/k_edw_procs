-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_RATING_SMEPKG

    
CREATE PROCEDURE [dbo].[usp_load_LOOKUP_RATING_SMEPKG]
     AS
     
/************************************************************************************************************************************

**		Name:	 EDW_PREPROD.dbo.usp_load_LOOKUP_RATING_SMEPKG
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_RATING_SMEPKG Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		05/12/2016	 Edwin I		 Initial version.  
**                               Created as individual stored procedure for Policy Lookup tables in EDW_PREPROD.
**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all.

**		12/20/2016	 Edwin I.	 AWAC_SHARE_PCT, AWAC_SHARE columns added
**		03/06/2017	 Robert Mc Gonigle	 Added DEG_CONCERN_QUAL_FCTR column.
**                                   AccuRev 3359, INC0356968, CCB #8289.	  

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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_RATING_SMEPKG];           	
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_RATING_SMEPKG]
			  ([PLCY_NBR]
			   ,[SUBID]
			   ,[POLICY_QUOTE_ID]
			   ,[DRAGON_OBJECT_ID]
			   ,[USER_SESSION_ID]
			   ,[TRANSACTION_ID]
			   ,[TIMESTAMP]
			   ,[STATUS]
			   ,[ACCOUNT_NAME]
			   ,[UNDERWRITER]
			   ,[EFFECTIVE_DATE]
			   ,[EXPIRATION_DATE]
			   ,[PRODUCER]
			   ,[PRODUCER_CELL]
			   ,[PRODUCER_PHONE]
			   ,[PRODUCER_FAX]
			   ,[PRODUCER_EMAIL]
			   ,[NAICS]
			   ,[COMMISSION_PCT]
			   ,[CURRYR_END_DATE]
			   ,[CURRYR_CASH]
			   ,[CURRYR_ACCTS_REC]
			   ,[CURRYR_INVENTORIES]
			   ,[CURRYR_TOT_CURR_ASSETS]
			   ,[CURRYR_GOODWILL]
			   ,[CURRYR_TOT_ASSETS]
			   ,[CURRYR_PORTION_LT_DEBT]
			   ,[CURRYR_TOT_CURR_LIAB]
			   ,[CURRYR_LT_DEBT]
			   ,[CURRYR_TOT_LIAB]
			   ,[CURRYR_RET_EARNINGS]
			   ,[CURRYR_EQUITY]
			   ,[PRIORYR_END_DATE]
			   ,[PRIORYR_CASH]
			   ,[PRIORYR_ACCTS_REC]
			   ,[PRIORYR_INVENTORIES]
			   ,[PRIORYR_TOT_CURR_ASSETS]
			   ,[PRIORYR_GOODWILL]
			   ,[PRIORYR_TOT_ASSETS]
			   ,[PRIORYR_PORTION_LT_DEBT]
			   ,[PRIORYR_TOT_CURR_LIAB]
			   ,[PRIORYR_LT_DEBT]
			   ,[PRIORYR_TOT_LIAB]
			   ,[PRIORYR_RET_EARNINGS]
			   ,[PRIORYR_EQUITY]
			   ,[PRIORYR_TOT_REV]
			   ,[CURRYR_TOT_REV]
			   ,[CURRYR_COST_OF_SALES]
			   ,[CURRYR_SGA]
			   ,[CURRYR_OPER_INCOME_LOSS]
			   ,[CURRYR_INTEREST_EXP]
			   ,[CURRYR_NET_INCOME_LOSS]
			   ,[CURRYR_OPER_CASH_FLOW]
			   ,[PRIORYR_COST_OF_SALES]
			   ,[PRIORYR_SGA]
			   ,[PRIORYR_OPER_INCOME_LOSS]
			   ,[PRIORYR_INTEREST_EXP]
			   ,[PRIORYR_NET_INCOME_LOSS]
			   ,[PRIORYR_OPER_CASH_FLOW]
			   ,[FINANCIAL_COMMENTS]
			   ,[LT_DEBT_YR_ENDING]
			   ,[DEBT]
			   ,[DEBT_ANALYSIS]
			   ,[YEARS_OF_ESTAB]
			   ,[YEARS_IN_BUS]
			   ,[BUSINESS_DESC]
			   ,[ESTATE_AGENT]
			   ,[MERGERS_ACQSN_PAST24]
			   ,[FUTURE_PLANS_ACQSN]
			   ,[BKRPTY_REORG]
			   ,[EMPL_LAYOFF_RETIRE_PROGRAMS]
			   ,[EMPL_LAYOFF_RETIRE_DT]
			   ,[EMPL_LAYOFF_RETIRE_EMPL_BF]
			   ,[EMPL_LAYOFF_RETIRE_EMPL_NUMBER]
			   ,[ANNUAL_PCT_TURNOVER_RATE_YEAR1]
			   ,[ANNUAL_PCT_TURNOVER_RATE_PCT1]
			   ,[ANNUAL_PCT_TURNOVER_RATE_YEAR2]
			   ,[ANNUAL_PCT_TURNOVER_RATE_PCT2]
			   ,[ANNUAL_PCT_TURNOVER_RATE_YEAR3]
			   ,[ANNUAL_PCT_TURNOVER_RATE_PCT3]
			   ,[CANCELLED_OR_NON_RENEW]
			   ,[CLAIMS_MADE_YN]
			   ,[CLAIMS_MADE_DATE]
			   ,[CLAIMS_MADE_DESC]
			   ,[CLAIMS_MADE_CLAIMANT]
			   ,[CLAIMS_MADE_LOSS_TYPE]
			   ,[CLAIMS_MADE_NUMBER]
			   ,[CLAIMS_MADE_TOT_AMT]
			   ,[KNOWLEDGE_POT_CLAIM_YN]
			   ,[DISC_PER_1YR_PCT]
			   ,[DISC_PER_2YR_PCT]
			   ,[DISC_PER_3YR_PCT]
			   ,[DISC_PER_4YR_PCT]
			   ,[DISC_PER_5YR_PCT]
			   ,[DISC_PER_6YR_PCT]
			   ,[DEG_CONCERN_QUAL]
			   ,[DEG_CONCERN_BALSHEET]
			   ,[YEARS_IN_BUS_TEXT]
			   ,[YEARS_IN_BUS_FCTR]
			   ,[ANY_MERGERS_YN]
			   ,[DO_EPL_PTL_CLL_PROD_FCTR]
			   ,[ED_PROD_FCTR]
			   ,[ANY_BKRPTY_TEXT]
			   ,[ANY_BKRPTY_FCTR]
			   ,[ANY_EMPL_LAYOFFS_YN]
			   ,[DO_EPL_PTL_CC_RET_FCTR]
			   ,[DO_RET_FCTR]
			   ,[DO_NAICS_FCTR]
			   ,[EPL_NAICS_FCTR]
			   ,[PTL_NAICS_FCTR]
			   ,[ED_NAICS_FCTR]
			   ,[CLL_NAICS_FCTR]
			   ,[EXP_PER_CLAIM_LMT_DO]
			   ,[EXP_PER_CLAIM_RET_DO]
			   ,[EXP_PER_CLAIM_LMT_EPL]
			   ,[EXP_PER_CLAIM_RET_EPL]
			   ,[EXP_PER_CLAIM_LMT_PTL]
			   ,[EXP_PER_CLAIM_RET_PTL]
			   ,[EXP_PER_CLAIM_LMT_CLL]
			   ,[EXP_PER_CLAIM_RET_CLL]
			   ,[EXP_PER_CLAIM_LMT_ED]
			   ,[EXP_PER_CLAIM_RET_ED]
			   ,[EXP_PER_CLAIM_LMT_KR]
			   ,[EXP_PER_CLAIM_RET_KR]
			   ,[DEFENSE_TYPE]
			   ,[SHARED_OR_SEPARATE]
			   ,[PRIMARY_OR_EXCESS]
			   ,[ADMITTED_OR_SURPLUS]
			   ,[COVERAGE_DO_IND]
			   ,[COVERAGE_EPL_IND]
			   ,[COVERAGE_PTL_IND]
			   ,[COVERAGE_CLL_IND]
			   ,[COVERAGE_ED_IND]
			   ,[COVERAGE_KRE_IND]
			   ,[AWAC_SHARE_PCT]
			   ,[AWAC_SHARE]
         ,DEG_CONCERN_QUAL_FCTR
			   )	
		SELECT 
				att_plcy.PLCY_NBR as PLCY_NBR 
				  , st.[SMEPKG_SUBID] AS SUBID
				  , st.[POLICY_QUOTE_ID]
				  , st.[DRAGON_OBJECT_ID]
				  , st.[USER_SESSION_ID]
				  , st.[TRANSACTION_ID]      
				  , st.[TIMESTAMP]
				  , st.[STATUS]
				  , st.[ACCOUNT_NAME]
				  , st.[UNDERWRITER]
				  , st.[EFFECTIVE_DATE]
				  , st.[EXPIRATION_DATE]
				  , st.[PRODUCER]
				  , st.[PRODUCER_CELL]
				  , st.[PRODUCER_PHONE]
				  , st.[PRODUCER_FAX]
				  , st.[PRODUCER_EMAIL]
				  , st.[NAICS]
				  , st.[COMMISSION_PCT]
				  , st.[CURRYR_END_DATE]
				  , st.[CURRYR_CASH]
				  , st.[CURRYR_ACCTS_REC]
				  , st.[CURRYR_INVENTORIES]
				  , st.[CURRYR_TOT_CURR_ASSETS]
				  , st.[CURRYR_GOODWILL]
				  , st.[CURRYR_TOT_ASSETS]
				  , st.[CURRYR_PORTION_LT_DEBT]
				  , st.[CURRYR_TOT_CURR_LIAB]
				  , st.[CURRYR_LT_DEBT]
				  , st.[CURRYR_TOT_LIAB]
				  , st.[CURRYR_RET_EARNINGS]
				  , st.[CURRYR_EQUITY]
				  , st.[PRIORYR_END_DATE]
				  , st.[PRIORYR_CASH]
				  , st.[PRIORYR_ACCTS_REC]
				  , st.[PRIORYR_INVENTORIES]
				  , st.[PRIORYR_TOT_CURR_ASSETS]
				  , st.[PRIORYR_GOODWILL]
				  , st.[PRIORYR_TOT_ASSETS]
				  , st.[PRIORYR_PORTION_LT_DEBT]
				  , st.[PRIORYR_TOT_CURR_LIAB]
				  , st.[PRIORYR_LT_DEBT]
				  , st.[PRIORYR_TOT_LIAB]
				  , st.[PRIORYR_RET_EARNINGS]
				  , st.[PRIORYR_EQUITY]
				  , st.[PRIORYR_TOT_REV]
				  , st.[CURRYR_TOT_REV]
				  , st.[CURRYR_COST_OF_SALES]
				  , st.[CURRYR_SGA]
				  , st.[CURRYR_OPER_INCOME_LOSS]
				  , st.[CURRYR_INTEREST_EXP]
				  , st.[CURRYR_NET_INCOME_LOSS]
				  , st.[CURRYR_OPER_CASH_FLOW]
				  , st.[PRIORYR_COST_OF_SALES]
				  , st.[PRIORYR_SGA]
				  , st.[PRIORYR_OPER_INCOME_LOSS]
				  , st.[PRIORYR_INTEREST_EXP]
				  , st.[PRIORYR_NET_INCOME_LOSS]
				  , st.[PRIORYR_OPER_CASH_FLOW]
				  , st.[FINANCIAL_COMMENTS]
				  , st.[LT_DEBT_YR_ENDING]
				  , st.[DEBT]
				  , st.[DEBT_ANALYSIS]
				  , st.[YEARS_OF_ESTAB]
				  , st.[YEARS_IN_BUS]
				  , st.[BUSINESS_DESC]
				  , st.[ESTATE_AGENT]
				  , st.[MERGERS_ACQSN_PAST24]
				  , st.[FUTURE_PLANS_ACQSN]
				  , st.[BKRPTY_REORG]
				  , st.[EMPL_LAYOFF_RETIRE_PROGRAMS]
				  , st.[EMPL_LAYOFF_RETIRE_DT]
				  , st.[EMPL_LAYOFF_RETIRE_EMPL_BF]
				  , st.[EMPL_LAYOFF_RETIRE_EMPL_NUMBER]
				  , st.[ANNUAL_PCT_TURNOVER_RATE_YEAR1]
				  , st.[ANNUAL_PCT_TURNOVER_RATE_PCT1]
				  , st.[ANNUAL_PCT_TURNOVER_RATE_YEAR2]
				  , st.[ANNUAL_PCT_TURNOVER_RATE_PCT2]
				  , st.[ANNUAL_PCT_TURNOVER_RATE_YEAR3]
				  , st.[ANNUAL_PCT_TURNOVER_RATE_PCT3]
				  , st.[CANCELLED_OR_NON_RENEW]
				  , st.[CLAIMS_MADE_YN]
				  , st.[CLAIMS_MADE_DATE]
				  , st.[CLAIMS_MADE_DESC]
				  , st.[CLAIMS_MADE_CLAIMANT]
				  , st.[CLAIMS_MADE_LOSS_TYPE]
				  , st.[CLAIMS_MADE_NUMBER]
				  , st.[CLAIMS_MADE_TOT_AMT]
				  , st.[KNOWLEDGE_POT_CLAIM_YN]
				  , st.[DISC_PER_1YR_PCT]
				  , st.[DISC_PER_2YR_PCT]
				  , st.[DISC_PER_3YR_PCT]
				  , st.[DISC_PER_4YR_PCT]
				  , st.[DISC_PER_5YR_PCT]
				  , st.[DISC_PER_6YR_PCT]
				  , st.[DEG_CONCERN_QUAL]
				  , st.[DEG_CONCERN_BALSHEET]
				  , st.[YEARS_IN_BUS_TEXT]
				  , st.[YEARS_IN_BUS_FCTR]
				  , st.[ANY_MERGERS_YN]
				  , st.[DO_EPL_PTL_CLL_PROD_FCTR]
				  , st.[ED_PROD_FCTR]
				  , st.[ANY_BKRPTY_TEXT]
				  , st.[ANY_BKRPTY_FCTR]
				  , st.[ANY_EMPL_LAYOFFS_YN]
				  , st.[DO_EPL_PTL_CC_RET_FCTR]
				  , st.[DO_RET_FCTR]
				  , st.[DO_NAICS_FCTR]
				  , st.[EPL_NAICS_FCTR]
				  , st.[PTL_NAICS_FCTR]
				  , st.[ED_NAICS_FCTR]
				  , st.[CLL_NAICS_FCTR]
				  , st.[EXP_PER_CLAIM_LMT_DO]
				  , st.[EXP_PER_CLAIM_RET_DO]
				  , st.[EXP_PER_CLAIM_LMT_EPL]
				  , st.[EXP_PER_CLAIM_RET_EPL]
				  , st.[EXP_PER_CLAIM_LMT_PTL]
				  , st.[EXP_PER_CLAIM_RET_PTL]
				  , st.[EXP_PER_CLAIM_LMT_CLL]
				  , st.[EXP_PER_CLAIM_RET_CLL]
				  , st.[EXP_PER_CLAIM_LMT_ED]
				  , st.[EXP_PER_CLAIM_RET_ED]
				  , st.[EXP_PER_CLAIM_LMT_KR]
				  , st.[EXP_PER_CLAIM_RET_KR]
				  , st.[DEFENSE_TYPE]
				  , st.[SHARED_OR_SEPARATE]
				  , st.[PRIMARY_OR_EXCESS]
				  , st.[ADMITTED_OR_SURPLUS]
				  , st.[COVERAGE_DO_IND]
				  , st.[COVERAGE_EPL_IND]
				  , st.[COVERAGE_PTL_IND]
				  , st.[COVERAGE_CLL_IND]
				  , st.[COVERAGE_ED_IND]
				  , st.[COVERAGE_KRE_IND]
				  , st.[AWAC_SHARE_PCT]
				  , st.[AWAC_SHARE]
          , st.DEG_CONCERN_QUAL_FCTR
		FROM	[AW_SRC].[darwin].[DW_RATING_SMEPKG]  as st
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

