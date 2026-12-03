-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_TIRS_RS_RI_ACCT


CREATE  PROCEDURE [SSIS].[usp_LLYDS_TIRS_RS_RI_ACCT]
AS 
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

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

	/*
	If data is valid and there is something to do... 
	*/

    BEGIN TRY 

        BEGIN TRANSACTION 
	
        DELETE  EDW_PREPROD.WHSUSR.rs_ri_acct
        WHERE   CONTRACT_OID IN (
                SELECT  DISTINCT
                        MAP_CONTRACT.BE_ID COLLATE database_default
                FROM    EDW_PREPROD.dbo.MAP_CONTRACT
                WHERE   PLCY_SRC = 'OPENBOX' )
			 
        INSERT  INTO EDW_PREPROD.WHSUSR.rs_ri_acct
                ( CONTRACT_OID ,
                  CRTD_TIRS_ACCT_USR_OID ,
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
                  ZRCH_IBNR_USD ,
                  SIGN_LN_PCT ,
                  ACTL_SGN_LN_PCT ,
                  ACTL_SGN_ORDER_PCT ,
                  NET_WRTN_PREM ,
                  NET_WRTN_PREM_USD ,
                  SECTION_STATUS ,
                  PREMIUM_TYPE ,
                  REV_CD ,
                  LOB_NAME ,
                  PremiumFlag ,
                  ProRataFlag ,
                  MainChildFlag ,
                  BYLINE_KEY_ORIGINAL ,
                  BLENDED_EXCH_RATE ,
                  RISK_LOC_CNTRY ,
                  EARNED_PREM_BLENDED_USD ,
                  UNERND_PREM_BLENDED_USD ,
                  WRTN_PREM_BLENDED_USD ,
                  OTHR_EXPNS_BLENDED_USD ,
                  TAX_NON_REFUND_BLENDED_USD ,
                  TIRS_ACCT_BRKRG_BLENDED_USD ,
                  COMM_BLENDED_USD ,
                  DAC_ASST_BLENDED_USD ,
                  UEPR_ORIG_VIEW ,
                  DAC_ASST_ORIG_VIEW ,
                  ACCT_PERIOD ,
                  ACCT_RGTN_DAY ,
                  ACCT_RGTN_DAY_NEW ,
                  solvency_II_regulatory_key 
                )
                SELECT  CONTRACT_OID ,
                        CRTD_TIRS_ACCT_USR_OID ,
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
                        ZRCH_IBNR_USD ,
                        SIGN_LN_PCT ,
                        ACTL_SGN_LN_PCT ,
                        ACTL_SGN_ORDER_PCT ,
                        NET_WRTN_PREM ,
                        NET_WRTN_PREM_USD ,
                        SECTION_STATUS ,
                        PREMIUM_TYPE ,
                        REV_CD ,
                        LOB_NAME ,
                        PremiumFlag ,
                        ProRataFlag ,
                        MainChildFlag ,
                        BYLINE_KEY_ORIGINAL ,
                        BLENDED_EXCH_RATE ,
                        RISK_LOC_CNTRY ,
                        EARNED_PREM_BLENDED_USD ,
                        UNERND_PREM_BLENDED_USD ,
                        WRTN_PREM_BLENDED_USD ,
                        OTHR_EXPNS_BLENDED_USD ,
                        TAX_NON_REFUND_BLENDED_USD ,
                        TIRS_ACCT_BRKRG_BLENDED_USD ,
                        COMM_BLENDED_USD ,
                        DAC_ASST_BLENDED_USD ,
                        UEPR_ORIG_VIEW ,
                        DAC_ASST_ORIG_VIEW ,
                        ACCT_PERIOD ,
                        ACCT_RGTN_DAY ,
                        ACCT_RGTN_DAY_NEW ,
                        solvency_II_regulatory_key
                FROM    insight.edw.rs_ri_acct_openbox



        INSERT  INTO EDW_PREPROD.WHSUSR.rs_ri_acct
                ( CONTRACT_OID ,
                  CRTD_TIRS_ACCT_USR_OID ,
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
                  ZRCH_IBNR_USD ,
                  SIGN_LN_PCT ,
                  ACTL_SGN_LN_PCT ,
                  ACTL_SGN_ORDER_PCT ,
                  NET_WRTN_PREM ,
                  NET_WRTN_PREM_USD ,
                  SECTION_STATUS ,
                  PREMIUM_TYPE ,
                  REV_CD ,
                  LOB_NAME ,
                  PremiumFlag ,
                  ProRataFlag ,
                  MainChildFlag ,
                  BYLINE_KEY_ORIGINAL ,
                  BLENDED_EXCH_RATE ,
                  RISK_LOC_CNTRY ,
                  EARNED_PREM_BLENDED_USD ,
                  UNERND_PREM_BLENDED_USD ,
                  WRTN_PREM_BLENDED_USD ,
                  OTHR_EXPNS_BLENDED_USD ,
                  TAX_NON_REFUND_BLENDED_USD ,
                  TIRS_ACCT_BRKRG_BLENDED_USD ,
                  COMM_BLENDED_USD ,
                  DAC_ASST_BLENDED_USD ,
                  UEPR_ORIG_VIEW ,
                  DAC_ASST_ORIG_VIEW ,
                  ACCT_PERIOD ,
                  ACCT_RGTN_DAY ,
                  ACCT_RGTN_DAY_NEW ,
                  solvency_II_regulatory_key 
                )
                SELECT  CONTRACT_OID ,
                        CRTD_TIRS_ACCT_USR_OID ,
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
                        ZRCH_IBNR_USD ,
                        SIGN_LN_PCT ,
                        ACTL_SGN_LN_PCT ,
                        ACTL_SGN_ORDER_PCT ,
                        NET_WRTN_PREM ,
                        NET_WRTN_PREM_USD ,
                        SECTION_STATUS ,
                        PREMIUM_TYPE ,
                        REV_CD ,
                        LOB_NAME ,
                        PremiumFlag ,
                        ProRataFlag ,
                        MainChildFlag ,
                        BYLINE_KEY_ORIGINAL ,
                        BLENDED_EXCH_RATE ,
                        RISK_LOC_CNTRY ,
                        EARNED_PREM_BLENDED_USD ,
                        UNERND_PREM_BLENDED_USD ,
                        WRTN_PREM_BLENDED_USD ,
                        OTHR_EXPNS_BLENDED_USD ,
                        TAX_NON_REFUND_BLENDED_USD ,
                        TIRS_ACCT_BRKRG_BLENDED_USD ,
                        COMM_BLENDED_USD ,
                        DAC_ASST_BLENDED_USD ,
                        UEPR_ORIG_VIEW ,
                        DAC_ASST_ORIG_VIEW ,
                        ACCT_PERIOD ,
                        ACCT_RGTN_DAY ,
                        ACCT_RGTN_DAY_NEW ,
                        solvency_II_regulatory_key
                FROM    EDW_PREPROD.insight.RS_RI_ACCT_backport


        INSERT  INTO EDW_PREPROD.WHSUSR.rs_ri_acct
                ( CONTRACT_OID ,
                  CRTD_TIRS_ACCT_USR_OID ,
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
                  ZRCH_IBNR_USD ,
                  SIGN_LN_PCT ,
                  ACTL_SGN_LN_PCT ,
                  ACTL_SGN_ORDER_PCT ,
                  NET_WRTN_PREM ,
                  NET_WRTN_PREM_USD ,
                  SECTION_STATUS ,
                  PREMIUM_TYPE ,
                  REV_CD ,
                  LOB_NAME ,
                  PremiumFlag ,
                  ProRataFlag ,
                  MainChildFlag ,
                  BYLINE_KEY_ORIGINAL ,
                  BLENDED_EXCH_RATE ,
                  RISK_LOC_CNTRY ,
                  EARNED_PREM_BLENDED_USD ,
                  UNERND_PREM_BLENDED_USD ,
                  WRTN_PREM_BLENDED_USD ,
                  OTHR_EXPNS_BLENDED_USD ,
                  TAX_NON_REFUND_BLENDED_USD ,
                  TIRS_ACCT_BRKRG_BLENDED_USD ,
                  COMM_BLENDED_USD ,
                  DAC_ASST_BLENDED_USD ,
                  UEPR_ORIG_VIEW ,
                  DAC_ASST_ORIG_VIEW ,
                  ACCT_PERIOD ,
                  ACCT_RGTN_DAY ,
                  ACCT_RGTN_DAY_NEW ,
                  solvency_II_regulatory_key 
                )
                SELECT  CONTRACT_OID ,
                        CRTD_TIRS_ACCT_USR_OID ,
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
                        ZRCH_IBNR_USD ,
                        SIGN_LN_PCT ,
                        ACTL_SGN_LN_PCT ,
                        ACTL_SGN_ORDER_PCT ,
                        NET_WRTN_PREM ,
                        NET_WRTN_PREM_USD ,
                        SECTION_STATUS ,
                        PREMIUM_TYPE ,
                        REV_CD ,
                        LOB_NAME ,
                        PremiumFlag ,
                        ProRataFlag ,
                        MainChildFlag ,
                        BYLINE_KEY_ORIGINAL ,
                        BLENDED_EXCH_RATE ,
                        RISK_LOC_CNTRY ,
                        EARNED_PREM_BLENDED_USD ,
                        UNERND_PREM_BLENDED_USD ,
                        WRTN_PREM_BLENDED_USD ,
                        OTHR_EXPNS_BLENDED_USD ,
                        TAX_NON_REFUND_BLENDED_USD ,
                        TIRS_ACCT_BRKRG_BLENDED_USD ,
                        COMM_BLENDED_USD ,
                        DAC_ASST_BLENDED_USD ,
                        UEPR_ORIG_VIEW ,
                        DAC_ASST_ORIG_VIEW ,
                        ACCT_PERIOD ,
                        ACCT_RGTN_DAY ,
                        ACCT_RGTN_DAY_NEW ,
                        solvency_II_regulatory_key
                FROM    EDW_PREPROD.insight.RS_RI_ACCT_backport_1952_reversal_premium
				WHERE TRANSACTION_DATE != '2014-03-12'
					AND TRANSACTION_DATE != '2014-03-27'
					AND TRANSACTION_DATE < '2015-12-01'

				
        INSERT  INTO EDW_PREPROD.WHSUSR.rs_ri_acct
                ( CONTRACT_OID ,
                  CRTD_TIRS_ACCT_USR_OID ,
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
                  ZRCH_IBNR_USD ,
                  SIGN_LN_PCT ,
                  ACTL_SGN_LN_PCT ,
                  ACTL_SGN_ORDER_PCT ,
                  NET_WRTN_PREM ,
                  NET_WRTN_PREM_USD ,
                  SECTION_STATUS ,
                  PREMIUM_TYPE ,
                  REV_CD ,
                  LOB_NAME ,
                  PremiumFlag ,
                  ProRataFlag ,
                  MainChildFlag ,
                  BYLINE_KEY_ORIGINAL ,
                  BLENDED_EXCH_RATE ,
                  RISK_LOC_CNTRY ,
                  EARNED_PREM_BLENDED_USD ,
                  UNERND_PREM_BLENDED_USD ,
                  WRTN_PREM_BLENDED_USD ,
                  OTHR_EXPNS_BLENDED_USD ,
                  TAX_NON_REFUND_BLENDED_USD ,
                  TIRS_ACCT_BRKRG_BLENDED_USD ,
                  COMM_BLENDED_USD ,
                  DAC_ASST_BLENDED_USD ,
                  UEPR_ORIG_VIEW ,
                  DAC_ASST_ORIG_VIEW ,
                  ACCT_PERIOD ,
                  ACCT_RGTN_DAY ,
                  ACCT_RGTN_DAY_NEW ,
                  solvency_II_regulatory_key 
                )
                SELECT  CONTRACT_OID ,
                        CRTD_TIRS_ACCT_USR_OID ,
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
                        ZRCH_IBNR_USD ,
                        SIGN_LN_PCT ,
                        ACTL_SGN_LN_PCT ,
                        ACTL_SGN_ORDER_PCT ,
                        NET_WRTN_PREM ,
                        NET_WRTN_PREM_USD ,
                        SECTION_STATUS ,
                        PREMIUM_TYPE ,
                        REV_CD ,
                        LOB_NAME ,
                        PremiumFlag ,
                        ProRataFlag ,
                        MainChildFlag ,
                        BYLINE_KEY_ORIGINAL ,
                        BLENDED_EXCH_RATE ,
                        RISK_LOC_CNTRY ,
                        EARNED_PREM_BLENDED_USD ,
                        UNERND_PREM_BLENDED_USD ,
                        WRTN_PREM_BLENDED_USD ,
                        OTHR_EXPNS_BLENDED_USD ,
                        TAX_NON_REFUND_BLENDED_USD ,
                        TIRS_ACCT_BRKRG_BLENDED_USD ,
                        COMM_BLENDED_USD ,
                        DAC_ASST_BLENDED_USD ,
                        UEPR_ORIG_VIEW ,
                        DAC_ASST_ORIG_VIEW ,
                        ACCT_PERIOD ,
                        ACCT_RGTN_DAY ,
                        ACCT_RGTN_DAY_NEW ,
                        solvency_II_regulatory_key
                FROM    EDW_PREPROD.insight.RS_RI_ACCT_backport_1952_reversal_deduction

				
        INSERT  INTO EDW_PREPROD.WHSUSR.rs_ri_acct
                ( CONTRACT_OID ,
                  CRTD_TIRS_ACCT_USR_OID ,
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
                  ZRCH_IBNR_USD ,
                  SIGN_LN_PCT ,
                  ACTL_SGN_LN_PCT ,
                  ACTL_SGN_ORDER_PCT ,
                  NET_WRTN_PREM ,
                  NET_WRTN_PREM_USD ,
                  SECTION_STATUS ,
                  PREMIUM_TYPE ,
                  REV_CD ,
                  LOB_NAME ,
                  PremiumFlag ,
                  ProRataFlag ,
                  MainChildFlag ,
                  BYLINE_KEY_ORIGINAL ,
                  BLENDED_EXCH_RATE ,
                  RISK_LOC_CNTRY ,
                  EARNED_PREM_BLENDED_USD ,
                  UNERND_PREM_BLENDED_USD ,
                  WRTN_PREM_BLENDED_USD ,
                  OTHR_EXPNS_BLENDED_USD ,
                  TAX_NON_REFUND_BLENDED_USD ,
                  TIRS_ACCT_BRKRG_BLENDED_USD ,
                  COMM_BLENDED_USD ,
                  DAC_ASST_BLENDED_USD ,
                  UEPR_ORIG_VIEW ,
                  DAC_ASST_ORIG_VIEW ,
                  ACCT_PERIOD ,
                  ACCT_RGTN_DAY ,
                  ACCT_RGTN_DAY_NEW ,
                  solvency_II_regulatory_key 
                )
                SELECT  CONTRACT_OID ,
                        CRTD_TIRS_ACCT_USR_OID ,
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
                        ZRCH_IBNR_USD ,
                        SIGN_LN_PCT ,
                        ACTL_SGN_LN_PCT ,
                        ACTL_SGN_ORDER_PCT ,
                        NET_WRTN_PREM ,
                        NET_WRTN_PREM_USD ,
                        SECTION_STATUS ,
                        PREMIUM_TYPE ,
                        REV_CD ,
                        LOB_NAME ,
                        PremiumFlag ,
                        ProRataFlag ,
                        MainChildFlag ,
                        BYLINE_KEY_ORIGINAL ,
                        BLENDED_EXCH_RATE ,
                        RISK_LOC_CNTRY ,
                        EARNED_PREM_BLENDED_USD ,
                        UNERND_PREM_BLENDED_USD ,
                        WRTN_PREM_BLENDED_USD ,
                        OTHR_EXPNS_BLENDED_USD ,
                        TAX_NON_REFUND_BLENDED_USD ,
                        TIRS_ACCT_BRKRG_BLENDED_USD ,
                        COMM_BLENDED_USD ,
                        DAC_ASST_BLENDED_USD ,
                        UEPR_ORIG_VIEW ,
                        DAC_ASST_ORIG_VIEW ,
                        ACCT_PERIOD ,
                        ACCT_RGTN_DAY ,
                        ACCT_RGTN_DAY_NEW ,
                        solvency_II_regulatory_key
                FROM    EDW_PREPROD.insight.RS_RI_ACCT_backport_1952

		-- Kevin add your code here for now... 
		/****************************************************************************
		*											                                *
		* INSIGHT_EARNINGS_INSERT START                                             *
		*											                                *
		* Initial run to source data from INSIGHT.mapping.uvw_earnings_assumed_init *
		* Subsequent runs to source data from INSIGHT.mapping.uvw_earnings_assumed  *
		*											                                *
		* KB 2013/11/29                                                             *
		*											                                *
		*****************************************************************************/
		
		INSERT INTO EDW_PREPROD.WHSUSR.RS_RI_Acct
			(CONTRACT_OID ,			CRTD_TIRS_ACCT_USR_OID ,			LST_MOD_TIRS_ACCT_USR_OID ,			PERM_TIRS_ACCT_USR_OID ,			TIRS_ACCT_DOC_TYP_OID ,			TIRS_ACCT_ACCT_FRM_DAY__O ,			[MONTH_],
			[QUARTER],
			[YEAR_],
			TIRS_ACCT_ACCT_TO_DAY__OI ,			MONT_1,
			QUART_1,
			YEA_1,
			TIRS_ACCT_CRTD_DAY__OID ,			TIRS_ACCT_DUE_DAY__OID ,			TIRS_ACCT_LAST_MOD_DAY__O ,			TIRS_ACCT_PMNT_DAY__OID ,			TIRS_ACCT_RCV_DAY__OID ,			TIRS_ACCT_RGTN_DAY__OID ,			TIRS_ORIG_TIRS_ORIG_CURR_ ,			TIRS_SETT_TIRS_ORIG_CURR_ ,			TRANSACTION_REFERENCE ,			TRANSACTION_DATE ,			DOCUMENT_NUMBER ,			INVOICE_NUMBER ,			BYLINE_KEY ,			ANUT_RESRV ,			ANUT_RESRV_USD ,			BEGIN_IBNR ,			BEGIN_IBNR_USD ,			CASH_LOSS_ADV_AMT ,			CASH_LOSS_ADV_AMT_USD ,			CASH_LOSS_REFUND ,			CASH_LOSS_REFUND_USD ,			COM_ACCT_LOSS_REFUND ,			COM_ACCT_LOSS_REFUND_USD ,			COM_TOT ,			COM_TOT_USD ,			DAC_ASST ,			DAC_ASST_USD ,			DEFRD_COMM ,			DEFRD_COMM_USD ,			DEFRD_RLSD ,			DEFRD_RLSD_USD ,			DEFRD_WTHLD ,			DEFRD_WTHLD_USD ,			EARNED_PREM ,			EARNED_PREM_USD ,			END_IBNR ,			END_IBNR_USD ,			EXCH_DIFF ,			EXCH_DIFF_USD ,			FND_HELD_LOSS ,			FND_HELD_LOSS_USD ,			FND_HELD_PREM ,			FND_HELD_PREM_USD ,			FND_RLSD_LOSS ,			FND_RLSD_LOSS_USD ,			FND_RLSD_PREM ,			FND_RLSD_PREM_USD ,			INTR_FND_GRSS ,			INTR_FND_GRSS_USD ,			INTR_FND_NET ,			INTR_FND_NET_USD ,			LOB_TOT ,			LOB_TOT_USD ,			LOSS_EXP_PAID ,			LOSS_EXP_PAID_USD ,			LOSS_PAID ,			LOSS_PAID_USD ,			LOSS_PORT_IN ,			LOSS_PORT_IN_USD ,			LOSS_PORT_OUT ,			LOSS_PORT_OUT_USD ,			MATH_RESRV ,			MATH_RESRV_USD ,			NET_BAL_AMT_ORIG ,			NET_BAL_AMT_USD ,			NO_CLM_RBT ,			NO_CLM_RBT_USD ,			OS_LOSS ,			OS_LOSS_USD ,			OS_LOSS_EXP ,			OS_LOSS_EXP_USD ,			OTHR_EXPNS ,			OTHR_EXPNS_USD ,			OVR_COMM ,			OVR_COMM_USD ,			PREM_PORT_IN ,			PREM_PORT_IN_USD ,			PREM_PORT_OUT ,			PREM_PORT_OUT_USD ,			PREM_TAX ,			PREM_TAX_USD ,			PROFIT_COMM_PAID ,			PROFIT_COMM_PAID_USD ,			PROV_COMM ,			PROV_COMM_USD ,			RPRT_IBNR ,			RPRT_IBNR_USD ,			STLMT_BAL ,			STLMT_BAL_USD ,			SLDNG_SCL_COMM ,			SLDNG_SCL_COMM_USD ,			TAX_NON_REFUND ,			TAX_NON_REFUND_USD ,			TAX_REFUND ,			TAX_REFUND_USD ,			TIRS_ACCT_BRKRG ,			TIRS_ACCT_BRKRG_USD ,			COMM ,			COMM_USD ,			TIRS_LAE ,			TIRS_LAE_USD ,			ULTMT_PREM ,			ULTMT_PREM_USD ,			UNERND_PREM ,			UNERND_PREM_USD ,			UNPD_AMT_ORIG ,			UNPD_AMT_USD ,			WRTN_PREM ,			WRTN_PREM_USD ,			ZRCH_CONTG_FND ,			ZRCH_CONTG_FND_USD ,			ZRCH_IBNR ,			ZRCH_IBNR_USD ,			SIGN_LN_PCT ,			ACTL_SGN_ORDER_PCT ,			NET_WRTN_PREM ,			NET_WRTN_PREM_USD ,			SECTION_STATUS ,			PREMIUM_TYPE ,			REV_CD ,			LOB_NAME ,			PremiumFlag ,			ProRataFlag ,			MainChildFlag ,			BYLINE_KEY_ORIGINAL ,			BLENDED_EXCH_RATE ,			RISK_LOC_CNTRY ,			EARNED_PREM_BLENDED_USD ,			UNERND_PREM_BLENDED_USD ,			WRTN_PREM_BLENDED_USD ,			OTHR_EXPNS_BLENDED_USD ,			TAX_NON_REFUND_BLENDED_USD ,			TIRS_ACCT_BRKRG_BLENDED_USD ,			COMM_BLENDED_USD ,			DAC_ASST_BLENDED_USD ,			UEPR_ORIG_VIEW ,			DAC_ASST_ORIG_VIEW ,			ACCT_PERIOD ,			ACCT_RGTN_DAY ,			ACCT_RGTN_DAY_NEW ,			solvency_II_regulatory_key ,			ADJUSTED_TIRS_ACCT_RGTN_DAY__OID)		
			
			
			SELECT 
					CONTRACT_OID = C.BE_ID ,
					CRTD_TIRS_ACCT_USR_OID = '11824109' , -- unknown 
					LST_MOD_TIRS_ACCT_USR_OID = '11824109' , -- unknown 
					PERM_TIRS_ACCT_USR_OID = '11824109' ,  -- unknown
					TIRS_ACCT_DOC_TYP_OID = '11823054' , -- reported                                                       
					TIRS_ACCT_ACCT_FRM_DAY__O = mt_afrom.BE_ID ,
					mt_afrom.MONTH__NAME AS MONTH_ ,
					mt_afrom.QUARTER_CODE AS QUARTER ,
					mt_afrom.YEAR_CODE AS YEAR_ ,
					TIRS_ACCT_ACCT_TO_DAY__OI = mt_ato.BE_ID ,
					mt_ato.MONTH__NAME AS MONT_1 ,
					mt_ato.QUARTER_CODE AS QUART_1 ,
					mt_ato.YEAR_CODE AS YEA_1 ,
					TIRS_ACCT_CRTD_DAY__OID = apm.BE_ID ,
					TIRS_ACCT_DUE_DAY__OID = apm.BE_ID ,
					TIRS_ACCT_LAST_MOD_DAY__O = apm.BE_ID ,
					TIRS_ACCT_PMNT_DAY__OID = apm.BE_ID ,
					TIRS_ACCT_RCV_DAY__OID = apm.BE_ID ,
					TIRS_ACCT_RGTN_DAY__OID = apm.BE_ID ,							
								--ACCOUNTING_DAY__OID = mt_acct.BE_ID ,
								--ACCOUNTING_PERIOD_MONTH__ = mt_acct.month_ ,
					TIRS_ORIG_TIRS_ORIG_CURR_ = currency.BE_ID ,
					TIRS_SETT_TIRS_ORIG_CURR_ = '13625622' ,
					TRANSACTION_REFERENCE = earnings_key ,
					TRANSACTION_DATE = ap.accounting_period_date , -- NR this is always the first of the month being earned
					DOCUMENT_NUMBER = ps.external_key ,
					INVOICE_NUMBER = 0 ,
					BYLINE_KEY = 'LT' + CAST((e.earnings_key +2000000) AS VARCHAR(10)) , 
					-- NR it's important this is unique so I have added 2000000 to the earnings key
					ANUT_RESRV = 0.00 ,
					ANUT_RESRV_USD = 0.00 ,
					BEGIN_IBNR = 0.00 ,
					BEGIN_IBNR_USD = 0.00 ,
					CASH_LOSS_ADV_AMT = 0.00 ,
					CASH_LOSS_ADV_AMT_USD = 0.00 ,
					CASH_LOSS_REFUND = 0.00 ,
					CASH_LOSS_REFUND_USD = 0.00 ,
					COM_ACCT_LOSS_REFUND = 0.00 ,
					COM_ACCT_LOSS_REFUND_USD = 0.00 ,
					COM_TOT = 0.00 ,
					COM_TOT_USD = 0.00 ,
					DAC_ASST = DAC_this_period_ORIG ,
					DAC_ASST_USD = DAC_this_period_USD ,
					DEFRD_COMM = 0.00 ,
					DEFRD_COMM_USD = 0.00 ,
					DEFRD_RLSD = 0.00 ,
					DEFRD_RLSD_USD = 0.00 ,
					DEFRD_WTHLD = 0.00 ,
					DEFRD_WTHLD_USD = 0.00 ,
					EARNED_PREM = e.earned_this_period_ORIG ,
					EARNED_PREM_USD = e.earned_this_period_USD ,
					END_IBNR = 0.00 ,
					END_IBNR_USD = 0.00 ,
					EXCH_DIFF = 0.00 ,
					EXCH_DIFF_USD = 0.00 ,
					FND_HELD_LOSS = 0.00 ,
					FND_HELD_LOSS_USD = 0.00 ,
					FND_HELD_PREM = 0.00 ,
					FND_HELD_PREM_USD = 0.00 ,
					FND_RLSD_LOSS = 0.00 ,
					FND_RLSD_LOSS_USD = 0.00 ,
					FND_RLSD_PREM = 0.00 ,
					FND_RLSD_PREM_USD = 0.00 ,
					INTR_FND_GRSS = 0.00 ,
					INTR_FND_GRSS_USD = 0.00 ,
					INTR_FND_NET = 0.00 ,
					INTR_FND_NET_USD = 0.00 ,
					LOB_TOT = 0.00 ,
					LOB_TOT_USD = 0.00 ,
					LOSS_EXP_PAID = 0.00 ,
					LOSS_EXP_PAID_USD = 0.00 ,
					LOSS_PAID = 0.00 ,
					LOSS_PAID_USD = 0.00 ,
					LOSS_PORT_IN = 0.00 ,
					LOSS_PORT_IN_USD = 0.00 ,
					LOSS_PORT_OUT = 0.00 ,
					LOSS_PORT_OUT_USD = 0.00 ,
					MATH_RESRV = 0.00 ,
					MATH_RESRV_USD = 0.00 ,
					NET_BAL_AMT_ORIG = 0.00 ,
					NET_BAL_AMT_USD = 0.00 ,
					NO_CLM_RBT = 0.00 ,
					NO_CLM_RBT_USD = 0.00 ,
					OS_LOSS = 0.00 ,
					OS_LOSS_USD = 0.00 ,
					OS_LOSS_EXP = 0.00 ,
					OS_LOSS_EXP_USD = 0.00 ,
					OTHR_EXPNS = 0.00 ,
					OTHR_EXPNS_USD = 0.00 ,
					OVR_COMM = 0.00 ,
					OVR_COMM_USD = 0.00 ,
					PREM_PORT_IN = 0.00 ,
					PREM_PORT_IN_USD = 0.00 ,
					PREM_PORT_OUT = 0.00 ,
					PREM_PORT_OUT_USD = 0.00 ,
					PREM_TAX = 0.00 ,
					PREM_TAX_USD = 0.00 ,
					PROFIT_COMM_PAID = 0.00 ,
					PROFIT_COMM_PAID_USD = 0.00 ,
					PROV_COMM = 0.00 ,
					PROV_COMM_USD = 0.00 ,
					RPRT_IBNR = 0.00 ,
					RPRT_IBNR_USD = 0.00 ,
					STLMT_BAL = 0.00 ,
					STLMT_BAL_USD = 0.00 ,
					SLDNG_SCL_COMM = 0.00 ,
					SLDNG_SCL_COMM_USD = 0.00 ,
					TAX_NON_REFUND = 0.00,
					TAX_NON_REFUND_USD = 0.00,
					TAX_REFUND = 0.00 ,
					TAX_REFUND_USD = 0.00 ,
					TIRS_ACCT_BRKRG = 0.00 ,
					TIRS_ACCT_BRKRG_USD = 0.00 ,
					COMM = 0.00 ,
					COMM_USD = 0.00 ,
					TIRS_LAE = 0.00 ,
					TIRS_LAE_USD = 0.00 ,
					ULTMT_PREM = 0.00 ,
					ULTMT_PREM_USD = 0.00 ,
					UNERND_PREM = e.unearned_this_period_ORIG,
					UNERND_PREM_USD = e.unearned_this_period_USD ,
					UNPD_AMT_ORIG = 0.00 ,
					UNPD_AMT_USD = 0.00 ,
					WRTN_PREM = 0.00 ,
					WRTN_PREM_USD = 0.00 ,
					ZRCH_CONTG_FND = 0.00 ,
					ZRCH_CONTG_FND_USD = 0.00 ,
					ZRCH_IBNR = 0.00 ,
					ZRCH_IBNR_USD = 0.00 ,
					SIGN_LN_PCT = 0.00 ,
					ACTL_SGN_ORDER_PCT = 0.00 ,
					NET_WRTN_PREM = 0.00 ,
					NET_WRTN_PREM_USD = 0.00 ,
					SECTION_STATUS = ss.section_status_name ,
					PREMIUM_TYPE = '0' ,
					REV_CD = 0.00 ,
					LOB_NAME = 'Uncoded' ,
					PremiumFlag = 0 , -- NR this should be 0 (inline with all the other rows in the table with earnings on)
					ProRataFlag = 0 , -- NR I'm pretty sure we need to change this to reflect what it actually is 
					MainChildFlag = NULL ,
					BYLINE_KEY_ORIGINAL = NULL ,
					BLENDED_EXCH_RATE = NULL ,
					RISK_LOC_CNTRY = '' ,
					EARNED_PREM_BLENDED_USD = NULL ,
					UNERND_PREM_BLENDED_USD = NULL ,
					WRTN_PREM_BLENDED_USD = NULL ,
					OTHR_EXPNS_BLENDED_USD = NULL ,
					TAX_NON_REFUND_BLENDED_USD = NULL ,
					TIRS_ACCT_BRKRG_BLENDED_USD = NULL ,
					COMM_BLENDED_USD = NULL ,
					DAC_ASST_BLENDED_USD = NULL ,
					UEPR_ORIG_VIEW = NULL ,
					DAC_ASST_ORIG_VIEW = NULL ,
					ACCT_PERIOD = NULL ,
					ACCT_RGTN_DAY = ap.accounting_period_date ,
					ACCT_RGTN_DAY_NEW = NULL ,
					solvency_II_regulatory_key = NULL ,
					ADJUSTED_TIRS_ACCT_RGTN_DAY__OID = NULL
			FROM    INSIGHT.mapping.uvw_earnings e
						LEFT JOIN insight.dbo.accounting_periods ap ON e.accounting_period_key = ap.accounting_period_key
                        LEFT JOIN EDW_PREPROD.dbo.map_time apm ON RIGHT(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                              2) + 'D'
                                                              + SUBSTRING(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                              4, 2) = apm.DAY_CODE
					LEFT JOIN INSIGHT.mapping.transaction_types tt ON e.transaction_type_mapping_key = tt.transaction_type_mapping_key
					LEFT JOIN INSIGHT.mapping.policies p ON e.policy_mapping_key = p.policy_mapping_key
					LEFT JOIN INSIGHT.mapping.policy_sections ps ON 
					--e.policy_section_mapping_key = ps.policy_section_mapping_key
					p.policy_mapping_key = ps.policy_mapping_key -- added by streebo
					LEFT JOIN INSIGHT.mapping.section_statuses ss ON ps.section_status_mapping_key = ss.section_status_mapping_key
					LEFT JOIN EDW_PREPROD.dbo.ATT_CONTRACT c ON p.policy_reference = c.contract_reference COLLATE database_default
																AND c.END_DATE = '9999-12-31'
					LEFT JOIN INSIGHT.mapping.brokers b ON p.broker_mapping_key = b.broker_mapping_key
					LEFT JOIN EDW_PREPROD.dbo.ATT_PAYEE edw_p ON edw_p.PAYEE_CD = 'LR'
																 + CAST(b.external_key AS VARCHAR(100))
																 AND edw_p.end_date = '12/31/9999'
		            
                      LEFT JOIN EDW_PREPROD.dbo.map_time mt_afrom ON mt_afrom.DAY_CODE = RIGHT(CONVERT(VARCHAR, p.inception_date, 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, p.inception_date, 101),
                                                              2) + 'D'
                                                              + SUBSTRING(CONVERT(VARCHAR, p.inception_date, 101),
                                                              4, 2)
                        LEFT JOIN EDW_PREPROD.dbo.map_time mt_ato ON RIGHT(CONVERT(VARCHAR, p.expiry_date, 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, p.expiry_date, 101),
                                                              2) + 'D'
                                                              + SUBSTRING(CONVERT(VARCHAR, p.expiry_date, 101),
                                                              4, 2) = mt_ato.DAY_CODE
                        LEFT JOIN EDW_PREPROD.dbo.map_time mt_acct ON mt_acct.DAY_CODE = RIGHT(CONVERT(VARCHAR, ( ISNULL(ap.accounting_period_start_date,
                                                              '1900-01-01') ), 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, ( ISNULL(ap.accounting_period_start_date,
                                                              '1900-01-01') ), 101),
                                                              2) + 'D01'
					--LEFT JOIN EDW_PREPROD.dbo.ATT_ACC_SEQ accseq ON CASE
					--                                                  WHEN tt.external_group = 'Earnings'
					--                                                  THEN '1'
					--                                                  ELSE '2'
					--                                                END = accseq.acc_seq_cd
					--                                                AND accseq.end_date = '12/31/9999'
                        LEFT JOIN EDW_PREPROD.dbo.map_time mt_entry ON RIGHT(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                              2) + 'D'
                                                              + SUBSTRING(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                              4, 2) = mt_entry.DAY_CODE
                        LEFT JOIN edw_prEPROD.dbo.ATT_JRNL jnl ON '3' = jnl.jrnl_cd
                                                              AND jnl.end_date = '12/31/9999'
                        LEFT JOIN INSIGHT.mapping.currencies cur ON e.currency_mapping_key = cur.currency_mapping_key
                        LEFT JOIN EDW_PREPROD.dbo.ATT_TIRS_ORIG_CURR currency ON cur.currency_code = currency.TIRS_ORIG_CURR_CD COLLATE database_default
                                                              AND currency.end_date = '12/31/9999'
                        LEFT JOIN EDW_PREPROD.dbo.map_time mt_rpt ON RIGHT(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                              2) + 'D'
                                                              + SUBSTRING(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                              4, 2) = mt_rpt.DAY_CODE
					LEFT JOIN EDW_PREPROD.dbo.ATT_REV_CD rev ON CASE WHEN tt.external_group = 'Earnings'
																	 THEN 'ERN'
																	 ELSE 'LR'
																	  + CAST(tt.external_key AS VARCHAR(3))
																END = rev.rev_cd_cd
																AND rev.end_date = '12/31/9999'
                        LEFT JOIN EDW_PREPROD.dbo.map_time mt_txn ON RIGHT(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                              4) + 'M'
                                                              + LEFT(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                              2) + 'D'
                                                              + SUBSTRING(CONVERT(VARCHAR, ap.accounting_period_start_date, 101),
                                                              4, 2) = mt_txn.DAY_CODE
					LEFT JOIN EDW_PREPROD.dbo.ATT_ORIGN_BRKR origbkr ON 'LR'
																	  + CAST(b.external_key AS VARCHAR(100)) = origbkr.ORIGN_BRKR_CD
																	  AND origbkr.end_date = '12/31/9999'
					LEFT JOIN EDW_PREPROD.dbo.ATT_TXN_BRCH tb ON 'LLY' = tb.txn_brch_cd
																 AND tb.end_date = '12/31/9999'
					LEFT JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_BROKER tb2 ON 'LR'
																	  + CAST(b.external_key AS VARCHAR(100)) = tb2.transaction_broker_code
																	  AND tb2.end_date = '12/31/9999'
					LEFT JOIN EDW_PREPROD.dbo.ATT_TRANSACTION_INSURER tins ON 'AWAL' = tins.transaction_insurer_code
																	  AND tins.end_date = '12/31/9999'
					LEFT JOIN EDW_PREPROD.dbo.ATT_ALLOC_STATUS alloc ON '2' = alloc.alloc_cd
																	  AND alloc.end_date = '12/31/9999'

			WHERE   1 = 1 
					--AND p.external_key = 2516
					AND p.business_type_key = 1
					AND ss.section_status_mapping_key NOT IN ( 15, 2, 5 )
					AND ps.section_status_mapping_key NOT IN ( 15, 2, 5 )	
					AND e.accounting_period_key > 155

		UPDATE s 
		SET 
				TIRS_ACCT_CRTD_DAY__OID = 119446,
				TIRS_ACCT_DUE_DAY__OID = 119446,
				TIRS_ACCT_LAST_MOD_DAY__O = 119446,
				TIRS_ACCT_PMNT_DAY__OID = 119446,
				TIRS_ACCT_RCV_DAY__OID = 119446,
				TIRS_ACCT_RGTN_DAY__OID = 119446,
				TRANSACTION_DATE = '2013-12-20'
		FROM    EDW_PREPROD.WHSUSR.RS_RI_ACCT s
		WHERE   CONTRACT_OID = '149198904'
				AND TRANSACTION_DATE = '2014-03-27'
				OR TRANSACTION_DATE = '2013-12-20'
		
		/****************************************************************************
		*											                                *
		* INSIGHT_EARNINGS_INSERT END                                               *
		*											                                *
		*****************************************************************************/

        UPDATE  rs
        SET     LOB_NAME = ISNULL(lc.LOB_NAME, 'Uncoded')
        FROM    EDW_PREPROD.WHSUSR.RS_RI_ACCT rs
                LEFT OUTER JOIN ( SELECT    CONVERT(VARCHAR(20), byline_key) AS byline_key ,
                                            pr_cls_cd AS LOB_CD ,
                                            lc.desc_txt AS LOB_NAME
                                  FROM      SRC_TIRS_DB.dbo.acct_byline ab
                                            LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_lob_cds lc ON lc.lob_cd = ab.pr_cls_cd
                                ) lc ON lc.byline_key = rs.BYLINE_KEY
        WHERE   CONTRACT_OID IN (
                SELECT  DISTINCT
                        MAP_CONTRACT.BE_ID COLLATE database_default
                FROM    EDW_PREPROD.dbo.MAP_CONTRACT
                WHERE   PLCY_SRC = 'TIRS' )
  

		/* Reconciliation Updates based on errors highlighted in check scripts */

		INSERT INTO EDW_PREPROD.WHSUSR.RS_RI_ACCT (CONTRACT_OID ,CRTD_TIRS_ACCT_USR_OID ,LST_MOD_TIRS_ACCT_USR_OID ,PERM_TIRS_ACCT_USR_OID ,TIRS_ACCT_DOC_TYP_OID ,TIRS_ACCT_ACCT_FRM_DAY__O ,MONTH_ ,QUARTER ,YEAR_ ,TIRS_ACCT_ACCT_TO_DAY__OI ,MONT_1 ,QUART_1 ,YEA_1 ,TIRS_ACCT_CRTD_DAY__OID ,TIRS_ACCT_DUE_DAY__OID ,TIRS_ACCT_LAST_MOD_DAY__O ,TIRS_ACCT_PMNT_DAY__OID ,TIRS_ACCT_RCV_DAY__OID ,TIRS_ACCT_RGTN_DAY__OID ,TIRS_ORIG_TIRS_ORIG_CURR_ ,TIRS_SETT_TIRS_ORIG_CURR_ ,TRANSACTION_REFERENCE ,TRANSACTION_DATE ,DOCUMENT_NUMBER ,INVOICE_NUMBER ,BYLINE_KEY ,ANUT_RESRV ,ANUT_RESRV_USD ,BEGIN_IBNR ,BEGIN_IBNR_USD ,CASH_LOSS_ADV_AMT ,CASH_LOSS_ADV_AMT_USD ,CASH_LOSS_REFUND ,CASH_LOSS_REFUND_USD ,COM_ACCT_LOSS_REFUND ,COM_ACCT_LOSS_REFUND_USD ,COM_TOT ,COM_TOT_USD ,DAC_ASST ,DAC_ASST_USD ,DEFRD_COMM ,DEFRD_COMM_USD ,DEFRD_RLSD ,DEFRD_RLSD_USD ,DEFRD_WTHLD ,DEFRD_WTHLD_USD ,EARNED_PREM ,EARNED_PREM_USD ,END_IBNR ,END_IBNR_USD ,EXCH_DIFF ,EXCH_DIFF_USD ,FND_HELD_LOSS ,FND_HELD_LOSS_USD ,FND_HELD_PREM ,FND_HELD_PREM_USD ,FND_RLSD_LOSS ,FND_RLSD_LOSS_USD ,FND_RLSD_PREM ,FND_RLSD_PREM_USD ,INTR_FND_GRSS ,INTR_FND_GRSS_USD ,INTR_FND_NET ,INTR_FND_NET_USD ,LOB_TOT ,LOB_TOT_USD ,LOSS_EXP_PAID ,LOSS_EXP_PAID_USD ,LOSS_PAID ,LOSS_PAID_USD ,LOSS_PORT_IN ,LOSS_PORT_IN_USD ,LOSS_PORT_OUT ,LOSS_PORT_OUT_USD ,MATH_RESRV ,MATH_RESRV_USD ,NET_BAL_AMT_ORIG ,NET_BAL_AMT_USD ,NO_CLM_RBT ,NO_CLM_RBT_USD ,OS_LOSS ,OS_LOSS_USD ,OS_LOSS_EXP ,OS_LOSS_EXP_USD ,OTHR_EXPNS ,OTHR_EXPNS_USD ,OVR_COMM ,OVR_COMM_USD ,PREM_PORT_IN ,PREM_PORT_IN_USD ,PREM_PORT_OUT ,PREM_PORT_OUT_USD ,PREM_TAX ,PREM_TAX_USD ,PROFIT_COMM_PAID ,PROFIT_COMM_PAID_USD ,PROV_COMM ,PROV_COMM_USD ,RPRT_IBNR ,RPRT_IBNR_USD ,STLMT_BAL ,STLMT_BAL_USD ,SLDNG_SCL_COMM ,SLDNG_SCL_COMM_USD ,TAX_NON_REFUND ,TAX_NON_REFUND_USD ,TAX_REFUND ,TAX_REFUND_USD ,TIRS_ACCT_BRKRG ,TIRS_ACCT_BRKRG_USD ,COMM ,COMM_USD ,TIRS_LAE ,TIRS_LAE_USD ,ULTMT_PREM ,ULTMT_PREM_USD ,UNERND_PREM ,UNERND_PREM_USD ,UNPD_AMT_ORIG ,UNPD_AMT_USD ,WRTN_PREM ,WRTN_PREM_USD ,ZRCH_CONTG_FND ,ZRCH_CONTG_FND_USD ,ZRCH_IBNR ,ZRCH_IBNR_USD ,SIGN_LN_PCT ,ACTL_SGN_LN_PCT ,ACTL_SGN_ORDER_PCT ,NET_WRTN_PREM ,NET_WRTN_PREM_USD ,SECTION_STATUS ,PREMIUM_TYPE ,REV_CD ,LOB_NAME ,PremiumFlag ,ProRataFlag ,MainChildFlag ,BYLINE_KEY_ORIGINAL ,BLENDED_EXCH_RATE ,RISK_LOC_CNTRY ,EARNED_PREM_BLENDED_USD ,UNERND_PREM_BLENDED_USD ,WRTN_PREM_BLENDED_USD ,OTHR_EXPNS_BLENDED_USD ,TAX_NON_REFUND_BLENDED_USD ,TIRS_ACCT_BRKRG_BLENDED_USD ,COMM_BLENDED_USD ,DAC_ASST_BLENDED_USD ,UEPR_ORIG_VIEW ,DAC_ASST_ORIG_VIEW ,ACCT_PERIOD ,ACCT_RGTN_DAY ,ACCT_RGTN_DAY_NEW ,solvency_II_regulatory_key)
		SELECT CONTRACT_OID ,CRTD_TIRS_ACCT_USR_OID ,LST_MOD_TIRS_ACCT_USR_OID ,PERM_TIRS_ACCT_USR_OID ,TIRS_ACCT_DOC_TYP_OID ,TIRS_ACCT_ACCT_FRM_DAY__O ,MONTH_ ,QUARTER ,YEAR_ ,TIRS_ACCT_ACCT_TO_DAY__OI ,MONT_1 ,QUART_1 ,YEA_1 ,TIRS_ACCT_CRTD_DAY__OID ,TIRS_ACCT_DUE_DAY__OID ,TIRS_ACCT_LAST_MOD_DAY__O ,TIRS_ACCT_PMNT_DAY__OID ,TIRS_ACCT_RCV_DAY__OID ,TIRS_ACCT_RGTN_DAY__OID ,TIRS_ORIG_TIRS_ORIG_CURR_ ,TIRS_SETT_TIRS_ORIG_CURR_ ,TRANSACTION_REFERENCE ,TRANSACTION_DATE ,DOCUMENT_NUMBER ,INVOICE_NUMBER ,BYLINE_KEY ,ANUT_RESRV ,ANUT_RESRV_USD ,BEGIN_IBNR ,BEGIN_IBNR_USD ,CASH_LOSS_ADV_AMT ,CASH_LOSS_ADV_AMT_USD ,CASH_LOSS_REFUND ,CASH_LOSS_REFUND_USD ,COM_ACCT_LOSS_REFUND ,COM_ACCT_LOSS_REFUND_USD ,COM_TOT ,COM_TOT_USD ,DAC_ASST ,DAC_ASST_USD ,DEFRD_COMM ,DEFRD_COMM_USD ,DEFRD_RLSD ,DEFRD_RLSD_USD ,DEFRD_WTHLD ,DEFRD_WTHLD_USD ,EARNED_PREM ,EARNED_PREM_USD ,END_IBNR ,END_IBNR_USD ,EXCH_DIFF ,EXCH_DIFF_USD ,FND_HELD_LOSS ,FND_HELD_LOSS_USD ,FND_HELD_PREM ,FND_HELD_PREM_USD ,FND_RLSD_LOSS ,FND_RLSD_LOSS_USD ,FND_RLSD_PREM ,FND_RLSD_PREM_USD ,INTR_FND_GRSS ,INTR_FND_GRSS_USD ,INTR_FND_NET ,INTR_FND_NET_USD ,LOB_TOT ,LOB_TOT_USD ,LOSS_EXP_PAID ,LOSS_EXP_PAID_USD ,LOSS_PAID ,LOSS_PAID_USD ,LOSS_PORT_IN ,LOSS_PORT_IN_USD ,LOSS_PORT_OUT ,LOSS_PORT_OUT_USD ,MATH_RESRV ,MATH_RESRV_USD ,NET_BAL_AMT_ORIG ,NET_BAL_AMT_USD ,NO_CLM_RBT ,NO_CLM_RBT_USD ,OS_LOSS ,OS_LOSS_USD ,OS_LOSS_EXP ,OS_LOSS_EXP_USD ,OTHR_EXPNS ,OTHR_EXPNS_USD ,OVR_COMM ,OVR_COMM_USD ,PREM_PORT_IN ,PREM_PORT_IN_USD ,PREM_PORT_OUT ,PREM_PORT_OUT_USD ,PREM_TAX ,PREM_TAX_USD ,PROFIT_COMM_PAID ,PROFIT_COMM_PAID_USD ,PROV_COMM ,PROV_COMM_USD ,RPRT_IBNR ,RPRT_IBNR_USD ,STLMT_BAL ,STLMT_BAL_USD ,SLDNG_SCL_COMM ,SLDNG_SCL_COMM_USD ,TAX_NON_REFUND ,TAX_NON_REFUND_USD ,TAX_REFUND ,TAX_REFUND_USD ,TIRS_ACCT_BRKRG ,TIRS_ACCT_BRKRG_USD ,COMM ,COMM_USD ,TIRS_LAE ,TIRS_LAE_USD ,ULTMT_PREM ,ULTMT_PREM_USD ,UNERND_PREM ,UNERND_PREM_USD ,UNPD_AMT_ORIG ,UNPD_AMT_USD ,WRTN_PREM ,WRTN_PREM_USD ,ZRCH_CONTG_FND ,ZRCH_CONTG_FND_USD ,ZRCH_IBNR ,ZRCH_IBNR_USD ,SIGN_LN_PCT ,ACTL_SGN_LN_PCT ,ACTL_SGN_ORDER_PCT ,NET_WRTN_PREM ,NET_WRTN_PREM_USD ,SECTION_STATUS ,PREMIUM_TYPE ,REV_CD ,LOB_NAME ,PremiumFlag ,ProRataFlag ,MainChildFlag ,BYLINE_KEY_ORIGINAL ,BLENDED_EXCH_RATE ,RISK_LOC_CNTRY ,EARNED_PREM_BLENDED_USD ,UNERND_PREM_BLENDED_USD ,WRTN_PREM_BLENDED_USD ,OTHR_EXPNS_BLENDED_USD ,TAX_NON_REFUND_BLENDED_USD ,TIRS_ACCT_BRKRG_BLENDED_USD ,COMM_BLENDED_USD ,DAC_ASST_BLENDED_USD ,UEPR_ORIG_VIEW ,DAC_ASST_ORIG_VIEW ,ACCT_PERIOD ,ACCT_RGTN_DAY ,ACCT_RGTN_DAY_NEW ,solvency_II_regulatory_key
		FROM EDW_PREPROD.insight.RS_RI_Acct_reconciliation


