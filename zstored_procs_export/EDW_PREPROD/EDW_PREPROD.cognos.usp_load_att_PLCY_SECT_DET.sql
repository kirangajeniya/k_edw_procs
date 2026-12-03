-- Database: EDW_PREPROD
-- Schema: cognos
-- Procedure: usp_load_att_PLCY_SECT_DET


CREATE PROCEDURE [cognos].[usp_load_att_PLCY_SECT_DET]
AS
    SET NOCOUNT ON;
    SET ANSI_WARNINGS OFF;

    DECLARE @v_process_name VARCHAR(100),
        @v_last_processed_event_id BIGINT,
        @v_max_event_id BIGINT,
        @v_process_start_datetime DATETIME,
        @v_process_end_datetime DATETIME,
        @v_data_datetime DATETIME,
        @v_rows_processed BIGINT,
        @v_user_message VARCHAR(8000),
        @v_error INT,
        @v_error_severity INT,
        @v_error_state INT,
        @v_object_name VARCHAR(50);

    SET @v_error = 0;
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN

        BEGIN TRY

            BEGIN TRANSACTION;

            DECLARE @vn_max_key INT,
                @v_batch_key INT = 0;

            SELECT @vn_max_key = ISNULL(MAX(be_id), 0)
            FROM cognos.att_plcy_sect_det;

            INSERT INTO cognos.att_plcy_sect_det
            ( --*** 1 ***--
                be_id,
                plcy_sect_det_cd,
                be_name,
                mstr_plcy_cd,
                sir_trigger_text,
                aal_text,
                plcy_sd_end_nbr,
                plcy_sd_capt,
                retention_exch_rt,
                retention_defense_in_out,
                retention_limits_per_loc,
                ri_limit,
                ri_deductible,
                ri_exchange_rate,
                sir_limit,
                sir_trigger,
                sir_exch_rt,
                sir_desc_1,
                sir_desc_2,
                agg_sublimit_amt,
                agg_sublimit_exch_rt,
                agg_sublimit_part_of,
                agg_sublimit_attach,
                agg_sublimit_def_in_out,
                agg_sublimit_per_loc,
                non_terr_premium_100_pct,
                awac_non_terrorism_prem,
                terr_premium_100_pct,
                terr_exch_rt,
                awac_terr_premium,
                tiv,
                tiv_exch_rt,
                account_description,
                total_awac_g_lim,
                total_100_pct_premium,
                gross_limit_usd,
                total_100_pct_premium_usd,
                total_awac_premium_orig,
                total_awac_premium_usd,
                total_nbr_of_layers,
                awac_pct_total,
                wind_occ_limit,
                wind_agg_limit,
                wind_ded,
                wind_pd,
                wind_zone,
                wind_bi,
                wind_pct_ded,
                wind_min_ded,
                wind_max_ded,
                wind_exch_rt,
                extra_expense,
                extra_expense_exch_rt,
                alt_exp_us,
                alt_exp_row,
                layer_number,
                alt_exposure_base_units,
                flood_occ_limit,
                flood_agg_limit,
                flood_ded,
                flood_exch_rt,
                flood_pd,
                flood_zone,
                flood_bi,
                flood_pct_ded,
                flood_min_ded,
                flood_max_ded,
                cntnt_val,
                cntnt_val_usd,
                bi_val,
                bi_value_usd,
                caeq_val,
                caeq_val_usd,
                fl_tx_wind_val,
                fl_tx_wind_val_usd,
                caeq_flg,
                eq_flg,
                flood_flg,
                dic_flg,
                mb_flg,
                net_only_flg,
                sd_orig_curr,
                agg_liab_limit,
                agg_liab_part_of,
                agg_liab_attach,
                agg_liab_defense_inout,
                agg_liab_eq,
                agg_liab_limits_per_loc,
                agg_liab_retention,
                agg_liab_desc_01,
                agg_liab_desc_02,
                agg_liab_exch_rt,
                awac_layer_alae,
                ul_layer_alae,
                sir_layer_alae,
                aop_sublimit,
                aop_aggregate_limit,
                aop_deductible,
                aop_deduct_type,
                aop_exch_rt,
                aop_pd,
                aop_zone,
                aop_bi,
                aop_pct_ded,
                aop_min_deductible,
                aop_max_deductible,
                acct_values_orig,
                rate_change,
                bii_limit,
                bii_exch_rt,
                bii_min,
                bii_max,
                bldg_limit,
                bldg_min,
                bldg_max,
                bldg_exch_rt,
                ca_eq_acct_values_orig,
                reason_i_exposed_awac,
                contents_limit,
                contents_min,
                contents_max,
                contents_exch_rt,
                loss_record_5_year_,
                pollution_code,
                type_of_count,
                eff_rate_change,
                industry_class,
                plcy_sd_recur_flg,
                plcy_sd_flg_5,
                plcy_sd_flg_6,
                awac_part_lyr,
                ff_comp_nm,
                ff_plcy_nbr,
                ff_eff_dt,
                ff_exp_dt,
                ff_per_clm_amt,
                ff_ann_agg,
                ff_prem,
                ff_plcy_form,
                days_til_prem_due,
                ext_rptng_prd,
                fl_tx_acct_values_orig,
                aal,
                fl_tx_exch_rt,
                info,
                reinstatement_type,
                reinstatement_number,
                info_exch_rt,
                mach_brkdwn_sublimit,
                mach_brkdwn_agg_limit,
                mach_brkdwn_ded,
                mach_brkdwn_ded_type,
                mach_brkdwn_pd,
                mach_brkdwn_zone,
                mach_brkdwn_bi,
                mach_brkdwn_pct_ded,
                mach_brkdwn_min_ded,
                mach_brkdwn_max_ded,
                mach_brkdwn_exch_rt,
                occ_limit,
                occ_part_of,
                occ_attach,
                occ_exch_rt,
                occ_defense_in_out,
                occ_limits_per_loc,
                occ_flood,
                dic,
                premium_100_pct,
                mb,
                occ_retention,
                awac_pct,
                eo_pct,
                non_pay_cancel,
                do_pct,
                other_pct,
                occ_layer_nbr,
                occ_desc_1,
                blended_other_description,
                occ_coverage,
                occ_desc_2,
                occ_other_coverage,
                ded_limit,
                ded_max,
                ded_min,
                dede_exch_rt,
                prop_dmg_acct_values_orig,
                average_rates,
                eq_occ_limit,
                prop_dmg_exch_rt,
                premium_adjust_freq,
                eq_agg_limit,
                eq_ded,
                eq_exch_rt,
                eq_pd,
                eq_zone,
                eq_bi,
                eq_pct_ded,
                eq_min_ded,
                eq_max_ded,
                per_occ_retention,
                agg_retention,
                start_date,
                insert_batch_key,
                update_mpd,
                hash_value,
                old_be_id,
                source_key,
                DR_AUTO_ATTACH,
                DR_AUTO_PRIMARY_LIMIT,
                DR_PREMOPS_ATTACH,
                DR_PREMOPS_PRIMARY_LIMIT,
                DR_PRODUCT_ATTACH,
                DR_PRODUCT_PRIMARY_LIMIT,
                DR_POLLUTION_ATTACH,
                DR_POLLUTION_PRIMARY_LIMIT,
                PLCY_CD
                ,ProductGroup_SectionCode
            )
            SELECT
                --*** 2 ***--
                be_id,
                plcy_sect_det_cd,
                be_name,
                mstr_plcy_cd,
                sir_trigger_text,
                aal_text,
                plcy_sd_end_nbr,
                plcy_sd_capt,
                retention_exch_rt,
                retention_defense_in_out,
                retention_limits_per_loc,
                ri_limit,
                ri_deductible,
                ri_exchange_rate,
                sir_limit,
                sir_trigger,
                sir_exch_rt,
                sir_desc_1,
                sir_desc_2,
                agg_sublimit_amt,
                agg_sublimit_exch_rt,
                agg_sublimit_part_of,
                agg_sublimit_attach,
                agg_sublimit_def_in_out,
                agg_sublimit_per_loc,
                non_terr_premium_100_pct,
                awac_non_terrorism_prem,
                terr_premium_100_pct,
                terr_exch_rt,
                awac_terr_premium,
                tiv,
                tiv_exch_rt,
                account_description,
                total_awac_g_lim,
                total_100_pct_premium,
                gross_limit_usd,
                total_100_pct_premium_usd,
                total_awac_premium_orig,
                total_awac_premium_usd,
                total_nbr_of_layers,
                awac_pct_total,
                wind_occ_limit,
                wind_agg_limit,
                wind_ded,
                wind_pd,
                wind_zone,
                wind_bi,
                wind_pct_ded,
                wind_min_ded,
                wind_max_ded,
                wind_exch_rt,
                extra_expense,
                extra_expense_exch_rt,
                alt_exp_us,
                alt_exp_row,
                layer_number,
                alt_exposure_base_units,
                flood_occ_limit,
                flood_agg_limit,
                flood_ded,
                flood_exch_rt,
                flood_pd,
                flood_zone,
                flood_bi,
                flood_pct_ded,
                flood_min_ded,
                flood_max_ded,
                cntnt_val,
                cntnt_val_usd,
                bi_val,
                bi_value_usd,
                caeq_val,
                caeq_val_usd,
                fl_tx_wind_val,
                fl_tx_wind_val_usd,
                caeq_flg,
                eq_flg,
                flood_flg,
                dic_flg,
                mb_flg,
                net_only_flg,
                sd_orig_curr,
                agg_liab_limit,
                agg_liab_part_of,
                agg_liab_attach,
                agg_liab_defense_inout,
                agg_liab_eq,
                agg_liab_limits_per_loc,
                agg_liab_retention,
                agg_liab_desc_01,
                agg_liab_desc_02,
                agg_liab_exch_rt,
                awac_layer_alae,
                ul_layer_alae,
                sir_layer_alae,
                aop_sublimit,
                aop_aggregate_limit,
                aop_deductible,
                aop_deduct_type,
                aop_exch_rt,
                aop_pd,
                aop_zone,
                aop_bi,
                aop_pct_ded,
                aop_min_deductible,
                aop_max_deductible,
                acct_values_orig,
                rate_change,
                bii_limit,
                bii_exch_rt,
                bii_min,
                bii_max,
                bldg_limit,
                bldg_min,
                bldg_max,
                bldg_exch_rt,
                ca_eq_acct_values_orig,
                reason_i_exposed_awac,
                contents_limit,
                contents_min,
                contents_max,
                contents_exch_rt,
                loss_record_5_year_,
                pollution_code,
                type_of_count,
                eff_rate_change,
                industry_class,
                plcy_sd_recur_flg,
                plcy_sd_flg_5,
                plcy_sd_flg_6,
                awac_part_lyr,
                ff_comp_nm,
                ff_plcy_nbr,
                ff_eff_dt,
                ff_exp_dt,
                ff_per_clm_amt,
                ff_ann_agg,
                ff_prem,
                ff_plcy_form,
                days_til_prem_due,
                ext_rptng_prd,
                fl_tx_acct_values_orig,
                aal,
                fl_tx_exch_rt,
                info,
                reinstatement_type,
                reinstatement_number,
                info_exch_rt,
                mach_brkdwn_sublimit,
                mach_brkdwn_agg_limit,
                mach_brkdwn_ded,
                mach_brkdwn_ded_type,
                mach_brkdwn_pd,
                mach_brkdwn_zone,
                mach_brkdwn_bi,
                mach_brkdwn_pct_ded,
                mach_brkdwn_min_ded,
                mach_brkdwn_max_ded,
                mach_brkdwn_exch_rt,
                occ_limit,
                occ_part_of,
                occ_attach,
                occ_exch_rt,
                occ_defense_in_out,
                occ_limits_per_loc,
                occ_flood,
                dic,
                premium_100_pct,
                mb,
                occ_retention,
                awac_pct,
                eo_pct,
                non_pay_cancel,
                do_pct,
                other_pct,
                occ_layer_nbr,
                occ_desc_1,
                blended_other_description,
                occ_coverage,
                occ_desc_2,
                occ_other_coverage,
                ded_limit,
                ded_max,
                ded_min,
                dede_exch_rt,
                prop_dmg_acct_values_orig,
                average_rates,
                eq_occ_limit,
                prop_dmg_exch_rt,
                premium_adjust_freq,
                eq_agg_limit,
                eq_ded,
                eq_exch_rt,
                eq_pd,
                eq_zone,
                eq_bi,
                eq_pct_ded,
                eq_min_ded,
                eq_max_ded,
                per_occ_retention,
                agg_retention,
                end_date,
                modify_batch_key,
                update_mpd,
                hash_value,
                old_be_id,
                source_key,
                DR_AUTO_ATTACH,
                DR_AUTO_PRIMARY_LIMIT,
                DR_PREMOPS_ATTACH,
                DR_PREMOPS_PRIMARY_LIMIT,
                DR_PRODUCT_ATTACH,
                DR_PRODUCT_PRIMARY_LIMIT,
                DR_POLLUTION_ATTACH,
                DR_POLLUTION_PRIMARY_LIMIT,
                PLCY_CD
                ,ProductGroup_SectionCode
            FROM(MERGE cognos.att_plcy_sect_det CM
                USING
            (
                SELECT --*** 3 ***--
                    be_id,
                    be_cd,
                    be_name,
                    MSTR_PLCY_CD,
                    SIR_TRIGGER_TEXT,
                    AAL_TEXT,
                    PLCY_SD_END_NBR,
                    PLCY_SD_CAPT,
                    RETENTION_EXCH_RT,
                    RETENTION_DEFENSE_IN_OUT,
                    RETENTION_LIMITS_PER_LOC,
                    RI_LIMIT,
                    RI_DEDUCTIBLE,
                    RI_EXCHANGE_RATE,
                    SIR_LIMIT,
                    SIR_TRIGGER,
                    SIR_EXCH_RT,
                    SIR_DESC_1,
                    SIR_DESC_2,
                    AGG_SUBLIMIT_AMT,
                    AGG_SUBLIMIT_EXCH_RT,
                    AGG_SUBLIMIT_PART_OF,
                    AGG_SUBLIMIT_ATTACH,
                    AGG_SUBLIMIT_DEF_IN_OUT,
                    AGG_SUBLIMIT_PER_LOC,
                    NON_TERR_PREMIUM_100_PCT,
                    AWAC_NON_TERRORISM_PREM,
                    TERR_PREMIUM_100_PCT,
                    TERR_EXCH_RT,
                    AWAC_TERR_PREMIUM,
                    TIV,
                    TIV_EXCH_RT,
                    ACCOUNT_DESCRIPTION,
                    TOTAL_AWAC_G_LIM,
                    TOTAL_100_PCT_PREMIUM,
                    GROSS_LIMIT_USD,
                    TOTAL_100_PCT_PREMIUM_USD,
                    TOTAL_AWAC_PREMIUM_ORIG,
                    TOTAL_AWAC_PREMIUM_USD,
                    TOTAL_NBR_OF_LAYERS,
                    AWAC_PCT_TOTAL,
                    WIND_OCC_LIMIT,
                    WIND_AGG_LIMIT,
                    WIND_DED,
                    WIND_PD,
                    WIND_ZONE,
                    WIND_BI,
                    WIND_PCT_DED,
                    WIND_MIN_DED,
                    WIND_MAX_DED,
                    WIND_EXCH_RT,
                    EXTRA_EXPENSE,
                    EXTRA_EXPENSE_EXCH_RT,
                    ALT_EXP_US,
                    ALT_EXP_ROW,
                    LAYER_NUMBER,
                    ALT_EXPOSURE_BASE_UNITS,
                    FLOOD_OCC_LIMIT,
                    FLOOD_AGG_LIMIT,
                    FLOOD_DED,
                    FLOOD_EXCH_RT,
                    FLOOD_PD,
                    FLOOD_ZONE,
                    FLOOD_BI,
                    FLOOD_PCT_DED,
                    FLOOD_MIN_DED,
                    FLOOD_MAX_DED,
                    CNTNT_VAL,
                    CNTNT_VAL_USD,
                    BI_VAL,
                    BI_VALUE_USD,
                    CAEQ_VAL,
                    CAEQ_VAL_USD,
                    FL_TX_WIND_VAL,
                    FL_TX_WIND_VAL_USD,
                    CAEQ_FLG,
                    EQ_FLG,
                    FLOOD_FLG,
                    DIC_FLG,
                    MB_FLG,
                    NET_ONLY_FLG,
                    SD_ORIG_CURR,
                    AGG_LIAB_LIMIT,
                    AGG_LIAB_PART_OF,
                    AGG_LIAB_ATTACH,
                    AGG_LIAB_DEFENSE_INOUT,
                    AGG_LIAB_EQ,
                    AGG_LIAB_LIMITS_PER_LOC,
                    AGG_LIAB_RETENTION,
                    AGG_LIAB_DESC_01,
                    AGG_LIAB_DESC_02,
                    AGG_LIAB_EXCH_RT,
                    AWAC_LAYER_ALAE,
                    UL_LAYER_ALAE,
                    SIR_LAYER_ALAE,
                    AOP_SUBLIMIT,
                    AOP_AGGREGATE_LIMIT,
                    AOP_DEDUCTIBLE,
                    AOP_DEDUCT_TYPE,
                    AOP_EXCH_RT,
                    AOP_PD,
                    AOP_ZONE,
                    AOP_BI,
                    AOP_PCT_DED,
                    AOP_MIN_DEDUCTIBLE,
                    AOP_MAX_DEDUCTIBLE,
                    ACCT_VALUES_ORIG,
                    RATE_CHANGE,
                    BII_LIMIT,
                    BII_EXCH_RT,
                    BII_MIN,
                    BII_MAX,
                    BLDG_LIMIT,
                    BLDG_MIN,
                    BLDG_MAX,
                    BLDG_EXCH_RT,
                    CA_EQ_ACCT_VALUES_ORIG,
                    REASON_I_EXPOSED_AWAC,
                    CONTENTS_LIMIT,
                    CONTENTS_MIN,
                    CONTENTS_MAX,
                    CONTENTS_EXCH_RT,
                    LOSS_RECORD_5_YEAR_,
                    POLLUTION_CODE,
                    TYPE_OF_COUNT,
                    EFF_RATE_CHANGE,
                    INDUSTRY_CLASS,
                    PLCY_SD_RECUR_FLG,
                    PLCY_SD_FLG_5,
                    PLCY_SD_FLG_6,
                    AWAC_PART_LYR,
                    FF_COMP_NM,
                    FF_PLCY_NBR,
                    FF_EFF_DT,
                    FF_EXP_DT,
                    FF_PER_CLM_AMT,
                    FF_ANN_AGG,
                    FF_PREM,
                    FF_PLCY_FORM,
                    DAYS_TIL_PREM_DUE,
                    EXT_RPTNG_PRD,
                    FL_TX_ACCT_VALUES_ORIG,
                    AAL,
                    FL_TX_EXCH_RT,
                    INFO,
                    REINSTATEMENT_TYPE,
                    REINSTATEMENT_NUMBER,
                    INFO_EXCH_RT,
                    MACH_BRKDWN_SUBLIMIT,
                    MACH_BRKDWN_AGG_LIMIT,
                    MACH_BRKDWN_DED,
                    MACH_BRKDWN_DED_TYPE,
                    MACH_BRKDWN_PD,
                    MACH_BRKDWN_ZONE,
                    MACH_BRKDWN_BI,
                    MACH_BRKDWN_PCT_DED,
                    MACH_BRKDWN_MIN_DED,
                    MACH_BRKDWN_MAX_DED,
                    MACH_BRKDWN_EXCH_RT,
                    OCC_LIMIT,
                    OCC_PART_OF,
                    OCC_ATTACH,
                    OCC_EXCH_RT,
                    OCC_DEFENSE_IN_OUT,
                    OCC_LIMITS_PER_LOC,
                    OCC_FLOOD,
                    DIC,
                    PREMIUM_100_PCT,
                    MB,
                    OCC_RETENTION,
                    AWAC_PCT,
                    EO_PCT,
                    NON_PAY_CANCEL,
                    DO_PCT,
                    OTHER_PCT,
                    OCC_LAYER_NBR,
                    OCC_DESC_1,
                    BLENDED_OTHER_DESCRIPTION,
                    OCC_COVERAGE,
                    OCC_DESC_2,
                    OCC_OTHER_COVERAGE,
                    DED_LIMIT,
                    DED_MAX,
                    DED_MIN,
                    DEDE_EXCH_RT,
                    PROP_DMG_ACCT_VALUES_ORIG,
                    AVERAGE_RATES,
                    EQ_OCC_LIMIT,
                    PROP_DMG_EXCH_RT,
                    PREMIUM_ADJUST_FREQ,
                    EQ_AGG_LIMIT,
                    EQ_DED,
                    EQ_EXCH_RT,
                    EQ_PD,
                    EQ_ZONE,
                    EQ_BI,
                    EQ_PCT_DED,
                    EQ_MIN_DED,
                    EQ_MAX_DED,
                    PER_OCC_RETENTION,
                    AGG_RETENTION,
                    hash_value,
                    source_key,
                    SUBAUTOATTACH as DR_AUTO_ATTACH,
                    SUBAUTOPRIMARYLIMIT as DR_AUTO_PRIMARY_LIMIT,
                    SUBPREMOPSATTACH as DR_PREMOPS_ATTACH,
                    SUBPREMOPSPRIMARYLIMIT as DR_PREMOPS_PRIMARY_LIMIT,
                    SUBPRODUCTSATTACH as DR_PRODUCT_ATTACH,
                    SUBPRODUCTSPRIMARYLIMIT as DR_PRODUCT_PRIMARY_LIMIT,
                    SUBPOLLUTIONATTACH as DR_POLLUTION_ATTACH,
                    SUBPOLLUTIONPRIMARYLIMIT as DR_POLLUTION_PRIMARY_LIMIT,
                    case when source_key IN (1,2,3) then PolicyCode else null end as PLCY_CD
                    ,ProductGroup_SectionCode
                FROM AW_STG.cognos.stage_att_plcy_sect_det
				WHERE be_cd IS NOT null and hash_value is not null ) CS
                ON
                (
                    CM.plcy_sect_det_cd = CS.be_cd
                    AND CM.source_key = CS.source_key
                )
                WHEN NOT MATCHED THEN
                    INSERT
                    ( --*** 4 ***--
                        be_id,
                        plcy_sect_det_cd,
                        be_name,
                        mstr_plcy_cd,
                        sir_trigger_text,
                        aal_text,
                        plcy_sd_end_nbr,
                        plcy_sd_capt,
                        retention_exch_rt,
                        retention_defense_in_out,
                        retention_limits_per_loc,
                        ri_limit,
                        ri_deductible,
                        ri_exchange_rate,
                        sir_limit,
                        sir_trigger,
                        sir_exch_rt,
                        sir_desc_1,
                        sir_desc_2,
                        agg_sublimit_amt,
                        agg_sublimit_exch_rt,
                        agg_sublimit_part_of,
                        agg_sublimit_attach,
                        agg_sublimit_def_in_out,
                        agg_sublimit_per_loc,
                        non_terr_premium_100_pct,
                        awac_non_terrorism_prem,
                        terr_premium_100_pct,
                        terr_exch_rt,
                        awac_terr_premium,
                        tiv,
                        tiv_exch_rt,
                        account_description,
                        total_awac_g_lim,
                        total_100_pct_premium,
                        gross_limit_usd,
                        total_100_pct_premium_usd,
                        total_awac_premium_orig,
                        total_awac_premium_usd,
                        total_nbr_of_layers,
                        awac_pct_total,
                        wind_occ_limit,
                        wind_agg_limit,
                        wind_ded,
                        wind_pd,
                        wind_zone,
                        wind_bi,
                        wind_pct_ded,
                        wind_min_ded,
                        wind_max_ded,
                        wind_exch_rt,
                        extra_expense,
                        extra_expense_exch_rt,
                        alt_exp_us,
                        alt_exp_row,
                        layer_number,
                        alt_exposure_base_units,
                        flood_occ_limit,
                        flood_agg_limit,
                        flood_ded,
                        flood_exch_rt,
                        flood_pd,
                        flood_zone,
                        flood_bi,
                        flood_pct_ded,
                        flood_min_ded,
                        flood_max_ded,
                        cntnt_val,
                        cntnt_val_usd,
                        bi_val,
                        bi_value_usd,
                        caeq_val,
                        caeq_val_usd,
                        fl_tx_wind_val,
                        fl_tx_wind_val_usd,
                        caeq_flg,
                        eq_flg,
                        flood_flg,
                        dic_flg,
                        mb_flg,
                        net_only_flg,
                        sd_orig_curr,
                        agg_liab_limit,
                        agg_liab_part_of,
                        agg_liab_attach,
                        agg_liab_defense_inout,
                        agg_liab_eq,
                        agg_liab_limits_per_loc,
                        agg_liab_retention,
                        agg_liab_desc_01,
                        agg_liab_desc_02,
                        agg_liab_exch_rt,
                        awac_layer_alae,
                        ul_layer_alae,
                        sir_layer_alae,
                        aop_sublimit,
                        aop_aggregate_limit,
                        aop_deductible,
                        aop_deduct_type,
                        aop_exch_rt,
                        aop_pd,
                        aop_zone,
                        aop_bi,
                        aop_pct_ded,
                        aop_min_deductible,
                        aop_max_deductible,
                        acct_values_orig,
                        rate_change,
                        bii_limit,
                        bii_exch_rt,
                        bii_min,
                        bii_max,
                        bldg_limit,
                        bldg_min,
                        bldg_max,
                        bldg_exch_rt,
                        ca_eq_acct_values_orig,
                        reason_i_exposed_awac,
                        contents_limit,
                        contents_min,
                        contents_max,
                        contents_exch_rt,
                        loss_record_5_year_,
                        pollution_code,
                        type_of_count,
                        eff_rate_change,
                        industry_class,
                        plcy_sd_recur_flg,
                        plcy_sd_flg_5,
                        plcy_sd_flg_6,
                        awac_part_lyr,
                        ff_comp_nm,
                        ff_plcy_nbr,
                        ff_eff_dt,
                        ff_exp_dt,
                        ff_per_clm_amt,
                        ff_ann_agg,
                        ff_prem,
                        ff_plcy_form,
                        days_til_prem_due,
                        ext_rptng_prd,
                        fl_tx_acct_values_orig,
                        aal,
                        fl_tx_exch_rt,
                        info,
                        reinstatement_type,
                        reinstatement_number,
                        info_exch_rt,
                        mach_brkdwn_sublimit,
                        mach_brkdwn_agg_limit,
                        mach_brkdwn_ded,
                        mach_brkdwn_ded_type,
                        mach_brkdwn_pd,
                        mach_brkdwn_zone,
                        mach_brkdwn_bi,
                        mach_brkdwn_pct_ded,
                        mach_brkdwn_min_ded,
                        mach_brkdwn_max_ded,
                        mach_brkdwn_exch_rt,
                        occ_limit,
                        occ_part_of,
                        occ_attach,
                        occ_exch_rt,
                        occ_defense_in_out,
                        occ_limits_per_loc,
                        occ_flood,
                        dic,
                        premium_100_pct,
                        mb,
                        occ_retention,
                        awac_pct,
                        eo_pct,
                        non_pay_cancel,
                        do_pct,
                        other_pct,
                        occ_layer_nbr,
                        occ_desc_1,
                        blended_other_description,
                        occ_coverage,
                        occ_desc_2,
                        occ_other_coverage,
                        ded_limit,
                        ded_max,
                        ded_min,
                        dede_exch_rt,
                        prop_dmg_acct_values_orig,
                        average_rates,
                        eq_occ_limit,
                        prop_dmg_exch_rt,
                        premium_adjust_freq,
                        eq_agg_limit,
                        eq_ded,
                        eq_exch_rt,
                        eq_pd,
                        eq_zone,
                        eq_bi,
                        eq_pct_ded,
                        eq_min_ded,
                        eq_max_ded,
                        per_occ_retention,
                        agg_retention,
                        insert_batch_key,
                        hash_value,
                        source_key,
                        DR_AUTO_ATTACH,
                        DR_AUTO_PRIMARY_LIMIT,
                        DR_PREMOPS_ATTACH,
                        DR_PREMOPS_PRIMARY_LIMIT,
                        DR_PRODUCT_ATTACH,
                        DR_PRODUCT_PRIMARY_LIMIT,
                        DR_POLLUTION_ATTACH,
                        DR_POLLUTION_PRIMARY_LIMIT,
                        PLCY_CD
                        ,ProductGroup_SectionCode
                    )
                    VALUES
                    (   --*** 5 ***--
                        CS.be_id + @vn_max_key,
                        CS.be_cd,
                        CS.be_name,
                        CS.MSTR_PLCY_CD,
                        CS.SIR_TRIGGER_TEXT,
                        CS.AAL_TEXT,
                        CS.PLCY_SD_END_NBR,
                        CS.PLCY_SD_CAPT,
                        CS.RETENTION_EXCH_RT,
                        CS.RETENTION_DEFENSE_IN_OUT,
                        CS.RETENTION_LIMITS_PER_LOC,
                        CS.RI_LIMIT,
                        CS.RI_DEDUCTIBLE,
                        CS.RI_EXCHANGE_RATE,
                        CS.SIR_LIMIT,
                        CS.SIR_TRIGGER,
                        CS.SIR_EXCH_RT,
                        CS.SIR_DESC_1,
                        CS.SIR_DESC_2,
                        CS.AGG_SUBLIMIT_AMT,
                        CS.AGG_SUBLIMIT_EXCH_RT,
                        CS.AGG_SUBLIMIT_PART_OF,
                        CS.AGG_SUBLIMIT_ATTACH,
                        CS.AGG_SUBLIMIT_DEF_IN_OUT,
                        CS.AGG_SUBLIMIT_PER_LOC,
                        CS.NON_TERR_PREMIUM_100_PCT,
                        CS.AWAC_NON_TERRORISM_PREM,
                        CS.TERR_PREMIUM_100_PCT,
                        CS.TERR_EXCH_RT,
                        CS.AWAC_TERR_PREMIUM,
                        CS.TIV,
                        CS.TIV_EXCH_RT,
                        CS.ACCOUNT_DESCRIPTION,
                        CS.TOTAL_AWAC_G_LIM,
                        CS.TOTAL_100_PCT_PREMIUM,
                        CS.GROSS_LIMIT_USD,
                        CS.TOTAL_100_PCT_PREMIUM_USD,
                        CS.TOTAL_AWAC_PREMIUM_ORIG,
                        CS.TOTAL_AWAC_PREMIUM_USD,
                        CS.TOTAL_NBR_OF_LAYERS,
                        CS.AWAC_PCT_TOTAL,
                        CS.WIND_OCC_LIMIT,
                        CS.WIND_AGG_LIMIT,
                        CS.WIND_DED,
                        CS.WIND_PD,
                        CS.WIND_ZONE,
                        CS.WIND_BI,
                        CS.WIND_PCT_DED,
                        CS.WIND_MIN_DED,
                        CS.WIND_MAX_DED,
                        CS.WIND_EXCH_RT,
                        CS.EXTRA_EXPENSE,
                        CS.EXTRA_EXPENSE_EXCH_RT,
                        CS.ALT_EXP_US,
                        CS.ALT_EXP_ROW,
                        CS.LAYER_NUMBER,
                        CS.ALT_EXPOSURE_BASE_UNITS,
                        CS.FLOOD_OCC_LIMIT,
                        CS.FLOOD_AGG_LIMIT,
                        CS.FLOOD_DED,
                        CS.FLOOD_EXCH_RT,
                        CS.FLOOD_PD,
                        CS.FLOOD_ZONE,
                        CS.FLOOD_BI,
                        CS.FLOOD_PCT_DED,
                        CS.FLOOD_MIN_DED,
                        CS.FLOOD_MAX_DED,
                        CS.CNTNT_VAL,
                        CS.CNTNT_VAL_USD,
                        CS.BI_VAL,
                        CS.BI_VALUE_USD,
                        CS.CAEQ_VAL,
                        CS.CAEQ_VAL_USD,
                        CS.FL_TX_WIND_VAL,
                        CS.FL_TX_WIND_VAL_USD,
                        CS.CAEQ_FLG,
                        CS.EQ_FLG,
                        CS.FLOOD_FLG,
                        CS.DIC_FLG,
                        CS.MB_FLG,
                        CS.NET_ONLY_FLG,
                        CS.SD_ORIG_CURR,
                        CS.AGG_LIAB_LIMIT,
                        CS.AGG_LIAB_PART_OF,
                        CS.AGG_LIAB_ATTACH,
                        CS.AGG_LIAB_DEFENSE_INOUT,
                        CS.AGG_LIAB_EQ,
                        CS.AGG_LIAB_LIMITS_PER_LOC,
                        CS.AGG_LIAB_RETENTION,
                        CS.AGG_LIAB_DESC_01,
                        CS.AGG_LIAB_DESC_02,
                        CS.AGG_LIAB_EXCH_RT,
                        CS.AWAC_LAYER_ALAE,
                        CS.UL_LAYER_ALAE,
                        CS.SIR_LAYER_ALAE,
                        CS.AOP_SUBLIMIT,
                        CS.AOP_AGGREGATE_LIMIT,
                        CS.AOP_DEDUCTIBLE,
                        CS.AOP_DEDUCT_TYPE,
                        CS.AOP_EXCH_RT,
                        CS.AOP_PD,
                        CS.AOP_ZONE,
                        CS.AOP_BI,
                        CS.AOP_PCT_DED,
                        CS.AOP_MIN_DEDUCTIBLE,
                        CS.AOP_MAX_DEDUCTIBLE,
                        CS.ACCT_VALUES_ORIG,
                        CS.RATE_CHANGE,
                        CS.BII_LIMIT,
                        CS.BII_EXCH_RT,
                        CS.BII_MIN,
                        CS.BII_MAX,
                        CS.BLDG_LIMIT,
                        CS.BLDG_MIN,
                        CS.BLDG_MAX,
                        CS.BLDG_EXCH_RT,
                        CS.CA_EQ_ACCT_VALUES_ORIG,
                        CS.REASON_I_EXPOSED_AWAC,
                        CS.CONTENTS_LIMIT,
                        CS.CONTENTS_MIN,
                        CS.CONTENTS_MAX,
                        CS.CONTENTS_EXCH_RT,
                        CS.LOSS_RECORD_5_YEAR_,
                        CS.POLLUTION_CODE,
                        CS.TYPE_OF_COUNT,
                        CS.EFF_RATE_CHANGE,
                        CS.INDUSTRY_CLASS,
                        CS.PLCY_SD_RECUR_FLG,
                        CS.PLCY_SD_FLG_5,
                        CS.PLCY_SD_FLG_6,
                        CS.AWAC_PART_LYR,
                        CS.FF_COMP_NM,
                        CS.FF_PLCY_NBR,
                        CS.FF_EFF_DT,
                        CS.FF_EXP_DT,
                        CS.FF_PER_CLM_AMT,
                        CS.FF_ANN_AGG,
                        CS.FF_PREM,
                        CS.FF_PLCY_FORM,
                        CS.DAYS_TIL_PREM_DUE,
                        CS.EXT_RPTNG_PRD,
                        CS.FL_TX_ACCT_VALUES_ORIG,
                        CS.AAL,
                        CS.FL_TX_EXCH_RT,
                        CS.INFO,
                        CS.REINSTATEMENT_TYPE,
                        CS.REINSTATEMENT_NUMBER,
                        CS.INFO_EXCH_RT,
                        CS.MACH_BRKDWN_SUBLIMIT,
                        CS.MACH_BRKDWN_AGG_LIMIT,
                        CS.MACH_BRKDWN_DED,
                        CS.MACH_BRKDWN_DED_TYPE,
                        CS.MACH_BRKDWN_PD,
                        CS.MACH_BRKDWN_ZONE,
                        CS.MACH_BRKDWN_BI,
                        CS.MACH_BRKDWN_PCT_DED,
                        CS.MACH_BRKDWN_MIN_DED,
                        CS.MACH_BRKDWN_MAX_DED,
                        CS.MACH_BRKDWN_EXCH_RT,
                        CS.OCC_LIMIT,
                        CS.OCC_PART_OF,
                        CS.OCC_ATTACH,
                        CS.OCC_EXCH_RT,
                        CS.OCC_DEFENSE_IN_OUT,
                        CS.OCC_LIMITS_PER_LOC,
                        CS.OCC_FLOOD,
                        CS.DIC,
                        CS.PREMIUM_100_PCT,
                        CS.MB,
                        CS.OCC_RETENTION,
                        CS.AWAC_PCT,
                        CS.EO_PCT,
                        CS.NON_PAY_CANCEL,
                        CS.DO_PCT,
                        CS.OTHER_PCT,
                        CS.OCC_LAYER_NBR,
                        CS.OCC_DESC_1,
                        CS.BLENDED_OTHER_DESCRIPTION,
                        CS.OCC_COVERAGE,
                        CS.OCC_DESC_2,
                        CS.OCC_OTHER_COVERAGE,
                        CS.DED_LIMIT,
                        CS.DED_MAX,
                        CS.DED_MIN,
                        CS.DEDE_EXCH_RT,
                        CS.PROP_DMG_ACCT_VALUES_ORIG,
                        CS.AVERAGE_RATES,
                        CS.EQ_OCC_LIMIT,
                        CS.PROP_DMG_EXCH_RT,
                        CS.PREMIUM_ADJUST_FREQ,
                        CS.EQ_AGG_LIMIT,
                        CS.EQ_DED,
                        CS.EQ_EXCH_RT,
                        CS.EQ_PD,
                        CS.EQ_ZONE,
                        CS.EQ_BI,
                        CS.EQ_PCT_DED,
                        CS.EQ_MIN_DED,
                        CS.EQ_MAX_DED,
                        CS.PER_OCC_RETENTION,
                        CS.AGG_RETENTION,
                        @v_batch_key,
                        CS.hash_value,
                        CS.source_key,
                        CS.DR_AUTO_ATTACH,
                        CS.DR_AUTO_PRIMARY_LIMIT,
                        CS.DR_PREMOPS_ATTACH,
                        CS.DR_PREMOPS_PRIMARY_LIMIT,
                        CS.DR_PRODUCT_ATTACH,
                        CS.DR_PRODUCT_PRIMARY_LIMIT,
                        CS.DR_POLLUTION_ATTACH,
                        CS.DR_POLLUTION_PRIMARY_LIMIT,
                        CS.PLCY_CD
                        ,CS.ProductGroup_SectionCode
                    )
                WHEN MATCHED AND CM.end_date = '9999-12-31'
                                 AND (CM.hash_value <> CS.hash_value) THEN
                    UPDATE SET CM.modify_batch_key = @v_batch_key,
                        CM.end_date = GETDATE()
                OUTPUT $Action Action_Out,
                     --*** 6 ***--
                     INSERTED.plcy_sect_det_cd,
                     CS.be_name,
                     CS.MSTR_PLCY_CD,
                     CS.SIR_TRIGGER_TEXT,
                     CS.AAL_TEXT,
                     CS.PLCY_SD_END_NBR,
                     CS.PLCY_SD_CAPT,
                     CS.RETENTION_EXCH_RT,
                     CS.RETENTION_DEFENSE_IN_OUT,
                     CS.RETENTION_LIMITS_PER_LOC,
                     CS.RI_LIMIT,
                     CS.RI_DEDUCTIBLE,
                     CS.RI_EXCHANGE_RATE,
                     CS.SIR_LIMIT,
                     CS.SIR_TRIGGER,
                     CS.SIR_EXCH_RT,
                     CS.SIR_DESC_1,
                     CS.SIR_DESC_2,
                     CS.AGG_SUBLIMIT_AMT,
                     CS.AGG_SUBLIMIT_EXCH_RT,
                     CS.AGG_SUBLIMIT_PART_OF,
                     CS.AGG_SUBLIMIT_ATTACH,
                     CS.AGG_SUBLIMIT_DEF_IN_OUT,
                     CS.AGG_SUBLIMIT_PER_LOC,
                     CS.NON_TERR_PREMIUM_100_PCT,
                     CS.AWAC_NON_TERRORISM_PREM,
                     CS.TERR_PREMIUM_100_PCT,
                     CS.TERR_EXCH_RT,
                     CS.AWAC_TERR_PREMIUM,
                     CS.TIV,
                     CS.TIV_EXCH_RT,
                     CS.ACCOUNT_DESCRIPTION,
                     CS.TOTAL_AWAC_G_LIM,
                     CS.TOTAL_100_PCT_PREMIUM,
                     CS.GROSS_LIMIT_USD,
                     CS.TOTAL_100_PCT_PREMIUM_USD,
                     CS.TOTAL_AWAC_PREMIUM_ORIG,
                     CS.TOTAL_AWAC_PREMIUM_USD,
                     CS.TOTAL_NBR_OF_LAYERS,
                     CS.AWAC_PCT_TOTAL,
                     CS.WIND_OCC_LIMIT,
                     CS.WIND_AGG_LIMIT,
                     CS.WIND_DED,
                     CS.WIND_PD,
                     CS.WIND_ZONE,
                     CS.WIND_BI,
                     CS.WIND_PCT_DED,
                     CS.WIND_MIN_DED,
                     CS.WIND_MAX_DED,
                     CS.WIND_EXCH_RT,
                     CS.EXTRA_EXPENSE,
                     CS.EXTRA_EXPENSE_EXCH_RT,
                     CS.ALT_EXP_US,
                     CS.ALT_EXP_ROW,
                     CS.LAYER_NUMBER,
                     CS.ALT_EXPOSURE_BASE_UNITS,
                     CS.FLOOD_OCC_LIMIT,
                     CS.FLOOD_AGG_LIMIT,
                     CS.FLOOD_DED,
                     CS.FLOOD_EXCH_RT,
                     CS.FLOOD_PD,
                     CS.FLOOD_ZONE,
                     CS.FLOOD_BI,
                     CS.FLOOD_PCT_DED,
                     CS.FLOOD_MIN_DED,
                     CS.FLOOD_MAX_DED,
                     CS.CNTNT_VAL,
                     CS.CNTNT_VAL_USD,
                     CS.BI_VAL,
                     CS.BI_VALUE_USD,
                     CS.CAEQ_VAL,
                     CS.CAEQ_VAL_USD,
                     CS.FL_TX_WIND_VAL,
                     CS.FL_TX_WIND_VAL_USD,
                     CS.CAEQ_FLG,
                     CS.EQ_FLG,
                     CS.FLOOD_FLG,
                     CS.DIC_FLG,
                     CS.MB_FLG,
                     CS.NET_ONLY_FLG,
                     CS.SD_ORIG_CURR,
                     CS.AGG_LIAB_LIMIT,
                     CS.AGG_LIAB_PART_OF,
                     CS.AGG_LIAB_ATTACH,
                     CS.AGG_LIAB_DEFENSE_INOUT,
                     CS.AGG_LIAB_EQ,
                     CS.AGG_LIAB_LIMITS_PER_LOC,
                     CS.AGG_LIAB_RETENTION,
                     CS.AGG_LIAB_DESC_01,
                     CS.AGG_LIAB_DESC_02,
                     CS.AGG_LIAB_EXCH_RT,
                     CS.AWAC_LAYER_ALAE,
                     CS.UL_LAYER_ALAE,
                     CS.SIR_LAYER_ALAE,
                     CS.AOP_SUBLIMIT,
                     CS.AOP_AGGREGATE_LIMIT,
                     CS.AOP_DEDUCTIBLE,
                     CS.AOP_DEDUCT_TYPE,
                     CS.AOP_EXCH_RT,
                     CS.AOP_PD,
                     CS.AOP_ZONE,
                     CS.AOP_BI,
                     CS.AOP_PCT_DED,
                     CS.AOP_MIN_DEDUCTIBLE,
                     CS.AOP_MAX_DEDUCTIBLE,
                     CS.ACCT_VALUES_ORIG,
                     CS.RATE_CHANGE,
                     CS.BII_LIMIT,
                     CS.BII_EXCH_RT,
                     CS.BII_MIN,
                     CS.BII_MAX,
                     CS.BLDG_LIMIT,
                     CS.BLDG_MIN,
                     CS.BLDG_MAX,
                     CS.BLDG_EXCH_RT,
                     CS.CA_EQ_ACCT_VALUES_ORIG,
                     CS.REASON_I_EXPOSED_AWAC,
                     CS.CONTENTS_LIMIT,
                     CS.CONTENTS_MIN,
                     CS.CONTENTS_MAX,
                     CS.CONTENTS_EXCH_RT,
                     CS.LOSS_RECORD_5_YEAR_,
                     CS.POLLUTION_CODE,
                     CS.TYPE_OF_COUNT,
                     CS.EFF_RATE_CHANGE,
                     CS.INDUSTRY_CLASS,
                     CS.PLCY_SD_RECUR_FLG,
                     CS.PLCY_SD_FLG_5,
                     CS.PLCY_SD_FLG_6,
                     CS.AWAC_PART_LYR,
                     CS.FF_COMP_NM,
                     CS.FF_PLCY_NBR,
                     CS.FF_EFF_DT,
                     CS.FF_EXP_DT,
                     CS.FF_PER_CLM_AMT,
                     CS.FF_ANN_AGG,
                     CS.FF_PREM,
                     CS.FF_PLCY_FORM,
                     CS.DAYS_TIL_PREM_DUE,
                     CS.EXT_RPTNG_PRD,
                     CS.FL_TX_ACCT_VALUES_ORIG,
                     CS.AAL,
                     CS.FL_TX_EXCH_RT,
                     CS.INFO,
                     CS.REINSTATEMENT_TYPE,
                     CS.REINSTATEMENT_NUMBER,
                     CS.INFO_EXCH_RT,
                     CS.MACH_BRKDWN_SUBLIMIT,
                     CS.MACH_BRKDWN_AGG_LIMIT,
                     CS.MACH_BRKDWN_DED,
                     CS.MACH_BRKDWN_DED_TYPE,
                     CS.MACH_BRKDWN_PD,
                     CS.MACH_BRKDWN_ZONE,
                     CS.MACH_BRKDWN_BI,
                     CS.MACH_BRKDWN_PCT_DED,
                     CS.MACH_BRKDWN_MIN_DED,
                     CS.MACH_BRKDWN_MAX_DED,
                     CS.MACH_BRKDWN_EXCH_RT,
                     CS.OCC_LIMIT,
                     CS.OCC_PART_OF,
                     CS.OCC_ATTACH,
                     CS.OCC_EXCH_RT,
                     CS.OCC_DEFENSE_IN_OUT,
                     CS.OCC_LIMITS_PER_LOC,
                     CS.OCC_FLOOD,
                     CS.DIC,
                     CS.PREMIUM_100_PCT,
                     CS.MB,
                     CS.OCC_RETENTION,
                     CS.AWAC_PCT,
                     CS.EO_PCT,
                     CS.NON_PAY_CANCEL,
                     CS.DO_PCT,
                     CS.OTHER_PCT,
                     CS.OCC_LAYER_NBR,
                     CS.OCC_DESC_1,
                     CS.BLENDED_OTHER_DESCRIPTION,
                     CS.OCC_COVERAGE,
                     CS.OCC_DESC_2,
                     CS.OCC_OTHER_COVERAGE,
                     CS.DED_LIMIT,
                     CS.DED_MAX,
                     CS.DED_MIN,
                     CS.DEDE_EXCH_RT,
                     CS.PROP_DMG_ACCT_VALUES_ORIG,
                     CS.AVERAGE_RATES,
                     CS.EQ_OCC_LIMIT,
                     CS.PROP_DMG_EXCH_RT,
                     CS.PREMIUM_ADJUST_FREQ,
                     CS.EQ_AGG_LIMIT,
                     CS.EQ_DED,
                     CS.EQ_EXCH_RT,
                     CS.EQ_PD,
                     CS.EQ_ZONE,
                     CS.EQ_BI,
                     CS.EQ_PCT_DED,
                     CS.EQ_MIN_DED,
                     CS.EQ_MAX_DED,
                     CS.PER_OCC_RETENTION,
                     CS.AGG_RETENTION,
                     CS.hash_value,
                     INSERTED.be_id,
                     INSERTED.old_be_id,
                     @v_batch_key AS modify_batch_key,
                     1 AS update_mpd,
                     INSERTED.end_date,
                     CS.source_key,
                     CS.DR_AUTO_ATTACH,
                     CS.DR_AUTO_PRIMARY_LIMIT,
                     CS.DR_PREMOPS_ATTACH,
                     CS.DR_PREMOPS_PRIMARY_LIMIT,
                     CS.DR_PRODUCT_ATTACH,
                     CS.DR_PRODUCT_PRIMARY_LIMIT,
                     CS.DR_POLLUTION_ATTACH,
                     CS.DR_POLLUTION_PRIMARY_LIMIT,
                     CS.PLCY_CD
                     ,CS.ProductGroup_SectionCode) AS MERGE_OUT
            WHERE MERGE_OUT.Action_Out = 'UPDATE'
        OPTION  ( MAXDOP 8 );


            /*Gather info for etl_controller*/
            -- Print '/*Gather info for etl_controller*/'

            SELECT @v_rows_processed = COUNT(*)
            FROM EDW_PREPROD.cognos.att_plcy_sect_det (NOLOCK)
            WHERE start_date >= @v_process_start_datetime
                  OR end_date >= @v_process_start_datetime;

            -- Print '@v_rows_processed'

            SET @v_last_processed_event_id = SCOPE_IDENTITY();
            SET @v_process_end_datetime = CURRENT_TIMESTAMP;
            SELECT @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                               @v_max_event_id
                                           );

            /*Update etl_controller:*/

            -- Print '/*Update etl_controller:*/'   

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error,
                @ps_comment = NULL,
                @pn_max_processed_event_id = @v_max_event_id;


            COMMIT TRANSACTION;

        -- Print 'COMMIT TRANSACTION '
        END TRY
        BEGIN CATCH

            -- Print 'BEGIN CATCH'
            IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message
                = 'Error: Loading cognos.att_PLCY_SECT_DET between ' + CAST(@v_last_processed_event_id + 1 AS VARCHAR)
                  + ' and ' + CAST(@v_max_event_id AS VARCHAR) + '.';

            /*Update etl_controller:*/

            -- Print '/*Update etl_controller:*/'

            EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
                @pn_rows_processed = @v_rows_processed,
                @pdt_process_start_datetime = @v_process_start_datetime,
                @pdt_data_datetime = @v_data_datetime,
                @pdt_process_end_datetime = @v_process_end_datetime,
                @pn_error_number = @v_error,
                @ps_comment = @v_user_message,
                @pn_max_processed_event_id = @v_max_event_id;

            /*Log error in error_log table */

            -- Print '/*Log error in error_log table */'

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name,
                @user_message = @v_user_message,
                @status = 0,
                @remedy = 'Contact EDW team';

            /*Raise error to SQL Agent*/

            -- Print'/*Raise error to SQL Agent*/'

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            -- Print 'Before RAISERROR '
            SELECT @v_user_message,
                @v_error_severity,
                @v_error_state;

            -- SELECT @v_user_message, @v_error_severity, @v_error_state

            RAISERROR(@v_user_message, @v_error_severity, @v_error_state);

        -- Print 'After RAISERROR '

        END CATCH;

    END;

