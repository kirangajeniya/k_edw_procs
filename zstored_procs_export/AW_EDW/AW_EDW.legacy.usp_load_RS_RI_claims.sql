-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_RS_RI_claims




CREATE PROC [legacy].[usp_load_RS_RI_claims]
----------------------------------------------------------------------------  
-- Author:    Sikander Hadi
-- Date:   March 07 2013
-- Description:  Loads records into EDW_PREPROD.WHSUSR.RS_RI_Claims
-- TAP 03/07/2013 - Change to truncate table and insert into for RS_RI_Claims


----------------------------------------------------------------------------'  
AS 
    SET NOCOUNT ON  
    SET XACT_ABORT ON  
	SET ARITHABORT ON 
  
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
    SET @vs_process_name = 'legacy.usp_load_RS_RI_Claims'   
  
    SET @vn_rows_processed = 0  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP  
  
    SELECT  @vn_max_processed_event_id = max_processed_event_id
    FROM    etl.dbo.etl_controller
    WHERE   process_name = @vs_process_name  

    ALTER DATABASE AW_EDW SET RECOVERY BULK_LOGGED WITH NO_WAIT

	ALTER INDEX ALL ON EDW_PREPROD.WHSUSR.RS_RI_Claims DISABLE

    BEGIN TRY  

        BEGIN TRANSACTION  
  
        
        --TRUNCATE TABLE EDW_PREPROD.WHSUSR.RS_RI_Claims;
		--remove TIRS records only - part of OB EDW2 RMG 25/09/2023
		DELETE EDW_PREPROD.WHSUSR.RS_RI_Claims
		WHERE CLM_CD NOT LIKE 'L%';


