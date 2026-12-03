




-- drop  VIEW [SSIS].[vw_TIRS_EDW_ACCTS_ByLine_TrimZeroes]
CREATE VIEW [vw_TIRS_EDW_ACCTS_ByLine_TrimZeroes]
AS
SELECT     TOP 100 PERCENT byline_key, brokerage, cash_loss_adv_amt, cash_loss_refund, comm, dac_assets, def_prem_rel, def_prem_wth, 
                      deferred_comm_amt, ab.doc_key, ab.doc_no, fire_prevent_fund, funds_rel_loss, funds_rel_prem, funds_wth_loss, funds_wth_prem, gross_prem, 
                      int_funds_wth, lae, loss_pd, loss_refund, no_clm_rebate, no_clm_rebate_rsrv, os_lae, os_losses, overrider_comm_amt, other_return_prem, 
                      pft_comm_pd, port_loss_in_amt, port_loss_out_amt, port_prem_in_amt, port_prem_out_amt, pr_cls_cd, prem_wr, prov_comm_amt, puc_cd, 
                      return_prem, rpt_ibnr, rpt_lae, set_cashloss_h_key, set_cashloss_r_key, set_defprem_h_key, set_defprem_r_key, set_fundloss_h_key, 
                      set_fundloss_r_key, set_fundprem_h_key, set_fundprem_r_key, sldg_comm_amt, ab.system_source_txt, tax_nonrefund, int_funds_gross, tax_on_prem, 
                      tax_refund, ab.touch_dt, ab.touch_id, ab.trty_ref_old, unearned_prem, xch_diff, xpns_amt, ab.trty_or_fac_flg, zur_ibnr, zur_cont_fund, math_reserve, 
                      annuities_reserve, zur_iocr
FROM         src_tirs_db.dbo.acct_byline ab
left outer join SRC_TIRS_DB.dbo.acct_doc ad
on ab.doc_key = ad.doc_key
--WHERE     
--((ad.doc_type_cd <> 'UE' and 
--((prem_wr <> 0) OR
--                      (unearned_prem <> 0) OR
--                      (comm <> 0) OR
--                      (sldg_comm_amt <> 0) OR
--                      (brokerage <> 0) OR
--                      (tax_on_prem <> 0) OR
--                      (prov_comm_amt <> 0) OR
--                      (overrider_comm_amt <> 0) OR
--                      (deferred_comm_amt <> 0) OR
--                      (pft_comm_pd <> 0) or
--                      (os_losses <> 0) or
--                      (os_lae <> 0) or 
--                      (loss_pd <> 0) or 
--                      (loss_refund <> 0) or 
--                      (tax_on_prem <> 0)  or 
--					  (cash_loss_adv_amt <> 0) or
--					  (cash_loss_refund <> 0) or
--					  (xpns_amt <> 0)                    
--                      ))
--                      or 
--                      (ad.doc_type_cd = 'UE'))                 
ORDER BY doc_no






