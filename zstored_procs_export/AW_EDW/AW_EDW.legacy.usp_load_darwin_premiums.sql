-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_darwin_premiums


CREATE PROCEDURE legacy.usp_load_darwin_premiums
AS 

/*
 *	Name:			SP.  AW_EDW.legacy.usp_load_darwin_premiums
 *	Author:			Neil Reilly
 *	Date:			2011-06-08
 *	Description:	
 *	Revision:		2012-02-09 T.Pickrell - Update for dragon earnings being calculated in EDW,  build darwin_premiums table from seperate gross and ceded tables
 *	         		2012-05-17 T.Pickrell - Add original currency amounts,  product dept code & us business type from transaction to tables
 *	         		2012-08-29 T.Pickrell - Change to select into
 *	         		2012-10-18 T.Pickrell - Add transactional lob code to earnings table
 *	         		2012-12-13 T.Pickrell - Add TransactionBranchGroup,  TransactionLOBName and TransactionProdDeptName
 *	         		2012-12-14 T.Pickrell - Move insert of premiums with no earnings to the clean_darwin_premiums proc
 *	         		2013-02-05 T.Pickrell - Only load premiums for acct periods > last earnings acct period loaded
 *	         		2013-02-25 T.Pickrell - Add solvency_II_regulatory_key
 *	         		2013-03-03 T.Pickrell - Add solvency_II_regulatory_key to query joins
 *	         		2015-06-30 T.Pickrell - Update for new fields for the Sun upgrade
 *	         		2015-10-29 I.Edwin  - Added two original currency amount columns (BROKERAGE & AWAC_RI_OVERRIDE)
 *	         		2016-03-22 I.Edwin  - Three new columns added (REINSDESIGNATIONCODE1, REINSDESIGNATIONCODE2, ORIGN_BRKR_CD)
 *	         		2016-09-27 T.Pickrell - Add TransactionREVCD
 *	         		2017-03-07 T.Pickrell - Add GD8
 */

    SET NOCOUNT ON
    --SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100), 
        @v_last_processed_event_id BIGINT, 
        @v_max_event_id BIGINT, 
        @v_checkpoint BIGINT, 
        @v_process_start_datetime DATETIME, 
        @v_process_end_datetime DATETIME, 
        @v_rows_processed BIGINT, 
        @v_data_datetime DATETIME, 
        @v_user_message VARCHAR(8000), 
        @v_error INT, 
        @v_error_severity INT, 
        @v_error_state INT, 
        @v_object_name VARCHAR(50), 
        @v_summary_data_found INT = 0, 
        @v_start_period VARCHAR(8) = '1900/01'

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
					
        SELECT @v_start_period=etlData
            FROM EDW_Staging.dbo._ETLControl
            where etlKey = 'CededEarningsBuiltPeriod'

        truncate table aw_edw.legacy.darwin_premiums
            
        INSERT INTO aw_edw.legacy.darwin_premiums
        
			  ([Policy Number]
			,  AccountingPeriod
			,  NullHandler
			,  [Accounting Period Date]
			,  OriginalCurrencyCode
			,  TransactionBranchCode
			,  TransactionBranchName
			,  TransactionBranchGroup
			,  ParticipantCode
			,  ParticipantName
			,  CededPolicyNumber
			,  PolicySectionDetailCode
			,  TransactionASLOB
			,  AssumedDirectFlag
			,  RiskLocationState
			,  RiskLocationStateCode
			,  RiskLocationCountry
			,  TransactionInsurerCode
			,  TransactionInsurerName
			,  [Earned Premium (USD)]
			,  [Earned Ceded Premium (USD)]
			,  [Earned Premium Plus Earned Ceded (USD)]
			,  [Earned Premium (Original)]
			,  [Earned Ceded Premium (Original)]
			,  [Earned Acquisition Cost (USD)]
			,  [Earned Ceded Acquisition Cost (USD)]
			,  [Earned Acquisition Cost (Original)]
			,  [Earned Ceded Acquisition Cost (Original)]
			,  FinProdGroup
			,  ReserveGroup
			,  TransactionLOBCode
			,  TransactionLOBName
			,  TXN_PROD_DEPT_CD
			,  TXN_PROD_DEPT_NAME
			,  US_BUSINESS_TYPE
			,  DRG_RESERVEMAPPINGKEY
			,  DRG_POLICY_PRODUCT
			,  DRG_GOAL_PRODUCT_GRP
			,  DRG_PLAN_GROUP
			,  DRG_LINE_OF_BUSINESS
			,  DRG_ASSUMEDBUSINESS
			,  DRG_v_type_of_org_id
			,  DRG_PolicyInceptionDate
			,  DRG_PolicyExpiryDate
			,  DRG_COVERAGE
			,  [Premium (USD)]
			,  [Ceded Premium (USD)]
			,  PremiumPlusCeded
			,  [Net Premium (USD)]
			,  [Ceded Net Premium (USD)]
			,  [Ceding Commission (USD)]
			,  [Brokerage (USD)]
			,  [Ceded Brokerage (USD)]
			,  [Commission (USD)]
			,  [Ceded Commission (USD)]
			,  [Acquisition Cost (USD)]
			,  [Ceded Acquisition Cost (USD)]
			,  [Premium (Original)]
			,  [Commission (Original)]
			,  [Acquisition Cost (Original)]
			,  [AWAC RI Override (USD)]
			,  [Ceded AWAC RI Override (USD)]
			,  [Ceded Tax (USD)]
			,  [Ceded Premium Tax Deduction (USD)]
			,  [Ceded Premium (Original)]
			,  [Ceded Net Premium (Original)]
			,  [Ceded Acquisition Cost (Original)]
			,  [Ceding Commission (Original)]
			,  AdjAccountPeriod
			,  ICP
			,  ICP_FLAG
			,  RIPolicySectionDetailCode
			,  TransactionAssuredCode
			,  TransactionAssuredName
			,  RIPolicySectionName
			,  TransactionICPFlag
			,  TransactionICP
			,  [Earned Misc Fee (USD)]
			,  [Earned Misc Fee (Original)]
			,  SUBJECTPREMIUMEARNED
			,  SUBJECTPREMIUM
			,  SUBJECTPREMIUMEARNED_ORIG
			,  SUBJECTPREMIUM_ORIG
			,  solvency_II_regulatory_key
			,  MBU
			,  L01
			,  L02
			,  L03
			,  L04
			,  L05
			,  L06
			,  L07
			,  L08
			,  L09
			,  L10
			,  GD1
			,  GD8
			,  RPTCURR1_CD
			,  RPTCURR1
			,  RPTCURR2_CD
			,  RPTCURR2
			,  EarnedPremRPTCURR1
			,  EarnedAcquisitionCostRPTCURR1
			,  EarnedCededPremRPTCURR1
			,  EarnedCededAcquisitionCostRPTCURR1
			,  EarnedSubjectPremRPTCURR1
			,  EarnedPremRPTCURR2
			,  EarnedAcquisitionCostRPTCURR2
			,  EarnedCededPremRPTCURR2
			,  EarnedCededAcquisitionCostRPTCURR2
			,  EarnedSubjectPremRPTCURR2
			,  BROKERAGE 
			,  AWAC_RI_OVERRIDE
			,  REINSDESIGNATIONCODE1 
			,  REINSDESIGNATIONCODE2 
			,  ORIGN_BRKR_CD
			,  TransactionREVCD
			
			)
			  
        SELECT  tmp_ep.policy_number, 
                tmp_ep.accounting_period, 
                tmp_ep.accounting_period AS NullHandler, 
                CAST(tmp_ep.accounting_date AS DATETIME) AS [Accounting Period Date], 
                tmp_ep.original_currency_code, 
                tmp_ep.transaction_branch_code, 
                tmp_ep.transaction_branch_name, 
                tmp_ep.transaction_branch_group, 
                tmp_ep.participant_code, 
                tmp_ep.participant_name, 
                tmp_ep.ceded_policy_number, 
                tmp_ep.policy_section_detail_code, 
                tmp_ep.transaction_aslob, 
                tmp_ep.assumed_direct_flag, 
                tmp_ep.risk_location_state_full, 
                tmp_ep.risk_location_state, 
                tmp_ep.risk_location_country, 
                tmp_ep.transaction_insurer_code, 
                tmp_ep.transaction_insurer_name, 

                tmp_ep.earned_prem_usd, 
                tmp_ep.earned_ceded_prem_usd, 
                tmp_ep.earned_prem_usd + tmp_ep.earned_ceded_prem_usd, 
                tmp_ep.earned_prem_orig, 
                tmp_ep.earned_ceded_prem_orig, 
                tmp_ep.earned_acquisition_cost_usd, 
                tmp_ep.earned_ceded_acquisition_cost_usd, 
                tmp_ep.earned_acquisition_cost_orig, 
                tmp_ep.earned_ceded_acquisition_cost_orig, 

                tmp_ep.fin_prod_group, 
                tmp_ep.reserve_group, 
                tmp_ep.transaction_lob_code, 
                tmp_ep.transaction_lob_name, 
                tmp_ep.drg_txn_prod_dept_code, 
                tmp_ep.drg_txn_prod_dept_name, 
                tmp_ep.us_business_type, 
                tmp_ep.drg_reserve_mapping_key, 
                tmp_ep.drg_policy_product, 
                tmp_ep.drg_goal_product_grp, 
                tmp_ep.drg_plan_group, 
                tmp_ep.drg_line_of_business, 
                tmp_ep.drg_assumed_business, 
                tmp_ep.drg_type_of_org_id, 
                CAST(tmp_ep.drg_policy_inception_date AS DATETIME) AS DRG_PolicyInceptionDate, 
                CAST(tmp_ep.drg_policy_expiry_date AS DATETIME) AS DRG_PolicyExpiryDate, 
                tmp_ep.DRG_COVERAGE, 

                ISNULL(tmp_GP.C2, 0) AS [Premium (USD)], 
                ISNULL(tmp_GP.C4, 0) AS [Ceded Premium (USD)], 
                ISNULL(tmp_GP.C5, 0) AS PremiumPlusCeded, 
                ISNULL(tmp_GP.C6, 0) AS [Net Premium (USD)], 
                ISNULL(tmp_GP.C7, 0) AS [Ceded Net Premium (USD)], 
                ISNULL(tmp_GP.C8, 0) AS [Ceding Commission (USD)], 
                ISNULL(tmp_GP.C9, 0) AS [Brokerage (USD)], 
                ISNULL(tmp_GP.C10, 0) AS [Ceded Brokerage (USD)], 
                ISNULL(tmp_GP.C11, 0) AS [Commission (USD)], 
                ISNULL(tmp_GP.C12, 0) AS [Ceded Commission (USD)], 
                ISNULL(tmp_GP.C13, 0) AS [Acquisition Cost (USD)], 
                ISNULL(tmp_GP.C14, 0) AS [Ceded Acquisition Cost (USD)], 
                ISNULL(tmp_GP.C15, 0) AS [Premium (Original)], 
                ISNULL(tmp_GP.C16, 0)  AS [Commission (Original)], 
                ISNULL(tmp_GP.C17, 0) AS [Acquisition Cost (Original)], 
                ISNULL(tmp_GP.AWAC_RI_OVERRIDE_USD, 0) AS [AWAC RI Override (USD)], 
                ISNULL(tmp_GP.CEDED_AWAC_RI_OVERRRIDE_USD, 0) AS [Ceded AWAC RI Override (USD)], 
                ISNULL(tmp_GP.CEDED_TAX_USD, 0) AS [Ceded Tax (USD)], 
                ISNULL(tmp_GP.CEDED_PREM_TAX_DED_USD, 0) AS [Ceded Premium Tax Deduction (USD)], 
                ISNULL(tmp_GP.CEDED_PREM_ORIG, 0) AS [Ceded Premium (Original)], 
                ISNULL(tmp_GP.CEDED_NET_PREM_ORIG, 0) AS [Ceded Net Premium (Original)], 
                ISNULL(tmp_GP.CEDED_ACQUISITION_COST_ORIG, 0) AS [Ceded Acquisition Cost (Original)], 
                ISNULL(tmp_GP.CEDING_COMMISSION_ORIG, 0) AS [Ceding Commission (Original)], 
                
                tmp_ep.adj_account_period, 
                TMP_GP.ICP, 
                TMP_GP.ICP_FLAG, 
                
                tmp_ep.ri_policy_section_detail_code, 
                tmp_ep.transaction_assured_code, 
                tmp_ep.transaction_assured_name, 
                tmp_ep.ri_policy_section_name, 
                tmp_ep.transaction_icp_flag, 
                tmp_ep.transaction_icp, 

                tmp_ep.earned_misc_fee_usd, 
                tmp_ep.earned_misc_fee_orig, 
                tmp_ep.subject_premium_earned_usd, 
                ISNULL(tmp_GP.SUBJECTPREMIUM_USD, 0) AS SUBJECTPREMIUM, 
                tmp_ep.subject_premium_earned_orig, 
                ISNULL(tmp_GP.SUBJECTPREMIUM, 0) AS SUBJECTPREMIUM_ORIG, 
                tmp_ep.solvency_II_regulatory_key, 
                tmp_ep.MBU, 
                tmp_ep.L01, 
                tmp_ep.L02, 
                tmp_ep.L03, 
                tmp_ep.L04, 
                tmp_ep.L05, 
                tmp_ep.L06, 
                tmp_ep.L07, 
                tmp_ep.L08, 
                tmp_ep.L09, 
                tmp_ep.L10, 
                tmp_ep.GD1, 
                tmp_ep.GD8, 
                tmp_ep.RPTCURR1_CD, 
                ISNULL(tmp_GP.RPTCURR1, 0) AS RPTCURR1, 
                tmp_ep.RPTCURR2_CD, 
                ISNULL(tmp_GP.RPTCURR2, 0) AS RPTCURR2, 
                tmp_ep.EarnedPremRPTCURR1, 
                tmp_ep.EarnedAcquisitionCostRPTCURR1, 
                tmp_ep.EarnedCededPremRPTCURR1, 
                tmp_ep.EarnedCededAcquisitionCostRPTCURR1, 
                tmp_ep.EarnedSubjectPremRPTCURR1, 
                tmp_ep.EarnedPremRPTCURR2, 
                tmp_ep.EarnedAcquisitionCostRPTCURR2, 
                tmp_ep.EarnedCededPremRPTCURR2, 
                tmp_ep.EarnedCededAcquisitionCostRPTCURR2, 
                tmp_ep.EarnedSubjectPremRPTCURR2, 
                ISNULL(tmp_GP.BROKERAGE, 0) AS BROKERAGE, 
                ISNULL(tmp_GP.AWAC_RI_OVERRIDE, 0) AS AWAC_RI_OVERRIDE,
                tmp_ep.REINSDESIGNATIONCODE1,  
                tmp_ep.REINSDESIGNATIONCODE2, 
                tmp_ep.ORIGN_BRKR_CD,
                tmp_ep.TransactionREVCD 

        FROM    aw_edw.legacy.darwin_earned_premiums tmp_ep
        
                LEFT OUTER JOIN aw_edw.legacy.darwin_gross_premiums tmp_GP
                
                     ON tmp_ep.policy_section_detail_code = tmp_GP.PolicySectionDetailCode
                    AND tmp_ep.ri_policy_section_detail_code = tmp_GP.RIPolicySectionDetailCode
                    AND tmp_ep.policy_number = tmp_GP.PolicyNumber
                    AND tmp_ep.drg_coverage = tmp_gp.DRG_COVERAGE
                    AND tmp_ep.participant_code = tmp_GP.ParticipantCode
                    AND tmp_ep.original_currency_code = tmp_GP.OriginalCurrencyCode
                    AND tmp_ep.transaction_aslob = tmp_GP.TRANSACTION_ASLOB_NAME
                    AND tmp_ep.transaction_branch_code = tmp_GP.TransactionBranchCode
                    AND tmp_ep.transaction_insurer_code = tmp_GP.TransactionInsurerCode
                    AND tmp_ep.transaction_assured_code = tmp_GP.TransactionAssuredCode
                    AND tmp_ep.drg_txn_prod_dept_code = tmp_GP.TransactionProdDeptCode
                    AND tmp_ep.transaction_lob_code = tmp_GP.TransactionLOBCode
                    AND tmp_ep.transaction_icp_flag = tmp_GP.TransactionICPFlag
                    AND tmp_ep.transaction_icp = tmp_GP.TransactionICP
                    AND tmp_ep.accounting_period = tmp_GP.AccountPeriod
                    AND tmp_ep.adj_account_period = tmp_GP.AdjAccountPeriod
                    AND tmp_ep.fin_prod_group = tmp_gp.FinProdGroup
                    AND tmp_ep.us_business_type = tmp_gp.US_BUSINESS_TYPE
                    AND tmp_ep.risk_location_state = tmp_gp.RiskLocationStateCode
                    AND tmp_ep.drg_reserve_mapping_key = tmp_gp.DRG_RESERVEMAPPINGKEY
                    AND tmp_ep.drg_policy_product = tmp_gp.DRG_POLICY_PRODUCT
                    AND tmp_ep.drg_goal_product_grp = tmp_gp.DRG_GOAL_PRODUCT_GRP
                    AND tmp_ep.drg_plan_group = tmp_gp.DRG_PLAN_GROUP
                    AND tmp_ep.drg_line_of_business = tmp_gp.DRG_LINE_OF_BUSINESS
                    AND tmp_ep.drg_assumed_business = tmp_gp.DRG_ASSUMEDBUSINESS
                    AND isnull(tmp_ep.drg_type_of_org_id, -9999) = isnull(tmp_gp.DRG_v_type_of_org_id, -9999)
                    AND tmp_ep.drg_policy_inception_date = tmp_gp.DRG_PolicyInceptionDate
                    AND tmp_ep.drg_policy_expiry_date = tmp_gp.DRG_PolicyExpiryDate
                    AND tmp_ep.solvency_II_regulatory_key = tmp_gp.solvency_II_regulatory_key
                    AND isnull(tmp_ep.MBU, '-99') = isnull(tmp_gp.MBU, '-99')
                    AND isnull(tmp_ep.L01, '-99') = isnull(tmp_gp.L01, '-99')
                    AND isnull(tmp_ep.L02, '-99') = isnull(tmp_gp.L02, '-99')
                    AND isnull(tmp_ep.L03, '-99') = isnull(tmp_gp.L03, '-99')
                    AND isnull(tmp_ep.L04, '-99') = isnull(tmp_gp.L04, '-99')
                    AND isnull(tmp_ep.L05, '-99') = isnull(tmp_gp.L05, '-99')
                    AND isnull(tmp_ep.L06, '-99') = isnull(tmp_gp.L06, '-99')
                    AND isnull(tmp_ep.L07, '-99') = isnull(tmp_gp.L07, '-99')
                    AND isnull(tmp_ep.L08, '-99') = isnull(tmp_gp.L08, '-99')
                    AND isnull(tmp_ep.L09, '-99') = isnull(tmp_gp.L09, '-99')
                    AND isnull(tmp_ep.L10, '-99') = isnull(tmp_gp.L10, '-99')
                    AND isnull(tmp_ep.GD1, '-99') = isnull(tmp_gp.GD1, '-99')
                    AND isnull(tmp_ep.GD8, '-99') = isnull(tmp_gp.GD8, '-99')
                    AND isnull(tmp_ep.RPTCURR1_CD, '-99') = isnull(tmp_gp.RPTCURR1_CD, '-99')
                    AND isnull(tmp_ep.RPTCURR2_CD, '-99') = isnull(tmp_gp.RPTCURR2_CD, '-99')
                    AND isnull(tmp_ep.REINSDESIGNATIONCODE1,'-99') = isnull(tmp_gp.REINSDESIGNATIONCODE1,'-99')
                    AND isnull(tmp_ep.REINSDESIGNATIONCODE2,'-99') = isnull(tmp_gp.REINSDESIGNATIONCODE2,'-99')
                    AND isnull(tmp_ep.ORIGN_BRKR_CD,'-99') = isnull(tmp_gp.ORIGN_BRKR_CD,'-99')
                    AND tmp_ep.TransactionREVCD = tmp_GP.TransactionREVCD
                    
        WHERE tmp_ep.accounting_period > @v_start_period

        SET @v_rows_processed = ROWCOUNT_BIG()

        /******************************************************************
        Add premium data to aw_edw.legacy.darwin_premiums from aw_edw.legacy.darwin_gross_premiums table
        where no earnings data exists in the aw_edw.dbo.darwin_earned_premiums table for the accounting period
        ********************************************************************/

        INSERT INTO aw_edw.legacy.darwin_premiums
        
			  ([Policy Number]
			,  AccountingPeriod
			,  NullHandler
			,  [Accounting Period Date]
			,  OriginalCurrencyCode
			,  TransactionBranchCode
			,  TransactionBranchName
			,  TransactionBranchGroup
			,  ParticipantCode
			,  ParticipantName
			,  CededPolicyNumber
			,  PolicySectionDetailCode
			,  TransactionASLOB
			,  AssumedDirectFlag
			,  RiskLocationState
			,  RiskLocationStateCode
			,  RiskLocationCountry
			,  TransactionInsurerCode
			,  TransactionInsurerName
			,  [Earned Premium (USD)]
			,  [Earned Ceded Premium (USD)]
			,  [Earned Premium Plus Earned Ceded (USD)]
			,  [Earned Premium (Original)]
			,  [Earned Ceded Premium (Original)]
			,  [Earned Acquisition Cost (USD)]
			,  [Earned Ceded Acquisition Cost (USD)]
			,  [Earned Acquisition Cost (Original)] 
			,  [Earned Ceded Acquisition Cost (Original)]
			,  FinProdGroup
			,  ReserveGroup
			,  TransactionLOBCode
			,  TransactionLOBName
			,  TXN_PROD_DEPT_CD
			,  TXN_PROD_DEPT_NAME
			,  US_BUSINESS_TYPE
			,  DRG_RESERVEMAPPINGKEY
			,  DRG_POLICY_PRODUCT
			,  DRG_GOAL_PRODUCT_GRP
			,  DRG_PLAN_GROUP
			,  DRG_LINE_OF_BUSINESS
			,  DRG_ASSUMEDBUSINESS
			,  DRG_v_type_of_org_id
			,  DRG_PolicyInceptionDate
			,  DRG_PolicyExpiryDate
			,  DRG_COVERAGE
			,  [Premium (USD)]
			,  [Ceded Premium (USD)]
			,  PremiumPlusCeded
			,  [Net Premium (USD)]
			,  [Ceded Net Premium (USD)]
			,  [Ceding Commission (USD)]
			,  [Brokerage (USD)]
			,  [Ceded Brokerage (USD)]
			,  [Commission (USD)]
			,  [Ceded Commission (USD)]
			,  [Acquisition Cost (USD)]
			,  [Ceded Acquisition Cost (USD)]
			,  [Premium (Original)]
			,  [Commission (Original)]
			,  [Acquisition Cost (Original)]
			,  [AWAC RI Override (USD)]
			,  [Ceded AWAC RI Override (USD)]
			,  [Ceded Tax (USD)]
			,  [Ceded Premium Tax Deduction (USD)]
			,  [Ceded Premium (Original)]
			,  [Ceded Net Premium (Original)]
			,  [Ceded Acquisition Cost (Original)]
			,  [Ceding Commission (Original)]
			,  AdjAccountPeriod
			,  ICP
			,  ICP_FLAG
			,  RIPolicySectionDetailCode
			,  TransactionAssuredCode
			,  TransactionAssuredName
			,  RIPolicySectionName
			,  TransactionICPFlag
			,  TransactionICP
			,  [Earned Misc Fee (USD)]
			,  [Earned Misc Fee (Original)]
			,  SUBJECTPREMIUMEARNED
			,  SUBJECTPREMIUM
			,  SUBJECTPREMIUMEARNED_ORIG
			,  SUBJECTPREMIUM_ORIG
			,  solvency_II_regulatory_key
			,  MBU
			,  L01
			,  L02
			,  L03
			,  L04
			,  L05
			,  L06
			,  L07
			,  L08
			,  L09
			,  L10
			,  GD1
			,  GD8
			,  RPTCURR1_CD
			,  RPTCURR1
			,  RPTCURR2_CD
			,  RPTCURR2
			,  EarnedPremRPTCURR1
			,  EarnedAcquisitionCostRPTCURR1
			,  EarnedCededPremRPTCURR1
			,  EarnedCededAcquisitionCostRPTCURR1
			,  EarnedSubjectPremRPTCURR1
			,  EarnedPremRPTCURR2
			,  EarnedAcquisitionCostRPTCURR2
			,  EarnedCededPremRPTCURR2
			,  EarnedCededAcquisitionCostRPTCURR2
			,  EarnedSubjectPremRPTCURR2
			,  BROKERAGE 
			,  AWAC_RI_OVERRIDE 
			,  REINSDESIGNATIONCODE1 
			,  REINSDESIGNATIONCODE2 
			,  ORIGN_BRKR_CD		
			,  TransactionREVCD		
			
			)
			  
        SELECT  TMP_GP.PolicyNumber, 
                TMP_GP.AccountPeriod, 
                'XXXX' AS NullHandler, 
                CAST(RIGHT(TMP_GP.AccountPeriod,  2) + '/01/' + LEFT(TMP_GP.AccountPeriod,  4) AS DATETIME) AS [Accounting Period Date], 
                TMP_GP.OriginalCurrencyCode, 
                TMP_GP.TransactionBranchCode, 
                TMP_GP.TransactionBranchName, 
                TMP_GP.TransactionBranchGroup, 
                TMP_GP.ParticipantCode, 
                TMP_GP.ParticipantName, 
                TMP_GP.CededPolicyNumber, 
                TMP_GP.PolicySectionDetailCode, 
                TMP_GP.TRANSACTION_ASLOB_NAME, 
                TMP_GP.AssumedDirectFlag, 
                TMP_GP.RiskLocationState, 
                TMP_GP.RiskLocationStateCode, 
                TMP_GP.RiskLocationCountry, 
                TMP_GP.TransactionInsurerCode, 
                TMP_GP.TransactionInsurerName, 

                0 AS [Earned Premium (USD)], 
                0 AS [Earned Ceded Premium (USD)], 
                0 AS [Earned Premium Plus Earned Ceded (USD)], 
                0 AS [Earned Premium (Original)], 
                0 AS [Earned Ceded Premium (Original)], 
                0 AS [Earned Acquisition Cost (USD)], 
                0 AS [Earned Ceded Acquisition Cost (USD)], 
                0 AS [Earned Acquisition Cost (Original)], 
                0 AS [Earned Ceded Acquisition Cost (Original)], 

                TMP_GP.FinProdGroup, 
                TMP_GP.ReserveGroup, 
                TMP_GP.TransactionLOBCode, 
                TMP_GP.TransactionLOBName, 
                TMP_GP.TransactionProdDeptCode, 
                TMP_GP.TransactionProdDeptName, 
                TMP_GP.US_BUSINESS_TYPE, 
                TMP_GP.DRG_RESERVEMAPPINGKEY, 
                TMP_GP.DRG_POLICY_PRODUCT, 
                TMP_GP.DRG_GOAL_PRODUCT_GRP, 
                TMP_GP.DRG_PLAN_GROUP, 
                TMP_GP.DRG_LINE_OF_BUSINESS, 
                TMP_GP.DRG_ASSUMEDBUSINESS, 
                TMP_GP.DRG_v_type_of_org_id, 
                CAST(TMP_GP.DRG_PolicyInceptionDate AS DATETIME) AS DRG_PolicyInceptionDate, 
                CAST(TMP_GP.DRG_PolicyExpiryDate AS DATETIME) AS DRG_PolicyExpiryDate, 
                TMP_GP.DRG_COVERAGE, 

                tmp_GP.C2 AS [Premium (USD)], 
                tmp_GP.C4 AS [Ceded Premium (USD)], 
                tmp_GP.C5 AS PremiumPlusCeded, 
                tmp_GP.C6 AS [Net Premium (USD)], 
                tmp_GP.C7 AS [Ceded Net Premium (USD)], 
                tmp_GP.C8 AS [Ceding Commission (USD)], 
                tmp_GP.C9 AS [Brokerage (USD)], 
                tmp_GP.C10 AS [Ceded Brokerage (USD)], 
                tmp_GP.C11 AS [Commission (USD)], 
                tmp_GP.C12 AS [Ceded Commission (USD)], 
                tmp_GP.C13 AS [Acquisition Cost (USD)], 
                tmp_GP.C14 AS [Ceded Acquisition Cost (USD)], 
                tmp_GP.C15 AS [Premium (Original)], 
                tmp_GP.C16  AS [Commission (Original)], 
                tmp_GP.C17 AS [Acquisition Cost (Original)], 
                tmp_GP.AWAC_RI_OVERRIDE_USD, 
                tmp_GP.CEDED_AWAC_RI_OVERRRIDE_USD, 
                tmp_GP.CEDED_TAX_USD, 
                tmp_GP.CEDED_PREM_TAX_DED_USD, 
                tmp_GP.CEDED_PREM_ORIG, 
                tmp_GP.CEDED_NET_PREM_ORIG, 
                tmp_GP.CEDED_ACQUISITION_COST_ORIG, 
                tmp_GP.CEDING_COMMISSION_ORIG,  
                
                TMP_GP.AdjAccountPeriod, 
                TMP_GP.ICP, 
                TMP_GP.ICP_FLAG, 
                
                TMP_GP.RIPolicySectionDetailCode, 
                TMP_GP.TransactionAssuredCode, 
                TMP_GP.TransactionAssuredName, 
                TMP_GP.RIPolicySectionName, 
                TMP_GP.TransactionICPFlag, 
                TMP_GP.TransactionICP, 

                0 AS [Earned Misc Fee (USD)], 
                0 AS [Earned Misc Fee (Original)], 
                0 AS SUBJECTPREMIUMEARNED, 
                tmp_GP.SUBJECTPREMIUM_USD, 
                0 AS SUBJECTPREMIUMEARNED_ORIG, 
                tmp_GP.SUBJECTPREMIUM, 
                tmp_GP.solvency_II_regulatory_key, 
                tmp_GP.MBU, 
                tmp_GP.L01, 
                tmp_GP.L02, 
                tmp_GP.L03, 
                tmp_GP.L04, 
                tmp_GP.L05, 
                tmp_GP.L06, 
                tmp_GP.L07, 
                tmp_GP.L08, 
                tmp_GP.L09, 
                tmp_GP.L10, 
                tmp_GP.GD1, 
                tmp_GP.GD8, 
                tmp_GP.RPTCURR1_CD, 
                tmp_GP.RPTCURR1, 
                tmp_GP.RPTCURR2_CD, 
                tmp_GP.RPTCURR2, 
                0 AS EarnedPremRPTCURR1, 
                0 AS EarnedAcquisitionCostRPTCURR1, 
                0 AS EarnedCededPremRPTCURR1, 
                0 AS EarnedCededAcquisitionCostRPTCURR1, 
                0 AS EarnedSubjectPremRPTCURR1, 
                0 AS EarnedPremRPTCURR2, 
                0 AS EarnedAcquisitionCostRPTCURR2, 
                0 AS EarnedCededPremRPTCURR2, 
                0 AS EarnedCededAcquisitionCostRPTCURR2, 
                0 AS EarnedSubjectPremRPTCURR2,
                tmp_GP.BROKERAGE,
                tmp_GP.AWAC_RI_OVERRIDE,
                tmp_GP.REINSDESIGNATIONCODE1,  
                tmp_GP.REINSDESIGNATIONCODE2, 
                tmp_GP.ORIGN_BRKR_CD,
                tmp_GP.TransactionREVCD 

        FROM    aw_edw.legacy.darwin_gross_premiums tmp_GP
        
                LEFT OUTER JOIN aw_edw.legacy.darwin_earned_premiums tmp_ep
                
                     ON tmp_GP.PolicySectionDetailCode = tmp_ep.policy_section_detail_code
                    AND tmp_GP.RIPolicySectionDetailCode = tmp_ep.ri_policy_section_detail_code
                    AND tmp_GP.PolicyNumber = tmp_ep.policy_number
                    AND tmp_gp.DRG_COVERAGE = tmp_ep.drg_coverage
                    AND tmp_GP.ParticipantCode = tmp_ep.participant_code
                    AND tmp_GP.OriginalCurrencyCode = tmp_ep.original_currency_code
                    AND tmp_GP.TRANSACTION_ASLOB_NAME = tmp_ep.transaction_aslob
                    AND tmp_GP.TransactionBranchCode = tmp_ep.transaction_branch_code
                    AND tmp_GP.TransactionInsurerCode = tmp_ep.transaction_insurer_code
                    AND tmp_GP.TransactionAssuredCode = tmp_ep.transaction_assured_code
                    AND tmp_GP.TransactionProdDeptCode = tmp_ep.drg_txn_prod_dept_code
                    AND tmp_GP.TransactionLOBCode = tmp_ep.transaction_lob_code
                    AND tmp_GP.TransactionICPFlag = tmp_ep.transaction_icp_flag
                    AND tmp_GP.TransactionICP = tmp_ep.transaction_icp
                    AND tmp_GP.AccountPeriod = tmp_ep.accounting_period
                    AND tmp_GP.AdjAccountPeriod = tmp_ep.adj_account_period
                    AND tmp_gp.FinProdGroup = tmp_ep.fin_prod_group
                    AND tmp_gp.US_BUSINESS_TYPE = tmp_ep.us_business_type
                    AND tmp_gp.RiskLocationStateCode = tmp_ep.risk_location_state
                    AND tmp_gp.DRG_RESERVEMAPPINGKEY = tmp_ep.drg_reserve_mapping_key
                    AND tmp_gp.DRG_POLICY_PRODUCT = tmp_ep.drg_policy_product
                    AND tmp_gp.DRG_GOAL_PRODUCT_GRP = tmp_ep.drg_goal_product_grp
                    AND tmp_gp.DRG_PLAN_GROUP = tmp_ep.drg_plan_group
                    AND tmp_gp.DRG_LINE_OF_BUSINESS = tmp_ep.drg_line_of_business
                    AND tmp_gp.DRG_ASSUMEDBUSINESS = tmp_ep.drg_assumed_business
                    AND isnull(tmp_gp.DRG_v_type_of_org_id, -9999) = isnull(tmp_ep.drg_type_of_org_id, -9999)
                    AND tmp_gp.DRG_PolicyInceptionDate = tmp_ep.drg_policy_inception_date
                    AND tmp_gp.DRG_PolicyExpiryDate = tmp_ep.drg_policy_expiry_date
                    AND tmp_gp.solvency_II_regulatory_key = tmp_ep.solvency_II_regulatory_key
                    AND isnull(tmp_ep.MBU, '-99') = isnull(tmp_gp.MBU, '-99')
                    AND isnull(tmp_ep.L01, '-99') = isnull(tmp_gp.L01, '-99')
                    AND isnull(tmp_ep.L02, '-99') = isnull(tmp_gp.L02, '-99')
                    AND isnull(tmp_ep.L03, '-99') = isnull(tmp_gp.L03, '-99')
                    AND isnull(tmp_ep.L04, '-99') = isnull(tmp_gp.L04, '-99')
                    AND isnull(tmp_ep.L05, '-99') = isnull(tmp_gp.L05, '-99')
                    AND isnull(tmp_ep.L06, '-99') = isnull(tmp_gp.L06, '-99')
                    AND isnull(tmp_ep.L07, '-99') = isnull(tmp_gp.L07, '-99')
                    AND isnull(tmp_ep.L08, '-99') = isnull(tmp_gp.L08, '-99')
                    AND isnull(tmp_ep.L09, '-99') = isnull(tmp_gp.L09, '-99')
                    AND isnull(tmp_ep.L10, '-99') = isnull(tmp_gp.L10, '-99')
                    AND isnull(tmp_ep.GD1, '-99') = isnull(tmp_gp.GD1, '-99')
                    AND isnull(tmp_ep.GD8, '-99') = isnull(tmp_gp.GD8, '-99')
                    AND isnull(tmp_ep.RPTCURR1_CD, '-99') = isnull(tmp_gp.RPTCURR1_CD, '-99')
                    AND isnull(tmp_ep.RPTCURR2_CD, '-99') = isnull(tmp_gp.RPTCURR2_CD, '-99')
                    AND isnull(tmp_ep.REINSDESIGNATIONCODE1,'-99') = isnull(tmp_gp.REINSDESIGNATIONCODE1,'-99')
                    AND isnull(tmp_ep.REINSDESIGNATIONCODE2,'-99') = isnull(tmp_gp.REINSDESIGNATIONCODE2,'-99')
                    AND isnull(tmp_ep.ORIGN_BRKR_CD,'-99') = isnull(tmp_gp.ORIGN_BRKR_CD,'-99')
                    AND tmp_GP.TransactionREVCD = tmp_ep.TransactionREVCD
                    
        WHERE tmp_GP.AccountPeriod > @v_start_period and tmp_ep.policy_section_detail_code is null
        
			/*Gather info for etl_controller*/
			
        SET @v_rows_processed = @v_rows_processed + ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id, 
                                         @v_max_event_id)
            
		SELECT @v_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

            /*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name, 
            @pn_rows_processed = @v_rows_processed, 
            @pdt_data_datetime = @v_data_datetime, 
            @pdt_process_start_datetime = @v_process_start_datetime, 
            @pdt_process_end_datetime = @v_process_end_datetime, 
            @pn_error_number = @v_error,  @ps_comment = NULL, 
            @pn_max_processed_event_id = @v_max_event_id							
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Loading destination_table_name between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

			/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name, 
            @pn_rows_processed = @v_rows_processed, 
            @pdt_process_start_datetime = @v_process_start_datetime, 
            @pdt_data_datetime = @v_data_datetime, 
            @pdt_process_end_datetime = @v_process_end_datetime, 
            @pn_error_number = @v_error,  @ps_comment = @v_user_message, 
            @pn_max_processed_event_id = @v_max_event_id

			/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name, 
            @object_name = @v_object_name,  @user_message = @v_user_message, 
            @status = 0,  @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message,  @v_error_severity,  @v_error_state )

    END CATCH	

