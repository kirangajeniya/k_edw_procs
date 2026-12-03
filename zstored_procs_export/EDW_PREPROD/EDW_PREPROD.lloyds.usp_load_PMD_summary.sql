-- Database: EDW_PREPROD
-- Schema: lloyds
-- Procedure: usp_load_PMD_summary



CREATE PROCEDURE lloyds.usp_load_PMD_summary

@vdt_openbox_accounting_period date

AS

 /*****************************************************************************
            **   Name:	   lloyds.usp_load_PMD_summary
            **   Desc:     stages lloyds PMD data
            **   Tables:   Multiple src_lloyds_db and lookup_lloyds_openbox_monthly
            **               
            **
            **    Date:			Author:             Description:
            **    ----------    ------------        ---------------------------------------
            **    2012-03-30	Neil Reilly			Stages OB PMD data for monthly lookup table update
            **	  2012-07-09	Simon Assender		Added logic for Currency check 
            **	  2012-11-29	Simon Assender		Corrected the assignation of Risk Code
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
        --, @vdt_openbox_accounting_period date

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP
    
    SET @vdt_openbox_accounting_period = ISNULL(@vdt_openbox_accounting_period,(SELECT MAX(ReportingDate) FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
																				WHERE reportingdate <> '9999-01-01 00:00:00.000'))
    ;

    IF NOT EXISTS ( SELECT  etl_controller_key
                    FROM    ETL.dbo.etl_controller
                    WHERE   process_name = @vs_process_name ) 
        BEGIN
              
            SET @vs_user_message = 'Error: Initial logging failed '
                + @vs_process_name + '.  Process was halted.'
                        
        /*Log error in error_log table */

            EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                @object_name = @vs_object_name,
                @user_message = @vs_user_message, @status = 0,
                @remedy = 'Contact EDW team'

        /*Raise error to SQL Agent*/
    
            SET @vn_error_severity = 1;
            SET @vn_error_state = 10;
            RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

        END

    ELSE 
        BEGIN

            BEGIN TRY 
			
			BEGIN TRANSACTION
			
                TRUNCATE TABLE EDW_PREPROD.lloyds.PMD_summary;
 					
                WITH    dominant_risks
                          AS ( SELECT   lPolicySectionKey ,
                                        risk_code ,
                                        dSplitPC ,
                                        lPolicySectionRCCSplitKey
                               FROM     ( SELECT    lPolicySectionKey ,
                                                    trc.scode AS risk_code ,
                                                    dSplitPC ,
                                                    lPolicySectionRCCSplitKey ,
                                                    ROW_NUMBER() OVER ( PARTITION BY lPolicySectionKey ORDER BY dSplitPC desc, trc.sCode asc ) AS rownum
                                          FROM      SRC_LLOYDS_DB.dbo.PolicySectionRCCSplit PL
                                                    JOIN SRC_LLOYDS_DB.dbo.TypeOfRiskCode TRC ON pl.lTypeOfRCCKey = trc.lTypeofRiskCodeKey
                                        ) PolicySectionRCC
                               WHERE    rownum = 1
                             ),
                        pmd_percentages
                          AS ( SELECT   p.lpolicykey ,
                                        is_pmd_non_renewal = ISNULL(ps.bPMDNonRenewal,
                                                              0) * -1 ,
                                        is_renewal_data_complete = ISNULL(ps.bRenewalDataComplete,
                                                              0) * -1 ,
                                        expiring_premium_percent = ISNULL(ps.dExpiringPremium,
                                                              0) , -- % of expiring starting premium
                                        deduction_excess_limit_percent = ISNULL(ps.dDedExcessLimitPC,
                                                              0) ,  -- % of starting premium
                                        breadth_of_cover_percent = ISNULL(ps.dBreadthOfCoverPC,
                                                              0) , -- % of starting premium
                                        other_factors_percent = ISNULL(ps.dOtherFactorsPC,
                                                              0) , -- % of starting premium
                                        change_in_deductions_percent = ISNULL(ps.dChangeInDeductionsPC,
                                                              0) , -- hidden on front end and won't be used, for now % of starting premium 
                                        pure_rate_change_percent = ISNULL(ps.dPureRateChangePC,
                                                              0) , -- % of starting premium
                                        current_premium_to_100_percent = ISNULL(ps.dCurrentPremiumTo100PC,
                                                              100) , -- sum of the above, done by us or dave?
                                        aw_combined_ratio = ISNULL(ps.dAWCombinedRatio,
                                                              0)
                               FROM     EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LKP
                                        LEFT JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ---Get Policy Section
                                        ON LKP.sectionreference COLLATE SQL_Latin1_General_CP1_CI_AS = PS.sSectionReference
                                        LEFT JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA --Get Policy Activity
                                        ON PA.lPolicyActivityKey = PS.lPolicyActivityKey
                                        LEFT JOIN SRC_LLOYDS_DB.dbo.Policy P --Get Policy Information
                                        ON P.lActivePolicyActivityKey = PA.lPolicyActivityKey --Get Latest Policy Activity *is this correct?*
                               WHERE    Branch <> 'Lloyds'    
                                        AND ReportingDate = @vdt_openbox_accounting_period 
                                        AND pa.bLatestVersion = -1
                                        AND UPPER(lkp.SectionStatus) NOT IN ('VOID', 'DECLINED', 'SUBMISSION DATA ENTRY')
                             ),
                             currency_check as
								(
								select pl.lPolicyKey,
								pl.lLiabilityPremiumCcyKey, 
								SUM(isnull(dTotalRatedPremium100,0.00)) as Premium
								from SRC_LLOYDS_DB.dbo.PolicyLiability pl
								inner join SRC_LLOYDS_DB.dbo.PolicyActivity pa 
									on pl.lPolicyActivityKey = pa.lPolicyActivityKey
								where pa.bLatestVersion = -1
								group by pl.lPolicyKey,
								pl.lLiabilityPremiumCcyKey
								/*
								union all -- for testing multiple new currencies being added
								select 1287,166,50000
								*/
								)
							,
							different_currencies as
							(select a.*, b.newprem, b.newcur from
								(select p.lPolicyKey,   --detect policies where the old policy had currencies which have dissapeared in the renewed policy
									p.parent_policy_key,
									cc_old.Premium as oldprem, 
									cc_old.lLiabilityPremiumCcyKey as oldcur
								from SRC_LLOYDS_DB.dbo.Policy p
								left join currency_check cc_old
									on p.parent_policy_key = cc_old.lPolicyKey
								left join currency_check cc_new
									on p.lPolicyKey = cc_new.lPolicyKey
									and cc_old.lLiabilityPremiumCcyKey = cc_new.lLiabilityPremiumCcyKey
								where 
								p.is_renewal = 1
								and isnull(cc_old.lLiabilityPremiumCcyKey,0) <> isnull(cc_new.lLiabilityPremiumCcyKey,0)
								and (isnull(cc_new.Premium,0) <> 0 or isnull(cc_old.Premium,0) <> 0)
								) a

								left join  --there is always going to be an old policy to join to
								
								(select p.lPolicyKey, --detect policies where the renewed policy has currencies that weren't in the old policy
									p.parent_policy_key,
									cc_old.Premium as oldprem, 
									cc_old.lLiabilityPremiumCcyKey as oldcur, 
									cc_new.Premium as newprem, 
									cc_new.lLiabilityPremiumCcyKey as newcur
								from SRC_LLOYDS_DB.dbo.Policy p
								left join currency_check cc_new
									on p.lPolicyKey = cc_new.lPolicyKey
								left join currency_check cc_old
									on p.parent_policy_key = cc_old.lPolicyKey
									and cc_old.lLiabilityPremiumCcyKey = cc_new.lLiabilityPremiumCcyKey
								where 
								p.is_renewal = 1
								and isnull(cc_old.lLiabilityPremiumCcyKey,0) <> isnull(cc_new.lLiabilityPremiumCcyKey,0)
								and (isnull(cc_new.Premium,0) <> 0 or isnull(cc_old.Premium,0) <> 0)
								) b
							on a.lPolicyKey = b.lPolicyKey
							)

                    INSERT  INTO EDW_PREPROD.lloyds.PMD_summary
                            ( 
								lPolicyKey ,
								--parent_policy_key ,
								--child_policy_key,
								--is_renewal ,
								--is_new_business ,
								--is_PMD_renewal_check ,
								is_key_field_error ,
								is_renewal_complete_error ,
								is_PMD_renewal ,
								--UMR ,
								--parent_UMR ,
								section_reference ,
								sEntitySTateMember ,
								--parent_section_reference,
								--child_section_reference,
								location_check ,
								risk_check ,
								currency_check ,
								class_check ,
								expiring_premium_percent ,
								deduction_excess_limit_percent ,
								breadth_of_cover_percent ,
								other_factors_percent ,
								change_in_deductions_percent ,
								pure_rate_change_percent ,
								current_premium_to_100_percent ,
								aw_combined_ratio ,
								starting_premium ,
								iso_currency_code
                            )
                      
                            SELECT  DISTINCT
                                    p.lPolicyKey ,
                                    CASE WHEN p.is_new_business = 1 THEN 0
										 WHEN p.is_renewal = 1
											  AND ps1.nSequence = ps2.nSequence
                                              AND ps1.lTypeOfGeographicAreaKey = ps2.lTypeOfGeographicAreaKey
                                              AND dr1.risk_code = dr2.risk_code
                                              AND NOT EXISTS (select lPolicyKey from different_currencies dc where dc.lPolicyKey = p.lPolicyKey)
                                              --AND is_pmd_non_renewal = 0
                                              --AND c1.ClassCode = c2.ClassCode this doesnt work
											  THEN 0
                                         ELSE 1
                                    END AS is_key_field_error,
                                    CASE WHEN is_renewal = 1
                                              AND is_renewal_data_complete = 0
                                         THEN 1
                                         ELSE 0
                                    END AS is_renewal_complete_error ,
                                    CASE WHEN p.is_renewal = 1
                                              AND is_pmd_non_renewal = 0
                                         THEN 1
                                         ELSE 0
                                    END AS is_PMD_renewal ,
                                    --pa1.sUMR AS UMR ,
                                    --pa2.sUMR AS parent_UMR ,
                                    ps1.sSectionReference AS section_reference ,
                                    ESM1.sEntitySTateMember ,
                                    CASE WHEN p.is_new_business = 1
                                         THEN 'New Business'
                                         WHEN ps1.lTypeOfGeographicAreaKey = ps2.lTypeOfGeographicAreaKey
                                         THEN 'Location Match'
                                         ELSE 'No Match'
                                    END AS location_check ,
                                    CASE WHEN p.is_new_business = 1
                                         THEN 'New Business'
                                         WHEN dr1.risk_code = dr2.risk_code
                                         THEN 'Risk Match'
                                         ELSE 'No Match'
                                    END AS risk_check ,
                                    CASE WHEN p.is_new_business = 1
                                         THEN 'New Business'
                                         WHEN EXISTS (select lPolicyKey from different_currencies dc where dc.lPolicyKey = p.lPolicyKey)
                                         THEN 'No Match'
                                         ELSE 'Currency Match'
                                    END AS currency_check ,
                                    CASE WHEN p.is_new_business = 1
                                         THEN 'New Business'
                                         WHEN c1.ClassCode = c2.ClassCode
                                         THEN 'Class Match'
                                         ELSE 'Class Match' -- temporary until this is fixed
                                    END AS class_check ,
                                    ISNULL(pp.expiring_premium_percent,0) AS expiring_premium_percent,
                                    ISNULL(pp.deduction_excess_limit_percent,0) AS deduction_excess_limit_percent,
                                    ISNULL(pp.breadth_of_cover_percent,0) AS breadth_of_cover_percent,
                                    ISNULL(pp.other_factors_percent,0) AS other_factors_percent,
                                    ISNULL(pp.change_in_deductions_percent,0) AS change_in_deductions_percent,
                                    ISNULL(pp.pure_rate_change_percent,0) AS pure_rate_change_percent,
                                    ISNULL(pp.current_premium_to_100_percent,0) AS current_premium_to_100_percent,
                                    ISNULL(pp.aw_combined_ratio,0) AS aw_combined_ratio,
                                    ISNULL(sp.dAmount, 0.00) AS starting_premium ,
                                    ccy1.SCCY AS iso_currency_code   
                            FROM    SRC_LLOYDS_DB.dbo.Policy p
                                    INNER JOIN SRC_LLOYDS_DB.dbo.PolicyActivity pa1 
										ON p.lPolicyKey = pa1.lPolicyKey
										
									LEFT JOIN SRC_LLOYDS_DB.dbo.PolicyLiability pl
										ON pl.lPolicyActivityKey = pa1.lPolicyActivityKey
										
                                    INNER JOIN SRC_LLOYDS_DB.dbo.PolicySection ps1 
										ON pa1.lPolicyActivityKey = ps1.lPolicyActivityKey
                                    LEFT JOIN SRC_LLOYDS_DB..PolicySectionRCCSplit rc1 
										ON ps1.lPolicySectionKey = rc1.lPolicySectionKey
                                    LEFT JOIN SRC_LLOYDS_DB.lkp.LOOKUP_PMD_CLASS c1 
										ON ps1.lSubDivisionKey = c1.lSubDivisionKey
                                        AND ps1.lTypeOfSectionKey = c1.lTypeOfSectionKey
                                    LEFT JOIN SRC_LLOYDS_DB.dbo.PolicyActivity pa2 
										ON p.parent_policy_key = pa2.lPolicyKey
										
									LEFT JOIN SRC_LLOYDS_DB.dbo.PolicyLiability pl2
										ON pl2.lPolicyActivityKey = pa2.lPolicyActivityKey	
										
                                    LEFT JOIN SRC_LLOYDS_DB.dbo.PolicySection ps2 
										ON pa2.lPolicyActivityKey = ps2.lPolicyActivityKey
                                        AND ps1.nSequence = ps2.nSequence
                                    LEFT JOIN SRC_LLOYDS_DB..PolicySectionRCCSplit rc2 
										ON ps2.lPolicySectionKey = rc2.lPolicySectionKey
                                    LEFT JOIN SRC_LLOYDS_DB.lkp.LOOKUP_PMD_CLASS c2 
										ON ps2.lSubDivisionKey = c2.lSubDivisionKey
                                        AND ps2.lTypeOfSectionKey = c2.lTypeOfSectionKey
                                        
                                    LEFT JOIN dominant_risks dr1 
										--ON rc1.lPolicySectionRCCSplitKey = dr1.lPolicySectionRCCSplitKey
										ON ps1.lPolicySectionKey = dr1.lPolicySectionKey
                                    LEFT JOIN dominant_risks dr2 
										--ON rc2.lPolicySectionRCCSplitKey = dr2.lPolicySectionRCCSplitKey
										ON ps2.lPolicySectionKey = dr2.lPolicySectionKey
										
                                    LEFT JOIN SRC_LLOYDS_DB..EntityInstanceStates EIS1 
										ON EIS1.lInstanceKey = ps1.lPolicySectionKey
                                    LEFT JOIN SRC_LLOYDS_DB..EntitystateMembers ESM1 
										ON ESM1.lEntitystatememberKey = EIS1.LentitySTateMemberkey
                                    LEFT JOIN SRC_LLOYDS_DB..PolicySectionRARCStartPremium sp 
										ON --p.lActivePolicyActivityKey = sp.lPolicyActivityKey 
										   --p.lPolicyKey = sp.lPolicyKey
										   ps1.lPolicySectionKey = sp.lPolicySectionKey
                                           --AND pa1.lPolicyActivityCurrencyKey = sp.lCurrencyKey
                                           AND pl.lLiabilityPremiumCcyKey = sp.lCurrencyKey
                                           
                                    LEFT JOIN pmd_percentages pp 
										ON p.lPolicyKey = pp.lpolicykey
										
									left join SRC_LLOYDS_DB..Currency ccy1 
										--on ps1.lSectionPremiumCcyKey = ccy1.LCURRENCYKEY
										on pl.lLiabilityPremiumCcyKey = ccy1.LCURRENCYKEY

                            WHERE   1 = 1 
                                    AND EIS1.lEntitykey = 614 -- policy section
                                    AND ( pa1.bLatestVersion = -1
                                          and ISNULL(pa2.bLatestVersion,-1) = -1
                                        )
                                    AND ( ESM1.sEntitySTateMember NOT IN (
                                          'Void', 'Declined', 'Submission Data Entry') 
                                          )
                                   -- AND ps1.sSectionReference LIKE ('P00077%')
                                        
                                          ;    
										  
    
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

                SET @vs_user_message = 'Error: Loading lloyds.pmd_summary between '
                    + CAST(@vn_last_processed_event_id + 1 AS VARCHAR)
                    + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.'

                                /*Update etl_controller:*/

                EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
                    @pn_rows_processed = @vn_rows_processed,
                    @pdt_process_start_datetime = @vdt_process_start_datetime,
                    @pdt_data_datetime = @vdt_data_datetime,
                    @pdt_process_end_datetime = @vdt_process_end_datetime,
                    @pn_error_number = @vn_error,
                    @ps_comment = @vs_user_message,
                    @pn_max_processed_event_id = @vn_max_event_id
            
                                /*Log error in error_log table */

                EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
                    @object_name = @vs_object_name,
                    @user_message = @vs_user_message, @status = 0,
                    @remedy = 'Contact EDW team'

                                /*Raise error to SQL Agent*/

                SET @vs_user_message = ERROR_MESSAGE();
                SET @vn_error_severity = ERROR_SEVERITY();
                SET @vn_error_state = ERROR_STATE();

                RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

            END CATCH     

        END
        
                                                                      