------------------------------------------------------------------------------------------------------
--   START OF CODE MOVED FROM PKG_ETL_Lloyds_Load_Map_Policy_Direct_RI_ATT_EDW AS  PART OF ECU-24  ---
------------------------------------------------------------------------------------------------------

DECLARE @new VARCHAR(10), @old VARCHAR(10)

SELECT  @old = BE_ID  FROM EDW_PREPROD..att_contract WHERE CONTRACT_REFERENCE = 'P01474E11A' AND END_DATE = '9999-12-31 00:00:00.000'

SELECT  @new = BE_ID  FROM EDW_PREPROD..att_contract WHERE CONTRACT_REFERENCE = 'P01474E12A' AND END_DATE = '9999-12-31 00:00:00.000'

UPDATE SRC_LLOYDS_DB.lloyds.RS_RI_ACCT_LLYDS SET CONTRACT_OID = @new WHERE CONTRACT_OID = @old AND TRANSACTION_DATE >= '2012-03-01'
UPDATE SRC_LLOYDS_DB.lloyds.RS_RI_ACCT_LLYDS_bkp SET CONTRACT_OID = @new WHERE CONTRACT_OID = @old AND TRANSACTION_DATE >= '2012-03-01'
UPDATE EDW_PREPROD.lloyds.RS_RI_ACCT_LLYDS SET CONTRACT_OID = @new WHERE CONTRACT_OID = @old AND TRANSACTION_DATE >= '2012-03-01'
UPDATE EDW_PREPROD.WHSUSR.RS_RI_ACCT SET CONTRACT_OID = @new WHERE CONTRACT_OID = @old AND TRANSACTION_DATE >= '2012-03-01'

