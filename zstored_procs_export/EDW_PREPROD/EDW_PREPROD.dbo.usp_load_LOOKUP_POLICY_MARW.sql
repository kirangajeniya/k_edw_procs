-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MARW

     
CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MARW
AS
     
/************************************************************************************************************************************

**		Name:	 EDW_PREPROD.dbo.usp_load_LOOKUP_POLICY_MARW
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_MARW Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/01/2015	 Edwin I		 Initial version.  
**                               Created individual stored procedure for Policy Lookup tables in EDW_PREPROD.
**                               Procedure in EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others executes all.
**		01/15/2016   Edwin I.	Added two new columns (EBITDA, MULTIPLE_OF_EBITDA)  to source and destination select script
**		01/13/2017   Tom P.		Added PRIVATE_EQUITY_FIRM & PRIVATE_EQUITY_FIRM_NAME columns
**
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MARW];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MARW]
			 (
			    [PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[USER_SESSION_ID]
			   ,[TRANSACTION_ID]
			   ,[TIMESTAMP]
			   ,[EXP_DATE_GEN_WARRANTIES]
			   ,[EXP_DATE_SELL_WARRANTIES]
			   ,[EXP_DATE_TAX_WARRANTIES]
			   ,[EXP_DATE_TAX_COVENANT]
			   ,[TARGET]
			   ,[TRANSACTION_VALUE]
			   ,[TRANSACTION_STRUCTURE]
			   ,[TOTAL_ASSETS_TARGET]
			   ,[TOTAL_REVENUE_TARGET]
			   ,[TYPE_OF_ORG_TARGET]
			   ,[LEVEL_OF_COVERAGE]
			   ,[LIMIT_OF_LIABILITY]
			   ,[RETENTION]
			   ,[EXCESS_LOL]
			   ,[EXCESS_RETENTION]
			   ,[SIGN_DATE]
			   ,[CLOSE_DATE]
			   ,[DEAL_TYPE]
			   ,[TRANSACTION]
			   ,[BUYER]
			   ,[SELLER]
			   ,[DESC_OF_DEAL]
			   ,[RAT_FOR_INSURANCE]
			   ,[DROP_DOWN_RETENTION]
			   ,[DDR_PERIOD_OF_TIME]
			   ,[BUYER_TOT_ASSETS]
			   ,[BUYER_TOT_REV]
			   ,[BUYER_TYPE_OF_ORG]
			   ,[SELLER_TOT_ASSETS]
			   ,[SELLER_TOT_REV]
			   ,[SELLER_TYPE_OF_ORG]
			   ,[EXP_DATE_OTHER_WARRANTIES]
			   ,[INSURED_OBLIGATION]
			   ,[EBITDA]
			   ,[MULTIPLE_OF_EBITDA]
			   ,PRIVATE_EQUITY_FIRM
			   ,PRIVATE_EQUITY_FIRM_NAME
			)
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
			  , st.[SUBID]
			  , st.[DRAGON_OBJECT_ID]
			  , st.[USER_SESSION_ID]
			  , st.[TRANSACTION_ID]
			  , st.[TIMESTAMP]
			  , st.[EXP_DATE_GEN_WARRANTIES]
			  , st.[EXP_DATE_SELL_WARRANTIES]
			  , st.[EXP_DATE_TAX_WARRANTIES]
			  , st.[EXP_DATE_TAX_COVENANT]
			  , st.[TARGET]
			  , st.[TRANSACTION_VALUE]
			  , st.[TRANSACTION_STRUCTURE]
			  , st.[TOTAL_ASSETS_TARGET]
			  , st.[TOTAL_REVENUE_TARGET]
			  , st.[TYPE_OF_ORG_TARGET]
			  , st.[LEVEL_OF_COVERAGE]
			  , st.[LIMIT_OF_LIABILITY]
			  , st.[RETENTION]
			  , st.[EXCESS_LOL]
			  , st.[EXCESS_RETENTION]
			  , st.[SIGN_DATE]
			  , st.[CLOSE_DATE]
			  , st.[DEAL_TYPE]
			  , st.[TRANSACTION]
			  , st.[BUYER]
			  , st.[SELLER]
			  , st.[DESC_OF_DEAL]
			  , st.[RAT_FOR_INSURANCE]
			  , st.[DROP_DOWN_RETENTION]
			  , st.[DDR_PERIOD_OF_TIME]
			  , st.[BUYER_TOT_ASSETS]
			  , st.[BUYER_TOT_REV]
			  , st.[BUYER_TYPE_OF_ORG]
			  , st.[SELLER_TOT_ASSETS]
			  , st.[SELLER_TOT_REV]
			  , st.[SELLER_TYPE_OF_ORG]
			  , st.[EXP_DATE_OTHER_WARRANTIES]
			  , st.[INSURED_OBLIGATION]
			  , st.[EBITDA]
			  , st.[MULTIPLE_OF_EBITDA]
			  , st.PRIVATE_EQUITY_FIRM
			  , st.PRIVATE_EQUITY_FIRM_NAME
 
		FROM AW_SRC.darwin.DW_POLICY_MARW st

				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.SUBID AND att_plcy.END_DATE = '12/31/9999'

		WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
									FROM  [AW_SRC].[darwin].[DW_POLICY_MARW] y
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
     
