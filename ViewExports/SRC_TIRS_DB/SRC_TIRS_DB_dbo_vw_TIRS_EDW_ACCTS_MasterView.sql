




--drop view [SSIS].[vw_TIRS_EDW_ACCTS_MasterView]
CREATE VIEW [vw_TIRS_EDW_ACCTS_MasterView]
AS

SELECT     TOP (100) PERCENT dbo.acct_doc.trty_key, dbo.acct_doc.trty_no, dbo.trty_master.und_yr AS underwriting_year, dbo.acct_doc.assumed_ceded_flg, 
                      
                      case when dbo.acct_doc.reg_dt Is null then  DATEADD(month, DATEDIFF(month, 0, dbo.acct_doc.create_dt), 0) else dbo.acct_doc.reg_dt end reg_dt
                      , dbo.acct_doc.acct_from_dt, dbo.acct_doc.acct_to_dt, dbo.acct_doc.acct_yr, dbo.acct_doc.curr_cd AS orig_curr_cd, 
                      xrf_curr_names_orig.curr_nm AS orig_currency, dbo.acct_doc.net_bal_amt, dbo.acct_doc.unpaid_amt, dbo.acct_doc.invoice_no, dbo.acct_doc.task_no, 
                      dbo.acct_doc.cash_appl_no, dbo.acct_doc.brkr_ref, dbo.acct_doc.net_bal_us, dbo.acct_doc.unpaid_amt_us, dbo.acct_doc.create_dt, 
                      dbo.acct_doc.create_id, sec_users_created.full_name AS create_user, dbo.acct_doc.perm_dt, dbo.acct_doc.perm_id, 
                      sec_users_perm.full_name AS perm_user, dbo.acct_doc.receive_dt, dbo.acct_doc.due_dt, dbo.acct_doc.doc_type_cd, 
                      xrf_doc_type.desc_txt AS doc_type_text, dbo.acct_doc.ceded_trty_key, dbo.acct_doc.rpt_ofc_cd, dbo.acct_doc.rpt_ofc_curr_cd, 
                      dbo.acct_doc.settl_curr_cd, xrf_curr_names_settl.curr_nm AS settl_currency, dbo.acct_doc.settl_bal, dbo.acct_doc.status_flg, dbo.acct_doc.sub_acct, 
                      dbo.acct_doc.cash_oper_id, dbo.acct_doc.recon_key, dbo.acct_doc.offset_doc_key, dbo.acct_doc.bad_debt_flg, dbo.acct_doc.touch_id, 
                      dbo.acct_doc.touch_dt, Accts.byline_key, Accts.brokerage, Accts.cash_loss_adv_amt, Accts.cash_loss_refund, Accts.comm, Accts.dac_assets, 
                      Accts.def_prem_rel, Accts.def_prem_wth, Accts.deferred_comm_amt, Accts.doc_key, Accts.doc_no, Accts.fire_prevent_fund, Accts.funds_rel_loss, 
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
                      Accts.zur_iocr * orig_xch_rt.xch_rt AS zur_iocr_usd, dbo.acct_doc.settl_bal * settl_xch_rt.xch_rt AS settl_bal_usd,
                      Accts.loss_pd * orig_xch_rt.xch_rt as loss_pd_usd
FROM         dbo.acct_doc INNER JOIN
                      dbo.EDW_ACCTS_ByLine_TrimZeroes AS Accts ON dbo.acct_doc.doc_key = Accts.doc_key 
                      INNER JOIN
                      dbo.sec_users AS sec_users_touch ON Accts.touch_id = sec_users_touch.employee_key 
                      INNER JOIN
                      dbo.xrf_lob_cds AS xrf_lob_cds ON Accts.pr_cls_cd = xrf_lob_cds.lob_cd 
                     
                      inner  JOIN ----
                      dbo.xrf_curr_cds AS settl_xch_rt ON dbo.acct_doc.settl_curr_cd = settl_xch_rt.curr_cd AND 
                      case when dbo.acct_doc.reg_dt Is null then  DATEADD(month, DATEDIFF(month, 0, dbo.acct_doc.create_dt), 0) else dbo.acct_doc.reg_dt  end 
                       = settl_xch_rt.xch_rt_dt 
                      
                      inner JOIN
                      dbo.xrf_curr_cds AS orig_xch_rt ON dbo.acct_doc.curr_cd = orig_xch_rt.curr_cd AND case when dbo.acct_doc.reg_dt Is null then  DATEADD(month, DATEDIFF(month, 0, dbo.acct_doc.create_dt), 0) else dbo.acct_doc.reg_dt  end  = orig_xch_rt.xch_rt_dt 
                      LEFT OUTER JOIN
                      dbo.sec_users AS sec_users_perm ON dbo.acct_doc.perm_id = sec_users_perm.employee_key 
                      LEFT OUTER JOIN
                      dbo.sec_users AS sec_users_created ON dbo.acct_doc.create_id = sec_users_created.employee_key 
                      LEFT OUTER JOIN
                      dbo.xrf_curr_names AS xrf_curr_names_settl ON dbo.acct_doc.settl_curr_cd = xrf_curr_names_settl.curr_cd 
                      LEFT OUTER JOIN
                      dbo.xrf_curr_names AS xrf_curr_names_orig ON dbo.acct_doc.curr_cd = xrf_curr_names_orig.curr_cd 
                      LEFT OUTER JOIN
                      dbo.xrf_doc_type AS xrf_doc_type ON dbo.acct_doc.doc_type_cd = xrf_doc_type.doc_type_cd 
                      left outer join dbo.trty_master on trty_master.trty_key = acct_doc.trty_key
ORDER BY dbo.acct_doc.trty_no, underwriting_year