SET @new = NULL
SET @old = NULL

SELECT  @old = BE_ID  FROM EDW_PREPROD..att_contract WHERE CONTRACT_REFERENCE = 'P01500D11A' AND END_DATE = '9999-12-31 00:00:00.000'

SELECT  @new = BE_ID  FROM EDW_PREPROD..att_contract WHERE CONTRACT_REFERENCE = 'P01500D12A' AND END_DATE = '9999-12-31 00:00:00.000'

UPDATE SRC_LLOYDS_DB.lloyds.RS_RI_ACCT_LLYDS SET CONTRACT_OID = @new WHERE CONTRACT_OID = @old AND TRANSACTION_DATE >= '2012-03-01'
UPDATE SRC_LLOYDS_DB.lloyds.RS_RI_ACCT_LLYDS_bkp SET CONTRACT_OID = @new WHERE CONTRACT_OID = @old AND TRANSACTION_DATE >= '2012-03-01'
UPDATE EDW_PREPROD.lloyds.RS_RI_ACCT_LLYDS SET CONTRACT_OID = @new WHERE CONTRACT_OID = @old AND TRANSACTION_DATE >= '2012-03-01'
UPDATE EDW_PREPROD.WHSUSR.RS_RI_ACCT SET CONTRACT_OID = @new WHERE CONTRACT_OID = @old AND TRANSACTION_DATE >= '2012-03-01'

