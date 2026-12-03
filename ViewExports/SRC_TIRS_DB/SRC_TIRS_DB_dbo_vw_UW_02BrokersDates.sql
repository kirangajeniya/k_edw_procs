CREATE VIEW [dbo].[vw_UW_02BrokersDates]
AS
SELECT     trty_key, trty_no, und_yr, trty_nm, ceding_co_br_key, ceding_co_ref, ceding_co_contact, brkr_br_key, brkr_ref_no, brkr_contact_nm, bill_co_br_key, 
                      bill_co_ref, bill_contact, mga_br_key, tpa_br_key, sched_f_co_br_key, inception_dt, effective_dt, expiration_dt, terms_of_trd_dt, last_uw_audit_dt, 
                      multi_yr_from_dt, multi_yr_to_dt, stop_pymt_flg, stop_pymt_cd, stop_pymt_dt, canc_cd, canc_dt, canc_by_cd, active_dt, reactivate_dt, continuous_flg, 
                      canc_days, canc_freq_cd, pnoc_by_cd
FROM         dbo.trty_master

