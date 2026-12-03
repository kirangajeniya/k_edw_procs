-- Database: Insight
-- Schema: mapping
-- Procedure: usp_load_earnings


CREATE PROCEDURE mapping.usp_load_earnings	
	@ps_source_name VARCHAR(10)
	, @pi_accounting_period_key INT = NULL
AS
BEGIN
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
        @v_object_name VARCHAR(50) ,
        @v_work_to_do BIT = 0 ,
        @v_batch_key INT  ,
        @v_last_run_accounting_period INT

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    SELECT  @v_work_to_do = work_to_do ,
            @v_data_datetime = data_datetime
    FROM    etl.dbo.check_dependencies(@v_process_name, @ps_source_name)

    EXEC etl.dbo.get_batch_key @v_process_name, @ps_source_name,
        @ps_batch_key = @v_batch_key OUTPUT
        
	DECLARE @vdt_current_timestamp DATETIME = GETDATE()	

	IF @pi_accounting_period_key IS NULL OR @pi_accounting_period_key = 0
	BEGIN
		-- SELECT @pi_accounting_period_key = dbo.get_accounting_period_key_from_date(GETDATE())
		DECLARE @vs_current_ap_query NVARCHAR(MAX) = 'SELECT @x = [accounting_period_key]     
													  FROM [Insight].[dbo].[accounting_periods]
													  WHERE is_current_' + @ps_source_name + '_period = 1'
		
		EXEC sp_executesql @vs_current_ap_query, N'@x int out', @pi_accounting_period_key OUT						
		
	END         
	
	-- Only run earnings for period before the current period
	SET @pi_accounting_period_key = @pi_accounting_period_key - 1
	
	SELECT @v_last_run_accounting_period = ISNULL(max_processed_event_id, 0)
	FROM etl.dbo.etl_controller
	WHERE process_name = @v_process_name
	AND is_active = 1
	
    -- Evaluate if the proc should run	
	-- Accounting period to run earnings for should be last run accounting period + 1
    IF ( @v_work_to_do = 1 AND @pi_accounting_period_key = (@v_last_run_accounting_period+1)) 
    BEGIN
		BEGIN TRY 
			BEGIN TRANSACTION

		
				IF (@pi_accounting_period_key IS NULL OR @pi_accounting_period_key = 0)
				BEGIN
					SET @pi_accounting_period_key = dbo.get_accounting_period_key_from_date(GETDATE())
				END

									
					/*Gather info for etl_controller*/
						
					SELECT  @v_rows_processed = COUNT(*)
					FROM    INSIGHT.mapping.earnings (NOLOCK)
					WHERE   insert_datetime >= @v_process_start_datetime
							OR modified_datetime >= @v_process_start_datetime

					SET @v_last_processed_event_id = SCOPE_IDENTITY()
					SET @v_process_end_datetime = CURRENT_TIMESTAMP
					SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
													 @v_max_event_id)
			                                                
					
										
					INSERT INTO Insight.mapping.earnings (
						policy_mapping_key			
						, policy_section_mapping_key			
						, policy_section_detail_mapping_key
						, department_mapping_key
						, risk_code_mapping_key
						, accounting_period_key
						, exchange_rate
						, currency_mapping_key
						, premium_ORIG
						, deductions_ORIG	
						, premium_USD
						, deductions_USD
						, insert_datetime
						, days_total
						, days_passed
						, earnings_start_date
						, earnings_end_date
						, source_key
						)	
					SELECT txn.policy_mapping_key			
						, txn.policy_section_mapping_key
						, txn.policy_section_detail_mapping_key		
						, txn.department_mapping_key
						, txn.risk_code_mapping_key
						, @pi_accounting_period_key accounting_period_key
						, txn.exchange_rate
						, txn.currency_mapping_key			
						, SUM(COALESCE(txn.Premiums,0)) premium_ORIG
						, SUM(COALESCE(txn.Deductions,0)) deductions_ORIG
						, SUM(COALESCE(txn.Premiums,0)/txn.exchange_rate) premium_USD
						, SUM(COALESCE(txn.Deductions,0)/txn.exchange_rate) deductions_USD
						, @vdt_current_timestamp AS insert_datetime
						, txn.days_total
						, txn.days_passed
						, txn.earnings_start_date
						, txn.earnings_end_date
						, txn.source_key
					FROM (	
					SELECT 
							obtxn.policy_mapping_key			
							, ps.policy_section_mapping_key
							, psd.policy_section_detail_mapping_key
							, d.department_mapping_key
							, obtxn.risk_code_mapping_key
							, obtxn.accounting_period_key
							, obtxn.exchange_rate
							, obtxn.currency_mapping_key
							, obtxn.transaction_amount
							, tt.external_group
							, CASE
								WHEN UPPER(bt.business_type_name) = 'ASSUMED'
									THEN DATEDIFF(d, obtxn.earnings_start_date, obtxn.earnings_end_date) + 1 
								WHEN UPPER(bt.business_type_name) = 'DIRECT' AND DATEDIFF(d, obtxn.earnings_start_date, obtxn.earnings_end_date) = 0
									THEN 1 
								WHEN UPPER(bt.business_type_name) = 'DIRECT'
									THEN DATEDIFF(d, obtxn.earnings_start_date, obtxn.earnings_end_date) 
							   END days_total	
							, DATEDIFF(d, obtxn.earnings_start_date, ap.accounting_period_end_date) + 1 days_passed
							, obtxn.earnings_start_date
							, obtxn.earnings_end_date
							, p.source_key
					FROM Insight.mapping.openbox_underwriting_transactions obtxn
						INNER JOIN Insight.mapping.policies p
							ON obtxn.policy_mapping_key = p.policy_mapping_key
						INNER JOIN Insight.mapping.transaction_types tt
							ON obtxn.transaction_type_mapping_key = tt.transaction_type_mapping_key
						INNER JOIN Insight.mapping.policy_sections ps
							ON obtxn.policy_section_mapping_key = ps.policy_section_mapping_key
						INNER JOIN Insight.mapping.policy_section_details psd
							ON obtxn.policy_section_detail_mapping_key = psd.policy_section_detail_mapping_key
						INNER JOIN [Insight].[mapping].[section_statuses] s
							ON ps.section_status_mapping_key = s.section_status_mapping_key
						INNER JOIN Insight.mapping.policy_statuses polstat
							ON p.policy_status_mapping_key = polstat.policy_status_mapping_key
						INNER JOIN Insight.mapping.departments d
							ON psd.department_mapping_key = d.department_mapping_key
						INNER JOIN Insight.dbo.accounting_periods ap
							ON ap.accounting_period_key = @pi_accounting_period_key
						INNER JOIN Insight.dbo.business_types bt
								ON p.business_type_key = bt.business_type_key	
					WHERE 1 = 1
						AND obtxn.insert_batch_key != 4
						AND NOT (obtxn.insert_batch_key = 8 AND obtxn.is_reversal = 1)	
						AND obtxn.accounting_period_key <= @pi_accounting_period_key		
						AND s.section_status_name IN ('Cancelled','Current','Endorsement Data Entry','Written')
						AND polstat.status_name IN  ('Booked','Cancelled','Endorsement Data Entry','Expired','Renewed','Written')				
						-- AND p.policy_reference = 'P00001H10A'
						AND p.modify_datetime IS NULL
						AND tt.modify_datetime IS NULL
						AND ps.modify_datetime IS NULL
						AND psd.modify_datetime IS NULL
						AND s.modify_datetime IS NULL
						AND polstat.modify_datetime IS NULL
						AND d.modify_datetime IS NULL
					) rawdata
					PIVOT
					(
						SUM(rawdata.transaction_amount)
						FOR rawdata.external_group IN (Premiums
							, Deductions)
					) txn	
					GROUP BY txn.policy_mapping_key			
						, txn.policy_section_mapping_key
						, txn.policy_section_detail_mapping_key		
						, txn.department_mapping_key
						, txn.risk_code_mapping_key
						, txn.exchange_rate
						, txn.currency_mapping_key			
						, txn.days_total
						, txn.days_passed
						, txn.earnings_start_date
						, txn.earnings_end_date
						, txn.source_key
					HAVING SUM(COALESCE(txn.Premiums,0)) <> 0
						OR SUM(COALESCE(txn.Deductions,0)) <> 0
						OR SUM(COALESCE(txn.Premiums,0)/txn.exchange_rate) <> 0
						OR SUM(COALESCE(txn.Deductions,0)/txn.exchange_rate) <> 0
					ORDER BY accounting_period_key
						
										


					/************************************
					 *                                  *
					 * Set UEPR						    *
					 *                                  *
					 ************************************/

					UPDATE e
						SET e.uepr_ratio = CASE
											WHEN p.form_mapping_key = 4 AND p.business_type_key = 1
												THEN [Insight].[dbo].[get_risk_attaching_uepr] (e.days_total*1.0, e.days_passed*1.0)
											ELSE [Insight].[dbo].[get_nonrisk_attaching_uepr] (e.days_total*1.0, e.days_passed*1.0)								
										   END
					FROM Insight.mapping.earnings e
						INNER JOIN Insight.mapping.policies p
							ON e.policy_mapping_key = p.policy_mapping_key
						INNER JOIN Insight.dbo.accounting_periods ap
							ON e.accounting_period_key = ap.accounting_period_key
					WHERE e.uepr_ratio IS NULL		

					/************************************
					*                                  *
					* Reset UEPR for M&A policies      *
					*                                  *
					************************************/
                                  
					UPDATE e
							SET uepr_ratio=  CASE 
                                         
								-- In warranty, start accounting period
								WHEN ap.accounting_period_end_date <= p.general_warranty_period_expiration_date AND dbo.get_accounting_period_key_from_date(e.earnings_start_date) = ap.accounting_period_key
										THEN 1 - ((e.premium_ORIG * 0.75) * ( (e.days_passed) / ((DATEDIFF(d, e.earnings_start_date, p.general_warranty_period_expiration_date)+1)*1.0)) +
														(e.premium_ORIG * 0.25) * ( (e.days_passed) / ((e.days_total)*1.0)))/e.premium_ORIG
                                                
								-- In warranty, warranty ends this accounting period, start period and warranty period are the same
								WHEN dbo.get_accounting_period_key_from_date(p.general_warranty_period_expiration_date) = ap.accounting_period_key AND dbo.get_accounting_period_key_from_date(e.earnings_start_date) = ap.accounting_period_key
										THEN 1 - ((e.premium_ORIG * 0.75) * ( (DATEDIFF(d, e.earnings_start_date, p.general_warranty_period_expiration_date)+1) / ((DATEDIFF(d, e.earnings_start_date, p.general_warranty_period_expiration_date)+1)*1.0)) +
														(e.premium_ORIG * 0.25) * ( (e.days_passed) / ((e.days_total)*1.0)))/e.premium_ORIG

								-- In warranty, warranty ends this accounting period                 
								WHEN dbo.get_accounting_period_key_from_date(p.general_warranty_period_expiration_date) = ap.accounting_period_key 
										THEN 1 - ((e.premium_ORIG * 0.75) * ( (DATEDIFF(d, e.earnings_start_date, p.general_warranty_period_expiration_date)+1) / ((DATEDIFF(d, e.earnings_start_date, p.general_warranty_period_expiration_date)+1)*1.0)) +
														(e.premium_ORIG * 0.25) * ( (e.days_passed) / ((e.days_total)*1.0)))/e.premium_ORIG

								-- In warranty period                    
								WHEN ap.accounting_period_end_date <= p.general_warranty_period_expiration_date
										THEN 1 - ((e.premium_ORIG * 0.75) * ( (e.days_passed) / ((DATEDIFF(d, e.earnings_start_date, p.general_warranty_period_expiration_date)+1)*1.0)) +
														(e.premium_ORIG * 0.25) * ( (e.days_passed) / ((e.days_total)*1.0)))/e.premium_ORIG

								-- In warranty period, policy term ends this period
								WHEN ap.accounting_period_end_date = dbo.get_accounting_period_key_from_date(p.general_warranty_period_expiration_date) AND ap.accounting_period_key = dbo.get_accounting_period_key_from_date(e.earnings_end_date)
										THEN 1 - ((e.premium_ORIG * 0.75) * ( (DATEDIFF(d, e.earnings_start_date, p.general_warranty_period_expiration_date)+1) / ((DATEDIFF(d, e.earnings_start_date, p.general_warranty_period_expiration_date)+1)*1.0)) +
														(e.premium_ORIG * 0.25) * ( (e.days_total) / ((e.days_total)*1.0)))/e.premium_ORIG
                                                
								-- Out of warranty, term ends this period       
								WHEN dbo.get_accounting_period_key_from_date(p.general_warranty_period_expiration_date) < ap.accounting_period_key AND dbo.get_accounting_period_key_from_date(e.earnings_end_date) > ap.accounting_period_key 
										THEN 1 - ((e.premium_ORIG * 0.25) * ( (e.days_passed) / ((e.days_total)*1.0)) + (e.premium_ORIG * 0.75))/e.premium_ORIG
                                                
								-- Out of warranty
								WHEN dbo.get_accounting_period_key_from_date(e.earnings_end_date) = ap.accounting_period_key 
										THEN 1 - ((e.premium_ORIG * 0.25) * ( (e.days_total) / ((e.days_total)*1.0)) + (e.premium_ORIG * 0.75))/e.premium_ORIG                                             
							END
					FROM Insight.mapping.earnings e
					INNER JOIN Insight.mapping.policies p
							ON e.policy_mapping_key = p.policy_mapping_key
					INNER JOIN Insight.mapping.policy_section_details psd
							ON p.policy_mapping_key = psd.policy_mapping_key       
					INNER JOIN Insight.mapping.departments d
							ON psd.department_mapping_key = d.department_mapping_key
					INNER JOIN Insight.dbo.accounting_periods ap
							ON e.accounting_period_key = ap.accounting_period_key
					WHERE 1 = 1
							AND d.department_code = 'C22'     -- MERGERS & ACQUISITIONS (M&A)
							AND e.modified_datetime IS NULL
							AND e.accounting_period_key = @pi_accounting_period_key       
							-- AND e.source_key = 1




					/************************************
					 *                                  *
					 * Set calculated earnings fields   *
					 *                                  *
					 ************************************/
					
					UPDATE e1
						SET e1.earned_to_date_ORIG = e1.premium_ORIG * (1 - e1.uepr_ratio)
						, e1.earned_to_date_USD = e1.premium_USD * (1 - e1.uepr_ratio)
						, e1.unearned_to_date_ORIG = e1.premium_ORIG * e1.uepr_ratio
						, e1.unearned_to_date_USD = e1.premium_USD * e1.uepr_ratio
						, e1.DAC_to_date_ORIG = e1.deductions_ORIG * (1 - e1.uepr_ratio)
						, e1.DAC_to_date_USD = e1.deductions_USD * (1 - e1.uepr_ratio)
					FROM Insight.mapping.earnings e1
					WHERE e1.accounting_period_key = @pi_accounting_period_key									
					
					
					/*Update etl_controller:*/
			                       
					EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
						@pn_rows_processed = @v_rows_processed,
						@pdt_data_datetime = @v_data_datetime,
						@pdt_process_start_datetime = @v_process_start_datetime,
						@pdt_process_end_datetime = @v_process_end_datetime,
						@pn_error_number = @v_error, @ps_comment = NULL,
						@pn_max_processed_event_id = @pi_accounting_period_key,
						@ps_parameter = @ps_source_name							
		
			 COMMIT TRANSACTION 

		END TRY

		BEGIN CATCH
			IF @@TRANCOUNT > 0 
            BEGIN
				ROLLBACK TRANSACTION;
			END

			SET @v_process_end_datetime = CURRENT_TIMESTAMP
			SET @v_user_message = 'Error: Loading mapping.earnings between '
				+ CAST(@v_last_processed_event_id + 1 AS VARCHAR)
				+ ' and ' + CAST(@v_max_event_id AS VARCHAR) + '.'

			/*Update etl_controller:*/

			EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
				@pn_rows_processed = @v_rows_processed,
				@pdt_process_start_datetime = @v_process_start_datetime,
				@pdt_data_datetime = @v_data_datetime,
				@pdt_process_end_datetime = @v_process_end_datetime,
				@pn_error_number = @v_error, @ps_comment = @v_user_message,
				@pn_max_processed_event_id = @v_max_event_id,
				@ps_parameter = @ps_source_name	

			/*Log error in error_log table */

			EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
				@object_name = @v_object_name,
				@user_message = @v_user_message, @status = 0,
				@remedy = 'Contact EDW team'

			/* Log failed batch group to [ETL].[dbo].[etl_group_batches] */
			EXEC [ETL].[dbo].[etl_batch_close] @ps_process_name = @v_process_name,
				@ps_group_name = 'earnings_load', @ps_batch_group_name = 'INSIGHT'
			
			/*Raise error to SQL Agent*/

			SET @v_user_message = ERROR_MESSAGE();
			SET @v_error_severity = ERROR_SEVERITY();
			SET @v_error_state = ERROR_STATE();

			RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )		
			
		END CATCH
	
	END
		
END
