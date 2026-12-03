-- Database: AW_STG
-- Schema: openbox_insight
-- Procedure: usp_load_stage_raw_policies


CREATE PROCEDURE openbox_insight.usp_load_stage_raw_policies
AS 
    SET NOCOUNT ON
    SET ANSI_WARNINGS ON 
	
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
        @v_object_name VARCHAR(50),
		@v_work_to_do bit = 0,
		@v_batch_key int 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

	SELECT @v_work_to_do = work_to_do , @v_data_datetime = data_datetime FROm etl.dbo.check_dependencies(@v_process_name, 'OPENBOX')

    EXEC etl.dbo.get_batch_key @v_process_name, 'OPENBOX', @ps_batch_key = @v_batch_key OUTPUT
    
    BEGIN TRY 

        BEGIN TRANSACTION 
				
        TRUNCATE TABLE aw_stg.openbox_insight.stage_raw_policies

        INSERT  INTO aw_stg.openbox_insight.stage_raw_policies
                SELECT   sFolderReference ,
                        sName ,
                        lAccountContactKey ,
                        lSecurityUserKey ,
                        lInsuredDomicileKey ,
                        lReInsuredDomicileKey ,
                        lPolicyKey ,
                        lActivePolicyKey ,
                        lActivePolicyActivityKey ,
                        lTypeOfPolicyActivityKey ,
                        sPolicyReference ,
                        sUMR ,
                        dtEnquiryReceived ,
                        dtPeriodFrom ,
                        dtPeriodTo ,
                        dtPeriodToTruncated ,
                        dtWrittenDate ,
                        dt1stWritten ,
                        dtCancel ,
                        nYearOfAccount ,
                        lPolicyCurrencyKey ,
                        lPolicySettlementCurrencyKey ,
                        bRenewalCreated ,
                        lReinsuredContactKey ,
                        lProfitCommissionBasisKey ,
                        lPolicyDivisionKey ,
                        d1stSectionROLPC ,
                        nPricingCondition ,
                        nEndorsementCount ,
                        lPolicyActivityKey ,
                        nVersion ,
                        bPartSigned ,
                        bEndorsing ,
                        sBureauStatusIndicator ,
                        bLatestVersion ,
                        bLive ,
                        dtRenewal ,
                        lEntitystatememberKey ,
                        lPrimarySectionKey ,
                        lOriginalInsuredContactKey ,
                        lTypeOfOccupancyKey ,
                        lUnderwriterContactKey ,
                        lReassuredContactKey ,
                        lPSTypeOfPeriodKey ,
                        lBrokerLiaisonKey ,
                        lTypeOfOffice ,
                        lBrokerContactKey ,
                        lTypeOfReportingLayerKey ,
                        ltypeOfClientMOPKey ,
                        lLeaderContactKey ,
                        lLeader2ContactKey ,
                        lTypeOfCoverageKey ,
                        lTypeOfFILCode2Key ,
                        lTypeOfFILCode4Key ,
                        lActivitySubdivisionKey ,
                        lTypeOfPeriodKey ,
                        dtWrittenDisplay ,
                        lTypeOfProductGroupKey ,
                        source_key,
						lInsuredPersonKey 
                FROM    aw_stg.openbox_insight.raw_policy

														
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
            @pn_max_processed_event_id = @v_max_event_id,
            @ps_parameter = 'OPENBOX'										
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading openbox_insight.stage_underwriting_transactions between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id,
            @ps_parameter = 'OPENBOX'				
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE();
        SET @v_error_severity = ERROR_SEVERITY();
        SET @v_error_state = ERROR_STATE();

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

    END CATCH	

