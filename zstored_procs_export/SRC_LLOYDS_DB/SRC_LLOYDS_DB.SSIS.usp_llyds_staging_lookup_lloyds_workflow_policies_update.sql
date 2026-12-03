-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_staging_lookup_lloyds_workflow_policies_update



CREATE PROCEDURE [SSIS].[usp_llyds_staging_lookup_lloyds_workflow_policies_update]
AS 


/**********************************************************************************
**     Name:    usp_llyds_staging_lookup_lloyds_workflow_policies_update
**     Desc:    Update policies in staging table tbl_staging_lookup_lloyds_workflow
**     Tables:  
**		   EDW_Staging.dbo.tbl_staging_lookup_lloyds_workflow
**
**		Date:       Author:         Description:
**		----------	------------    -------------------------------------
**		08/31/2011	Rohit Motiani   Initial Version
**		09/08/2011	Rohit Motiani   Update entered_date
**		09/20/2011	Rohit Motiani   Added update for declinature and ntu reason
**********************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

			/* Start logic */

				/**************************************
				TIRS: Update contract_name
				**************************************/

				UPDATE STG
				SET policy_name=COALESCE(TRTY.policy_name,'Unknown'),entered_date=create_dt
				FROM EDW_Staging.dbo.tbl_staging_lookup_lloyds_workflow STG
				JOIN
				(
					SELECT LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) AS policy_number,trty_nm AS policy_name,create_dt
					FROM SRC_TIRS_DB.dbo.trty_master trty_master
					WHERE trty_master.rpt_ofc_cd='10'---''lloyds'
				)TRTY
				ON TRTY.policy_number=STG.policy_number--join on contract_number
				WHERE is_submission=0--exclude submissions

			
				
				/*******************************
				OpenBox: Update fields
				*******************************/
			
				UPDATE STG
				SET policy_name=COALESCE(TRTY.policy_name,'Unknown'),entered_date=TRTY.dtDateEntered,
				declinature_reason=TRTY.declinature_reason,quote_ntu_reason=TRTY.quote_ntu_reason
				FROM EDW_Staging.dbo.tbl_staging_lookup_lloyds_workflow STG
				JOIN
				(
					SELECT PS.sSectionReference AS policy_number,PS.sSectionDescription AS policy_name, PS.dtDateEntered
					,COALESCE(DR.sDeclinatureReasonDescription,'Unknown') AS declinature_reason
					,COALESCE(NTUR.sNTUReasonDescription,'Unknown')  AS quote_ntu_reason
					FROM
					SRC_LLOYDS_DB.dbo.PolicySection PS--policy section
					JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA--policy activity
					ON PS.lPolicyActivityKey=PA.lPolicyActivityKey--policy activity key
					JOIN SRC_LLOYDS_DB.dbo.Policy PO--policy
					ON PO.lActivePolicyActivityKey=PA.lPolicyActivityKey--get active policy activities only
					LEFT JOIN SRC_LLOYDS_DB.dbo.DeclinatureReason DR--declinature reason
					ON PS.lDeclineReasonkey=DR.lDeclinatureReasonKey--declainature reason key
					LEFT JOIN SRC_LLOYDS_DB.dbo.NTUReason NTUR --ntu reason
					ON PS.lNTUReasonKey=NTUR.lNTUReasonKey--ntu reason key

				)TRTY
				ON TRTY.policy_number=STG.policy_number--join on contract_number
				WHERE is_submission=0--exclude submissions
				
				


			
			/* End of Logic */
			
						
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
        /*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
           @pn_rows_processed = @v_rows_processed,
           @pdt_data_datetime = @v_data_datetime,
           @pdt_process_start_datetime = @v_process_start_datetime,
           @pdt_process_end_datetime = @v_process_end_datetime,
           @pn_error_number = @v_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @v_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Updating policies in tbl_staging_lookup_lloyds_workflow '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )
			
    END CATCH	


