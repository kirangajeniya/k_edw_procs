-- Database: EDW_PREPROD
-- Schema: rekey
-- Procedure: usp_load_cognos_att_plcy_sect_det_from_dbo


CREATE PROCEDURE rekey.usp_load_cognos_att_plcy_sect_det_from_dbo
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

    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN

        BEGIN TRY

            BEGIN TRANSACTION;

  /* DELETE SAME RECORDS FROM edw_preprod.cognos.att_mstr_plcy */
	DELETE plcy--SELECT count(1) 
	FROM  edw_preprod.cognos.att_mstr_plcy plcy
	INNER JOIN rekey.cognos_att_plcy_sect_det_Genius rekey
		ON plcy.BE_ID = rekey.BE_ID
	WHERE plcy.source_key = 2
		AND rekey.END_DATE = '9999-12-31 00:00:00.000'

	/* expire old genius data in cognos.att_plcy_sect_det */
	UPDATE plcy_sect_det
  SET END_DATE = @v_process_start_datetime--SELECT count(1) 
	FROM  edw_preprod.cognos.att_plcy_sect_det plcy_sect_det
	INNER JOIN rekey.cognos_att_plcy_sect_det_Genius rekey
	   ON plcy_sect_det.att_plcy_sect_det_key =rekey.att_plcy_sect_det_key
	WHERE plcy_sect_det.source_key = 2
	  AND plcy_sect_det.END_DATE = '9999-12-31 00:00:00.000'


	DECLARE @RowNumberSeed int
	SELECT @RowNumberSeed = MAX(be_id) FROM edw_preprod.cognos.att_plcy_sect_det
	/* INSERT NEW GENIUS DATA */
   INSERT INTO cognos.att_plcy_sect_det
            ([be_id]
      ,[plcy_sect_det_cd]
      ,[be_name]
      ,[mstr_plcy_cd]
      ,[sir_trigger_text]
      ,[aal_text]
      ,[plcy_sd_end_nbr]
      ,[plcy_sd_capt]
      ,[retention_exch_rt]
      ,[retention_defense_in_out]
      ,[retention_limits_per_loc]
      ,[ri_limit]
      ,[ri_deductible]
      ,[ri_exchange_rate]
      ,[sir_limit]
      ,[sir_trigger]
      ,[sir_exch_rt]
      ,[sir_desc_1]
      ,[sir_desc_2]
      ,[agg_sublimit_amt]
      ,[agg_sublimit_exch_rt]
      ,[agg_sublimit_part_of]
      ,[agg_sublimit_attach]
      ,[agg_sublimit_def_in_out]
      ,[agg_sublimit_per_loc]
      ,[non_terr_premium_100_pct]
      ,[awac_non_terrorism_prem]
      ,[terr_premium_100_pct]
      ,[terr_exch_rt]
      ,[awac_terr_premium]
      ,[tiv]
      ,[tiv_exch_rt]
      ,[account_description]
      ,[total_awac_g_lim]
      ,[total_100_pct_premium]
      ,[gross_limit_usd]
      ,[total_100_pct_premium_usd]
      ,[total_awac_premium_orig]
      ,[total_awac_premium_usd]
      ,[total_nbr_of_layers]
      ,[awac_pct_total]
      ,[wind_occ_limit]
      ,[wind_agg_limit]
      ,[wind_ded]
      ,[wind_pd]
      ,[wind_zone]
      ,[wind_bi]
      ,[wind_pct_ded]
      ,[wind_min_ded]
      ,[wind_max_ded]
      ,[wind_exch_rt]
      ,[extra_expense]
      ,[extra_expense_exch_rt]
      ,[alt_exp_us]
      ,[alt_exp_row]
      ,[layer_number]
      ,[alt_exposure_base_units]
      ,[flood_occ_limit]
      ,[flood_agg_limit]
      ,[flood_ded]
      ,[flood_exch_rt]
      ,[flood_pd]
      ,[flood_zone]
      ,[flood_bi]
      ,[flood_pct_ded]
      ,[flood_min_ded]
      ,[flood_max_ded]
      ,[cntnt_val]
      ,[cntnt_val_usd]
      ,[bi_val]
      ,[bi_value_usd]
      ,[caeq_val]
      ,[caeq_val_usd]
      ,[fl_tx_wind_val]
      ,[fl_tx_wind_val_usd]
      ,[caeq_flg]
      ,[eq_flg]
      ,[flood_flg]
      ,[dic_flg]
      ,[mb_flg]
      ,[net_only_flg]
      ,[sd_orig_curr]
      ,[agg_liab_limit]
      ,[agg_liab_part_of]
      ,[agg_liab_attach]
      ,[agg_liab_defense_inout]
      ,[agg_liab_eq]
      ,[agg_liab_limits_per_loc]
      ,[agg_liab_retention]
      ,[agg_liab_desc_01]
      ,[agg_liab_desc_02]
      ,[agg_liab_exch_rt]
      ,[awac_layer_alae]
      ,[ul_layer_alae]
      ,[sir_layer_alae]
      ,[aop_sublimit]
      ,[aop_aggregate_limit]
      ,[aop_deductible]
      ,[aop_deduct_type]
      ,[aop_exch_rt]
      ,[aop_pd]
      ,[aop_zone]
      ,[aop_bi]
      ,[aop_pct_ded]
      ,[aop_min_deductible]
      ,[aop_max_deductible]
      ,[acct_values_orig]
      ,[rate_change]
      ,[bii_limit]
      ,[bii_exch_rt]
      ,[bii_min]
      ,[bii_max]
      ,[bldg_limit]
      ,[bldg_min]
      ,[bldg_max]
      ,[bldg_exch_rt]
      ,[ca_eq_acct_values_orig]
      ,[reason_i_exposed_awac]
      ,[contents_limit]
      ,[contents_min]
      ,[contents_max]
      ,[contents_exch_rt]
      ,[loss_record_5_year_]
      ,[pollution_code]
      ,[type_of_count]
      ,[eff_rate_change]
      ,[industry_class]
      ,[plcy_sd_recur_flg]
      ,[plcy_sd_flg_5]
      ,[plcy_sd_flg_6]
      ,[awac_part_lyr]
      ,[ff_comp_nm]
      ,[ff_plcy_nbr]
      ,[ff_eff_dt]
      ,[ff_exp_dt]
      ,[ff_per_clm_amt]
      ,[ff_ann_agg]
      ,[ff_prem]
      ,[ff_plcy_form]
      ,[days_til_prem_due]
      ,[ext_rptng_prd]
      ,[fl_tx_acct_values_orig]
      ,[aal]
      ,[fl_tx_exch_rt]
      ,[info]
      ,[reinstatement_type]
      ,[reinstatement_number]
      ,[info_exch_rt]
      ,[mach_brkdwn_sublimit]
      ,[mach_brkdwn_agg_limit]
      ,[mach_brkdwn_ded]
      ,[mach_brkdwn_ded_type]
      ,[mach_brkdwn_pd]
      ,[mach_brkdwn_zone]
      ,[mach_brkdwn_bi]
      ,[mach_brkdwn_pct_ded]
      ,[mach_brkdwn_min_ded]
      ,[mach_brkdwn_max_ded]
      ,[mach_brkdwn_exch_rt]
      ,[occ_limit]
      ,[occ_part_of]
      ,[occ_attach]
      ,[occ_exch_rt]
      ,[occ_defense_in_out]
      ,[occ_limits_per_loc]
      ,[occ_flood]
      ,[dic]
      ,[premium_100_pct]
      ,[mb]
      ,[occ_retention]
      ,[awac_pct]
      ,[eo_pct]
      ,[non_pay_cancel]
      ,[do_pct]
      ,[other_pct]
      ,[occ_layer_nbr]
      ,[occ_desc_1]
      ,[blended_other_description]
      ,[occ_coverage]
      ,[occ_desc_2]
      ,[occ_other_coverage]
      ,[ded_limit]
      ,[ded_min]
      ,[ded_max]
      ,[dede_exch_rt]
      ,[prop_dmg_acct_values_orig]
      ,[average_rates]
      ,[prop_dmg_exch_rt]
      ,[premium_adjust_freq]
      ,[eq_occ_limit]
      ,[eq_agg_limit]
      ,[eq_ded]
      ,[eq_exch_rt]
      ,[eq_pd]
      ,[eq_zone]
      ,[eq_bi]
      ,[eq_pct_ded]
      ,[eq_min_ded]
      ,[eq_max_ded]
      ,[per_occ_retention]
      ,[agg_retention]

      ,[DR_AUTO_ATTACH]
      ,[DR_AUTO_PRIMARY_LIMIT]
      ,[DR_PREMOPS_ATTACH]
      ,[DR_PREMOPS_PRIMARY_LIMIT]
      ,[DR_PRODUCT_ATTACH]
      ,[DR_PRODUCT_PRIMARY_LIMIT]
      ,[DR_POLLUTION_ATTACH]
      ,[DR_POLLUTION_PRIMARY_LIMIT]
      ,[PLCY_CD]

      ,[start_date]
      ,[end_date]
      ,[insert_batch_key]
      ,[modify_batch_key]
      ,[update_mpd]
      ,[source_key]
      ,hash_value
      ,old_be_id

            )

    SELECT  
		--ISNULL(be_id, ROW_NUMBER() OVER ( ORDER BY row_key )) AS be_id ,	
    (@RowNumberSeed + ROW_NUMBER() OVER ( ORDER BY row_key )) AS BE_ID,
       [plcy_sect_det_cd]
      ,[be_name]
      ,plcy_sect_det_cd AS mstr_plcy_cd
      --,NULL AS mstr_plcy_cd
      ,[sir_trigger_text]
      ,[aal_text]
      ,[plcy_sd_end_nbr]
      ,[plcy_sd_capt]
      ,[retention_exch_rt]
      ,[retention_defense_in_out]
      ,[retention_limits_per_loc]
      ,[ri_limit]
      ,[ri_deductible]
      ,[ri_exchange_rate]
      ,[sir_limit]
      ,[sir_trigger]
      ,[sir_exch_rt]
      ,[sir_desc_1]
      ,[sir_desc_2]
      ,[agg_sublimit_amt]
      ,[agg_sublimit_exch_rt]
      ,[agg_sublimit_part_of]
      ,[agg_sublimit_attach]
      ,[agg_sublimit_def_in_out]
      ,[agg_sublimit_per_loc]
      ,[non_terr_premium_100_pct]
      ,[awac_non_terrorism_prem]
      ,[terr_premium_100_pct]
      ,[terr_exch_rt]
      ,[awac_terr_premium]
      ,[tiv]
      ,[tiv_exch_rt]
      ,[account_description]
      ,[total_awac_g_lim]
      ,[total_100_pct_premium]
      ,[gross_limit_usd]
      ,[total_100_pct_premium_usd]
      ,[total_awac_premium_orig]
      ,[total_awac_premium_usd]
      ,[total_nbr_of_layers]
      ,[awac_pct_total]
      ,[wind_occ_limit]
      ,[wind_agg_limit]
      ,[wind_ded]
      ,[wind_pd]
      ,[wind_zone]
      ,[wind_bi]
      ,[wind_pct_ded]
      ,[wind_min_ded]
      ,[wind_max_ded]
      ,[wind_exch_rt]
      ,[extra_expense]
      ,[extra_expense_exch_rt]
      ,[alt_exp_us]
      ,[alt_exp_row]
      ,[layer_number]
      ,[alt_exposure_base_units]
      ,[flood_occ_limit]
      ,[flood_agg_limit]
      ,[flood_ded]
      ,[flood_exch_rt]
      ,[flood_pd]
      ,[flood_zone]
      ,[flood_bi]
      ,[flood_pct_ded]
      ,[flood_min_ded]
      ,[flood_max_ded]
      ,[cntnt_val]
      ,[cntnt_val_usd]
      ,[bi_val]
      ,[bi_value_usd]
      ,[caeq_val]
      ,[caeq_val_usd]
      ,[fl_tx_wind_val]
      ,[fl_tx_wind_val_usd]
      ,[caeq_flg]
      ,[eq_flg]
      ,[flood_flg]
      ,[dic_flg]
      ,[mb_flg]
      ,[net_only_flg]
      ,[sd_orig_curr]
      ,[agg_liab_limit]
      ,[agg_liab_part_of]
      ,[agg_liab_attach]
      ,[agg_liab_defense_inout]
      ,[agg_liab_eq]
      ,[agg_liab_limits_per_loc]
      ,[agg_liab_retention]
      ,[agg_liab_desc_01]
      ,[agg_liab_desc_02]
      ,[agg_liab_exch_rt]
      ,[awac_layer_alae]
      ,[ul_layer_alae]
      ,[sir_layer_alae]
      ,[aop_sublimit]
      ,[aop_aggregate_limit]
      ,[aop_deductible]
      ,[aop_deduct_type]
      ,[aop_exch_rt]
      ,[aop_pd]
      ,[aop_zone]
      ,[aop_bi]
      ,[aop_pct_ded]
      ,[aop_min_deductible]
      ,[aop_max_deductible]
      ,[acct_values_orig]
      ,[rate_change]
      ,[bii_limit]
      ,[bii_exch_rt]
      ,[bii_min]
      ,[bii_max]
      ,[bldg_limit]
      ,[bldg_min]
      ,[bldg_max]
      ,[bldg_exch_rt]
      ,[ca_eq_acct_values_orig]
      ,[reason_i_exposed_awac]
      ,[contents_limit]
      ,[contents_min]
      ,[contents_max]
      ,[contents_exch_rt]
      ,[loss_record_5_year_]
      ,[pollution_code]
      ,[type_of_count]
      ,[eff_rate_change]
      ,[industry_class]
      ,[plcy_sd_recur_flg]
      ,[plcy_sd_flg_5]
      ,[plcy_sd_flg_6]
      ,ISNULL([awac_part_lyr], 0)
      ,ISNULL([ff_comp_nm], 0)
      ,ISNULL([ff_plcy_nbr], 0)
      ,ISNULL([ff_eff_dt], '1900-01-01 00:00:00.000')
      ,ISNULL([ff_exp_dt], '1900-01-01 00:00:00.000')
      ,ISNULL([ff_per_clm_amt], 0)
      ,ISNULL([ff_ann_agg], 0)
      ,ISNULL([ff_prem], 0)
      ,ISNULL([ff_plcy_form], 0)
      ,ISNULL([days_til_prem_due], 0)
      ,ISNULL([ext_rptng_prd], 0)
      ,[fl_tx_acct_values_orig]
      ,[aal]
      ,[fl_tx_exch_rt]
      ,[info]
      ,[reinstatement_type]
      ,[reinstatement_number]
      ,[info_exch_rt]
      ,[mach_brkdwn_sublimit]
      ,[mach_brkdwn_agg_limit]
      ,[mach_brkdwn_ded]
      ,[mach_brkdwn_ded_type]
      ,[mach_brkdwn_pd]
      ,[mach_brkdwn_zone]
      ,[mach_brkdwn_bi]
      ,[mach_brkdwn_pct_ded]
      ,[mach_brkdwn_min_ded]
      ,[mach_brkdwn_max_ded]
      ,[mach_brkdwn_exch_rt]
      ,[occ_limit]
      ,[occ_part_of]
      ,[occ_attach]
      ,[occ_exch_rt]
      ,[occ_defense_in_out]
      ,[occ_limits_per_loc]
      ,[occ_flood]
      ,[dic]
      ,[premium_100_pct]
      ,[mb]
      ,[occ_retention]
      ,[awac_pct]
      ,[eo_pct]
      ,[non_pay_cancel]
      ,[do_pct]
      ,[other_pct]
      ,[occ_layer_nbr]
      ,[occ_desc_1]
      ,[blended_other_description]
      ,[occ_coverage]
      ,[occ_desc_2]
      ,[occ_other_coverage]
      ,[ded_limit]
      ,[ded_min]
      ,[ded_max]
      ,[dede_exch_rt]
      ,[prop_dmg_acct_values_orig]
      ,[average_rates]
      ,[prop_dmg_exch_rt]
      ,[premium_adjust_freq]
      ,[eq_occ_limit]
      ,[eq_agg_limit]
      ,[eq_ded]
      ,[eq_exch_rt]
      ,[eq_pd]
      ,[eq_zone]
      ,[eq_bi]
      ,[eq_pct_ded]
      ,[eq_min_ded]
      ,[eq_max_ded]
      ,[per_occ_retention]
      ,[agg_retention]

      ,[DR_AUTO_ATTACH]
      ,[DR_AUTO_PRIMARY_LIMIT]
      ,[DR_PREMOPS_ATTACH]
      ,[DR_PREMOPS_PRIMARY_LIMIT]
      ,[DR_PRODUCT_ATTACH]
      ,[DR_PRODUCT_PRIMARY_LIMIT]
      ,[DR_POLLUTION_ATTACH]
      ,[DR_POLLUTION_PRIMARY_LIMIT]
      ,[PLCY_CD]
                      
      ,[start_date]
      ,[end_date]
      ,0 AS [insert_batch_key]
      ,[modify_batch_key]
      ,[update_mpd]
      ,[source_key],

                      --SELECT * FROM AW_STG.cognos.stage_att_plcy_sect_det WHERE source_key = 2
