-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MGMTLIAB

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MGMTLIAB
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MGMTLIAB
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_MGMTLIAB Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/01/2015	 Edwin I		 Initial version.  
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
     

		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB];
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MGMTLIAB]
		    (
			    [PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[USER_SESSION_ID]
			   ,[TRANSACTION_ID]
			   ,[TIMESTAMP]
			   ,[POLICY_AGG_LIMIT]
			   ,[DO_LIMIT]
			   ,[EPL_LIMIT]
			   ,[FID_LIMIT]
			   ,[DO_RETENTION_INSAGR_A]
			   ,[DO_RETENTION_INSAGR_B]
			   ,[DO_RETENTION_INSAGR_C]
			   ,[EPL_RETENTION]
			   ,[FID_RETENTION]
			   ,[DO_PURCHASED]
			   ,[EPL_PURCHASED]
			   ,[FID_PURCHASED]
			   ,[ENTITY_PURCHASED]
			   ,[THIRDPARTY_PURCHASED]
			   ,[DO_PREMIUM]
			   ,[EPL_PREMIUM]
			   ,[FID_PREMIUM]
			   ,[LIMITS_SHARED_SEPARATE]
			   ,[LIMITS_SHARED_SAME_EACH_CVG]
			   ,[LIMITS_SHARED_INCL_ALL_CVGS]
			   ,[LIMITS_SHARED_CVGS_TO_INCL]
			   ,[DEDICATED_CVG_PURCHASED]
			   ,[DEDICATED_CVG_LIMIT]
			   ,[DEDICATED_CVG_PREMIUM]
			   ,[DO_LIMIT2]
			   ,[EPL_LIMIT2]
			   ,[FID_LIMIT2]
			   ,[FID_LIMIT3]
			   ,[COMBINED_LIMIT]
			   ,[DO_COMBINED]
			   ,[EPL_COMBINED]
			   ,[FID_COMBINED]
			   ,[DO_RETENTION_INSAGR_D]
			   ,[EPL_RETENTION2]
			   ,[FID_RETENTION2]
			   ,[FID_RETENTION3]
			   ,[FID_RETENTION4]
			   ,[DO_P_AND_P]
			   ,[DO_P_AND_P2]
			   ,[EPL_P_AND_P]
			   ,[EPL_P_AND_P2]
			   ,[FID_P_AND_P]
			   ,[EPL_RETENTION3]
			   ,[EPL_RETENTION4]
			)
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
		      , st.[MGMTLIAB_SUBID] as SUBID
		      , st.[DRAGON_OBJECT_ID]
		      , st.[USER_SESSION_ID]
		      , st.[TRANSACTION_ID]
		      , st.[TIMESTAMP]
		      , st.[POLICY_AGG_LIMIT]
		      , st.[DO_LIMIT]
		      , st.[EPL_LIMIT]
		      , st.[FID_LIMIT]
		      , st.[DO_RETENTION_INSAGR_A]
		      , st.[DO_RETENTION_INSAGR_B]
		      , st.[DO_RETENTION_INSAGR_C]
		      , st.[EPL_RETENTION]
		      , st.[FID_RETENTION]
		      , st.[DO_PURCHASED]
		      , st.[EPL_PURCHASED]
		      , st.[FID_PURCHASED]
		      , st.[ENTITY_PURCHASED]
		      , st.[THIRDPARTY_PURCHASED]
		      , st.[DO_PREMIUM]
		      , st.[EPL_PREMIUM]
		      , st.[FID_PREMIUM]
		      , st.[LIMITS_SHARED_SEPARATE]
		      , st.[LIMITS_SHARED_SAME_EACH_CVG]
		      , st.[LIMITS_SHARED_INCL_ALL_CVGS]
		      , st.[LIMITS_SHARED_CVGS_TO_INCL]
		      , st.[DEDICATED_CVG_PURCHASED]
		      , st.[DEDICATED_CVG_LIMIT]
		      , st.[DEDICATED_CVG_PREMIUM]
		      , st.[DO_LIMIT2]
		      , st.[EPL_LIMIT2]
		      , st.[FID_LIMIT2]
		      , st.[FID_LIMIT3]
		      , st.[COMBINED_LIMIT]
		      , st.[DO_COMBINED]
		      , st.[EPL_COMBINED]
		      , st.[FID_COMBINED]
		      , st.[DO_RETENTION_INSAGR_D]
		      , st.[EPL_RETENTION2]
		      , st.[FID_RETENTION2]
		      , st.[FID_RETENTION3]
		      , st.[FID_RETENTION4]
		      , st.[DO_P_AND_P]
		      , st.[DO_P_AND_P2]
		      , st.[EPL_P_AND_P]
		      , st.[EPL_P_AND_P2]
		      , st.[FID_P_AND_P]
		      , st.[EPL_RETENTION3]
		      , st.[EPL_RETENTION4]

		FROM [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB] as st

				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.MGMTLIAB_SUBID
				AND att_plcy.END_DATE = '12/31/9999'

		WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
							FROM  [AW_SRC].[darwin].[DW_POLICY_MGMTLIAB] y
							WHERE st.MGMTLIAB_SUBID = y.MGMTLIAB_SUBID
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
     
