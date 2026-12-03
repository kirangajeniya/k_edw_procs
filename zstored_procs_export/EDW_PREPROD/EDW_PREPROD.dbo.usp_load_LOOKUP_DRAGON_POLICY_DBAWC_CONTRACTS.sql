-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_DRAGON_POLICY_DBAWC_CONTRACTS

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_DRAGON_POLICY_DBAWC_CONTRACTS
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_DRAGON_POLICY_DBAWC_CONTRACTS
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_DBAWC_CONTRACTS Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		08/23/2019	 CDA		    Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_DBAWC_CONTRACTS];
		
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_DBAWC_CONTRACTS]      
		    (
			 [PLCY_NBR]
			,[SUBID]
			,[DRAGON_OBJECT_ID]
			,[USER_SESSION_ID]
			,[TRANSACTION_ID]
			,[TIMESTAMP]
			,[CONTRACT_NUMBER]
			,[CONTRACT_DURATION]
			,[CONTRACT_TYPE]
			,[CONTRACT_INCEP_DATE]
			,[RATE_DEFINITION]
			,[RATE]
			,[FLAT_PREMIUM]
			,[CITY]
			,[COUNTRY]
			,[MAJOR_CLASS_LIST]
			,[USN_HEAD_COUNT]
			,[USN_REMUNERATION]
			,[TCN_HEAD_COUNT]
			,[TCN_REMUNERATION]
			,[LN_HEAD_COUNT]
			,[LN_REMUNERATION]
			,[ESTIMATED_REMUNERATION]
			,[CALCULATED_PREMIUM]
			,[MIN_EARNED_PREM]
			,[US_EMP_INJURY_BEN]
			,[US_EX_REP_EXP]
			,[US_EMP_LIABILITY]
			,[TCN_EMP_INJURY_BEN]
			,[TCN_EX_REP_EXP]
			,[TCN_EMP_LIABILITY]
			,[LN_EMP_INJURY_BEN]
			,[LN_EX_REP_EXP]
			,[LN_EMP_LIABILITY]
			,[COV_WAIVER_LN]
			,[COV_WAIVER_TCN]
			,[TOTAL_US_REMUNERATION]
			,[TOTAL_TCN_REMUNERATION]
			,[TOTAL_LN_REMUNERATION]
			,[TOTAL_REMUNERATION]
			,[TOTAL_US_HEADCOUNT]
			,[TOTAL_TCN_HEADCOUNT]
			,[TOTAL_LN_HEADCOUNT]
			,[TOTAL_HEADCOUNT]
			,[TOTAL_CAL_PREMIUM]
			,[BODILY_INJURY_ACCID]
			,[BODILY_INJURY_DIS_LIMIT]
			,[BODILY_INJURY_DIS_EMPLOYEE]
			,[EXCESS_REP_LIMIT_LIABILITY]
			,[EXCESS_REP_LIMIT_AGGREGATE]			

		    ) 
		SELECT
			att_plcy.PLCY_NBR as PLCY_NBR
			,st.[SUBID]
			,st.[DRAGON_OBJECT_ID]
			,st.[USER_SESSION_ID]
			,st.[TRANSACTION_ID]
			,st.[TIMESTAMP]
			,st.[CONTRACT_NUMBER]
			,st.[CONTRACT_DURATION]
			,st.[CONTRACT_TYPE]
			,st.[CONTRACT_INCEP_DATE]
			,st.[RATE_DEFINITION]
			,st.[RATE]
			,st.[FLAT_PREMIUM]
			,st.[CITY]
			,st.[COUNTRY]
			,st.[MAJOR_CLASS_LIST]
			,st.[USN_HEAD_COUNT]
			,st.[USN_REMUNERATION]
			,st.[TCN_HEAD_COUNT]
			,st.[TCN_REMUNERATION]
			,st.[LN_HEAD_COUNT]
			,st.[LN_REMUNERATION]
			,st.[ESTIMATED_REMUNERATION]
			,st.[CALCULATED_PREMIUM]
			,st.[MIN_EARNED_PREM]
			,st.[US_EMP_INJURY_BEN]
			,st.[US_EX_REP_EXP]
			,st.[US_EMP_LIABILITY]
			,st.[TCN_EMP_INJURY_BEN]
			,st.[TCN_EX_REP_EXP]
			,st.[TCN_EMP_LIABILITY]
			,st.[LN_EMP_INJURY_BEN]
			,st.[LN_EX_REP_EXP]
			,st.[LN_EMP_LIABILITY]
			,st.[COV_WAIVER_LN]
			,st.[COV_WAIVER_TCN]
			,st.[TOTAL_US_REMUNERATION]
			,st.[TOTAL_TCN_REMUNERATION]
			,st.[TOTAL_LN_REMUNERATION]
			,st.[TOTAL_REMUNERATION]
			,st.[TOTAL_US_HEADCOUNT]
			,st.[TOTAL_TCN_HEADCOUNT]
			,st.[TOTAL_LN_HEADCOUNT]
			,st.[TOTAL_HEADCOUNT]
			,st.[TOTAL_CAL_PREMIUM]
			,st.[BODILY_INJURY_ACCID]
			,st.[BODILY_INJURY_DIS_LIMIT]
			,st.[BODILY_INJURY_DIS_EMPLOYEE]
			,st.[EXCESS_REP_LIMIT_LIABILITY]
			,st.[EXCESS_REP_LIMIT_AGGREGATE]

		      		
		  FROM [AW_SRC].[darwin].[DW_POLICY_DBAWC_CONTRACTS] as st 
		
		LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
			ON att_plcy.DR_SUBMISSIONID = st.SUBID
			AND att_plcy.END_DATE = '12/31/9999'
		WHERE   
			--st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
			--		FROM  [AW_SRC].[darwin].[DW_POLICY_DBAWC_CONTRACTS] y
			--		WHERE st.SUBID = y.SUBID 
			--	) AND
			att_plcy.PLCY_NBR IS NOT NULL ; 
		

		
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
     
