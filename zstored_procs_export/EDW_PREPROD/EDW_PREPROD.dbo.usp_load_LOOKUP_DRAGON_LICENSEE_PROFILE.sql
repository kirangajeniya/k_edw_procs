-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_DRAGON_LICENSEE_PROFILE

     
     CREATE PROCEDURE dbo.usp_load_LOOKUP_DRAGON_LICENSEE_PROFILE
     AS
     
/************************************************************************************************************************************

**		Name:	dbo.usp_load_LOOKUP_DRAGON_LICENSEE_PROFILE
**		Desc:	This proc loads data into - EDW_PREPROD.dbo.LOOKUP_DRAGON_LICENSEE_PROFILE Table
**
**		Date:	         Author:            Description:
**		----------	-----------------  ---------------------------------------
**		10/01/2019	 CDA		    Initial version.  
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
     
		TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_LICENSEE_PROFILE];
		
		INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_LICENSEE_PROFILE]      
		    (
			[ID]
			,[TYPE]
			,[SSNFEIN]
			,[NAMEPREFIX]
			,[FIRSTNAME]
			,[MIDDLENAME]
			,[LASTNAME]
			,[NAMESUFFIX]
			,[ALIASNAME]
			,[NPN]
			,[BIRTHDATE]
			,[COSTCENTER]
			,[GENDER]
			,[EMPLOYEEID]
			,[CRDNUMBER]
			,[PROFILESTATUS]
			,[USCITIZEN]
			,[FINANCIALINSTITUTE]
			,[TITLE]
			,[HOMECOUNTRY]
			,[YEARSINRESADDRESS]
			,[RACE]
			,[FIRSTLICENSEDATE]
			,[YEARSININSBUSINESS]
			,[INCORPORATIONSTATECODE]
			,[FIRMTYPE]
			,[TIMESTAMP]
			,[CREATIONDATE]
			,[CONTACTNAME]
			,[BUSINESSPHONE]
			,[HOMEPHONE]
			,[FAX]
			,[EMAIL]
			,[WEBSITE]
			,[SSNFEINTYPE]

		    ) 
		SELECT
			st.[ID]
			,st.[TYPE]
			,st.[SSNFEIN]
			,st.[NAMEPREFIX]
			,st.[FIRSTNAME]
			,st.[MIDDLENAME]
			,st.[LASTNAME]
			,st.[NAMESUFFIX]
			,st.[ALIASNAME]
			,st.[NPN]
			,st.[BIRTHDATE]
			,st.[COSTCENTER]
			,st.[GENDER]
			,st.[EMPLOYEEID]
			,st.[CRDNUMBER]
			,st.[PROFILESTATUS]
			,st.[USCITIZEN]
			,st.[FINANCIALINSTITUTE]
			,st.[TITLE]
			,st.[HOMECOUNTRY]
			,st.[YEARSINRESADDRESS]
			,st.[RACE]
			,st.[FIRSTLICENSEDATE]
			,st.[YEARSININSBUSINESS]
			,st.[INCORPORATIONSTATECODE]
			,st.[FIRMTYPE]
			,st.[TIMESTAMP]
			,st.[CREATIONDATE]
			,st.[CONTACTNAME]
			,st.[BUSINESSPHONE]
			,st.[HOMEPHONE]
			,st.[FAX]
			,st.[EMAIL]
			,st.[WEBSITE]
			,st.[SSNFEINTYPE]
		      		
		  FROM [AW_SRC].[darwin].DW_LICENSEE_PROFILE as st 
		
		--LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
		--	ON att_plcy.DR_SUBMISSIONID = st.SUBID
		--	AND att_plcy.END_DATE = '12/31/9999'
		--WHERE   
			--st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
			--		FROM  [AW_SRC].[darwin].[DW_POLICY_DBAWC_CONTRACTS] y
			--		WHERE st.SUBID = y.SUBID 
			--	) AND
		--	att_plcy.PLCY_NBR IS NOT NULL ; 
		

		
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
     
