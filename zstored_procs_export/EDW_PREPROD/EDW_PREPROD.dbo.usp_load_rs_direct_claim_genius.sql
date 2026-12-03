-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_claim_genius


CREATE PROCEDURE [dbo].[usp_load_rs_direct_claim_genius]

----------------------------------------------------------------------------  
-- Author:    N Reilly  
-- Date:   Mar 15 2012   
-- Description:  Loads records into EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN
-- MS 08/03/2012 - Added REINSDESIGNATIONCODE1, REINSDESIGNATIONCODE2 columns
-- TAP 02/04/2013 - Add disable all indexes on RS_DIRECT_CLAIM_IN
--		09/02/2015  Robert Mc Gonigle  This proc was formerly AW_EDW.legacy.usp_load_rs_direct_claim_genius.
--                                   Moved it to edw_preprod.dbo to be consistent with similar procs.
--                                   Updated to take advantage of partitioning of edw_preprod.whsusr.rs_direct_claim.
--                                   AccuRev #1658. INC0229633, CCB #5552.
--	GE	2017-05-15	Changed from a TRUNCATE of the IN table to a source_key based delete
--	GE	2017-06-08	Reverted to a TRUNCATE of the IN and an insert of the existing Premium data on the current partition to remove logic from SQL prep job
--	GE	2017-07-07	Added the FGen and AssigneRisk source keys to the current partition flip to IN table so as not to lose data for these sources on truncate
--	TAP	2018-03-13	US Icp updates
-- Comenting TAP_changes TAP	2018-03-13	US Icp updates and  fixing FX rate colunm 
-- JJ	2021-02-08	remove the main insert edw1	
--	01/24/2025  Vl.Savchuk			Get rid of _IN tables
----------------------------------------------------------------------------

AS 
    SET NOCOUNT ON  
    SET XACT_ABORT ON  
  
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
        @vn_error_state INT   
  
    SET @vn_error = 0  

    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
        
    SET @vn_rows_processed = 0  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP  
  
    SELECT  @vn_max_processed_event_id = max_processed_event_id
    FROM    etl.dbo.etl_controller
    WHERE   process_name = @vs_process_name  

	--ALTER INDEX ALL ON EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN DISABLE
	
    BEGIN TRY  
        BEGIN TRANSACTION  

  --      DECLARE @vdt_partition_date DATETIME;
  --      SELECT  @vdt_partition_date = current_partition_date
  --      FROM    EDW_PREPROD.dbo.partition_manager
  --      WHERE   table_name = 'ALL';
        
		--TRUNCATE TABLE EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN 
		
		---- Seed the IN table with the existing Premium source data as it was just removed above and won't be reloaded until EDW2 load finishes later in the day
		--INSERT INTO EDW_PREPROD.whsusr.RS_DIRECT_CLAIM_IN 
		--	SELECT * FROM EDW_PREPROD.whsusr.RS_DIRECT_CLAIM WHERE source_key IN (5,6,7,8,9,10,11,13,17,18) 
		--		AND accounting_period_date>=(SELECT current_partition_date FROM EDW_PREPROD.dbo.partition_manager);
		
