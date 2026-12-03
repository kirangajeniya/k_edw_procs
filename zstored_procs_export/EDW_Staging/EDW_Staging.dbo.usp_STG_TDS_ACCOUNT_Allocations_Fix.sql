-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_STG_TDS_ACCOUNT_Allocations_Fix


CREATE PROCEDURE [dbo].[usp_STG_TDS_ACCOUNT_Allocations_Fix]
AS

  /*****************************************************************************
            **   Name:  [dbo].[usp_STG_TDS_ACCOUNT_Allocations_Fix]
            **   Desc:     updates table
            **   Tables:   EDW_STAGING.dbo.STG_TDS_Account
            **               
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    9Jan2012    Suzanne Hirbour       Conversion from legacy .sql file
            **
            **
 ******************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
                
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

 IF NOT EXISTS (
                  SELECT etl_controller_key 
                  FROM   ETL.dbo.etl_controller
                  WHERE   process_name = @vs_process_name
                  )
                  
BEGIN
              
        SET @vs_user_message = 'Error: Initial logging failed '
            + @vs_process_name  + '.  Process was halted.'
                            
            /*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

            /*Raise error to SQL Agent*/
        
            
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10 ;
			RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )
END

ELSE
      
BEGIN


			BEGIN TRY 

					BEGIN TRANSACTION 
                              

/* This updates the PolicySectionDetailCode if required */
UPDATE EDW_STAGING.dbo.STG_TDS_Account
	Set PolicySectionDetailCode= LEFT(EDW_STAGING.dbo.MAP_SectionDetail_Kalido.SectionDetailCode, len(EDW_STAGING.dbo.MAP_SectionDetail_Kalido.SectionDetailCode))
FROM         EDW_STAGING.dbo.STG_TDS_Account 
	INNER JOIN EDW_STAGING.dbo.MAP_SectionDetail_Kalido 
		ON EDW_STAGING.dbo.STG_TDS_Account.PolicySectionDetailCode = LEFT(EDW_STAGING.dbo.MAP_SectionDetail_Kalido.SectionDetailCode, 9)
WHERE     (LEN(EDW_STAGING.dbo.STG_TDS_Account.PolicySectionDetailCode) < 11) 
	AND (EDW_STAGING.dbo.STG_TDS_Account.PolicySectionDetailCode <> '-9999')




/* This query updates the Ceded RI Code to be the value of the direct policy for outwards policies with unallocated cash only*/
update EDW_STAGING.dbo.STG_TDS_Account
	set RIPolicySectionDetailCode=PolicySectionDetailCode
FROM         EDW_STAGING.dbo.MAP_Policy_Kalido POL 
				INNER JOIN  EDW_STAGING.dbo.STG_TDS_Account ACCT_TDS 
					ON POL.PLCY_CD = LEFT(ACCT_TDS.PolicySectionDetailCode, 9) 
				INNER JOIN   EDW_STAGING.dbo.STG_ACCT_CBE_AccountMaster ACCT_MASTER 
					ON ACCT_TDS.AccountMaster = ACCT_MASTER.ACCT_MST_CD
WHERE     (POL.INWD_OTWD = 'Outwards') 
			AND (ACCT_TDS.AllocationStatus IN ('1', '3')) 
			AND (ACCT_TDS.TransactionTypeCode IN ('CSH', 'JNL')) 
			AND (NOT (ACCT_TDS.JournalTypeCode IN ('3', '4'))) 
			AND (ACCT_MASTER.MNR_AC_TYPE_CD <> 'BNK') 
			AND (ACCT_MASTER.ACCT_CD <> 'WOFF') 
			AND (ACCT_MASTER.MJR_AC_TYPE_CD <> 'P&L')
			
			
			
			 /*Gather info for etl_controller*/
                                                
					SET @vn_rows_processed = ROWCOUNT_BIG()
					SET @vn_last_processed_event_id = SCOPE_IDENTITY()
					SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
					SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
													 @vn_max_event_id)
			                                         
					 SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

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
                ROLLBACK TRANSACTION ;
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

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

		END CATCH     

END



