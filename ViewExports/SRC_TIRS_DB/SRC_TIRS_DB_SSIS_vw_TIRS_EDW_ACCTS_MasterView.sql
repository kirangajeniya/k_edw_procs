



-- Modified: 2014-04-21 Tom Quinn Added logic for missing reg dates

CREATE VIEW SSIS.[vw_TIRS_EDW_ACCTS_MasterView]
AS

SELECT     TOP (100) PERCENT ad.trty_key, ad.trty_no, dbo.trty_master.und_yr AS underwriting_year, ad.assumed_ceded_flg, 
                      
                      isnull(ad.reg_dt,DATEADD(day,1-DAY(ad.create_dt),ad.create_dt)) reg_dt, 
                      
                      ad.acct_from_dt, ad.acct_to_dt, ad.acct_yr, ad.curr_cd AS orig_curr_cd, 
                      xrf_curr_names_orig.curr_nm AS orig_currency, ad.net_bal_amt, ad.unpaid_amt, ad.invoice_no, ad.task_no, 
                      ad.cash_appl_no, ad.brkr_ref, ad.net_bal_us, ad.unpaid_amt_us, ad.create_dt, 
                      ad.create_id, sec_users_created.full_name AS create_user, ad.perm_dt, ad.perm_id, 
                      sec_users_perm.full_name AS perm_user, ad.receive_dt, ad.due_dt, ad.doc_type_cd, 
                      xrf_doc_type.desc_txt AS doc_type_text, ad.ceded_trty_key, ad.rpt_ofc_cd, ad.rpt_ofc_curr_cd, 
                      ad.settl_curr_cd, xrf_curr_names_settl.curr_nm AS settl_currency, ad.settl_bal, ad.status_flg, ad.sub_acct, 
                      ad.cash_oper_id, ad.recon_key, ad.offset_doc_key, ad.bad_debt_flg, ad.touch_id, 
                      ad.touch_dt, Accts.byline_key, Accts.brokerage, Accts.cash_loss_adv_amt, Accts.cash_loss_refund, Accts.comm, Accts.dac_assets, 
                      Accts.def_prem_rel, Accts.def_prem_wth, Accts.deferred_comm_amt, 
                      
                      Accts.doc_key doc_key, 
                      isnull(Accts.doc_no, Accts.doc_key) doc_no,  
                      
                      Accts.fire_prevent_fund, Accts.funds_rel_loss, 
                      Accts.funds_rel_prem, Accts.funds_wth_loss, Accts.funds_wth_prem, Accts.gross_prem, Accts.int_funds_wth, Accts.lae, Accts.loss_pd, 
                      Accts.loss_refund, Accts.no_clm_rebate, Accts.no_clm_rebate_rsrv, Accts.os_lae, Accts.os_losses, Accts.overrider_comm_amt, 
                      Accts.other_return_prem, Accts.pft_comm_pd, Accts.port_loss_in_amt, Accts.port_loss_out_amt, Accts.port_prem_in_amt, Accts.port_prem_out_amt, 
                      Accts.pr_cls_cd AS lob_cd, xrf_lob_cds.desc_txt AS lob, Accts.prem_wr, Accts.prov_comm_amt, Accts.puc_cd, Accts.return_prem, Accts.rpt_ibnr, 
                      Accts.rpt_lae, Accts.set_cashloss_h_key, Accts.set_cashloss_r_key, Accts.set_defprem_h_key, Accts.set_defprem_r_key, Accts.set_fundloss_h_key, 
                      Accts.set_fundloss_r_key, Accts.set_fundprem_h_key, Accts.set_fundprem_r_key, Accts.sldg_comm_amt, Accts.system_source_txt, 
                      Accts.tax_nonrefund, Accts.int_funds_gross, Accts.tax_on_prem, Accts.tax_refund, Accts.touch_dt AS lastmod_dt, Accts.touch_id AS lastmod_id, 
                      sec_users_touch.full_name AS lastmod_user, Accts.trty_ref_old, Accts.unearned_prem, Accts.xch_diff, Accts.xpns_amt, Accts.trty_or_fac_flg, 
                      Accts.zur_ibnr, Accts.zur_cont_fund, Accts.math_reserve, Accts.annuities_reserve, Accts.zur_iocr, Accts.tax_on_prem AS Expr1, 
                      Accts.int_funds_gross AS Expr2, orig_xch_rt.xch_rt AS orig_xch_rt, settl_xch_rt.xch_rt AS settl_xch_rate, 
                      Accts.prem_wr * orig_xch_rt.xch_rt AS prem_wr_usd, Accts.comm * orig_xch_rt.xch_rt AS comm_usd, 
                      Accts.brokerage * orig_xch_rt.xch_rt AS brokerage_usd, Accts.unearned_prem * orig_xch_rt.xch_rt AS unearned_prem_usd, 
                      Accts.os_losses * orig_xch_rt.xch_rt AS os_losses_usd, Accts.os_lae * orig_xch_rt.xch_rt AS os_lae_usd, 
                      Accts.rpt_ibnr * orig_xch_rt.xch_rt AS rpt_ibnr_usd, Accts.tax_on_prem * orig_xch_rt.xch_rt AS tax_on_prem_usd, 
                      Accts.xpns_amt * orig_xch_rt.xch_rt AS xpns_amt_usd, Accts.prov_comm_amt * orig_xch_rt.xch_rt AS prov_comm_amt_usd, 
                      Accts.sldg_comm_amt * orig_xch_rt.xch_rt AS sldg_comm_amt_usd, Accts.overrider_comm_amt * orig_xch_rt.xch_rt AS overrrider_comm_amt_usd, 
                      Accts.deferred_comm_amt * orig_xch_rt.xch_rt AS deferred_comm_amt_usd, Accts.pft_comm_pd * orig_xch_rt.xch_rt AS pft_comm_pd_usd, 
                      Accts.no_clm_rebate * orig_xch_rt.xch_rt AS no_clm_rebate_usd, Accts.math_reserve * orig_xch_rt.xch_rt AS math_reserve_usd, 
                      Accts.annuities_reserve * orig_xch_rt.xch_rt AS annuities_reserve_usd, Accts.dac_assets * orig_xch_rt.xch_rt AS dac_assets_usd, 
                      Accts.funds_wth_prem * orig_xch_rt.xch_rt AS funds_wth_prem_usd, Accts.funds_rel_prem * orig_xch_rt.xch_rt AS funds_rel_prem_usd, 
                      Accts.funds_wth_loss * orig_xch_rt.xch_rt AS funds_wth_loss_usd, Accts.funds_rel_loss * orig_xch_rt.xch_rt AS funds_rel_loss_usd, 
                      Accts.int_funds_gross * orig_xch_rt.xch_rt AS int_funds_gross_usd, Accts.tax_refund * orig_xch_rt.xch_rt AS tax_refund_usd, 
                      Accts.tax_nonrefund * orig_xch_rt.xch_rt AS tax_nonrefund_usd, Accts.int_funds_wth * orig_xch_rt.xch_rt AS int_funds_wth_usd, 
                      Accts.set_defprem_h_key * orig_xch_rt.xch_rt AS set_defprem_h_key_usd, Accts.set_defprem_r_key * orig_xch_rt.xch_rt AS set_defprem_r_key_usd, 
                      Accts.port_prem_in_amt * orig_xch_rt.xch_rt AS port_prem_in_amt_usd, Accts.port_prem_out_amt * orig_xch_rt.xch_rt AS port_prem_out_amt_usd, 
                      Accts.port_loss_in_amt * orig_xch_rt.xch_rt AS port_loss_in_amt_usd, Accts.port_loss_out_amt * orig_xch_rt.xch_rt AS port_loss_out_amt_usd, 
                      Accts.cash_loss_adv_amt * orig_xch_rt.xch_rt AS cash_loss_adv_amt_usd, Accts.cash_loss_refund * orig_xch_rt.xch_rt AS cash_loss_refund_usd, 
                      Accts.loss_refund * orig_xch_rt.xch_rt AS loss_refund_usd, Accts.xch_diff * orig_xch_rt.xch_rt AS xch_diff_usd, 
                      Accts.zur_ibnr * orig_xch_rt.xch_rt AS zur_ibnr_usd, Accts.zur_cont_fund * orig_xch_rt.xch_rt AS zur_cont_fund_usd, 
                      Accts.zur_iocr * orig_xch_rt.xch_rt AS zur_iocr_usd, ad.settl_bal * settl_xch_rt.xch_rt AS settl_bal_usd,
                      Accts.loss_pd * orig_xch_rt.xch_rt as loss_pd_usd