--		INSERT INTO EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM_IN
--        ( DIRECT_MSTR_PLCY_OID ,
--          CEDED_MSTR_PLCY_OID ,
--          CLAIM_MVMT_TYPE_2_OID ,
--          CLM_SECT_OID ,
--          CLM_PAID_FROM_DAY__OID ,
--          CLM_PAID_TO_DAY__OID ,
--          ENTRY_DATE_DAY__OID ,
--          FGU_AMOUNT_OID ,
--          GGN_OUTSTANDING_TYPE_OID ,
--          ORIG_ORIG_CURR_OID ,
--          OUTSTANDING_PAYMENT_OID ,
--          RI_ATTACHMENT_SEQUENCE_OI ,
--          PAYMENT_DAY__OID ,
--          PAYEE_OID ,
--          OS_STATUS_OID ,
--          POSTING_DAY__OID ,
--          REPORTING_DAY__OID ,
--          TRANSACTION_DATE_DAY__OID ,
--          AUTH_STATUS_OID ,
--          CLM_USR_OID ,
--          AMOUNT_RETAINED_FLAG_OID ,
--          CLAIM_PAYMENT_AUTH_OID ,
--          TRANSACTION_REFERENCE ,
--          TRANSACTION_DATE ,
--          PAYMENT_AUTH_DATE ,
--          PAYMENT_AUTH_TIME ,
--          CLM_TXN_ASLOB ,
--          STATSHEADERSEQ ,
--          STATSSECTIONSEQ ,
--          CLM_TXN_HDR ,
--          CLM_TXN_AMT ,
--          CLAIMTRANSACTIONFXRATE ,
--          TRANSACTIONICPFLAG ,
--          TRANSACTIONICP ,
--          CLM_INC_TOT_USD ,
--          CLM_IND_PD_RI_ORIG ,
--          CLM_IND_RES_FGU_ORIG ,
--          CLM_IND_RES_RI_USD ,
--          CLM_PD_RI_ORIG ,
--          CLM_PD_RI_USD ,
--          CLM_PD_USD ,
--          CLM_RES_FGU_ORIG ,
--          CLM_RES_FGU_USD ,
--          CLM_IND_PD_ORIG ,
--          CLM_IND_PD_RI_USD ,
--          CLM_IND_RES_FGU_USD ,
--          CLM_IND_RES_ORIG ,
--          CLM_IND_RES_RI_ORIG ,
--          CLM_RES_RI_ORIG ,
--          CLM_RES_RI_USD ,
--          CLM_IND_RES_USD ,
--          CLM_PD_GR_USD ,
--          CLM_PD_GR_ORIG ,
--          CLM_PD_ORIG ,
--          CLM_SAL_RES_USD ,
--          CLM_SUB_PD_ORIG ,
--          CLM_SUB_PD_RI_ORIG ,
--          CLM_EXP_PD_RI_USD ,
--          CLM_EXP_PD_RI_ORIG ,
--          CLM_EXP_PD_ORIG ,
--          CLM_EXP_PD_USD ,
--          CLM_INC_TOT_ORIG ,
--          CLM_INC_TOT_RI_ORIG ,
--          CLM_INC_TOT_RI_USD ,
--          CLM_IND_PD_USD ,
--          CLM_SUB_PD_RI_USD ,
--          CLM_SAL_PD_ORIG ,
--          CLM_LEG_RES_FGU_ORIG ,
--          CLM_LEG_RES_FGU_USD ,
--          CLM_LEG_RES_ORIG ,
--          CLM_ALAE_PD_RI_USD ,
--          CLM_ALAE_PD_USD ,
--          CLM_ALAE_RES_FGU_ORIG ,
--          CLM_EXP_RES_FGU_ORIG ,
--          CLM_EXP_RES_FGU_USD ,
--          CLM_EXP_RES_ORIG ,
--          CLM_SUB_RES_RI_ORIG ,
--          CLM_LEG_RES_RI_ORIG ,
--          CLM_LEG_RES_RI_USD ,
--          CLM_EXP_RES_RI_ORIG ,
--          CLM_EXP_RES_RI_USD ,
--          CLM_EXP_RES_USD ,
--          CLM_LEG_PD_ORIG ,
--          CLM_LEG_PD_RI_ORIG ,
--          CLM_LEG_RES_USD ,
--          CLM_LEG_PD_RI_USD ,
--          CLM_LIT_PD_ORIG ,
--          CLM_LEG_PD_USD ,
--          CLM_LIT_PD_RI_ORIG ,
--          CLM_LIT_PD_RI_USD ,
--          CLM_LIT_PD_USD ,
--          CLM_LIT_RES_FGU_ORIG ,
--          CLM_LIT_RES_FGU_USD ,
--          CLM_LIT_RES_ORIG ,
--          CLM_LIT_RES_RI_ORIG ,
--          CLM_SAL_PD_RI_ORIG ,
--          CLM_SAL_PD_USD ,
--          CLM_SAL_RES_FGU_ORIG ,
--          CLM_SAL_RES_FGU_USD ,
--          CLM_SAL_RES_RI_ORIG ,
--          CLM_SAL_RES_RI_USD ,
--          MVMT_AMT_USD ,
--          CLM_LIT_RES_RI_USD ,
--          CLM_LIT_RES_USD ,
--          CLM_SUB_PD_USD ,
--          CLM_SUB_RES_FGU_USD ,
--          CLM_DEF_RES_USD ,
--          CLM_ALAE_RES_FGU_USD ,
--          CLM_ALAE_RES_ORIG ,
--          CLM_ALAE_RES_RI_ORIG ,
--          CLM_SUB_RES_ORIG ,
--          CLM_INC_TOT_GRS_ORIG ,
--          CLM_INC_TOT_GRS_USD ,
--          CLM_ALAE_RES_RI_USD ,
--          CLM_SUB_RES_RI_USD ,
--          CLM_ALAE_RES_USD ,
--          CLM_SUB_RES_USD ,
--          CLM_DEF_PD_ORIG ,
--          MVMT_AMT ,
--          CLM_DEF_PD_RI_ORIG ,
--          CLM_DEF_PD_RI_USD ,
--          CLM_DEF_PD_USD ,
--          CLM_DEF_RES_FGU_ORIG ,
--          CLM_DEF_RES_FGU_USD ,
--          CLM_DEF_RES_ORIG ,
--          CLM_SUB_RES_FGU_ORIG ,
--          CLM_DEF_RES_RI_ORIG ,
--          CLM_DEF_RES_RI_USD ,
--          TRN_AMT ,
--          CLM_RES_USD ,
--          TRAN_AMT_USD ,
--          CLM_SAL_PD_RI_USD ,
--          CLM_SAL_RES_ORIG ,
--          CLM_ALAE_PD_ORIG ,
--          CLM_ALAE_PD_RI_ORIG ,
--          DEF_DED_PD ,
--          IND_DED_PD ,
--          DEF_DED_RES ,
--          IND_DED_RES ,
--          DEF_DED_RECOVERED ,
--          IND_DED_RECOVERED ,
--          LAE_RECOVERED ,
--          IND_OTHER_RECOVERED ,
--          TRANSACTION_INS_CD ,
--          FINPRODGROUP ,
--          RESERVEGROUP ,
--          COVERAGE ,
--          INVOICE_NUMBER ,
--          MEDICAL_1099 ,
--          ATTORNEY_1099 ,
--          CLAIMANT_OTHER_INCOME_1099 ,
--          PAYMENTMETHOD ,
--          CLM_DEF_RES_USD_CALC ,
--          CLM_IND_RES_USD_CALC ,
--          CLM_LEG_RES_USD_CALC ,
--          CLM_LIT_RES_USD_CALC ,
--          CLM_PD_RI_SETT ,
--          CLM_PD_SETT ,
--          CLM_RES_ORIG ,
--          CLM_RES_USD_CALC ,
--          CLM_SAL_RES_USD_CALC ,
--          CLM_SUB_RES_USD_CALC ,
--          MVMT_AMT_SETT ,
--          CLM_ALAE_RES_USD_CALC ,
--          CLM_EXP_RES_USD_CALC ,
--          PART_OID ,
--          SettCurrCode ,
--          BANK_ACCT_DESC ,
--          dSettROE ,
--          dSignedLinePC ,
--          lClaimMovementKey,
--          REINSDESIGNATIONCODE1,
--          REINSDESIGNATIONCODE2,
--		      accounting_period_date,
--				  source_key
--        )
       
