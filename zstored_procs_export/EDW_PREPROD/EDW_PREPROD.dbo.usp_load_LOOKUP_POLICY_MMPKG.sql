-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_MMPKG

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_MMPKG
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_MMPKG
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_MMPKG Table
**
**		Date:	      Author:            Description:
**		----------	-----------------  ---------------------------------------
**		06/29/2015	Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MMPKG];

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_MMPKG]
		      (
			[PLCY_NBR]
			   ,[SUBID]
			   ,[DRAGON_OBJECT_ID]
			   ,[USER_SESSION_ID]
			   ,[TRANSACTION_ID]
			   ,[TIMESTAMP]
			   ,[MED_PREMIUM]
			   ,[PL_IND_LMT]
			   ,[PL_AGG_LMT]
			   ,[PL_IND_RET]
			   ,[GL_BODILY_LMT]
			   ,[GL_PERSONAL_LMT]
			   ,[GL_PRODUCTS_LMT]
			   ,[GL_FIRE_LMT]
			   ,[GL_AGG_LMT]
			   ,[GL_IND_RET]
			   ,[SM_IND_LMT]
			   ,[SM_AGG_LMT]
			   ,[SM_IND_RET]
			   ,[ADDT_DISC_IND_LMT]
			   ,[ADDT_DISC_AGG_LMT]
			   ,[ADDT_DISC_DED]
			   ,[ADDT_LOST_PHYS_LMT]
			   ,[ADDT_LOST_OTHER_LMT]
			   ,[ADDT_LOST_PER_CLM]
			   ,[ADDT_AGG_LMT]
			   ,[ADDT_MED_PAY_IND_LMT]
			   ,[ADDT_MED_PAY_AGG_LMT]
			   ,[OVALL_AGG_LMT]
			   ,[DO_PREMIUM]
			   ,[EPL_PREMIUM]
			   ,[FPL_PREMIUM]
			   ,[MGMT_IND_LMT]
			   ,[MGMT_AGG_LMT]
			   ,[DO_RET]
			   ,[EPL_RET]
			   ,[FPL_RET]
			   ,[PRIV_PREMIUM]
			   ,[PRIV_AGG_LMT]
			   ,[PRIV_NETWORK_LMT]
			   ,[PRIV_FINES]
			   ,[PRIV_BREACH_CONS]
			   ,[PRIV_BREACH_RESP]
			   ,[PRIV_BREACH_RESP_PCT]
			   ,[PRIV_BREACH_RESP_IMP_LMT]
			   ,[PRIV_SUPP_SUBLMT]
			   ,[PRIV_PUBLIC_SUBLMT]
			   ,[PRIV_NOTE_SUBLMT]
			   ,[PRIV_NETWORK_SUBLMT]
			   ,[PRIV_DATA_SUBLMT]
			   ,[PRIV_RET1]
			   ,[PRIV_RET2]
			   ,[PRIV_RET3]
			   ,[MED_ORG_TYPE]
			   ,[MED_TREATY_ALLC]
			   ,[MED_TOT_REV]
			   ,[MED_BED_EQUI]
			   ,[MED_EXP_RATING]
			   ,[MED_PREMIUM_MAN]
			   ,[MED_SCHL_CRDB]
			   ,[MGMT_TOT_REV]
			   ,[MGMT_TOT_ASSETS]
			   ,[MGMT_FT_EMP]
			   ,[MGMT_PT_EMP]
			   ,[MGMT_PLAN_PART]
			   ,[MGMT_PLAN_ASSETS]
			   ,[PRIV_PERS_ID_RCD]
			)
			SELECT 
				att_plcy.PLCY_NBR as PLCY_NBR 
				 , st.[SUBID]
				 , st.[DRAGON_OBJECT_ID]
				 , st.[USER_SESSION_ID]
				 , st.[TRANSACTION_ID]
				 , st.[TIMESTAMP]
				 , st.[MED_PREMIUM]
				 , st.[PL_IND_LMT]
				 , st.[PL_AGG_LMT]
				 , st.[PL_IND_RET]
				 , st.[GL_BODILY_LMT]
				 , st.[GL_PERSONAL_LMT]
				 , st.[GL_PRODUCTS_LMT]
				 , st.[GL_FIRE_LMT]
				 , st.[GL_AGG_LMT]
				 , st.[GL_IND_RET]
				 , st.[SM_IND_LMT]
				 , st.[SM_AGG_LMT]
				 , st.[SM_IND_RET]
				 , st.[ADDT_DISC_IND_LMT]
				 , st.[ADDT_DISC_AGG_LMT]
				 , st.[ADDT_DISC_DED]
				 , st.[ADDT_LOST_PHYS_LMT]
				 , st.[ADDT_LOST_OTHER_LMT]
				 , st.[ADDT_LOST_PER_CLM]
				 , st.[ADDT_AGG_LMT]
				 , st.[ADDT_MED_PAY_IND_LMT]
				 , st.[ADDT_MED_PAY_AGG_LMT]
				 , st.[OVALL_AGG_LMT]
				 , st.[DO_PREMIUM]
				 , st.[EPL_PREMIUM]
				 , st.[FPL_PREMIUM]
				 , st.[MGMT_IND_LMT]
				 , st.[MGMT_AGG_LMT]
				 , st.[DO_RET]
				 , st.[EPL_RET]
				 , st.[FPL_RET]
				 , st.[PRIV_PREMIUM]
				 , st.[PRIV_AGG_LMT]
				 , st.[PRIV_NETWORK_LMT]
				 , st.[PRIV_FINES]
				 , st.[PRIV_BREACH_CONS]
				 , st.[PRIV_BREACH_RESP]
				 , st.[PRIV_BREACH_RESP_PCT]
				 , st.[PRIV_BREACH_RESP_IMP_LMT]
				 , st.[PRIV_SUPP_SUBLMT]
				 , st.[PRIV_PUBLIC_SUBLMT]
				 , st.[PRIV_NOTE_SUBLMT]
				 , st.[PRIV_NETWORK_SUBLMT]
				 , st.[PRIV_DATA_SUBLMT]
				 , st.[PRIV_RET1]
				 , st.[PRIV_RET2]
				 , st.[PRIV_RET3]
				 , st.[MED_ORG_TYPE]
				 , st.[MED_TREATY_ALLC]
				 , st.[MED_TOT_REV]
				 , st.[MED_BED_EQUI]
				 , st.[MED_EXP_RATING]
				 , st.[MED_PREMIUM_MAN]
				 , st.[MED_SCHL_CRDB]
				 , st.[MGMT_TOT_REV]
				 , st.[MGMT_TOT_ASSETS]
				 , st.[MGMT_FT_EMP]
				 , st.[MGMT_PT_EMP]
				 , st.[MGMT_PLAN_PART]
				 , st.[MGMT_PLAN_ASSETS]
				 , st.[PRIV_PERS_ID_RCD]

		  FROM [AW_SRC].[darwin].[DW_POLICY_MMPKG] as st

			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
				ON att_plcy.DR_SUBMISSIONID = st.SUBID
					AND att_plcy.END_DATE = '12/31/9999'

			WHERE   st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
						FROM  [AW_SRC].[darwin].[DW_POLICY_MMPKG] y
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
     
