-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_underwriting_genius


CREATE PROC [dbo].[usp_load_rs_direct_underwriting_genius]
----------------------------------------------------------------------------  
-- Author:    N Reilly  
-- Date:   Jul 15 2010   
-- Description:  Loads records into EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING
-- Revision:   Sep 16 2011 - added NCB as brokerage
-- MS 08/03/2012 - Added REINSDESIGNATIONCODE1, REINSDESIGNATIONCODE2 columns
-- TAP 01/30/2013 - Change to truncate table and insert into for RS_DIRECT_UNDERWRITING
-- TQ 02/26/2013 - revised logic 
-- As per Lee Dwyer LIO should be a commission rather than Ins Tax Dediuction, as well as an acquisition cost
-- PRG and MGT should be a) deductions and b) brokerage and c) acquisition costs so they get DAC'd 
-- SWZ should be same as IPT - additive
-- TQ 04/29/2013 - revised logic as per below
-- Remove MGT as INS Tax Deduction
-- Remove PRG as INS Tax Deduction
-- Ensure GSA is INS Tax Addition, NOT Deduction and not Acquisition Costs
-- Ensure GBD is INS Tax Addition, NOT Deduction and not Acquisition Costs
-- TQ 29-Jul-2013 Add LIN (Lead Insurer Inwards Addition) as as a negative acquisition cost - also as commission receivable - no ceded LIN
-- Robert Mc Gonigle 31-Oct-2014 Correct Signed Line percentage for AWE activity report
--                               INC0175856, CCB 4318, AccuRev 1025, Kanban 1278.
-- Robert Mc Gonigle 26-Feb-2015 Fully qualified references to partition_manager table.
--                               AccuRev 1266.
-- Tom Quinn 05-Jul-2016 Added TXN_PROD_DEPT_CD and TXN_PROD_DEPT_NM to get values rather than using policy and then updating
-- Tom Quinn 18-Oct-2016 Added logic for FSL and TRR - exclude in tax addition and include in premium
-- Gray Eastaugh 2017-03-22	Added Logic for new GST codes from Genius
--	GE	2017-06-08	Added an insert of the existing Premium data on the current partition to remove logic from SQL prep job
-- JJ	2021-02-08	disabled the main insert
--	01/24/2025  Vl.Savchuk			Get rid of _IN tables
----------------------------------------------------------------------------'  
AS
    SET NOCOUNT ON;  
    SET XACT_ABORT ON;  
  
    DECLARE @vs_process_name VARCHAR(100) , -- sproc/process doing the work  
        @vn_last_processed_event_id BIGINT ,
        @vn_max_processed_event_id BIGINT ,
        @vn_max_external_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME , -- run start time  
        @vdt_process_end_datetime DATETIME , -- run end time  
        @vn_rows_processed BIGINT , -- rows inserted  
        @vdt_data_datetime DATETIME , -- data processed up to  
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT;   
  
    SET @vn_error = 0;  
    SET @vs_process_name = 'legacy.usp_load_rs_direct_underwriting_genius';   
  
    SET @vn_rows_processed = 0;  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;  
  
    SELECT  @vn_max_processed_event_id = max_processed_event_id
    FROM    ETL.dbo.etl_controller
    WHERE   process_name = @vs_process_name;  
	
    BEGIN TRY  

        BEGIN TRANSACTION;  
  
  --      DECLARE @vdt_partition_date DATETIME;
  --      SELECT  @vdt_partition_date = current_partition_date
  --      FROM    EDW_PREPROD.dbo.partition_manager
  --      WHERE   table_name = 'ALL';

  --      TRUNCATE TABLE EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_IN; 

		---- Seed the IN table with the existing Premium source data as it was just removed above and won't be reloaded until EDW2 load finishes later in the day
		--INSERT INTO EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING_IN 
		--	SELECT * FROM EDW_PREPROD.whsusr.RS_DIRECT_UNDERWRITING WHERE source_key IN (5,6,7,8,9,10,11,13,17,18) 
		--	AND accounting_period_date>=(SELECT current_partition_date FROM EDW_PREPROD.dbo.partition_manager);


     --   INSERT  INTO EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING_IN
     --           ( DIRECT_MSTR_PLCY_OID ,
     --             CEDED_MSTR_PLCY_OID ,
     --             ACCOUNTED_FROM_DAY__OID ,
     --             ACCOUNTED_TO_DAY__OID ,
     --             ACCOUNTING_DAY__OID ,
     --             ACCOUNTING_PERIOD_MONTH__ ,
     --             ACC_SEQ_OID ,
     --             ENTRY_DATE_DAY__OID ,
     --             GROSS_RI_OID ,
     --             JRNL_OID ,
     --             ORIG_ORIG_CURR_OID ,
     --             PART_OID ,
     --             PAYEE_OID ,
     --             PREM_FLG_OID ,
     --             REPORTING_DAY__OID ,
     --             REV_CD_OID ,
     --             TRANSACTION_DATE_DAY__OID ,
     --             TXN_TYPE_OID ,
     --             ORIGN_BRKR_OID ,
     --             CLM_SECT_OID ,
     --             TXN_BRCH_OID ,
     --             TRANSACTION_ASSURED_OID ,
     --             TRANSACTION_BROKER_OID ,
     --             TRANSACTION_INSURER_OID ,
     --             NARRATIVE_OID ,
     --             ALLOC_STATUS_OID ,
     --             SETTLEMENT_ORIG_CURR_OID ,
     --             TRANSACTION_LOB_OID ,
     --             TRANSACTION_ASLOB_OID ,
     --             PREALLOCATION_GROUP_OID ,
     --             ADJ_ACCT_PERIOD_MONTH__OI ,
     --             TRANSACTION_DATE ,
     --             TRANSACTION_REFERENCE ,
     --             AUDIT_NBR ,
     --             TOTAL_EARNINGS_DAYS ,
     --             EARNINGS_START_DATE ,
     --             EARNINGS_END_DATE ,
     --             STATSHEADERSEQ ,
     --             StatsSecSeq ,
     --             StatsAmtSeq ,
     --             StatsLedgerSeq ,
     --             StatsPostingSeq ,
     --             TRANS_DESC ,
     --             TRANS_REF1 ,
     --             TRANS_REF2 ,
     --             SETTL_DUE_DT ,
     --             TRANSACTIONICPFLAG ,
     --             TRANSACTIONICP ,
     --             MISC_EXP ,
     --             MISC_EXP_USD ,
     --             DIRECT_TAX ,
     --             CLSD_AMT_ORIG ,
     --             WRITE_OFF_AMT_ORIG ,
     --             WRITEOFFAMTSETT ,
     --             WRITE_OFF_AMT_USD ,
     --             CLSD_AMT_USD ,
     --             SETTLE_EXC_DIFF_USD ,
     --             TOT_ALLOC_AMT_ORIG ,
     --             TOT_ALLOC_AMT_USD ,
     --             TOT_UNALLOCATED_ORIG_CALC ,
     --             TOT_UNALLOCATED_USD_CALC ,
     --             DIRECT_TAX_USD ,
     --             CEDING_FUNDS_WH ,
     --             CEDING_FUNDS_WH_USD ,
     --             CEDING_RNDNG_ERR ,
     --             ACQUISITIONCOST ,
     --             ACQUISITION_COST_USD ,
     --             AWAC_RI_OVERRIDE ,
     --             AWAC_RI_OVERRIDE_USD ,
     --             BROKERAGEUSD ,
     --             CEDED_ACQUISITION_COST ,
     --             CEDED_ACQUISITION_COST_US ,
     --             CEDED_AWAC_RI_OVERRIDE ,
     --             CEDED_AWAC_RI_OVERRRIDE_U ,
     --             CEDED_BROKERAGE ,
     --             CEDED_BROKERAGE_USD ,
     --             CEDED_COMMISSION ,
     --             CEDED_COMMISSION_USD ,
     --             AUTH_CLM_PD ,
     --             AUTH_CLM_PD_RI ,
     --             AUTH_CLM_PD_RIUSD ,
     --             AUTH_CLM_PD_USD ,
     --             CEDING_COMMISSION ,
     --             CEDING_COMMISSION_USD ,
     --             CEDED_INSURANCE_TAX ,
     --             CEDED_INSURANCE_TAX__USD_ ,
     --             PREMIUM_TAX ,
     --             PREMIUM_TAX_USD ,
     --             RNDNG_ERR ,
     --             RNDNG_ERR_USD ,
     --             CEDED_FEE_INCOME ,
     --             CEDED_FEE_INCOME_USD ,
     --             CEDED_FET_DED ,
     --             CEDED_FET_DED_USD ,
     --             CEDED_MISC_EXP ,
     --             CEDED_MISC_EXP_USD ,
     --             CEDED_PREM_TAX_AS_DED ,
     --             CEDED_PREM_TAX_DED_USD ,
     --             TOT_UNALLOCATED_ORIG ,
     --             TOT_UNALLOCATED_USD ,
     --             BROKERAGE ,
     --             CEDING_RNDNG_ERR_USD ,
     --             CEDEDPREMIUM ,
     --             CEDEDPREMIUMUSD ,
     --             COMMISION ,
     --             COMMISSIONUSD ,
     --             FINANCIALS_EXCHANGE_RATE ,
     --             INSURANCE_PREMIUM_TAX ,
     --             INSURANCE_PREMIUM_TAX_USD ,
     --             INSURANCE_TAX ,
     --             INS_TX_ADD_ORIG ,
     --             INS_TX_ADD_USD ,
     --             INS_TX_DED_ORIG ,
     --             INS_TX_DED_USD ,
     --             INSURANCE_TAX_USD ,
     --             LAE ,
     --             LAE_USD ,
     --             NETPREMIUM ,
     --             NETPREMIUMUSD ,
     --             PREMIUM ,
     --             PREMIUMUSD ,
     --             SHARE_OF_WHOLE_PCT ,
     --             TRANSACTION_AMOUNT ,
     --             TRANSACTION_AMOUNT__USD_ ,
     --             CEDED_TAX_USD ,
     --             CEDED_INS_TAX_ADD_ORIG ,
     --             CEDED_INS_TAX_ADD_USD ,
     --             CEDED_INS_TAX_DEDUCT_ORIG ,
     --             CEDED_INS_TAX_DEDUCT_USD ,
     --             CEDED_TAX ,
     --             FEE_INCOME ,
     --             FEE_INCOME_USD ,
     --             FET_DEDUTION ,
     --             CEDEDNETPREMIUM ,
     --             CEDEDNETPREMIUMUSD ,
     --             FET_DEDUTION_USD ,
     --             FUNDS_WH ,
     --             FUNDS_WH_USD ,
     --             CEDED_LAE ,
     --             CEDED_LAE_USD ,
     --             CEDED_PREMIUM_PERCENTAGE ,
     --             SIGN_LN_PCT ,
     --             ACTL_SGN_LN_PCT ,
     --             ACTL_SGN_ORDER_PCT ,
     --             TREATY_CLAWBACK ,
     --             FAC_CLAWBACK ,
     --             TREATY_CLAWBACK_USD ,
     --             FAC_CLAWBACK_USD ,
     --             GST_TX_ADD_ORIG ,
     --             GST_TX_ADD_USD ,
     --             GST_TX_DED_ORIG ,
     --             GST_TX_DED_USD ,
     --             CEDED_GST_TX_ADD_ORIG ,
     --             CEDED_GST_TX_ADD_USD ,
     --             CEDED_GST_TX_DEDUCT_ORIG ,
     --             CEDED_GST_TX_DEDUCT_USD ,
     --             accounting_period_date ,
     --             source_key ,
     --             is_procede ,
     --             TXN_PROD_DEPT_CD ,
     --             TXN_PROD_DEPT_NM
			  --  )
     --           SELECT  CAST(s.DIRECT_MSTR_PLCY_OID AS VARCHAR(30)) AS DIRECT_MSTR_PLCY_OID ,
     --                   CAST(s.CEDED_MSTR_PLCY_OID AS VARCHAR(100)) AS CEDED_MSTR_PLCY_OID ,
     --                   CAST(s.ACCOUNTED_FROM_DAY__OID AS VARCHAR(10)) AS ACCOUNTED_FROM_DAY__OID ,
     --                   CAST(s.ACCOUNTED_TO_DAY__OID AS VARCHAR(10)) AS ACCOUNTED_TO_DAY__OID ,
     --                   CAST(s.ACCOUNTING_DAY__OID AS VARCHAR(10)) AS ACCOUNTING_DAY__OID ,
     --                   CAST(s.ACCOUNTING_PERIOD_MONTH__ AS VARCHAR(10)) AS ACCOUNTING_PERIOD_MONTH__ ,
     --                   CAST(s.ACC_SEQ_OID AS VARCHAR(10)) AS ACC_SEQ_OID ,
     --                   CAST(s.ENTRY_DATE_DAY__OID AS VARCHAR(10)) AS ENTRY_DATE_DAY__OID ,
     --                   CAST(s.GROSS_RI_OID AS VARCHAR(10)) AS GROSS_RI_OID ,
     --                   CAST(s.JRNL_OID AS VARCHAR(10)) AS JRNL_OID ,
     --                   CAST(s.ORIG_ORIG_CURR_OID AS VARCHAR(10)) AS ORIG_ORIG_CURR_OID ,
     --                   CAST(s.PART_OID AS VARCHAR(30)) AS PART_OID ,
     --                   CAST(s.PAYEE_OID AS VARCHAR(10)) AS PAYEE_OID ,
     --                   CAST(s.PREM_FLG_OID AS VARCHAR(10)) AS PREM_FLG_OID ,
     --                   CAST(s.REPORTING_DAY__OID AS VARCHAR(10)) AS REPORTING_DAY__OID ,
     --                   CAST(s.REV_CD_OID AS VARCHAR(10)) AS REV_CD_OID ,
     --                   CAST(s.TRANSACTION_DATE_DAY__OID AS VARCHAR(10)) AS TRANSACTION_DATE_DAY__OID ,
     --                   CAST(s.TXN_TYPE_OID AS VARCHAR(10)) AS TXN_TYPE_OID ,
     --                   CAST(s.ORIGN_BRKR_OID AS VARCHAR(10)) AS ORIGN_BRKR_OID ,
     --                   CAST(s.CLM_SECT_OID AS VARCHAR(30)) AS CLM_SECT_OID ,
     --                   CAST(s.TXN_BRCH_OID AS VARCHAR(10)) AS TXN_BRCH_OID ,
     --                   CAST(s.TRANSACTION_ASSURED_OID AS VARCHAR(10)) AS TRANSACTION_ASSURED_OID ,
     --                   CAST(s.TRANSACTION_BROKER_OID AS VARCHAR(10)) AS TRANSACTION_BROKER_OID ,
     --                   CAST(s.TRANSACTION_INSURER_OID AS VARCHAR(10)) AS TRANSACTION_INSURER_OID ,
     --                   CAST(s.NARRATIVE_OID AS VARCHAR(10)) AS NARRATIVE_OID ,
     --                   CAST(s.ALLOC_STATUS_OID AS VARCHAR(10)) AS ALLOC_STATUS_OID ,
     --                   CAST(s.SETTLEMENT_ORIG_CURR_OID AS VARCHAR(10)) AS SETTLEMENT_ORIG_CURR_OID ,
     --                   CAST(s.TRANSACTION_LOB_OID AS VARCHAR(10)) AS TRANSACTION_LOB_OID ,
     --                   CAST(s.TRANSACTION_ASLOB_OID AS VARCHAR(10)) AS TRANSACTION_ASLOB_OID ,
     --                   CAST(s.PREALLOCATION_GROUP_OID AS VARCHAR(10)) AS PREALLOCATION_GROUP_OID ,
     --                   CAST(s.ADJ_ACCT_PERIOD_MONTH__OI AS VARCHAR(10)) AS ADJ_ACCT_PERIOD_MONTH__OI ,
     --                   s.TRANSACTION_DATE AS TRANSACTION_DATE ,
     --                   CAST(s.TRANSACTION_REFERENCE AS VARCHAR(255)) AS TRANSACTION_REFERENCE ,
     --                   CAST(s.AUDIT_NBR AS VARCHAR(255)) AS AUDIT_NBR ,
     --                   CAST(s.TOTAL_EARNINGS_DAYS AS DECIMAL(20, 2)) AS TOTAL_EARNINGS_DAYS ,
     --                   s.EARNINGS_START_DATE AS EARNINGS_START_DATE ,
     --                   s.EARNINGS_END_DATE AS EARNINGS_END_DATE ,
     --                   CAST(s.STATSHEADERSEQ AS VARCHAR(255)) AS STATSHEADERSEQ ,
     --                   CAST(s.StatsSecSeq AS VARCHAR(255)) AS StatsSecSeq ,
     --                   CAST(s.StatsAmtSeq AS VARCHAR(255)) AS StatsAmtSeq ,
     --                   CAST(s.StatsLedgerSeq AS VARCHAR(255)) AS StatsLedgerSeq ,
     --                   CAST(s.StatsPostingSeq AS VARCHAR(255)) AS StatsPostingSeq ,
     --                   CAST(s.TRANS_DESC AS VARCHAR(255)) AS TRANS_DESC ,
     --                   CAST(s.TRANS_REF1 AS VARCHAR(255)) AS TRANS_REF1 ,
     --                   RTRIM(CAST(s.TRANS_REF2 AS VARCHAR(255))) AS TRANS_REF2 ,
     --                   s.SETTL_DUE_DT AS SETTL_DUE_DT ,
     --                   CAST(s.TRANSACTIONICPFLAG AS VARCHAR(255)) AS TRANSACTIONICPFLAG ,
     --                   CAST(s.TRANSACTIONICP AS DECIMAL(20, 2)) AS TRANSACTIONICP ,
     --                   CAST (SUM(s.MISC_EXP) AS DECIMAL(20, 2)) AS MISC_EXP ,
     --                   CAST (SUM(s.MISC_EXP_USD) AS DECIMAL(20, 2)) AS MISC_EXP_USD ,
     --                   CAST (SUM(s.DIRECT_TAX) AS DECIMAL(20, 2)) AS DIRECT_TAX ,
     --                   CAST (SUM(s.CLSD_AMT_ORIG) AS DECIMAL(20, 4)) AS CLSD_AMT_ORIG ,
     --                   CAST (SUM(s.WRITE_OFF_AMT_ORIG) AS DECIMAL(20, 4)) AS WRITE_OFF_AMT_ORIG ,
     --                   CAST (SUM(s.WRITEOFFAMTSETT) AS DECIMAL(20, 4)) AS WRITEOFFAMTSETT ,
     --                   CAST (SUM(s.WRITE_OFF_AMT_USD) AS DECIMAL(20, 4)) AS WRITE_OFF_AMT_USD ,
     --                   CAST (SUM(s.CLSD_AMT_USD) AS DECIMAL(20, 4)) AS CLSD_AMT_USD ,
     --                   CAST (SUM(s.SETTLE_EXC_DIFF_USD) AS DECIMAL(20, 4)) AS SETTLE_EXC_DIFF_USD ,
     --                   CAST (SUM(s.TOT_ALLOC_AMT_ORIG) AS DECIMAL(20, 4)) AS TOT_ALLOC_AMT_ORIG ,
     --                   CAST (SUM(s.TOT_ALLOC_AMT_USD) AS DECIMAL(20, 4)) AS TOT_ALLOC_AMT_USD ,
     --                   CAST (ISNULL(SUM(s.CLSD_AMT_ORIG), 0)
     --                   - ISNULL(SUM(s.TOT_ALLOC_AMT_ORIG), 0)
     --                   - ISNULL(SUM(s.WRITE_OFF_AMT_ORIG), 0) AS DECIMAL(20,
     --                                                         4)) AS TOT_UNALLOCATED_ORIG_CALC ,
     --                   CAST (ISNULL(SUM(s.CLSD_AMT_USD), 0)
     --                   - ISNULL(SUM(s.TOT_ALLOC_AMT_USD), 0)
     --                   - ISNULL(SUM(s.WRITE_OFF_AMT_USD), 0)
     --                   - ISNULL(SUM(s.SETTLE_EXC_DIFF_USD), 0) AS DECIMAL(20,
     --                                                         4)) AS TOT_UNALLOCATED_USD_CALC ,
     --                   CAST (SUM(s.DIRECT_TAX_USD) AS DECIMAL(20, 2)) AS DIRECT_TAX_USD ,
     --                   CAST (SUM(s.CEDING_FUNDS_WH) AS DECIMAL(20, 2)) AS CEDING_FUNDS_WH ,
     --                   CAST (SUM(s.CEDING_FUNDS_WH_USD) AS DECIMAL(20, 2)) AS CEDING_FUNDS_WH_USD ,
     --                   CAST (SUM(s.CEDING_RNDNG_ERR) AS DECIMAL(20, 2)) AS CEDING_RNDNG_ERR ,
     --                   CAST (SUM(s.ACQUISITIONCOST) AS DECIMAL(20, 2)) AS ACQUISITIONCOST ,
     --                   CAST (SUM(s.ACQUISITION_COST_USD) AS DECIMAL(20, 2)) AS ACQUISITION_COST_USD ,
     --                   CAST (SUM(s.AWAC_RI_OVERRIDE) AS DECIMAL(20, 2)) AS AWAC_RI_OVERRIDE ,
     --                   CAST (SUM(s.AWAC_RI_OVERRIDE_USD) AS DECIMAL(20, 2)) AS AWAC_RI_OVERRIDE_USD ,
     --                   CAST (SUM(s.BROKERAGEUSD) AS DECIMAL(20, 2)) AS BROKERAGEUSD ,
     --                   CAST (SUM(s.CEDED_ACQUISITION_COST) AS DECIMAL(20, 2)) AS CEDED_ACQUISITION_COST ,
     --                   CAST (SUM(s.CEDED_ACQUISITION_COST_US) AS DECIMAL(20,
     --                                                         2)) AS CEDED_ACQUISITION_COST_US ,
     --                   CAST (SUM(s.CEDED_AWAC_RI_OVERRIDE) AS DECIMAL(20, 2)) AS CEDED_AWAC_RI_OVERRIDE ,
     --                   CAST (SUM(s.CEDED_AWAC_RI_OVERRRIDE_U) AS DECIMAL(20,
     --                                                         2)) AS CEDED_AWAC_RI_OVERRRIDE_U ,
     --                   CAST (SUM(s.CEDED_BROKERAGE) AS DECIMAL(20, 2)) AS CEDED_BROKERAGE ,
     --                   CAST (SUM(s.CEDED_BROKERAGE_USD) AS DECIMAL(20, 2)) AS CEDED_BROKERAGE_USD ,
     --                   CAST (SUM(s.CEDED_COMMISSION) AS DECIMAL(20, 2)) AS CEDED_COMMISSION ,
     --                   CAST (SUM(s.CEDED_COMMISSION_USD) AS DECIMAL(20, 2)) AS CEDED_COMMISSION_USD ,
     --                   CAST (SUM(s.AUTH_CLM_PD) AS DECIMAL(20, 2)) AS AUTH_CLM_PD ,
     --                   CAST (SUM(s.AUTH_CLM_PD_RI) AS DECIMAL(20, 2)) AS AUTH_CLM_PD_RI ,
     --                   CAST (SUM(s.AUTH_CLM_PD_RIUSD) AS DECIMAL(20, 2)) AS AUTH_CLM_PD_RIUSD ,
     --                   CAST (SUM(s.AUTH_CLM_PD_USD) AS DECIMAL(20, 2)) AS AUTH_CLM_PD_USD ,
     --                   CAST (SUM(s.CEDING_COMMISSION) AS DECIMAL(20, 2)) AS CEDING_COMMISSION ,
     --                   CAST (SUM(s.CEDING_COMMISSION_USD) AS DECIMAL(20, 2)) AS CEDING_COMMISSION_USD ,
     --                   CAST (SUM(s.CEDED_INSURANCE_TAX) AS DECIMAL(20, 2)) AS CEDED_INSURANCE_TAX ,
     --                   CAST (SUM(s.CEDED_INSURANCE_TAX__USD_) AS DECIMAL(20,
     --                                                         2)) AS CEDED_INSURANCE_TAX__USD_ ,
     --                   CAST (SUM(s.PREMIUM_TAX) AS DECIMAL(20, 2)) AS PREMIUM_TAX ,
     --                   CAST (SUM(s.PREMIUM_TAX_USD) AS DECIMAL(20, 2)) AS PREMIUM_TAX_USD ,
     --                   CAST (SUM(s.RNDNG_ERR) AS DECIMAL(20, 2)) AS RNDNG_ERR ,
     --                   CAST (SUM(s.RNDNG_ERR_USD) AS DECIMAL(20, 2)) AS RNDNG_ERR_USD ,
     --                   CAST (SUM(s.CEDED_FEE_INCOME) AS DECIMAL(20, 2)) AS CEDED_FEE_INCOME ,
     --                   CAST (SUM(s.CEDED_FEE_INCOME_USD) AS DECIMAL(20, 2)) AS CEDED_FEE_INCOME_USD ,
     --                   CAST (SUM(s.CEDED_FET_DED) AS DECIMAL(20, 2)) AS CEDED_FET_DED ,
     --                   CAST (SUM(s.CEDED_FET_DED_USD) AS DECIMAL(20, 2)) AS CEDED_FET_DED_USD ,
     --                   CAST (SUM(s.CEDED_MISC_EXP) AS DECIMAL(20, 2)) AS CEDED_MISC_EXP ,
     --                   CAST (SUM(s.CEDED_MISC_EXP_USD) AS DECIMAL(20, 2)) AS CEDED_MISC_EXP_USD ,
     --                   CAST (SUM(s.CEDED_PREM_TAX_AS_DED) AS DECIMAL(20, 2)) AS CEDED_PREM_TAX_AS_DED ,
     --                   CAST (SUM(s.CEDED_PREM_TAX_DED_USD) AS DECIMAL(20, 2)) AS CEDED_PREM_TAX_DED_USD ,
     --                   CAST (SUM(s.TOT_UNALLOCATED_ORIG) AS DECIMAL(20, 2)) AS TOT_UNALLOCATED_ORIG ,
     --                   CAST (SUM(s.TOT_UNALLOCATED_USD) AS DECIMAL(20, 2)) AS TOT_UNALLOCATED_USD ,
     --                   CAST (SUM(s.BROKERAGE) AS DECIMAL(20, 2)) AS BROKERAGE ,
     --                   CAST (SUM(s.CEDING_RNDNG_ERR_USD) AS DECIMAL(20, 2)) AS CEDING_RNDNG_ERR_USD ,
     --                   CAST (SUM(s.CEDEDPREMIUM) AS DECIMAL(20, 2)) AS CEDEDPREMIUM ,
     --                   CAST (SUM(s.CEDEDPREMIUMUSD) AS DECIMAL(20, 2)) AS CEDEDPREMIUMUSD ,
     --                   CAST (SUM(s.COMMISION) AS DECIMAL(20, 2)) AS COMMISION ,
     --                   CAST (SUM(s.COMMISSIONUSD) AS DECIMAL(20, 2)) AS COMMISSIONUSD ,
     --                   CAST (SUM(s.FINANCIALS_EXCHANGE_RATE) AS DECIMAL(20, 8)) AS FINANCIALS_EXCHANGE_RATE ,
     --                   CAST (SUM(s.INSURANCE_PREMIUM_TAX) AS DECIMAL(20, 2)) AS INSURANCE_PREMIUM_TAX ,
     --                   CAST (SUM(s.INSURANCE_PREMIUM_TAX_USD) AS DECIMAL(38,
     --                                                         15)) AS INSURANCE_PREMIUM_TAX_USD ,
     --                   CAST (SUM(s.INSURANCE_TAX) AS DECIMAL(20, 2)) AS INSURANCE_TAX ,
     --                   CAST (SUM(s.INS_TX_ADD_ORIG) AS DECIMAL(20, 2)) AS INS_TX_ADD_ORIG ,
     --                   CAST (SUM(s.INS_TX_ADD_USD) AS DECIMAL(20, 2)) AS INS_TX_ADD_USD ,
     --                   CAST (SUM(s.INS_TX_DED_ORIG) AS DECIMAL(20, 2)) AS INS_TX_DED_ORIG ,
     --                   CAST (SUM(s.INS_TX_DED_USD) AS DECIMAL(20, 2)) AS INS_TX_DED_USD ,
     --                   CAST (SUM(s.INSURANCE_TAX_USD) AS DECIMAL(20, 2)) AS INSURANCE_TAX_USD ,
     --                   CAST (SUM(s.LAE) AS DECIMAL(20, 2)) AS LAE ,
     --                   CAST (SUM(s.LAE_USD) AS DECIMAL(20, 2)) AS LAE_USD ,
     --                   CAST (SUM(s.NETPREMIUM) AS DECIMAL(20, 2)) AS NETPREMIUM ,
     --                   CAST (SUM(s.NETPREMIUMUSD) AS DECIMAL(20, 2)) AS NETPREMIUMUSD ,
     --                   CAST (SUM(s.PREMIUM) AS DECIMAL(20, 2)) AS PREMIUM ,
     --                   CAST (SUM(s.PREMIUMUSD) AS DECIMAL(20, 2)) AS PREMIUMUSD ,
     --                   CAST (SUM(s.SHARE_OF_WHOLE_PCT) AS DECIMAL(20, 2)) AS SHARE_OF_WHOLE_PCT ,
     --                   CAST (SUM(s.TRANSACTION_AMOUNT) AS DECIMAL(20, 2)) AS TRANSACTION_AMOUNT ,
     --                   CAST (SUM(s.TRANSACTION_AMOUNT__USD_) AS DECIMAL(20, 2)) AS TRANSACTION_AMOUNT__USD_ ,
     --                   CAST (SUM(s.CEDED_TAX_USD) AS DECIMAL(20, 2)) AS CEDED_TAX_USD ,
     --                   CAST (SUM(s.CEDED_INS_TAX_ADD_ORIG) AS DECIMAL(20, 2)) AS CEDED_INS_TAX_ADD_ORIG ,
     --                   CAST (SUM(s.CEDED_INS_TAX_ADD_USD) AS DECIMAL(20, 2)) AS CEDED_INS_TAX_ADD_USD ,
     --                   CAST (SUM(s.CEDED_INS_TAX_DEDUCT_ORIG) AS DECIMAL(20,
     --                                                         2)) AS CEDED_INS_TAX_DEDUCT_ORIG ,
     --                   CAST (SUM(s.CEDED_INS_TAX_DEDUCT_USD) AS DECIMAL(20, 2)) AS CEDED_INS_TAX_DEDUCT_USD ,
     --                   CAST (SUM(s.CEDED_TAX) AS DECIMAL(20, 2)) AS CEDED_TAX ,
     --                   CAST (SUM(s.FEE_INCOME) AS DECIMAL(20, 2)) AS FEE_INCOME ,
     --                   CAST (SUM(s.FEE_INCOME_USD) AS DECIMAL(20, 2)) AS FEE_INCOME_USD ,
     --                   CAST (SUM(s.FET_DEDUTION) AS DECIMAL(20, 2)) AS FET_DEDUTION ,
     --                   CAST (SUM(s.CEDEDNETPREMIUM) AS DECIMAL(20, 2)) AS CEDEDNETPREMIUM ,
     --                   CAST (SUM(s.CEDEDNETPREMIUMUSD) AS DECIMAL(20, 2)) AS CEDEDNETPREMIUMUSD ,
     --                   CAST (SUM(s.FET_DEDUTION_USD) AS DECIMAL(20, 2)) AS FET_DEDUTION_USD ,
     --                   CAST (SUM(s.FUNDS_WH) AS DECIMAL(20, 2)) AS FUNDS_WH ,
     --                   CAST (SUM(s.FUNDS_WH_USD) AS DECIMAL(20, 2)) AS FUNDS_WH_USD ,
     --                   CAST (SUM(s.CEDED_LAE) AS DECIMAL(20, 2)) AS CEDED_LAE ,
     --                   CAST (SUM(s.CEDED_LAE_USD) AS DECIMAL(20, 2)) AS CEDED_LAE_USD ,
     --                   CAST (SUM(s.CEDED_PREMIUM_PERCENTAGE) AS DECIMAL(20, 2)) AS CEDED_PREMIUM_PERCENTAGE ,
     --                   CAST (0 AS DECIMAL(18, 8)) AS SIGN_LN_PCT ,
     --                   CAST (0 AS DECIMAL(18, 8)) AS ACTL_SGN_LN_PCT ,
     --                   CAST (0 AS DECIMAL(18, 8)) AS ACTL_SGN_ORDER_PCT ,
     --                   CAST (0 AS DECIMAL(20, 2)) AS TREATY_CLAWBACK ,
     --                   CAST (0 AS DECIMAL(20, 2)) AS FAC_CLAWBACK ,
     --                   CAST (0 AS DECIMAL(20, 2)) AS TREATY_CLAWBACK_USD ,
     --                   CAST (0 AS DECIMAL(20, 2)) AS FAC_CLAWBACK_USD ,
     --                   CAST (SUM(s.GST_TX_ADD_ORIG) AS DECIMAL(20, 2)) AS GST_TX_ADD_ORIG ,
     --                   CAST (SUM(s.GST_TX_ADD_USD) AS DECIMAL(20, 2)) AS GST_TX_ADD_USD ,
     --                   CAST (SUM(s.GST_TX_DED_ORIG) AS DECIMAL(20, 2)) AS GST_TX_DED_ORIG ,
     --                   CAST (SUM(s.GST_TX_DED_USD) AS DECIMAL(20, 2)) AS GST_TX_DED_USD ,
     --                   CAST (SUM(s.CEDED_GST_TX_ADD_ORIG) AS DECIMAL(20, 2)) AS CEDED_GST_TX_ADD_ORIG ,
     --                   CAST (SUM(s.CEDED_GST_TX_ADD_USD) AS DECIMAL(20, 2)) AS CEDED_GST_TX_ADD_USD ,
     --                   CAST (SUM(s.CEDED_GST_TX_DEDUCT_ORIG) AS DECIMAL(20, 2)) AS CEDED_GST_TX_DEDUCT_ORIG ,
     --                   CAST (SUM(s.CEDED_GST_TX_DEDUCT_USD) AS DECIMAL(20, 2)) AS CEDED_GST_TX_DEDUCT_USD ,
     --                   accounting_period_date ,
     --                   2 , -- GENIUS
     --                   0 , -- Not Procede
     --                   TXN_PROD_DEPT_CD ,
     --                   TXN_PROD_DEPT_NM
     --           FROM    ( SELECT    ISNULL(CASE K1.MSTR_PLCY_3
     --                                        WHEN '$NOOID' THEN NULL
     --                                        ELSE K1.MSTR_PLCY_3
     --                                      END,
     --                                      ISNULL(CASE K1.MSTR_PLCY_2
     --                                               WHEN '$NOOID' THEN NULL
     --                                               ELSE K1.MSTR_PLCY_2
     --                                             END,
     --                                             ISNULL(CASE K1.MSTR_PLCY_1
     --                                                      WHEN '$NOOID'
     --                                                      THEN NULL
     --                                                      ELSE K1.MSTR_PLCY_1
     --                                                    END, K1.MSTR_PLCY))) AS DIRECT_MSTR_PLCY_OID ,
     --                               ISNULL(CASE K2.MSTR_PLCY_3
     --                                        WHEN '$NOOID' THEN NULL
     --                                        ELSE K2.MSTR_PLCY_3
     --                                      END,
     --                                      ISNULL(CASE K2.MSTR_PLCY_2
     --                                               WHEN '$NOOID' THEN NULL
     --                                               ELSE K2.MSTR_PLCY_2
     --                                             END,
     --                                             ISNULL(CASE K2.MSTR_PLCY_1
     --                                                      WHEN '$NOOID'
     --                                                      THEN NULL
     --                                                      ELSE K2.MSTR_PLCY_1
     --                                                    END, K2.MSTR_PLCY))) AS CEDED_MSTR_PLCY_OID ,
     --                               K0.ACCOUNTED_FROM_DAY AS ACCOUNTED_FROM_DAY__OID ,
     --                               K0.ACCOUNTED_TO_DAY AS ACCOUNTED_TO_DAY__OID ,
     --                               K0.ACCOUNTING_DAY AS ACCOUNTING_DAY__OID ,
     --                               K0.ACCOUNTING_PERIOD_MONTH AS ACCOUNTING_PERIOD_MONTH__ ,
     --                               K0.ACCUMULATION_SEQUENCE AS ACC_SEQ_OID ,
     --                               K0.ENTRY_DATE_DAY AS ENTRY_DATE_DAY__OID ,
     --                               K0.GROSS_RI AS GROSS_RI_OID ,
     --                               K0.JOURNAL_TYPE AS JRNL_OID ,
     --                               K0.ORIG_ORIGINAL_CURRENCY AS ORIG_ORIG_CURR_OID ,
     --                               K0.PARTICIPANT AS PART_OID ,
     --                               K0.PAYEE AS PAYEE_OID ,
     --                               K0.PREMIUM_FLAG AS PREM_FLG_OID ,
     --                               K0.REPORTING_DAY AS REPORTING_DAY__OID ,
     --                               K0.REVENUE_CODE AS REV_CD_OID ,
     --                               K0.TRANSACTION_DATE_DAY AS TRANSACTION_DATE_DAY__OID ,
     --                               K0.TRANSACTION_TYPE AS TXN_TYPE_OID ,
     --                               K0.ORIGINAL_BROKER AS ORIGN_BRKR_OID ,
     --                               K0.CLAIM_SECTION AS CLM_SECT_OID ,
     --                               K0.TRANSACTION_BRANCH AS TXN_BRCH_OID ,
     --                               K0.TRANSACTION_ASSURED AS TRANSACTION_ASSURED_OID ,
     --                               K0.TRANSACTION_BROKER AS TRANSACTION_BROKER_OID ,
     --                               K0.TRANSACTION_INSURER AS TRANSACTION_INSURER_OID ,
     --                               K0.NARRATIVE AS NARRATIVE_OID ,
     --                               K0.ALLOCATION_STATUS AS ALLOC_STATUS_OID ,
     --                               K0.WOFF_SETTL_CURR AS SETTLEMENT_ORIG_CURR_OID ,
     --                               K0.TRANSACTION_LOB AS TRANSACTION_LOB_OID ,
     --                               K0.TRANSACTION_ASLOB AS TRANSACTION_ASLOB_OID ,
     --                               K0.PREALLOCATION_GROUP AS PREALLOCATION_GROUP_OID ,
     --                               K0.ADJ_ACCT_PERIOD_MONTH AS ADJ_ACCT_PERIOD_MONTH__OI ,
     --                               K0.TRANSACTION_DATE AS TRANSACTION_DATE ,
     --                               K0.TRANSACTION_REF AS TRANSACTION_REFERENCE ,
     --                               K0.AUDIT_NBR AS AUDIT_NBR ,
     --                               K0.TOTAL_EARNINGS_DAYS AS TOTAL_EARNINGS_DAYS ,
     --                               K0.EARNINGS_START_DATE AS EARNINGS_START_DATE ,
     --                               K0.EARNINGS_END_DATE AS EARNINGS_END_DATE ,
     --                               K0.STATSHEADERSEQ AS STATSHEADERSEQ ,
     --                               K0.StatsSecSeq AS StatsSecSeq ,
     --                               K0.StatsAmtSeq AS StatsAmtSeq ,
     --                               K0.StatsLedgerSeq AS StatsLedgerSeq ,
     --                               K0.StatsPostingSeq AS StatsPostingSeq ,
     --                               K0.TRANS_DESC AS TRANS_DESC ,
     --                               K0.TRANS_REF1 AS TRANS_REF1 ,
     --                               K0.TRANS_REF2 AS TRANS_REF2 ,
     --                               K0.SETTL_DUE_DT AS SETTL_DUE_DT ,
     --                               K0.TRANSACTIONICPFLAG AS TRANSACTIONICPFLAG ,
     --                               K0.TRANSACTIONICP AS TRANSACTIONICP ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE IN (
     --                                                         '7065134',
     --                                                         '116839536',
     --                                                         '116839541' )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS MISC_EXP ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE IN (
     --                                                         '7065134',
     --                                                         '116839536',
     --                                                         '116839541' )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS MISC_EXP_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613606'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS DIRECT_TAX ,
     --                               SUM(K0.CLOSED_AMT_ORIG) AS CLSD_AMT_ORIG ,
     --                               SUM(K0.WRITEOFF_AMT_ORIG) AS WRITE_OFF_AMT_ORIG ,
     --                               SUM(K0.WRITEOFF_AMT_SETT) AS WRITEOFFAMTSETT ,
     --                               SUM(K0.WRITEOFF_AMT_USD) AS WRITE_OFF_AMT_USD ,
     --                               SUM(K0.CLOSED_AMT_USD) AS CLSD_AMT_USD ,
     --                               SUM(K0.SETTLE_EXC_DIFF_USD) AS SETTLE_EXC_DIFF_USD ,
     --                               SUM(K0.TOT_ALLOC_AMT_ORIG) AS TOT_ALLOC_AMT_ORIG ,
     --                               SUM(K0.TOT_ALLOC_AMT_USD) AS TOT_ALLOC_AMT_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613606'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS DIRECT_TAX_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '7065129'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDING_FUNDS_WH ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '7065129'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDING_FUNDS_WH_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '7065144'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDING_RNDNG_ERR ,
     --                           -- ACQUISITIONCOST
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
	    --                                                          THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
	    --                                                          THEN 0
					--										  WHEN K3.REV_CD_CD='TPA' -- TPA Fee not to be included in Acquisition Costs
					--											THEN 0
					--										  /* Gray added*/
     --                                                         WHEN K0.REVENUE_CODE IN ('281033192','281033212','281033217','281033222','281033227') -- GLD,GLE,GLI,GLO,GSC	
					--											THEN 0
     --                                                         WHEN K0.ACCUMULATION_SEQUENCE = '264927'
     --                                                         THEN 1
     --                                                         WHEN K0.ACCUMULATION_SEQUENCE = '6829452'
     --                                                         AND K0.REVENUE_CODE IN (
     --                                                         '119186036', -- Program Management Commission 	PRG
     --                                                         '148309856' -- Management Fee Payable        	MGT
                                                             
     --                                                         ) THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1
     --                                                         THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE NOT IN (
     --                                                         '7065134',
     --                                                         '116839536',
     --                                                         '116839541' )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                         END
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS ACQUISITIONCOST ,
     --                           -- acq cost usd
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
		   --                                                       THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
	    --                                                          THEN 0
					--										  WHEN K3.REV_CD_CD='TPA' -- TPA Fee not to be included in Acquisition Costs
					--											THEN 0
					--										  /* Gray added*/
     --                                                         WHEN K0.REVENUE_CODE IN ('281033192','281033212','281033217','281033222','281033227') -- GLD,GLE,GLI,GLO,GSC	
					--											THEN 0
     --                                                         WHEN K0.ACCUMULATION_SEQUENCE = '264927'
     --                                                         THEN 1
     --                                                         WHEN K0.ACCUMULATION_SEQUENCE = '6829452'
     --                                                         AND K0.REVENUE_CODE IN (
     --                                                         '119186036', -- Program Management Commission 	PRG
     --                                                         '148309856' -- Management Fee Payable        	MGT
                                                              
     --                                                         ) THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1
     --                                                         THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE NOT IN (
     --                                                         '7065134',
     --                                                         '116839536',
     --                                                         '116839541' )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                         END
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS ACQUISITION_COST_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613551'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS AWAC_RI_OVERRIDE ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613551'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS AWAC_RI_OVERRIDE_USD ,
     --                           -- BROKERAGE USD
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE IN (
     --                                                         '613181', -- BROKERAGE BRK
     --                                                         '125080361', -- Non-Ceded Brokerage Commission	NCB
     --                                                         '148309856', -- Management Fee Payable        	MGT
     --                                                         '119186036' -- Program Management Commission 	PRG
     --                                                          ) THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS BROKERAGEUSD ,
     --                           -- ceded acquisition cost
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.ACCUMULATION_SEQUENCE = '264927'
     --                                                         THEN 1
     --                                                         WHEN K0.ACCUMULATION_SEQUENCE = '6829452'
     --                                                         AND K0.REVENUE_CODE IN (
     --                                                         '119186036', -- Program Management Commission 	PRG
     --                                                         '148309856' -- Management Fee Payable        	MGT
                                                              
     --                                                         ) THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1
     --                                                         THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE NOT IN (
     --                                                         '7065134',
     --                                                         '116839536',
     --                                                         '116839541' )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                         END
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_ACQUISITION_COST ,
     --                           -- ceded acquisition cost usd
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.ACCUMULATION_SEQUENCE = '264927'
     --                                                         THEN 1
     --                                                         WHEN K0.ACCUMULATION_SEQUENCE = '6829452'
     --                                                         AND K0.REVENUE_CODE IN (
     --                                                         '119186036', -- Program Management Commission 	PRG
     --                                                         '148309856' -- Management Fee Payable        	MGT
                                                              
     --                                                         ) THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1
     --                                                         THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE NOT IN (
     --                                                         '7065134',
     --                                                         '116839536',
     --                                                         '116839541' )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                         END
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_ACQUISITION_COST_US ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613551'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_AWAC_RI_OVERRIDE ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613551'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_AWAC_RI_OVERRRIDE_U ,
     --                           -- CEDED BROKERAGE
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE IN (
     --                                                         '613181', -- BROKERAGE BRK
     --                                                         '125080361', -- Non-Ceded Brokerage Commission	NCB
     --                                                         '148309856', -- Management Fee Payable        	MGT
     --                                                         '119186036' -- Program Management Commission 	PRG
     --                                                         ) THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_BROKERAGE ,
     --                           -- CEDED BROKERAGE USD
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE IN (
     --                                                         '613181', -- BROKERAGE BRK
     --                                                         '125080361', -- Non-Ceded Brokerage Commission	NCB
     --                                                         '148309856', -- Management Fee Payable        	MGT
     --                                                         '119186036' -- Program Management Commission 	PRG
     --                                                          ) THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_BROKERAGE_USD ,
     --                           -- edw commission ceded
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE IN (
     --                                                         '613366', -- Commission COM
     --                                                         '125080351', -- Ceded Brokerage               	CBR
     --                                                         '162103260' -- Lead Insurer Outward Deduction	LIO
     --                                                          ) THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_COMMISSION ,
     --                           -- edw commission ceded usd
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE IN (
     --                                                         '613366', -- Commission COM
     --                                                         '125080351', -- Ceded Brokerage               	CBR
     --                                                         '162103260' -- Lead Insurer Outward Deduction	LIO
     --                                                         ) THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_COMMISSION_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.JOURNAL_TYPE = '486660'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1
     --                                                         THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE != '613531'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                         END
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS AUTH_CLM_PD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.JOURNAL_TYPE = '486660'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS AUTH_CLM_PD_RI ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.JOURNAL_TYPE = '486660'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS AUTH_CLM_PD_RIUSD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.JOURNAL_TYPE = '486660'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1
     --                                                         THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE != '613531'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                         END
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS AUTH_CLM_PD_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613186'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDING_COMMISSION ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613186'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDING_COMMISSION_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE IN (
     --                                                         '613376',
     --                                                         '613606',
     --                                                         '613521' )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_INSURANCE_TAX ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE IN (
     --                                                         '613376',
     --                                                         '613521',
     --                                                         '613606' )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_INSURANCE_TAX__USD_ ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613521'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS PREMIUM_TAX ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613521'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS PREMIUM_TAX_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '7065144'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS RNDNG_ERR ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '7065144'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS RNDNG_ERR_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '7065124'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_FEE_INCOME ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '7065124'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_FEE_INCOME_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613376'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_FET_DED ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613376'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_FET_DED_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE IN (
     --                                                         '7065134',
     --                                                         '116839536',
     --                                                         '116839541' )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_MISC_EXP ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE IN (
     --                                                         '7065134',
     --                                                         '116839536',
     --                                                         '116839541' )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_MISC_EXP_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613521'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_PREM_TAX_AS_DED ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613521'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_PREM_TAX_DED_USD ,
     --                               SUM(K0.TOT_UNALLOCATED_ORIG) AS TOT_UNALLOCATED_ORIG ,
     --                               SUM(K0.TOT_UNALLOCATED_USD) AS TOT_UNALLOCATED_USD ,
     --                       -- BROKERAGE
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE IN (
     --                                                         '613181', -- BROKERAGE BRK
     --                                                         '125080361', -- Non-Ceded Brokerage Commission	NCB
     --                                                         '148309856', -- Management Fee Payable        	MGT
     --                                                         '119186036' -- Program Management Commission 	PRG
     --                                                          ) THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS BROKERAGE ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '7065144'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDING_RNDNG_ERR_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.PREMIUM_FLAG = '486793'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDEDPREMIUM ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.PREMIUM_FLAG = '486793'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDEDPREMIUMUSD ,
     --                           -- edw commission
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE IN (
     --                                                         '613366', -- Commission COM
     --                                                         '162103260', -- Lead Insurer Outward Deduction	LIO
     --                                                         '162103235' -- Lead Insurer Inwards Addition LIN
     --                                                         ) THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS COMMISION ,
     --                           -- edw commission usd
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE IN (
     --                                                         '613366', -- Commission COM
     --                                                         '162103260', -- Lead Insurer Outward Deduction	LIO
     --                                                         '162103235' -- Lead Insurer Inwards Addition LIN
     --                                                         ) THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS COMMISSIONUSD ,
     --                               SUM(K0.FINANCIALS_EXCHANGE_RATE) AS FINANCIALS_EXCHANGE_RATE ,
     --                       -- IPT
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE IN (
     --                                                         '613526', -- IPT
     --                                                         '137052486' -- SWZ
					--															)
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS INSURANCE_PREMIUM_TAX ,
     --                           -- IPT USD
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE IN (
     --                                                         '613526', -- IPT
     --                                                         '137052486' -- SWZ
					--															)
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS INSURANCE_PREMIUM_TAX_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE IN (
     --                                                         '613376',
     --                                                         '613521',
     --                                                         '613606' )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS INSURANCE_TAX ,
     --                           -- ins tax add
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '137052486' -- SWZ
     --                                                         THEN 1
     --                                                         WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
     --                                                         THEN 1
     --                                                         WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
     --                                                         THEN 1
     --                                                         WHEN K0.REVENUE_CODE = '162103235' -- EXCLUDE Lead Insurer Inwards Addition LIN
     --                                                         THEN 0
					--										  WHEN K3.REV_CD_CD IN ('FSL','TRR') -- exclude fsl and trr
					--										  THEN 0
     --                                                         WHEN K3.REV_CD_GROUPING = '489822' -- addition
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS INS_TX_ADD_ORIG ,
     --                           -- ins tax add usd
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '137052486' -- SWZ
     --                                                         THEN 1
     --                                                         WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
     --                                                         THEN 1
     --                                                         WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
     --                                                         THEN 1
     --                                                         WHEN K0.REVENUE_CODE = '162103235' -- EXCLUDE Lead Insurer Inwards Addition LIN
     --                                                         THEN 0
     --                                                         WHEN K3.REV_CD_CD IN ('FSL','TRR') -- exclude fsl and trr
					--										  THEN 0
					--										  WHEN K3.REV_CD_GROUPING = '489822' -- addition
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS INS_TX_ADD_USD ,
     --                           -- ins tax ded
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '137052486' -- SWZ exclude
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '162103260' -- Lead Insurer Outward Deduction	LIO
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '162103235' -- Lead Insurer Inwards Addition LIN
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '148309856' -- Management Fee Payable        	MGT
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '119186036' -- Program Management Commission 	PRG
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
     --                                                         THEN 0
					--										  WHEN K3.REV_CD_CD='TPA' -- TPA Fee to be excluded
					--											THEN 0
     --                                                         WHEN K3.REV_CD_GROUPING = '489818'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS INS_TX_DED_ORIG ,
     --                           -- ins tax ded usd
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '137052486' -- SWZ exclude
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '162103260' -- Lead Insurer Outward Deduction	LIO
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '162103235' -- Lead Insurer Inwards Addition LIN
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '148309856' -- Management Fee Payable        	MGT
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '119186036' -- Program Management Commission 	PRG
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
     --                                                         THEN 0
					--										  WHEN K3.REV_CD_CD='TPA' -- TPA Fee to be excluded
					--											THEN 0
     --                                                         WHEN K3.REV_CD_GROUPING = '489818'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS INS_TX_DED_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE IN (
     --                                                         '613521',
     --                                                         '613606',
     --                                                         '613376' )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS INSURANCE_TAX_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613531'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS LAE ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613531'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS LAE_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.JOURNAL_TYPE = '486656'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS NETPREMIUM ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.JOURNAL_TYPE = '486656'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS NETPREMIUMUSD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.PREMIUM_FLAG = '486793'
     --                                                         THEN 1
					--										  WHEN K3.REV_CD_CD IN ('FSL','TRR')
					--										  THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS PREMIUM ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.PREMIUM_FLAG = '486793'
     --                                                         THEN 1
					--										  WHEN K3.REV_CD_CD IN ('FSL','TRR')
					--										  THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS PREMIUMUSD ,
     --                               SUM(K0.SHARE_OF_WHOLE_PERCENT) AS SHARE_OF_WHOLE_PCT ,
     --                               SUM(K0.TRANSACTION_AMOUNT) AS TRANSACTION_AMOUNT ,
     --                               SUM(K0.TRANSACTION_AMOUNT__USD_) AS TRANSACTION_AMOUNT__USD_ ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613606'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_TAX_USD ,
     --                           -- ceded ins tax add
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '137052486' -- SWZ
     --                                                         THEN 1
     --                                                         WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
     --                                                         THEN 1
     --                                                         WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
     --                                                         THEN 1
     --                                                         WHEN K3.REV_CD_GROUPING = '489822' -- addition
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_INS_TAX_ADD_ORIG ,
     --                           -- ceded ins tax add usd
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '137052486' -- SWZ
     --                                                         THEN 1
     --                                                         WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
     --                                                         THEN 1
     --                                                         WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
     --                                                         THEN 1
     --                                                         WHEN K3.REV_CD_GROUPING = '489822' -- addition
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_INS_TAX_ADD_USD ,
     --                           -- ceded ins tax ded
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '137052486' -- SWZ exclude
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '162103260' -- Lead Insurer Outward Deduction	LIO
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '162103235' -- Lead Insurer Inwards Addition LIN
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '148309856' -- Management Fee Payable        	MGT
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '119186036' -- Program Management Commission 	PRG
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
     --                                                         THEN 0
     --                                                         WHEN K3.REV_CD_GROUPING = '489818'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_INS_TAX_DEDUCT_ORIG ,
     --                           -- ceded ins tax ded usd
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '137052486' -- SWZ exclude
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '162103260' -- Lead Insurer Outward Deduction	LIO
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '162103235' -- Lead Insurer Inwards Addition LIN
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '148309856' -- Management Fee Payable        	MGT
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '119186036' -- Program Management Commission 	PRG
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '121675071' --	GST Tax as Addition           	GSA
     --                                                         THEN 0
     --                                                         WHEN K0.REVENUE_CODE = '121675066' --	GST Brokerage Tax as Deduction	GBD
     --                                                         THEN 0
     --                                                         WHEN K3.REV_CD_GROUPING = '489818'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_INS_TAX_DEDUCT_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613606'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_TAX ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '7065124'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS FEE_INCOME ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '7065124'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS FEE_INCOME_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613376'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS FET_DEDUTION ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.JOURNAL_TYPE = '486656'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDEDNETPREMIUM ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.JOURNAL_TYPE = '486656'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDEDNETPREMIUMUSD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613376'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS FET_DEDUTION_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '7065129'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS FUNDS_WH ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '7065129'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS FUNDS_WH_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613531'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_LAE ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K0.REVENUE_CODE = '613531'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_LAE_USD ,
     --                               SUM(K0.CEDED_PREMIUM_PERCENTAGE) AS CEDED_PREMIUM_PERCENTAGE ,
     --                       -- tq
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K3.REV_CD_GROUPING = '489822'
     --                                                         AND K0.REVENUE_CODE IN (
     --                                                         '121675051',
     --                                                         '121675066',
     --                                                         '121675071',
     --                                                         '121675076',
     --                                                         '125390426'
					--										   /* Gray Added */
					--										  ,'281033212',
					--											'281033217',
					--											'281033227'
					--										   )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS GST_TX_ADD_ORIG ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K3.REV_CD_GROUPING = '489822'
     --                                                         AND K0.REVENUE_CODE IN (
     --                                                         '121675051',
     --                                                         '121675066',
     --                                                         '121675071',
     --                                                         '121675076',
     --                                                         '125390426' 
					--										   /* Gray Added */
					--										  ,'281033212',
					--											'281033217',
					--											'281033227'
					--										  )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS GST_TX_ADD_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K3.REV_CD_GROUPING = '489818'
     --                                                         AND K0.REVENUE_CODE IN (
     --                                                         '121675051',
     --                                                         '121675066',
     --                                                         '121675071',
     --                                                         '121675076',
     --                                                         '125390426' 
					--										/* Gray Added */
					--										,'281033192',
					--										'281033222' 
					--										  )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS GST_TX_DED_ORIG ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K3.REV_CD_GROUPING = '489818'
     --                                                         AND K0.REVENUE_CODE IN (
     --                                                         '121675051',
     --                                                         '121675066',
     --                                                         '121675071',
     --                                                         '121675076',
     --                                                         '125390426' 
					--										/* Gray Added */
					--										,'281033192',
					--										'281033222' 
					--										  )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486622'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS GST_TX_DED_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K3.REV_CD_GROUPING = '489822'
     --                                                         AND K0.REVENUE_CODE IN (
     --                                                         '121675051',
     --                                                         '121675066',
     --                                                         '121675071',
     --                                                         '121675076',
     --                                                         '125390426' )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_GST_TX_ADD_ORIG ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K3.REV_CD_GROUPING = '489822'
     --                                                         AND K0.REVENUE_CODE IN (
     --                                                         '121675051',
     --                                                         '121675066',
     --                                                         '121675071',
     --                                                         '121675076',
     --                                                         '125390426' )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_GST_TX_ADD_USD ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K3.REV_CD_GROUPING = '489818'
     --                                                         AND K0.REVENUE_CODE IN (
     --                                                         '121675051',
     --                                                         '121675066',
     --                                                         '121675071',
     --                                                         '121675076',
     --                                                         '125390426' )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_GST_TX_DEDUCT_ORIG ,
     --                               SUM(CASE WHEN CASE WHEN CASE
     --                                                         WHEN K3.REV_CD_GROUPING = '489818'
     --                                                         AND K0.REVENUE_CODE IN (
     --                                                         '121675051',
     --                                                         '121675066',
     --                                                         '121675071',
     --                                                         '121675076',
     --                                                         '125390426' )
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                       END = 1
     --                                                  THEN CASE
     --                                                         WHEN CASE
     --                                                         WHEN K0.GROSS_RI = '486618'
     --                                                         THEN 1
     --                                                         ELSE 0
     --                                                         END = 1 THEN 1
     --                                                       END
     --                                             END = 1
     --                                        THEN K0.TRANSACTION_AMOUNT__USD_
     --                                        ELSE CASE WHEN K0.TRANSACTION_AMOUNT__USD_ = NULL
     --                                                  THEN NULL
     --                                                  ELSE 0
     --                                             END
     --                                   END) AS CEDED_GST_TX_DEDUCT_USD ,
     --                               mtap.K1PERIOD_OF_TIME AS accounting_period_date ,
     --                               ISNULL(v.TXN_PROD_DEPT_CD, '-9999') TXN_PROD_DEPT_CD ,
     --                               ISNULL(v.TXN_PROD_DEPT_NM, 'Uncoded') TXN_PROD_DEPT_NM
     --                     FROM      EDW_PREPROD..TDS_DIRECT_UNDERWRITING (NOLOCK)
     --                               AS K0
     --                               JOIN EDW_PREPROD..MAP_POLICY (NOLOCK) AS K1 ON K0.DIRECT_MASTER_POLICY = K1.BE_ID
     --                               JOIN EDW_PREPROD..MAP_POLICY (NOLOCK) AS K2 ON K0.CEDED_MASTER_POLICY = K2.BE_ID
     --                               JOIN EDW_PREPROD..MAP_REVENUE_CODE (NOLOCK)
     --                               AS K3 ON K0.REVENUE_CODE = K3.BE_ID
     --                               JOIN EDW_PREPROD..MAP_TIME (NOLOCK) mtap ON K0.ACCOUNTING_PERIOD_MONTH = mtap.BE_ID
     --                               LEFT OUTER JOIN (
					--		---------------
     --                                                 SELECT  MEPORF AS PolicyNumber ,
     --                                                         CONVERT(VARCHAR(30), E0E0CD) AS StatsHeaderSeq ,
     --                                                         CONVERT(VARCHAR(30), E2E2CD) AS StatsSecSeq ,
     --                                                         CONVERT(VARCHAR(30), E3E3CD) AS StatsAmtSeq ,
     --                                                         CONVERT(VARCHAR(30), E5E6CD) AS StatsPostingSeq ,
     --                                                         CONVERT(VARCHAR(30), E5TAQV) AS AUDIT_NBR ,
     --                                                         CONVERT(VARCHAR(30), E5MINB) AS StatsLedgerSeq ,
     --                                                         dp.DEPT_CD AS TXN_PROD_DEPT_CD ,
     --                                                         dp.DEPT_NAME AS TXN_PROD_DEPT_NM
     --                                                 FROM    SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader ZKG0DF00_ClaimTransHeader_1
     --                                                         RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE1DF00_StatisticsHeaderAC ZSE1
     --                                                         INNER JOIN SRC_GENIUS_DB.dbo.ZSE0DF00_StatisticsHeader ZSE0
     --                                                         INNER JOIN SRC_GENIUS_DB.dbo.ZSE2DF00_StatisticsSection ZSE2 ON ZSE0.E0E0CD = ZSE2.E2E0CD ON ZSE1.E1E0CD = ZSE0.E0E0CD ON ZKG0DF00_ClaimTransHeader_1.G0E0CD = ZSE0.E0E0CD
     --                                                         LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZHC2DF00_Class2 ZHC2 ON ZSE2.E2C2CD = ZHC2.C2C2CD
     --                                                         RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ICRUREP_INCASRevenueCode ICRUREP
     --                                                         RIGHT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE3DF00_StatisticsAmount ZSE3 ON ICRUREP.IAAMCD = ZSE3.E3AMCD ON ZSE2.E2E2CD = ZSE3.E3E2CD
     --                                                         AND ZSE2.E2E0CD = ZSE3.E3E0CD
     --                                                         LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE4DF00_StatisticsRI ZSE4 ON ZSE3.E3E4CD = ZSE4.E4E4CD
     --                                                         AND ZSE3.E3E2CD = ZSE4.E4E2CD
     --                                                         AND ZSE3.E3E0CD = ZSE4.E4E0CD
     --                                                         LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZSE5DF00_StatisticsPosting ZSE5 ON ZSE5.E5E0CD = ZSE3.E3E0CD
     --                                                         AND ZSE5.E5E6CD = ZSE3.E3E6CD
     --                                                         LEFT OUTER JOIN SRC_GENIUS_DB.dbo.ZUMEDF00_MasterEndorsement ZUME ON ZSE2.E2MANU = ZUME.MEMANU
     --                                                         AND ZSE2.E2MASE = ZUME.MEMASE
     --                                                         AND ZSE2.E2MAEO = ZUME.MEEDNO
     --                                                         LEFT OUTER JOIN EDW_Staging.dbo._USBranchMappings bmap ON ZSE0.E0MABN = bmap.Branch
     --                                                         INNER JOIN EDW_Staging.dbo.STG_CBE_Department dp ON E2C1CD = dp.DEPT_CD
     --                                                 WHERE   ( ZSE3.E3E3F1 <> N'2' )
     --                                                         AND ( ZSE5.E5RZST = '1' )
     --                                                         AND CONVERT(DATETIME, EDW_Staging.dbo.udfOconv(( E0FCRP
     --                                                         * 100 ) + 1)) >= @vdt_partition_date
					-----------------
     --                                               ) v ON K0.AUDIT_NBR = v.AUDIT_NBR
     --                                                      AND K0.STATSHEADERSEQ = v.StatsHeaderSeq
     --                                                      AND K0.StatsSecSeq = v.StatsSecSeq
     --                                                      AND K0.StatsLedgerSeq = v.StatsLedgerSeq
     --                                                      AND K0.StatsAmtSeq = v.StatsAmtSeq
     --                                                      AND K0.StatsPostingSeq = v.StatsPostingSeq
     --                     WHERE     K0.AD_ID = '19781661'
     --                               AND mtap.K1PERIOD_OF_TIME >= @vdt_partition_date
     --                       --AND k0.TRANSACTION_DATE > ( SELECT
     --                       --                                  data_datetime
     --                       --                            FROM  etl..etl_controller
     --                       --                            WHERE process_name = 'legacy.merge_rs_direct_underwriting_genius_direct'
     --                       --                          )
     --                               AND K1.START_DATE <= GETDATE()
     --                               AND K1.END_DATE > GETDATE()
     --                               AND K2.START_DATE <= GETDATE()
     --                               AND K2.END_DATE > GETDATE()
     --                               AND K3.START_DATE <= GETDATE()
     --                               AND K3.END_DATE > GETDATE()
     --                     GROUP BY  ISNULL(CASE K1.MSTR_PLCY_3
     --                                        WHEN '$NOOID' THEN NULL
     --                                        ELSE K1.MSTR_PLCY_3
     --                                      END,
     --                                      ISNULL(CASE K1.MSTR_PLCY_2
     --                                               WHEN '$NOOID' THEN NULL
     --                                               ELSE K1.MSTR_PLCY_2
     --                                             END,
     --                                             ISNULL(CASE K1.MSTR_PLCY_1
     --                                                      WHEN '$NOOID'
     --                                                      THEN NULL
     --                                                      ELSE K1.MSTR_PLCY_1
     --                                                    END, K1.MSTR_PLCY))) ,
     --                               ISNULL(CASE K2.MSTR_PLCY_3
     --                                        WHEN '$NOOID' THEN NULL
     --                                        ELSE K2.MSTR_PLCY_3
     --                                      END,
     --                                      ISNULL(CASE K2.MSTR_PLCY_2
     --                                               WHEN '$NOOID' THEN NULL
     --                                               ELSE K2.MSTR_PLCY_2
     --                                             END,
     --                                             ISNULL(CASE K2.MSTR_PLCY_1
     --                                                      WHEN '$NOOID'
     --                                                      THEN NULL
     --                                                      ELSE K2.MSTR_PLCY_1
     --                                                    END, K2.MSTR_PLCY))) ,
     --                               K0.ACCOUNTED_FROM_DAY ,
     --                               K0.ACCOUNTED_TO_DAY ,
     --                               K0.ACCOUNTING_DAY ,
     --                               K0.ACCOUNTING_PERIOD_MONTH ,
     --                               K0.ACCUMULATION_SEQUENCE ,
     --                               K0.ENTRY_DATE_DAY ,
     --                               K0.GROSS_RI ,
     --                               K0.JOURNAL_TYPE ,
     --                               K0.ORIG_ORIGINAL_CURRENCY ,
     --                               K0.PARTICIPANT ,
     --                               K0.PAYEE ,
     --                               K0.PREMIUM_FLAG ,
     --                               K0.REPORTING_DAY ,
     --                               K0.REVENUE_CODE ,
     --                               K0.TRANSACTION_DATE_DAY ,
     --                               K0.TRANSACTION_TYPE ,
     --                               K0.ORIGINAL_BROKER ,
     --                               K0.CLAIM_SECTION ,
     --                               K0.TRANSACTION_BRANCH ,
     --                               K0.TRANSACTION_ASSURED ,
     --                               K0.TRANSACTION_BROKER ,
     --                               K0.TRANSACTION_INSURER ,
     --                               K0.NARRATIVE ,
     --                               K0.ALLOCATION_STATUS ,
     --                               K0.WOFF_SETTL_CURR ,
     --                               K0.TRANSACTION_LOB ,
     --                               K0.TRANSACTION_ASLOB ,
     --                               K0.PREALLOCATION_GROUP ,
     --                               K0.ADJ_ACCT_PERIOD_MONTH ,
     --                               K0.TRANSACTION_DATE ,
     --                               K0.TRANSACTION_REF ,
     --                               K0.AUDIT_NBR ,
     --                               K0.TOTAL_EARNINGS_DAYS ,
     --                               K0.EARNINGS_START_DATE ,
     --                               K0.EARNINGS_END_DATE ,
     --                               K0.STATSHEADERSEQ ,
     --                               K0.StatsSecSeq ,
     --                               K0.StatsAmtSeq ,
     --                               K0.StatsLedgerSeq ,
     --                               K0.StatsPostingSeq ,
     --                               K0.TRANS_DESC ,
     --                               K0.TRANS_REF1 ,
     --                               K0.TRANS_REF2 ,
     --                               K0.SETTL_DUE_DT ,
     --                               K0.TRANSACTIONICPFLAG ,
     --                               K0.TRANSACTIONICP ,
     --                               mtap.K1PERIOD_OF_TIME ,
     --                               v.TXN_PROD_DEPT_CD ,
     --                               v.TXN_PROD_DEPT_NM
     --                   ) AS s
     --           GROUP BY DIRECT_MSTR_PLCY_OID ,
     --                   CEDED_MSTR_PLCY_OID ,
     --                   ACCOUNTED_FROM_DAY__OID ,
     --                   ACCOUNTED_TO_DAY__OID ,
     --                   ACCOUNTING_DAY__OID ,
     --                   ACCOUNTING_PERIOD_MONTH__ ,
     --                   ACC_SEQ_OID ,
     --                   ENTRY_DATE_DAY__OID ,
     --                   GROSS_RI_OID ,
     --                   JRNL_OID ,
     --                   ORIG_ORIG_CURR_OID ,
     --                   PART_OID ,
     --                   PAYEE_OID ,
     --                   PREM_FLG_OID ,
     --                   REPORTING_DAY__OID ,
     --                   REV_CD_OID ,
     --                   TRANSACTION_DATE_DAY__OID ,
     --                   TXN_TYPE_OID ,
     --                   ORIGN_BRKR_OID ,
     --                   CLM_SECT_OID ,
     --                   TXN_BRCH_OID ,
     --                   TRANSACTION_ASSURED_OID ,
     --                   TRANSACTION_BROKER_OID ,
     --                   TRANSACTION_INSURER_OID ,
     --                   NARRATIVE_OID ,
     --                   ALLOC_STATUS_OID ,
     --                   SETTLEMENT_ORIG_CURR_OID ,
     --                   TRANSACTION_LOB_OID ,
     --                   TRANSACTION_ASLOB_OID ,
     --                   PREALLOCATION_GROUP_OID ,
     --                   ADJ_ACCT_PERIOD_MONTH__OI ,
     --                   TRANSACTION_DATE ,
     --                   TRANSACTION_REFERENCE ,
     --                   AUDIT_NBR ,
     --                   TOTAL_EARNINGS_DAYS ,
     --                   EARNINGS_START_DATE ,
     --                   EARNINGS_END_DATE ,
     --                   STATSHEADERSEQ ,
     --                   StatsSecSeq ,
     --                   StatsAmtSeq ,
     --                   StatsLedgerSeq ,
     --                   StatsPostingSeq ,
     --                   TRANS_DESC ,
     --                   TRANS_REF1 ,
     --                   TRANS_REF2 ,
     --                   SETTL_DUE_DT ,
     --                   TRANSACTIONICPFLAG ,
     --                   TRANSACTIONICP ,
     --                   accounting_period_date ,
					--	TXN_PROD_DEPT_CD ,
     --                   TXN_PROD_DEPT_NM
     --   OPTION  ( MAXDOP 4 );
  
 /*Collect values for the etl_contoller:*/  
        SET @vn_rows_processed = ROWCOUNT_BIG();  
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();  

 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;  
	    
        SET @vn_max_external_event_id = ETL.dbo.get_day_key(GETDATE() - 1);
	    
        SET @vdt_data_datetime = ETL.dbo.get_sql_date(@vn_max_external_event_id);
  
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pn_max_external_event_id = @vn_max_external_event_id,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_processed_event_id;    

        COMMIT TRANSACTION;  
        
		--ALTER DATABASE AW_EDW SET RECOVERY FULL WITH NO_WAIT
		
        
    END TRY  
    BEGIN CATCH  
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;  
  
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;  
        SET @vn_error = ERROR_NUMBER();  
        SET @vn_error_severity = ERROR_SEVERITY();  
        SET @vn_error_state = ERROR_STATE();  
  
        SET @vs_user_message = 'Error: Loading ' + @vs_process_name
            + ' data between event range '
            + ISNULL(CAST(@vn_max_processed_event_id AS VARCHAR), '0')
            + ' and ' + ISNULL(CAST(GETDATE() AS VARCHAR), 'NULL') + ' .';  
  
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_processed_event_id;  
  
 /*Log the error into the error_log table */  
        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @user_message = @vs_user_message, @status = 0,
            @remedy = 'Contact DB-DW';  
  
 /*Still need to raise the Error back to SQL Agent*/  
        SET @vs_user_message = @vs_user_message + ERROR_MESSAGE();  
        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );  
  
    END CATCH

