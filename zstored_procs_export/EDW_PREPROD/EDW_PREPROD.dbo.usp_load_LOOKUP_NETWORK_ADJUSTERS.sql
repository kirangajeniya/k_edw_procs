-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_LOOKUP_NETWORK_ADJUSTERS


CREATE PROCEDURE dbo.usp_load_LOOKUP_NETWORK_ADJUSTERS
AS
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

        TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_NETWORK_ADJUSTERS

					-- NETWORK ADJUSTERS
					
        INSERT  INTO [EDW_PREPROD].[dbo].[LOOKUP_NETWORK_ADJUSTERS]
                ( [Claims TPA Name] ,
                  [Claim Master Reference] ,
                  [Policy Number] ,
                  [Claim Name] ,
                  [Claimant Name] ,
                  [Claim Source] ,
                  [Date of Loss From] ,
                  [Advised Date] ,
                  [Attachment Date] ,
                  [Next Review Date] ,
                  [Cause of Loss Name] ,
                  [Claim Status Name] ,
                  [Policy Assured Name] ,
                  [Action Code] ,
                  [Additional Claimant Status Code] ,
                  [Additional Claimant Status Desc] ,
                  [Affiliate Claim Number] ,
                  [AOP Desc] ,
                  [Claim Add User ID] ,
                  [Claim Add User Name] ,
                  [Claim Cause Group Code] ,
                  [Claim Cause Group] ,
                  [Claim Alternate Cause Code] ,
                  [Claim Alternate Cause] ,
                  [Claim Alternate Cause Group Code] ,
                  [Claim Alternate Cause Group] ,
                  [Claims TPA ID] ,
                  [Claimant Affiliate Number] ,
                  [Claimant Classification] ,
                  [Claimant Loss Description] ,
                  [Claimant Minor Coverage] ,
                  [Claim Date] ,
                  [Contract Agency] ,
                  [Contract Number] ,
                  [Coverage Confirmation Desc] ,
                  [Darwin Examiner] ,
                  [Date in Inbox] ,
                  [Duty to Defend Desc] ,
                  [File Type] ,
                  [Financial Product Group] ,
                  [Incident Description] ,
                  [Insurance Type Code] ,
                  [Insurance Type] ,
                  [Involved Doctor] ,
                  [IVOS Product] ,
                  [Litigated] ,
                  [Litigation Type] ,
                  [Master Claim] ,
                  [Master Claim Number] ,
                  [Nature of Allegation] ,
                  [Nature of Allegation Group] ,
                  [Nature of Injury] ,
                  [Nature of Injury Group] ,
                  [Per Claim Deductible] ,
                  [Per Claim Limit] ,
                  [PTSD Flag] ,
                  [Represented] ,
                  [Severe Reportable] ,
                  [Severity Code] ,
                  [War Hazard Status Code] ,
                  [War Hazard Status Description] ,
                  [War Hazard Date Submitted] ,
                  [War Hazard Date Approved] ,
                  [Gross ALAE Paid (USD)] ,
                  [Gross ALAE Reserve (USD)] ,
                  [Gross Defense Paid (USD)] ,
                  [Gross Defense Reserve (USD)] ,
                  [Gross Indemnity Paid (USD)] ,
                  [Gross Indemnity Reserve (USD)] ,
                  [Gross Salvage Paid (USD)] ,
                  [Gross Salvage Reserve (USD)] ,
                  [Gross Subrogation Paid (USD)] ,
                  [Gross Subrogation Reserve (USD)] ,
                  [Gross Loss & ALAE Paid (USD)] ,
                  [Gross Loss & ALAE Reserve (USD)] ,
                  [Indemnity within Deductible Paid] ,
                  [Indemnity within Deductible Reserve] ,
                  [Indemnity within Deductible Recovered] ,
                  [Defense within Deductible Paid] ,
                  [Defense within Deductible Reserve] ,
                  [Defense within Deductible Recovered]
                )
                SELECT  map_clm.CLAIMSTPADESC [Claims TPA Name] ,
                        map_clm.CLM_MSTR_REF [Claim Master Reference] ,
                        mpd.PLCY_NBR [Policy Number] ,
                        map_clm.CLM_NAME [Claim Name] ,
                        map_clm.CLAIMANT_NAME [Claimant Name] ,
                        map_clm.CLAIM_SOURCE [Claim Source] ,
                        map_clm.DT_LOSS_FROM [Date of Loss From] ,
                        map_clm.ADVSD_DT [Advised Date] ,
                        map_clm.ATTCH_DT [Attachment Date] ,
                        map_clm.NEXT_RVW_DT [Next Review Date] ,
                        map_clm.LOSS_CAUSE_NAME [Cause of Loss Name] ,
                        map_clm.CLM_STAT_NAME [Claim Status Name] ,
                        mpd.ASSRD_NAME [Policy Assured Name] ,
                        RIGHT(map_clm.ACTN_CD, 1) [Action Code] ,
                        map_clm.ADDTL_CLAIMANT_STATUS_CODE [Additional Claimant Status Code] ,
                        map_clm.ADDTL_CLAIMANT_STATUS_DESC [Additional Claimant Status Desc] ,
                        map_clm.AFFILIATE_CLAIM_NUMBER [Affiliate Claim Number] ,
                        map_clm.AOP_DESC [AOP Desc] ,
                        map_clm.ADDUSERID [Claim Add User ID] ,
                        map_clm.ADDUSERNAME [Claim Add User Name] ,
                        map_clm.CLAIM_CAUSE_GROUP_CODE [Claim Cause Group Code] ,
                        map_clm.CLAIM_CAUSE_GROUP_DESC [Claim Cause Group] ,
                        map_clm.CLAIM_ALTERNATE_CAUSE_CODE [Claim Alternate Cause Code] ,
                        map_clm.CLAIM_ALTERNATE_CAUSE_DESC [Claim Alternate Cause] ,
                        map_clm.CLAIM_ALT_CAUSE_GROUP_CODE [Claim Alternate Cause Group Code] ,
                        map_clm.CLAIM_ALT_CAUSE_GROUP_DESC [Claim Alternate Cause Group] ,
                        map_clm.CLAIMSTPAID [Claims TPA ID] ,
                        map_clm.CLAIMANT_AFFILIATE_NUMBER [Claimant Affiliate Number] ,
                        map_clm.CLAIMANT_CLASSIFICATION [Claimant Classification] ,
                        map_clm.CLAIMANTLOSSDESCRIPTION [Claimant Loss Description] ,
                        map_clm.CLAIMANT_MINOR_COVERAGE [Claimant Minor Coverage] ,
                        map_clm.CLAIM_MADE_DATE [Claim Date] ,
                        map_clm.CONTRACT_AGENCY [Contract Agency] ,
                        map_clm.CONTRACT_NUMBER [Contract Number] ,
                        map_clm.COVERAGE_CONFIRMATION_DESC [Coverage Confirmation Desc] ,
                        map_clm.EXAMINER1 [Darwin Examiner] ,
                        map_clm.DATE_IN_INBOX [Date in Inbox] ,
                        map_clm.DUTY_TO_DEFEND_DESC [Duty to Defend Desc] ,
                        map_clm.FILE_TYPE [File Type] ,
                        map_clm.FINPRODGRP [Financial Product Group] ,
                        map_clm.INCIDENT_DESC [Incident Description] ,
                        map_clm.INSURANCE_TYPE_CODE [Insurance Type Code] ,
                        map_clm.INSURANCE_TYPE_DESC [Insurance Type] ,
                        map_clm.INCIDENT_LOCATION_DESC [Involved Doctor] ,
                        map_clm.IVOS_PRODUCT [IVOS Product] ,
                        map_clm.LITIGATED [Litigated] ,
                        map_clm.LITIGATION_TYPE_DESC [Litigation Type] ,
                        map_clm.MASTERCLAIM [Master Claim] ,
                        map_clm.MASTER_CLAIM_NUMBER [Master Claim Number] ,
                        map_clm.NATURE_OF_ALLEGATION [Nature of Allegation] ,
                        map_clm.NATURE_OF_ALLEGATION_GROU [Nature of Allegation Group] ,
                        map_clm.NATURE_OF_INJURY_DESC [Nature of Injury] ,
                        map_clm.NATURE_OF_INJURY_GROUP [Nature of Injury Group] ,
                        map_clm.PER_CLAIM_DEDUCTIBLE [Per Claim Deductible] ,
                        map_clm.PER_CLAIM_LIMIT [Per Claim Limit] ,
                        map_clm.PTSD_FLAG [PTSD Flag] ,
                        map_clm.REPRESENTED [Represented] ,
                        map_clm.SEVERE_REPORTABLE [Severe Reportable] ,
                        map_clm.SEVERITY_CODE [Severity Code] ,
                        map_clm.WAR_HAZARD_STATUS_CODE [War Hazard Status Code] ,
                        map_clm.WAR_HAZARD_STATUS_DESC [War Hazard Status Description] ,
                        map_clm.WAR_HAZARD_DATE_SUBMITTED [War Hazard Date Submitted] ,
                        map_clm.WAR_HAZARD_DATE_APPROVED [War Hazard Date Approved] ,
                        SUM(RS_Direct_Claims.CLM_ALAE_PD_USD) [Gross ALAE Paid (USD)] ,
                        SUM(RS_Direct_Claims.CLM_ALAE_RES_USD) [Gross ALAE Reserve (USD)] ,
                        SUM(RS_Direct_Claims.CLM_DEF_PD_USD) [Gross Defense Paid (USD)] ,
                        SUM(RS_Direct_Claims.CLM_DEF_RES_USD) [Gross Defense Reserve (USD)] ,
                        SUM(RS_Direct_Claims.CLM_IND_PD_USD) [Gross Indemnity Paid (USD)] ,
                        SUM(RS_Direct_Claims.CLM_IND_RES_USD) [Gross Indemnity Reserve (USD)] ,
                        SUM(RS_Direct_Claims.CLM_SAL_PD_USD) [Gross Salvage Paid (USD)] ,
                        SUM(RS_Direct_Claims.CLM_SAL_RES_USD) [Gross Salvage Reserve (USD)] ,
                        SUM(RS_Direct_Claims.CLM_SUB_PD_USD) [Gross Subrogation Paid (USD)] ,
                        SUM(RS_Direct_Claims.CLM_SUB_RES_USD) [Gross Subrogation Reserve (USD)] ,
                        SUM(RS_Direct_Claims.CLM_PD_USD) [Gross Loss & ALAE Paid (USD)] ,
                        SUM(RS_Direct_Claims.CLM_RES_USD) [Gross Loss & ALAE Reserve (USD)] ,
                        SUM(RS_Direct_Claims.IND_DED_PD) [Indemnity within Deductible Paid] ,
                        SUM(RS_Direct_Claims.IND_DED_RES) [Indemnity within Deductible Reserve] ,
                        SUM(RS_Direct_Claims.IND_DED_RECOVERED) [Indemnity within Deductible Recovered] ,
                        SUM(RS_Direct_Claims.DEF_DED_PD) [Defense within Deductible Paid] ,
                        SUM(RS_Direct_Claims.DEF_DED_RES) [Defense within Deductible Reserve] ,
                        SUM(RS_Direct_Claims.DEF_DED_RECOVERED) [Defense within Deductible Recovered ]
                FROM    EDW_PREPROD.dbo.MAP_CLM_EDW map_clm
                        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = map_clm.MSTR_PLCY_PARENT
                        INNER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RS_Direct_Claims ON RS_Direct_Claims.CLM_SECT_OID = map_clm.CLM_SECT
                WHERE   map_clm.HNDL_BRNCH_CD = 'NETWORK ADJUSTERS'
                GROUP BY map_clm.CLAIMSTPADESC ,
                        map_clm.CLM_MSTR_REF ,
                        mpd.PLCY_NBR ,
                        map_clm.CLM_NAME ,
                        map_clm.CLAIMANT_NAME ,
                        map_clm.CLAIM_SOURCE ,
                        map_clm.DT_LOSS_FROM ,
                        map_clm.ADVSD_DT ,
                        map_clm.ATTCH_DT ,
                        map_clm.NEXT_RVW_DT ,
                        map_clm.LOSS_CAUSE_NAME ,
                        map_clm.CLM_STAT_NAME ,
                        mpd.ASSRD_NAME ,
                        map_clm.ACTN_CD ,
                        map_clm.ADDTL_CLAIMANT_STATUS_CODE ,
                        map_clm.ADDTL_CLAIMANT_STATUS_DESC ,
                        map_clm.AFFILIATE_CLAIM_NUMBER ,
                        map_clm.AOP_DESC ,
                        map_clm.ADDUSERID ,
                        map_clm.ADDUSERNAME ,
                        map_clm.CLAIM_CAUSE_GROUP_CODE ,
                        map_clm.CLAIM_CAUSE_GROUP_DESC ,
                        map_clm.CLAIM_ALTERNATE_CAUSE_CODE ,
                        map_clm.CLAIM_ALTERNATE_CAUSE_DESC ,
                        map_clm.CLAIM_ALT_CAUSE_GROUP_CODE ,
                        map_clm.CLAIM_ALT_CAUSE_GROUP_DESC ,
                        map_clm.CLAIMSTPAID ,
                        map_clm.CLAIMANT_AFFILIATE_NUMBER ,
                        map_clm.CLAIMANT_CLASSIFICATION ,
                        map_clm.CLAIMANTLOSSDESCRIPTION ,
                        map_clm.CLAIMANT_MINOR_COVERAGE ,
                        map_clm.CLAIM_MADE_DATE ,
                        map_clm.CONTRACT_AGENCY ,
                        map_clm.CONTRACT_NUMBER ,
                        map_clm.COVERAGE_CONFIRMATION_DESC ,
                        map_clm.EXAMINER1 ,
                        map_clm.DATE_IN_INBOX ,
                        map_clm.DUTY_TO_DEFEND_DESC ,
                        map_clm.FILE_TYPE ,
                        map_clm.FINPRODGRP ,
                        map_clm.INCIDENT_DESC ,
                        map_clm.INSURANCE_TYPE_CODE ,
                        map_clm.INSURANCE_TYPE_DESC ,
                        map_clm.INCIDENT_LOCATION_DESC ,
                        map_clm.IVOS_PRODUCT ,
                        map_clm.LITIGATED ,
                        map_clm.LITIGATION_TYPE_DESC ,
                        map_clm.MASTERCLAIM ,
                        map_clm.MASTER_CLAIM_NUMBER ,
                        map_clm.NATURE_OF_ALLEGATION ,
                        map_clm.NATURE_OF_ALLEGATION_GROU ,
                        map_clm.NATURE_OF_INJURY_DESC ,
                        map_clm.NATURE_OF_INJURY_GROUP ,
                        map_clm.PER_CLAIM_DEDUCTIBLE ,
                        map_clm.PER_CLAIM_LIMIT ,
                        map_clm.PTSD_FLAG ,
                        map_clm.REPRESENTED ,
                        map_clm.SEVERE_REPORTABLE ,
                        map_clm.SEVERITY_CODE ,
                        map_clm.WAR_HAZARD_STATUS_CODE ,
                        map_clm.WAR_HAZARD_STATUS_DESC ,
                        map_clm.WAR_HAZARD_DATE_SUBMITTED ,
                        map_clm.WAR_HAZARD_DATE_APPROVED



		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id)
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     )    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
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

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	


