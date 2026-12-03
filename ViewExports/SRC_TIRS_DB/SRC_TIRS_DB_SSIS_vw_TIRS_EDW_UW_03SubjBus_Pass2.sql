




CREATE VIEW SSIS.[vw_TIRS_EDW_UW_03SubjBus_Pass2]
AS
    SELECT  dbo.trty_master.trty_nm ,
            dbo.trty_master.trty_key ,
            dbo.trty_master.trty_no ,
            dbo.trty_master.und_yr ,
            sec_recap.section_key ,
            sec.section_no ,
            trty_lob.lob_cd ,
            sec.coverage_cd ,
            coverage_cds.desc_txt AS coverage_text ,
            sec.attachment_cd ,
            attachment_cds.desc_txt AS attachment_text ,
            sec.loss_period_cd ,
            loss_period.desc_txt AS loss_period_text ,
            sec.sunset_clause_cd ,
            sunset_clause.desc_txt AS sunset_clause_text ,
            sec.sunset_mo ,
            MAX(ISNULL(trty_lob.prem_pct, 0)) AS prem_pct ,
            MAX(ISNULL(trty_lob.max_pol_lmt_amt, 0)) AS max_pol_lmt_amt ,
            sec.pol_max_mo ,
            sec.pol_avg_mo ,
            sec.pol_max_retro_dt ,
            sec.pol_avg_retro_dt ,
            sec.extended_max_mo ,
            sec.extended_avg_mo ,
            sec.common_incept_dt ,
            sec.common_expir_dt ,
            sec.cm_prem_pct ,
            sec.occ_prem_pct ,
            sec.cm_max_pol_lmt ,
            sec.occ_max_pol_lmt ,
            sec.trty_type_cd ,
            trty_type_cds.desc_txt AS trty_type_text ,
            sec.co_ins_factor_pct ,
            sec.co_ins_factor_flg ,
            sec.actual_sign_ln_pct ,
            sec.loss_basis_cd ,
            loss_basis.desc_txt AS loss_basis_text ,
            sec.estimated_loss ,
            sec.standard_deviation ,
            sec.program_nm ,
            sec.layer_cd ,
            layer_cds.desc_txt AS layer_text ,
            sec.alae_cd ,
            alae_cds.desc_txt AS alae_text ,
            sec.sir_ded_cd ,
            sir_cds.desc_txt AS sir_text ,
            sec.reluctance_factor ,
            premium.curr_cd ,
            curr_names.curr_nm AS prem_curr ,
            premium.xch_rt ,
            premium.accum_prem_flg ,
            sec_recap.lmt_amt_us ,
            sec_recap.retention_us ,
            sec_recap.trc_limit_us ,
            sec.prem_rt_basis_cd ,
            prem_rt_cds.desc_txt AS prem_rt_basis_text ,
            sec.prem_adj_dt ,
            sec.prem_adj_dt_final ,
            sec.prem_adj_freq_cd ,
            cal_freq.desc_txt AS prem_adj_freq_text ,
            premium.subject_prem_amt ,
            premium.xol_rt ,
            premium.estim_prem_amt ,
            premium.deposit_prem_amt ,
            premium.flat_min_prem_amt ,
            sec_recap.trc_estim_prem_us , ---sec_recap.trc_limit_us AS Expr1, 
            dbo.trty_master.cat_model_type_cd ,
            dbo.trty_master.cat_model_version ,
            dbo.trty_master.loss_ratio ,
            dbo.trty_master.expected_margin ,
            dbo.trty_master.init_base_curr_cd ,
            curr_names_init.curr_iso_cd AS init_base_curr_text ,
            dbo.trty_master.init_epi_base ,
            dbo.trty_master.init_epi_usd ,
            acq_xpns.ced_comm_flat_pct ,
            acq_xpns.ovr_pct ,
            acq_xpns.ovr_base_cd ,
            ovr_base_cds.desc_txt AS over_base_text ,
            acq_xpns.ced_comm_xceed_pct ,
            acq_xpns.ced_comm_xceed_flg ,
            acq_xpns.prem_tax_pct ,
            acq_xpns.survey_fee_pct ,
            acq_xpns.survey_flg ,
            acq_xpns.brkr_pct ,
            acq_xpns.brkr_base_cd ,
            brkr_base_cds.desc_txt AS brkr_base_text ,
            acq_xpns.brkr_fee_amt ,
            acq_xpns.brkr_fee_curr_cd ,
            curr_names_brkrcurr.curr_nm AS brkr_fee_curr ,
            acq_xpns.no_clm_rebate ,
            acq_xpns.no_clm_rebate_dt
    FROM    dbo.xrf_trty_type_cds trty_type_cds
            RIGHT OUTER JOIN dbo.xrf_prem_rt_cds prem_rt_cds
            RIGHT OUTER JOIN dbo.xrf_attachment_cds attachment_cds
            RIGHT OUTER JOIN dbo.xrf_curr_names curr_names
            INNER JOIN dbo.trty_premium premium ON curr_names.curr_cd = premium.curr_cd
            RIGHT OUTER JOIN dbo.trty_section sec
            INNER JOIN dbo.trty_lob trty_lob
            INNER JOIN dbo.trty_master ON dbo.trty_master.trty_key = trty_lob.trty_key
            INNER JOIN dbo.trty_section_recap sec_recap ON dbo.trty_master.trty_key = sec_recap.trty_key ON sec.section_key = sec_recap.section_key
                                                              AND sec.section_key = trty_lob.section_key
            INNER JOIN ( SELECT DISTINCT
                                *
                         FROM   SSIS.vw_TIRS_UW_EDW_NoMatch_PremCurr
                       ) NoMatch ON sec.trty_key = NoMatch.trty_key
                                    AND sec.section_key = NoMatch.section_key
                                    AND trty_lob.lob_cd = NoMatch.lob_cd
                                    AND dbo.trty_master.trty_key = NoMatch.trty_key ON premium.trty_key = dbo.trty_master.trty_key
                                                              AND premium.section_key = sec.section_key
            LEFT OUTER JOIN dbo.trty_acq_xpns acq_xpns ON sec.section_key = acq_xpns.section_key
                                                          AND sec.trty_key = acq_xpns.trty_key ON attachment_cds.attachment_cd = sec.attachment_cd
            LEFT OUTER JOIN dbo.xrf_curr_names curr_names_init ON dbo.trty_master.init_base_curr_cd = curr_names_init.curr_cd
            LEFT OUTER JOIN dbo.xrf_curr_names curr_names_brkrcurr ON curr_names_brkrcurr.curr_cd = acq_xpns.brkr_fee_curr_cd
            LEFT OUTER JOIN dbo.xrf_loss_period loss_period ON sec.loss_period_cd = loss_period.loss_period_cd
            LEFT OUTER JOIN dbo.xrf_coverage_cds coverage_cds ON sec.coverage_cd = coverage_cds.coverage_cd ON prem_rt_cds.prem_rt_basis_cd = sec.prem_rt_basis_cd ON trty_type_cds.trty_type_cd = sec.trty_type_cd
            LEFT OUTER JOIN dbo.xrf_loss_basis loss_basis ON sec.loss_basis_cd = loss_basis.loss_basis_cd
            LEFT OUTER JOIN dbo.xrf_sunset_clause sunset_clause ON sec.sunset_clause_cd = sunset_clause.sunset_clause_cd
            LEFT OUTER JOIN dbo.xrf_layer_cds layer_cds ON sec.layer_cd = layer_cds.layer_cd
            LEFT OUTER JOIN dbo.xrf_alae_cds alae_cds ON sec.alae_cd = alae_cds.alae_cd
            LEFT OUTER JOIN dbo.xrf_sir_cds sir_cds ON sec.sir_ded_cd = sir_cds.sir_ded_cd
            LEFT OUTER JOIN dbo.xrf_cal_freq cal_freq ON sec.prem_adj_freq_cd = cal_freq.cal_freq_cd
            LEFT OUTER JOIN dbo.xrf_ovr_base_cds ovr_base_cds ON acq_xpns.ovr_base_cd = ovr_base_cds.ovr_base_cd
            LEFT OUTER JOIN dbo.xrf_brkr_base_cds brkr_base_cds ON acq_xpns.brkr_base_cd = brkr_base_cds.brkr_base_cd
    WHERE   dbo.trty_master.status_flg <> 'T'
    GROUP BY dbo.trty_master.trty_nm ,
            dbo.trty_master.trty_key ,
            dbo.trty_master.trty_no ,
            dbo.trty_master.und_yr ,
            sec_recap.section_key ,
            sec.section_no ,
            sec.coverage_cd ,
            coverage_cds.desc_txt ,
            sec.attachment_cd ,
            attachment_cds.desc_txt ,
            sec.loss_period_cd ,
            loss_period.desc_txt ,
            sec.sunset_clause_cd ,
            sunset_clause.desc_txt ,
            sec.sunset_mo ,
            sec.pol_max_mo ,
            sec.pol_avg_mo ,
            sec.pol_max_retro_dt ,
            sec.pol_avg_retro_dt ,
            sec.extended_max_mo ,
            sec.extended_avg_mo ,
            sec.common_incept_dt ,
            sec.common_expir_dt ,
            sec.cm_prem_pct ,
            sec.occ_prem_pct ,
            sec.cm_max_pol_lmt ,
            sec.occ_max_pol_lmt ,
            sec.trty_type_cd ,
            trty_type_cds.desc_txt ,
            sec.co_ins_factor_pct ,
            sec.co_ins_factor_flg ,
            sec.actual_sign_ln_pct ,
            sec.loss_basis_cd ,
            loss_basis.desc_txt ,
            sec.estimated_loss ,
            sec.standard_deviation ,
            sec.program_nm ,
            sec.layer_cd ,
            layer_cds.desc_txt ,
            sec.alae_cd ,
            alae_cds.desc_txt ,
            sec.sir_ded_cd ,
            sir_cds.desc_txt ,
            sec.reluctance_factor ,
            premium.curr_cd ,
            curr_names.curr_nm ,
            premium.xch_rt ,
            premium.accum_prem_flg ,
            sec_recap.lmt_amt_us ,
            sec_recap.retention_us ,
            sec_recap.trc_limit_us ,
            sec.prem_rt_basis_cd ,
            prem_rt_cds.desc_txt ,
            sec.prem_adj_dt ,
            sec.prem_adj_dt_final ,
            sec.prem_adj_freq_cd ,
            cal_freq.desc_txt ,
            premium.subject_prem_amt ,
            premium.xol_rt ,
            premium.deposit_prem_amt ,
            premium.flat_min_prem_amt ,
            sec_recap.trc_estim_prem_us ,
            dbo.trty_master.cat_model_type_cd ,
            dbo.trty_master.cat_model_version ,
            dbo.trty_master.loss_ratio ,
            dbo.trty_master.expected_margin ,
            dbo.trty_master.init_base_curr_cd ,
            curr_names_init.curr_iso_cd ,
            dbo.trty_master.init_epi_base ,
            dbo.trty_master.init_epi_usd ,
            acq_xpns.ced_comm_flat_pct ,
            acq_xpns.ovr_pct ,
            acq_xpns.ovr_base_cd ,
            ovr_base_cds.desc_txt ,
            acq_xpns.ced_comm_xceed_pct ,
            acq_xpns.ced_comm_xceed_flg ,
            acq_xpns.prem_tax_pct ,
            acq_xpns.survey_fee_pct ,
            acq_xpns.survey_flg ,
            acq_xpns.brkr_pct ,
            acq_xpns.brkr_base_cd ,
            brkr_base_cds.desc_txt ,
            acq_xpns.brkr_fee_amt ,
            acq_xpns.brkr_fee_curr_cd ,
            curr_names_brkrcurr.curr_nm ,
            acq_xpns.no_clm_rebate ,
            acq_xpns.no_clm_rebate_dt ,
            premium.estim_prem_amt ,
            trty_lob.lob_cd






