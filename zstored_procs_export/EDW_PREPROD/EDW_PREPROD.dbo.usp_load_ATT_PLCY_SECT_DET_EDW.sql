-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_load_ATT_PLCY_SECT_DET_EDW


CREATE  PROCEDURE [dbo].[usp_load_ATT_PLCY_SECT_DET_EDW]
AS
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF; 
	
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
        @v_object_name VARCHAR(50),
		@v_last_good_build_date DATETIME;
    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP;
	
	SELECT @v_last_good_build_date = control_value_date FROM edw2.build_control WHERE control_name ='_edw date' AND  is_active = 1

    BEGIN

        BEGIN TRY 
		            	
/******************************************************************************************************************************************************************/
            BEGIN TRANSACTION; 	
			 	
			
            MERGE dbo.ATT_PLCY_SECT_DET_EDW t
            USING
                 ( SELECT   old_be_id AS be_id ,
                            [start_date] ,
                            [end_date] ,
                            [be_name] ,
                            [plcy_sect_det_cd] ,
                            [mstr_plcy_cd] ,
                            [sir_trigger_text] ,
                            [aal_text] ,
                            [plcy_sd_end_nbr] ,
                            [plcy_sd_capt] ,
                            [retention_exch_rt] ,
                            [retention_defense_in_out] ,
                            [retention_limits_per_loc] ,
                            [ri_limit] ,
                            [ri_deductible] ,
                            [ri_exchange_rate] ,
                            [sir_limit] ,
                            [sir_trigger] ,
                            [sir_exch_rt] ,
                            [sir_desc_1] ,
                            [sir_desc_2] ,
                            [agg_sublimit_amt] ,
                            [agg_sublimit_exch_rt] ,
                            [agg_sublimit_part_of] ,
                            [agg_sublimit_attach] ,
                            [agg_sublimit_def_in_out] ,
                            [agg_sublimit_per_loc] ,
                            [non_terr_premium_100_pct] ,
                            [awac_non_terrorism_prem] ,
                            [terr_premium_100_pct] ,
                            [terr_exch_rt] ,
                            [awac_terr_premium] ,
                            [tiv] ,
                            [tiv_exch_rt] ,
                            [account_description] ,
                            [total_awac_g_lim] ,
                            [total_100_pct_premium] ,
                            [gross_limit_usd] ,
                            [total_100_pct_premium_usd] ,
                            [total_awac_premium_orig] ,
                            [total_awac_premium_usd] ,
                            [total_nbr_of_layers] ,
                            [awac_pct_total] ,
                            [wind_occ_limit] ,
                            [wind_agg_limit] ,
                            [wind_ded] ,
                            [wind_pd] ,
                            [wind_zone] ,
                            [wind_bi] ,
                            [wind_pct_ded] ,
                            [wind_min_ded] ,
                            [wind_max_ded] ,
                            [wind_exch_rt] ,
                            [extra_expense] ,
                            [extra_expense_exch_rt] ,
                            [alt_exp_us] ,
                            [alt_exp_row] ,
                            [layer_number] ,
                            [alt_exposure_base_units] ,
                            [flood_occ_limit] ,
                            [flood_agg_limit] ,
                            [flood_ded] ,
                            [flood_exch_rt] ,
                            [flood_pd] ,
                            [flood_zone] ,
                            [flood_bi] ,
                            [flood_pct_ded] ,
                            [flood_min_ded] ,
                            [flood_max_ded] ,
                            [cntnt_val] ,
                            [cntnt_val_usd] ,
                            [bi_val] ,
                            [bi_value_usd] ,
                            [caeq_val] ,
                            [caeq_val_usd] ,
                            [fl_tx_wind_val] ,
                            [fl_tx_wind_val_usd] ,
                            [caeq_flg] ,
                            [eq_flg] ,
                            [flood_flg] ,
                            [dic_flg] ,
                            [mb_flg] ,
                            [net_only_flg] ,
                            [sd_orig_curr] ,
                            [agg_liab_limit] ,
                            [agg_liab_part_of] ,
                            [agg_liab_attach] ,
                            [agg_liab_defense_inout] ,
                            [agg_liab_eq] ,
                            [agg_liab_limits_per_loc] ,
                            [agg_liab_retention] ,
                            [agg_liab_desc_01] ,
                            [agg_liab_desc_02] ,
                            [agg_liab_exch_rt] ,
                            [awac_layer_alae] ,
                            [ul_layer_alae] ,
                            [sir_layer_alae] ,
                            [aop_sublimit] ,
                            [aop_aggregate_limit] ,
                            [aop_deductible] ,
                            [aop_deduct_type] ,
                            [aop_exch_rt] ,
                            [aop_pd] ,
                            [aop_zone] ,
                            [aop_bi] ,
                            [aop_pct_ded] ,
                            [aop_min_deductible] ,
                            [aop_max_deductible] ,
                            [acct_values_orig] ,
                            [rate_change] ,
                            [bii_limit] ,
                            [bii_exch_rt] ,
                            [bii_min] ,
                            [bii_max] ,
                            [bldg_limit] ,
                            [bldg_min] ,
                            [bldg_max] ,
                            [bldg_exch_rt] ,
                            [ca_eq_acct_values_orig] ,
                            [reason_i_exposed_awac] ,
                            [contents_limit] ,
                            [contents_min] ,
                            [contents_max] ,
                            [contents_exch_rt] ,
                            [loss_record_5_year_] ,
                            [pollution_code] ,
                            [type_of_count] ,
                            [eff_rate_change] ,
                            [industry_class] ,
                            [plcy_sd_recur_flg] ,
                            [plcy_sd_flg_5] ,
                            [plcy_sd_flg_6] ,
                            [awac_part_lyr] ,
                            [ff_comp_nm] ,
                            [ff_plcy_nbr] ,
                            [ff_eff_dt] ,
                            [ff_exp_dt] ,
                            [ff_per_clm_amt] ,
                            [ff_ann_agg] ,
                            [ff_prem] ,
                            [ff_plcy_form] ,
                            [days_til_prem_due] ,
                            [ext_rptng_prd] ,
                            [fl_tx_acct_values_orig] ,
                            [aal] ,
                            [fl_tx_exch_rt] ,
                            [info] ,
                            [reinstatement_type] ,
                            [reinstatement_number] ,
                            [info_exch_rt] ,
                            [mach_brkdwn_sublimit] ,
                            [mach_brkdwn_agg_limit] ,
                            [mach_brkdwn_ded] ,
                            [mach_brkdwn_ded_type] ,
                            [mach_brkdwn_pd] ,
                            [mach_brkdwn_zone] ,
                            [mach_brkdwn_bi] ,
                            [mach_brkdwn_pct_ded] ,
                            [mach_brkdwn_min_ded] ,
                            [mach_brkdwn_max_ded] ,
                            [mach_brkdwn_exch_rt] ,
                            [occ_limit] ,
                            [occ_part_of] ,
                            [occ_attach] ,
                            [occ_exch_rt] ,
                            [occ_defense_in_out] ,
                            [occ_limits_per_loc] ,
                            [occ_flood] ,
                            [dic] ,
                            [premium_100_pct] ,
                            [mb] ,
                            [occ_retention] ,
                            [awac_pct] ,
                            [eo_pct] ,
                            [non_pay_cancel] ,
                            [do_pct] ,
                            [other_pct] ,
                            [occ_layer_nbr] ,
                            [occ_desc_1] ,
                            [blended_other_description] ,
                            [occ_coverage] ,
                            [occ_desc_2] ,
                            [occ_other_coverage] ,
                            [ded_limit] ,
                            [ded_min] ,
                            [ded_max] ,
                            [dede_exch_rt] ,
                            [prop_dmg_acct_values_orig] ,
                            [average_rates] ,
                            [prop_dmg_exch_rt] ,
                            [premium_adjust_freq] ,
                            [eq_occ_limit] ,
                            [eq_agg_limit] ,
                            [eq_ded] ,
                            [eq_exch_rt] ,
                            [eq_pd] ,
                            [eq_zone] ,
                            [eq_bi] ,
                            [eq_pct_ded] ,
                            [eq_min_ded] ,
                            [eq_max_ded] ,
                            [per_occ_retention] ,
                            [agg_retention] ,
                            [DR_AUTO_ATTACH] ,
                            [DR_AUTO_PRIMARY_LIMIT] ,
                            [DR_PREMOPS_ATTACH] ,
                            [DR_PREMOPS_PRIMARY_LIMIT] ,
                            [DR_PRODUCT_ATTACH] ,
                            [DR_PRODUCT_PRIMARY_LIMIT] ,
                            [DR_POLLUTION_ATTACH] ,
                            [DR_POLLUTION_PRIMARY_LIMIT] ,
                            [PLCY_CD],
                            a.old_be_id
                  FROM      [cognos].[att_plcy_sect_det] a
                  WHERE     a.end_date = '12-31-9999' 
				  AND       a.START_DATE >= @v_last_good_build_date-2
				  --AND      (a.source_key > 1 or a.source_key = 0)  -- Not needed any more.
                ) AS s
            ON t.BE_ID = s.old_be_id 
            WHEN MATCHED 
                --AND (t.BE_ID LIKE 'D%' or t.BE_ID LIKE 'P%') THEN
				AND (t.BE_ID LIKE 'D%' or t.BE_ID LIKE 'P%' or t.BE_ID LIKE 'L%') THEN
                UPDATE SET
                         START_DATE = s.START_DATE ,
                         END_DATE = s.END_DATE ,
                         BE_NAME = s.BE_NAME ,
                         PLCY_SECT_DET_CD = s.PLCY_SECT_DET_CD ,
                         MSTR_PLCY_CD = s.MSTR_PLCY_CD ,
                         SIR_TRIGGER_TEXT = s.SIR_TRIGGER_TEXT ,
                         AAL_TEXT = s.AAL_TEXT ,
                         PLCY_SD_END_NBR = s.PLCY_SD_END_NBR ,
                         PLCY_SD_CAPT = s.PLCY_SD_CAPT ,
                         RETENTION_EXCH_RT = s.RETENTION_EXCH_RT ,
                         RETENTION_DEFENSE_IN_OUT = s.RETENTION_DEFENSE_IN_OUT ,
                         RETENTION_LIMITS_PER_LOC = s.RETENTION_LIMITS_PER_LOC ,
                         RI_LIMIT = s.RI_LIMIT ,
                         RI_DEDUCTIBLE = s.RI_DEDUCTIBLE ,
                         RI_EXCHANGE_RATE = s.RI_EXCHANGE_RATE ,
                         SIR_LIMIT = s.SIR_LIMIT ,
                         SIR_TRIGGER = s.SIR_TRIGGER ,
                         SIR_EXCH_RT = s.SIR_EXCH_RT ,
                         SIR_DESC_1 = s.SIR_DESC_1 ,
                         SIR_DESC_2 = s.SIR_DESC_2 ,
                         AGG_SUBLIMIT_AMT = s.AGG_SUBLIMIT_AMT ,
                         AGG_SUBLIMIT_EXCH_RT = s.AGG_SUBLIMIT_EXCH_RT ,
                         AGG_SUBLIMIT_PART_OF = s.AGG_SUBLIMIT_PART_OF ,
                         AGG_SUBLIMIT_ATTACH = s.AGG_SUBLIMIT_ATTACH ,
                         AGG_SUBLIMIT_DEF_IN_OUT = s.AGG_SUBLIMIT_DEF_IN_OUT ,
                         AGG_SUBLIMIT_PER_LOC = s.AGG_SUBLIMIT_PER_LOC ,
                         NON_TERR_PREMIUM_100_PCT = s.NON_TERR_PREMIUM_100_PCT ,
                         AWAC_NON_TERRORISM_PREM = s.AWAC_NON_TERRORISM_PREM ,
                         TERR_PREMIUM_100_PCT = s.TERR_PREMIUM_100_PCT ,
                         TERR_EXCH_RT = s.TERR_EXCH_RT ,
                         AWAC_TERR_PREMIUM = s.AWAC_TERR_PREMIUM ,
                         TIV = s.TIV ,
                         TIV_EXCH_RT = s.TIV_EXCH_RT ,
                         ACCOUNT_DESCRIPTION = s.ACCOUNT_DESCRIPTION ,
                         TOTAL_AWAC_G_LIM = s.TOTAL_AWAC_G_LIM ,
                         TOTAL_100_PCT_PREMIUM = s.TOTAL_100_PCT_PREMIUM ,
                         GROSS_LIMIT_USD = s.GROSS_LIMIT_USD ,
                         TOTAL_100_PCT_PREMIUM_USD = s.TOTAL_100_PCT_PREMIUM_USD ,
                         TOTAL_AWAC_PREMIUM_ORIG = s.TOTAL_AWAC_PREMIUM_ORIG ,
                         TOTAL_AWAC_PREMIUM_USD = s.TOTAL_AWAC_PREMIUM_USD ,
                         TOTAL_NBR_OF_LAYERS = s.TOTAL_NBR_OF_LAYERS ,
                         AWAC_PCT_TOTAL = s.AWAC_PCT_TOTAL ,
                         WIND_OCC_LIMIT = s.WIND_OCC_LIMIT ,
                         WIND_AGG_LIMIT = s.WIND_AGG_LIMIT ,
                         WIND_DED = s.WIND_DED ,
                         WIND_PD = s.WIND_PD ,
                         WIND_ZONE = s.WIND_ZONE ,
                         WIND_BI = s.WIND_BI ,
                         WIND_PCT_DED = s.WIND_PCT_DED ,
                         WIND_MIN_DED = s.WIND_MIN_DED ,
                         WIND_MAX_DED = s.WIND_MAX_DED ,
                         WIND_EXCH_RT = s.WIND_EXCH_RT ,
                         EXTRA_EXPENSE = s.EXTRA_EXPENSE ,
                         EXTRA_EXPENSE_EXCH_RT = s.EXTRA_EXPENSE_EXCH_RT ,
                         ALT_EXP_US = s.ALT_EXP_US ,
                         ALT_EXP_ROW = s.ALT_EXP_ROW ,
                         LAYER_NUMBER = s.LAYER_NUMBER ,
                         ALT_EXPOSURE_BASE_UNITS = s.ALT_EXPOSURE_BASE_UNITS ,
                         FLOOD_OCC_LIMIT = s.FLOOD_OCC_LIMIT ,
                         FLOOD_AGG_LIMIT = s.FLOOD_AGG_LIMIT ,
                         FLOOD_DED = s.FLOOD_DED ,
                         FLOOD_EXCH_RT = s.FLOOD_EXCH_RT ,
                         FLOOD_PD = s.FLOOD_PD ,
                         FLOOD_ZONE = s.FLOOD_ZONE ,
                         FLOOD_BI = s.FLOOD_BI ,
                         FLOOD_PCT_DED = s.FLOOD_PCT_DED ,
                         FLOOD_MIN_DED = s.FLOOD_MIN_DED ,
                         FLOOD_MAX_DED = s.FLOOD_MAX_DED ,
                         CNTNT_VAL = s.CNTNT_VAL ,
                         CNTNT_VAL_USD = s.CNTNT_VAL_USD ,
                         BI_VAL = s.BI_VAL ,
                         BI_VALUE_USD = s.BI_VALUE_USD ,
                         CAEQ_VAL = s.CAEQ_VAL ,
                         CAEQ_VAL_USD = s.CAEQ_VAL_USD ,
                         FL_TX_WIND_VAL = s.FL_TX_WIND_VAL ,
                         FL_TX_WIND_VAL_USD = s.FL_TX_WIND_VAL_USD ,
                         CAEQ_FLG = s.CAEQ_FLG ,
                         EQ_FLG = s.EQ_FLG ,
                         FLOOD_FLG = s.FLOOD_FLG ,
                         DIC_FLG = s.DIC_FLG ,
                         MB_FLG = s.MB_FLG ,
                         NET_ONLY_FLG = s.NET_ONLY_FLG ,
                         SD_ORIG_CURR = s.SD_ORIG_CURR ,
                         AGG_LIAB_LIMIT = s.AGG_LIAB_LIMIT ,
                         AGG_LIAB_PART_OF = s.AGG_LIAB_PART_OF ,
                         AGG_LIAB_ATTACH = s.AGG_LIAB_ATTACH ,
                         AGG_LIAB_DEFENSE_INOUT = s.AGG_LIAB_DEFENSE_INOUT ,
                         AGG_LIAB_EQ = s.AGG_LIAB_EQ ,
                         AGG_LIAB_LIMITS_PER_LOC = s.AGG_LIAB_LIMITS_PER_LOC ,
                         AGG_LIAB_RETENTION = s.AGG_LIAB_RETENTION ,
                         AGG_LIAB_DESC_01 = s.AGG_LIAB_DESC_01 ,
                         AGG_LIAB_DESC_02 = s.AGG_LIAB_DESC_02 ,
                         AGG_LIAB_EXCH_RT = s.AGG_LIAB_EXCH_RT ,
                         AWAC_LAYER_ALAE = s.AWAC_LAYER_ALAE ,
                         UL_LAYER_ALAE = s.UL_LAYER_ALAE ,
                         SIR_LAYER_ALAE = s.SIR_LAYER_ALAE ,
                         AOP_SUBLIMIT = s.AOP_SUBLIMIT ,
                         AOP_AGGREGATE_LIMIT = s.AOP_AGGREGATE_LIMIT ,
                         AOP_DEDUCTIBLE = s.AOP_DEDUCTIBLE ,
                         AOP_DEDUCT_TYPE = s.AOP_DEDUCT_TYPE ,
                         AOP_EXCH_RT = s.AOP_EXCH_RT ,
                         AOP_PD = s.AOP_PD ,
                         AOP_ZONE = s.AOP_ZONE ,
                         AOP_BI = s.AOP_BI ,
                         AOP_PCT_DED = s.AOP_PCT_DED ,
                         AOP_MIN_DEDUCTIBLE = s.AOP_MIN_DEDUCTIBLE ,
                         AOP_MAX_DEDUCTIBLE = s.AOP_MAX_DEDUCTIBLE ,
                         ACCT_VALUES_ORIG = s.ACCT_VALUES_ORIG ,
                         RATE_CHANGE = s.RATE_CHANGE ,
                         BII_LIMIT = s.BII_LIMIT ,
                         BII_EXCH_RT = s.BII_EXCH_RT ,
                         BII_MIN = s.BII_MIN ,
                         BII_MAX = s.BII_MAX ,
                         BLDG_LIMIT = s.BLDG_LIMIT ,
                         BLDG_MIN = s.BLDG_MIN ,
                         BLDG_MAX = s.BLDG_MAX ,
                         BLDG_EXCH_RT = s.BLDG_EXCH_RT ,
                         CA_EQ_ACCT_VALUES_ORIG = s.CA_EQ_ACCT_VALUES_ORIG ,
                         REASON_I_EXPOSED_AWAC = s.REASON_I_EXPOSED_AWAC ,
                         CONTENTS_LIMIT = s.CONTENTS_LIMIT ,
                         CONTENTS_MIN = s.CONTENTS_MIN ,
                         CONTENTS_MAX = s.CONTENTS_MAX ,
                         CONTENTS_EXCH_RT = s.CONTENTS_EXCH_RT ,
                         LOSS_RECORD_5_YEAR_ = s.LOSS_RECORD_5_YEAR_ ,
                         POLLUTION_CODE = s.POLLUTION_CODE ,
                         TYPE_OF_COUNT = s.TYPE_OF_COUNT ,
                         EFF_RATE_CHANGE = s.EFF_RATE_CHANGE ,
                         INDUSTRY_CLASS = s.INDUSTRY_CLASS ,
                         PLCY_SD_RECUR_FLG = s.PLCY_SD_RECUR_FLG ,
                         PLCY_SD_FLG_5 = s.PLCY_SD_FLG_5 ,
                         PLCY_SD_FLG_6 = s.PLCY_SD_FLG_6 ,
                         AWAC_PART_LYR = s.AWAC_PART_LYR ,
                         FF_COMP_NM = s.FF_COMP_NM ,
                         FF_PLCY_NBR = s.FF_PLCY_NBR ,
                         FF_EFF_DT = s.FF_EFF_DT ,
                         FF_EXP_DT = s.FF_EXP_DT ,
                         FF_PER_CLM_AMT = s.FF_PER_CLM_AMT ,
                         FF_ANN_AGG = s.FF_ANN_AGG ,
                         FF_PREM = s.FF_PREM ,
                         FF_PLCY_FORM = s.FF_PLCY_FORM ,
                         DAYS_TIL_PREM_DUE = s.DAYS_TIL_PREM_DUE ,
                         EXT_RPTNG_PRD = s.EXT_RPTNG_PRD ,
                         FL_TX_ACCT_VALUES_ORIG = s.FL_TX_ACCT_VALUES_ORIG ,
                         AAL = s.AAL ,
                         FL_TX_EXCH_RT = s.FL_TX_EXCH_RT ,
                         INFO = s.INFO ,
                         REINSTATEMENT_TYPE = s.REINSTATEMENT_TYPE ,
                         REINSTATEMENT_NUMBER = s.REINSTATEMENT_NUMBER ,
                         INFO_EXCH_RT = s.INFO_EXCH_RT ,
                         MACH_BRKDWN_SUBLIMIT = s.MACH_BRKDWN_SUBLIMIT ,
                         MACH_BRKDWN_AGG_LIMIT = s.MACH_BRKDWN_AGG_LIMIT ,
                         MACH_BRKDWN_DED = s.MACH_BRKDWN_DED ,
                         MACH_BRKDWN_DED_TYPE = s.MACH_BRKDWN_DED_TYPE ,
                         MACH_BRKDWN_PD = s.MACH_BRKDWN_PD ,
                         MACH_BRKDWN_ZONE = s.MACH_BRKDWN_ZONE ,
                         MACH_BRKDWN_BI = s.MACH_BRKDWN_BI ,
                         MACH_BRKDWN_PCT_DED = s.MACH_BRKDWN_PCT_DED ,
                         MACH_BRKDWN_MIN_DED = s.MACH_BRKDWN_MIN_DED ,
                         MACH_BRKDWN_MAX_DED = s.MACH_BRKDWN_MAX_DED ,
                         MACH_BRKDWN_EXCH_RT = s.MACH_BRKDWN_EXCH_RT ,
                         OCC_LIMIT = s.OCC_LIMIT ,
                         OCC_PART_OF = s.OCC_PART_OF ,
                         OCC_ATTACH = s.OCC_ATTACH ,
                         OCC_EXCH_RT = s.OCC_EXCH_RT ,
                         OCC_DEFENSE_IN_OUT = s.OCC_DEFENSE_IN_OUT ,
                         OCC_LIMITS_PER_LOC = s.OCC_LIMITS_PER_LOC ,
                         OCC_FLOOD = s.OCC_FLOOD ,
                         DIC = s.DIC ,
                         PREMIUM_100_PCT = s.PREMIUM_100_PCT ,
                         MB = s.MB ,
                         OCC_RETENTION = s.OCC_RETENTION ,
                         AWAC_PCT = s.AWAC_PCT ,
                         EO_PCT = s.EO_PCT ,
                         NON_PAY_CANCEL = s.NON_PAY_CANCEL ,
                         DO_PCT = s.DO_PCT ,
                         OTHER_PCT = s.OTHER_PCT ,
                         OCC_LAYER_NBR = s.OCC_LAYER_NBR ,
                         OCC_DESC_1 = s.OCC_DESC_1 ,
                         BLENDED_OTHER_DESCRIPTION = s.BLENDED_OTHER_DESCRIPTION ,
                         OCC_COVERAGE = s.OCC_COVERAGE ,
                         OCC_DESC_2 = s.OCC_DESC_2 ,
                         OCC_OTHER_COVERAGE = s.OCC_OTHER_COVERAGE ,
                         DED_LIMIT = s.DED_LIMIT ,
                         DED_MIN = s.DED_MIN ,
                         DED_MAX = s.DED_MAX ,
                         DEDE_EXCH_RT = s.DEDE_EXCH_RT ,
                         PROP_DMG_ACCT_VALUES_ORIG = s.PROP_DMG_ACCT_VALUES_ORIG ,
                         AVERAGE_RATES = s.AVERAGE_RATES ,
                         PROP_DMG_EXCH_RT = s.PROP_DMG_EXCH_RT ,
                         PREMIUM_ADJUST_FREQ = s.PREMIUM_ADJUST_FREQ ,
                         EQ_OCC_LIMIT = s.EQ_OCC_LIMIT ,
                         EQ_AGG_LIMIT = s.EQ_AGG_LIMIT ,
                         EQ_DED = s.EQ_DED ,
                         EQ_EXCH_RT = s.EQ_EXCH_RT ,
                         EQ_PD = s.EQ_PD ,
                         EQ_ZONE = s.EQ_ZONE ,
                         EQ_BI = s.EQ_BI ,
                         EQ_PCT_DED = s.EQ_PCT_DED ,
                         EQ_MIN_DED = s.EQ_MIN_DED ,
                         EQ_MAX_DED = s.EQ_MAX_DED ,
                         PER_OCC_RETENTION = s.PER_OCC_RETENTION ,
                         AGG_RETENTION = s.AGG_RETENTION ,
                         DR_AUTO_ATTACH = s.DR_AUTO_ATTACH ,
                         DR_AUTO_PRIMARY_LIMIT = s.DR_AUTO_PRIMARY_LIMIT ,
                         DR_PREMOPS_ATTACH = s.DR_PREMOPS_ATTACH ,
                         DR_PREMOPS_PRIMARY_LIMIT = s.DR_PREMOPS_PRIMARY_LIMIT ,
                         DR_PRODUCT_ATTACH = s.DR_PRODUCT_ATTACH ,
                         DR_PRODUCT_PRIMARY_LIMIT = s.DR_PRODUCT_PRIMARY_LIMIT ,
                         DR_POLLUTION_ATTACH = s.DR_POLLUTION_ATTACH ,
                         DR_POLLUTION_PRIMARY_LIMIT = s.DR_POLLUTION_PRIMARY_LIMIT ,
                         PLCY_CD = s.PLCY_CD
            WHEN NOT MATCHED THEN
                INSERT ( BE_ID ,
                         START_DATE ,
                         END_DATE ,
                         BE_NAME ,
                         PLCY_SECT_DET_CD ,
                         MSTR_PLCY_CD ,
                         SIR_TRIGGER_TEXT ,
                         AAL_TEXT ,
                         PLCY_SD_END_NBR ,
                         PLCY_SD_CAPT ,
                         RETENTION_EXCH_RT ,
                         RETENTION_DEFENSE_IN_OUT ,
                         RETENTION_LIMITS_PER_LOC ,
                         RI_LIMIT ,
                         RI_DEDUCTIBLE ,
                         RI_EXCHANGE_RATE ,
                         SIR_LIMIT ,
                         SIR_TRIGGER ,
                         SIR_EXCH_RT ,
                         SIR_DESC_1 ,
                         SIR_DESC_2 ,
                         AGG_SUBLIMIT_AMT ,
                         AGG_SUBLIMIT_EXCH_RT ,
                         AGG_SUBLIMIT_PART_OF ,
                         AGG_SUBLIMIT_ATTACH ,
                         AGG_SUBLIMIT_DEF_IN_OUT ,
                         AGG_SUBLIMIT_PER_LOC ,
                         NON_TERR_PREMIUM_100_PCT ,
                         AWAC_NON_TERRORISM_PREM ,
                         TERR_PREMIUM_100_PCT ,
                         TERR_EXCH_RT ,
                         AWAC_TERR_PREMIUM ,
                         TIV ,
                         TIV_EXCH_RT ,
                         ACCOUNT_DESCRIPTION ,
                         TOTAL_AWAC_G_LIM ,
                         TOTAL_100_PCT_PREMIUM ,
                         GROSS_LIMIT_USD ,
                         TOTAL_100_PCT_PREMIUM_USD ,
                         TOTAL_AWAC_PREMIUM_ORIG ,
                         TOTAL_AWAC_PREMIUM_USD ,
                         TOTAL_NBR_OF_LAYERS ,
                         AWAC_PCT_TOTAL ,
                         WIND_OCC_LIMIT ,
                         WIND_AGG_LIMIT ,
                         WIND_DED ,
                         WIND_PD ,
                         WIND_ZONE ,
                         WIND_BI ,
                         WIND_PCT_DED ,
                         WIND_MIN_DED ,
                         WIND_MAX_DED ,
                         WIND_EXCH_RT ,
                         EXTRA_EXPENSE ,
                         EXTRA_EXPENSE_EXCH_RT ,
                         ALT_EXP_US ,
                         ALT_EXP_ROW ,
                         LAYER_NUMBER ,
                         ALT_EXPOSURE_BASE_UNITS ,
                         FLOOD_OCC_LIMIT ,
                         FLOOD_AGG_LIMIT ,
                         FLOOD_DED ,
                         FLOOD_EXCH_RT ,
                         FLOOD_PD ,
                         FLOOD_ZONE ,
                         FLOOD_BI ,
                         FLOOD_PCT_DED ,
                         FLOOD_MIN_DED ,
                         FLOOD_MAX_DED ,
                         CNTNT_VAL ,
                         CNTNT_VAL_USD ,
                         BI_VAL ,
                         BI_VALUE_USD ,
                         CAEQ_VAL ,
                         CAEQ_VAL_USD ,
                         FL_TX_WIND_VAL ,
                         FL_TX_WIND_VAL_USD ,
                         CAEQ_FLG ,
                         EQ_FLG ,
                         FLOOD_FLG ,
                         DIC_FLG ,
                         MB_FLG ,
                         NET_ONLY_FLG ,
                         SD_ORIG_CURR ,
                         AGG_LIAB_LIMIT ,
                         AGG_LIAB_PART_OF ,
                         AGG_LIAB_ATTACH ,
                         AGG_LIAB_DEFENSE_INOUT ,
                         AGG_LIAB_EQ ,
                         AGG_LIAB_LIMITS_PER_LOC ,
                         AGG_LIAB_RETENTION ,
                         AGG_LIAB_DESC_01 ,
                         AGG_LIAB_DESC_02 ,
                         AGG_LIAB_EXCH_RT ,
                         AWAC_LAYER_ALAE ,
                         UL_LAYER_ALAE ,
                         SIR_LAYER_ALAE ,
                         AOP_SUBLIMIT ,
                         AOP_AGGREGATE_LIMIT ,
                         AOP_DEDUCTIBLE ,
                         AOP_DEDUCT_TYPE ,
                         AOP_EXCH_RT ,
                         AOP_PD ,
                         AOP_ZONE ,
                         AOP_BI ,
                         AOP_PCT_DED ,
                         AOP_MIN_DEDUCTIBLE ,
                         AOP_MAX_DEDUCTIBLE ,
                         ACCT_VALUES_ORIG ,
                         RATE_CHANGE ,
                         BII_LIMIT ,
                         BII_EXCH_RT ,
                         BII_MIN ,
                         BII_MAX ,
                         BLDG_LIMIT ,
                         BLDG_MIN ,
                         BLDG_MAX ,
                         BLDG_EXCH_RT ,
                         CA_EQ_ACCT_VALUES_ORIG ,
                         REASON_I_EXPOSED_AWAC ,
                         CONTENTS_LIMIT ,
                         CONTENTS_MIN ,
                         CONTENTS_MAX ,
                         CONTENTS_EXCH_RT ,
                         LOSS_RECORD_5_YEAR_ ,
                         POLLUTION_CODE ,
                         TYPE_OF_COUNT ,
                         EFF_RATE_CHANGE ,
                         INDUSTRY_CLASS ,
                         PLCY_SD_RECUR_FLG ,
                         PLCY_SD_FLG_5 ,
                         PLCY_SD_FLG_6 ,
                         AWAC_PART_LYR ,
                         FF_COMP_NM ,
                         FF_PLCY_NBR ,
                         FF_EFF_DT ,
                         FF_EXP_DT ,
                         FF_PER_CLM_AMT ,
                         FF_ANN_AGG ,
                         FF_PREM ,
                         FF_PLCY_FORM ,
                         DAYS_TIL_PREM_DUE ,
                         EXT_RPTNG_PRD ,
                         FL_TX_ACCT_VALUES_ORIG ,
                         AAL ,
                         FL_TX_EXCH_RT ,
                         INFO ,
                         REINSTATEMENT_TYPE ,
                         REINSTATEMENT_NUMBER ,
                         INFO_EXCH_RT ,
                         MACH_BRKDWN_SUBLIMIT ,
                         MACH_BRKDWN_AGG_LIMIT ,
                         MACH_BRKDWN_DED ,
                         MACH_BRKDWN_DED_TYPE ,
                         MACH_BRKDWN_PD ,
                         MACH_BRKDWN_ZONE ,
                         MACH_BRKDWN_BI ,
                         MACH_BRKDWN_PCT_DED ,
                         MACH_BRKDWN_MIN_DED ,
                         MACH_BRKDWN_MAX_DED ,
                         MACH_BRKDWN_EXCH_RT ,
                         OCC_LIMIT ,
                         OCC_PART_OF ,
                         OCC_ATTACH ,
                         OCC_EXCH_RT ,
                         OCC_DEFENSE_IN_OUT ,
                         OCC_LIMITS_PER_LOC ,
                         OCC_FLOOD ,
                         DIC ,
                         PREMIUM_100_PCT ,
                         MB ,
                         OCC_RETENTION ,
                         AWAC_PCT ,
                         EO_PCT ,
                         NON_PAY_CANCEL ,
                         DO_PCT ,
                         OTHER_PCT ,
                         OCC_LAYER_NBR ,
                         OCC_DESC_1 ,
                         BLENDED_OTHER_DESCRIPTION ,
                         OCC_COVERAGE ,
                         OCC_DESC_2 ,
                         OCC_OTHER_COVERAGE ,
                         DED_LIMIT ,
                         DED_MIN ,
                         DED_MAX ,
                         DEDE_EXCH_RT ,
                         PROP_DMG_ACCT_VALUES_ORIG ,
                         AVERAGE_RATES ,
                         PROP_DMG_EXCH_RT ,
                         PREMIUM_ADJUST_FREQ ,
                         EQ_OCC_LIMIT ,
                         EQ_AGG_LIMIT ,
                         EQ_DED ,
                         EQ_EXCH_RT ,
                         EQ_PD ,
                         EQ_ZONE ,
                         EQ_BI ,
                         EQ_PCT_DED ,
                         EQ_MIN_DED ,
                         EQ_MAX_DED ,
                         PER_OCC_RETENTION ,
                         AGG_RETENTION ,
                         DR_AUTO_ATTACH ,
                         DR_AUTO_PRIMARY_LIMIT ,
                         DR_PREMOPS_ATTACH ,
                         DR_PREMOPS_PRIMARY_LIMIT ,
                         DR_PRODUCT_ATTACH ,
                         DR_PRODUCT_PRIMARY_LIMIT ,
                         DR_POLLUTION_ATTACH ,
                         DR_POLLUTION_PRIMARY_LIMIT ,
                         PLCY_CD

                       )
                VALUES ( s.be_id ,
                         s.START_DATE ,
                         s.END_DATE ,
                         s.BE_NAME ,
                         s.PLCY_SECT_DET_CD ,
                         s.MSTR_PLCY_CD ,
                         s.SIR_TRIGGER_TEXT ,
                         s.AAL_TEXT ,
                         s.PLCY_SD_END_NBR ,
                         s.PLCY_SD_CAPT ,
                         s.RETENTION_EXCH_RT ,
                         s.RETENTION_DEFENSE_IN_OUT ,
                         s.RETENTION_LIMITS_PER_LOC ,
                         s.RI_LIMIT ,
                         s.RI_DEDUCTIBLE ,
                         s.RI_EXCHANGE_RATE ,
                         s.SIR_LIMIT ,
                         s.SIR_TRIGGER ,
                         s.SIR_EXCH_RT ,
                         s.SIR_DESC_1 ,
                         s.SIR_DESC_2 ,
                         s.AGG_SUBLIMIT_AMT ,
                         s.AGG_SUBLIMIT_EXCH_RT ,
                         s.AGG_SUBLIMIT_PART_OF ,
                         s.AGG_SUBLIMIT_ATTACH ,
                         s.AGG_SUBLIMIT_DEF_IN_OUT ,
                         s.AGG_SUBLIMIT_PER_LOC ,
                         s.NON_TERR_PREMIUM_100_PCT ,
                         s.AWAC_NON_TERRORISM_PREM ,
                         s.TERR_PREMIUM_100_PCT ,
                         s.TERR_EXCH_RT ,
                         s.AWAC_TERR_PREMIUM ,
                         s.TIV ,
                         s.TIV_EXCH_RT ,
                         s.ACCOUNT_DESCRIPTION ,
                         s.TOTAL_AWAC_G_LIM ,
                         s.TOTAL_100_PCT_PREMIUM ,
                         s.GROSS_LIMIT_USD ,
                         s.TOTAL_100_PCT_PREMIUM_USD ,
                         s.TOTAL_AWAC_PREMIUM_ORIG ,
                         s.TOTAL_AWAC_PREMIUM_USD ,
                         s.TOTAL_NBR_OF_LAYERS ,
                         s.AWAC_PCT_TOTAL ,
                         s.WIND_OCC_LIMIT ,
                         s.WIND_AGG_LIMIT ,
                         s.WIND_DED ,
                         s.WIND_PD ,
                         s.WIND_ZONE ,
                         s.WIND_BI ,
                         s.WIND_PCT_DED ,
                         s.WIND_MIN_DED ,
                         s.WIND_MAX_DED ,
                         s.WIND_EXCH_RT ,
                         s.EXTRA_EXPENSE ,
                         s.EXTRA_EXPENSE_EXCH_RT ,
                         s.ALT_EXP_US ,
                         s.ALT_EXP_ROW ,
                         s.LAYER_NUMBER ,
                         s.ALT_EXPOSURE_BASE_UNITS ,
                         s.FLOOD_OCC_LIMIT ,
                         s.FLOOD_AGG_LIMIT ,
                         s.FLOOD_DED ,
                         s.FLOOD_EXCH_RT ,
                         s.FLOOD_PD ,
                         s.FLOOD_ZONE ,
                         s.FLOOD_BI ,
                         s.FLOOD_PCT_DED ,
                         s.FLOOD_MIN_DED ,
                         s.FLOOD_MAX_DED ,
                         s.CNTNT_VAL ,
                         s.CNTNT_VAL_USD ,
                         s.BI_VAL ,
                         s.BI_VALUE_USD ,
                         s.CAEQ_VAL ,
                         s.CAEQ_VAL_USD ,
                         s.FL_TX_WIND_VAL ,
                         s.FL_TX_WIND_VAL_USD ,
                         s.CAEQ_FLG ,
                         s.EQ_FLG ,
                         s.FLOOD_FLG ,
                         s.DIC_FLG ,
                         s.MB_FLG ,
                         s.NET_ONLY_FLG ,
                         s.SD_ORIG_CURR ,
                         s.AGG_LIAB_LIMIT ,
                         s.AGG_LIAB_PART_OF ,
                         s.AGG_LIAB_ATTACH ,
                         s.AGG_LIAB_DEFENSE_INOUT ,
                         s.AGG_LIAB_EQ ,
                         s.AGG_LIAB_LIMITS_PER_LOC ,
                         s.AGG_LIAB_RETENTION ,
                         s.AGG_LIAB_DESC_01 ,
                         s.AGG_LIAB_DESC_02 ,
                         s.AGG_LIAB_EXCH_RT ,
                         s.AWAC_LAYER_ALAE ,
                         s.UL_LAYER_ALAE ,
                         s.SIR_LAYER_ALAE ,
                         s.AOP_SUBLIMIT ,
                         s.AOP_AGGREGATE_LIMIT ,
                         s.AOP_DEDUCTIBLE ,
                         s.AOP_DEDUCT_TYPE ,
                         s.AOP_EXCH_RT ,
                         s.AOP_PD ,
                         s.AOP_ZONE ,
                         s.AOP_BI ,
                         s.AOP_PCT_DED ,
                         s.AOP_MIN_DEDUCTIBLE ,
                         s.AOP_MAX_DEDUCTIBLE ,
                         s.ACCT_VALUES_ORIG ,
                         s.RATE_CHANGE ,
                         s.BII_LIMIT ,
                         s.BII_EXCH_RT ,
                         s.BII_MIN ,
                         s.BII_MAX ,
                         s.BLDG_LIMIT ,
                         s.BLDG_MIN ,
                         s.BLDG_MAX ,
                         s.BLDG_EXCH_RT ,
                         s.CA_EQ_ACCT_VALUES_ORIG ,
                         s.REASON_I_EXPOSED_AWAC ,
                         s.CONTENTS_LIMIT ,
                         s.CONTENTS_MIN ,
                         s.CONTENTS_MAX ,
                         s.CONTENTS_EXCH_RT ,
                         s.LOSS_RECORD_5_YEAR_ ,
                         s.POLLUTION_CODE ,
                         s.TYPE_OF_COUNT ,
                         s.EFF_RATE_CHANGE ,
                         s.INDUSTRY_CLASS ,
                         s.PLCY_SD_RECUR_FLG ,
                         s.PLCY_SD_FLG_5 ,
                         s.PLCY_SD_FLG_6 ,
                         s.AWAC_PART_LYR ,
                         s.FF_COMP_NM ,
                         s.FF_PLCY_NBR ,
                         s.FF_EFF_DT ,
                         s.FF_EXP_DT ,
                         s.FF_PER_CLM_AMT ,
                         s.FF_ANN_AGG ,
                         s.FF_PREM ,
                         s.FF_PLCY_FORM ,
                         s.DAYS_TIL_PREM_DUE ,
                         s.EXT_RPTNG_PRD ,
                         s.FL_TX_ACCT_VALUES_ORIG ,
                         s.AAL ,
                         s.FL_TX_EXCH_RT ,
                         s.INFO ,
                         s.REINSTATEMENT_TYPE ,
                         s.REINSTATEMENT_NUMBER ,
                         s.INFO_EXCH_RT ,
                         s.MACH_BRKDWN_SUBLIMIT ,
                         s.MACH_BRKDWN_AGG_LIMIT ,
                         s.MACH_BRKDWN_DED ,
                         s.MACH_BRKDWN_DED_TYPE ,
                         s.MACH_BRKDWN_PD ,
                         s.MACH_BRKDWN_ZONE ,
                         s.MACH_BRKDWN_BI ,
                         s.MACH_BRKDWN_PCT_DED ,
                         s.MACH_BRKDWN_MIN_DED ,
                         s.MACH_BRKDWN_MAX_DED ,
                         s.MACH_BRKDWN_EXCH_RT ,
                         s.OCC_LIMIT ,
                         s.OCC_PART_OF ,
                         s.OCC_ATTACH ,
                         s.OCC_EXCH_RT ,
                         s.OCC_DEFENSE_IN_OUT ,
                         s.OCC_LIMITS_PER_LOC ,
                         s.OCC_FLOOD ,
                         s.DIC ,
                         s.PREMIUM_100_PCT ,
                         s.MB ,
                         s.OCC_RETENTION ,
                         s.AWAC_PCT ,
                         s.EO_PCT ,
                         s.NON_PAY_CANCEL ,
                         s.DO_PCT ,
                         s.OTHER_PCT ,
                         s.OCC_LAYER_NBR ,
                         s.OCC_DESC_1 ,
                         s.BLENDED_OTHER_DESCRIPTION ,
                         s.OCC_COVERAGE ,
                         s.OCC_DESC_2 ,
                         s.OCC_OTHER_COVERAGE ,
                         s.DED_LIMIT ,
                         s.DED_MIN ,
                         s.DED_MAX ,
                         s.DEDE_EXCH_RT ,
                         s.PROP_DMG_ACCT_VALUES_ORIG ,
                         s.AVERAGE_RATES ,
                         s.PROP_DMG_EXCH_RT ,
                         s.PREMIUM_ADJUST_FREQ ,
                         s.EQ_OCC_LIMIT ,
                         s.EQ_AGG_LIMIT ,
                         s.EQ_DED ,
                         s.EQ_EXCH_RT ,
                         s.EQ_PD ,
                         s.EQ_ZONE ,
                         s.EQ_BI ,
                         s.EQ_PCT_DED ,
                         s.EQ_MIN_DED ,
                         s.EQ_MAX_DED ,
                         s.PER_OCC_RETENTION ,
                         s.AGG_RETENTION ,
                         s.DR_AUTO_ATTACH ,
                         s.DR_AUTO_PRIMARY_LIMIT ,
                         s.DR_PREMOPS_ATTACH ,
                         s.DR_PREMOPS_PRIMARY_LIMIT ,
                         s.DR_PRODUCT_ATTACH ,
                         s.DR_PRODUCT_PRIMARY_LIMIT ,
                         s.DR_POLLUTION_ATTACH ,
                         s.DR_POLLUTION_PRIMARY_LIMIT ,
                         s.PLCY_CD
				       );

			--Map the ProfitCenter and Sunglanalysiscode from the Staging code

			UPDATE	sd_e
			SET	sd_e.ProfitCentreCode = REPLACE(RIGHT(sd.SectionDetailCode,5) ,'_','')
			FROM	EDW_Staging.dbo.STG_CBE_SectionDetail_premium sd 
					INNER JOIN EDW_Staging.dbo.STG_CBE_policy_premium p ON sd.PolicyCode = p.PolicyCode AND sd.source_key = p.source_key
					INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW sd_e ON sd_e.PLCY_SECT_DET_CD = sd.SectionDetailCode COLLATE DATABASE_DEFAULT
			WHERE	sd.source_key IN (5,6)
					AND p.PolicyTypeCode != 'TTY';

			UPDATE  sd
			SET		sd.Sunglanalysiscode = REPLACE(RIGHT(ss.SectionDetailCode,3) ,'_','')
			FROM	EDW_PREPROD..ATT_PLCY_SECT_DET_EDW sd
					INNER JOIN EDW_Staging.premium_hk.sectiondetail AS ss ON ss.SectionDetailCode = sd.PLCY_SECT_DET_CD COLLATE DATABASE_DEFAULT
					INNER JOIN EDW_Staging.premium_hk.policy AS p ON p.PolicyCode = ss.PolicyCode
			WHERE	ss.source_key = 7
					AND p.PolicyTypeCode != 'TTY';

        -- COMMIT TRANSACTION  -- being the last insert statement , it has been added after etl proc execution

/******************************************************************************************************************************************************************/

		/*Gather info for etl_controller*/
            SET @v_last_processed_event_id = SCOPE_IDENTITY();
            SET @v_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                             @v_max_event_id);                                                      

		/*Update etl_controller:*/
                       
            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id;	
							
            COMMIT TRANSACTION;
  
        END TRY


        BEGIN CATCH
        
            IF @@TRANCOUNT > 0
                BEGIN
                    ROLLBACK TRANSACTION;
                END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message = 'Error: Loading dbo.ATT_PLCY_SECT_DET_EDW table  failed';
                
		/*Update etl_controller:*/

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error, @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id;
            
		/*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name, @user_message = @v_user_message,
                @status = 0, @remedy = 'Contact EDW team';
			
		/*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR ( @v_user_message, @v_error_severity, @v_error_state );

        END CATCH;

    END;
	