--                      SELECT TOP 10 * FROM     EDW_PREPROD.dbo.att_PLCY_SECT_DET_EDW

		SUBSTRING(master.dbo.fn_varbintohexstr(HASHBYTES('SHA1',
                         (	BE_NAME		   
						+   CAST(ISNULL(PLCY_CD, 0) AS VARCHAR(255))
						+  CAST(ISNULL(plcy_sect_det_cd, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(BE_CD, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(MSTR_PLCY_CD, 0) AS VARCHAR(255))
						+  CAST(ISNULL(SIR_TRIGGER_TEXT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AAL_TEXT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(PLCY_SD_END_NBR, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(SectionDetailEndorsementStartDate, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(SectionDetailEndorsementEndDate, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(ProductCode, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(LOBCode, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(PUCCode, 0) AS VARCHAR(255))
						+  CAST(ISNULL(PLCY_SD_CAPT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(PLCY_SD_RECUR_FLG, 0) AS VARCHAR(255))
						+  CAST(ISNULL(PLCY_SD_FLG_5, 0) AS VARCHAR(255))
						+  CAST(ISNULL(PLCY_SD_FLG_6, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(PLCY_SD_CONST_CD, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(PLCY_SD_RSK_LOC_CD, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(PLCY_SD_AREA_2_CD, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(PLCY_SD_AREA_3_CD, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(PLCY_SD_GEO_CLASS_CD, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(ProductGroup_SectionCode, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(Kalido_TransactionDateTime, 0) AS VARCHAR(255))
						+  CAST(ISNULL(CNTNT_VAL, 0) AS VARCHAR(255))
						+  CAST(ISNULL(CNTNT_VAL_USD, 0) AS VARCHAR(255))
						+  CAST(ISNULL(BI_VAL, 0) AS VARCHAR(255))
						+  CAST(ISNULL(BI_VALUE_USD, 0) AS VARCHAR(255))
						+  CAST(ISNULL(CAEQ_VAL, 0) AS VARCHAR(255))
						+  CAST(ISNULL(CAEQ_VAL_USD, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FL_TX_WIND_VAL, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FL_TX_WIND_VAL_USD, 0) AS VARCHAR(255))
						+  CAST(ISNULL(CAEQ_FLG, 0) AS VARCHAR(255))
						+  CAST(ISNULL(EQ_FLG, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FLOOD_FLG, 0) AS VARCHAR(255))
						+  CAST(ISNULL(DIC_FLG, 0) AS VARCHAR(255))
						+  CAST(ISNULL(MB_FLG, 0) AS VARCHAR(255))
						+  CAST(ISNULL(NET_ONLY_FLG, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AWAC_PART_LYR, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FF_COMP_NM, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FF_PLCY_NBR, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FF_EFF_DT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FF_EXP_DT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FF_PER_CLM_AMT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FF_ANN_AGG, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FF_PREM, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FF_PLCY_FORM, 0) AS VARCHAR(255))
						+  CAST(ISNULL(DAYS_TIL_PREM_DUE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(EXT_RPTNG_PRD, 0) AS VARCHAR(255))
						+  CAST(ISNULL(SD_ORIG_CURR, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AGG_LIAB_LIMIT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AGG_LIAB_PART_OF, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AGG_LIAB_ATTACH, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AGG_LIAB_DEFENSE_INOUT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AGG_LIAB_EQ, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AGG_LIAB_LIMITS_PER_LOC, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AGG_LIAB_RETENTION, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AGG_LIAB_DESC_01, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AGG_LIAB_DESC_02, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AGG_LIAB_EXCH_RT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AWAC_LAYER_ALAE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(UL_LAYER_ALAE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(SIR_LAYER_ALAE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AOP_SUBLIMIT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AOP_AGGREGATE_LIMIT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AOP_DEDUCTIBLE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AOP_DEDUCT_TYPE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AOP_EXCH_RT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AOP_PD, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AOP_ZONE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AOP_BI, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AOP_PCT_DED, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AOP_MIN_DEDUCTIBLE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AOP_MAX_DEDUCTIBLE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(ACCT_VALUES_ORIG, 0) AS VARCHAR(255))
						+  CAST(ISNULL(RATE_CHANGE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(BII_LIMIT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(BII_EXCH_RT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(BII_MIN, 0) AS VARCHAR(255))
						+  CAST(ISNULL(BII_MAX, 0) AS VARCHAR(255))
						+  CAST(ISNULL(BLDG_LIMIT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(BLDG_MIN, 0) AS VARCHAR(255))
						+  CAST(ISNULL(BLDG_MAX, 0) AS VARCHAR(255))
						+  CAST(ISNULL(BLDG_EXCH_RT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(CA_EQ_ACCT_VALUES_ORIG, 0) AS VARCHAR(255))
						+  CAST(ISNULL(REASON_I_EXPOSED_AWAC, 0) AS VARCHAR(255))
						+  CAST(ISNULL(CONTENTS_LIMIT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(CONTENTS_MIN, 0) AS VARCHAR(255))
						+  CAST(ISNULL(CONTENTS_MAX, 0) AS VARCHAR(255))
						+  CAST(ISNULL(CONTENTS_EXCH_RT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(LOSS_RECORD_5_YEAR_, 0) AS VARCHAR(255))
						+  CAST(ISNULL(POLLUTION_CODE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(TYPE_OF_COUNT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(EFF_RATE_CHANGE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(INDUSTRY_CLASS, 0) AS VARCHAR(255))
						+  CAST(ISNULL(ALT_EXP_US, 0) AS VARCHAR(255))
						+  CAST(ISNULL(ALT_EXP_ROW, 0) AS VARCHAR(255))
						+  CAST(ISNULL(LAYER_NUMBER, 0) AS VARCHAR(255))
						+  CAST(ISNULL(ALT_EXPOSURE_BASE_UNITS, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FLOOD_OCC_LIMIT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FLOOD_AGG_LIMIT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FLOOD_DED, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FLOOD_EXCH_RT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FLOOD_PD, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FLOOD_ZONE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FLOOD_BI, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FLOOD_PCT_DED, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FLOOD_MIN_DED, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FLOOD_MAX_DED, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FL_TX_ACCT_VALUES_ORIG, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AAL, 0) AS VARCHAR(255))
						+  CAST(ISNULL(FL_TX_EXCH_RT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(INFO, 0) AS VARCHAR(255))
						+  CAST(ISNULL(REINSTATEMENT_TYPE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(REINSTATEMENT_NUMBER, 0) AS VARCHAR(255))
						+  CAST(ISNULL(INFO_EXCH_RT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(MACH_BRKDWN_SUBLIMIT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(MACH_BRKDWN_AGG_LIMIT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(MACH_BRKDWN_DED, 0) AS VARCHAR(255))
						+  CAST(ISNULL(MACH_BRKDWN_DED_TYPE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(MACH_BRKDWN_PD, 0) AS VARCHAR(255))
						+  CAST(ISNULL(MACH_BRKDWN_ZONE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(MACH_BRKDWN_BI, 0) AS VARCHAR(255))
						+  CAST(ISNULL(MACH_BRKDWN_PCT_DED, 0) AS VARCHAR(255))
						+  CAST(ISNULL(MACH_BRKDWN_MIN_DED, 0) AS VARCHAR(255))
						+  CAST(ISNULL(MACH_BRKDWN_MAX_DED, 0) AS VARCHAR(255))
						+  CAST(ISNULL(MACH_BRKDWN_EXCH_RT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(OCC_LIMIT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(OCC_PART_OF, 0) AS VARCHAR(255))
						+  CAST(ISNULL(OCC_ATTACH, 0) AS VARCHAR(255))
						+  CAST(ISNULL(OCC_EXCH_RT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(OCC_DEFENSE_IN_OUT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(OCC_LIMITS_PER_LOC, 0) AS VARCHAR(255))
						+  CAST(ISNULL(OCC_FLOOD, 0) AS VARCHAR(255))
						+  CAST(ISNULL(DIC, 0) AS VARCHAR(255))
						+  CAST(ISNULL(PREMIUM_100_PCT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(MB, 0) AS VARCHAR(255))
						+  CAST(ISNULL(OCC_RETENTION, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AWAC_PCT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(EO_PCT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(NON_PAY_CANCEL, 0) AS VARCHAR(255))
						+  CAST(ISNULL(DO_PCT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(OTHER_PCT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(OCC_LAYER_NBR, 0) AS VARCHAR(255))
						+  CAST(ISNULL(OCC_DESC_1, 0) AS VARCHAR(255))
						+  CAST(ISNULL(BLENDED_OTHER_DESCRIPTION, 0) AS VARCHAR(255))
						+  CAST(ISNULL(OCC_COVERAGE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(OCC_DESC_2, 0) AS VARCHAR(255))
						+  CAST(ISNULL(OCC_OTHER_COVERAGE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(DED_LIMIT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(DED_MAX, 0) AS VARCHAR(255))
						+  CAST(ISNULL(DED_MIN, 0) AS VARCHAR(255))
						+  CAST(ISNULL(DEDE_EXCH_RT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(PROP_DMG_ACCT_VALUES_ORIG, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AVERAGE_RATES, 0) AS VARCHAR(255))
						+  CAST(ISNULL(PROP_DMG_EXCH_RT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(PREMIUM_ADJUST_FREQ, 0) AS VARCHAR(255))
						+  CAST(ISNULL(EQ_OCC_LIMIT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(EQ_AGG_LIMIT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(EQ_DED, 0) AS VARCHAR(255))
						+  CAST(ISNULL(EQ_EXCH_RT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(EQ_PD, 0) AS VARCHAR(255))
						+  CAST(ISNULL(EQ_ZONE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(EQ_BI, 0) AS VARCHAR(255))
						+  CAST(ISNULL(EQ_PCT_DED, 0) AS VARCHAR(255))
						+  CAST(ISNULL(EQ_MIN_DED, 0) AS VARCHAR(255))
						+  CAST(ISNULL(EQ_MAX_DED, 0) AS VARCHAR(255))
						+  CAST(ISNULL(PER_OCC_RETENTION, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AGG_RETENTION, 0) AS VARCHAR(255))
						+  CAST(ISNULL(RETENTION_EXCH_RT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(RETENTION_DEFENSE_IN_OUT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(RETENTION_LIMITS_PER_LOC, 0) AS VARCHAR(255))
						+  CAST(ISNULL(RI_LIMIT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(RI_DEDUCTIBLE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(RI_EXCHANGE_RATE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(SIR_LIMIT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(SIR_TRIGGER, 0) AS VARCHAR(255))
						+  CAST(ISNULL(SIR_EXCH_RT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(SIR_DESC_1, 0) AS VARCHAR(255))
						+  CAST(ISNULL(SIR_DESC_2, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AGG_SUBLIMIT_AMT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AGG_SUBLIMIT_EXCH_RT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AGG_SUBLIMIT_PART_OF, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AGG_SUBLIMIT_ATTACH, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AGG_SUBLIMIT_DEF_IN_OUT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AGG_SUBLIMIT_PER_LOC, 0) AS VARCHAR(255))
						+  CAST(ISNULL(NON_TERR_PREMIUM_100_PCT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AWAC_NON_TERRORISM_PREM, 0) AS VARCHAR(255))
						+  CAST(ISNULL(TERR_PREMIUM_100_PCT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(TERR_EXCH_RT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AWAC_TERR_PREMIUM, 0) AS VARCHAR(255))
						+  CAST(ISNULL(TIV, 0) AS VARCHAR(255))
						+  CAST(ISNULL(TIV_EXCH_RT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(ACCOUNT_DESCRIPTION, 0) AS VARCHAR(255))
						+  CAST(ISNULL(TOTAL_AWAC_G_LIM, 0) AS VARCHAR(255))
						+  CAST(ISNULL(TOTAL_100_PCT_PREMIUM, 0) AS VARCHAR(255))
						+  CAST(ISNULL(GROSS_LIMIT_USD, 0) AS VARCHAR(255))
						+  CAST(ISNULL(TOTAL_100_PCT_PREMIUM_USD, 0) AS VARCHAR(255))
						+  CAST(ISNULL(TOTAL_AWAC_PREMIUM_ORIG, 0) AS VARCHAR(255))
						+  CAST(ISNULL(TOTAL_AWAC_PREMIUM_USD, 0) AS VARCHAR(255))
						+  CAST(ISNULL(TOTAL_NBR_OF_LAYERS, 0) AS VARCHAR(255))
						+  CAST(ISNULL(AWAC_PCT_TOTAL, 0) AS VARCHAR(255))
						+  CAST(ISNULL(WIND_OCC_LIMIT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(WIND_AGG_LIMIT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(WIND_DED, 0) AS VARCHAR(255))
						+  CAST(ISNULL(WIND_PD, 0) AS VARCHAR(255))
						+  CAST(ISNULL(WIND_ZONE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(WIND_BI, 0) AS VARCHAR(255))
						+  CAST(ISNULL(WIND_PCT_DED, 0) AS VARCHAR(255))
						+  CAST(ISNULL(WIND_MIN_DED, 0) AS VARCHAR(255))
						+  CAST(ISNULL(WIND_MAX_DED, 0) AS VARCHAR(255))
						+  CAST(ISNULL(WIND_EXCH_RT, 0) AS VARCHAR(255))
						+  CAST(ISNULL(EXTRA_EXPENSE, 0) AS VARCHAR(255))
						+  CAST(ISNULL(EXTRA_EXPENSE_EXCH_RT, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(NYFTZ, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(SUBAUTOATTACH, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(SUBAUTOPRIMARYLIMIT, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(SUBPREMOPSATTACH, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(SUBPREMOPSPRIMARYLIMIT, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(SUBPRODUCTSATTACH, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(SUBPRODUCTSPRIMARYLIMIT, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(SUBPOLLUTIONATTACH, 0) AS VARCHAR(255))
						--+  CAST(ISNULL(SUBPOLLUTIONPRIMARYLIMIT, 0) AS VARCHAR(255))
            ))),
                        3, 32) AS hash_value
                        
        --  ,'' AS hash_value
				  ,[old_be_id]
		FROM    ( SELECT    DISTINCT s.be_id AS be_id,
                        s.PLCY_SECT_DET_cd AS row_key
      ,s.[plcy_sect_det_cd]
      ,s.[be_name]
      --,[mstr_plcy_cd]
      ,s.plcy_sect_det_cd AS mstr_plcy_cd
      ,s.[sir_trigger_text]
      ,s.[aal_text]
      ,s.[plcy_sd_end_nbr]
      ,s.[plcy_sd_capt]
      ,s.[retention_exch_rt]
      ,s.[retention_defense_in_out]
      ,s.[retention_limits_per_loc]
      ,s.[ri_limit]
      ,s.[ri_deductible]
      ,s.[ri_exchange_rate]
      ,s.[sir_limit]
      ,s.[sir_trigger]
      ,s.[sir_exch_rt]
      ,s.[sir_desc_1]
      ,s.[sir_desc_2]
      ,s.[agg_sublimit_amt]
      ,s.[agg_sublimit_exch_rt]
      ,s.[agg_sublimit_part_of]
      ,s.[agg_sublimit_attach]
      ,s.[agg_sublimit_def_in_out]
      ,s.[agg_sublimit_per_loc]
      ,s.[non_terr_premium_100_pct]
      ,s.[awac_non_terrorism_prem]
      ,s.[terr_premium_100_pct]
      ,s.[terr_exch_rt]
      ,s.[awac_terr_premium]
      ,s.[tiv]
      ,s.[tiv_exch_rt]
      ,s.[account_description]
      ,s.[total_awac_g_lim]
      ,s.[total_100_pct_premium]
      ,s.[gross_limit_usd]
      ,s.[total_100_pct_premium_usd]
      ,s.[total_awac_premium_orig]
      ,s.[total_awac_premium_usd]
      ,s.[total_nbr_of_layers]
      ,s.[awac_pct_total]
      ,s.[wind_occ_limit]
      ,s.[wind_agg_limit]
      ,s.[wind_ded]
      ,s.[wind_pd]
      ,s.[wind_zone]
      ,s.[wind_bi]
      ,s.[wind_pct_ded]
      ,s.[wind_min_ded]
      ,s.[wind_max_ded]
      ,s.[wind_exch_rt]
      ,s.[extra_expense]
      ,s.[extra_expense_exch_rt]
      ,s.[alt_exp_us]
      ,s.[alt_exp_row]
      ,s.[layer_number]
      ,s.[alt_exposure_base_units]
      ,s.[flood_occ_limit]
      ,s.[flood_agg_limit]
      ,s.[flood_ded]
      ,s.[flood_exch_rt]
      ,s.[flood_pd]
      ,s.[flood_zone]
      ,s.[flood_bi]
      ,s.[flood_pct_ded]
      ,s.[flood_min_ded]
      ,s.[flood_max_ded]
      ,s.[cntnt_val]
      ,s.[cntnt_val_usd]
      ,s.[bi_val]
      ,s.[bi_value_usd]
      ,s.[caeq_val]
      ,s.[caeq_val_usd]
      ,s.[fl_tx_wind_val]
      ,s.[fl_tx_wind_val_usd]
      ,s.[caeq_flg]
      ,s.[eq_flg]
      ,s.[flood_flg]
      ,s.[dic_flg]
      ,s.[mb_flg]
      ,s.[net_only_flg]
      ,s.[sd_orig_curr]
      ,s.[agg_liab_limit]
      ,s.[agg_liab_part_of]
      ,s.[agg_liab_attach]
      ,s.[agg_liab_defense_inout]
      ,s.[agg_liab_eq]
      ,s.[agg_liab_limits_per_loc]
      ,s.[agg_liab_retention]
      ,s.[agg_liab_desc_01]
      ,s.[agg_liab_desc_02]
      ,s.[agg_liab_exch_rt]
      ,s.[awac_layer_alae]
      ,s.[ul_layer_alae]
      ,s.[sir_layer_alae]
      ,s.[aop_sublimit]
      ,s.[aop_aggregate_limit]
      ,s.[aop_deductible]
      ,s.[aop_deduct_type]
      ,s.[aop_exch_rt]
      ,s.[aop_pd]
      ,s.[aop_zone]
      ,s.[aop_bi]
      ,s.[aop_pct_ded]
      ,s.[aop_min_deductible]
      ,s.[aop_max_deductible]
      ,s.[acct_values_orig]
      ,s.[rate_change]
      ,s.[bii_limit]
      ,s.[bii_exch_rt]
      ,s.[bii_min]
      ,s.[bii_max]
      ,s.[bldg_limit]
      ,s.[bldg_min]
      ,s.[bldg_max]
      ,s.[bldg_exch_rt]
      ,s.[ca_eq_acct_values_orig]
      ,s.[reason_i_exposed_awac]
      ,s.[contents_limit]
      ,s.[contents_min]
      ,s.[contents_max]
      ,s.[contents_exch_rt]
      ,s.[loss_record_5_year_]
      ,s.[pollution_code]
      ,s.[type_of_count]
      ,s.[eff_rate_change]
      ,s.[industry_class]
      ,s.[plcy_sd_recur_flg]
      ,s.[plcy_sd_flg_5]
      ,s.[plcy_sd_flg_6]
      ,s.[awac_part_lyr]
      ,s.[ff_comp_nm]
      ,s.[ff_plcy_nbr]
      ,s.[ff_eff_dt]
      ,s.[ff_exp_dt]
      ,s.[ff_per_clm_amt]
      ,s.[ff_ann_agg]
      ,s.[ff_prem]
      ,s.[ff_plcy_form]
      ,s.[days_til_prem_due]
      ,s.[ext_rptng_prd]
      ,s.[fl_tx_acct_values_orig]
      ,s.[aal]
      ,s.[fl_tx_exch_rt]
      ,s.[info]
      ,s.[reinstatement_type]
      ,s.[reinstatement_number]
      ,s.[info_exch_rt]
      ,s.[mach_brkdwn_sublimit]
      ,s.[mach_brkdwn_agg_limit]
      ,s.[mach_brkdwn_ded]
      ,s.[mach_brkdwn_ded_type]
      ,s.[mach_brkdwn_pd]
      ,s.[mach_brkdwn_zone]
      ,s.[mach_brkdwn_bi]
      ,s.[mach_brkdwn_pct_ded]
      ,s.[mach_brkdwn_min_ded]
      ,s.[mach_brkdwn_max_ded]
      ,s.[mach_brkdwn_exch_rt]
      ,s.[occ_limit]
      ,s.[occ_part_of]
      ,s.[occ_attach]
      ,s.[occ_exch_rt]
      ,s.[occ_defense_in_out]
      ,s.[occ_limits_per_loc]
      ,s.[occ_flood]
      ,s.[dic]
      ,s.[premium_100_pct]
      ,s.[mb]
      ,s.[occ_retention]
      ,s.[awac_pct]
      ,s.[eo_pct]
      ,s.[non_pay_cancel]
      ,s.[do_pct]
      ,s.[other_pct]
      ,s.[occ_layer_nbr]
      ,s.[occ_desc_1]
      ,s.[blended_other_description]
      ,s.[occ_coverage]
      ,s.[occ_desc_2]
      ,s.[occ_other_coverage]
      ,s.[ded_limit]
      ,s.[ded_min]
      ,s.[ded_max]
      ,s.[dede_exch_rt]
      ,s.[prop_dmg_acct_values_orig]
      ,s.[average_rates]
      ,s.[prop_dmg_exch_rt]
      ,s.[premium_adjust_freq]
      ,s.[eq_occ_limit]
      ,s.[eq_agg_limit]
      ,s.[eq_ded]
      ,s.[eq_exch_rt]
      ,s.[eq_pd]
      ,s.[eq_zone]
      ,s.[eq_bi]
      ,s.[eq_pct_ded]
      ,s.[eq_min_ded]
      ,s.[eq_max_ded]
      ,s.[per_occ_retention]
      ,s.[agg_retention]
      ,s.[start_date]
      ,s.[end_date]
      ,NULL AS insert_batch_key--s.[insert_batch_key]
      ,NULL AS modify_batch_key--s.[modify_batch_key]
      ,NULL AS update_mpd--s.[update_mpd]
      --,[source_key]
      ,2 AS source_key
      ,NULL AS [hash_value]
      --,[old_be_id]
      ,s.be_id AS old_be_id
      ,s.[DR_AUTO_ATTACH]
      ,s.[DR_AUTO_PRIMARY_LIMIT]
      ,s.[DR_PREMOPS_ATTACH]
      ,s.[DR_PREMOPS_PRIMARY_LIMIT]
      ,s.[DR_PRODUCT_ATTACH]
      ,s.[DR_PRODUCT_PRIMARY_LIMIT]
      ,s.[DR_POLLUTION_ATTACH]
      ,s.[DR_POLLUTION_PRIMARY_LIMIT]
      ,s.[PLCY_CD]


--SELECT TOP 10 *
--SELECT COUNT(*)
--SELECT *
 FROM edw_preprod.dbo.ATT_PLCY_SECT_DET_EDW s
              --FROM      AW_STG.kalido.ATT_PLCY_SECT s
                        --LEFT JOIN EDW_PREPROD.cognos.att_PLCY_SECT_DET tt ON s.plcy_sect_det_cd collate database_default = tt.plcy_sect_det_cd

                        --                                      AND tt.end_date = '9999-12-31'
                        --                                      AND tt.source_key = 2
															  
                                WHERE 1 = 1
                                AND s.END_DATE = '9999-12-31 00:00:00.000'
                                AND s.be_id NOT IN (SELECT old_be_id FROM edw_preprod.cognos.att_PLCY_SECT_DET WHERE source_key = 2 AND END_DATE = '9999-12-31 00:00:00.000')
--AND s.plcy_sect_det_cd NOT LIKE 'D%' AND s.BE_ID NOT LIKE 'P%'
--AND ISNUMERIC(s.plcy_sect_det_cd) = 1
AND s.plcy_sect_det_cd NOT LIKE 'D%'
--AND s.plcy_sect_det_cd NOT LIKE '%L%'
AND s.plcy_sect_det_cd NOT LIKE '%/%'
AND s.plcy_sect_det_cd NOT LIKE 'RI%'
and s.plcy_sect_det_cd <> '$NOOID'
and s.plcy_sect_det_cd <> 'NOOID'
and s.plcy_sect_det_cd <> 'Not classified at this level'
and s.plcy_sect_det_cd not like 'H%'
and s.plcy_sect_det_cd not like 'L%'
and s.plcy_sect_det_cd not like '%[_]%'
--and s.sir_trigger_text is not null
--and s.SECT_TYPE <> '-9999'
--AND s.plcy_sect_det_cd LIKE '50698700701%'
--AND s.plcy_sect_det_cd = '64924100401001'
--AND s.plcy_sect_det_cd = '77556900103001'

             ) source_data    
		/*Update etl_controller:*/

				--EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
				--	@pn_rows_processed = @v_rows_processed,
				--	@pdt_data_datetime = @v_data_datetime,
				--	@pdt_process_start_datetime = @v_process_start_datetime,
				--	@pdt_process_end_datetime = @v_process_end_datetime,
				--	@pn_error_number = @v_error,
				--	@ps_comment = NULL,
				--	@pn_max_processed_event_id = @v_max_event_id;


				COMMIT TRANSACTION;

        END TRY
        BEGIN CATCH

            IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

            SET @v_process_end_datetime = CURRENT_TIMESTAMP;

            SET @v_user_message
                = 'Error: Loading Rekey cognos.att_clm error msg: ' +ERROR_MESSAGE();

            /*Update etl_controller:*/

            --EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
            --    @pn_rows_processed = @v_rows_processed,
            --    @pdt_process_start_datetime = @v_process_start_datetime,
            --    @pdt_data_datetime = @v_data_datetime,
            --    @pdt_process_end_datetime = @v_process_end_datetime,
            --    @pn_error_number = @v_error,
            --    @ps_comment = @v_user_message,
            --    @pn_max_processed_event_id = @v_max_event_id;

            /*Log error in error_log table */

            EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
                @object_name = @v_object_name,
                @user_message = @v_user_message,
                @status = 0,
                @remedy = 'Contact EDW team';

            /*Raise error to SQL Agent*/

            SET @v_user_message = ERROR_MESSAGE();
            SET @v_error_severity = ERROR_SEVERITY();
            SET @v_error_state = ERROR_STATE();

            RAISERROR(@v_user_message, @v_error_severity, @v_error_state);

        END CATCH;

    END;
