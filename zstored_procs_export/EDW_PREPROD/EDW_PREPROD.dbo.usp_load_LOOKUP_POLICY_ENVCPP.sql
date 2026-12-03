-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_ENVCPP

     
CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_ENVCPP
AS
     
      /***************************************************************************************************
     	**		Name:	dbo.usp_load_LOOKUP_POLICY_ENVCPP
     	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_ENVCPP.
     	**
     	**		Date:	      Author:            Description:
     	**		----------	-----------------  ---------------------------------------
     	**		06/23/2015	Edwin I		 		Initial version.  Separated each table load out of
     	**                                   		EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
     	**                                   		into individual stored procs in EDW_PREPROD.
     	**		01/05/2022	Sonal Pathak		SD-139150 Add new FASTTRAK column to load
     	**		04/14/2022	Sonal Pathak		SD-186751 Add new POLLUTION_PREMIUM and PROFESSIONAL_PREMIUM columns to load
      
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
     
		TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_ENVCPP;

		INSERT INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_ENVCPP
		(
		    [PLCY_NBR]
		   ,[SUBID]
		   ,[DRAGON_OBJECT_ID]
		   ,[USER_SESSION_ID]
		   ,[TRANSACTION_ID]
		   ,[TIMESTAMP]
		   ,[POLICY_AGG]
		   ,[PL_LIMIT]
		   ,[PL_AGG]
		   ,[PD_LIMIT]
		   ,[PD_AGG]
		   ,[MITIGATION_LIMIT]
		   ,[MITIGATION_AGG]
		   ,[CPLL_LIMIT]
		   ,[CPLL_AGG]
		   ,[COPL_LIMIT]
		   ,[COPL_AGG]
		   ,[TIME_ELEMENT_LIMIT]
		   ,[TIME_ELEMENT_AGG]
		   ,[PD_RETENTION]
		   ,[MITIGATION_RETENTION]
		   ,[EACH_POLLUTION_RETENTION]
		   ,[OCC_EACH_POLLUTION_RETENTION]
		   ,[DEFENSE_SUBLIMIT]
		   ,[HPL_LIMIT]
		   ,[HPL_DED]
		   ,[HPL_BUSS_INT_LIMIT]
		   ,[HPL_BUSS_INT_DED]
		   ,[PROJECT_OR_PRACTICE]
		   ,[PRIMARY_CLASS_OF_BUSINESS]
		   ,[PL_RETENTION]
		   ,[SIR_OR_DEDUCTIBLE]
		   ,[ATTACHMENT_POINT]
		   ,[UNDERLYING_LIMIT_EACH_CLAIM]
		   ,[UNDERLYING_POLICY_AGGREGATE]
		   ,[PRIMARY_UNDERLYING_RETENTION]
		   ,[EXCESS_INDIVIDUAL_LIMIT]
		   ,[EXCESS_AGGREGATE_LIMIT]
		   ,[TOTAL_LIMITS_PURCHASED]
		   ,[SUBJ_TO_AUDIT]
		   ,[EXPOSURE_BASIS]
		   ,[EXPOSURE_AMT]
		   ,[PRIMARY_UL_RET_COMTS]
		   ,[EACH_CLAIM_LIM_COMTS]
		   ,[EXCESS_AGG_LIM_COMTS]
		   ,[FASTTRAK]
		   ,[POLLUTION_PREMIUM]
		   ,[PROFESSIONAL_PREMIUM]

		)
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR  
			, st.[SUBID]
			, st.[DRAGON_OBJECT_ID]
			, st.[USER_SESSION_ID]
			, st.[TRANSACTION_ID]
			, st.[TIMESTAMP]
			, st.[POLICY_AGG]
			, st.[PL_LIMIT]
			, st.[PL_AGG]
			, st.[PD_LIMIT]
			, st.[PD_AGG]
			, st.[MITIGATION_LIMIT]
			, st.[MITIGATION_AGG]
			, st.[CPLL_LIMIT]
			, st.[CPLL_AGG]
			, st.[COPL_LIMIT]
			, st.[COPL_AGG]
			, st.[TIME_ELEMENT_LIMIT]
			, st.[TIME_ELEMENT_AGG]
			, st.[PD_RETENTION]
			, st.[MITIGATION_RETENTION]
			, st.[EACH_POLLUTION_RETENTION]
			, st.[OCC_EACH_POLLUTION_RETENTION]
			, st.[DEFENSE_SUBLIMIT]
			, st.[HPL_LIMIT]
			, st.[HPL_DED]
			, st.[HPL_BUSS_INT_LIMIT]
			, st.[HPL_BUSS_INT_DED]
			, st.[PROJECT_OR_PRACTICE]
			, st.[PRIMARY_CLASS_OF_BUSINESS]
			, st.[PL_RETENTION]
			, st.[SIR_OR_DEDUCTIBLE]
			, st.[ATTACHMENT_POINT]
			, st.[UNDERLYING_LIMIT_EACH_CLAIM]
			, st.[UNDERLYING_POLICY_AGGREGATE]
			, st.[PRIMARY_UNDERLYING_RETENTION]
			, st.[EXCESS_INDIVIDUAL_LIMIT]
			, st.[EXCESS_AGGREGATE_LIMIT]
			, st.[TOTAL_LIMITS_PURCHASED]
			, st.[SUBJ_TO_AUDIT]
			, st.[EXPOSURE_BASIS]
			, st.[EXPOSURE_AMT]
			, st.[PRIMARY_UL_RET_COMTS]
			, st.[EACH_CLAIM_LIM_COMTS]
			, st.[EXCESS_AGG_LIM_COMTS]
			, st.[FASTTRAK]
		    , st.[POLLUTION_PREMIUM]
		    , st.[PROFESSIONAL_PREMIUM]
			
		FROM [AW_SRC].[darwin].[DW_POLICY_ENVCPP] as st
		LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
			ON att_plcy.DR_SUBMISSIONID = st.[SUBID]
			AND att_plcy.END_DATE = '12/31/9999'
		WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.TRANSACTION_ID, 0))
								FROM  [AW_SRC].[darwin].[DW_POLICY_ENVCPP] y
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
     
