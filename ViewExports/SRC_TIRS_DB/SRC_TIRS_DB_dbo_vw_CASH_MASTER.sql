CREATE VIEW [dbo].[vw_CASH_MASTER]
AS
SELECT     TOP 100 PERCENT cash_rd.cash_rd_key, cash_rd.bill_co_br_key, vw_producer.full_nm AS bill_co_text, cash_rd.settl_curr_cd, 
                      curr_names.curr_nm AS settl_curr_text, cash_rd.designation_key, cash_rd.trty_or_fac_flg, cash_rd.assumed_ceded_flg, cash_rd.rpt_ofc_cd, 
                      rpt_ofc.rpt_ofc_nm, cash_rd.settl_amt, cash_rd.pymt_no, cash_rd.rd_flg, cash_rd.pymt_type_cd, pymt_types.desc_txt AS pymt_type_text, 
                      cash_rd.receipt_ref, cash_rd.pymt_dept_flg, cash_rd.journal_dt, cash_rd.reg_dt, cash_rd.create_dt, cash_rd.create_id, cash_rd.touch_dt, 
                      cash_rd.touch_id, cash_recon.recon_key, cash_recon.cash_curr_key AS recon_cash_curr_key, recon_cash_rd_curr.curr_cd AS recon_curr_cd, 
                      recon_curr_names.curr_nm AS recon_curr_text, cash_recon.remark_no, recon_remark.desc_txt AS remark_text, cash_recon.recon_type_cd, 
                      recon_types.desc_txt AS recon_type_text, cash_recon.cash_curr_key, cash_recon.applied_period, cash_recon.applied_amt, cash_recon.writeoff_amt, 
                      cash_recon.applied_amt_gross, cash_recon.invoice_no, cash_recon.tot_recons, cash_recon.partner_key, cash_recon.partner_period, 
                      cash_recon.trty_no, cash_recon.und_yr, cash_recon.auto_match_flg, cash_recon.lirma_ref_no, cash_recon.create_dt AS recon_create_dt, 
                      cash_recon.touch_dt AS recon_touch_dt
FROM         dbo.cash_recon cash_recon LEFT OUTER JOIN
                      dbo.cash_rd_curr recon_cash_rd_curr LEFT OUTER JOIN
                      dbo.xrf_curr_names recon_curr_names ON recon_cash_rd_curr.curr_cd = recon_curr_names.curr_cd ON 
                      cash_recon.cash_curr_key = recon_cash_rd_curr.cash_curr_key LEFT OUTER JOIN
                      dbo.xrf_recon_types recon_types ON cash_recon.recon_type_cd = recon_types.recon_type_cd RIGHT OUTER JOIN
                      dbo.xrf_rpt_ofc rpt_ofc RIGHT OUTER JOIN
                      dbo.cash_rd cash_rd LEFT OUTER JOIN
                      dbo.xrf_curr_names curr_names ON cash_rd.settl_curr_cd = curr_names.curr_cd ON rpt_ofc.rpt_ofc_cd = cash_rd.rpt_ofc_cd ON 
                      cash_recon.cash_rd_key = cash_rd.cash_rd_key LEFT OUTER JOIN
                      dbo.cash_rd_curr cash_rd_curr ON cash_rd.cash_rd_key = cash_rd_curr.cash_rd_key LEFT OUTER JOIN
                      dbo.xrf_pymt_types pymt_types ON cash_rd.pymt_type_cd = pymt_types.pymt_type_cd LEFT OUTER JOIN
                      dbo.vw_producer vw_producer ON cash_rd.bill_co_br_key = vw_producer.prod_br_key LEFT OUTER JOIN
                      dbo.xrf_recon_remark recon_remark ON cash_recon.remark_no = recon_remark.remark_no
ORDER BY cash_rd.cash_rd_key

