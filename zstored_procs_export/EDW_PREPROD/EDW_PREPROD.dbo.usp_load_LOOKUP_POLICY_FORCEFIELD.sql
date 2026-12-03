-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_FORCEFIELD

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_FORCEFIELD
     AS
     
      /***************************************************************************************************
     	**		Name:	dbo.usp_load_LOOKUP_POLICY_FORCEFIELD
     	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_FORCEFIELD.
     	**
     	**		Date:	      Author:            Description:
     	**		----------	-----------------  ---------------------------------------
     	**		06/24/2015	Edwin I		 Initial version.  Separated each table load out of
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
     
				TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_FORCEFIELD];
				INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_FORCEFIELD]
					(
					[PLCY_NBR]
					,[SUBID]
					,[DRAGON_OBJECT_ID]
					,[USER_SESSION_ID]
					,[TRANSACTION_ID]
					,[TIMESTAMP]
					,[LIMIT1]
					,[LIMIT2]
					,[LIMIT3]
					,[LIMIT4]
					,[LIMIT5]
					,[LIMIT6]
					,[LIMIT7]
					,[LIMIT8]
					,[LIMIT9]
					,[LIMIT10]
					,[LIMIT11]
					,[LIMIT12]
					,[LIMIT13]
					,[LIMIT14]
					,[LIMIT15]
					,[LIMIT16]
					,[LIMIT17]
					,[LIMIT18]
					,[LIMIT19]
					,[LIMIT20]
					,[LIMIT21]
					,[LIMIT22]
					,[LIMIT23]
					,[LIMIT24]
					,[LIMIT25]
					,[LIMIT26]
					,[LIMIT27]
					,[LIMIT28]
					,[LIMIT29]
					,[LIMIT30]
					,[LIMIT31]
					,[LIMIT32]
					,[LIMIT33]
					,[LIMIT34]
					,[LIMIT35]
					,[LIMIT36]
					,[DED1]
					,[DED2]
					,[DED3]
					,[DED4]
					,[DED5]
					,[DED6]
					,[DED7]
					,[DED8]
					,[DED9]
					,[DED10]
					,[DED11]
					,[DED12]
					,[DED13]
					,[DED14]
					,[DED15]
					,[DED16]
					,[DED17]
					,[DO_PURCHASED]
					,[EPL_PURCHASED]
					,[FID_PURCHASED]
					,[EL_PURCHASED]
					,[CRIME_PURCHASED]
					,[KR_PURCHASED]
					,[ASSETS]
					,[REVENUE]
					,[FTE]
					,[PLAN_PARTICIPANTS]
					,[PLAN_ASSETS]
					,[KR_PREMIUM]
					,[CRIME_A_PREMIUM]
					,[CRIME_B_PREMIUM]
					,[CRIME_C_PREMIUM]
					,[CRIME_D_PREMIUM]
					,[CRIME_E_PREMIUM]
					,[CRIME_F_PREMIUM]
					,[CRIME_G_PREMIUM]
					,[CRIME_H_PREMIUM]
					,[CRIME_TOTAL_PREMIUM]
					,[FID_PREMIUM]
					,[EPL_PREMIUM]
					,[DO_PREMIUM]
					,[DO_DEDICATED_PREMIUM]
					,[EL_PREMIUM]
					,[LIMIT37]
					,[LIMIT38]
					,[LIMIT39]
					,[LIMIT40]
					,[LIMIT41]
					,[LIMIT42]
					,[LIMIT43]
					,[LIMIT44]
					,[DED18]
					,[DED19]
					,[DED20]
					,[TOTAL_NUM_EMPLOYEES]
					,[CLASS_OF_BUSINESS]
					,[TYPE_OF_ORGANIZATION]
					,[COINSURANCE]
					,[TOTAL_NUM_LAWYERS]
					,[EXCESS_FOLLOW_PREMIUM]
					,[EXCESS_FOLLOW_LIMIT]
					)
				SELECT 
					att_plcy.PLCY_NBR as PLCY_NBR
					, st.[SUBID]
					, st.[DRAGON_OBJECT_ID]
					, st.[USER_SESSION_ID]
					, st.[TRANSACTION_ID]
					, st.[TIMESTAMP]
					, st.[LIMIT1]
					, st.[LIMIT2]
					, st.[LIMIT3]
					, st.[LIMIT4]
					, st.[LIMIT5]
					, st.[LIMIT6]
					, st.[LIMIT7]
					, st.[LIMIT8]
					, st.[LIMIT9]
					, st.[LIMIT10]
					, st.[LIMIT11]
					, st.[LIMIT12]
					, st.[LIMIT13]
					, st.[LIMIT14]
					, st.[LIMIT15]
					, st.[LIMIT16]
					, st.[LIMIT17]
					, st.[LIMIT18]
					, st.[LIMIT19]
					, st.[LIMIT20]
					, st.[LIMIT21]
					, st.[LIMIT22]
					, st.[LIMIT23]
					, st.[LIMIT24]
					, st.[LIMIT25]
					, st.[LIMIT26]
					, st.[LIMIT27]
					, st.[LIMIT28]
					, st.[LIMIT29]
					, st.[LIMIT30]
					, st.[LIMIT31]
					, st.[LIMIT32]
					, st.[LIMIT33]
					, st.[LIMIT34]
					, st.[LIMIT35]
					, st.[LIMIT36]
					, st.[DED1]
					, st.[DED2]
					, st.[DED3]
					, st.[DED4]
					, st.[DED5]
					, st.[DED6]
					, st.[DED7]
					, st.[DED8]
					, st.[DED9]
					, st.[DED10]
					, st.[DED11]
					, st.[DED12]
					, st.[DED13]
					, st.[DED14]
					, st.[DED15]
					, st.[DED16]
					, st.[DED17]
					, st.[DO_PURCHASED]
					, st.[EPL_PURCHASED]
					, st.[FID_PURCHASED]
					, st.[EL_PURCHASED]
					, st.[CRIME_PURCHASED]
					, st.[KR_PURCHASED]
					, st.[ASSETS]
					, st.[REVENUE]
					, st.[FTE]
					, st.[PLAN_PARTICIPANTS]
					, st.[PLAN_ASSETS]
					, st.[KR_PREMIUM]
					, st.[CRIME_A_PREMIUM]
					, st.[CRIME_B_PREMIUM]
					, st.[CRIME_C_PREMIUM]
					, st.[CRIME_D_PREMIUM]
					, st.[CRIME_E_PREMIUM]
					, st.[CRIME_F_PREMIUM]
					, st.[CRIME_G_PREMIUM]
					, st.[CRIME_H_PREMIUM]
					, st.[CRIME_TOTAL_PREMIUM]
					, st.[FID_PREMIUM]
					, st.[EPL_PREMIUM]
					, st.[DO_PREMIUM]
					, st.[DO_DEDICATED_PREMIUM]
					, st.[EL_PREMIUM]
					, st.[LIMIT37]
					, st.[LIMIT38]
					, st.[LIMIT39]
					, st.[LIMIT40]
					, st.[LIMIT41]
					, st.[LIMIT42]
					, st.[LIMIT43]
					, st.[LIMIT44]
					, st.[DED18]
					, st.[DED19]
					, st.[DED20]
					, st.[TOTAL_NUM_EMPLOYEES]
					, st.[CLASS_OF_BUSINESS]
					, st.[TYPE_OF_ORGANIZATION]
					, st.[COINSURANCE]
					, st.[TOTAL_NUM_LAWYERS]
	  				, st.[EXCESS_FOLLOW_PREMIUM]
					, st.[EXCESS_FOLLOW_LIMIT]

				FROM	[AW_SRC].[darwin].[DW_POLICY_FORCEFIELD] as st
 							LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy ON att_plcy.DR_SUBMISSIONID = st.SUBID AND att_plcy.END_DATE = '12/31/9999'
				WHERE   st.transaction_id = ( 
											SELECT	MAX(ISNULL(y.TRANSACTION_ID, 0))
											FROM	[AW_SRC].[darwin].[DW_POLICY_FORCEFIELD] y
											WHERE	st.SUBID = y.SUBID
											)
				AND		att_plcy.PLCY_NBR IS NOT NULL ;

     
     
                             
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
     
