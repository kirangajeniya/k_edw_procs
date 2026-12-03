-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_PROCEDE_SEVERITY_UNATTACHED


CREATE PROCEDURE dbo.usp_load_LOOKUP_PROCEDE_SEVERITY_UNATTACHED
AS

 /*****************************************************************************
	**		Name:	dbo.usp_load_LOOKUP_PROCEDE_SEVERITY_UNATTACHED
	**		Desc:	This proc loads data into
	**          EDW_PREPROD.dbo.LOOKUP_PROCEDE_SEVERITY_UNATTACHED.
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		01/28/2015	Robert Mc Gonigle  Initial version.
	**                                   Separated each table load out of
	**                                   EDW_Staging.SSIS.usp_STG_Lookup_Tables_Build_Others
	**                                   into individual stored procs in EDW_PREPROD.
	**                                   AccuRev 1210, INC0187529, CCB #4695.
	******************************************************************************/
	
    SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED
	
    SET NOCOUNT ON
   -- SET ANSI_WARNINGS OFF 
	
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

        ALTER INDEX ALL ON EDW_PREPROD.DBO.LOOKUP_PROCEDE_SEVERITY_UNATTACHED DISABLE

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_PROCEDE_SEVERITY_UNATTACHED
		
        INSERT  EDW_PREPROD.DBO.LOOKUP_PROCEDE_SEVERITY_UNATTACHED
                ( Policy_Number ,
                  Claim_Master_Reference ,
                  Severe_Reportable ,
                  Claimant_Legal_Name ,
                  Claim_Date ,
                  Advised_Date ,
                  Event_Date ,
                  Cause_of_Loss_Name ,
                  Nature_of_Injury ,
                  Severity_Code ,
                  Claim_Status_Name ,
                  Gross_Indemnity_Paid__USD_ ,
                  Gross_Defense_Paid__USD_ ,
                  Gross_ALAE_Paid__USD_ ,
                  Gross_Subrogation_Paid__USD_ ,
                  Gross_Loss___ALAE_Paid__USD_ ,
                  Gross_Indemnity_Reserve__USD_ ,
                  Gross_Defense_Reserve__USD_ ,
                  Gross_ALAE_Reserve__USD_ ,
                  CLM_RES_USD ,
                  CLM_INCURRED_USD ,
                  Indemnity_Incurred__USD_ ,
                  Defense_Incurred__USD_ ,
                  LAE_Incurred__USD_ ,
                  CLM_SUB_RES_USD ,
                  Occurence_Limit__USD_ ,
                  OCC_ATTACH_USD ,
                  AGG_LIAB_LIMIT_USD ,
                  PER_CLAIM_DEDUCTIBLE ,
                  Claimant_Domicile_State_Name ,
                  Loss_Area_Code ,
                  Claimant_Loss_Description ,
                  Incident_Description ,
                  ClaimTransactionDate ,
                  AttachmentDate ,
                  Ceded_Policy_Number ,
                  clm_mstr_ref ,
                  Ceded_Policy_Name ,
                  DR_Defense_In_Out ,
                  DR_Primary_Excess ,
                  Assured_Legal_Name ,
                  Inception_Date ,
                  Expiry_Date ,
                  Insurer_Legal_Name ,
                  Product_Code ,
                  Assured_State ,
                  Ceded_Expiry_Date ,
                  Ceded_Inception_Date ,
                  Occurrence_Limit__USD_ ,
                  Occurrence_Attachment__USD_ ,
                  SIR_LIMIT_USD ,
                  LossAreaCode ,
                  Ceded_Policy_Type ,
                  StackedClaim ,
                  ASSRD_TICKER
					
                )
                SELECT DISTINCT
                        sl.* ,
                        sp.Ceded_Policy_Number ,
                        sp.Claim_Master_Reference AS clm_mstr_ref ,
                        sp.Ceded_Policy_Name ,
                        sp.DR_Defense_In_Out ,
                        sp.DR_Primary_Excess ,
                        sp.Assured_Legal_Name ,
                        sp.Inception_Date ,
                        sp.Expiry_Date ,
                        sp.Insurer_Legal_Name ,
                        sp.Product_Code ,
                        sp.Assured_State ,
                        sp.Ceded_Expiry_Date ,
                        sp.Ceded_Inception_Date , 
                        sp.Occurrence_Limit__USD_ ,
                        sp.Occurrence_Attachment__USD_ ,
                        sp.SIR_LIMIT_USD ,
                        sp.Loss_Area_Code AS LossAreaCode ,
                        sp.Ceded_Policy_Type ,
                        stk.StackedClaim ,
                        sp.ASSRD_TICKER
                FROM    EDW_PREPROD.DBO.LOOKUP_PROCEDE_SEVERITY_POLICY sp
                        INNER JOIN EDW_PREPROD.DBO.LOOKUP_PROCEDE_SEVERITY_LISTING sl ON sp.Policy_Number = sl.Policy_Number
						LEFT OUTER JOIN EDW_PREPROD.DBO.LOOKUP_PROCEDE_SEVERITY_STACKED stk ON sp.Claim_Master_Reference = stk.Claim_Master_Reference

			-- Unattached FAC Flag

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_PROCEDE_SEVERITY_UNATTACHED_FAC
		
        INSERT  EDW_PREPROD.DBO.LOOKUP_PROCEDE_SEVERITY_UNATTACHED_FAC
                ( policy_number )
        SELECT DISTINCT policy_number
        FROM    EDW_PREPROD.DBO.LOOKUP_PROCEDE_SEVERITY_UNATTACHED
        WHERE   Ceded_Policy_Type LIKE 'Fac%'

        update statistics EDW_PREPROD.DBO.LOOKUP_PROCEDE_SEVERITY_UNATTACHED_FAC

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