--        SELECT  CAST(C.DIRECT_MSTR_PLCY_OID AS VARCHAR(30)) AS DIRECT_MSTR_PLCY_OID ,
--                CAST(C.CEDED_MSTR_PLCY_OID AS VARCHAR(30)) AS CEDED_MSTR_PLCY_OID ,
--                CAST(C.CLAIM_MVMT_TYPE_2_OID AS VARCHAR(10)) AS CLAIM_MVMT_TYPE_2_OID ,
--                CAST(C.CLM_SECT_OID AS VARCHAR(30)) AS CLM_SECT_OID ,
--                CAST(C.CLM_PAID_FROM_DAY__OID AS VARCHAR(10)) AS CLM_PAID_FROM_DAY__OID ,
--                CAST(C.CLM_PAID_TO_DAY__OID AS VARCHAR(10)) AS CLM_PAID_TO_DAY__OID ,
--                CAST(C.ENTRY_DATE_DAY__OID AS VARCHAR(10)) AS ENTRY_DATE_DAY__OID ,
--                CAST(C.FGU_AMOUNT_OID AS VARCHAR(10)) AS FGU_AMOUNT_OID ,
--                CAST(C.GGN_OUTSTANDING_TYPE_OID AS VARCHAR(10)) AS GGN_OUTSTANDING_TYPE_OID ,
--                CAST(C.ORIG_ORIG_CURR_OID AS VARCHAR(10)) AS ORIG_ORIG_CURR_OID ,
--                CAST(C.OUTSTANDING_PAYMENT_OID AS VARCHAR(10)) AS OUTSTANDING_PAYMENT_OID ,
--                CAST(C.RI_ATTACHMENT_SEQUENCE_OI AS VARCHAR(10)) AS RI_ATTACHMENT_SEQUENCE_OI ,
--                CAST(C.PAYMENT_DAY__OID AS VARCHAR(10)) AS PAYMENT_DAY__OID ,
--                CAST(C.PAYEE_OID AS VARCHAR(10)) AS PAYEE_OID ,
--                CAST(C.OS_STATUS_OID AS VARCHAR(10)) AS OS_STATUS_OID ,
--                CAST(C.POSTING_DAY__OID AS VARCHAR(10)) AS POSTING_DAY__OID ,
--                CAST(C.REPORTING_DAY__OID AS VARCHAR(10)) AS REPORTING_DAY__OID ,
--                CAST(C.TRANSACTION_DATE_DAY__OID AS VARCHAR(10)) AS TRANSACTION_DATE_DAY__OID ,
--                CAST(C.AUTH_STATUS_OID AS VARCHAR(10)) AS AUTH_STATUS_OID ,
--                CAST(C.CLM_USR_OID AS VARCHAR(10)) AS CLM_USR_OID ,
--                CAST(C.AMOUNT_RETAINED_FLAG_OID AS VARCHAR(10)) AS AMOUNT_RETAINED_FLAG_OID ,
--                CAST(C.CLAIM_PAYMENT_AUTH_OID AS VARCHAR(10)) AS CLAIM_PAYMENT_AUTH_OID ,
--                CAST(C.TRANSACTION_REFERENCE AS VARCHAR(255)) AS TRANSACTION_REFERENCE ,
--                CAST(C.TRANSACTION_DATE AS DATETIME) AS TRANSACTION_DATE ,
--                CAST(C.PAYMENT_AUTH_DATE AS DATETIME) AS PAYMENT_AUTH_DATE ,
--                CAST(C.PAYMENT_AUTH_TIME AS VARCHAR(255)) AS PAYMENT_AUTH_TIME ,
--                CAST(C.CLM_TXN_ASLOB AS VARCHAR(255)) AS CLM_TXN_ASLOB ,
--                CAST(C.STATSHEADERSEQ AS VARCHAR(255)) AS STATSHEADERSEQ ,
--                CAST(C.STATSSECTIONSEQ AS VARCHAR(255)) AS STATSSECTIONSEQ ,
--                CAST(C.CLM_TXN_HDR AS VARCHAR(255)) AS CLM_TXN_HDR ,
--                CAST(C.CLM_TXN_AMT AS VARCHAR(255)) AS CLM_TXN_AMT ,
--                CAST(C.CLAIMTRANSACTIONFXRATE AS DECIMAL(15,8)) AS CLAIMTRANSACTIONFXRATE ,--SM 04/10/2018  changed from 18,5 to fix the IDR FX rate .
--                CAST(C.TRANSACTIONICPFLAG AS VARCHAR(255)) AS TRANSACTIONICPFLAG ,
--                CAST(C.TRANSACTIONICP AS DECIMAL(18, 5)) AS TRANSACTIONICP ,
--                CAST(ISNULL(SUM(C.CLM_PD_USD), 0) + ISNULL(SUM(C.CLM_RES_USD),
--                                                           0) AS MONEY) AS CLM_INC_TOT_USD ,
--                CAST(SUM(C.CLM_IND_PD_RI_ORIG) AS MONEY) AS CLM_IND_PD_RI_ORIG ,
--                CAST(SUM(C.CLM_IND_RES_FGU_ORIG) AS MONEY) AS CLM_IND_RES_FGU_ORIG ,
--                CAST(SUM(C.CLM_IND_RES_RI_USD) AS MONEY) AS CLM_IND_RES_RI_USD ,
--                CAST(SUM(C.CLM_PD_RI_ORIG) AS MONEY) AS CLM_PD_RI_ORIG ,
--                CAST(SUM(C.CLM_PD_RI_USD) AS MONEY) AS CLM_PD_RI_USD ,
--                CAST(SUM(C.CLM_PD_USD) AS MONEY) AS CLM_PD_USD ,
--                CAST(SUM(C.CLM_RES_FGU_ORIG) AS MONEY) AS CLM_RES_FGU_ORIG ,
--                CAST(SUM(C.CLM_RES_FGU_USD) AS MONEY) AS CLM_RES_FGU_USD ,
--                CAST(SUM(C.CLM_IND_PD_ORIG) AS MONEY) AS CLM_IND_PD_ORIG ,
--                CAST(SUM(C.CLM_IND_PD_RI_USD) AS MONEY) AS CLM_IND_PD_RI_USD ,
--                CAST(SUM(C.CLM_IND_RES_FGU_USD) AS MONEY) AS CLM_IND_RES_FGU_USD ,
--                CAST(SUM(C.CLM_IND_RES_ORIG) AS MONEY) AS CLM_IND_RES_ORIG ,
--                CAST(SUM(C.CLM_IND_RES_RI_ORIG) AS MONEY) AS CLM_IND_RES_RI_ORIG ,
--                CAST(SUM(C.CLM_RES_RI_ORIG) AS MONEY) AS CLM_RES_RI_ORIG ,
--                CAST(SUM(C.CLM_RES_RI_USD) AS MONEY) AS CLM_RES_RI_USD ,
--                CAST(SUM(C.CLM_IND_RES_USD) AS MONEY) AS CLM_IND_RES_USD ,
--                CAST(ISNULL(SUM(C.CLM_PD_USD), 0) + ISNULL(SUM(C.CLM_PD_RI_USD),
--                                                           0) AS MONEY) AS CLM_PD_GR_USD ,
--                CAST(ISNULL(SUM(C.CLM_PD_ORIG), 0)
--                + ISNULL(SUM(C.CLM_PD_RI_ORIG), 0) AS MONEY) AS CLM_PD_GR_ORIG ,
--                CAST(SUM(C.CLM_PD_ORIG) AS MONEY) AS CLM_PD_ORIG ,
--                CAST(SUM(C.CLM_SAL_RES_USD) AS MONEY) AS CLM_SAL_RES_USD ,
--                CAST(SUM(C.CLM_SUB_PD_ORIG) AS MONEY) AS CLM_SUB_PD_ORIG ,
--                CAST(SUM(C.CLM_SUB_PD_RI_ORIG) AS MONEY) AS CLM_SUB_PD_RI_ORIG ,
--                CAST(SUM(C.CLM_EXP_PD_RI_USD) AS MONEY) AS CLM_EXP_PD_RI_USD ,
--                CAST(SUM(C.CLM_EXP_PD_RI_ORIG) AS MONEY) AS CLM_EXP_PD_RI_ORIG ,
--                CAST(SUM(C.CLM_EXP_PD_ORIG) AS MONEY) AS CLM_EXP_PD_ORIG ,
--                CAST(SUM(C.CLM_EXP_PD_USD) AS MONEY) AS CLM_EXP_PD_USD ,
--                CAST(ISNULL(SUM(C.CLM_PD_ORIG), 0) + ISNULL(SUM(C.CLM_RES_ORIG),
--                                                            0) AS MONEY) AS CLM_INC_TOT_ORIG ,
--                CAST(ISNULL(SUM(C.CLM_RES_RI_ORIG), 0)
--                + ISNULL(SUM(C.CLM_PD_RI_ORIG), 0) AS MONEY) AS CLM_INC_TOT_RI_ORIG ,
--                CAST(ISNULL(SUM(C.CLM_PD_RI_USD), 0)
--                + ISNULL(SUM(C.CLM_RES_RI_USD), 0) AS MONEY) AS CLM_INC_TOT_RI_USD ,
--                CAST(SUM(C.CLM_IND_PD_USD) AS MONEY) AS CLM_IND_PD_USD ,
--                CAST(SUM(C.CLM_SUB_PD_RI_USD) AS MONEY) AS CLM_SUB_PD_RI_USD ,
--                CAST(SUM(C.CLM_SAL_PD_ORIG) AS MONEY) AS CLM_SAL_PD_ORIG ,
--                CAST(SUM(C.CLM_LEG_RES_FGU_ORIG) AS MONEY) AS CLM_LEG_RES_FGU_ORIG ,
--                CAST(SUM(C.CLM_LEG_RES_FGU_USD) AS MONEY) AS CLM_LEG_RES_FGU_USD ,
--                CAST(SUM(C.CLM_LEG_RES_ORIG) AS MONEY) AS CLM_LEG_RES_ORIG ,
--                CAST(SUM(C.CLM_ALAE_PD_RI_USD) AS MONEY) AS CLM_ALAE_PD_RI_USD ,
--                CAST(SUM(C.CLM_ALAE_PD_USD) AS MONEY) AS CLM_ALAE_PD_USD ,
--                CAST(SUM(C.CLM_ALAE_RES_FGU_ORIG) AS MONEY) AS CLM_ALAE_RES_FGU_ORIG ,
--                CAST(SUM(C.CLM_EXP_RES_FGU_ORIG) AS MONEY) AS CLM_EXP_RES_FGU_ORIG ,
--                CAST(SUM(C.CLM_EXP_RES_FGU_USD) AS MONEY) AS CLM_EXP_RES_FGU_USD ,
--                CAST(SUM(C.CLM_EXP_RES_ORIG) AS MONEY) AS CLM_EXP_RES_ORIG ,
--                CAST(SUM(C.CLM_SUB_RES_RI_ORIG) AS MONEY) AS CLM_SUB_RES_RI_ORIG ,
--                CAST(SUM(C.CLM_LEG_RES_RI_ORIG) AS MONEY) AS CLM_LEG_RES_RI_ORIG ,
--                CAST(SUM(C.CLM_LEG_RES_RI_USD) AS MONEY) AS CLM_LEG_RES_RI_USD ,
--                CAST(SUM(C.CLM_EXP_RES_RI_ORIG) AS MONEY) AS CLM_EXP_RES_RI_ORIG ,
--                CAST(SUM(C.CLM_EXP_RES_RI_USD) AS MONEY) AS CLM_EXP_RES_RI_USD ,
--                CAST(SUM(C.CLM_EXP_RES_USD) AS MONEY) AS CLM_EXP_RES_USD ,
--                CAST(SUM(C.CLM_LEG_PD_ORIG) AS MONEY) AS CLM_LEG_PD_ORIG ,
--                CAST(SUM(C.CLM_LEG_PD_RI_ORIG) AS MONEY) AS CLM_LEG_PD_RI_ORIG ,
--                CAST(SUM(C.CLM_LEG_RES_USD) AS MONEY) AS CLM_LEG_RES_USD ,
--                CAST(SUM(C.CLM_LEG_PD_RI_USD) AS MONEY) AS CLM_LEG_PD_RI_USD ,
--                CAST(SUM(C.CLM_LIT_PD_ORIG) AS MONEY) AS CLM_LIT_PD_ORIG ,
--                CAST(SUM(C.CLM_LEG_PD_USD) AS MONEY) AS CLM_LEG_PD_USD ,
--                CAST(SUM(C.CLM_LIT_PD_RI_ORIG) AS MONEY) AS CLM_LIT_PD_RI_ORIG ,
--                CAST(SUM(C.CLM_LIT_PD_RI_USD) AS MONEY) AS CLM_LIT_PD_RI_USD ,
--                CAST(SUM(C.CLM_LIT_PD_USD) AS MONEY) AS CLM_LIT_PD_USD ,
--                CAST(SUM(C.CLM_LIT_RES_FGU_ORIG) AS MONEY) AS CLM_LIT_RES_FGU_ORIG ,
--                CAST(SUM(C.CLM_LIT_RES_FGU_USD) AS MONEY) AS CLM_LIT_RES_FGU_USD ,
--                CAST(SUM(C.CLM_LIT_RES_ORIG) AS MONEY) AS CLM_LIT_RES_ORIG ,
--                CAST(SUM(C.CLM_LIT_RES_RI_ORIG) AS MONEY) AS CLM_LIT_RES_RI_ORIG ,
--                CAST(SUM(C.CLM_SAL_PD_RI_ORIG) AS MONEY) AS CLM_SAL_PD_RI_ORIG ,
--                CAST(SUM(C.CLM_SAL_PD_USD) AS MONEY) AS CLM_SAL_PD_USD ,
--                CAST(SUM(C.CLM_SAL_RES_FGU_ORIG) AS MONEY) AS CLM_SAL_RES_FGU_ORIG ,
--                CAST(SUM(C.CLM_SAL_RES_FGU_USD) AS MONEY) AS CLM_SAL_RES_FGU_USD ,
--                CAST(SUM(C.CLM_SAL_RES_RI_ORIG) AS MONEY) AS CLM_SAL_RES_RI_ORIG ,
--                CAST(SUM(C.CLM_SAL_RES_RI_USD) AS MONEY) AS CLM_SAL_RES_RI_USD ,
--                CAST(SUM(C.MVMT_AMT_USD) AS MONEY) AS MVMT_AMT_USD ,
--                CAST(SUM(C.CLM_LIT_RES_RI_USD) AS MONEY) AS CLM_LIT_RES_RI_USD ,
--                CAST(SUM(C.CLM_LIT_RES_USD) AS MONEY) AS CLM_LIT_RES_USD ,
--                CAST(SUM(C.CLM_SUB_PD_USD) AS MONEY) AS CLM_SUB_PD_USD ,
--                CAST(SUM(C.CLM_SUB_RES_FGU_USD) AS MONEY) AS CLM_SUB_RES_FGU_USD ,
--                CAST(SUM(C.CLM_DEF_RES_USD) AS MONEY) AS CLM_DEF_RES_USD ,
--                CAST(SUM(C.CLM_ALAE_RES_FGU_USD) AS MONEY) AS CLM_ALAE_RES_FGU_USD ,
--                CAST(SUM(C.CLM_ALAE_RES_ORIG) AS MONEY) AS CLM_ALAE_RES_ORIG ,
--                CAST(SUM(C.CLM_ALAE_RES_RI_ORIG) AS MONEY) AS CLM_ALAE_RES_RI_ORIG ,
--                CAST(SUM(C.CLM_SUB_RES_ORIG) AS MONEY) AS CLM_SUB_RES_ORIG ,
--                CAST(ISNULL(SUM(C.CLM_PD_ORIG), 0)
--                + ISNULL(SUM(C.CLM_PD_RI_ORIG), 0) + ISNULL(SUM(C.CLM_RES_ORIG),
--                                                            0)
--                + ISNULL(SUM(C.CLM_RES_RI_ORIG), 0) AS MONEY) AS CLM_INC_TOT_GRS_ORIG ,
--                CAST(ISNULL(SUM(C.CLM_PD_USD), 0) + ISNULL(SUM(C.CLM_RES_USD),
--                                                           0)
--                + ISNULL(SUM(C.CLM_RES_RI_USD), 0)
--                + ISNULL(SUM(C.CLM_PD_RI_USD), 0) AS MONEY) AS CLM_INC_TOT_GRS_USD ,
--                CAST(SUM(C.CLM_ALAE_RES_RI_USD) AS MONEY) AS CLM_ALAE_RES_RI_USD ,
--                CAST(SUM(C.CLM_SUB_RES_RI_USD) AS MONEY) AS CLM_SUB_RES_RI_USD ,
--                CAST(SUM(C.CLM_ALAE_RES_USD) AS MONEY) AS CLM_ALAE_RES_USD ,
--                CAST(SUM(C.CLM_SUB_RES_USD) AS MONEY) AS CLM_SUB_RES_USD ,
--                CAST(SUM(C.CLM_DEF_PD_ORIG) AS MONEY) AS CLM_DEF_PD_ORIG ,
--                CAST(SUM(C.MVMT_AMT) AS MONEY) AS MVMT_AMT ,
--                CAST(SUM(C.CLM_DEF_PD_RI_ORIG) AS MONEY) AS CLM_DEF_PD_RI_ORIG ,
--                CAST(SUM(C.CLM_DEF_PD_RI_USD) AS MONEY) AS CLM_DEF_PD_RI_USD ,
--                CAST(SUM(C.CLM_DEF_PD_USD) AS MONEY) AS CLM_DEF_PD_USD ,
--                CAST(SUM(C.CLM_DEF_RES_FGU_ORIG) AS MONEY) AS CLM_DEF_RES_FGU_ORIG ,
--                CAST(SUM(C.CLM_DEF_RES_FGU_USD) AS MONEY) AS CLM_DEF_RES_FGU_USD ,
--                CAST(SUM(C.CLM_DEF_RES_ORIG) AS MONEY) AS CLM_DEF_RES_ORIG ,
--                CAST(SUM(C.CLM_SUB_RES_FGU_ORIG) AS MONEY) AS CLM_SUB_RES_FGU_ORIG ,
--                CAST(SUM(C.CLM_DEF_RES_RI_ORIG) AS MONEY) AS CLM_DEF_RES_RI_ORIG ,
--                CAST(SUM(C.CLM_DEF_RES_RI_USD) AS MONEY) AS CLM_DEF_RES_RI_USD ,
--                CAST(SUM(C.TRN_AMT) AS MONEY) AS TRN_AMT ,
--                CAST(SUM(C.CLM_RES_USD) AS MONEY) AS CLM_RES_USD ,
--                CAST(SUM(C.TRAN_AMT_USD) AS MONEY) AS TRAN_AMT_USD ,
--                CAST(SUM(C.CLM_SAL_PD_RI_USD) AS MONEY) AS CLM_SAL_PD_RI_USD ,
--                CAST(SUM(C.CLM_SAL_RES_ORIG) AS MONEY) AS CLM_SAL_RES_ORIG ,
--                CAST(SUM(C.CLM_ALAE_PD_ORIG) AS MONEY) AS CLM_ALAE_PD_ORIG ,
--                CAST(SUM(C.CLM_ALAE_PD_RI_ORIG) AS MONEY) AS CLM_ALAE_PD_RI_ORIG ,
--                CAST(NULL AS [money]) AS [DEF_DED_PD] ,
--                CAST(NULL AS [money]) AS [IND_DED_PD] ,
--                CAST(NULL AS [money]) AS [DEF_DED_RES] ,
--                CAST(NULL AS [money]) AS [IND_DED_RES] ,
--                CAST(NULL AS [money]) AS [DEF_DED_RECOVERED] ,
--                CAST(NULL AS [money]) AS [IND_DED_RECOVERED] ,
--                CAST(NULL AS [money]) AS [LAE_RECOVERED] ,
--                CAST(NULL AS [money]) AS [IND_OTHER_RECOVERED] ,
--                CAST(NULL AS [varchar](50)) AS [TRANSACTION_INS_CD] ,
--                CAST(NULL AS [varchar](50)) AS [FINPRODGROUP] ,
--                CAST(NULL AS [varchar](50)) AS [RESERVEGROUP] ,
--                CAST(NULL AS [varchar](50)) AS [COVERAGE] ,
--                CAST(NULL AS [varchar](35)) AS [INVOICE_NUMBER] ,
--                CAST(NULL AS [varchar](2)) AS [MEDICAL_1099] ,
--                CAST(NULL AS [varchar](2)) AS [ATTORNEY_1099] ,
--                CAST(NULL AS [varchar](2)) AS [CLAIMANT_OTHER_INCOME_1099] ,
--                CAST(NULL AS [varchar](25)) AS [PAYMENTMETHOD] ,
--                CAST(NULL AS [money]) AS CLM_DEF_RES_USD_CALC ,
--                CAST(NULL AS [money]) AS CLM_IND_RES_USD_CALC ,
--                CAST(NULL AS [money]) AS CLM_LEG_RES_USD_CALC ,
--                CAST(NULL AS [money]) AS CLM_LIT_RES_USD_CALC ,
--                CAST(NULL AS [money]) AS CLM_PD_RI_SETT ,
--                CAST(NULL AS [money]) AS CLM_PD_SETT ,
--                CAST(SUM(C.CLM_RES_ORIG) AS [money]) AS CLM_RES_ORIG ,
--                CAST(NULL AS [money]) AS CLM_RES_USD_CALC ,
--                CAST(NULL AS [money]) AS CLM_SAL_RES_USD_CALC ,
--                CAST(NULL AS [money]) AS CLM_SUB_RES_USD_CALC ,
--                CAST(NULL AS [money]) AS MVMT_AMT_SETT ,
--                CAST(NULL AS [money]) AS CLM_ALAE_RES_USD_CALC ,
--                CAST(NULL AS [money]) AS CLM_EXP_RES_USD_CALC ,
--                CAST('7061534' AS [varchar](50)) AS PART_OID , -- uncoded tq 24-apr-2012
--                CAST(NULL AS [varchar](3)) AS SettCurrCode ,
--                CAST(NULL AS [varchar](200)) AS BANK_ACCT_DESC ,
--                CAST(NULL AS NUMERIC(18, 8)) AS dSettROE ,
--                CAST(NULL AS NUMERIC(18, 8)) AS dSignedLinePC ,
--                CAST(NULL AS INT) AS lClaimMovementKey,
--                --ms 07302012
--                CAST (NULL AS VARCHAR(20)) AS REINSDESIGNATIONCODE1,
--				        CAST (NULL AS VARCHAR(20)) AS REINSDESIGNATIONCODE2,
--				        accounting_period_date,
--				        source_key
--        --INTO    edw_preprod.WHSUSR.RS_DIRECT_CLAIM_IN
--        --INTO Sandbox.nreilly.RS_DIRECT_CLAIM_IN
--        FROM    ( SELECT    ISNULL(CASE K1.MSTR_PLCY_3
--                                     WHEN '$NOOID' THEN NULL
--                                     ELSE K1.MSTR_PLCY_3
--                                   END,
--                                   ISNULL(CASE K1.MSTR_PLCY_2
--                                            WHEN '$NOOID' THEN NULL
--                                            ELSE K1.MSTR_PLCY_2
--                                          END,
--                                          ISNULL(CASE K1.MSTR_PLCY_1
--                                                   WHEN '$NOOID' THEN NULL
--                                                   ELSE K1.MSTR_PLCY_1
--                                                 END, K1.MSTR_PLCY))) AS DIRECT_MSTR_PLCY_OID ,
--                            ISNULL(CASE K2.MSTR_PLCY_3
--                                     WHEN '$NOOID' THEN NULL
--                                     ELSE K2.MSTR_PLCY_3
--                                   END,
--                                   ISNULL(CASE K2.MSTR_PLCY_2
--                                            WHEN '$NOOID' THEN NULL
--                                            ELSE K2.MSTR_PLCY_2
--                                          END,
--                                          ISNULL(CASE K2.MSTR_PLCY_1
--                                                   WHEN '$NOOID' THEN NULL
--                                                   ELSE K2.MSTR_PLCY_1
--                                                 END, K2.MSTR_PLCY))) AS CEDED_MSTR_PLCY_OID ,
--                            K0.CLAIM_MVMT_TYPE_2 AS CLAIM_MVMT_TYPE_2_OID ,
--                            K0.CLAIM_SECTION AS CLM_SECT_OID ,
--                            K0.CLM_PAID_FROM_DAY AS CLM_PAID_FROM_DAY__OID ,
--                            K0.CLM_PAID_TO_DAY AS CLM_PAID_TO_DAY__OID ,
--                            K0.ENTRY_DATE_DAY AS ENTRY_DATE_DAY__OID ,
--                            K0.FGU_AMOUNT AS FGU_AMOUNT_OID ,
--                            K0.GGN_OUTSTANDING_TYPE AS GGN_OUTSTANDING_TYPE_OID ,
--                            K0.ORIG_ORIGINAL_CURRENCY AS ORIG_ORIG_CURR_OID ,
--                            K0.OUTSTANDING_PAYMENT AS OUTSTANDING_PAYMENT_OID ,
--                            K0.RI_ATTACHMENT_SEQUENCE AS RI_ATTACHMENT_SEQUENCE_OI ,
--                            K0.PAYMENT_DAY AS PAYMENT_DAY__OID ,
--                            K0.PAYEE AS PAYEE_OID ,
--                            K0.OS_STATUS AS OS_STATUS_OID ,
--                            K0.POSTING_DAY AS POSTING_DAY__OID ,
--                            K0.REPORTING_DAY AS REPORTING_DAY__OID ,
--                            K0.TRANSACTION_DATE_DAY AS TRANSACTION_DATE_DAY__OID ,
--                            K0.AUTHORISATION_STATUS AS AUTH_STATUS_OID ,
--                            K0.CLAIM_USER AS CLM_USR_OID ,
--                            K0.AMOUNT_RETAINED_FLAG AS AMOUNT_RETAINED_FLAG_OID ,
--                            K0.CLAIM_PAYMENT_AUTHORISER AS CLAIM_PAYMENT_AUTH_OID ,
--                            K0.TRANSACTION_REF AS TRANSACTION_REFERENCE ,
--                            K0.TRANSACTION_DATE AS TRANSACTION_DATE ,
--                            K0.PAYMENT_AUTH_DATE AS PAYMENT_AUTH_DATE ,
--                            K0.PAYMENT_AUTH_TIME AS PAYMENT_AUTH_TIME ,
--                            K0.CLM_TXN_ASLOB AS CLM_TXN_ASLOB ,
--                            K0.STATSHEADERSEQ AS STATSHEADERSEQ ,
--                            K0.STATSSECTIONSEQ AS STATSSECTIONSEQ ,
--                            K0.CLM_TXN_HDR AS CLM_TXN_HDR ,
--                            K0.CLM_TXN_AMT AS CLM_TXN_AMT ,
--                            K0.CLAIMTRANSACTIONFXRATE AS CLAIMTRANSACTIONFXRATE ,
--                            K0.TRANSACTIONICPFLAG AS TRANSACTIONICPFLAG ,
--                            K0.TRANSACTIONICP AS TRANSACTIONICP ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT_USD
--                                     ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_PD_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN CASE
--                                                              WHEN K0.OS_STATUS NOT IN (
--                                                              '4500534',
--                                                              '4500538' )
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.FGU_AMOUNT = '508664'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_RES_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
--                                                              '614226',
--                                                              '69270416' )
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT
--                                     ELSE CASE WHEN K0.TRAN_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_IND_PD_RI_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '574614'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
--                                                              '614226',
--                                                              '69270416' )
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_IND_RES_FGU_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN CASE
--                                                              WHEN K0.OS_STATUS NOT IN (
--                                                              '4500534',
--                                                              '4500538' )
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.FGU_AMOUNT = '508664'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
--                                                              '614226',
--                                                              '69270416' )
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_IND_RES_RI_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT
--                                     ELSE CASE WHEN K0.TRAN_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_PD_RI_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT_USD
--                                     ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_PD_RI_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '574614'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_RES_FGU_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '574614'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_RES_FGU_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
--                                                              '614226',
--                                                              '69270416' )
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT
--                                     ELSE CASE WHEN K0.TRAN_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_IND_PD_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
--                                                              '614226',
--                                                              '69270416' )
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT_USD
--                                     ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_IND_PD_RI_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '574614'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
--                                                              '614226',
--                                                              '69270416' )
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_IND_RES_FGU_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN CASE
--                                                              WHEN K0.OS_STATUS NOT IN (
--                                                              '4500534',
--                                                              '4500538' )
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.FGU_AMOUNT = '508664'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
--                                                              '614226',
--                                                              '69270416' )
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_IND_RES_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN CASE
--                                                              WHEN K0.OS_STATUS NOT IN (
--                                                              '4500534',
--                                                              '4500538' )
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.FGU_AMOUNT = '508664'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
--                                                              '614226',
--                                                              '69270416' )
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_IND_RES_RI_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN CASE
--                                                              WHEN K0.OS_STATUS NOT IN (
--                                                              '4500534',
--                                                              '4500538' )
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.FGU_AMOUNT = '508664'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.AMOUNT_RETAINED_FLAG != '28598841'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_RES_RI_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN CASE
--                                                              WHEN K0.OS_STATUS NOT IN (
--                                                              '4500534',
--                                                              '4500538' )
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.FGU_AMOUNT = '508664'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.AMOUNT_RETAINED_FLAG != '28598841'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_RES_RI_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN CASE
--                                                              WHEN K0.OS_STATUS NOT IN (
--                                                              '4500534',
--                                                              '4500538' )
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.FGU_AMOUNT = '508664'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_RES_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN CASE
--                                                              WHEN K0.OS_STATUS NOT IN (
--                                                              '4500534',
--                                                              '4500538' )
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.FGU_AMOUNT = '508664'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
--                                                              '614226',
--                                                              '69270416' )
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_IND_RES_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT
--                                     ELSE CASE WHEN K0.TRAN_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_PD_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SAL_RES_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614234'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT
--                                     ELSE CASE WHEN K0.TRAN_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SUB_PD_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614234'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT
--                                     ELSE CASE WHEN K0.TRAN_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SUB_PD_RI_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416xxx'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT_USD
--                                     ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_EXP_PD_RI_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416xxx'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT
--                                     ELSE CASE WHEN K0.TRAN_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_EXP_PD_RI_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416xxx'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT
--                                     ELSE CASE WHEN K0.TRAN_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_EXP_PD_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416xxx'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT_USD
--                                     ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_EXP_PD_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
--                                                              '614226',
--                                                              '69270416' )
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT_USD
--                                     ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_IND_PD_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614234'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT_USD
--                                     ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SUB_PD_RI_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT
--                                     ELSE CASE WHEN K0.TRAN_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SAL_PD_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '574614'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LEG_RES_FGU_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '574614'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69053169'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LEG_RES_FGU_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69053169'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LEG_RES_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614218'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT_USD
--                                     ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_ALAE_PD_RI_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614218'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT_USD
--                                     ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_ALAE_PD_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '574614'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614218'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_ALAE_RES_FGU_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '574614'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416xxx'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_EXP_RES_FGU_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '574614'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416xxx'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_EXP_RES_FGU_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416xxx'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_EXP_RES_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614234'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SUB_RES_RI_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69053169'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LEG_RES_RI_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69053169'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LEG_RES_RI_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416xxx'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_EXP_RES_RI_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416xxx'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_EXP_RES_RI_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416xxx'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_EXP_RES_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69053169'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT
--                                     ELSE CASE WHEN K0.TRAN_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LEG_PD_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69053169'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT
--                                     ELSE CASE WHEN K0.TRAN_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LEG_PD_RI_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69053169'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LEG_RES_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69053169'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT_USD
--                                     ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LEG_PD_RI_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT
--                                     ELSE CASE WHEN K0.TRAN_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LIT_PD_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69053169'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT_USD
--                                     ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LEG_PD_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT
--                                     ELSE CASE WHEN K0.TRAN_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LIT_PD_RI_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT_USD
--                                     ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LIT_PD_RI_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT_USD
--                                     ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LIT_PD_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '574614'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LIT_RES_FGU_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '574614'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LIT_RES_FGU_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LIT_RES_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LIT_RES_RI_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT
--                                     ELSE CASE WHEN K0.TRAN_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SAL_PD_RI_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT_USD
--                                     ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SAL_PD_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '574614'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SAL_RES_FGU_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '574614'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SAL_RES_FGU_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SAL_RES_RI_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SAL_RES_RI_USD ,
--                            SUM(K0.MVMT_AMT_USD) AS MVMT_AMT_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LIT_RES_RI_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_LIT_RES_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614234'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT_USD
--                                     ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SUB_PD_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '574614'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614234'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SUB_RES_FGU_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614222'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_DEF_RES_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '574614'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614218'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_ALAE_RES_FGU_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614218'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_ALAE_RES_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614218'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_ALAE_RES_RI_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614234'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SUB_RES_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614218'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_ALAE_RES_RI_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614234'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SUB_RES_RI_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614218'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_ALAE_RES_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614234'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SUB_RES_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614222'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT
--                                     ELSE CASE WHEN K0.TRAN_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_DEF_PD_ORIG ,
--                            SUM(K0.MVMT_AMT) AS MVMT_AMT ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614222'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT
--                                     ELSE CASE WHEN K0.TRAN_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_DEF_PD_RI_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614222'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT_USD
--                                     ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_DEF_PD_RI_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614222'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT_USD
--                                     ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_DEF_PD_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '574614'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614222'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_DEF_RES_FGU_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '574614'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614222'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_DEF_RES_FGU_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614222'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_DEF_RES_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '574614'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614234'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SUB_RES_FGU_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614222'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_DEF_RES_RI_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614222'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT_USD
--                                     ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_DEF_RES_RI_USD ,
--                            SUM(K0.TRAN_AMT) AS TRN_AMT ,
--                            SUM(K0.TRAN_AMT_USD) AS TRAN_AMT_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT_USD
--                                     ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SAL_PD_RI_USD ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.FGU_AMOUNT = '508664'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                              THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                              END
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.MVMT_AMT
--                                     ELSE CASE WHEN K0.MVMT_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_SAL_RES_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614218'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT
--                                     ELSE CASE WHEN K0.TRAN_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_ALAE_PD_ORIG ,
--                            SUM(CASE WHEN CASE WHEN CASE WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
--                                                         THEN 1
--                                                         ELSE 0
--                                                    END = 1
--                                               THEN CASE WHEN CASE
--                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614218'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1
--                                                         THEN CASE
--                                                              WHEN CASE
--                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
--                                                              THEN 1
--                                                              ELSE 0
--                                                              END = 1 THEN 1
--                                                              END
--                                                    END
--                                          END = 1 THEN K0.TRAN_AMT
--                                     ELSE CASE WHEN K0.TRAN_AMT = NULL
--                                               THEN NULL
--                                               ELSE 0
--                                          END
--                                END) AS CLM_ALAE_PD_RI_ORIG,
--                            mtap.K1PERIOD_OF_TIME AS accounting_period_date,
--                            2 AS source_key  -- genius
--                  FROM      EDW_PREPROD..TDS_CLAIM AS K0
--                            JOIN EDW_PREPROD..MAP_POLICY AS K1 ON K0.Direct_Master_Policy = K1.BE_ID
--                            JOIN EDW_PREPROD..MAP_POLICY AS K2 ON K0.CEDED_MASTER_POLICY = K2.BE_ID
--                            JOIN EDW_PREPROD..MAP_TIME mtap ON K0.REPORTING_DAY = mtap.BE_ID
--                  WHERE     K0.AD_ID = '6010967'
--        --AND K1.START_DATE <= GETDATE()
--                            AND K1.END_DATE = '9999-12-31'-- > GETDATE()
--        --AND K2.START_DATE <= GETDATE()
--                            AND K2.END_DATE = '9999-12-31' -- > GETDATE()
--                            AND mtap.K1PERIOD_OF_TIME >= @vdt_partition_date
--GROUP BY                    ISNULL(CASE K1.MSTR_PLCY_3
--                                     WHEN '$NOOID' THEN NULL
--                                     ELSE K1.MSTR_PLCY_3
--                                   END,
--                                   ISNULL(CASE K1.MSTR_PLCY_2
--                                            WHEN '$NOOID' THEN NULL
--                                            ELSE K1.MSTR_PLCY_2
--                                          END,
--                                          ISNULL(CASE K1.MSTR_PLCY_1
--                                                   WHEN '$NOOID' THEN NULL
--                                                   ELSE K1.MSTR_PLCY_1
--                                                 END, K1.MSTR_PLCY))) ,
--                            ISNULL(CASE K2.MSTR_PLCY_3
--                                     WHEN '$NOOID' THEN NULL
--                                     ELSE K2.MSTR_PLCY_3
--                                   END,
--                                   ISNULL(CASE K2.MSTR_PLCY_2
--                                            WHEN '$NOOID' THEN NULL
--                                            ELSE K2.MSTR_PLCY_2
--                                          END,
--                                          ISNULL(CASE K2.MSTR_PLCY_1
--                                                   WHEN '$NOOID' THEN NULL
--                                                   ELSE K2.MSTR_PLCY_1
--                                                 END, K2.MSTR_PLCY))) ,
--                            K0.CLAIM_MVMT_TYPE_2 ,
--                            K0.CLAIM_SECTION ,
--                            K0.CLM_PAID_FROM_DAY ,
--                            K0.CLM_PAID_TO_DAY ,
--                            K0.ENTRY_DATE_DAY ,
--                            K0.FGU_AMOUNT ,
--                            K0.GGN_OUTSTANDING_TYPE ,
--                            K0.ORIG_ORIGINAL_CURRENCY ,
--                            K0.OUTSTANDING_PAYMENT ,
--                            K0.RI_ATTACHMENT_SEQUENCE ,
--                            K0.PAYMENT_DAY ,
--                            K0.PAYEE ,
--                            K0.OS_STATUS ,
--                            K0.POSTING_DAY ,
--                            K0.REPORTING_DAY ,
--                            K0.TRANSACTION_DATE_DAY ,
--                            K0.AUTHORISATION_STATUS ,
--                            K0.CLAIM_USER ,
--                            K0.AMOUNT_RETAINED_FLAG ,
--                            K0.CLAIM_PAYMENT_AUTHORISER ,
--                            K0.TRANSACTION_REF ,
--                            K0.TRANSACTION_DATE ,
--                            K0.PAYMENT_AUTH_DATE ,
--                            K0.PAYMENT_AUTH_TIME ,
--                            K0.CLM_TXN_ASLOB ,
--                            K0.STATSHEADERSEQ ,
--                            K0.STATSSECTIONSEQ ,
--                            K0.CLM_TXN_HDR ,
--                            K0.CLM_TXN_AMT ,
--                            K0.CLAIMTRANSACTIONFXRATE ,
--                            K0.TRANSACTIONICPFLAG ,
--                            K0.TRANSACTIONICP,
--                            mtap.K1PERIOD_OF_TIME
--                ) AS C
--        GROUP BY C.DIRECT_MSTR_PLCY_OID ,
--                C.CEDED_MSTR_PLCY_OID ,
--                C.CLAIM_MVMT_TYPE_2_OID ,
--                C.CLM_SECT_OID ,
--                C.CLM_PAID_FROM_DAY__OID ,
--                C.CLM_PAID_TO_DAY__OID ,
--                C.ENTRY_DATE_DAY__OID ,
--                C.FGU_AMOUNT_OID ,
--                C.GGN_OUTSTANDING_TYPE_OID ,
--                C.ORIG_ORIG_CURR_OID ,
--                C.OUTSTANDING_PAYMENT_OID ,
--                C.RI_ATTACHMENT_SEQUENCE_OI ,
--                C.PAYMENT_DAY__OID ,
--                C.PAYEE_OID ,
--                C.OS_STATUS_OID ,
--                C.POSTING_DAY__OID ,
--                C.REPORTING_DAY__OID ,
--                C.TRANSACTION_DATE_DAY__OID ,
--                C.AUTH_STATUS_OID ,
--                C.CLM_USR_OID ,
--                C.AMOUNT_RETAINED_FLAG_OID ,
--                C.CLAIM_PAYMENT_AUTH_OID ,
--                C.TRANSACTION_REFERENCE ,
--                C.TRANSACTION_DATE ,
--                C.PAYMENT_AUTH_DATE ,
--                C.PAYMENT_AUTH_TIME ,
--                C.CLM_TXN_ASLOB ,
--                C.STATSHEADERSEQ ,
--                C.STATSSECTIONSEQ ,
--                C.CLM_TXN_HDR ,
--                C.CLM_TXN_AMT ,
--                C.CLAIMTRANSACTIONFXRATE ,
--                C.TRANSACTIONICPFLAG ,
--                C.TRANSACTIONICP,
--                C.accounting_period_date,
--                C.source_key
--        OPTION  ( MAXDOP 8 ) ;
  
  
  --Moved this code in here from edw_staging.ssis.usp_STG_Clm_Cleanup_Cancelled_Rejected
  --for the sake of clarity