FROM         dbo.acct_doc ad INNER JOIN
                      dbo.EDW_ACCTS_ByLine_TrimZeroes AS Accts ON ad.doc_key = Accts.doc_key INNER JOIN
                      dbo.sec_users AS sec_users_touch ON Accts.touch_id = sec_users_touch.employee_key INNER JOIN
                      dbo.xrf_lob_cds AS xrf_lob_cds ON Accts.pr_cls_cd = xrf_lob_cds.lob_cd INNER JOIN
                      dbo.xrf_curr_cds AS settl_xch_rt ON ad.settl_curr_cd = settl_xch_rt.curr_cd AND isnull(ad.reg_dt,DATEADD(day,1-DAY(ad.create_dt),ad.create_dt)) = settl_xch_rt.xch_rt_dt INNER JOIN
                      dbo.xrf_curr_cds AS orig_xch_rt ON ad.curr_cd = orig_xch_rt.curr_cd AND isnull(ad.reg_dt,DATEADD(day,1-DAY(ad.create_dt),ad.create_dt)) = orig_xch_rt.xch_rt_dt LEFT OUTER JOIN
                      dbo.sec_users AS sec_users_perm ON ad.perm_id = sec_users_perm.employee_key LEFT OUTER JOIN
                      dbo.sec_users AS sec_users_created ON ad.create_id = sec_users_created.employee_key LEFT OUTER JOIN
                      dbo.xrf_curr_names AS xrf_curr_names_settl ON ad.settl_curr_cd = xrf_curr_names_settl.curr_cd LEFT OUTER JOIN
                      dbo.xrf_curr_names AS xrf_curr_names_orig ON ad.curr_cd = xrf_curr_names_orig.curr_cd LEFT OUTER JOIN
                      dbo.xrf_doc_type AS xrf_doc_type ON ad.doc_type_cd = xrf_doc_type.doc_type_cd left outer join dbo.trty_master on trty_master.trty_key = ad.trty_key

where ad.status_flg  = 'P'
ORDER BY ad.trty_no, underwriting_year