SET @new = NULL
SET @old = NULL

SELECT  @old = BE_ID  FROM EDW_PREPROD..att_contract WHERE CONTRACT_REFERENCE = 'P01501L11A' AND END_DATE = '9999-12-31 00:00:00.000'

SELECT  @new = BE_ID  FROM EDW_PREPROD..att_contract WHERE CONTRACT_REFERENCE = 'P01501L12A' AND END_DATE = '9999-12-31 00:00:00.000'

UPDATE SRC_LLOYDS_DB.lloyds.RS_RI_ACCT_LLYDS SET CONTRACT_OID = @new WHERE CONTRACT_OID = @old AND TRANSACTION_DATE >= '2012-03-01'
UPDATE SRC_LLOYDS_DB.lloyds.RS_RI_ACCT_LLYDS_bkp SET CONTRACT_OID = @new WHERE CONTRACT_OID = @old AND TRANSACTION_DATE >= '2012-03-01'
UPDATE EDW_PREPROD.lloyds.RS_RI_ACCT_LLYDS SET CONTRACT_OID = @new WHERE CONTRACT_OID = @old AND TRANSACTION_DATE >= '2012-03-01'
UPDATE EDW_PREPROD.WHSUSR.RS_RI_ACCT SET CONTRACT_OID = @new WHERE CONTRACT_OID = @old AND TRANSACTION_DATE >= '2012-03-01'

