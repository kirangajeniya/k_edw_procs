-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_rs_direct_claim_edw_2_ebao_na_POC



CREATE     PROCEDURE [dbo].[usp_load_rs_direct_claim_edw_2_ebao_na_POC]
/************************************
09/2023 Punna Reddy  CDP-401    correct CLAIMTRANSACTIONFXRATE updated in RSDC
02/2024 Sonal Pathak SD-174086  Populate DEF_DED_RECOVERED and IND_DED_RECOVERED for Websure 
10/2024 Sonal Pathak CDPNA-14   Modified from original procedure in order to load ebaoNA data without partition filter
************************************/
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

	declare @p_source_key TINYINT = 19;
  
    SET @vn_error = 0;  

    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
        
    SET @vn_rows_processed = 0;  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;  
  
    SELECT  @vn_max_processed_event_id = max_processed_event_id
    FROM    ETL.dbo.etl_controller
    WHERE   process_name = @vs_process_name;  

    BEGIN TRY  
        BEGIN TRANSACTION;  

        DECLARE @vdt_partition_date DATETIME;
        SELECT  @vdt_partition_date = current_partition_date
        FROM    EDW_PREPROD.dbo.partition_manager
        WHERE   table_name = 'ALL';

		--list the new audit numbers to load into RSDC--
        SELECT DISTINCT TDS.audit_number
        INTO #missing_rs_audit_numbers
        FROM 
			EDW_PREPROD.edw2.tds_direct_claim TDS LEFT OUTER JOIN
			EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM RSC ON 
				TDS.audit_number=RSC.audit_number AND TDS.source_key=RSC.source_key
        WHERE 
			TDS.source_key = @p_source_key
            --AND TDS.insert_datetime > GETDATE() - 14
			AND rsc.source_key IS NULL

        CREATE UNIQUE NONCLUSTERED INDEX audit_number_temp
        ON #missing_rs_audit_numbers (audit_number);
		
        INSERT  INTO EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM
                ( DIRECT_MSTR_PLCY_OID ,
                  CEDED_MSTR_PLCY_OID ,
                  CLAIM_MVMT_TYPE_2_OID ,
                  CLM_SECT_OID ,
                  CLM_PAID_FROM_DAY__OID ,
                  CLM_PAID_TO_DAY__OID ,
                  ENTRY_DATE_DAY__OID ,
                  FGU_AMOUNT_OID ,
                  GGN_OUTSTANDING_TYPE_OID ,
                  ORIG_ORIG_CURR_OID ,
                  OUTSTANDING_PAYMENT_OID ,
                  RI_ATTACHMENT_SEQUENCE_OI ,
                  PAYMENT_DAY__OID ,
                  PAYEE_OID ,
                  OS_STATUS_OID ,
                  POSTING_DAY__OID ,
                  REPORTING_DAY__OID ,
                  TRANSACTION_DATE_DAY__OID ,
                  AUTH_STATUS_OID ,
                  CLM_USR_OID ,
                  AMOUNT_RETAINED_FLAG_OID ,
                  CLAIM_PAYMENT_AUTH_OID ,
                  TRANSACTION_REFERENCE ,
                  TRANSACTION_DATE ,
                  PAYMENT_AUTH_DATE ,
                  PAYMENT_AUTH_TIME ,
                  CLM_TXN_ASLOB ,
                  STATSHEADERSEQ ,
                  STATSSECTIONSEQ ,
                  CLM_TXN_HDR ,
                  CLM_TXN_AMT ,
                  CLAIMTRANSACTIONFXRATE ,
                  TRANSACTIONICPFLAG ,
                  TRANSACTIONICP ,
                  CLM_INC_TOT_USD ,
                  CLM_IND_PD_RI_ORIG ,
                  CLM_IND_RES_FGU_ORIG ,
                  CLM_IND_RES_RI_USD ,
                  CLM_PD_RI_ORIG ,
                  CLM_PD_RI_USD ,
                  CLM_PD_USD ,
                  CLM_RES_FGU_ORIG ,
                  CLM_RES_FGU_USD ,
                  CLM_IND_PD_ORIG ,
                  CLM_IND_PD_RI_USD ,
                  CLM_IND_RES_FGU_USD ,
                  CLM_IND_RES_ORIG ,
                  CLM_IND_RES_RI_ORIG ,
                  CLM_RES_RI_ORIG ,
                  CLM_RES_RI_USD ,
                  CLM_IND_RES_USD ,
                  CLM_PD_GR_USD ,
                  CLM_PD_GR_ORIG ,
                  CLM_PD_ORIG ,
                  CLM_SAL_RES_USD ,
                  CLM_SUB_PD_ORIG ,
                  CLM_SUB_PD_RI_ORIG ,
                  CLM_EXP_PD_RI_USD ,
                  CLM_EXP_PD_RI_ORIG ,
                  CLM_EXP_PD_ORIG ,
                  CLM_EXP_PD_USD ,
                  CLM_INC_TOT_ORIG ,
                  CLM_INC_TOT_RI_ORIG ,
                  CLM_INC_TOT_RI_USD ,
                  CLM_IND_PD_USD ,
                  CLM_SUB_PD_RI_USD ,
                  CLM_SAL_PD_ORIG ,
                  CLM_LEG_RES_FGU_ORIG ,
                  CLM_LEG_RES_FGU_USD ,
                  CLM_LEG_RES_ORIG ,
                  CLM_ALAE_PD_RI_USD ,
                  CLM_ALAE_PD_USD ,
                  CLM_ALAE_RES_FGU_ORIG ,
                  CLM_EXP_RES_FGU_ORIG ,
                  CLM_EXP_RES_FGU_USD ,
                  CLM_EXP_RES_ORIG ,
                  CLM_SUB_RES_RI_ORIG ,
                  CLM_LEG_RES_RI_ORIG ,
                  CLM_LEG_RES_RI_USD ,
                  CLM_EXP_RES_RI_ORIG ,
                  CLM_EXP_RES_RI_USD ,
                  CLM_EXP_RES_USD ,
                  CLM_LEG_PD_ORIG ,
                  CLM_LEG_PD_RI_ORIG ,
                  CLM_LEG_RES_USD ,
                  CLM_LEG_PD_RI_USD ,
                  CLM_LIT_PD_ORIG ,
                  CLM_LEG_PD_USD ,
                  CLM_LIT_PD_RI_ORIG ,
                  CLM_LIT_PD_RI_USD ,
                  CLM_LIT_PD_USD ,
                  CLM_LIT_RES_FGU_ORIG ,
                  CLM_LIT_RES_FGU_USD ,
                  CLM_LIT_RES_ORIG ,
                  CLM_LIT_RES_RI_ORIG ,
                  CLM_SAL_PD_RI_ORIG ,
                  CLM_SAL_PD_USD ,
                  CLM_SAL_RES_FGU_ORIG ,
                  CLM_SAL_RES_FGU_USD ,
                  CLM_SAL_RES_RI_ORIG ,
                  CLM_SAL_RES_RI_USD ,
                  MVMT_AMT_USD ,
                  CLM_LIT_RES_RI_USD ,
                  CLM_LIT_RES_USD ,
                  CLM_SUB_PD_USD ,
                  CLM_SUB_RES_FGU_USD ,
                  CLM_DEF_RES_USD ,
                  CLM_ALAE_RES_FGU_USD ,
                  CLM_ALAE_RES_ORIG ,
                  CLM_ALAE_RES_RI_ORIG ,
                  CLM_SUB_RES_ORIG ,
                  CLM_INC_TOT_GRS_ORIG ,
                  CLM_INC_TOT_GRS_USD ,
                  CLM_ALAE_RES_RI_USD ,
                  CLM_SUB_RES_RI_USD ,
                  CLM_ALAE_RES_USD ,
                  CLM_SUB_RES_USD ,
                  CLM_DEF_PD_ORIG ,
                  MVMT_AMT ,
                  CLM_DEF_PD_RI_ORIG ,
                  CLM_DEF_PD_RI_USD ,
                  CLM_DEF_PD_USD ,
                  CLM_DEF_RES_FGU_ORIG ,
                  CLM_DEF_RES_FGU_USD ,
                  CLM_DEF_RES_ORIG ,
                  CLM_SUB_RES_FGU_ORIG ,
                  CLM_DEF_RES_RI_ORIG ,
                  CLM_DEF_RES_RI_USD ,
                  TRN_AMT ,
                  CLM_RES_USD ,
                  TRAN_AMT_USD ,
                  CLM_SAL_PD_RI_USD ,
                  CLM_SAL_RES_ORIG ,
                  CLM_ALAE_PD_ORIG ,
                  CLM_ALAE_PD_RI_ORIG ,
                  DEF_DED_PD ,
                  IND_DED_PD ,
                  DEF_DED_RES ,
                  IND_DED_RES ,
                  DEF_DED_RECOVERED ,
                  IND_DED_RECOVERED ,
                  LAE_RECOVERED ,
                  IND_OTHER_RECOVERED ,

				  DEF_DED_PD_ORIG ,
                  IND_DED_PD_ORIG ,
                  DEF_DED_RES_ORIG ,
                  IND_DED_RES_ORIG ,
                  DEF_DED_RECOVERED_ORIG ,
                  IND_DED_RECOVERED_ORIG ,
                  LAE_RECOVERED_ORIG ,
                  IND_OTHER_RECOVERED_ORIG ,

                  TRANSACTION_INS_CD ,
                  FINPRODGROUP ,
                  RESERVEGROUP ,
                  COVERAGE ,
                  INVOICE_NUMBER ,
                  MEDICAL_1099 ,
                  ATTORNEY_1099 ,
                  CLAIMANT_OTHER_INCOME_1099 ,
                  PAYMENTMETHOD ,
				  PAYMENTDELIVERYTYPE,
				  DRG_TRANSACTIONTYPE,
                  CLM_DEF_RES_USD_CALC ,
                  CLM_IND_RES_USD_CALC ,
                  CLM_LEG_RES_USD_CALC ,
                  CLM_LIT_RES_USD_CALC ,
                  CLM_PD_RI_SETT ,
                  CLM_PD_SETT ,
                  CLM_RES_ORIG ,
                  CLM_RES_USD_CALC ,
                  CLM_SAL_RES_USD_CALC ,
                  CLM_SUB_RES_USD_CALC ,
                  MVMT_AMT_SETT ,
                  CLM_ALAE_RES_USD_CALC ,
                  CLM_EXP_RES_USD_CALC ,
                  PART_OID ,
                  SettCurrCode ,
                  BANK_ACCT_DESC ,
                  dSettROE ,
                  dSignedLinePC ,
                  lClaimMovementKey ,
                  REINSDESIGNATIONCODE1 ,
                  REINSDESIGNATIONCODE2 ,
                  accounting_period_date ,
                  source_key,
                  RPTCURR1_CD,
				  RPTCURR2_CD,
				  RPTCURR1,
                  RPTCURR2,
				  audit_number,
				  gd8,
				  PAYMENT_COMMENT,
				  ROUTING_NUMBER,
				  ACCOUNT_NUMBER,					
				  STANDARD_ENTRY_CLASS_CODE,
				  Medical_Transaction,
				  UW_POLICY_SOURCE
               )
                SELECT  CAST(C.DIRECT_MSTR_PLCY_OID AS VARCHAR(30)) AS DIRECT_MSTR_PLCY_OID ,
                        CAST(C.CEDED_MSTR_PLCY_OID AS VARCHAR(30)) AS CEDED_MSTR_PLCY_OID ,
                        CAST(C.CLAIM_MVMT_TYPE_2_OID AS VARCHAR(10)) AS CLAIM_MVMT_TYPE_2_OID ,
                        CAST(C.CLM_SECT_OID AS VARCHAR(30)) AS CLM_SECT_OID ,
                        CAST(C.CLM_PAID_FROM_DAY__OID AS VARCHAR(10)) AS CLM_PAID_FROM_DAY__OID ,
                        CAST(C.CLM_PAID_TO_DAY__OID AS VARCHAR(10)) AS CLM_PAID_TO_DAY__OID ,
                        CAST(C.ENTRY_DATE_DAY__OID AS VARCHAR(10)) AS ENTRY_DATE_DAY__OID ,
                        CAST(C.FGU_AMOUNT_OID AS VARCHAR(10)) AS FGU_AMOUNT_OID ,
                        CAST(C.GGN_OUTSTANDING_TYPE_OID AS VARCHAR(10)) AS GGN_OUTSTANDING_TYPE_OID ,
                        CAST(C.ORIG_ORIG_CURR_OID AS VARCHAR(10)) AS ORIG_ORIG_CURR_OID ,
                        CAST(C.OUTSTANDING_PAYMENT_OID AS VARCHAR(10)) AS OUTSTANDING_PAYMENT_OID ,
                        CAST(C.RI_ATTACHMENT_SEQUENCE_OI AS VARCHAR(10)) AS RI_ATTACHMENT_SEQUENCE_OI ,
                        CAST(C.PAYMENT_DAY__OID AS VARCHAR(10)) AS PAYMENT_DAY__OID ,
                        CAST(C.PAYEE_OID AS VARCHAR(10)) AS PAYEE_OID ,
                        CAST(C.OS_STATUS_OID AS VARCHAR(10)) AS OS_STATUS_OID ,
                        CAST(C.POSTING_DAY__OID AS VARCHAR(10)) AS POSTING_DAY__OID ,
                        CAST(C.REPORTING_DAY__OID AS VARCHAR(10)) AS REPORTING_DAY__OID ,
                        CAST(C.TRANSACTION_DATE_DAY__OID AS VARCHAR(10)) AS TRANSACTION_DATE_DAY__OID ,
                        CAST(C.AUTH_STATUS_OID AS VARCHAR(10)) AS AUTH_STATUS_OID ,
                        CAST(C.CLM_USR_OID AS VARCHAR(10)) AS CLM_USR_OID ,
                        CAST(C.AMOUNT_RETAINED_FLAG_OID AS VARCHAR(10)) AS AMOUNT_RETAINED_FLAG_OID ,
                        CAST(C.CLAIM_PAYMENT_AUTH_OID AS VARCHAR(10)) AS CLAIM_PAYMENT_AUTH_OID ,
                        CAST(C.TRANSACTION_REFERENCE AS VARCHAR(255)) AS TRANSACTION_REFERENCE ,
                        CAST(C.TRANSACTION_DATE AS DATETIME) AS TRANSACTION_DATE ,
                        CAST(C.PAYMENT_AUTH_DATE AS DATETIME) AS PAYMENT_AUTH_DATE ,
                        CAST(C.PAYMENT_AUTH_TIME AS VARCHAR(255)) AS PAYMENT_AUTH_TIME ,
                        CAST(C.CLM_TXN_ASLOB AS VARCHAR(255)) AS CLM_TXN_ASLOB ,
                        CAST(C.STATSHEADERSEQ AS VARCHAR(255)) AS STATSHEADERSEQ ,
                        CAST(C.STATSSECTIONSEQ AS VARCHAR(255)) AS STATSSECTIONSEQ ,
                        CAST(C.CLM_TXN_HDR AS VARCHAR(255)) AS CLM_TXN_HDR ,
                        CAST(C.CLM_TXN_AMT AS VARCHAR(255)) AS CLM_TXN_AMT ,
                        CAST(C.CLAIMTRANSACTIONFXRATE AS DECIMAL(15, 8)) AS CLAIMTRANSACTIONFXRATE ,
                        CAST(C.TRANSACTIONICPFLAG AS VARCHAR(255)) AS TRANSACTIONICPFLAG ,
                        CAST(C.TRANSACTIONICP AS DECIMAL(18, 5)) AS TRANSACTIONICP ,
                        case when source_key in (3)then CAST(0 AS MONEY) ELSE
						CAST(ISNULL(SUM(C.CLM_PD_USD), 0)
                        + ISNULL(SUM(C.CLM_RES_USD), 0) AS MONEY) END AS CLM_INC_TOT_USD ,
                        CAST(SUM(C.CLM_IND_PD_RI_ORIG) AS MONEY) AS CLM_IND_PD_RI_ORIG ,
                        CAST(SUM(C.CLM_IND_RES_FGU_ORIG) AS MONEY) AS CLM_IND_RES_FGU_ORIG ,
                        CAST(SUM(C.CLM_IND_RES_RI_USD) AS MONEY) AS CLM_IND_RES_RI_USD ,
                        CAST(SUM(C.CLM_PD_RI_ORIG) AS MONEY) AS CLM_PD_RI_ORIG ,
                        CAST(SUM(C.CLM_PD_RI_USD) AS MONEY) AS CLM_PD_RI_USD ,
                        CAST(SUM(C.CLM_PD_USD) AS MONEY) AS CLM_PD_USD ,
                        CAST(SUM(C.CLM_RES_FGU_ORIG) AS MONEY) AS CLM_RES_FGU_ORIG ,
                        CAST(SUM(C.CLM_RES_FGU_USD) AS MONEY) AS CLM_RES_FGU_USD ,
                        CAST(SUM(C.CLM_IND_PD_ORIG) AS MONEY) AS CLM_IND_PD_ORIG ,
                        CAST(SUM(C.CLM_IND_PD_RI_USD) AS MONEY) AS CLM_IND_PD_RI_USD ,
                        CAST(SUM(C.CLM_IND_RES_FGU_USD) AS MONEY) AS CLM_IND_RES_FGU_USD ,
                        CAST(SUM(C.CLM_IND_RES_ORIG) AS MONEY) AS CLM_IND_RES_ORIG ,
                        CAST(SUM(C.CLM_IND_RES_RI_ORIG) AS MONEY) AS CLM_IND_RES_RI_ORIG ,
                        CAST(SUM(C.CLM_RES_RI_ORIG) AS MONEY) AS CLM_RES_RI_ORIG ,
                        CAST(SUM(C.CLM_RES_RI_USD) AS MONEY) AS CLM_RES_RI_USD ,
                        CAST(SUM(C.CLM_IND_RES_USD) AS MONEY) AS CLM_IND_RES_USD ,
                        case when source_key in (3) then CAST(0 AS MONEY) ELSE 
						CAST(ISNULL(SUM(C.CLM_PD_USD), 0)
                        + ISNULL(SUM(C.CLM_PD_RI_USD), 0) AS MONEY) END AS CLM_PD_GR_USD ,
                        case when source_key in (3) then CAST(0 AS MONEY) ELSE
						CAST(ISNULL(SUM(C.CLM_PD_ORIG), 0)
                        + ISNULL(SUM(C.CLM_PD_RI_ORIG), 0) AS MONEY) END AS CLM_PD_GR_ORIG ,
                        CAST(SUM(C.CLM_PD_ORIG) AS MONEY) AS CLM_PD_ORIG ,
                        CAST(SUM(C.CLM_SAL_RES_USD) AS MONEY) AS CLM_SAL_RES_USD ,
                        CAST(SUM(C.CLM_SUB_PD_ORIG) AS MONEY) AS CLM_SUB_PD_ORIG ,
                        CAST(SUM(C.CLM_SUB_PD_RI_ORIG) AS MONEY) AS CLM_SUB_PD_RI_ORIG ,
                        CAST(SUM(C.CLM_EXP_PD_RI_USD) AS MONEY) AS CLM_EXP_PD_RI_USD ,
                        CAST(SUM(C.CLM_EXP_PD_RI_ORIG) AS MONEY) AS CLM_EXP_PD_RI_ORIG ,
                        CAST(SUM(C.CLM_EXP_PD_ORIG) AS MONEY) AS CLM_EXP_PD_ORIG ,
                        CAST(SUM(C.CLM_EXP_PD_USD) AS MONEY) AS CLM_EXP_PD_USD ,
						case when source_key in (3) then CAST(0 AS MONEY) ELSE
                        CAST(ISNULL(SUM(C.CLM_PD_ORIG), 0)
                        + ISNULL(SUM(C.CLM_RES_ORIG), 0) AS MONEY) END AS CLM_INC_TOT_ORIG ,
                        CAST(ISNULL(SUM(C.CLM_RES_RI_ORIG), 0)
                        + ISNULL(SUM(C.CLM_PD_RI_ORIG), 0) AS MONEY) AS CLM_INC_TOT_RI_ORIG ,
                        CAST(ISNULL(SUM(C.CLM_PD_RI_USD), 0)
                        + ISNULL(SUM(C.CLM_RES_RI_USD), 0) AS MONEY) AS CLM_INC_TOT_RI_USD ,
                        CAST(SUM(C.CLM_IND_PD_USD) AS MONEY) AS CLM_IND_PD_USD ,
                        CAST(SUM(C.CLM_SUB_PD_RI_USD) AS MONEY) AS CLM_SUB_PD_RI_USD ,
                        CAST(SUM(C.CLM_SAL_PD_ORIG) AS MONEY) AS CLM_SAL_PD_ORIG ,
                        CAST(SUM(C.CLM_LEG_RES_FGU_ORIG) AS MONEY) AS CLM_LEG_RES_FGU_ORIG ,
                        CAST(SUM(C.CLM_LEG_RES_FGU_USD) AS MONEY) AS CLM_LEG_RES_FGU_USD ,
                        CAST(SUM(C.CLM_LEG_RES_ORIG) AS MONEY) AS CLM_LEG_RES_ORIG ,
                        CAST(SUM(C.CLM_ALAE_PD_RI_USD) AS MONEY) AS CLM_ALAE_PD_RI_USD ,
                        CAST(SUM(C.CLM_ALAE_PD_USD) AS MONEY) AS CLM_ALAE_PD_USD ,
                        CAST(SUM(C.CLM_ALAE_RES_FGU_ORIG) AS MONEY) AS CLM_ALAE_RES_FGU_ORIG ,
                        CAST(SUM(C.CLM_EXP_RES_FGU_ORIG) AS MONEY) AS CLM_EXP_RES_FGU_ORIG ,
                        CAST(SUM(C.CLM_EXP_RES_FGU_USD) AS MONEY) AS CLM_EXP_RES_FGU_USD ,
                        CAST(SUM(C.CLM_EXP_RES_ORIG) AS MONEY) AS CLM_EXP_RES_ORIG ,
                        CAST(SUM(C.CLM_SUB_RES_RI_ORIG) AS MONEY) AS CLM_SUB_RES_RI_ORIG ,
                        CAST(SUM(C.CLM_LEG_RES_RI_ORIG) AS MONEY) AS CLM_LEG_RES_RI_ORIG ,
                        CAST(SUM(C.CLM_LEG_RES_RI_USD) AS MONEY) AS CLM_LEG_RES_RI_USD ,
                        CAST(SUM(C.CLM_EXP_RES_RI_ORIG) AS MONEY) AS CLM_EXP_RES_RI_ORIG ,
                        CAST(SUM(C.CLM_EXP_RES_RI_USD) AS MONEY) AS CLM_EXP_RES_RI_USD ,
                        CAST(SUM(C.CLM_EXP_RES_USD) AS MONEY) AS CLM_EXP_RES_USD ,
                        CAST(SUM(C.CLM_LEG_PD_ORIG) AS MONEY) AS CLM_LEG_PD_ORIG ,
                        CAST(SUM(C.CLM_LEG_PD_RI_ORIG) AS MONEY) AS CLM_LEG_PD_RI_ORIG ,
                        CAST(SUM(C.CLM_LEG_RES_USD) AS MONEY) AS CLM_LEG_RES_USD ,
                        CAST(SUM(C.CLM_LEG_PD_RI_USD) AS MONEY) AS CLM_LEG_PD_RI_USD ,
                        CAST(SUM(C.CLM_LIT_PD_ORIG) AS MONEY) AS CLM_LIT_PD_ORIG ,
                        CAST(SUM(C.CLM_LEG_PD_USD) AS MONEY) AS CLM_LEG_PD_USD ,
                        CAST(SUM(C.CLM_LIT_PD_RI_ORIG) AS MONEY) AS CLM_LIT_PD_RI_ORIG ,
                        CAST(SUM(C.CLM_LIT_PD_RI_USD) AS MONEY) AS CLM_LIT_PD_RI_USD ,
                        CAST(SUM(C.CLM_LIT_PD_USD) AS MONEY) AS CLM_LIT_PD_USD ,
                        CAST(SUM(C.CLM_LIT_RES_FGU_ORIG) AS MONEY) AS CLM_LIT_RES_FGU_ORIG ,
                        CAST(SUM(C.CLM_LIT_RES_FGU_USD) AS MONEY) AS CLM_LIT_RES_FGU_USD ,
                        CAST(SUM(C.CLM_LIT_RES_ORIG) AS MONEY) AS CLM_LIT_RES_ORIG ,
                        CAST(SUM(C.CLM_LIT_RES_RI_ORIG) AS MONEY) AS CLM_LIT_RES_RI_ORIG ,
                        CAST(SUM(C.CLM_SAL_PD_RI_ORIG) AS MONEY) AS CLM_SAL_PD_RI_ORIG ,
                        CAST(SUM(C.CLM_SAL_PD_USD) AS MONEY) AS CLM_SAL_PD_USD ,
                        CAST(SUM(C.CLM_SAL_RES_FGU_ORIG) AS MONEY) AS CLM_SAL_RES_FGU_ORIG ,
                        CAST(SUM(C.CLM_SAL_RES_FGU_USD) AS MONEY) AS CLM_SAL_RES_FGU_USD ,
                        CAST(SUM(C.CLM_SAL_RES_RI_ORIG) AS MONEY) AS CLM_SAL_RES_RI_ORIG ,
                        CAST(SUM(C.CLM_SAL_RES_RI_USD) AS MONEY) AS CLM_SAL_RES_RI_USD ,
                        CAST(SUM(C.MVMT_AMT_USD) AS MONEY) AS MVMT_AMT_USD ,
                        CAST(SUM(C.CLM_LIT_RES_RI_USD) AS MONEY) AS CLM_LIT_RES_RI_USD ,
                        CAST(SUM(C.CLM_LIT_RES_USD) AS MONEY) AS CLM_LIT_RES_USD ,
                        CAST(SUM(C.CLM_SUB_PD_USD) AS MONEY) AS CLM_SUB_PD_USD ,
                        CAST(SUM(C.CLM_SUB_RES_FGU_USD) AS MONEY) AS CLM_SUB_RES_FGU_USD ,
                        CAST(SUM(C.CLM_DEF_RES_USD) AS MONEY) AS CLM_DEF_RES_USD ,
                        CAST(SUM(C.CLM_ALAE_RES_FGU_USD) AS MONEY) AS CLM_ALAE_RES_FGU_USD ,
                        CAST(SUM(C.CLM_ALAE_RES_ORIG) AS MONEY) AS CLM_ALAE_RES_ORIG ,
                        CAST(SUM(C.CLM_ALAE_RES_RI_ORIG) AS MONEY) AS CLM_ALAE_RES_RI_ORIG ,
                        CAST(SUM(C.CLM_SUB_RES_ORIG) AS MONEY) AS CLM_SUB_RES_ORIG ,
                        case when source_key in (3) then CAST(0 AS MONEY) ELSE
						CAST(ISNULL(SUM(C.CLM_PD_ORIG), 0)
                        + ISNULL(SUM(C.CLM_PD_RI_ORIG), 0)
                        + ISNULL(SUM(C.CLM_RES_ORIG), 0)
                        + ISNULL(SUM(C.CLM_RES_RI_ORIG), 0) AS MONEY) END AS CLM_INC_TOT_GRS_ORIG ,
						case when source_key in (3) then CAST(0 AS MONEY) ELSE
                        CAST(ISNULL(SUM(C.CLM_PD_USD), 0)
                        + ISNULL(SUM(C.CLM_RES_USD), 0)
                        + ISNULL(SUM(C.CLM_RES_RI_USD), 0)
                        + ISNULL(SUM(C.CLM_PD_RI_USD), 0) AS MONEY) END AS CLM_INC_TOT_GRS_USD ,
                        CAST(SUM(C.CLM_ALAE_RES_RI_USD) AS MONEY) AS CLM_ALAE_RES_RI_USD ,
                        CAST(SUM(C.CLM_SUB_RES_RI_USD) AS MONEY) AS CLM_SUB_RES_RI_USD ,
                        CAST(SUM(C.CLM_ALAE_RES_USD) AS MONEY) AS CLM_ALAE_RES_USD ,
                        CAST(SUM(C.CLM_SUB_RES_USD) AS MONEY) AS CLM_SUB_RES_USD ,
                        CAST(SUM(C.CLM_DEF_PD_ORIG) AS MONEY) AS CLM_DEF_PD_ORIG ,
                        CAST(SUM(C.MVMT_AMT) AS MONEY) AS MVMT_AMT ,
                        CAST(SUM(C.CLM_DEF_PD_RI_ORIG) AS MONEY) AS CLM_DEF_PD_RI_ORIG ,
                        CAST(SUM(C.CLM_DEF_PD_RI_USD) AS MONEY) AS CLM_DEF_PD_RI_USD ,
                        CAST(SUM(C.CLM_DEF_PD_USD) AS MONEY) AS CLM_DEF_PD_USD ,
                        CAST(SUM(C.CLM_DEF_RES_FGU_ORIG) AS MONEY) AS CLM_DEF_RES_FGU_ORIG ,
                        CAST(SUM(C.CLM_DEF_RES_FGU_USD) AS MONEY) AS CLM_DEF_RES_FGU_USD ,
                        CAST(SUM(C.CLM_DEF_RES_ORIG) AS MONEY) AS CLM_DEF_RES_ORIG ,
                        CAST(SUM(C.CLM_SUB_RES_FGU_ORIG) AS MONEY) AS CLM_SUB_RES_FGU_ORIG ,
                        CAST(SUM(C.CLM_DEF_RES_RI_ORIG) AS MONEY) AS CLM_DEF_RES_RI_ORIG ,
                        CAST(SUM(C.CLM_DEF_RES_RI_USD) AS MONEY) AS CLM_DEF_RES_RI_USD ,
                        CAST(SUM(C.TRN_AMT) AS MONEY) AS TRN_AMT ,
                        CAST(SUM(C.CLM_RES_USD) AS MONEY) AS CLM_RES_USD ,
                        CAST(SUM(C.TRAN_AMT_USD) AS MONEY) AS TRAN_AMT_USD ,
                        CAST(SUM(C.CLM_SAL_PD_RI_USD) AS MONEY) AS CLM_SAL_PD_RI_USD ,
                        CAST(SUM(C.CLM_SAL_RES_ORIG) AS MONEY) AS CLM_SAL_RES_ORIG ,
                        CAST(SUM(C.CLM_ALAE_PD_ORIG) AS MONEY) AS CLM_ALAE_PD_ORIG ,
                        CAST(SUM(C.CLM_ALAE_PD_RI_ORIG) AS MONEY) AS CLM_ALAE_PD_RI_ORIG ,
						CAST(C.DEF_DED_PD AS [MONEY]) AS [DEF_DED_PD] ,
						CAST(C.IND_DED_PD AS [MONEY]) AS [IND_DED_PD] ,
						CAST(C.DEF_DED_RES AS [MONEY]) AS [DEF_DED_RES] ,
						CAST(C.IND_DED_RES AS [MONEY]) AS [IND_DED_RES] ,
						CAST(C.DEF_DED_RECOVERED AS [MONEY]) AS [DEF_DED_RECOVERED] ,
						CAST(C.IND_DED_RECOVERED AS [MONEY]) AS [IND_DED_RECOVERED] ,
						CAST(C.LAE_RECOVERED AS [MONEY]) AS [LAE_RECOVERED] ,
						CAST(C.IND_OTHER_RECOVERED AS [MONEY]) AS [IND_OTHER_RECOVERED] ,

						CAST(C.DEF_DED_PD_ORIG AS [MONEY]) AS DEF_DED_PD_ORIG ,
						CAST(C.IND_DED_PD_ORIG AS [MONEY]) AS [IND_DED_PD_ORIG] ,
						CAST(C.DEF_DED_RES_ORIG AS [MONEY]) AS [DEF_DED_RES_ORIG] ,
						CAST(C.IND_DED_RES_ORIG AS [MONEY]) AS [IND_DED_RES_ORIG] ,
						CAST(C.DEF_DED_RECOVERED_ORIG AS [MONEY]) AS [DEF_DED_RECOVERED_ORIG] ,
						CAST(C.IND_DED_RECOVERED_ORIG AS [MONEY]) AS [IND_DED_RECOVERED_ORIG] ,
						CAST(C.LAE_RECOVERED_ORIG AS [MONEY]) AS [LAE_RECOVERED_ORIG] ,
						CAST(C.IND_OTHER_RECOVERED_ORIG AS [MONEY]) AS [IND_OTHER_RECOVERED_ORIG] ,

                        CAST(C.TRANSACTION_INS_CD AS [VARCHAR](50)) AS [TRANSACTION_INS_CD] ,
                        CAST(C.FINPRODGROUP AS [VARCHAR](50)) AS [FINPRODGROUP] ,
                        CAST(C.RESERVEGROUP AS [VARCHAR](50)) AS [RESERVEGROUP] ,
                        CAST(C.COVERAGE AS [VARCHAR](50)) AS [COVERAGE] ,
                        CAST(C.INVOICE_NUMBER AS [VARCHAR](35)) AS [INVOICE_NUMBER] ,
                        CAST(C.MEDICAL_1099 AS [VARCHAR](2)) AS [MEDICAL_1099] ,
                        CAST(C.ATTORNEY_1099 AS [VARCHAR](2)) AS [ATTORNEY_1099] ,
                        CAST(C.CLAIMANT_OTHER_INCOME_1099 AS [VARCHAR](2)) AS [CLAIMANT_OTHER_INCOME_1099] ,
                        CAST(C.PAYMENTMETHOD AS [VARCHAR](25)) AS [PAYMENTMETHOD] ,
                        CAST(C.PAYMENTDELIVERYTYPE AS [VARCHAR](30)) AS PAYMENTDELIVERYTYPE ,
						CAST(C.TRANSACTIONTYPE AS [VARCHAR](100)) as DRG_TRANSACTIONTYPE,
                        
						CAST(ROUND(SUM(C.CLM_DEF_RES_ORIG * C.CLAIMTRANSACTIONFXRATE) , 2) AS [MONEY]) AS CLM_DEF_RES_USD_CALC ,
						CAST(ROUND(SUM(C.CLM_IND_RES_ORIG * C.CLAIMTRANSACTIONFXRATE) , 2) AS [MONEY]) AS CLM_IND_RES_USD_CALC ,
						CAST(ROUND(SUM(C.CLM_LEG_RES_ORIG * C.CLAIMTRANSACTIONFXRATE) , 2) AS [MONEY]) AS CLM_LEG_RES_USD_CALC ,
						CAST(ROUND(SUM(C.CLM_LIT_RES_ORIG * C.CLAIMTRANSACTIONFXRATE) , 2) AS [MONEY]) AS CLM_LIT_RES_USD_CALC ,
                        CAST(NULL AS [MONEY]) AS CLM_PD_RI_SETT ,
                        CAST(NULL AS [MONEY]) AS CLM_PD_SETT ,
                        CAST(SUM(C.CLM_RES_ORIG) AS [MONEY]) AS CLM_RES_ORIG ,
						CAST(ROUND(SUM(C.CLM_RES_ORIG * C.CLAIMTRANSACTIONFXRATE) , 2) AS [MONEY]) AS CLM_RES_USD_CALC ,
						CAST(ROUND(SUM(C.CLM_SAL_RES_ORIG * C.CLAIMTRANSACTIONFXRATE) , 2) AS [MONEY]) AS CLM_SAL_RES_USD_CALC ,
						CAST(ROUND(SUM(C.CLM_SUB_RES_ORIG * C.CLAIMTRANSACTIONFXRATE) , 2) AS [MONEY]) AS CLM_SUB_RES_USD_CALC ,
                        CAST(NULL AS [MONEY]) AS MVMT_AMT_SETT ,
						CAST(ROUND(SUM(C.CLM_ALAE_RES_ORIG * C.CLAIMTRANSACTIONFXRATE) , 2) AS [MONEY]) AS CLM_ALAE_RES_USD_CALC ,
						CAST(ROUND(SUM(C.CLM_EXP_RES_ORIG * C.CLAIMTRANSACTIONFXRATE) , 2) AS [MONEY]) AS CLM_EXP_RES_USD_CALC ,
                        CAST(ISNULL(C.PART_OID,'7061534') AS [VARCHAR](50)) AS PART_OID ,
                        CAST(NULL AS [VARCHAR](3)) AS SettCurrCode ,
                        CAST(NULL AS [VARCHAR](200)) AS BANK_ACCT_DESC ,
                        CAST(NULL AS NUMERIC(18, 8)) AS dSettROE ,
                        CAST(NULL AS NUMERIC(18, 8)) AS dSignedLinePC ,
                        CAST(NULL AS INT) AS lClaimMovementKey ,
                        CAST (C.REINSDESIGNATIONCODE1 AS VARCHAR(20)) AS REINSDESIGNATIONCODE1 ,
                        CAST (C.REINSDESIGNATIONCODE2 AS VARCHAR(20)) AS REINSDESIGNATIONCODE2 ,
                        accounting_period_date ,
                        source_key,
						reporting_currency_code_1 ,
                        reporting_currency_code_2 ,
                        reporting_currency_rate_1 ,
                        reporting_currency_rate_2 ,
						audit_number,
						GD8,
						PAYMENT_COMMENT,
						ROUTING_NUMBER,
						ACCOUNT_NUMBER,					
						STANDARD_ENTRY_CLASS_CODE,
						Medical_Transaction,
						POLICY_SOURCE AS UW_POLICY_SOURCE
                FROM    ( SELECT    
                                    Direct_Master_Policy AS DIRECT_MSTR_PLCY_OID ,
                                    ISNULL(K0.CEDED_MASTER_POLICY, '9033237') AS CEDED_MSTR_PLCY_OID ,
                                    K0.CLAIM_MVMT_TYPE_2 AS CLAIM_MVMT_TYPE_2_OID ,
                                    K0.CLAIM_SECTION AS CLM_SECT_OID ,
                                    K0.CLM_PAID_FROM_DAY AS CLM_PAID_FROM_DAY__OID ,
                                    K0.CLM_PAID_TO_DAY AS CLM_PAID_TO_DAY__OID ,
                                    K0.ENTRY_DATE_DAY AS ENTRY_DATE_DAY__OID ,
                                    K0.FGU_AMOUNT AS FGU_AMOUNT_OID ,
                                    K0.GGN_OUTSTANDING_TYPE AS GGN_OUTSTANDING_TYPE_OID ,
                                    K0.ORIG_ORIGINAL_CURRENCY AS ORIG_ORIG_CURR_OID ,
                                    K0.OUTSTANDING_PAYMENT AS OUTSTANDING_PAYMENT_OID ,
                                    K0.RI_ATTACHMENT_SEQUENCE AS RI_ATTACHMENT_SEQUENCE_OI ,
                                    K0.PAYMENT_DAY AS PAYMENT_DAY__OID ,
                                    K0.PAYEE AS PAYEE_OID ,
                                    K0.OS_STATUS AS OS_STATUS_OID ,
                                    K0.POSTING_DAY AS POSTING_DAY__OID ,
                                    K0.REPORTING_DAY AS REPORTING_DAY__OID ,
                                    K0.TRANSACTION_DATE_DAY AS TRANSACTION_DATE_DAY__OID ,
                                    K0.AUTHORISATION_STATUS AS AUTH_STATUS_OID ,
                                    K0.CLAIM_USER AS CLM_USR_OID ,
                                    K0.AMOUNT_RETAINED_FLAG AS AMOUNT_RETAINED_FLAG_OID ,
                                    K0.CLAIM_PAYMENT_AUTHORISER AS CLAIM_PAYMENT_AUTH_OID ,
                                    K0.TRANSACTION_REF AS TRANSACTION_REFERENCE ,
                                    K0.TRANSACTION_DATE AS TRANSACTION_DATE ,
                                    K0.PAYMENT_AUTH_DATE AS PAYMENT_AUTH_DATE ,
                                    K0.PAYMENT_AUTH_TIME AS PAYMENT_AUTH_TIME ,
                                    K0.CLM_TXN_ASLOB AS CLM_TXN_ASLOB ,
                                    K0.STATSHEADERSEQ AS STATSHEADERSEQ ,
                                    K0.STATSSECTIONSEQ AS STATSSECTIONSEQ ,
                                    K0.CLM_TXN_HDR AS CLM_TXN_HDR ,
                                    K0.CLM_TXN_AMT AS CLM_TXN_AMT ,
                                    K0.CLAIMTRANSACTIONFXRATE AS CLAIMTRANSACTIONFXRATE ,
                                    K0.TRANSACTIONICPFLAG AS TRANSACTIONICPFLAG ,
                                    K0.TRANSACTIONICP AS TRANSACTIONICP ,
									K0.PARTICIPANT AS PART_OID ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key not in (3) 
                                                              THEN CASE WHEN K0.CLAIM_MVMT_TYPE_2 <> 'P19' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  

															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN K0.EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1
															  THEN 1
                                                            END
															END
															END
                                                  END = 1 THEN K0.TRAN_AMT_USD
                                             ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_PD_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OS_STATUS NOT IN (
                                                              '4500534',
                                                              '4500538' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key not in (3) 
                                                              THEN CASE WHEN K0.CLAIM_MVMT_TYPE_2 <> 'P19' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  

															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN K0.EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1 
															  THEN 1
                                                              END
                                                              END
                                                              END
															  END
															  END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_RES_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
                                                              '614226',
                                                              '69270416' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END
                                                              ELSE 1
                                                              END = 1
															  
															  THEN 1
                                                              END
															  END
                                                            END
                                                  END = 1 THEN CASE WHEN source_key in (3) THEN K0.TRAN_AMT * -1 ELSE K0.TRAN_AMT END 
                                             ELSE CASE WHEN K0.TRAN_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_IND_PD_RI_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '574614'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
                                                              '614226',
                                                              '69270416' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END
                                                              ELSE 1
                                                              END = 1
															  															  
															  THEN 1
                                                              END
                                                              END
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_IND_RES_FGU_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OS_STATUS NOT IN (
                                                              '4500534',
                                                              '4500538' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
                                                              '614226',
                                                              '69270416' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END
                                                              ELSE 1
                                                              END = 1
															  															  
															  THEN 1
                                                              END
                                                              END
                                                              END
                                                              END
															  END
                                                            END
                                                  END = 1 THEN CASE WHEN source_key in (3) THEN K0.MVMT_AMT_USD * -1 ELSE K0.MVMT_AMT_USD END
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_IND_RES_RI_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END
                                                              ELSE 1
                                                              END = 1
															  															  
															  THEN 1
                                                            END
															END
                                                  END = 1 THEN CASE WHEN source_key in (3) THEN K0.TRAN_AMT * -1 ELSE K0.TRAN_AMT END
                                             ELSE CASE WHEN K0.TRAN_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_PD_RI_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END
                                                              ELSE 1
                                                              END = 1
															  																	  
															  THEN 1
                                                            END
															END
                                                  END = 1 THEN CASE WHEN source_key in (3) THEN K0.TRAN_AMT_USD * -1 ELSE K0.TRAN_AMT_USD END
                                             ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_PD_RI_USD ,
                                    SUM(CASE WHEN CASE WHEN 
													   CASE WHEN source_key in (3) THEN 
														CASE WHEN K0.FGU_AMOUNT = '508664' THEN 1 ELSE 0 END
														ELSE
														CASE WHEN K0.FGU_AMOUNT = '574614' THEN 1 ELSE 0 END
													   END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN OS_STATUS NOT IN ( '4500534','4500538' ) THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1
															  
															  THEN 1
															  END
                                                              END
															  END
															  END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_RES_FGU_ORIG ,
                                    SUM(CASE WHEN CASE WHEN 
													   CASE WHEN source_key in (3) THEN 
														CASE WHEN K0.FGU_AMOUNT = '508664' THEN 1 ELSE 0 END
														ELSE
														CASE WHEN K0.FGU_AMOUNT = '574614' THEN 1 ELSE 0 END
													   END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN OS_STATUS NOT IN ( '4500534','4500538' ) THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1
															  
															  THEN 1
															  END
                                                              END
															  END
															  END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_RES_FGU_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
                                                              '614226',
                                                              '69270416' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN TRANSACTIONTYPE NOT IN (
																 'Defense Subro/Salvage',
																 'Indemnity Subro/Salvage',
																 'Medical Subro/Salvage',
																 'LAE Subro/Salvage',
																 'Defense Subrogation (Recovery)','Defense Salvage (Recovery)',
																 'Indemnity Subrogation (Recovery)','Indemnity Salvage (Recovery)',
																 'LAE Subrogation (Recovery)','LAE Salvage (Recovery)',
																 'Medical Subrogation (Recovery)','Medical Salvage (Recovery)') THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1
																		  
															  THEN 1
                                                              END
															  END
															  END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT
                                             ELSE CASE WHEN K0.TRAN_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_IND_PD_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
                                                              '614226',
                                                              '69270416' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN TRANSACTIONTYPE NOT IN (
																 'Defense Subro/Salvage',
																 'Indemnity Subro/Salvage',
																 'Medical Subro/Salvage',
																 'LAE Subro/Salvage',
																 'Defense Subrogation (Recovery)','Defense Salvage (Recovery)',
																 'Indemnity Subrogation (Recovery)','Indemnity Salvage (Recovery)',
																 'LAE Subrogation (Recovery)','LAE Salvage (Recovery)',
																 'Medical Subrogation (Recovery)','Medical Salvage (Recovery)') THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1
																															  
															  THEN 1
                                                              END
															  END
															  END
                                                            END
                                                  END = 1 THEN CASE WHEN source_key in (3) THEN K0.TRAN_AMT_USD * -1 ELSE K0.TRAN_AMT_USD END 
                                             ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_IND_PD_RI_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '574614'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
                                                              '614226',
                                                              '69270416' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 

															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1

															  THEN 1
                                                              END
                                                              END
															  END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_IND_RES_FGU_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OS_STATUS NOT IN (
                                                              '4500534',
                                                              '4500538' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
                                                              '614226',
                                                              '69270416' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  

															  THEN 1
                                                              END
                                                              END
															  END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_IND_RES_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OS_STATUS NOT IN (
                                                              '4500534',
                                                              '4500538' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
                                                              '614226',
                                                              '69270416' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1

															  THEN 1
                                                              END
															  END
                                                              END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN CASE WHEN source_key in (3) THEN K0.MVMT_AMT * -1 ELSE K0.MVMT_AMT END 
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_IND_RES_RI_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OS_STATUS NOT IN (
                                                              '4500534',
                                                              '4500538' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.AMOUNT_RETAINED_FLAG != '28598841'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  
															  
															  THEN 1
                                                              END
                                                              END
															  END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN CASE WHEN source_key in (3) THEN K0.MVMT_AMT * -1 ELSE K0.MVMT_AMT END 
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_RES_RI_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OS_STATUS NOT IN (
                                                              '4500534',
                                                              '4500538' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.AMOUNT_RETAINED_FLAG != '28598841'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  
															  
															  THEN 1
                                                              END
															  END
                                                              END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN CASE WHEN source_key in (3) THEN K0.MVMT_AMT_USD * -1 ELSE K0.MVMT_AMT_USD END 
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_RES_RI_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OS_STATUS NOT IN (
                                                              '4500534',
                                                              '4500538' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key not in (3) 
                                                              THEN CASE WHEN K0.CLAIM_MVMT_TYPE_2 <> 'P19' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  

															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN K0.EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1
															  THEN 1
                                                              END
                                                              END
                                                              END
															  END
															  END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT 
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_RES_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OS_STATUS NOT IN (
                                                              '4500534',
                                                              '4500538' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
                                                              '614226',
                                                              '69270416' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  

															  THEN 1
                                                              END
															  END
                                                              END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_IND_RES_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key not in (3) 
                                                              THEN CASE WHEN K0.CLAIM_MVMT_TYPE_2 <> 'P19' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  

															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN K0.EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1
															  THEN 1
                                                            END
															END
															END
                                                  END = 1 THEN K0.TRAN_AMT
                                             ELSE CASE WHEN K0.TRAN_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_PD_ORIG ,
                                    SUM(CASE WHEN source_key not in (3) THEN
										CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
												  END
                                        ELSE 0 
										END) AS CLM_SAL_RES_USD ,
                                    SUM(CASE WHEN source_key in (3) THEN 
										CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
											AND OUTSTANDING_PAYMENT = '508678'
											AND CLAIM_MVMT_TYPE_2 = '614230'
											AND EDW_TRAN_CHECK <> 'DED/REC'
											THEN TRAN_AMT
											WHEN RI_ATTACHMENT_SEQUENCE = '508699'
											AND TRANSACTIONTYPE IN (
											'Indemnity Subro/Salvage',
											'Medical Subro/Salvage',
											'Indemnity Subrogation (Recovery)',
											'Medical Subrogation (Recovery)',
											'LAE Subro/Salvage','LAE Subrogation (Recovery)', 
											'Defense Subro/Salvage', 'Defense Subrogation (Recovery)'
											)
											AND EDW_TRAN_CHECK <> 'DED/REC'
											THEN K0.TRAN_AMT
											ELSE 0
										END
										ELSE CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614234'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT
                                             ELSE CASE WHEN K0.TRAN_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                    END END END) AS CLM_SUB_PD_ORIG ,
                                    SUM(CASE WHEN source_key in (3) THEN 
										CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
											AND OUTSTANDING_PAYMENT = '508678'
											AND CLAIM_MVMT_TYPE_2 = '614230'
											AND EDW_TRAN_CHECK <> 'DED/REC'
											THEN TRAN_AMT
											WHEN RI_ATTACHMENT_SEQUENCE = '508692'
											AND TRANSACTIONTYPE IN (
											'Indemnity Subro/Salvage',
											'Medical Subro/Salvage',
											'Indemnity Subrogation (Recovery)',
											'Medical Subrogation (Recovery)',
											'LAE Subrogation (Recovery)', 'LAE Subro/Salvage',
											'Defense Subrogation (Recovery)','Defense Subro/Salvage'
											)
											AND EDW_TRAN_CHECK <> 'DED/REC'
											THEN K0.TRAN_AMT
											ELSE 0
										END
										ELSE CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614234'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT
                                             ELSE CASE WHEN K0.TRAN_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END END) AS CLM_SUB_PD_RI_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE WHEN source_key in (3) THEN 
																	CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416' THEN 1 ELSE 0 END
																	ELSE
																	CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416xxx' THEN 1 ELSE 0 END
																END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 

															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1																  
															  
															  THEN 1
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT_USD
                                             ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_EXP_PD_RI_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 in ('69270416xxx','69270416')
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1																  															  															  

															  THEN 1
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT
                                             ELSE CASE WHEN K0.TRAN_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_EXP_PD_RI_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE WHEN source_key in (3) THEN 
																CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416' THEN 1 ELSE 0 END
																ELSE
																CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416xxx' THEN 1 ELSE 0 END
															END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1																  															  															  
															  
															  THEN 1
                                                              END
                                                            END
															END
                                                  END = 1 THEN K0.TRAN_AMT
                                             ELSE CASE WHEN K0.TRAN_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_EXP_PD_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE WHEN source_key in (3) THEN 
																CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416' THEN 1 ELSE 0 END
																ELSE
																CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416xxx' THEN 1 ELSE 0 END
															END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1																  															  															  															  
															  
															  THEN 1
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT_USD
                                             ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_EXP_PD_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 IN (
                                                              '614226',
                                                              '69270416' )
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' and 
																TRANSACTIONTYPE NOT IN (
																'Defense Subro/Salvage',
																'Indemnity Subro/Salvage',
																'LAE Subro/Salvage',
																'Medical Subro/Salvage',
																'Defense Subrogation (Recovery)',
																'Defense Salvage (Recovery)',
																'LAE Subrogation (Recovery)',
																'LAE Salvage (Recovery)',
																'Indemnity Subrogation (Recovery)',
																'Indemnity Salvage (Recovery)',
																'Medical Subrogation (Recovery)',
																'Medical Salvage (Recovery)')
															  THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1

															  THEN 1
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT_USD
                                             ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_IND_PD_USD ,
                                    SUM(CASE WHEN source_key in (3) THEN 
											CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
											 AND OUTSTANDING_PAYMENT = '508678'
											 AND CLAIM_MVMT_TYPE_2 = '614230'
											 AND EDW_TRAN_CHECK <> 'DED/REC'
											THEN TRAN_AMT_USD
											WHEN RI_ATTACHMENT_SEQUENCE = '508692'
												 AND TRANSACTIONTYPE IN ('Indemnity Subrogation (Recovery)','Medical Subrogation (Recovery)',
																			'LAE Subrogation (Recovery)','Defense Subrogation (Recovery)')
											THEN TRAN_AMT_USD
											ELSE 0
										END 
										ELSE CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614234'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT_USD
                                             ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END END) AS CLM_SUB_PD_RI_USD ,
                                    SUM(CASE WHEN source_key in (3) THEN 
											CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
											 AND OUTSTANDING_PAYMENT = '508678'
											 AND CLAIM_MVMT_TYPE_2 = '614230'
											 AND EDW_TRAN_CHECK <> 'DED/REC'
											THEN TRAN_AMT
											WHEN RI_ATTACHMENT_SEQUENCE = '508699'
											 AND TRANSACTIONTYPE IN ('Indemnity Salvage (Recovery)','Medical Salvage (Recovery)',
																		'LAE Salvage (Recovery)','Defense Salvage (Recovery)')
											 AND EDW_TRAN_CHECK <> 'DED/REC'
											THEN TRAN_AMT
											ELSE 0
										END
										ELSE CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT
                                             ELSE CASE WHEN K0.TRAN_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
												  END
                                        END) AS CLM_SAL_PD_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '574614'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' and CLAIM_MVMT_TYPE_2 = '69053169' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  

															  THEN 1
                                                              END
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LEG_RES_FGU_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '574614'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69053169'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1
															  
															  THEN 1
                                                              END
                                                              END
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LEG_RES_FGU_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69053169'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  

															  THEN 1
                                                              END
                                                              END
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LEG_RES_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614218'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
															  
															  THEN 1
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT_USD
                                             ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_ALAE_PD_RI_USD ,
                           -----------------------------------------------------
                           SUM(CASE
                                    WHEN CASE
                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699' THEN
                                                  CASE
                                                       WHEN K0.CLAIM_MVMT_TYPE_2 = '614218' THEN
                                                           CASE
                                                                WHEN K0.OUTSTANDING_PAYMENT = '508678' THEN
                                                                    CASE
                                                                         WHEN source_key IN ( 3 ) THEN
                                                                             CASE
                                                                                  WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN
                                                                                      -- SD-171630 SAS Begin
                                                                                      CASE
                                                                                           WHEN TRANSACTIONTYPE NOT IN (
                                                                                               'LAE Subrogation (Recovery)',
                                                                                               'LAE Salvage (Recovery)' ) THEN
                                                                                               1 --
                                                                                      END --
                                                                             -- SD-171630 SAS End
                                                                             END --
                                                                         ELSE 1 --                                                                              
                                                                    END --
                                                           END --
                                                  END --
                                         END = 1 THEN K0.TRAN_AMT_USD
                                    ELSE 0 * K0.TRAN_AMT_USD -- >> 0 OR NULL
                               END) AS CLM_ALAE_PD_USD,
                           -----------------------------------------------------
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '574614'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614218'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
															  																  
															  THEN 1
                                                              END
                                                              END
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_ALAE_RES_FGU_ORIG ,
                                   SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '574614'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE WHEN source_key in (3) THEN 
																CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416' THEN 1 ELSE 0 END
																ELSE
																CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416xxx' THEN 1 ELSE 0 END
															END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
															  																  
															  THEN 1
                                                              END
                                                              END
															  END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_EXP_RES_FGU_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '574614'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE WHEN source_key in (3) THEN 
																CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416' THEN 1 ELSE 0 END
																ELSE
																CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416xxx' THEN 1 ELSE 0 END
															END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
															  															  
															  THEN 1
                                                              END
															  END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_EXP_RES_FGU_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE WHEN source_key in (3) THEN 
																CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416' THEN 1 ELSE 0 END
																ELSE
																CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416xxx' THEN 1 ELSE 0 END
															END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
															  																  
															  THEN 1
                                                              END
                                                              END
															  END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_EXP_RES_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE WHEN source_key in (3) THEN 
																CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '614230' THEN 1 ELSE 0 END
																ELSE
																CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '614234' THEN 1 ELSE 0 END
															  END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
															  																	  
															  THEN 1
                                                              END
                                                              END
															  END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_SUB_RES_RI_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69053169'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
															  																	  
															  THEN 1
                                                              END
                                                              END
															  END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LEG_RES_RI_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69053169'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
															  		
															  THEN 1
                                                              END
                                                              END
															  END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LEG_RES_RI_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE WHEN source_key in (3) THEN 
																CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416' THEN 1 ELSE 0 END
																ELSE
																CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416xxx' THEN 1 ELSE 0 END
															END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
															  																  
															  THEN 1
                                                              END
                                                              END
															  END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_EXP_RES_RI_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE WHEN source_key in (3) THEN 
																CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416' THEN 1 ELSE 0 END
																ELSE
																CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416xxx' THEN 1 ELSE 0 END
															END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
															  																	  
															  THEN 1
                                                              END
															  END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_EXP_RES_RI_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
															  THEN CASE
                                                              WHEN CASE WHEN source_key in (3) THEN 
																CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416' THEN 1 ELSE 0 END
																ELSE
																CASE WHEN K0.CLAIM_MVMT_TYPE_2 = '69270416xxx' THEN 1 ELSE 0 END
															  END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
															  																		  
															  THEN 1
                                                              END
															  END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_EXP_RES_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69053169'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
															  																	  
															  THEN 1
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT
                                             ELSE CASE WHEN K0.TRAN_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LEG_PD_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69053169'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
															  																	  
															  THEN 1
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT
                                             ELSE CASE WHEN K0.TRAN_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LEG_PD_RI_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69053169'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
															  																	  
															  THEN 1
                                                              END
                                                              END
															  END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LEG_RES_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69053169'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
															  																  
															  THEN 1
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT_USD
                                             ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LEG_PD_RI_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
															  																  
															  THEN 1
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT
                                             ELSE CASE WHEN K0.TRAN_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LIT_PD_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69053169'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
															  																  
															  THEN 1
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT_USD
                                             ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LEG_PD_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
															  															  
															  THEN 1
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT
                                             ELSE CASE WHEN K0.TRAN_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LIT_PD_RI_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1
															  															  
															  THEN 1
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT_USD
                                             ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LIT_PD_RI_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1
															  															  
															  THEN 1
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT_USD
                                             ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LIT_PD_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '574614'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
                                                              END
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LIT_RES_FGU_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '574614'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
                                                              END
															  END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LIT_RES_FGU_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
                                                              END
															  END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LIT_RES_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
                                                              END
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LIT_RES_RI_ORIG ,
                                    SUM(CASE WHEN source_key in (3) THEN 
											CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
											 AND OUTSTANDING_PAYMENT = '508678'
											 AND CLAIM_MVMT_TYPE_2 = '614230'
											THEN TRAN_AMT_USD
											WHEN RI_ATTACHMENT_SEQUENCE = '508692'
											 AND TRANSACTIONTYPE IN ('Indemnity Salvage (Recovery)','Medical Salvage (Recovery)',
																		'LAE Salvage (Recovery)','Defense Salvage (Recovery)')
											 AND EDW_TRAN_CHECK <> 'DED/REC'
											THEN TRAN_AMT_USD
											ELSE 0
										END
										ELSE CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT
                                             ELSE CASE WHEN K0.TRAN_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END END) AS CLM_SAL_PD_RI_ORIG ,
                                    SUM(CASE WHEN source_key in (3) THEN 
											CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
											 AND OUTSTANDING_PAYMENT = '508678'
											 AND CLAIM_MVMT_TYPE_2 = '614230'
											THEN TRAN_AMT_USD
											WHEN RI_ATTACHMENT_SEQUENCE = '508699'
											 AND TRANSACTIONTYPE IN ('Indemnity Salvage (Recovery)','Medical Salvage (Recovery)',
																		'LAE Salvage (Recovery)','Defense Salvage (Recovery)')
											 AND EDW_TRAN_CHECK <> 'DED/REC'
											THEN TRAN_AMT_USD
											ELSE 0
										END
										ELSE CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT_USD
                                             ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END END) AS CLM_SAL_PD_USD ,
                                    SUM(CASE WHEN source_key in (3) THEN 0
										ELSE CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '574614'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END END) AS CLM_SAL_RES_FGU_ORIG ,
                                    SUM(CASE WHEN source_key in (3) THEN 0
										ELSE CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '574614'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END END) AS CLM_SAL_RES_FGU_USD ,
                                    SUM(CASE WHEN source_key in (3) THEN 0
										ELSE CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END END) AS CLM_SAL_RES_RI_ORIG ,
                                    SUM(CASE WHEN source_key in (3) THEN 0
										ELSE CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END END) AS CLM_SAL_RES_RI_USD ,
                                    SUM(K0.MVMT_AMT_USD) AS MVMT_AMT_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  														  															  																																	  
															  
															  THEN 1
                                                              END
                                                              END
															  END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LIT_RES_RI_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '69134134'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
                                                              END
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_LIT_RES_USD ,
                                    SUM(CASE WHEN source_key in (3) THEN 
											CASE WHEN RI_ATTACHMENT_SEQUENCE = '508699'
											 AND OUTSTANDING_PAYMENT = '508678'
											 AND CLAIM_MVMT_TYPE_2 = '614230'
											THEN TRAN_AMT_USD
											WHEN RI_ATTACHMENT_SEQUENCE = '508699'
											 AND TRANSACTIONTYPE IN (
											 'Indemnity Subro/Salvage',
											 'Medical Subro/Salvage' ,
											 'Indemnity Subrogation (Recovery)',
											 'Medical Subrogation (Recovery)',
											 'LAE Subrogation (Recovery)', 'LAE Subro/Salvage',
											 'Defense Subrogation (Recovery)','Defense Subro/Salvage'
											 )
											 AND EDW_TRAN_CHECK <> 'DED/REC'
											THEN TRAN_AMT_USD
											ELSE 0
											END	
										ELSE CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614234'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT_USD
                                             ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END END) AS CLM_SUB_PD_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '574614'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614234'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
                                                              END
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_SUB_RES_FGU_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614222'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
                                                              END
															  END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_DEF_RES_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '574614'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614218'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
                                                              END
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_ALAE_RES_FGU_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614218'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
                                                              END
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_ALAE_RES_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614218'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
                                                              END
															  END
                                                              END
                                                            END
                                                  END = 1 THEN  CASE WHEN source_key in (3) THEN K0.MVMT_AMT * -1 ELSE K0.MVMT_AMT END
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_ALAE_RES_RI_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614234'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
                                                              END
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_SUB_RES_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614218'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
															  END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_ALAE_RES_RI_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614234'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
															  END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_SUB_RES_RI_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614218'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
                                                              END
															  END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_ALAE_RES_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614234'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
															  END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_SUB_RES_USD ,
                           -----------------------------------------------------
                           SUM(CASE
                                    WHEN CASE
                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699' THEN
                                                  CASE
                                                       WHEN K0.CLAIM_MVMT_TYPE_2 = '614222' THEN
                                                           CASE
                                                                WHEN K0.OUTSTANDING_PAYMENT = '508678' THEN
                                                                    CASE
                                                                         WHEN source_key IN ( 3 ) THEN
                                                                             CASE
                                                                                  WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN
                                                                                      -- SD-171630 SAS Begin
                                                                                      CASE
                                                                                           WHEN TRANSACTIONTYPE NOT IN (
                                                                                               'Defense Subrogation (Recovery)',
                                                                                               'Defense Salvage (Recovery)' ) THEN
                                                                                               1 --
                                                                                      END --
                                                                             -- SD-171630 SAS End
                                                                             END --
                                                                         ELSE 1 --                                                                              
                                                                    END --
                                                           END --
                                                  END --
                                         END = 1 THEN K0.TRAN_AMT
                                    ELSE 0 * K0.TRAN_AMT -- >> 0 OR NULL
                               END) AS CLM_DEF_PD_ORIG,
                           -----------------------------------------------------
                                    SUM(K0.MVMT_AMT) AS MVMT_AMT ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614222'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  															  
															  THEN 1
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT
                                             ELSE CASE WHEN K0.TRAN_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_DEF_PD_RI_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614222'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT_USD
                                             ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_DEF_PD_RI_USD ,
                           -----------------------------------------------------
                           SUM(CASE
                                    WHEN CASE
                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699' THEN
                                                  CASE
                                                       WHEN K0.CLAIM_MVMT_TYPE_2 = '614222' THEN
                                                           CASE
                                                                WHEN K0.OUTSTANDING_PAYMENT = '508678' THEN
                                                                    CASE
                                                                         WHEN source_key IN ( 3 ) THEN
                                                                             CASE
                                                                                  WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN
                                                                                      -- SD-171630 SAS Begin
                                                                                      CASE
                                                                                           WHEN TRANSACTIONTYPE NOT IN (
                                                                                               'Defense Subrogation (Recovery)',
                                                                                               'Defense Salvage (Recovery)' ) THEN
                                                                                               1 --
                                                                                      END --
                                                                             -- SD-171630 SAS End
                                                                             END --
                                                                         ELSE 1 --                                                                              
                                                                    END --
                                                           END --
                                                  END --
                                         END = 1 THEN K0.TRAN_AMT_USD
                                    ELSE 0 * K0.TRAN_AMT_USD -- >> 0 OR NULL
                               END) AS CLM_DEF_PD_USD,
                           -----------------------------------------------------
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '574614'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614222'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
															  END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_DEF_RES_FGU_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '574614'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614222'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
															  END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_DEF_RES_FGU_USD ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614222'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
															  END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_DEF_RES_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '574614'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614234'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
															  END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_SUB_RES_FGU_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614222'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
															  END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_DEF_RES_RI_ORIG ,
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614222'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
                                                              END
															  END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT_USD
                                             ELSE CASE WHEN K0.MVMT_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_DEF_RES_RI_USD ,
                                    SUM(K0.TRAN_AMT) AS TRN_AMT ,
                                    SUM(K0.TRAN_AMT_USD) AS TRAN_AMT_USD ,
                                    SUM(CASE WHEN source_key in (3) THEN
										CASE WHEN RI_ATTACHMENT_SEQUENCE = '508692'
                                         AND OUTSTANDING_PAYMENT = '508678'
                                         AND CLAIM_MVMT_TYPE_2 = '614230'
                                         AND EDW_TRAN_CHECK <> 'DED/REC'
										THEN TRAN_AMT_USD
										WHEN RI_ATTACHMENT_SEQUENCE = '508692'
											 AND TRANSACTIONTYPE IN ('Indemnity Salvage (Recovery)','Medical Salvage (Recovery)',
																		'LAE Salvage (Recovery)','Defense Salvage (Recovery)')
										THEN TRAN_AMT_USD
										ELSE 0
										END
										ELSE CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT_USD
                                             ELSE CASE WHEN K0.TRAN_AMT_USD = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END END) AS CLM_SAL_PD_RI_USD ,
                                    SUM(CASE WHEN source_key in (3) THEN 0
										ELSE CASE WHEN CASE WHEN CASE
                                                              WHEN K0.FGU_AMOUNT = '508664'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.GGN_OUTSTANDING_TYPE = '508685'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614230'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508671'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 THEN 1
                                                              END
                                                              END
                                                              END
                                                            END
                                                  END = 1 THEN K0.MVMT_AMT
                                             ELSE CASE WHEN K0.MVMT_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END END) AS CLM_SAL_RES_ORIG ,
                           -----------------------------------------------------
                           SUM(CASE
                                    WHEN CASE
                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508699' THEN
                                                  CASE
                                                       WHEN K0.CLAIM_MVMT_TYPE_2 = '614218' THEN
                                                           CASE
                                                                WHEN K0.OUTSTANDING_PAYMENT = '508678' THEN
                                                                    CASE
                                                                         WHEN source_key IN ( 3 ) THEN
                                                                             CASE
                                                                                  WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN
                                                                                      -- SD-171630 SAS Begin
                                                                                      CASE
                                                                                           WHEN TRANSACTIONTYPE NOT IN (
                                                                                               'LAE Subrogation (Recovery)',
                                                                                               'LAE Salvage (Recovery)' ) THEN
                                                                                               1 --
                                                                                      END --
                                                                             -- SD-171630 SAS End
                                                                             END --
                                                                         ELSE 1 --                                                                              
                                                                    END --
                                                           END --
                                                  END --
                                         END = 1 THEN K0.TRAN_AMT
                                    ELSE 0 * K0.TRAN_AMT -- >> 0 OR NULL
                               END) AS CLM_ALAE_PD_ORIG,
                           -----------------------------------------------------
                                    SUM(CASE WHEN CASE WHEN CASE
                                                              WHEN K0.RI_ATTACHMENT_SEQUENCE = '508692'
                                                              THEN 1
                                                              ELSE 0
                                                            END = 1
                                                       THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.CLAIM_MVMT_TYPE_2 = '614218'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1
                                                              THEN CASE
                                                              WHEN CASE
                                                              WHEN K0.OUTSTANDING_PAYMENT = '508678'
                                                              THEN 1
                                                              ELSE 0
                                                              END = 1 
															  															  															  
															  THEN CASE
                                                              WHEN CASE
                                                              WHEN source_key in (3) 
                                                              THEN CASE WHEN EDW_TRAN_CHECK <> 'DED/REC' THEN 1 ELSE 0 END														  
                                                              ELSE 1
                                                              END = 1															  															  
																								  
															  THEN 1
                                                              END
															  END
                                                            END
                                                  END = 1 THEN K0.TRAN_AMT
                                             ELSE CASE WHEN K0.TRAN_AMT = NULL
                                                       THEN NULL
                                                       ELSE 0
                                                  END
                                        END) AS CLM_ALAE_PD_RI_ORIG ,
									CASE WHEN source_key in (3) THEN
										CAST(( CASE WHEN TRANSACTION_NOTE = 'Deductible - Defense'
														 AND RI_ATTACHMENT_SEQUENCE = '508699'
														 AND OUTSTANDING_PAYMENT = '508678'
														 AND REC_PAY_FLAG = 'PAID'
													THEN TRAN_AMT_USD
													ELSE 0
											   END ) AS DECIMAL(20, 2))
									ELSE CAST(NULL AS [MONEY]) END AS [DEF_DED_PD] ,
									CASE WHEN source_key in (3) THEN
										CAST(( CASE WHEN TRANSACTION_NOTE IN ('Deductible - Indemnity', 'Deductible - Medical')
														 AND RI_ATTACHMENT_SEQUENCE = '508699'
														 AND OUTSTANDING_PAYMENT = '508678'
														 AND REC_PAY_FLAG = 'PAID'
													THEN TRAN_AMT_USD
													ELSE 0
											   END ) AS DECIMAL(20, 2))
									ELSE CAST(NULL AS [MONEY]) END AS [IND_DED_PD] ,
									CASE WHEN source_key in (3) THEN
										CAST(( CASE WHEN TRANSACTION_NOTE = 'Deductible - Defense'
													 AND RI_ATTACHMENT_SEQUENCE = '508699'
													 AND OUTSTANDING_PAYMENT = '508671'
												THEN TRAN_AMT_USD
												ELSE 0
										   END ) AS DECIMAL(20, 2))
									ELSE CAST(NULL AS [MONEY]) END AS [DEF_DED_RES] ,
									CASE WHEN source_key in (3) THEN
										CAST(( CASE WHEN TRANSACTION_NOTE IN ('Deductible - Indemnity', 'Deductible - Medical')
													 AND RI_ATTACHMENT_SEQUENCE = '508699'
													 AND OUTSTANDING_PAYMENT = '508671'
												THEN TRAN_AMT_USD
												ELSE 0
										   END ) AS DECIMAL(20, 2))
									ELSE CAST(NULL AS [MONEY]) END AS [IND_DED_RES] ,
									CASE WHEN source_key in (3) THEN
										CAST(( CASE WHEN TRANSACTIONTYPE = 'Defense Deductible Recovery'
												THEN TRAN_AMT_USD
												ELSE 0
										   END ) AS DECIMAL(20, 2))
										WHEN source_key = 11 THEN
										CAST(( CASE WHEN TRANSACTION_NOTE = 'B'
												THEN TRAN_AMT_USD
												ELSE 0
										   END ) AS DECIMAL(20, 2))
									ELSE CAST(NULL AS [MONEY]) END AS [DEF_DED_RECOVERED] ,
									CASE WHEN source_key in (3) THEN
										CAST(( CASE WHEN TRANSACTIONTYPE IN ('Indemnity Deductible Recovery','Medical Deductible Recovery')
													 AND REC_PAY_FLAG = 'RECOVERED'
												THEN TRAN_AMT_USD
												ELSE 0
										   END ) AS DECIMAL(20, 2))
									WHEN source_key = 11 THEN
										CAST(( CASE WHEN TRANSACTION_NOTE = 'G'
												THEN TRAN_AMT_USD
												ELSE 0
										   END ) AS DECIMAL(20, 2))
									ELSE CAST(NULL AS [MONEY]) END AS [IND_DED_RECOVERED] ,
									CASE WHEN source_key in (3) THEN
										CAST(( CASE WHEN TRANSACTIONTYPE = 'LAE Recovery'
												THEN TRAN_AMT_USD
												ELSE 0
										   END ) AS DECIMAL(20, 2))
									ELSE CAST(NULL AS [MONEY]) END AS [LAE_RECOVERED] ,
									CASE WHEN source_key in (3) THEN
										CAST(( CASE WHEN TRANSACTIONTYPE = 'Other Indemnity Recovery'
												THEN TRAN_AMT_USD
												ELSE 0
										   END ) AS DECIMAL(20, 2))
									ELSE CAST(NULL AS [MONEY]) END AS [IND_OTHER_RECOVERED] ,

									CASE WHEN source_key in (3) THEN
										CAST(( CASE WHEN TRANSACTION_NOTE = 'Deductible - Defense'
														 AND RI_ATTACHMENT_SEQUENCE = '508699'
														 AND OUTSTANDING_PAYMENT = '508678'
														 AND REC_PAY_FLAG = 'PAID'
													THEN TRAN_AMT
													ELSE 0
											   END ) AS DECIMAL(20, 2))
									ELSE CAST(NULL AS [MONEY]) END AS [DEF_DED_PD_ORIG] ,
									CASE WHEN source_key in (3) THEN
										CAST(( CASE WHEN TRANSACTION_NOTE IN ('Deductible - Indemnity', 'Deductible - Medical')
														 AND RI_ATTACHMENT_SEQUENCE = '508699'
														 AND OUTSTANDING_PAYMENT = '508678'
														 AND REC_PAY_FLAG = 'PAID'
													THEN TRAN_AMT
													ELSE 0
											   END ) AS DECIMAL(20, 2))
									ELSE CAST(NULL AS [MONEY]) END AS [IND_DED_PD_ORIG] ,
									CASE WHEN source_key in (3) THEN
										CAST(( CASE WHEN TRANSACTION_NOTE = 'Deductible - Defense'
													 AND RI_ATTACHMENT_SEQUENCE = '508699'
													 AND OUTSTANDING_PAYMENT = '508671'
												THEN TRAN_AMT
												ELSE 0
										   END ) AS DECIMAL(20, 2))
									ELSE CAST(NULL AS [MONEY]) END AS [DEF_DED_RES_ORIG] ,
									CASE WHEN source_key in (3) THEN
										CAST(( CASE WHEN TRANSACTION_NOTE IN ('Deductible - Indemnity', 'Deductible - Medical')
													 AND RI_ATTACHMENT_SEQUENCE = '508699'
													 AND OUTSTANDING_PAYMENT = '508671'
												THEN TRAN_AMT
												ELSE 0
										   END ) AS DECIMAL(20, 2))
									ELSE CAST(NULL AS [MONEY]) END AS [IND_DED_RES_ORIG] ,
									CASE WHEN source_key in (3) THEN
										CAST(( CASE WHEN TRANSACTIONTYPE = 'Defense Deductible Recovery'
												THEN TRAN_AMT
												ELSE 0
										   END ) AS DECIMAL(20, 2))
										WHEN source_key = 11 THEN
										CAST(( CASE WHEN TRANSACTION_NOTE = 'B'
												THEN TRAN_AMT
												ELSE 0
										   END ) AS DECIMAL(20, 2))
									ELSE CAST(NULL AS [MONEY]) END AS [DEF_DED_RECOVERED_ORIG] ,
									CASE WHEN source_key in (3) THEN
										CAST(( CASE WHEN TRANSACTIONTYPE IN ('Indemnity Deductible Recovery','Medical Deductible Recovery')
													 AND REC_PAY_FLAG = 'RECOVERED'
												THEN TRAN_AMT
												ELSE 0
										   END ) AS DECIMAL(20, 2))
									WHEN source_key = 11 THEN
										CAST(( CASE WHEN TRANSACTION_NOTE = 'G'
												THEN TRAN_AMT
												ELSE 0
										   END ) AS DECIMAL(20, 2))
									ELSE CAST(NULL AS [MONEY]) END AS [IND_DED_RECOVERED_ORIG] ,
									CASE WHEN source_key in (3) THEN
										CAST(( CASE WHEN TRANSACTIONTYPE = 'LAE Recovery'
												THEN TRAN_AMT
												ELSE 0
										   END ) AS DECIMAL(20, 2))
									ELSE CAST(NULL AS [MONEY]) END AS [LAE_RECOVERED_ORIG] ,
									CASE WHEN source_key in (3) THEN
										CAST(( CASE WHEN TRANSACTIONTYPE = 'Other Indemnity Recovery'
												THEN TRAN_AMT
												ELSE 0
										   END ) AS DECIMAL(20, 2))
									ELSE CAST(NULL AS [MONEY]) END AS [IND_OTHER_RECOVERED_ORIG] ,
									K0.REINSDESIGNATIONCODE1 ,
									K0.REINSDESIGNATIONCODE2 ,
                                    mtap.K1PERIOD_OF_TIME AS accounting_period_date ,
                                    K0.source_key ,
                                    K0.reporting_currency_code_1 ,
                                    K0.reporting_currency_code_2 ,
                                    K0.reporting_currency_rate_1 ,
                                    K0.reporting_currency_rate_2 ,
									k0.audit_number,
									k0.GD8,
									TRANSACTION_INS_CD ,
									FINPRODGROUP ,
									RESERVEGROUP ,
									COVERAGE ,
									INVOICE_NUMBER ,
									MEDICAL_1099 ,
									ATTORNEY_1099 ,
									CLAIMANT_OTHER_INCOME_1099 ,
									PAYMENTMETHOD ,
									PAYMENTDELIVERYTYPE,
									TRANSACTIONTYPE,
									TRANSACTION_NOTE,
									REC_PAY_FLAG,
									PAYMENT_COMMENT,
									ROUTING_NUMBER,
									ACCOUNT_NUMBER,					
									STANDARD_ENTRY_CLASS_CODE,
									CASE WHEN TRANSACTION_NOTE IN ('Medical', 'Deductible - Medical')
									OR	TRANSACTIONTYPE IN ('Medical Subro/Salvage', 'Medical Deductible Recovery','Medical Subrogation (Recovery)','Medical Salvage (Recovery)') THEN 'Y' ELSE 'N' END AS Medical_Transaction,
									POLICY_SOURCE
                          FROM      EDW_PREPROD.edw2.tds_direct_claim AS K0 
                                    LEFT JOIN EDW_PREPROD..MAP_TIME mtap ON K0.REPORTING_DAY = mtap.BE_ID
                          WHERE     1 = 1
									AND K0.source_key = @p_source_key
                                    AND K0.AUTHORISATION_STATUS != '7203563'
									--AND mtap.K1PERIOD_OF_TIME >= (SELECT current_partition_date FROM EDW_PREPROD.dbo.partition_manager)
									AND K0.audit_number IN
                      (
                          SELECT audit_number FROM #missing_rs_audit_numbers
                      )
                          GROUP BY                   
                                    K0.Direct_Master_Policy ,
									k0.CEDED_MASTER_POLICY,
                                    K0.CLAIM_MVMT_TYPE_2 ,
                                    K0.CLAIM_SECTION ,
                                    K0.CLM_PAID_FROM_DAY ,
                                    K0.CLM_PAID_TO_DAY ,
                                    K0.ENTRY_DATE_DAY ,
                                    K0.FGU_AMOUNT ,
                                    K0.GGN_OUTSTANDING_TYPE ,
                                    K0.ORIG_ORIGINAL_CURRENCY ,
                                    K0.OUTSTANDING_PAYMENT ,
                                    K0.RI_ATTACHMENT_SEQUENCE ,
                                    K0.PAYMENT_DAY ,
                                    K0.PAYEE ,
                                    K0.OS_STATUS ,
                                    K0.POSTING_DAY ,
                                    K0.REPORTING_DAY ,
                                    K0.TRANSACTION_DATE_DAY ,
                                    K0.AUTHORISATION_STATUS ,
                                    K0.CLAIM_USER ,
                                    K0.AMOUNT_RETAINED_FLAG ,
                                    K0.CLAIM_PAYMENT_AUTHORISER ,
                                    K0.TRANSACTION_REF ,
                                    K0.TRANSACTION_DATE ,
                                    K0.PAYMENT_AUTH_DATE ,
                                    K0.PAYMENT_AUTH_TIME ,
                                    K0.CLM_TXN_ASLOB ,
                                    K0.STATSHEADERSEQ ,
                                    K0.STATSSECTIONSEQ ,
                                    K0.CLM_TXN_HDR ,
                                    K0.CLM_TXN_AMT ,
                                    K0.CLAIMTRANSACTIONFXRATE ,
                                    K0.TRANSACTIONICPFLAG ,
                                    K0.TRANSACTIONICP ,
									K0.PARTICIPANT ,
									K0.REINSDESIGNATIONCODE1 ,
									K0.REINSDESIGNATIONCODE2 ,
                                    mtap.K1PERIOD_OF_TIME ,
                                    K0.source_key ,
                                    K0.reporting_currency_code_1 ,
                                    K0.reporting_currency_code_2 ,
                                    K0.reporting_currency_rate_1 ,
                                    K0.reporting_currency_rate_2 ,
									k0.audit_number,
									k0.GD8,
									k0.TRANSACTION_INS_CD ,
									k0.FINPRODGROUP ,
									k0.RESERVEGROUP ,
									k0.COVERAGE ,
									k0.INVOICE_NUMBER ,
									k0.MEDICAL_1099 ,
									k0.ATTORNEY_1099 ,
									k0.CLAIMANT_OTHER_INCOME_1099 ,
									k0.PAYMENTMETHOD ,
									k0.PAYMENTDELIVERYTYPE,
									k0.TRANSACTIONTYPE,
									k0.TRANSACTION_NOTE,
									k0.REC_PAY_FLAG,
									k0.TRAN_AMT_USD,
									k0.TRAN_AMT,
									k0.PAYMENT_COMMENT,
									k0.ROUTING_NUMBER,
									k0.ACCOUNT_NUMBER,					
									k0.STANDARD_ENTRY_CLASS_CODE,
									CASE WHEN TRANSACTION_NOTE IN ('Medical', 'Deductible - Medical')
									OR	TRANSACTIONTYPE IN ('Medical Subro/Salvage', 'Medical Deductible Recovery','Medical Subrogation (Recovery)','Medical Salvage (Recovery)') THEN 'Y' ELSE 'N' END,
									K0.POLICY_SOURCE
                        ) AS C
                GROUP BY C.DIRECT_MSTR_PLCY_OID ,
                        C.CEDED_MSTR_PLCY_OID ,
                        C.CLAIM_MVMT_TYPE_2_OID ,
                        C.CLM_SECT_OID ,
                        C.CLM_PAID_FROM_DAY__OID ,
                        C.CLM_PAID_TO_DAY__OID ,
                        C.ENTRY_DATE_DAY__OID ,
                        C.FGU_AMOUNT_OID ,
                        C.GGN_OUTSTANDING_TYPE_OID ,
                        C.ORIG_ORIG_CURR_OID ,
                        C.OUTSTANDING_PAYMENT_OID ,
                        C.RI_ATTACHMENT_SEQUENCE_OI ,
                        C.PAYMENT_DAY__OID ,
                        C.PAYEE_OID ,
                        C.OS_STATUS_OID ,
                        C.POSTING_DAY__OID ,
                        C.REPORTING_DAY__OID ,
                        C.TRANSACTION_DATE_DAY__OID ,
                        C.AUTH_STATUS_OID ,
                        C.CLM_USR_OID ,
                        C.AMOUNT_RETAINED_FLAG_OID ,
                        C.CLAIM_PAYMENT_AUTH_OID ,
                        C.TRANSACTION_REFERENCE ,
                        C.TRANSACTION_DATE ,
                        C.PAYMENT_AUTH_DATE ,
                        C.PAYMENT_AUTH_TIME ,
                        C.CLM_TXN_ASLOB ,
                        C.STATSHEADERSEQ ,
                        C.STATSSECTIONSEQ ,
                        C.CLM_TXN_HDR ,
                        C.CLM_TXN_AMT ,
                        C.CLAIMTRANSACTIONFXRATE ,
                        C.TRANSACTIONICPFLAG ,
                        C.TRANSACTIONICP ,
						C.PART_OID ,
						C.REINSDESIGNATIONCODE1 ,
						C.REINSDESIGNATIONCODE2 ,
                        C.accounting_period_date ,
                        C.source_key ,
                        C.reporting_currency_code_1 ,
                        C.reporting_currency_code_2 ,
                        C.reporting_currency_rate_1 ,
                        C.reporting_currency_rate_2 ,
						c.audit_number,
						C.gd8,
						C.TRANSACTION_INS_CD ,
						C.FINPRODGROUP ,
						C.RESERVEGROUP ,
						C.COVERAGE ,
						C.INVOICE_NUMBER ,
						C.MEDICAL_1099 ,
						C.ATTORNEY_1099 ,
						C.CLAIMANT_OTHER_INCOME_1099 ,
						C.PAYMENTMETHOD ,
						C.PAYMENTDELIVERYTYPE,
						C.TRANSACTIONTYPE,
						C.TRANSACTION_NOTE,
						C.REC_PAY_FLAG,
						C.TRAN_AMT_USD,
						C.DEF_DED_PD,
						C.IND_DED_PD,
						C.DEF_DED_RES,
						C.IND_DED_RES,
						C.DEF_DED_RECOVERED,
						C.IND_DED_RECOVERED,
						C.LAE_RECOVERED,
						C.IND_OTHER_RECOVERED,
						C.DEF_DED_PD_ORIG,
						C.IND_DED_PD_ORIG,
						C.DEF_DED_RES_ORIG,
						C.IND_DED_RES_ORIG,
						C.DEF_DED_RECOVERED_ORIG,
						C.IND_DED_RECOVERED_ORIG,
						C.LAE_RECOVERED_ORIG,
						C.IND_OTHER_RECOVERED_ORIG,
						C.PAYMENT_COMMENT,
						C.ROUTING_NUMBER,
						C.ACCOUNT_NUMBER,					
						C.STANDARD_ENTRY_CLASS_CODE,
						C.Medical_Transaction,
						C.POLICY_SOURCE
        OPTION  ( MAXDOP 8 );
		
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
  
    END CATCH;