--  delete from edw_preprod.WHSUSR.RS_DIRECT_CLAIM_IN
--from
--edw_preprod.WHSUSR.RS_DIRECT_CLAIM_IN CLM
--inner join edw_preprod.dbo.MAP_AUTH_STATUS AUTH ON 
--	clm.AUTH_STATUS_OID=auth.be_id and auth.end_date='12/31/9999'
--inner join edw_preprod.dbo.MAP_GGN_OUTSTANDING_PAYME GG_TYPE on
--	clm.GGN_OUTSTANDING_TYPE_OID=gg_type.be_id and gg_type.END_DATE='12/31/9999'
--inner join EDW_PREPROD.dbo.MAP_OS_STATUS OS_STAT ON
--	clm.OS_STATUS_OID=OS_STAT.BE_ID AND os_stat.end_date='12/31/9999'
--inner join EDW_PREPROD.dbo.MAP_OUTSTANDING_PAYMENT OUT_PAY on
--	clm.OUTSTANDING_PAYMENT_OID=out_pay.be_id and out_pay.end_date='12/31/9999'
--where
--	(auth.auth_status_name IN ('Cancelled'))--,'Un-Authorised'))
--	OR
--	(GG_TYPE.GGN_OUTSTANDING_TYPE_NAME='Advised' and OS_STAT.OS_STATUS_NAME='O/S Rejected')

	
 /*Collect values for the etl_contoller:*/  
        SET @vn_rows_processed = ROWCOUNT_BIG()  
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()  
  
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP  
	    
        SET @vn_max_external_event_id = etl.dbo.get_day_key(GETDATE() - 1)
	    
        SET @vdt_data_datetime = etl.dbo.get_sql_date(@vn_max_external_event_id)
  
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pn_max_external_event_id = @vn_max_external_event_id,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_processed_event_id    
  
        COMMIT TRANSACTION

    END TRY  
    BEGIN CATCH  
        IF @@TRANCOUNT > 0 
            ROLLBACK TRANSACTION ;  
  
 /*Log the process to the etl_controller table:*/  
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP  
        SET @vn_error = ERROR_NUMBER()  
        SET @vn_error_severity = ERROR_SEVERITY() ;  
        SET @vn_error_state = ERROR_STATE() ;  
  
        SET @vs_user_message = 'Error: Loading ' + @vs_process_name
            + ' data between event range '
            + ISNULL(CAST(@vn_max_processed_event_id AS VARCHAR), '0')
            + ' and ' + ISNULL(CAST(GETDATE() AS VARCHAR), 'NULL') + ' .'  
  
        EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_processed_event_id  
  
 /*Log the error into the error_log table */  
        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @user_message = @vs_user_message, @status = 0,
            @remedy = 'Contact DB-DW'  
  
 /*Still need to raise the Error back to SQL Agent*/  
        SET @vs_user_message = @vs_user_message + ERROR_MESSAGE() ;  
        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )  
  
    END CATCH