SET @new = NULL
SET @old = NULL

SELECT  @old = BE_ID  FROM EDW_PREPROD..att_contract WHERE CONTRACT_REFERENCE = 'P01502A11A' AND END_DATE = '9999-12-31 00:00:00.000'

SELECT  @new = BE_ID  FROM EDW_PREPROD..att_contract WHERE CONTRACT_REFERENCE = 'P01502A12A' AND END_DATE = '9999-12-31 00:00:00.000'

UPDATE SRC_LLOYDS_DB.lloyds.RS_RI_ACCT_LLYDS SET CONTRACT_OID = @new WHERE CONTRACT_OID = @old AND TRANSACTION_DATE >= '2012-03-01'
UPDATE SRC_LLOYDS_DB.lloyds.RS_RI_ACCT_LLYDS_bkp SET CONTRACT_OID = @new WHERE CONTRACT_OID = @old AND TRANSACTION_DATE >= '2012-03-01'
UPDATE EDW_PREPROD.lloyds.RS_RI_ACCT_LLYDS SET CONTRACT_OID = @new WHERE CONTRACT_OID = @old AND TRANSACTION_DATE >= '2012-03-01'
UPDATE EDW_PREPROD.WHSUSR.RS_RI_ACCT SET CONTRACT_OID = @new WHERE CONTRACT_OID = @old AND TRANSACTION_DATE >= '2012-03-01'


UPDATE  EDW_PREPROD..MAP_CONTRACT
SET     END_DATE = '2012-05-31 00:00:00.000'
--SELECT * FROM EDW_PREPROD..MAP_CONTRACT 
WHERE   END_DATE = '9999-12-31 00:00:00.000'
        AND CONTRACT_REFERENCE IN ( 'p00031f11a', 'p01431v11a', 'p01447l11a',
                                    'p01448a11a', 'p01449h11a', 'p01450a11a' )
        AND UNDERWRITING_YEAR = '2012'

------------------------------------------------------------------------------------------------------
--   END OF CODE MOVED FROM PKG_ETL_Lloyds_Load_Map_Policy_Direct_RI_ATT_EDW AS  PART OF ECU-24  ---
------------------------------------------------------------------------------------------------------

		--set the source_key value
        UPDATE  EDW_PREPROD.WHSUSR.rs_ri_acct
		SET source_key = 1
        WHERE   CONTRACT_OID IN (
                SELECT  DISTINCT
                        MAP_CONTRACT.BE_ID COLLATE database_default
                FROM    EDW_PREPROD.dbo.MAP_CONTRACT
                WHERE   PLCY_SRC = 'OPENBOX' )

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

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	