WITH    CURRENCY_STORED
          AS ( SELECT   BE_ID ,
                        BE_NAME
               FROM     EDW_PREPROD.dbo.ATT_CURRENCY_STORED
               WHERE    START_DATE <= GETDATE()
                        AND END_DATE > GETDATE()
             ),
        TDS_TIRS_EXCH_RT
          AS ( SELECT   STORED_CURRENCY__STORED_ ,
                        month
               FROM     EDW_PREPROD.dbo.TDS_TIRS_EXCH_RT
               WHERE    AD_ID = '6207923'
                        AND DISPLAY_CURRENCY__DISPLAY = 'K99554'
                        AND EXCHANGE_RATE_TYPE = '6207976'
             )
    INSERT  INTO EDW_PREPROD.WHSUSR.RS_RI_Claims
            ( CLM_TXN_OID ,
              CNTRCT_SEC_OID ,
              TIRS_CLM_ACCNT_YR_YEAR__O ,
              TIRS_CLM_CDNT_CLSD_DT_DAY ,
              TIRS_CLM_DSP_DT_DAY__OID ,
              TIRS_CLM_ENTR_DT_DAY_CODE ,
              TIRS_CLM_ENTR_DT_PERIOD_O ,
              PERIOD_OF_TIME_2 ,
              TIRS_CLM_ENTR_DT_DAY__OID ,
              TIRS_CLM_LAST_MOD_TCH_DT_ ,
              TIRS_CLM_LAST_MOD_DT_DAY_ ,
              TIRS_CLM_LOSS_DT_DAY__OID ,
              TIRS_CLM_PYMNT_REQ_DT_DAY ,
              TIRS_CLM_PLCY_PRD_FRM_DAY ,
              TIRS_CLM_PLCY_PRD_TO_DAY_ ,
              TIRS_CLM_REGT_DT_DAY__OID ,
              TIRS_CLM_RPRT_DT_DAY__OID ,
              TIRS_CLM_SUN_EXPRT_DT_DAY ,
              TIRS_ORIG_CURR_OID ,
              TIRS_ORIG_TIRS_ORIG_CURR_ ,
              TRANSACTION_DATE ,
              TRANSACTION_REFERENCE ,
              CLM_CD ,
              AWAC_EXPNS_UNITS ,
              CHNG_AC_RES_UNITS ,
              CHNG_LAE_UNITS ,
              CHNG_RES_UNITS ,
              CHNG_RES_FGU_UNITS ,
              EXPNS_AMT_UNITS ,
              EXPNS_FGU_UNITS ,
              IDMNT_AMT_UNITS ,
              IDMNT_FGU_UNITS ,
              REC_AMT_UNITS ,
              RINST_PREM_UNITS ,
              STLMT_AMT_UNITS ,
              TAX_UNITS ,
              BRKRG_UNITS ,
              CHG_TOTAL_INCURRED_UNITS ,
              CLAIM_TOTAL_PAID_UNITS ,
              CLAIM_TOTAL_PAID ,
              CHANGE_IN_TOTAL_INCURRED ,
              AWAC_EXPNS ,
              CHNG_AC_RES ,
              CHNG_LAE ,
              CHNG_RES ,
              CHNG_RES_FGU ,
              EXPNS_AMT ,
              EXPNS_FGU ,
              IDMNT_AMT ,
              IDMNT_FGU ,
              REC_AMT ,
              RINST_PREM ,
              STLMT_AMT ,
              TAX ,
              BRKRG ,
              AWAC_EXP_1 ,
              CHNG_AC_R_1 ,
              CHNG_L_1 ,
              CHNG_R_1 ,
              CHNG_RES_F_1 ,
              EXPNS_A_1 ,
              EXPNS_F_1 ,
              IDMNT_A_1 ,
              IDMNT_F_1 ,
              REC_A_1 ,
              RINST_PR_1 ,
              STLMT_A_1 ,
              T_1 ,
              BRK_1 ,
              CHG_TOTAL_INCURR_1 ,
              CLAIM_TOTAL_PA_1
			    
            )
            SELECT  K0.CLM_TXN_OID AS CLM_TXN_OID ,
                    K0.CNTRCT_SEC_OID AS CNTRCT_SEC_OID ,
                    K0.TIRS_CLM_ACCNT_YR_YEAR__O AS TIRS_CLM_ACCNT_YR_YEAR__O ,
                    K0.TIRS_CLM_CDNT_CLSD_DT_DAY AS TIRS_CLM_CDNT_CLSD_DT_DAY ,
                    K0.TIRS_CLM_DSP_DT_DAY__OID AS TIRS_CLM_DSP_DT_DAY__OID ,
                    K0.TIRS_CLM_ENTR_DT_DAY_CODE AS TIRS_CLM_ENTR_DT_DAY_CODE ,
                    K0.TIRS_CLM_ENTR_DT_PERIOD_O AS TIRS_CLM_ENTR_DT_PERIOD_O ,
                    K0.PERIOD_OF_TIME_2 AS PERIOD_OF_TIME_2 ,
                    K0.TIRS_CLM_ENTR_DT_DAY__OID AS TIRS_CLM_ENTR_DT_DAY__OID ,
                    K0.TIRS_CLM_LAST_MOD_TCH_DT_ AS TIRS_CLM_LAST_MOD_TCH_DT_ ,
                    K0.TIRS_CLM_LAST_MOD_DT_DAY_ AS TIRS_CLM_LAST_MOD_DT_DAY_ ,
                    K0.TIRS_CLM_LOSS_DT_DAY__OID AS TIRS_CLM_LOSS_DT_DAY__OID ,
                    K0.TIRS_CLM_PYMNT_REQ_DT_DAY AS TIRS_CLM_PYMNT_REQ_DT_DAY ,
                    K0.TIRS_CLM_PLCY_PRD_FRM_DAY AS TIRS_CLM_PLCY_PRD_FRM_DAY ,
                    K0.TIRS_CLM_PLCY_PRD_TO_DAY_ AS TIRS_CLM_PLCY_PRD_TO_DAY_ ,
                    K0.TIRS_CLM_REGT_DT_DAY__OID AS TIRS_CLM_REGT_DT_DAY__OID ,
                    K0.TIRS_CLM_RPRT_DT_DAY__OID AS TIRS_CLM_RPRT_DT_DAY__OID ,
                    K0.TIRS_CLM_SUN_EXPRT_DT_DAY AS TIRS_CLM_SUN_EXPRT_DT_DAY ,
                    K0.TIRS_ORIG_CURR_OID AS TIRS_ORIG_CURR_OID ,
                    K0.TIRS_ORIG_TIRS_ORIG_CURR_ AS TIRS_ORIG_TIRS_ORIG_CURR_ ,
                    K0.TRANSACTION_DATE AS TRANSACTION_DATE ,
                    K0.TRANSACTION_REFERENCE AS TRANSACTION_REFERENCE ,
                    K0.CLM_CD AS CLM_CD ,
                    K0.AWAC_EXPNS_UNITS AS AWAC_EXPNS_UNITS ,
                    K0.CHNG_AC_RES_UNITS AS CHNG_AC_RES_UNITS ,
                    K0.CHNG_LAE_UNITS AS CHNG_LAE_UNITS ,
                    K0.CHNG_RES_UNITS AS CHNG_RES_UNITS ,
                    K0.CHNG_RES_FGU_UNITS AS CHNG_RES_FGU_UNITS ,
                    K0.EXPNS_AMT_UNITS AS EXPNS_AMT_UNITS ,
                    K0.EXPNS_FGU_UNITS AS EXPNS_FGU_UNITS ,
                    K0.IDMNT_AMT_UNITS AS IDMNT_AMT_UNITS ,
                    K0.IDMNT_FGU_UNITS AS IDMNT_FGU_UNITS ,
                    K0.REC_AMT_UNITS AS REC_AMT_UNITS ,
                    K0.RINST_PREM_UNITS AS RINST_PREM_UNITS ,
                    K0.STLMT_AMT_UNITS AS STLMT_AMT_UNITS ,
                    K0.TAX_UNITS AS TAX_UNITS ,
                    K0.BRKRG_UNITS AS BRKRG_UNITS ,
                    K0.CHG_TOTAL_INCURRED_UNITS AS CHG_TOTAL_INCURRED_UNITS ,
                    K0.CLAIM_TOTAL_PAID_UNITS AS CLAIM_TOTAL_PAID_UNITS ,
                    SUM(K0.CLAIM_TOTAL_PAID) AS CLAIM_TOTAL_PAID ,
                    SUM(K0.CHANGE_IN_TOTAL_INCURRED) AS CHANGE_IN_TOTAL_INCURRED ,
                    SUM(K0.AWAC_EXPNS) AS AWAC_EXPNS ,
                    SUM(K0.CHNG_AC_RES) AS CHNG_AC_RES ,
                    SUM(K0.CHNG_LAE) AS CHNG_LAE ,
                    SUM(K0.CHNG_RES) AS CHNG_RES ,
                    SUM(K0.CHNG_RES_FGU) AS CHNG_RES_FGU ,
                    SUM(K0.EXPNS_AMT) AS EXPNS_AMT ,
                    SUM(K0.EXPNS_FGU) AS EXPNS_FGU ,
                    SUM(K0.IDMNT_AMT) AS IDMNT_AMT ,
                    SUM(K0.IDMNT_FGU) AS IDMNT_FGU ,
                    SUM(K0.REC_AMT) AS REC_AMT ,
                    SUM(K0.RINST_PREM) AS RINST_PREM ,
                    SUM(K0.STLMT_AMT) AS STLMT_AMT ,
                    SUM(K0.TAX) AS TAX ,
                    SUM(K0.BRKRG) AS BRKRG ,
                    SUM(K0.AWAC_EXP_1) AS AWAC_EXP_1 ,
                    SUM(K0.CHNG_AC_R_1) AS CHNG_AC_R_1 ,
                    SUM(K0.CHNG_L_1) AS CHNG_L_1 ,
                    SUM(K0.CHNG_R_1) AS CHNG_R_1 ,
                    SUM(K0.CHNG_RES_F_1) AS CHNG_RES_F_1 ,
                    SUM(K0.EXPNS_A_1) AS EXPNS_A_1 ,
                    SUM(K0.EXPNS_F_1) AS EXPNS_F_1 ,
                    SUM(K0.IDMNT_A_1) AS IDMNT_A_1 ,
                    SUM(K0.IDMNT_F_1) AS IDMNT_F_1 ,
                    SUM(K0.REC_A_1) AS REC_A_1 ,
                    SUM(K0.RINST_PR_1) AS RINST_PR_1 ,
                    SUM(K0.STLMT_A_1) AS STLMT_A_1 ,
                    SUM(K0.T_1) AS T_1 ,
                    SUM(K0.BRK_1) AS BRK_1 ,
                    SUM(K0.CHG_TOTAL_INCURR_1) AS CHG_TOTAL_INCURR_1 ,
                    SUM(K0.CLAIM_TOTAL_PA_1) AS CLAIM_TOTAL_PA_1
                    FROM    ( SELECT    K0.CLAIM_TRANSACTION AS CLM_TXN_OID ,
                                        K0.CONTRACT_SECTION AS CNTRCT_SEC_OID ,
                                        K0.TIRS_CLAIM_ACCOUNTING_YEA AS TIRS_CLM_ACCNT_YR_YEAR__O ,
                                        K0.TIRS_CLAIM_DATE_CLOSED_BY AS TIRS_CLM_CDNT_CLSD_DT_DAY ,
                                        K0.TIRS_CLAIM_DISPUTED_DATE_ AS TIRS_CLM_DSP_DT_DAY__OID ,
                                        K2.DAY_CODE AS TIRS_CLM_ENTR_DT_DAY_CODE ,
                                        K2.PERIOD_OF_TIME AS TIRS_CLM_ENTR_DT_PERIOD_O ,
                                        K2.PERIOD_OF_TIME_1 AS PERIOD_OF_TIME_2 ,
                                        K0.TIRS_CLAIM_ENTRY_DATE_DAY AS TIRS_CLM_ENTR_DT_DAY__OID ,
                                        K0.TIRS_CLAIM_LAST_MODIFIED_ AS TIRS_CLM_LAST_MOD_TCH_DT_ ,
                                        K0.TIRS_CLAIM_LAST_MODIFIED_1 AS TIRS_CLM_LAST_MOD_DT_DAY_ ,
                                        K0.TIRS_CLAIM_LOSS_DATE_DAY AS TIRS_CLM_LOSS_DT_DAY__OID ,
                                        K0.TIRS_CLAIM_PAYMENT_REQUES AS TIRS_CLM_PYMNT_REQ_DT_DAY ,
                                        K0.TIRS_CLAIM_POLICY_PERIOD_ AS TIRS_CLM_PLCY_PRD_FRM_DAY ,
                                        K0.TIRS_CLAIM_POLICY_PERIOD_1 AS TIRS_CLM_PLCY_PRD_TO_DAY_ ,
                                        K0.TIRS_CLAIM_REGISTRATION_D AS TIRS_CLM_REGT_DT_DAY__OID ,
                                        K0.TIRS_CLAIM_REPORT_DATE_DA AS TIRS_CLM_RPRT_DT_DAY__OID ,
                                        K0.TIRS_CLAIM_SUN_EXPORT_DAT AS TIRS_CLM_SUN_EXPRT_DT_DAY ,
                                        K0.TIRS_ORIG_TIRS_ORIGINAL_C AS TIRS_ORIG_CURR_OID ,
                                        K3.TIRS_ORIG_CURR_CD AS TIRS_ORIG_TIRS_ORIG_CURR_ ,
                                        K0.TRANSACTION_DATE AS TRANSACTION_DATE ,
                                        K0.TRANSACTION_REF AS TRANSACTION_REFERENCE ,
                                        K0.CLM_CD AS CLM_CD ,
                                        K4.BE_NAME AS AWAC_EXPNS_UNITS ,
                                        K5.BE_NAME AS CHNG_AC_RES_UNITS ,
                                        K6.BE_NAME AS CHNG_LAE_UNITS ,
                                        K7.BE_NAME AS CHNG_RES_UNITS ,
                                        K8.BE_NAME AS CHNG_RES_FGU_UNITS ,
                                        K9.BE_NAME AS EXPNS_AMT_UNITS ,
                                        K10.BE_NAME AS EXPNS_FGU_UNITS ,
                                        K11.BE_NAME AS IDMNT_AMT_UNITS ,
                                        K12.BE_NAME AS IDMNT_FGU_UNITS ,
                                        K13.BE_NAME AS REC_AMT_UNITS ,
                                        K14.BE_NAME AS RINST_PREM_UNITS ,
                                        K15.BE_NAME AS STLMT_AMT_UNITS ,
                                        K16.BE_NAME AS TAX_UNITS ,
                                        K17.BE_NAME AS BRKRG_UNITS ,
                                        K18.BE_NAME AS CHG_TOTAL_INCURRED_UNITS ,
                                        K19.BE_NAME AS CLAIM_TOTAL_PAID_UNITS ,
                                        SUM(K0.CLAIM_TOTAL_PAID
                                            * CLM_TXN.US_EXCH_RATE) AS CLAIM_TOTAL_PAID ,
                                        SUM(K0.CHANGE_IN_TOTAL_INCURRED
                                            * CLM_TXN.US_EXCH_RATE) AS CHANGE_IN_TOTAL_INCURRED ,
                                        SUM(K0.AWAC_EXPENSE
                                            * CLM_TXN.US_EXCH_RATE) AS AWAC_EXPNS ,
                                        SUM(K0.CHANGE_IN_AC_RESERVE
                                            * CLM_TXN.US_EXCH_RATE) AS CHNG_AC_RES ,
                                        SUM(K0.CHANGE_IN_LAE_RESERVE
                                            * CLM_TXN.US_EXCH_RATE) AS CHNG_LAE ,
                                        SUM(K0.CHANGE_IN_RESERVE
                                            * CLM_TXN.US_EXCH_RATE) AS CHNG_RES ,
                                        SUM(K0.CHANGE_IN_RESERVE_FGU
                                            * CLM_TXN.US_EXCH_RATE) AS CHNG_RES_FGU ,
                                        SUM(K0.EXPENSE_AMOUNT
                                            * CLM_TXN.US_EXCH_RATE) AS EXPNS_AMT ,
                                        SUM(K0.EXPENSE_FGU
                                            * CLM_TXN.US_EXCH_RATE) AS EXPNS_FGU ,
                                        SUM(K0.INDEMNITY_AMOUNT
                                            * CLM_TXN.US_EXCH_RATE) AS IDMNT_AMT ,
                                        SUM(K0.INDEMNITY_FGU
                                            * CLM_TXN.US_EXCH_RATE) AS IDMNT_FGU ,
                                        SUM(K0.RECOVERY_AMOUNT
                                            * CLM_TXN.US_EXCH_RATE) AS REC_AMT ,
                                        SUM(K0.REINSTATEMENT_PREMIUM
                                            * CLM_TXN.US_EXCH_RATE) AS RINST_PREM ,
                                        SUM(K0.SETTLEMENT_AMOUNT
                                            * CLM_TXN.US_EXCH_RATE) AS STLMT_AMT ,
                                        SUM(K0.TAX * CLM_TXN.US_EXCH_RATE) AS TAX ,
                                        SUM(K0.TIRS_BROKERAGE
                                            * CLM_TXN.US_EXCH_RATE) AS BRKRG ,
                                        SUM(K0.AWAC_EXPENSE) AS AWAC_EXP_1 ,
                                        SUM(K0.CHANGE_IN_AC_RESERVE) AS CHNG_AC_R_1 ,
                                        SUM(K0.CHANGE_IN_LAE_RESERVE) AS CHNG_L_1 ,
                                        SUM(K0.CHANGE_IN_RESERVE) AS CHNG_R_1 ,
                                        SUM(K0.CHANGE_IN_RESERVE_FGU) AS CHNG_RES_F_1 ,
                                        SUM(K0.EXPENSE_AMOUNT) AS EXPNS_A_1 ,
                                        SUM(K0.EXPENSE_FGU) AS EXPNS_F_1 ,
                                        SUM(K0.INDEMNITY_AMOUNT) AS IDMNT_A_1 ,
                                        SUM(K0.INDEMNITY_FGU) AS IDMNT_F_1 ,
                                        SUM(K0.RECOVERY_AMOUNT) AS REC_A_1 ,
                                        SUM(K0.REINSTATEMENT_PREMIUM) AS RINST_PR_1 ,
                                        SUM(K0.SETTLEMENT_AMOUNT) AS STLMT_A_1 ,
                                        SUM(K0.TAX) AS T_1 ,
                                        SUM(K0.TIRS_BROKERAGE) AS BRK_1 ,
                                        SUM(K0.CHANGE_IN_TOTAL_INCURRED) AS CHG_TOTAL_INCURR_1 ,
                                        SUM(K0.CLAIM_TOTAL_PAID) AS CLAIM_TOTAL_PA_1
                              FROM      EDW_PREPROD.dbo.TDS_RI_CLAIMS AS K0
                                        JOIN EDW_PREPROD.dbo.MAP_TIME AS K1 ON K0.TIRS_CLAIM_ENTRY_DATE_DAY = K1.BE_ID
                                        JOIN EDW_PREPROD.dbo.ATT_DAY_ AS K2 ON K0.TIRS_CLAIM_ENTRY_DATE_DAY = K2.BE_ID
                                        JOIN EDW_PREPROD.dbo.ATT_TIRS_ORIG_CURR
                                        AS K3 ON K0.TIRS_ORIG_TIRS_ORIGINAL_C = K3.BE_ID
                                        JOIN CURRENCY_STORED AS K4 ON K0.AWAC_EXPENSE_UOM = K4.BE_ID
                                        JOIN CURRENCY_STORED AS K5 ON K0.CHANGE_IN_AC_RESERVE_UOM = K5.BE_ID
                                        JOIN CURRENCY_STORED AS K6 ON K0.CHANGE_IN_LAE_RESERVE_UOM = K6.BE_ID
                                        JOIN CURRENCY_STORED AS K7 ON K0.CHANGE_IN_RESERVE_UOM = K7.BE_ID
                                        JOIN CURRENCY_STORED AS K8 ON K0.CHANGE_IN_RESERVE_FGU_UOM = K8.BE_ID
                                        JOIN CURRENCY_STORED AS K9 ON K0.EXPENSE_AMOUNT_UOM = K9.BE_ID
                                        JOIN CURRENCY_STORED AS K10 ON K0.EXPENSE_FGU_UOM = K10.BE_ID
                                        JOIN CURRENCY_STORED AS K11 ON K0.INDEMNITY_AMOUNT_UOM = K11.BE_ID
                                        JOIN CURRENCY_STORED AS K12 ON K0.INDEMNITY_FGU_UOM = K12.BE_ID
                                        JOIN CURRENCY_STORED AS K13 ON K0.RECOVERY_AMOUNT_UOM = K13.BE_ID
                                        JOIN CURRENCY_STORED AS K14 ON K0.REINSTATEMENT_PREMIUM_UOM = K14.BE_ID
                                        JOIN CURRENCY_STORED AS K15 ON K0.SETTLEMENT_AMOUNT_UOM = K15.BE_ID
                                        JOIN CURRENCY_STORED AS K16 ON K0.TAX_UOM = K16.BE_ID
                                        JOIN CURRENCY_STORED AS K17 ON K0.TIRS_BROKERAGE_UOM = K17.BE_ID
                                        JOIN CURRENCY_STORED AS K18 ON K0.CHANGE_IN_TOTAL_INCURRED_UOM = K18.BE_ID
                                        JOIN CURRENCY_STORED AS K19 ON K0.CLAIM_TOTAL_PAID_UOM = K19.BE_ID
                                        JOIN TDS_TIRS_EXCH_RT AS K20 ON K1.MONTH_ = K20.MONTH
                                        JOIN TDS_TIRS_EXCH_RT AS K21 ON K1.MONTH_ = K21.MONTH
                                        JOIN TDS_TIRS_EXCH_RT AS K22 ON K1.MONTH_ = K22.MONTH
                                        JOIN TDS_TIRS_EXCH_RT AS K23 ON K1.MONTH_ = K23.MONTH
                                        JOIN TDS_TIRS_EXCH_RT AS K24 ON K1.MONTH_ = K24.MONTH
                                        JOIN TDS_TIRS_EXCH_RT AS K25 ON K1.MONTH_ = K25.MONTH
                                        JOIN TDS_TIRS_EXCH_RT AS K26 ON K1.MONTH_ = K26.MONTH
                                        JOIN TDS_TIRS_EXCH_RT AS K27 ON K1.MONTH_ = K27.MONTH
                                        JOIN TDS_TIRS_EXCH_RT AS K28 ON K1.MONTH_ = K28.MONTH
                                        JOIN TDS_TIRS_EXCH_RT AS K29 ON K1.MONTH_ = K29.MONTH
                                        JOIN TDS_TIRS_EXCH_RT AS K30 ON K1.MONTH_ = K30.MONTH
                                        JOIN TDS_TIRS_EXCH_RT AS K31 ON K1.MONTH_ = K31.MONTH
                                        JOIN TDS_TIRS_EXCH_RT AS K32 ON K1.MONTH_ = K32.MONTH
                                        JOIN TDS_TIRS_EXCH_RT AS K33 ON K1.MONTH_ = K33.MONTH
                                        JOIN TDS_TIRS_EXCH_RT AS K34 ON K1.MONTH_ = K34.MONTH
                                        JOIN TDS_TIRS_EXCH_RT AS K35 ON K1.MONTH_ = K35.MONTH
                                        JOIN EDW_PREPROD.dbo.ATT_CLM_TXN AS CLM_TXN ON K0.CLAIM_TRANSACTION = CLM_TXN.BE_ID
                              WHERE     K0.AD_ID = '13870426'
                                        AND K1.START_DATE <= K0.TRANSACTION_DATE
                                        AND K1.END_DATE > K0.TRANSACTION_DATE
                                        AND K2.START_DATE <= GETDATE()
                                        AND K2.END_DATE > GETDATE()
                                        AND K3.START_DATE <= GETDATE()
                                        AND K3.END_DATE > GETDATE()
									    AND K0.CLM_CD NOT LIKE 'L%'
                                --AND K4.START_DATE <= GETDATE()
                                --AND K4.END_DATE > GETDATE()
                                --AND K5.START_DATE <= GETDATE()
                                --AND K5.END_DATE > GETDATE()
                                --AND K6.START_DATE <= GETDATE()
                                --AND K6.END_DATE > GETDATE()
                                --AND K7.START_DATE <= GETDATE()
                                --AND K7.END_DATE > GETDATE()
                                --AND K8.START_DATE <= GETDATE()
                                --AND K8.END_DATE > GETDATE()
                                --AND K9.START_DATE <= GETDATE()
                                --AND K9.END_DATE > GETDATE()
                                --AND K10.START_DATE <= GETDATE()
                                --AND K10.END_DATE > GETDATE()
                                --AND K11.START_DATE <= GETDATE()
                                --AND K11.END_DATE > GETDATE()
                                --AND K12.START_DATE <= GETDATE()
                                --AND K12.END_DATE > GETDATE()
                                --AND K13.START_DATE <= GETDATE()
                                --AND K13.END_DATE > GETDATE()
                                --AND K14.START_DATE <= GETDATE()
                                --AND K14.END_DATE > GETDATE()
                                --AND K15.START_DATE <= GETDATE()
                                --AND K15.END_DATE > GETDATE()
                                --AND K16.START_DATE <= GETDATE()
                                --AND K16.END_DATE > GETDATE()
                                --AND K17.START_DATE <= GETDATE()
                                --AND K17.END_DATE > GETDATE()
                                --AND K18.START_DATE <= GETDATE()
                                --AND K18.END_DATE > GETDATE()
                                --AND K19.START_DATE <= GETDATE()
                                --AND K19.END_DATE > GETDATE()
                                --AND K20.AD_ID = '6207923'
                                --AND K20.EXCHANGE_RATE_TYPE = '6207976'
                                        AND K0.CLAIM_TOTAL_PAID_UOM = K20.STORED_CURRENCY__STORED_
                                --AND K20.DISPLAY_CURRENCY__DISPLAY = 'K99554'
                                --AND K21.AD_ID = '6207923'
                                --AND K21.EXCHANGE_RATE_TYPE = '6207976'
                                        AND K0.CHANGE_IN_TOTAL_INCURRED_UOM = K21.STORED_CURRENCY__STORED_
                                --AND K21.DISPLAY_CURRENCY__DISPLAY = 'K99554'
                                --AND K22.AD_ID = '6207923'
                                --AND K22.EXCHANGE_RATE_TYPE = '6207976'
                                        AND K0.AWAC_EXPENSE_UOM = K22.STORED_CURRENCY__STORED_
                                --AND K22.DISPLAY_CURRENCY__DISPLAY = 'K99554'
                                --AND K23.AD_ID = '6207923'
                                --AND K23.EXCHANGE_RATE_TYPE = '6207976'
                                        AND K0.CHANGE_IN_AC_RESERVE_UOM = K23.STORED_CURRENCY__STORED_
                                --AND K23.DISPLAY_CURRENCY__DISPLAY = 'K99554'
                                --AND K24.AD_ID = '6207923'
                                --AND K24.EXCHANGE_RATE_TYPE = '6207976'
                                        AND K0.CHANGE_IN_LAE_RESERVE_UOM = K24.STORED_CURRENCY__STORED_
                                --AND K24.DISPLAY_CURRENCY__DISPLAY = 'K99554'
                                --AND K25.AD_ID = '6207923'
                                --AND K25.EXCHANGE_RATE_TYPE = '6207976'
                                        AND K0.CHANGE_IN_RESERVE_UOM = K25.STORED_CURRENCY__STORED_
                                --AND K25.DISPLAY_CURRENCY__DISPLAY = 'K99554'
                                --AND K26.AD_ID = '6207923'
                                --AND K26.EXCHANGE_RATE_TYPE = '6207976'
                                        AND K0.CHANGE_IN_RESERVE_FGU_UOM = K26.STORED_CURRENCY__STORED_
                                --AND K26.DISPLAY_CURRENCY__DISPLAY = 'K99554'
                                --AND K27.AD_ID = '6207923'
                                --AND K27.EXCHANGE_RATE_TYPE = '6207976'
                                        AND K0.EXPENSE_AMOUNT_UOM = K27.STORED_CURRENCY__STORED_
                                --AND K27.DISPLAY_CURRENCY__DISPLAY = 'K99554'
                                --AND K28.AD_ID = '6207923'
                                --AND K28.EXCHANGE_RATE_TYPE = '6207976'
                                        AND K0.EXPENSE_FGU_UOM = K28.STORED_CURRENCY__STORED_
                                --AND K28.DISPLAY_CURRENCY__DISPLAY = 'K99554'
                                --AND K29.AD_ID = '6207923'
                                --AND K29.EXCHANGE_RATE_TYPE = '6207976'
                                        AND K0.INDEMNITY_AMOUNT_UOM = K29.STORED_CURRENCY__STORED_
                                --AND K29.DISPLAY_CURRENCY__DISPLAY = 'K99554'
                                --AND K30.AD_ID = '6207923'
                                --AND K30.EXCHANGE_RATE_TYPE = '6207976'
                                        AND K0.INDEMNITY_FGU_UOM = K30.STORED_CURRENCY__STORED_
                                --AND K30.DISPLAY_CURRENCY__DISPLAY = 'K99554'
                                --AND K31.AD_ID = '6207923'
                                --AND K31.EXCHANGE_RATE_TYPE = '6207976'
                                        AND K0.RECOVERY_AMOUNT_UOM = K31.STORED_CURRENCY__STORED_
                                --AND K31.DISPLAY_CURRENCY__DISPLAY = 'K99554'
                                --AND K32.AD_ID = '6207923'
                                --AND K32.EXCHANGE_RATE_TYPE = '6207976'
                                        AND K0.REINSTATEMENT_PREMIUM_UOM = K32.STORED_CURRENCY__STORED_
                                --AND K32.DISPLAY_CURRENCY__DISPLAY = 'K99554'
                                --AND K33.AD_ID = '6207923'
                                --AND K33.EXCHANGE_RATE_TYPE = '6207976'
                                        AND K0.SETTLEMENT_AMOUNT_UOM = K33.STORED_CURRENCY__STORED_
                                --AND K33.DISPLAY_CURRENCY__DISPLAY = 'K99554'
                                --AND K34.AD_ID = '6207923'
                                --AND K34.EXCHANGE_RATE_TYPE = '6207976'
                                        AND K0.TAX_UOM = K34.STORED_CURRENCY__STORED_
                                --AND K34.DISPLAY_CURRENCY__DISPLAY = 'K99554'
                                --AND K35.AD_ID = '6207923'
                                --AND K35.EXCHANGE_RATE_TYPE = '6207976'
                                        AND K0.TIRS_BROKERAGE_UOM = K35.STORED_CURRENCY__STORED_
                                --AND K35.DISPLAY_CURRENCY__DISPLAY = 'K99554'
                                        AND CLM_TXN.START_DATE <= K0.TRANSACTION_DATE
                                        AND CLM_TXN.END_DATE > K0.TRANSACTION_DATE
                              GROUP BY  K0.CLAIM_TRANSACTION ,
                                        K0.CONTRACT_SECTION ,
                                        K0.TIRS_CLAIM_ACCOUNTING_YEA ,
                                        K0.TIRS_CLAIM_DATE_CLOSED_BY ,
                                        K0.TIRS_CLAIM_DISPUTED_DATE_ ,
                                        K2.DAY_CODE ,
                                        K2.PERIOD_OF_TIME ,
                                        K2.PERIOD_OF_TIME_1 ,
                                        K0.TIRS_CLAIM_ENTRY_DATE_DAY ,
                                        K0.TIRS_CLAIM_LAST_MODIFIED_ ,
                                        K0.TIRS_CLAIM_LAST_MODIFIED_1 ,
                                        K0.TIRS_CLAIM_LOSS_DATE_DAY ,
                                        K0.TIRS_CLAIM_PAYMENT_REQUES ,
                                        K0.TIRS_CLAIM_POLICY_PERIOD_ ,
                                        K0.TIRS_CLAIM_POLICY_PERIOD_1 ,
                                        K0.TIRS_CLAIM_REGISTRATION_D ,
                                        K0.TIRS_CLAIM_REPORT_DATE_DA ,
                                        K0.TIRS_CLAIM_SUN_EXPORT_DAT ,
                                        K0.TIRS_ORIG_TIRS_ORIGINAL_C ,
                                        K3.TIRS_ORIG_CURR_CD ,
                                        K0.TRANSACTION_DATE ,
                                        K0.TRANSACTION_REF ,
                                        K0.CLM_CD ,
                                        K4.BE_NAME ,
                                        K5.BE_NAME ,
                                        K6.BE_NAME ,
                                        K7.BE_NAME ,
                                        K8.BE_NAME ,
                                        K9.BE_NAME ,
                                        K10.BE_NAME ,
                                        K11.BE_NAME ,
                                        K12.BE_NAME ,
                                        K13.BE_NAME ,
                                        K14.BE_NAME ,
                                        K15.BE_NAME ,
                                        K16.BE_NAME ,
                                        K17.BE_NAME ,
                                        K18.BE_NAME ,
                                        K19.BE_NAME
                            ) K0
            GROUP BY K0.CLM_TXN_OID ,
                    K0.CNTRCT_SEC_OID ,
                    K0.TIRS_CLM_ACCNT_YR_YEAR__O ,
                    K0.TIRS_CLM_CDNT_CLSD_DT_DAY ,
                    K0.TIRS_CLM_DSP_DT_DAY__OID ,
                    K0.TIRS_CLM_ENTR_DT_DAY_CODE ,
                    K0.TIRS_CLM_ENTR_DT_PERIOD_O ,
                    K0.PERIOD_OF_TIME_2 ,
                    K0.TIRS_CLM_ENTR_DT_DAY__OID ,
                    K0.TIRS_CLM_LAST_MOD_TCH_DT_ ,
                    K0.TIRS_CLM_LAST_MOD_DT_DAY_ ,
                    K0.TIRS_CLM_LOSS_DT_DAY__OID ,
                    K0.TIRS_CLM_PYMNT_REQ_DT_DAY ,
                    K0.TIRS_CLM_PLCY_PRD_FRM_DAY ,
                    K0.TIRS_CLM_PLCY_PRD_TO_DAY_ ,
                    K0.TIRS_CLM_REGT_DT_DAY__OID ,
                    K0.TIRS_CLM_RPRT_DT_DAY__OID ,
                    K0.TIRS_CLM_SUN_EXPRT_DT_DAY ,
                    K0.TIRS_ORIG_CURR_OID ,
                    K0.TIRS_ORIG_TIRS_ORIG_CURR_ ,
                    K0.TRANSACTION_DATE ,
                    K0.TRANSACTION_REFERENCE ,
                    K0.CLM_CD ,
                    K0.AWAC_EXPNS_UNITS ,
                    K0.CHNG_AC_RES_UNITS ,
                    K0.CHNG_LAE_UNITS ,
                    K0.CHNG_RES_UNITS ,
                    K0.CHNG_RES_FGU_UNITS ,
                    K0.EXPNS_AMT_UNITS ,
                    K0.EXPNS_FGU_UNITS ,
                    K0.IDMNT_AMT_UNITS ,
                    K0.IDMNT_FGU_UNITS ,
                    K0.REC_AMT_UNITS ,
                    K0.RINST_PREM_UNITS ,
                    K0.STLMT_AMT_UNITS ,
                    K0.TAX_UNITS ,
                    K0.BRKRG_UNITS ,
                    K0.CHG_TOTAL_INCURRED_UNITS ,
                    K0.CLAIM_TOTAL_PAID_UNITS
OPTION  ( MAXDOP 8 );
  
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
        
		
	
		ALTER DATABASE AW_EDW SET RECOVERY FULL WITH NO_WAIT
                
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
