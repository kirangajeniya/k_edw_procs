-- Database: AW_STG
-- Schema: openbox_insight
-- Procedure: usp_load_stage_claim


CREATE   PROCEDURE [openbox_insight].[usp_load_stage_claim]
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
        @v_object_name VARCHAR(50) ,
        @v_work_to_do BIT = 0 ,
        @v_batch_key INT 

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    SELECT  @v_work_to_do = work_to_do ,
            @v_data_datetime = data_datetime
    FROM    ETL.dbo.check_dependencies(@v_process_name, 'OPENBOX')

    EXEC ETL.dbo.get_batch_key @v_process_name, 'OPENBOX',
        @ps_batch_key = @v_batch_key OUTPUT

    BEGIN TRY 

        BEGIN TRANSACTION 
		
        TRUNCATE TABLE openbox_insight.stage_claim;

		IF OBJECT_ID('tempdb..#openbox_keyed_claims') IS NOT NULL
			DROP TABLE #openbox_keyed_claims;

		SELECT cl.lClaimKey AS claim_key,
			   p.policy_key,
			   p.policy_mapping_key,
			   ps.policy_section_key,
			   ps.policy_section_mapping_key,
			   psd.policy_section_detail_key,
			   psd.policy_section_detail_mapping_key,
			   cl.sClaimReference AS claim_reference,
			   cl.sClaimDescription AS loss_description,
			   CAST(ISNULL(cl.dtLossFrom, cl.dtClaimMadeFrom) AS DATE) AS date_of_loss,
			   CAST(cl.dtClaim1stReported AS DATE) AS advised_date,
			   CAST(cl.dtBureauClosed AS DATE) AS closed_date,
			   CAST(NULL AS DATE) AS last_update_date,
			   asu.assured_mapping_key,
			   br.broker_mapping_key,
			   ct.catastrophe_type_mapping_key,
			   cla.assured_mapping_key AS claimant_mapping_key,
			   ce.claim_event_mapping_key,
			   ch.claim_handler_mapping_key,
			   loc.geo_location_mapping_key AS loss_area_mapping_key,
			   cs.claim_status_mapping_key,
			   NULL AS loss_cause_mapping_key,
			   p.branch_mapping_key,
			   cl.source_key,
			   rc.risk_code_mapping_key,
			   cl.sUMR AS UMR
		INTO #openbox_keyed_claims
		FROM AW_STG.openbox_insight.raw_claim cl
			LEFT JOIN Insight.mapping.policies p -- Used to identify policies we don't want to include
				ON cl.lPolicyKey = p.external_key
				   AND cl.source_key = p.source_key
				   AND p.end_day_key IS NULL -- Only include the lastest policy entry
			LEFT JOIN AW_STG.openbox_insight.raw_policy rp
				ON cl.lPolicyKey = rp.lPolicyKey
			LEFT JOIN Insight.mapping.risk_codes rc
				ON cl.lOrigTypeOfRiskCodeKey = rc.external_key
				   AND cl.source_key = rc.source_key
			LEFT JOIN Insight.mapping.policy_sections ps
				ON cl.lPolicySectionKey = ps.external_original_section_key
				   AND cl.source_key = ps.source_key
				   AND ps.end_day_key IS NULL -- Only include the lastest policy entry
			LEFT JOIN Insight.mapping.policy_section_details psd
				ON cl.lPolicySectionKey = psd.external_original_section_key
				   AND rc.risk_code_mapping_key = psd.risk_code_mapping_key
				   AND cl.source_key = ps.source_key
				   AND psd.end_day_key IS NULL -- Only include the lastest policy entry
			LEFT JOIN Insight.mapping.brokers br -- Broker Information
				ON cl.lBrokerKey = br.external_key
				   AND cl.source_key = br.source_key
				   AND br.modify_datetime IS NULL
			LEFT JOIN Insight.mapping.catastrophe_types ct -- CAT Code
				ON cl.lCatCodeKey = ct.external_key
				   AND cl.source_key = ct.source_key
			LEFT JOIN Insight.mapping.claim_events ce -- Claim Event Info
				ON cl.lEventKey = ce.external_key
				   AND cl.source_key = ce.source_key
			LEFT JOIN -- Load claim status codes
			Insight.mapping.claim_statuses cs
				ON cs.status_code = cl.sBureauStatus
				   AND cs.source_key = cl.source_key
			LEFT JOIN -- Load key for assured (claimant in this context)
			Insight.mapping.assureds cla
				ON cla.external_key = rp.lOriginalInsuredContactKey
				   AND cla.source_key = cl.source_key
			LEFT JOIN -- Load key for assured (claimant in this context)
			Insight.mapping.assureds asu
				ON asu.external_key = rp.lInsuredPersonKey
				   AND asu.source_key = cl.source_key
			LEFT JOIN Insight.mapping.claim_handlers ch
				ON ch.external_key = rp.lUnderwriterContactKey
				   AND ch.source_key = cl.source_key
			LEFT JOIN -- Get Loss Area
			Insight.mapping.geo_locations loc
				ON loc.external_name = cl.sLocationDescription
				   AND loc.source_key = cl.source_key;


		INSERT INTO openbox_insight.stage_claim
		(
			claim_key,
			external_key,
			source_key,
			policy_key,
			policy_mapping_key,
			policy_section_key,
			policy_section_mapping_key,
			policy_section_detail_key,
			policy_section_detail_mapping_key,
			claim_reference,
			loss_description,
			date_of_loss,
			advised_date,
			closed_date,
			last_update_date,
			assured_mapping_key,
			broker_mapping_key,
			catastrophe_type_mapping_key,
			claimant_mapping_key,
			claim_event_mapping_key,
			claim_handler_mapping_key,
			loss_area_mapping_key,
			claim_status_mapping_key,
			loss_cause_mapping_key,
			branch_mapping_key,
			risk_code_mapping_key,
			UMR,
			hash_value
		)
		SELECT ISNULL(claim_key, ROW_NUMBER() OVER (ORDER BY row_key)) AS claim_key,
			   external_key,
			   source_key,
			   policy_key,
			   policy_mapping_key,
			   policy_section_key,
			   policy_section_mapping_key,
			   policy_section_detail_key,
			   policy_section_detail_mapping_key,
			   claim_reference,
			   loss_description,
			   date_of_loss,
			   advised_date,
			   closed_date,
			   last_update_date,
			   assured_mapping_key,
			   broker_mapping_key,
			   catastrophe_type_mapping_key,
			   claimant_mapping_key,
			   claim_event_mapping_key,
			   claim_handler_mapping_key,
			   loss_area_mapping_key,
			   claim_status_mapping_key,
			   loss_cause_mapping_key,
			   branch_mapping_key,
			   risk_code_mapping_key,
			   UMR,
			   SUBSTRING(
							master.dbo.fn_varbintohexstr(HASHBYTES(
																	  'SHA1',
																	  (ISNULL(CAST(closed_date AS VARCHAR(10)), '')
																	   + ISNULL(CAST(date_of_loss AS VARCHAR(10)), '')
																	   + ISNULL(CAST(broker_mapping_key AS VARCHAR(10)), '')
																	   + ISNULL(
																				   CAST(catastrophe_type_mapping_key AS VARCHAR(10)),
																				   ''
																			   )
																	   + ISNULL(CAST(claimant_mapping_key AS VARCHAR(10)), '')
																	   + ISNULL(
																				   CAST(claim_handler_mapping_key AS VARCHAR(10)),
																				   ''
																			   )
																	   + ISNULL(CAST(loss_area_mapping_key AS VARCHAR(10)), '')
																	   + ISNULL(
																				   CAST(claim_status_mapping_key AS VARCHAR(10)),
																				   ''
																			   ) + CAST(external_key AS VARCHAR(10))
																	  )
																  )
														),
							3,
							32
						) AS hash_value
		FROM
		(
			SELECT cl.claim_key,
				   cs.claim_key AS external_key,
				   cs.claim_key AS row_key,
				   cs.source_key,
				   cs.policy_key,
				   cs.policy_mapping_key,
				   cs.policy_section_key,
				   cs.policy_section_mapping_key,
				   cs.policy_section_detail_key,
				   cs.policy_section_detail_mapping_key,
				   cs.claim_reference,
				   cs.loss_description,
				   cs.date_of_loss,
				   cs.advised_date,
				   cs.closed_date,
				   cs.last_update_date,
				   cs.assured_mapping_key,
				   cs.broker_mapping_key,
				   cs.catastrophe_type_mapping_key,
				   cs.claimant_mapping_key,
				   cs.claim_event_mapping_key,
				   cs.claim_handler_mapping_key,
				   cs.loss_area_mapping_key,
				   cs.claim_status_mapping_key,
				   cs.loss_cause_mapping_key,
				   cs.branch_mapping_key,
				   cs.risk_code_mapping_key,
				   cs.UMR
			FROM #openbox_keyed_claims cs
				LEFT JOIN Insight.mapping.claims cl
					ON cl.external_key = cs.claim_key
					   AND cl.risk_code_mapping_key = cs.risk_code_mapping_key
					   AND cl.source_key = cs.source_key
					   AND cl.end_day_key IS NULL
		) source_data;
															
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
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

        SET @v_user_message = 'Error: Loading openbox_insight.stage_claim between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id,
            @ps_parameter = 'OPENBOX'				
            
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

