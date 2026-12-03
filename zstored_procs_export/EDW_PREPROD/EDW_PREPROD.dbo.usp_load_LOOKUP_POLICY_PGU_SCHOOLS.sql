-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_PGU_SCHOOLS

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_PGU_SCHOOLS
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_POLICY_PGU_SCHOOLS
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_PGU_SCHOOLS Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		07/16/2015	 Edwin I		 Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PGU_SCHOOLS];	

		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_PGU_SCHOOLS]
		    (	
				[PLCY_NBR]
			   ,[SUBID]
			   ,[TRANSACTION_ID]
			   ,[USER_SESSION_ID]
			   ,[TIMESTAMP]
			   ,[ENROLLMENT]
			   ,[SCHOOLDISTRICTPOPULATION]
			   ,[MINIMUMPREMIUM]
			   ,[EMPLOYEES]
			   ,[TEACHINGFACULTY]
			   ,[NONPROFESSIONAL]
			   ,[ADMINISTRATION]
			   ,[COUNSELORSPSYCHOLOGISTS]
			   ,[OTHER1]
			   ,[PERCLAIMLIMIT]
			   ,[AGGREGATELIMIT]
			   ,[DEDUCTIBLE]
			   ,[EPLDEDUCTIBLE]
			   ,[BASERATE]
			   ,[RATEPERSTDT]
			   ,[BASEPREMIUM]
			   ,[TYPEOFSCHOOL]
			   ,[RURALLOADFCTR]
			   ,[URBANLOADFCTR]
			   ,[VOTECHLOADFCTR]
			   ,[TWOYRPRIVATELOADFCTR]
			   ,[SUBURBANLOADFCTR]
			   ,[PRIVATELOADFCTR]
			   ,[COMMCOLL2YRLOADFCTR]
			   ,[FOURYRPRIVATELOADFCTR]
			   ,[TTLLOADFCTR]
			   ,[EPLCONTROLS]
			   ,[SELECTIONCONTROLS]
			   ,[POLICIESPROCEDURES]
			   ,[HIGHSTDTTEACHERRATIO]
			   ,[GOODFISCALPOSITION]
			   ,[LARGEPREMIUM]
			   ,[SINGLELARGELOSS]
			   ,[FINANCIALCHARACTERISTICS]
			   ,[ENVIRONMENT]
			   ,[OTHER2]
			   ,[EPLIACTIONS]
			   ,[EXPERIENCE]
			   ,[TTLSCHEDULEFCTR]
			   ,[P_AND_EFCTR]
			   ,[FIDUCIARYFCTR]
			   ,[CRCENDORSFCTR]
			   ,[DEDUCTIBLEFCTR]
			   ,[LOADFCTR]
			   ,[INCNONMONETARYFCTR]
			   ,[RETRODATEFCTR]
			   ,[ALLOTHERFCTRS]
			   ,[INCREASEDAGGREGATE]
			   ,[TTLFCTR]
			   ,[SEXUALABUSECHRGFCTR]
			   ,[SEXUALABUSECHRGSUBTTL]
			   ,[BACKWAGESCHRGFCTR]
			   ,[BACKWAGESCHRGSUBTTL]
			   ,[ADDPRSNLINJRYCHRGFCTR]
			   ,[ADDPRSNLINJRYCHRGSUBTTL]
			   ,[TTLUNDERLYINGPREMIUM]
			   ,[TWOMILLYRFCTR1]
			   ,[TWOMILLYRPREM1]
			   ,[TWOMILLYRFCTR2]
			   ,[TWOMILLYRPREM2]
			   ,[FOURMILLYRFCTR]
			   ,[FOURMILLYRPREM]
			   ,[FIVEMILLYRFCTR]
			   ,[FIVEMILLYRPREM]
			   ,[TERRORISM]
			   ,[PRORATAFCTR]
			   ,[FINALPREMIUM]
			   ,[ENDORSEMENTS]
			   ,[ACTS_OF_VIOLENCE_IND_LIMIT]
			   ,[ACTS_OF_VIOLENCE_AGG_LIMIT]
			   ,[ACTS_OF_VIOLENCE_RETENTION]
			   ,[ACTS_OF_VIOLENCE_PREMIUM]
			   ,[EPL_PREMIUM]
			   ,[AUTO_RENEW_FLAG]
			   ,[NAME_OF_POOL]
			)
		SELECT 
			att_plcy.PLCY_NBR as PLCY_NBR
		      , st.[PGU_SCHOOLS_SUBID] as SUBID
		      , st.[TRANSACTION_ID]
		      , st.[USER_SESSION_ID]
		      , st.[TIMESTAMP]
		      , st.[ENROLLMENT]
		      , st.[SCHOOLDISTRICTPOPULATION]
		      , st.[MINIMUMPREMIUM]
		      , st.[EMPLOYEES]
		      , st.[TEACHINGFACULTY]
		      , st.[NONPROFESSIONAL]
		      , st.[ADMINISTRATION]
		      , st.[COUNSELORSPSYCHOLOGISTS]
		      , st.[OTHER1]
		      , st.[PERCLAIMLIMIT]
		      , st.[AGGREGATELIMIT]
		      , st.[DEDUCTIBLE]
		      , st.[EPLDEDUCTIBLE]
		      , st.[BASERATE]
		      , st.[RATEPERSTDT]
		      , st.[BASEPREMIUM]
		      , st.[TYPEOFSCHOOL]
		      , st.[RURALLOADFCTR]
		      , st.[URBANLOADFCTR]
		      , st.[VOTECHLOADFCTR]
		      , st.[TWOYRPRIVATELOADFCTR]
		      , st.[SUBURBANLOADFCTR]
		      , st.[PRIVATELOADFCTR]
		      , st.[COMMCOLL2YRLOADFCTR]
		      , st.[FOURYRPRIVATELOADFCTR]
		      , st.[TTLLOADFCTR]
		      , st.[EPLCONTROLS]
		      , st.[SELECTIONCONTROLS]
		      , st.[POLICIESPROCEDURES]
		      , st.[HIGHSTDTTEACHERRATIO]
		      , st.[GOODFISCALPOSITION]
		      , st.[LARGEPREMIUM]
		      , st.[SINGLELARGELOSS]
		      , st.[FINANCIALCHARACTERISTICS]
		      , st.[ENVIRONMENT]
		      , st.[OTHER2]
		      , st.[EPLIACTIONS]
		      , st.[EXPERIENCE]
		      , st.[TTLSCHEDULEFCTR]
		      , st.[P_AND_EFCTR]
		      , st.[FIDUCIARYFCTR]
		      , st.[CRCENDORSFCTR]
		      , st.[DEDUCTIBLEFCTR]
		      , st.[LOADFCTR]
		      , st.[INCNONMONETARYFCTR]
		      , st.[RETRODATEFCTR]
		      , st.[ALLOTHERFCTRS]
		      , st.[INCREASEDAGGREGATE]
		      , st.[TTLFCTR]
		      , st.[SEXUALABUSECHRGFCTR]
		      , st.[SEXUALABUSECHRGSUBTTL]
		      , st.[BACKWAGESCHRGFCTR]
		      , st.[BACKWAGESCHRGSUBTTL]
		      , st.[ADDPRSNLINJRYCHRGFCTR]
		      , st.[ADDPRSNLINJRYCHRGSUBTTL]
		      , st.[TTLUNDERLYINGPREMIUM]
		      , st.[TWOMILLYRFCTR1]
		      , st.[TWOMILLYRPREM1]
		      , st.[TWOMILLYRFCTR2]
		      , st.[TWOMILLYRPREM2]
		      , st.[FOURMILLYRFCTR]
		      , st.[FOURMILLYRPREM]
		      , st.[FIVEMILLYRFCTR]
		      , st.[FIVEMILLYRPREM]
		      , st.[TERRORISM]
		      , st.[PRORATAFCTR]
		      , st.[FINALPREMIUM]
		      , st.[ENDORSEMENTS]
		      , st.[ACTS_OF_VIOLENCE_IND_LIMIT]
		      , st.[ACTS_OF_VIOLENCE_AGG_LIMIT]
		      , st.[ACTS_OF_VIOLENCE_RETENTION]
		      , st.[ACTS_OF_VIOLENCE_PREMIUM]
		      , st.[EPL_PREMIUM]
		      , st.[AUTO_RENEW_FLAG]
		      , st.[NAME_OF_POOL]

		FROM [AW_SRC].[darwin].[DW_POLICY_PGU_SCHOOLS] as st

			LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
			ON att_plcy.DR_SUBMISSIONID = st.PGU_SCHOOLS_SUBID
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
     
