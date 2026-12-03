-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_POLICY_CASUALTY

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_POLICY_CASUALTY
     AS
     
      /***************************************************************************************************
     	**		Name:	[EDW_PREPROD].[dbo].usp_load_LOOKUP_POLICY_CASUALTY

     	**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_POLICY_CASUALTY 
     	**
     	**		Date:	      Author:            Description:
     	**		----------	-----------------  ---------------------------------------
     	**		06/23/2015	Edwin I		 Initial version.  Separated each table load out of
     	**                                   		EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
     	**                                   		into individual stored procs in EDW_PREPROD.
		**		09/22/2015	Edwin I.    7 New columns added to source & Lookup Tables 

		**		02/12/2016	Edwin I.	1 new column (SIR_DEDUCTIBLE_GUARANTEEDCOST) added to Source and Lookup tables
      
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
     
 	  	TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_CASUALTY];
 		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_CASUALTY]
 		      (
 			[PLCY_NBR]
 			     ,[SUBID]
 			     ,[DRAGON_OBJECT_ID]
 			     ,[USER_SESSION_ID]
 			     ,[TIMESTAMP]
 			     ,[LIMIT1]
 			     ,[LIMIT2]
 			     ,[LIMIT3]
 			     ,[LIMIT4]
 			     ,[LIMIT5]
 			     ,[LIMIT6]
 			     ,[ATTACHMENT1]
 			     ,[ATTACHMENT2]
 			     ,[ATTACHMENT3]
 			     ,[ATTACHMENT4]
 			     ,[ATTACHMENT5]
 			     ,[ATTACHMENT6]
 			     ,[PARTOF1]
 			     ,[PARTOF2]
 			     ,[PARTOF3]
 			     ,[PARTOF4]
 			     ,[PARTOF5]
 			     ,[PARTOF6]
 			     ,[BUFFER]
 			     ,[TRANSACTION_ID]
 			     ,[PREMIUM_PREMOPS]
 			     ,[PREMIUM_PRODUCTS]
 			     ,[PREMIUM_AUTO]
 			     ,[PREMIUM_TRIA]
 			     ,[MIN_EARN]
 			     ,[MIN_EARN_PCT]
 			     ,[UMBRELLA]
 			     ,[PRIMARY_LIMIT1]
 			     ,[PRIMARY_LIMIT2]
 			     ,[PRIMARY_LIMIT3]
 			     ,[LIMIT7]
 			     ,[LIMIT8]
 			     ,[LIMIT9]
 			     ,[LIMIT10]
 			     ,[LIMIT11]
 			     ,[DED1]
 			     ,[DED2]
 			     ,[DED3]
 			     ,[DED4]
 			     ,[DED5]
 			     ,[GROSS_SALES]
 			     ,[PREMIUM_POLLUTION]
 			     ,[PREMIUM_OTHER]
 			     ,[DED6]
 			     ,[DED7]
 			     ,[PRIMARY_LIMIT4]
 			     ,[LIMIT12]
 			     ,[POLICY_TYPE]
 			     ,[CONSTRUCTION_TYPE]
				 , FIRE_EXPOSURE_UNIT
				, POLICY_EXPOSURE_UNIT
				, MIDWIVES_EXPOSURE_UNIT
				, E_AND_O_EXPOSURE_UNIT
				, POPULATION_UNIT
				, WRAP_UP_UNIT
				, LARGE_DEDUCTIBLE_PROGRAM
				, SIR_DEDUCTIBLE_GUARANTEEDCOST

 			)
 		   SELECT
 				att_plcy.PLCY_NBR as PLCY_NBR, 
 				   st.[SUBID]
 				, st.[DRAGON_OBJECT_ID]
 				, st.[USER_SESSION_ID]
 				, st.[TIMESTAMP]
 				, st.[LIMIT1]
 				, st.[LIMIT2]
 				, st.[LIMIT3]
 				, st.[LIMIT4]
 				, st.[LIMIT5]
 				, st.[LIMIT6]
 				, st.[ATTACHMENT1]
 				, st.[ATTACHMENT2]
 				, st.[ATTACHMENT3]
 				, st.[ATTACHMENT4]
 				, st.[ATTACHMENT5]
 				, st.[ATTACHMENT6]
 				, st.[PARTOF1]
 				, st.[PARTOF2]
 				, st.[PARTOF3]
 				, st.[PARTOF4]
 				, st.[PARTOF5]
 				, st.[PARTOF6]
 				, st.[BUFFER]
 				, st.[TRANSACTION_ID]
 				, st.[PREMIUM_PREMOPS]
 				, st.[PREMIUM_PRODUCTS]
 				, st.[PREMIUM_AUTO]
 				, st.[PREMIUM_TRIA]
 				, st.[MIN_EARN]
 				, st.[MIN_EARN_PCT]
 				, st.[UMBRELLA]
 				, st.[PRIMARY_LIMIT1]
 				, st.[PRIMARY_LIMIT2]
 				, st.[PRIMARY_LIMIT3]
 				, st.[LIMIT7]
 				, st.[LIMIT8]
 				, st.[LIMIT9]
 				, st.[LIMIT10]
 				, st.[LIMIT11]
 				, st.[DED1]
 				, st.[DED2]
 				, st.[DED3]
 				, st.[DED4]
 				, st.[DED5]
 				, st.[GROSS_SALES]
 				, st.[PREMIUM_POLLUTION]
 				, st.[PREMIUM_OTHER]
 				, st.[DED6]
 				, st.[DED7]
 				, st.[PRIMARY_LIMIT4]
 				, st.[LIMIT12]
 				, st.[POLICY_TYPE]
 				, st.[CONSTRUCTION_TYPE]
				, st.FIRE_EXPOSURE_UNIT
				, st.POLICY_EXPOSURE_UNIT
				, st.MIDWIVES_EXPOSURE_UNIT
				, st.E_AND_O_EXPOSURE_UNIT
				, st.POPULATION_UNIT
				, st.WRAP_UP_UNIT
				, st.LARGE_DEDUCTIBLE_PROGRAM
				, st.SIR_DEDUCTIBLE_GUARANTEEDCOST
 
 			FROM [AW_SRC].[darwin].[DW_POLICY_CASUALTY] as st
 				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
 						ON att_plcy.DR_SUBMISSIONID = st.[SUBID]
 						AND att_plcy.END_DATE = '12/31/9999'
 				
 			WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.TRANSACTION_ID, 0))
 											FROM  [AW_SRC].[darwin].[DW_POLICY_CASUALTY] y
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
     
