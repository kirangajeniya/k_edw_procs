-- Database: AW_EDW
-- Schema: legacy
-- Procedure: usp_load_RS_RI_acct



/*
SELECT COUNT(*)
FROM edw_preprod.whsusr.RS_RI_Acct tds
JOIN edw_preprod.dbo.map_contract mce
ON tds.CONTRACT_OID = mce.be_id
--WHERE mce.PLCY_SRC = 'OPENBOX'  -- 29,905
WHERE mce.PLCY_SRC = 'TIRS'  -- 10,700,783
*/
--exec [AW_EDW].[legacy].[usp_load_RS_RI_acct]  -- 8 minutes...

CREATE PROCEDURE [legacy].[usp_load_RS_RI_acct]
AS 

----------------------------------------------------------------------------  
-- Author:    Sikander Hadi
-- Date:   March 05 2013
-- Description:  Loads records into EDW_PREPROD.WHSUSR.RS_RI_Acct
-- TAP 03/05/2013 - Change to truncate table and insert into for RS_RI_Acct
-- RMG 25/09/2023 - Change to only operate on TIRS data as part of OB EDW2 integration

----------------------------------------------------------------------------'  
    

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
     SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_processed_event_id BIGINT ,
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
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

	
    ALTER DATABASE AW_EDW SET RECOVERY BULK_LOGGED WITH NO_WAIT

    ALTER INDEX ALL ON EDW_PREPROD.WHSUSR.RS_RI_Acct DISABLE
	
    BEGIN TRANSACTION 

    SET @vn_error = 0  
    SET @vs_process_name = 'legacy.usp_load_RS_RI_Acct'   
  
    SET @vn_rows_processed = 0  
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP  
  
    SELECT  @vn_max_processed_event_id = max_processed_event_id
    FROM    etl.dbo.etl_controller
    WHERE   process_name = @vs_process_name  


        --TRUNCATE TABLE EDW_PREPROD.WHSUSR.RS_RI_Acct

		DELETE tds
        FROM EDW_PREPROD.WHSUSR.RS_RI_Acct tds
        JOIN edw_preprod.dbo.map_contract mce
        ON tds.CONTRACT_OID = mce.be_id
        WHERE mce.PLCY_SRC = 'TIRS'  -- 10,214,928
		AND mce.END_DATE = '9999-12-31 00:00:00.000'


        INSERT  INTO EDW_PREPROD.WHSUSR.RS_RI_Acct
                ( CONTRACT_OID ,
                  CRTD_TIRS_ACCT_USR_OID ,
                  LST_MOD_TIRS_ACCT_USR_OID ,
                  PERM_TIRS_ACCT_USR_OID ,
                  TIRS_ACCT_DOC_TYP_OID ,
                  TIRS_ACCT_ACCT_FRM_DAY__O ,
                  MONTH_ ,
                  QUARTER ,
                  YEAR_ ,
                  TIRS_ACCT_ACCT_TO_DAY__OI ,
                  MONT_1 ,
                  QUART_1 ,
                  YEA_1 ,
                  TIRS_ACCT_CRTD_DAY__OID ,
                  TIRS_ACCT_DUE_DAY__OID ,
                  TIRS_ACCT_LAST_MOD_DAY__O ,
                  TIRS_ACCT_PMNT_DAY__OID ,
                  TIRS_ACCT_RCV_DAY__OID ,
                  TIRS_ACCT_RGTN_DAY__OID ,
                  TIRS_ORIG_TIRS_ORIG_CURR_ ,
                  TIRS_SETT_TIRS_ORIG_CURR_ ,
                  TRANSACTION_REFERENCE ,
                  TRANSACTION_DATE ,
                  DOCUMENT_NUMBER ,
                  INVOICE_NUMBER ,
                  BYLINE_KEY ,
                  ANUT_RESRV ,
                  ANUT_RESRV_USD ,
                  BEGIN_IBNR ,
                  BEGIN_IBNR_USD ,
                  CASH_LOSS_ADV_AMT ,
                  CASH_LOSS_ADV_AMT_USD ,
                  CASH_LOSS_REFUND ,
                  CASH_LOSS_REFUND_USD ,
                  COM_ACCT_LOSS_REFUND ,
                  COM_ACCT_LOSS_REFUND_USD ,
                  COM_TOT ,
                  COM_TOT_USD ,
                  DAC_ASST ,
                  DAC_ASST_USD ,
                  DEFRD_COMM ,
                  DEFRD_COMM_USD ,
                  DEFRD_RLSD ,
                  DEFRD_RLSD_USD ,
                  DEFRD_WTHLD ,
                  DEFRD_WTHLD_USD ,
                  EARNED_PREM ,
                  EARNED_PREM_USD ,
                  END_IBNR ,
                  END_IBNR_USD ,
                  EXCH_DIFF ,
                  EXCH_DIFF_USD ,
                  FND_HELD_LOSS ,
                  FND_HELD_LOSS_USD ,
                  FND_HELD_PREM ,
                  FND_HELD_PREM_USD ,
                  FND_RLSD_LOSS ,
                  FND_RLSD_LOSS_USD ,
                  FND_RLSD_PREM ,
                  FND_RLSD_PREM_USD ,
                  INTR_FND_GRSS ,
                  INTR_FND_GRSS_USD ,
                  INTR_FND_NET ,
                  INTR_FND_NET_USD ,
                  LOB_TOT ,
                  LOB_TOT_USD ,
                  LOSS_EXP_PAID ,
                  LOSS_EXP_PAID_USD ,
                  LOSS_PAID ,
                  LOSS_PAID_USD ,
                  LOSS_PORT_IN ,
                  LOSS_PORT_IN_USD ,
                  LOSS_PORT_OUT ,
                  LOSS_PORT_OUT_USD ,
                  MATH_RESRV ,
                  MATH_RESRV_USD ,
                  NET_BAL_AMT_ORIG ,
                  NET_BAL_AMT_USD ,
                  NO_CLM_RBT ,
                  NO_CLM_RBT_USD ,
                  OS_LOSS ,
                  OS_LOSS_USD ,
                  OS_LOSS_EXP ,
                  OS_LOSS_EXP_USD ,
                  OTHR_EXPNS ,
                  OTHR_EXPNS_USD ,
                  OVR_COMM ,
                  OVR_COMM_USD ,
                  PREM_PORT_IN ,
                  PREM_PORT_IN_USD ,
                  PREM_PORT_OUT ,
                  PREM_PORT_OUT_USD ,
                  PREM_TAX ,
                  PREM_TAX_USD ,
                  PROFIT_COMM_PAID ,
                  PROFIT_COMM_PAID_USD ,
                  PROV_COMM ,
                  PROV_COMM_USD ,
                  RPRT_IBNR ,
                  RPRT_IBNR_USD ,
                  STLMT_BAL ,
                  STLMT_BAL_USD ,
                  SLDNG_SCL_COMM ,
                  SLDNG_SCL_COMM_USD ,
                  TAX_NON_REFUND ,
                  TAX_NON_REFUND_USD ,
                  TAX_REFUND ,
                  TAX_REFUND_USD ,
                  TIRS_ACCT_BRKRG ,
                  TIRS_ACCT_BRKRG_USD ,
                  COMM ,
                  COMM_USD ,
                  TIRS_LAE ,
                  TIRS_LAE_USD ,
                  ULTMT_PREM ,
                  ULTMT_PREM_USD ,
                  UNERND_PREM ,
                  UNERND_PREM_USD ,
                  UNPD_AMT_ORIG ,
                  UNPD_AMT_USD ,
                  WRTN_PREM ,
                  WRTN_PREM_USD ,
                  ZRCH_CONTG_FND ,
                  ZRCH_CONTG_FND_USD ,
                  ZRCH_IBNR ,
                  ZRCH_IBNR_USD
			    )
                SELECT  K0.CONTRACT_OID AS CONTRACT_OID ,
                        K0.CRTD_TIRS_ACCT_USR_OID AS CRTD_TIRS_ACCT_USR_OID ,
                        K0.LST_MOD_TIRS_ACCT_USR_OID AS LST_MOD_TIRS_ACCT_USR_OID ,
                        K0.PERM_TIRS_ACCT_USR_OID AS PERM_TIRS_ACCT_USR_OID ,
                        K0.TIRS_ACCT_DOC_TYP_OID AS TIRS_ACCT_DOC_TYP_OID ,
                        K0.TIRS_ACCT_ACCT_FRM_DAY__O AS TIRS_ACCT_ACCT_FRM_DAY__O ,
                        K0.MONTH_ AS MONTH_ ,
                        K0.QUARTER AS QUARTER ,
                        K0.YEAR_ AS YEAR_ ,
                        K0.TIRS_ACCT_ACCT_TO_DAY__OI AS TIRS_ACCT_ACCT_TO_DAY__OI ,
                        K0.MONT_1 AS MONT_1 ,
                        K0.QUART_1 AS QUART_1 ,
                        K0.YEA_1 AS YEA_1 ,
                        K0.TIRS_ACCT_CRTD_DAY__OID AS TIRS_ACCT_CRTD_DAY__OID ,
                        K0.TIRS_ACCT_DUE_DAY__OID AS TIRS_ACCT_DUE_DAY__OID ,
                        K0.TIRS_ACCT_LAST_MOD_DAY__O AS TIRS_ACCT_LAST_MOD_DAY__O ,
                        K0.TIRS_ACCT_PMNT_DAY__OID AS TIRS_ACCT_PMNT_DAY__OID ,
                        K0.TIRS_ACCT_RCV_DAY__OID AS TIRS_ACCT_RCV_DAY__OID ,
                        K0.TIRS_ACCT_RGTN_DAY__OID AS TIRS_ACCT_RGTN_DAY__OID ,
                        K0.TIRS_ORIG_TIRS_ORIG_CURR_ AS TIRS_ORIG_TIRS_ORIG_CURR_ ,
                        K0.TIRS_SETT_TIRS_ORIG_CURR_ AS TIRS_SETT_TIRS_ORIG_CURR_ ,
                        K0.TRANSACTION_REFERENCE AS TRANSACTION_REFERENCE ,
                        K0.TRANSACTION_DATE AS TRANSACTION_DATE ,
                        K0.DOCUMENT_NUMBER AS DOCUMENT_NUMBER ,
                        K0.INVOICE_NUMBER AS INVOICE_NUMBER ,
                        K0.BYLINE_KEY AS BYLINE_KEY ,
                        SUM(K0.ANUT_RESRV) AS ANUT_RESRV ,
                        SUM(K0.ANUT_RESRV_USD) AS ANUT_RESRV_USD ,
                        SUM(K0.BEGIN_IBNR) AS BEGIN_IBNR ,
                        SUM(K0.BEGIN_IBNR_USD) AS BEGIN_IBNR_USD ,
                        SUM(K0.CASH_LOSS_ADV_AMT) AS CASH_LOSS_ADV_AMT ,
                        SUM(K0.CASH_LOSS_ADV_AMT_USD) AS CASH_LOSS_ADV_AMT_USD ,
                        SUM(K0.CASH_LOSS_REFUND) AS CASH_LOSS_REFUND ,
                        SUM(K0.CASH_LOSS_REFUND_USD) AS CASH_LOSS_REFUND_USD ,
                        SUM(K0.COM_ACCT_LOSS_REFUND) AS COM_ACCT_LOSS_REFUND ,
                        SUM(K0.COM_ACCT_LOSS_REFUND_USD) AS COM_ACCT_LOSS_REFUND_USD ,
                        SUM(K0.COM_TOT) AS COM_TOT ,
                        SUM(K0.COM_TOT_USD) AS COM_TOT_USD ,
                        SUM(K0.DAC_ASST) AS DAC_ASST ,
                        SUM(K0.DAC_ASST_USD) AS DAC_ASST_USD ,
                        SUM(K0.DEFRD_COMM) AS DEFRD_COMM ,
                        SUM(K0.DEFRD_COMM_USD) AS DEFRD_COMM_USD ,
                        SUM(K0.DEFRD_RLSD) AS DEFRD_RLSD ,
                        SUM(K0.DEFRD_RLSD_USD) AS DEFRD_RLSD_USD ,
                        SUM(K0.DEFRD_WTHLD) AS DEFRD_WTHLD ,
                        SUM(K0.DEFRD_WTHLD_USD) AS DEFRD_WTHLD_USD ,
                        SUM(K0.EARNED_PREM) AS EARNED_PREM ,
                        SUM(K0.EARNED_PREM_USD) AS EARNED_PREM_USD ,
                        SUM(K0.END_IBNR) AS END_IBNR ,
                        SUM(K0.END_IBNR_USD) AS END_IBNR_USD ,
                        SUM(K0.EXCH_DIFF) AS EXCH_DIFF ,
                        SUM(K0.EXCH_DIFF_USD) AS EXCH_DIFF_USD ,
                        SUM(K0.FND_HELD_LOSS) AS FND_HELD_LOSS ,
                        SUM(K0.FND_HELD_LOSS_USD) AS FND_HELD_LOSS_USD ,
                        SUM(K0.FND_HELD_PREM) AS FND_HELD_PREM ,
                        SUM(K0.FND_HELD_PREM_USD) AS FND_HELD_PREM_USD ,
                        SUM(K0.FND_RLSD_LOSS) AS FND_RLSD_LOSS ,
                        SUM(K0.FND_RLSD_LOSS_USD) AS FND_RLSD_LOSS_USD ,
                        SUM(K0.FND_RLSD_PREM) AS FND_RLSD_PREM ,
                        SUM(K0.FND_RLSD_PREM_USD) AS FND_RLSD_PREM_USD ,
                        SUM(K0.INTR_FND_GRSS) AS INTR_FND_GRSS ,
                        SUM(K0.INTR_FND_GRSS_USD) AS INTR_FND_GRSS_USD ,
                        SUM(K0.INTR_FND_NET) AS INTR_FND_NET ,
                        SUM(K0.INTR_FND_NET_USD) AS INTR_FND_NET_USD ,
                        SUM(K0.LOB_TOT) AS LOB_TOT ,
                        SUM(K0.LOB_TOT_USD) AS LOB_TOT_USD ,
                        SUM(K0.LOSS_EXP_PAID) AS LOSS_EXP_PAID ,
                        SUM(K0.LOSS_EXP_PAID_USD) AS LOSS_EXP_PAID_USD ,
                        SUM(K0.LOSS_PAID) AS LOSS_PAID ,
                        SUM(K0.LOSS_PAID_USD) AS LOSS_PAID_USD ,
                        SUM(K0.LOSS_PORT_IN) AS LOSS_PORT_IN ,
                        SUM(K0.LOSS_PORT_IN_USD) AS LOSS_PORT_IN_USD ,
                        SUM(K0.LOSS_PORT_OUT) AS LOSS_PORT_OUT ,
                        SUM(K0.LOSS_PORT_OUT_USD) AS LOSS_PORT_OUT_USD ,
                        SUM(K0.MATH_RESRV) AS MATH_RESRV ,
                        SUM(K0.MATH_RESRV_USD) AS MATH_RESRV_USD ,
                        SUM(K0.NET_BAL_AMT_ORIG) AS NET_BAL_AMT_ORIG ,
                        SUM(K0.NET_BAL_AMT_USD) AS NET_BAL_AMT_USD ,
                        SUM(K0.NO_CLM_RBT) AS NO_CLM_RBT ,
                        SUM(K0.NO_CLM_RBT_USD) AS NO_CLM_RBT_USD ,
                        SUM(K0.OS_LOSS) AS OS_LOSS ,
                        SUM(K0.OS_LOSS_USD) AS OS_LOSS_USD ,
                        SUM(K0.OS_LOSS_EXP) AS OS_LOSS_EXP ,
                        SUM(K0.OS_LOSS_EXP_USD) AS OS_LOSS_EXP_USD ,
                        SUM(K0.OTHR_EXPNS) AS OTHR_EXPNS ,
                        SUM(K0.OTHR_EXPNS_USD) AS OTHR_EXPNS_USD ,
                        SUM(K0.OVR_COMM) AS OVR_COMM ,
                        SUM(K0.OVR_COMM_USD) AS OVR_COMM_USD ,
                        SUM(K0.PREM_PORT_IN) AS PREM_PORT_IN ,
                        SUM(K0.PREM_PORT_IN_USD) AS PREM_PORT_IN_USD ,
                        SUM(K0.PREM_PORT_OUT) AS PREM_PORT_OUT ,
                        SUM(K0.PREM_PORT_OUT_USD) AS PREM_PORT_OUT_USD ,
                        SUM(K0.PREM_TAX) AS PREM_TAX ,
                        SUM(K0.PREM_TAX_USD) AS PREM_TAX_USD ,
                        SUM(K0.PROFIT_COMM_PAID) AS PROFIT_COMM_PAID ,
                        SUM(K0.PROFIT_COMM_PAID_USD) AS PROFIT_COMM_PAID_USD ,
                        SUM(K0.PROV_COMM) AS PROV_COMM ,
                        SUM(K0.PROV_COMM_USD) AS PROV_COMM_USD ,
                        SUM(K0.RPRT_IBNR) AS RPRT_IBNR ,
                        SUM(K0.RPRT_IBNR_USD) AS RPRT_IBNR_USD ,
                        SUM(K0.STLMT_BAL) AS STLMT_BAL ,
                        SUM(K0.STLMT_BAL_USD) AS STLMT_BAL_USD ,
                        SUM(K0.SLDNG_SCL_COMM) AS SLDNG_SCL_COMM ,
                        SUM(K0.SLDNG_SCL_COMM_USD) AS SLDNG_SCL_COMM_USD ,
                        SUM(K0.TAX_NON_REFUND) AS TAX_NON_REFUND ,
                        SUM(K0.TAX_NON_REFUND_USD) AS TAX_NON_REFUND_USD ,
                        SUM(K0.TAX_REFUND) AS TAX_REFUND ,
                        SUM(K0.TAX_REFUND_USD) AS TAX_REFUND_USD ,
                        SUM(K0.TIRS_ACCT_BRKRG) AS TIRS_ACCT_BRKRG ,
                        SUM(K0.TIRS_ACCT_BRKRG_USD) AS TIRS_ACCT_BRKRG_USD ,
                        SUM(K0.COMM) AS COMM ,
                        SUM(K0.COMM_USD) AS COMM_USD ,
                        SUM(K0.TIRS_LAE) AS TIRS_LAE ,
                        SUM(K0.TIRS_LAE_USD) AS TIRS_LAE_USD ,
                        SUM(K0.ULTMT_PREM) AS ULTMT_PREM ,
                        SUM(K0.ULTMT_PREM_USD) AS ULTMT_PREM_USD ,
                        SUM(K0.UNERND_PREM) AS UNERND_PREM ,
                        SUM(K0.UNERND_PREM_USD) AS UNERND_PREM_USD ,
                        SUM(K0.UNPD_AMT_ORIG) AS UNPD_AMT_ORIG ,
                        SUM(K0.UNPD_AMT_USD) AS UNPD_AMT_USD ,
                        SUM(K0.WRTN_PREM) AS WRTN_PREM ,
                        SUM(K0.WRTN_PREM_USD) AS WRTN_PREM_USD ,
                        SUM(K0.ZRCH_CONTG_FND) AS ZRCH_CONTG_FND ,
                        SUM(K0.ZRCH_CONTG_FND_USD) AS ZRCH_CONTG_FND_USD ,
                        SUM(K0.ZRCH_IBNR) AS ZRCH_IBNR ,
                        SUM(K0.ZRCH_IBNR_USD) AS ZRCH_IBNR_USD
                FROM    ( SELECT    K0.CONTRACT AS CONTRACT_OID ,
                                    K0.CREATED_TIRS_ACCOUNT_USER AS CRTD_TIRS_ACCT_USR_OID ,
                                    K0.LAST_MODIFIED_TIRS_ACCOUN1 AS LST_MOD_TIRS_ACCT_USR_OID ,
                                    K0.PERMANENT_TIRS_ACCOUNT_US AS PERM_TIRS_ACCT_USR_OID ,
                                    K0.TIRS_ACCOUNT_DOCUMENT_TYP AS TIRS_ACCT_DOC_TYP_OID ,
                                    K1.DAY_ AS TIRS_ACCT_ACCT_FRM_DAY__O ,
                                    K1.MONTH__NAME AS MONTH_ ,
                                    K1.QUARTER_NAME AS QUARTER ,
                                    K1.YEAR__NAME AS YEAR_ ,
                                    K2.DAY_ AS TIRS_ACCT_ACCT_TO_DAY__OI ,
                                    K2.MONTH__NAME AS MONT_1 ,
                                    K2.QUARTER_NAME AS QUART_1 ,
                                    K2.YEAR__NAME AS YEA_1 ,
                                    K0.TIRS_ACCT_CREATED_DAY AS TIRS_ACCT_CRTD_DAY__OID ,
                                    K0.TIRS_ACCT_DUE_DAY AS TIRS_ACCT_DUE_DAY__OID ,
                                    K0.TIRS_ACCT_LAST_MODIFIED_D AS TIRS_ACCT_LAST_MOD_DAY__O ,
                                    K0.TIRS_ACCT_PERMANENT_DAY AS TIRS_ACCT_PMNT_DAY__OID ,
                                    K0.TIRS_ACCT_RECEIVE_DAY AS TIRS_ACCT_RCV_DAY__OID ,
                                    K0.TIRS_ACCT_REGISTRATION_DA AS TIRS_ACCT_RGTN_DAY__OID ,
                                    K0.TIRS_ORIG_TIRS_ORIGINAL_C AS TIRS_ORIG_TIRS_ORIG_CURR_ ,
                                    K0.TIRS_SETT_TIRS_ORIGINAL_C1 AS TIRS_SETT_TIRS_ORIG_CURR_ ,
                                    K0.TRANSACTION_REF AS TRANSACTION_REFERENCE ,
                                    K0.TRANSACTION_DATE AS TRANSACTION_DATE ,
                                    K0.DOCUMENT_NUMBER AS DOCUMENT_NUMBER ,
                                    K0.INVOICE_NUMBER AS INVOICE_NUMBER ,
                                    K0.BYLINE_KEY AS BYLINE_KEY ,
                                    SUM(K0.ANNUTITIES_RESERVE) AS ANUT_RESRV ,
                                    SUM(K0.ANNUTITIES_RESERVE__USD_) AS ANUT_RESRV_USD ,
                                    SUM(K0.BEGIN_IBNR) AS BEGIN_IBNR ,
                                    SUM(K0.BEGIN_IBNR__USD_) AS BEGIN_IBNR_USD ,
                                    SUM(K0.CASH_LOSS_ADVANCE_AMOUNT) AS CASH_LOSS_ADV_AMT ,
                                    SUM(K0.CASH_LOSS_ADVANCE_AMOUNT_) AS CASH_LOSS_ADV_AMT_USD ,
                                    SUM(K0.CASH_LOSS_REFUND) AS CASH_LOSS_REFUND ,
                                    SUM(K0.CASH_LOSS_REFUND__USD_) AS CASH_LOSS_REFUND_USD ,
                                    SUM(K0.COMMON_ACCT_LOSS_REFUND) AS COM_ACCT_LOSS_REFUND ,
                                    SUM(K0.COMMON_ACCT_LOSS_REFUND__) AS COM_ACCT_LOSS_REFUND_USD ,
                                    SUM(K0.COMPUTED_TOTAL) AS COM_TOT ,
                                    SUM(K0.COMPUTED_TOTAL__USD_) AS COM_TOT_USD ,
                                    SUM(K0.DAC_ASSETS) AS DAC_ASST ,
                                    SUM(K0.DAC_ASSETS__USD_) AS DAC_ASST_USD ,
                                    SUM(K0.DEFERRED_COMMISSION) AS DEFRD_COMM ,
                                    SUM(K0.DEFERRED_COMMISSION__USD_) AS DEFRD_COMM_USD ,
                                    SUM(K0.DEFERRED_RELEASED) AS DEFRD_RLSD ,
                                    SUM(K0.DEFERRED_RELEASED__USD_) AS DEFRD_RLSD_USD ,
                                    SUM(K0.DEFERRED_WITHHELD) AS DEFRD_WTHLD ,
                                    SUM(K0.DEFERRED_WITHHELD__USD_) AS DEFRD_WTHLD_USD ,
                                    SUM(K0.EARNED_PREMIUM) AS EARNED_PREM ,
                                    SUM(K0.EARNED_PREMIUM__USD_) AS EARNED_PREM_USD ,
                                    SUM(K0.END_IBNR) AS END_IBNR ,
                                    SUM(K0.END_IBNR__USD_) AS END_IBNR_USD ,
                                    SUM(K0.EXCHANGE_DIFFERENCE) AS EXCH_DIFF ,
                                    SUM(K0.EXCHANGE_DIFFERENCE__USD_) AS EXCH_DIFF_USD ,
                                    SUM(K0.FUND_HELD_LOSS) AS FND_HELD_LOSS ,
                                    SUM(K0.FUND_HELD_LOSS__USD_) AS FND_HELD_LOSS_USD ,
                                    SUM(K0.FUNDS_HELD_PREMIUM) AS FND_HELD_PREM ,
                                    SUM(K0.FUNDS_HELD_PREMIUM__USD_) AS FND_HELD_PREM_USD ,
                                    SUM(K0.FUNDS_RELEASED_LOSS) AS FND_RLSD_LOSS ,
                                    SUM(K0.FUNDS_RELEASED_LOSS__USD_) AS FND_RLSD_LOSS_USD ,
                                    SUM(K0.FUNDS_RELEASED_PREMIUM) AS FND_RLSD_PREM ,
                                    SUM(K0.FUNDS_RELEASED_PREMIUM__U) AS FND_RLSD_PREM_USD ,
                                    SUM(K0.INTEREST_ON_FUNDS_GROSS) AS INTR_FND_GRSS ,
                                    SUM(K0.INTEREST_ON_FUNDS_GROSS__) AS INTR_FND_GRSS_USD ,
                                    SUM(K0.INTEREST_ON_FUNDS_NET) AS INTR_FND_NET ,
                                    SUM(K0.INTEREST_ON_FUNDS_NET__US) AS INTR_FND_NET_USD ,
                                    SUM(K0.LINE_OF_BUSINESS_TOTAL) AS LOB_TOT ,
                                    SUM(K0.LINE_OF_BUSINESS_TOTAL__U) AS LOB_TOT_USD ,
                                    SUM(K0.LOSS_EXPENSE_PAID) AS LOSS_EXP_PAID ,
                                    SUM(K0.LOSS_EXPENSE_PAID__USD_) AS LOSS_EXP_PAID_USD ,
                                    SUM(K0.LOSS_PAID) AS LOSS_PAID ,
                                    SUM(K0.LOSS_PAID__USD_) AS LOSS_PAID_USD ,
                                    SUM(K0.LOSS_PORTFOLIO_IN) AS LOSS_PORT_IN ,
                                    SUM(K0.LOSS_PORTFOLIO_IN__USD_) AS LOSS_PORT_IN_USD ,
                                    SUM(K0.LOSS_PORTFOLIO_OUT) AS LOSS_PORT_OUT ,
                                    SUM(K0.LOSS_PORTFOLIO_OUT__USD_) AS LOSS_PORT_OUT_USD ,
                                    SUM(K0.MATH_RESERVE) AS MATH_RESRV ,
                                    SUM(K0.MATH_RESERVE__USD_) AS MATH_RESRV_USD ,
                                    SUM(K0.NET_BALANCE_AMOUNT__ORIGI) AS NET_BAL_AMT_ORIG ,
                                    SUM(K0.NET_BALANCE_AMOUNT__USD_) AS NET_BAL_AMT_USD ,
                                    SUM(K0.NO_CLAIMS_REBATE) AS NO_CLM_RBT ,
                                    SUM(K0.NO_CLAIMS_REBATE__USD_) AS NO_CLM_RBT_USD ,
                                    SUM(K0.O_S_LOSS) AS OS_LOSS ,
                                    SUM(K0.O_S_LOSS__USD_) AS OS_LOSS_USD ,
                                    SUM(K0.O_S_LOSS_EXPENSE) AS OS_LOSS_EXP ,
                                    SUM(K0.O_S_LOSS_EXPENSE__USD_) AS OS_LOSS_EXP_USD ,
                                    SUM(K0.OTHER_EXPENSES) AS OTHR_EXPNS ,
                                    SUM(K0.OTHER_EXPENSES__USD_) AS OTHR_EXPNS_USD ,
                                    SUM(K0.OVERIDER_COMMISSION) AS OVR_COMM ,
                                    SUM(K0.OVERIDER_COMMISSION__USD_) AS OVR_COMM_USD ,
                                    SUM(K0.PREMIUM_PORTFOLIO_IN) AS PREM_PORT_IN ,
                                    SUM(K0.PREMIUM_PORTFOLIO_IN__USD) AS PREM_PORT_IN_USD ,
                                    SUM(K0.PREMIUM_PORTFOLIO_OUT) AS PREM_PORT_OUT ,
                                    SUM(K0.PREMIUM_PORTFOLIO_OUT__US) AS PREM_PORT_OUT_USD ,
                                    SUM(K0.PREMIUM_TAX) AS PREM_TAX ,
                                    SUM(K0.PREMIUM_TAX__USD_) AS PREM_TAX_USD ,
                                    SUM(K0.PROFIT_COMMISSION_PAID) AS PROFIT_COMM_PAID ,
                                    SUM(K0.PROFIT_COMMISSION_PAID__U) AS PROFIT_COMM_PAID_USD ,
                                    SUM(K0.PROVISIONAL_COMMISSION) AS PROV_COMM ,
                                    SUM(K0.PROVISIONAL_COMMISSION__U) AS PROV_COMM_USD ,
                                    SUM(K0.REPORTED_IBNR) AS RPRT_IBNR ,
                                    SUM(K0.REPORTED_IBNR__USD_) AS RPRT_IBNR_USD ,
                                    SUM(K0.SETTLEMENT_BALANCE) AS STLMT_BAL ,
                                    SUM(K0.SETTLEMENT_BALANCE__USD_) AS STLMT_BAL_USD ,
                                    SUM(K0.SLIDING_SCALE_COMMISSION) AS SLDNG_SCL_COMM ,
                                    SUM(K0.SLIDING_SCALE_COMMISSION_) AS SLDNG_SCL_COMM_USD ,
                                    SUM(K0.TAX_NON_REFUNDABLE) AS TAX_NON_REFUND ,
                                    SUM(K0.TAX_NON_REFUNDABLE__USD_) AS TAX_NON_REFUND_USD ,
                                    SUM(K0.TAX_REFUNDABLE) AS TAX_REFUND ,
                                    SUM(K0.TAX_REFUNDABLE__USD_) AS TAX_REFUND_USD ,
                                    SUM(K0.TIRS_ACCT_BROKERAGE) AS TIRS_ACCT_BRKRG ,
                                    SUM(K0.TIRS_ACCT_BROKERAGE__USD_) AS TIRS_ACCT_BRKRG_USD ,
                                    SUM(K0.TIRS_COMMISSION) AS COMM ,
                                    SUM(K0.TIRS_COMMISSION__USD_) AS COMM_USD ,
                                    SUM(K0.TIRS_LAE) AS TIRS_LAE ,
                                    SUM(K0.TIRS_LAE__USD_) AS TIRS_LAE_USD ,
                                    SUM(K0.ULTIMATE_PREMIUM) AS ULTMT_PREM ,
                                    SUM(K0.ULTIMATE_PREMIUM__USD_) AS ULTMT_PREM_USD ,
                                    SUM(K0.UNEARNED_PREMIUM) AS UNERND_PREM ,
                                    SUM(K0.UNEARNED_PREMIUM__USD_) AS UNERND_PREM_USD ,
                                    SUM(K0.UNPAID_AMOUNT__ORIGINAL_) AS UNPD_AMT_ORIG ,
                                    SUM(K0.UNPAID_AMOUNT__USD_) AS UNPD_AMT_USD ,
                                    SUM(K0.WRITTEN_PREMIUM) AS WRTN_PREM ,
                                    SUM(K0.WRITTENPREMIUM__USD_) AS WRTN_PREM_USD ,
                                    SUM(K0.ZURICH_CONTINGENCY_FUND) AS ZRCH_CONTG_FND ,
                                    SUM(K0.ZURICH_CONTINGENCY_FUND__) AS ZRCH_CONTG_FND_USD ,
                                    SUM(K0.ZURICH_IBNR) AS ZRCH_IBNR ,
                                    SUM(K0.ZURICH_IBNR__USD_) AS ZRCH_IBNR_USD
                          FROM      EDW_PREPROD.dbo.TDS_RI_ACCT AS K0
                                    JOIN EDW_PREPROD.dbo.MAP_TIME AS K1 ON K0.TIRS_ACCT_ACCT_FROM_DAY = K1.BE_ID
                                    JOIN EDW_PREPROD.dbo.MAP_TIME AS K2 ON K0.TIRS_ACCT_ACCT_TO_DAY = K2.BE_ID
									JOIN edw_preprod.dbo.map_contract mce ON K0.CONTRACT = mce.be_id
									AND mce.END_DATE = '9999-12-31 00:00:00.000'
                          WHERE     K0.AD_ID = '19542011'
                                    AND K1.START_DATE <= GETDATE()
                                    AND K1.END_DATE > GETDATE()
                                    AND K2.START_DATE <= GETDATE()
                                    AND K2.END_DATE > GETDATE()
									AND mce.PLCY_SRC = 'TIRS'
                          GROUP BY  K0.CONTRACT ,
                                    K0.CREATED_TIRS_ACCOUNT_USER ,
                                    K0.LAST_MODIFIED_TIRS_ACCOUN1 ,
                                    K0.PERMANENT_TIRS_ACCOUNT_US ,
                                    K0.TIRS_ACCOUNT_DOCUMENT_TYP ,
                                    K1.DAY_ ,
                                    K1.MONTH__NAME ,
                                    K1.QUARTER_NAME ,
                                    K1.YEAR__NAME ,
                                    K2.DAY_ ,
                                    K2.MONTH__NAME ,
                                    K2.QUARTER_NAME ,
                                    K2.YEAR__NAME ,
                                    K0.TIRS_ACCT_CREATED_DAY ,
                                    K0.TIRS_ACCT_DUE_DAY ,
                                    K0.TIRS_ACCT_LAST_MODIFIED_D ,
                                    K0.TIRS_ACCT_PERMANENT_DAY ,
                                    K0.TIRS_ACCT_RECEIVE_DAY ,
                                    K0.TIRS_ACCT_REGISTRATION_DA ,
                                    K0.TIRS_ORIG_TIRS_ORIGINAL_C ,
                                    K0.TIRS_SETT_TIRS_ORIGINAL_C1 ,
                                    K0.TRANSACTION_REF ,
                                    K0.TRANSACTION_DATE ,
                                    K0.DOCUMENT_NUMBER ,
                                    K0.INVOICE_NUMBER ,
                                    K0.BYLINE_KEY
                        ) K0
                GROUP BY K0.CONTRACT_OID ,
                        K0.CRTD_TIRS_ACCT_USR_OID ,
                        K0.LST_MOD_TIRS_ACCT_USR_OID ,
                        K0.PERM_TIRS_ACCT_USR_OID ,
                        K0.TIRS_ACCT_DOC_TYP_OID ,
                        K0.TIRS_ACCT_ACCT_FRM_DAY__O ,
                        K0.MONTH_ ,
                        K0.QUARTER ,
                        K0.YEAR_ ,
                        K0.TIRS_ACCT_ACCT_TO_DAY__OI ,
                        K0.MONT_1 ,
                        K0.QUART_1 ,
                        K0.YEA_1 ,
                        K0.TIRS_ACCT_CRTD_DAY__OID ,
                        K0.TIRS_ACCT_DUE_DAY__OID ,
                        K0.TIRS_ACCT_LAST_MOD_DAY__O ,
                        K0.TIRS_ACCT_PMNT_DAY__OID ,
                        K0.TIRS_ACCT_RCV_DAY__OID ,
                        K0.TIRS_ACCT_RGTN_DAY__OID ,
                        K0.TIRS_ORIG_TIRS_ORIG_CURR_ ,
                        K0.TIRS_SETT_TIRS_ORIG_CURR_ ,
                        K0.TRANSACTION_REFERENCE ,
                        K0.TRANSACTION_DATE ,
                        K0.DOCUMENT_NUMBER ,
                        K0.INVOICE_NUMBER ,
                        K0.BYLINE_KEY
        OPTION  ( MAXDOP 8 );

  -- Temporary Fix for TIRS Ceded Transactions on Assumed Contracts

        SELECT  DISTINCT
                CONVERT(VARCHAR(10), ISNULL(ad.doc_key, ad.doc_no)) COLLATE Latin1_General_CI_AI DocNumber
        INTO    #AssumedContracts
        FROM    SRC_TIRS_DB.dbo.acct_doc ad
                INNER JOIN SRC_TIRS_DB.dbo.trty_master tm ON tm.trty_key = ad.trty_key
                INNER JOIN SRC_TIRS_DB.dbo.xrf_rpt_ofc ro ON ro.rpt_ofc_cd = tm.rpt_ofc_cd
                INNER JOIN SRC_TIRS_DB.dbo.xrf_doc_type dt ON dt.doc_type_cd = ad.doc_type_cd
                INNER JOIN SRC_TIRS_DB.dbo.acct_byline ab ON ab.doc_key = ad.doc_key
                INNER JOIN SRC_TIRS_DB.dbo.xrf_lob_cds lob ON lob.lob_cd = ab.pr_cls_cd
        WHERE   ad.assumed_ceded_flg = 'C';  -- ceded transactions

        UPDATE  rs
        SET     ANUT_RESRV = 0 ,
                ANUT_RESRV_USD = 0 ,
                BEGIN_IBNR = 0 ,
                BEGIN_IBNR_USD = 0 ,
                CASH_LOSS_ADV_AMT = 0 ,
                CASH_LOSS_ADV_AMT_USD = 0 ,
                CASH_LOSS_REFUND = 0 ,
                CASH_LOSS_REFUND_USD = 0 ,
                COM_ACCT_LOSS_REFUND = 0 ,
                COM_ACCT_LOSS_REFUND_USD = 0 ,
                COM_TOT = 0 ,
                COM_TOT_USD = 0 ,
                DAC_ASST = 0 ,
                DAC_ASST_USD = 0 ,
                DEFRD_COMM = 0 ,
                DEFRD_COMM_USD = 0 ,
                DEFRD_RLSD = 0 ,
                DEFRD_RLSD_USD = 0 ,
                DEFRD_WTHLD = 0 ,
                DEFRD_WTHLD_USD = 0 ,
                EARNED_PREM = 0 ,
                EARNED_PREM_USD = 0 ,
                END_IBNR = 0 ,
                END_IBNR_USD = 0 ,
                EXCH_DIFF = 0 ,
                EXCH_DIFF_USD = 0 ,
                FND_HELD_LOSS = 0 ,
                FND_HELD_LOSS_USD = 0 ,
                FND_HELD_PREM = 0 ,
                FND_HELD_PREM_USD = 0 ,
                FND_RLSD_LOSS = 0 ,
                FND_RLSD_LOSS_USD = 0 ,
                FND_RLSD_PREM = 0 ,
                FND_RLSD_PREM_USD = 0 ,
                INTR_FND_GRSS = 0 ,
                INTR_FND_GRSS_USD = 0 ,
                INTR_FND_NET = 0 ,
                INTR_FND_NET_USD = 0 ,
                LOB_TOT = 0 ,
                LOB_TOT_USD = 0 ,
                LOSS_EXP_PAID = 0 ,
                LOSS_EXP_PAID_USD = 0 ,
                LOSS_PAID = 0 ,
                LOSS_PAID_USD = 0 ,
                LOSS_PORT_IN = 0 ,
                LOSS_PORT_IN_USD = 0 ,
                LOSS_PORT_OUT = 0 ,
                LOSS_PORT_OUT_USD = 0 ,
                MATH_RESRV = 0 ,
                MATH_RESRV_USD = 0 ,
                NET_BAL_AMT_ORIG = 0 ,
                NET_BAL_AMT_USD = 0 ,
                NO_CLM_RBT = 0 ,
                NO_CLM_RBT_USD = 0 ,
                OS_LOSS = 0 ,
                OS_LOSS_USD = 0 ,
                OS_LOSS_EXP = 0 ,
                OS_LOSS_EXP_USD = 0 ,
                OTHR_EXPNS = 0 ,
                OTHR_EXPNS_USD = 0 ,
                OVR_COMM = 0 ,
                OVR_COMM_USD = 0 ,
                PREM_PORT_IN = 0 ,
                PREM_PORT_IN_USD = 0 ,
                PREM_PORT_OUT = 0 ,
                PREM_PORT_OUT_USD = 0 ,
                PREM_TAX = 0 ,
                PREM_TAX_USD = 0 ,
                PROFIT_COMM_PAID = 0 ,
                PROFIT_COMM_PAID_USD = 0 ,
                PROV_COMM = 0 ,
                PROV_COMM_USD = 0 ,
                RPRT_IBNR = 0 ,
                RPRT_IBNR_USD = 0 ,
                STLMT_BAL = 0 ,
                STLMT_BAL_USD = 0 ,
                SLDNG_SCL_COMM = 0 ,
                SLDNG_SCL_COMM_USD = 0 ,
                TAX_NON_REFUND = 0 ,
                TAX_NON_REFUND_USD = 0 ,
                TAX_REFUND = 0 ,
                TAX_REFUND_USD = 0 ,
                TIRS_ACCT_BRKRG = 0 ,
                TIRS_ACCT_BRKRG_USD = 0 ,
                COMM = 0 ,
                COMM_USD = 0 ,
                TIRS_LAE = 0 ,
                TIRS_LAE_USD = 0 ,
                ULTMT_PREM = 0 ,
                ULTMT_PREM_USD = 0 ,
                UNERND_PREM = 0 ,
                UNERND_PREM_USD = 0 ,
                UNPD_AMT_ORIG = 0 ,
                UNPD_AMT_USD = 0 ,
                WRTN_PREM = 0 ,
                WRTN_PREM_USD = 0 ,
                ZRCH_CONTG_FND = 0 ,
                ZRCH_CONTG_FND_USD = 0 ,
                ZRCH_IBNR = 0 ,
                ZRCH_IBNR_USD = 0
        FROM    EDW_PREPROD.WHSUSR.RS_RI_ACCT rs
                INNER JOIN #AssumedContracts tt ON tt.DocNumber = rs.DOCUMENT_NUMBER;

			-- tirs issue - moved from src_drw_db.SSIS.usp_DRW_Post_Build_RS_DIRECT_ACCOUNT (which is no longer called anywhere) to here as part of ECU-24

			UPDATE  EDW_PREPROD.WHSUSR.RS_RI_ACCT
			SET     CONTRACT_OID = '116254010'
			WHERE   CONTRACT_OID IN ( '115658667' )
  
  -- Temporary Fix for TIRS Ceded Transactions on Assumed Contracts
		
        SELECT  DISTINCT
                CONVERT(VARCHAR(10), ISNULL(ad.doc_key, ad.doc_no)) COLLATE Latin1_General_CI_AI DocNumber
        INTO    #Assumed2Contracts
        FROM    SRC_TIRS_DB.dbo.acct_doc ad
                INNER JOIN SRC_TIRS_DB.dbo.trty_master tm ON tm.trty_key = ad.trty_key
                INNER JOIN SRC_TIRS_DB.dbo.xrf_rpt_ofc ro ON ro.rpt_ofc_cd = tm.rpt_ofc_cd
                INNER JOIN SRC_TIRS_DB.dbo.xrf_doc_type dt ON dt.doc_type_cd = ad.doc_type_cd
                INNER JOIN SRC_TIRS_DB.dbo.acct_byline ab ON ab.doc_key = ad.doc_key
                INNER JOIN SRC_TIRS_DB.dbo.xrf_lob_cds lob ON lob.lob_cd = ab.pr_cls_cd
        WHERE   ad.assumed_ceded_flg = 'C';  -- ceded transactions

        UPDATE  rs
        SET     ANUT_RESRV = 0 ,
                ANUT_RESRV_USD = 0 ,
                BEGIN_IBNR = 0 ,
                BEGIN_IBNR_USD = 0 ,
                CASH_LOSS_ADV_AMT = 0 ,
                CASH_LOSS_ADV_AMT_USD = 0 ,
                CASH_LOSS_REFUND = 0 ,
                CASH_LOSS_REFUND_USD = 0 ,
                COM_ACCT_LOSS_REFUND = 0 ,
                COM_ACCT_LOSS_REFUND_USD = 0 ,
                COM_TOT = 0 ,
                COM_TOT_USD = 0 ,
                DAC_ASST = 0 ,
                DAC_ASST_USD = 0 ,
                DEFRD_COMM = 0 ,
                DEFRD_COMM_USD = 0 ,
                DEFRD_RLSD = 0 ,
                DEFRD_RLSD_USD = 0 ,
                DEFRD_WTHLD = 0 ,
                DEFRD_WTHLD_USD = 0 ,
                EARNED_PREM = 0 ,
                EARNED_PREM_USD = 0 ,
                END_IBNR = 0 ,
                END_IBNR_USD = 0 ,
                EXCH_DIFF = 0 ,
                EXCH_DIFF_USD = 0 ,
                FND_HELD_LOSS = 0 ,
                FND_HELD_LOSS_USD = 0 ,
                FND_HELD_PREM = 0 ,
                FND_HELD_PREM_USD = 0 ,
                FND_RLSD_LOSS = 0 ,
                FND_RLSD_LOSS_USD = 0 ,
                FND_RLSD_PREM = 0 ,
                FND_RLSD_PREM_USD = 0 ,
                INTR_FND_GRSS = 0 ,
                INTR_FND_GRSS_USD = 0 ,
                INTR_FND_NET = 0 ,
                INTR_FND_NET_USD = 0 ,
                LOB_TOT = 0 ,
                LOB_TOT_USD = 0 ,
                LOSS_EXP_PAID = 0 ,
                LOSS_EXP_PAID_USD = 0 ,
                LOSS_PAID = 0 ,
                LOSS_PAID_USD = 0 ,
                LOSS_PORT_IN = 0 ,
                LOSS_PORT_IN_USD = 0 ,
                LOSS_PORT_OUT = 0 ,
                LOSS_PORT_OUT_USD = 0 ,
                MATH_RESRV = 0 ,
                MATH_RESRV_USD = 0 ,
                NET_BAL_AMT_ORIG = 0 ,
                NET_BAL_AMT_USD = 0 ,
                NO_CLM_RBT = 0 ,
                NO_CLM_RBT_USD = 0 ,
                OS_LOSS = 0 ,
                OS_LOSS_USD = 0 ,
                OS_LOSS_EXP = 0 ,
                OS_LOSS_EXP_USD = 0 ,
                OTHR_EXPNS = 0 ,
                OTHR_EXPNS_USD = 0 ,
                OVR_COMM = 0 ,
                OVR_COMM_USD = 0 ,
                PREM_PORT_IN = 0 ,
                PREM_PORT_IN_USD = 0 ,
                PREM_PORT_OUT = 0 ,
                PREM_PORT_OUT_USD = 0 ,
                PREM_TAX = 0 ,
                PREM_TAX_USD = 0 ,
                PROFIT_COMM_PAID = 0 ,
                PROFIT_COMM_PAID_USD = 0 ,
                PROV_COMM = 0 ,
                PROV_COMM_USD = 0 ,
                RPRT_IBNR = 0 ,
                RPRT_IBNR_USD = 0 ,
                STLMT_BAL = 0 ,
                STLMT_BAL_USD = 0 ,
                SLDNG_SCL_COMM = 0 ,
                SLDNG_SCL_COMM_USD = 0 ,
                TAX_NON_REFUND = 0 ,
                TAX_NON_REFUND_USD = 0 ,
                TAX_REFUND = 0 ,
                TAX_REFUND_USD = 0 ,
                TIRS_ACCT_BRKRG = 0 ,
                TIRS_ACCT_BRKRG_USD = 0 ,
                COMM = 0 ,
                COMM_USD = 0 ,
                TIRS_LAE = 0 ,
                TIRS_LAE_USD = 0 ,
                ULTMT_PREM = 0 ,
                ULTMT_PREM_USD = 0 ,
                UNERND_PREM = 0 ,
                UNERND_PREM_USD = 0 ,
                UNPD_AMT_ORIG = 0 ,
                UNPD_AMT_USD = 0 ,
                WRTN_PREM = 0 ,
                WRTN_PREM_USD = 0 ,
                ZRCH_CONTG_FND = 0 ,
                ZRCH_CONTG_FND_USD = 0 ,
                ZRCH_IBNR = 0 ,
                ZRCH_IBNR_USD = 0
        FROM    EDW_PREPROD.WHSUSR.RS_RI_ACCT rs
                INNER JOIN #Assumed2Contracts tt ON tt.DocNumber = rs.DOCUMENT_NUMBER;

			-- tirs issue - moved from src_drw_db.SSIS.usp_DRW_Post_Build_RS_DIRECT_ACCOUNT (which is no longer called anywhere) to here as part of ECU-24

			UPDATE  EDW_PREPROD.WHSUSR.RS_RI_ACCT
			SET     CONTRACT_OID = '116254010'
			WHERE   CONTRACT_OID IN ( '115658667' )

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 
		
        ALTER DATABASE AW_EDW SET RECOVERY FULL WITH NO_WAIT
            
      

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	

