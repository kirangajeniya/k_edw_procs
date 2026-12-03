-- Database: EDW_Staging
-- Schema: dbo
-- Procedure: usp_Truncate_Stg_Premium_Tbls

CREATE PROCEDURE [dbo].[usp_Truncate_Stg_Premium_Tbls]
AS
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_data_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50) 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY	
		            	 
			TRUNCATE TABLE dbo.STG_CBE_Policy_premium
			TRUNCATE TABLE dbo.STG_CBE_Section_premium
			TRUNCATE TABLE dbo.STG_CBE_SectionDetail_premium
			TRUNCATE TABLE dbo.STG_CBE_Coverage_premium

			TRUNCATE TABLE dbo.additional_claim_fields
			TRUNCATE TABLE dbo.additional_claimsection_fields
			TRUNCATE TABLE dbo.additional_coverage_fields
			TRUNCATE TABLE dbo.additional_policy_fields
			TRUNCATE TABLE dbo.ADDITIONAL_SECTION_FIELDS
			TRUNCATE TABLE dbo.ADDITIONAL_SECTIONDETAIL_FIELDS
			TRUNCATE TABLE dbo.additional_tds_claims_fields

			TRUNCATE TABLE dbo.STG_TDS_Financials_premium
			TRUNCATE TABLE dbo.STG_CLM_TDS_Claims_premium
			
			TRUNCATE TABLE dbo.STG_TDS_Financials_premium_ERROR
			TRUNCATE TABLE dbo.STG_CLM_TDS_Claims_premium_ERROR		  

		/*Gather info for etl_controller*/
			SET @v_last_processed_event_id = SCOPE_IDENTITY()
            SET @v_process_end_datetime = CURRENT_TIMESTAMP
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id)                                                      

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id	
							  
        END TRY


        BEGIN CATCH
        
           

            SET @v_process_end_datetime = CURRENT_TIMESTAMP

            SET @v_user_message = 'Error: usp_Truncate_Stg_Premium_Tbls failed'
                
		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team'
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

        END CATCH

	

