-- Database: Insight
-- Schema: edw
-- Procedure: usp_load_tbl_ep_gp_llyds


CREATE PROCEDURE [edw].[usp_load_tbl_ep_gp_llyds]
	(
		@ps_source_name VARCHAR(10)
		, @pi_manual INT = 0
    )
AS
BEGIN
	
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

	DECLARE @vi_current_accounting_period_key INT = 0;
	DECLARE @vi_previous_accounting_period_key INT = 0;
	DECLARE @vi_process_accounting_period_key INT = 0;

	SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP	

	EXEC etl.dbo.get_batch_key @v_process_name, @ps_source_name,
        @ps_batch_key = @v_batch_key OUTPUT

	-- Set the current accounting period key for the current date
	SELECT @vi_current_accounting_period_key = accounting_period_key FROM insight.dbo.accounting_periods WHERE is_current_openbox_period = 1

	-- Set the previous accounting period key from the etl_controller record
    SELECT  @vi_previous_accounting_period_key = COALESCE(etl.dbo.get_last_processed_event_id_insight('edw.usp_load_tbl_ep_gp_llyds',
                                                              @ps_source_name),
                                                          0)

	SET @v_last_processed_event_id = @vi_previous_accounting_period_key
	SET @vi_process_accounting_period_key = @vi_previous_accounting_period_key + 1

	/********************************************************************************
	 *																				*
	 * Manual override to force a load											    *
	 * Passing 88888 to the proc will process earnings for the accounting period    *
	 * immediately following the last processed accounting period.				    *
	 *																				*
	 ********************************************************************************/
	
	IF (@pi_manual = 88888)
	BEGIN
		SET @vi_current_accounting_period_key = @vi_previous_accounting_period_key + 2
		SET @vi_process_accounting_period_key = @vi_previous_accounting_period_key + 1
	END

	/********************************************************************************
	 *																				*
	 * Process only if we are in @vi_previous_accounting_period_key + 2			    *
	 *																				*
	 * For example, if we have already loaded TBL_EP_GP_LLYDS with data for         *
	 * 2014/01, we will not load data for 2014/02 until we are in period 2014/03 so *  
	 * that all required records are accounted for.									*
	 *																				*
	 * The override (above) shortcircuits this behaviour.							*
	 *																				*
	 ********************************************************************************/
	IF (@vi_current_accounting_period_key - @vi_previous_accounting_period_key = 2)
	BEGIN
		
		BEGIN TRY 

                BEGIN TRANSACTION 

					INSERT INTO Insight.edw.tbl_ep_gp_llyds 
						(PolicyNumber
						, PolicySectionCode
						, PolicySectionReference
						, ProductGroup
						, DistributionChannel
						, Department
						, T2Code
						, T9Code
						, RiskLocationCountry
						, AssuredCompany
						, Branch
						, isProrata
						, OriginalCurrencyCode
						, AccountingPeriod
						, AccountingDate
						, PolicySource
						, BusinessType
						, PolicyStatus
						, InceptionEffectiveDate
						, ExpirationDate
						, ActiveDate
						, YOA
						, GrossWrittenPremiumOrig
						, GrossWrittenPremiumOrigEarned
						, GrossWrittenPremiumOrigUnearned
						, TotalDeductionsOrig
						, TotalDeductionsOrigEarned
						, TotalDeductionsOrigUnearned
						, NetWrittenPremiumOrig
						, NetWrittenPremiumOrigEarned
						, NetWrittenPremiumOrigUnearned
						, GrossWrittenPremiumUSD
						, GrossWrittenPremiumUSDEarned
						, GrossWrittenPremiumUSDUnearned
						, TotalDeductionsUSD 
						, TotalDeductionsUSDEarned
						, TotalDeductionsUSDUnearned
						, NetWrittenPremiumUSD
						, NetWrittenPremiumUSDEarned
						, NetWrittenPremiumUSDUnearned)



						SELECT i.PolicyNumber
							, i.PolicySectionCode
							, i.PolicyNumber
							, ISNULL(llo.ProductGroup, t.ProductGroup) AS ProductGroup
							, ISNULL(llo.DistributionChannel, t.DistributionChannel) AS DistributionChannel
							, ISNULL(llo.Department,t.Department) AS Department
							, ISNULL(llo.T2Code,t.T2Code) AS T2Code
							, ISNULL(llo.T9Code,t.T9Code) AS T9Code
							, ISNULL(llo.RiskLocationCountryName, 'UNCODED' ) AS RiskLocationCountry
							, ISNULL(llo.AssuredCompany, 'UNCODED' ) AS AssuredCompany
							, ISNULL(llo.Branch, t.Branch ) AS Branch
							, t.isProrata
							, i.OriginalCurrencyCode
							, i.AccountingPeriod
							, i.AccountingDate
							, i.PolicySource
							, i.BusinessType
							, i.PolicyStatus
							, i.InceptionEffectiveDate
							, i.ExpirationDate
							, ISNULL(i.ActiveDate, llo.ActiveDate) 
							, i.YOA
							, i.GrossWrittenPremiumOrig	+ ISNULL(t.GrossWrittenPremiumOrig,0) GrossWrittenPremiumOrig
							, i.GrossWrittenPremiumOrigEarned + ISNULL(t.GrossWrittenPremiumOrigEarned,0) GrossWrittenPremiumOrigEarned
							, i.GrossWrittenPremiumOrigUnearned + ISNULL(t.GrossWrittenPremiumOrigUnearned,0) GrossWrittenPremiumOrigUnearned
							, i.TotalDeductionsOrig + ISNULL(t.TotalDeductionsOrig,0) TotalDeductionsOrig
							, i.TotalDeductionsOrigEarned + ISNULL(t.TotalDeductionsOrigEarned,0) TotalDeductionsOrigEarned
							, i.TotalDeductionsOrigUnearned + ISNULL(t.TotalDeductionsOrigUnearned,0) TotalDeductionsOrigUnearned
							, i.NetWrittenPremiumOrig + ISNULL(t.NetWrittenPremiumOrig,0) NetWrittenPremiumOrig
							, i.NetWrittenPremiumOrigEarned + ISNULL(t.NetWrittenPremiumOrigEarned,0) NetWrittenPremiumOrigEarned
							, i.NetWrittenPremiumOrigUnearned + ISNULL(t.NetWrittenPremiumOrigUnearned,0) NetWrittenPremiumOrigUnearned
							, i.GrossWrittenPremiumUSD + ISNULL(t.GrossWrittenPremiumUSD,0) GrossWrittenPremiumUSD
							, i.GrossWrittenPremiumUSDEarned + ISNULL(t.GrossWrittenPremiumUSDEarned,0) GrossWrittenPremiumUSDEarned
							, i.GrossWrittenPremiumUSDUnearned + ISNULL(t.GrossWrittenPremiumUSDUnearned,0) GrossWrittenPremiumUSDUnearned
							, i.TotalDeductionsUSD + ISNULL(t.TotalDeductionsUSD,0) TotalDeductionsUSD 
							, i.TotalDeductionsUSDEarned + ISNULL(t.TotalDeductionsUSDEarned,0) TotalDeductionsUSDEarned
							, i.TotalDeductionsUSDUnearned + ISNULL(t.TotalDeductionsUSDUnearned,0) TotalDeductionsUSDUnearned
							, i.NetWrittenPremiumUSD + ISNULL(t.NetWrittenPremiumUSD,0) NetWrittenPremiumUSD
							, i.NetWrittenPremiumUSDEarned + ISNULL(t.NetWrittenPremiumUSDEarned,0) NetWrittenPremiumUSDEarned
							, i.NetWrittenPremiumUSDUnearned + ISNULL(t.NetWrittenPremiumUSDUnearned,0) NetWrittenPremiumUSDUnearned
						FROM (
							SELECT p.policy_reference												PolicyNumber
									, psec.policy_section_reference									PolicySectionCode
									, p.policy_reference											PolicySectionReference
									, c.currency_code												OriginalCurrencyCode
									, ap.accounting_period_code										AccountingPeriod
									, ap.accounting_period_date										AccountingDate
									, s.source_name													PolicySource
									, bt.business_type_name											BusinessType			
									, ps.status_name												PolicyStatus
									, p.inception_date												InceptionEffectiveDate
									, p.expiry_date													ExpirationDate
									, p.active_date													ActiveDate
									, DATEPART(yyyy, p.inception_date)								YOA
									, SUM([premium_ORIG])											GrossWrittenPremiumOrig	
									, SUM([earned_to_date_ORIG])									GrossWrittenPremiumOrigEarned
									, SUM([unearned_to_date_ORIG])									GrossWrittenPremiumOrigUnearned
									, SUM([deductions_ORIG])										TotalDeductionsOrig
									, SUM([DAC_to_date_ORIG])										TotalDeductionsOrigEarned
									, SUM([deductions_ORIG]) - SUM([DAC_to_date_ORIG])				TotalDeductionsOrigUnearned
									, SUM([premium_ORIG]) + SUM([deductions_ORIG])					NetWrittenPremiumOrig
									, SUM([earned_to_date_ORIG]) + SUM([DAC_to_date_ORIG])			NetWrittenPremiumOrigEarned
									, (SUM([premium_ORIG]) + SUM([deductions_ORIG])) 
										- (SUM([earned_to_date_ORIG]) + SUM([DAC_to_date_ORIG]))	NetWrittenPremiumOrigUnearned

									, SUM(premium_USD)												GrossWrittenPremiumUSD	
									, SUM(earned_to_date_USD)										GrossWrittenPremiumUSDEarned
									, SUM(unearned_to_date_USD)										GrossWrittenPremiumUSDUnearned
									, SUM(deductions_USD)											TotalDeductionsUSD
									, SUM(DAC_to_date_USD)											TotalDeductionsUSDEarned
									, SUM(deductions_USD) - SUM(DAC_to_date_USD)					TotalDeductionsUSDUnearned
									, SUM(premium_USD) + SUM(deductions_USD)						NetWrittenPremiumUSD
									, SUM(earned_to_date_USD) + SUM(DAC_to_date_USD)				NetWrittenPremiumUSDEarned
									, (SUM(premium_USD) + SUM(deductions_USD)) 
										- (SUM(earned_to_date_USD) + SUM(DAC_to_date_USD))			NetWrittenPremiumUSDUnearned
							FROM Insight.mapping.earnings e
								INNER JOIN Insight.mapping.policies p
									ON e.policy_mapping_key = p.policy_mapping_key
								INNER JOIN Insight.mapping.policy_sections psec
									ON e.policy_mapping_key = psec.policy_mapping_key
									AND e.policy_section_mapping_key = psec.policy_section_mapping_key
								INNER JOIN Insight.mapping.currencies c
									ON e.currency_mapping_key = c.currency_mapping_key
								INNER JOIN Insight.dbo.accounting_periods ap
									ON e.accounting_period_key = ap.accounting_period_key
								INNER JOIN Insight.dbo.sources s
									ON p.source_key = s.source_key		
								INNER JOIN Insight.dbo.business_types bt
									ON p.business_type_key = bt.business_type_key
								INNER JOIN Insight.mapping.policy_statuses ps
									ON p.policy_status_mapping_key = ps.policy_status_mapping_key	
								WHERE 1 = 1
								AND e.accounting_period_key = @vi_process_accounting_period_key
								AND e.modified_datetime IS NULL
								AND p.business_type_key = 1 
							GROUP BY p.policy_reference
								, psec.policy_section_reference
								, c.currency_code
								, ap.accounting_period_code
								, ap.accounting_period_date
								, s.source_name
								, bt.business_type_name
								, ps.status_name
								, p.inception_date
								, p.expiry_date
								, p.active_date) i 
						LEFT JOIN (
							SELECT DISTINCT PolicyNumber 	
								, PolicySectionCode
								, PolicySectionReference
								, OriginalCurrencyCode
								, ProductGroup
								, DistributionChannel
								, Department
								, T2Code
								, T9Code
								--, RiskLocationCountry
								--, AssuredCompany
								, Branch
								, isProrata
								--, CAST(C.EFF_DT AS DATETIME) AS InceptionEffectiveDate 
								--, CAST(C.ACTIVE_DT AS DATETIME) AS ActiveDate 
								--, CAST(C.EXP_DT AS DATETIME) AS ExpirationDate 
								--, C.UNDERWRITING_YEAR AS YOA 
								, SUM(GrossWrittenPremiumOrig) * -1 GrossWrittenPremiumOrig
								, SUM(GrossWrittenPremiumOrigEarned) * -1 GrossWrittenPremiumOrigEarned
								, SUM(GrossWrittenPremiumOrigUnearned) * -1 GrossWrittenPremiumOrigUnearned
								, SUM(TotalDeductionsOrig) * -1 TotalDeductionsOrig
								, SUM(TotalDeductionsOrigEarned) * -1 TotalDeductionsOrigEarned
								, SUM(TotalDeductionsOrigUnearned) * -1 TotalDeductionsOrigUnearned
								, SUM(NetWrittenPremiumOrig) * -1 NetWrittenPremiumOrig
								, SUM(NetWrittenPremiumOrigEarned) * -1 NetWrittenPremiumOrigEarned
								, SUM(NetWrittenPremiumOrigUnearned) * -1 NetWrittenPremiumOrigUnearned
								, SUM(GrossWrittenPremiumUSD) * -1 GrossWrittenPremiumUSD
								, SUM(GrossWrittenPremiumUSDEarned) * -1 GrossWrittenPremiumUSDEarned
								, SUM(GrossWrittenPremiumUSDUnearned) * -1 GrossWrittenPremiumUSDUnearned
								, SUM(TotalDeductionsUSD) * -1 TotalDeductionsUSD
								, SUM(TotalDeductionsUSDEarned) * -1 TotalDeductionsUSDEarned
								, SUM(TotalDeductionsUSDUnearned) * -1 TotalDeductionsUSDUnearned
								, SUM(NetWrittenPremiumUSD) * -1  NetWrittenPremiumUSD
								, SUM(NetWrittenPremiumUSDEarned) * -1 NetWrittenPremiumUSDEarned
								, SUM(NetWrittenPremiumUSDUnearned) * -1 NetWrittenPremiumUSDUnearned
							FROM Insight.edw.tbl_ep_gp_llyds t1
								--LEFT JOIN EDW_PREPROD.dbo.ATT_CONTRACT c 
								--	ON t1.policynumber = c.contract_reference COLLATE DATABASE_DEFAULT                                                  
							WHERE PolicySource = 'OPENBOX'
								AND BusinessType = 'Assumed'
								--AND c.END_DATE = '9999-12-31'
							GROUP BY PolicyNumber
								, PolicySectionCode
								, PolicySectionReference
								, OriginalCurrencyCode
								, ProductGroup
								, DistributionChannel
								, Department
								, T2Code
								, T9Code
								--, RiskLocationCountry
								--, AssuredCompany
								, Branch
								, isProrata
								--, C.EFF_DT
								--, C.ACTIVE_DT
								--, C.EXP_DT
								--, C.UNDERWRITING_YEAR
								) t	
							ON i.PolicyNumber = t.PolicyNumber COLLATE DATABASE_DEFAULT
							AND i.OriginalCurrencyCode = t.OriginalCurrencyCode COLLATE DATABASE_DEFAULT	
							--AND i.policystatus = t.policystatus COLLATE DATABASE_DEFAULT    						
							--AND i.activedate = t.activedate
							LEFT JOIN EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX llo /*SnGaikwad - Changes done for ticket #SF-103*/
							ON i.PolicyNumber = llo.PolicyNumber COLLATE DATABASE_DEFAULT    
							--AND i.policystatus = llo.policystatus COLLATE DATABASE_DEFAULT    
							AND i.OriginalCurrencyCode = llo.OriginalCurrencyCode COLLATE DATABASE_DEFAULT
							--AND i.activedate = llo.activedate

							EXEC SRC_LLOYDS_DB.SSIS.usp_LLYDS_TBL_EP_GP_LLYDS

							/*Gather info for etl_controller*/
			
							SELECT  @v_rows_processed = COUNT(*)                
							FROM    Insight.edw.tbl_ep_gp_llyds t (NOLOCK)
							INNER JOIN Insight.dbo.accounting_periods ap
								ON t.accountingperiod = ap.accounting_period_code
							WHERE   ap.accounting_period_key = @vi_process_accounting_period_key
							
							SET @v_process_end_datetime = CURRENT_TIMESTAMP
							SELECT  @v_max_event_id = @vi_process_accounting_period_key                                               

							/*Update etl_controller:*/
                       
							EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
								@pn_rows_processed = @v_rows_processed,
								@pdt_data_datetime = @v_process_end_datetime,
								@pdt_process_start_datetime = @v_process_start_datetime,
								@pdt_process_end_datetime = @v_process_end_datetime,
								@pn_error_number = @v_error, @ps_comment = NULL,
								@pn_max_processed_event_id = @v_max_event_id,
								@ps_parameter = @ps_source_name		
				COMMIT TRANSACTION 

            END TRY

            BEGIN CATCH
        
                IF @@TRANCOUNT > 0 
                    BEGIN
                        ROLLBACK TRANSACTION;
                    END

                SET @v_process_end_datetime = CURRENT_TIMESTAMP

                SET @v_user_message = 'Error: Loading edw.tbl_ep_gp_llyds '
                    + CAST(@v_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@v_max_event_id AS VARCHAR) + '.'

				/*Update etl_controller:*/

                EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
                    @pn_rows_processed = @v_rows_processed,
                    @pdt_process_start_datetime = @v_process_start_datetime,
                    @pdt_data_datetime = NULL,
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
                    @ps_group_name = NULL, @ps_batch_group_name = NULL
			
				/*Raise error to SQL Agent*/

                SET @v_user_message = ERROR_MESSAGE();
                SET @v_error_severity = ERROR_SEVERITY();
                SET @v_error_state = ERROR_STATE();

                RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )

            END CATCH
	END

END


