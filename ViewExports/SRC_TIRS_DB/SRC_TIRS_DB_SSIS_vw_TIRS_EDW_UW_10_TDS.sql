
CREATE VIEW [SSIS].[vw_TIRS_EDW_UW_10_TDS]
as
SELECT     sb.trty_no, sb.und_yr, section_no, sb.trty_no + sb.und_yr + section_no AS trans_key, prem_adj_dt, prem_adj_dt_final, isnull(SUM(subject_prem_amt), 
                      0) AS subject_prem_amt, isnull(SUM(estim_prem_amt), 0) AS estim_prem_amt, isnull(SUM(deposit_prem_amt), 0) AS deposit_prem_amt, 
                      isnull(SUM(flat_min_prem_amt), 0) AS flat_min_prem_amt, isnull(SUM(EDW_UW_01General.estim_sign_ln_pct * estim_prem_amt), 0) 
                      AS trc_estim_prem, isnull(SUM(init_epi_base), 0) AS init_epi_base, isnull(SUM(brkr_fee_amt), 0) AS brkr_fee_amt, 
                      isnull(CASE WHEN sb.curr_cd = '001' THEN SUM(subject_prem_amt) ELSE CASE WHEN xch_rt IS NOT NULL THEN SUM(subject_prem_amt) 
                      * CONVERT(numeric(18, 6), xch_rt) ELSE SUM(subject_prem_amt) *
                          (SELECT     xch_rt
                            FROM          xrf_curr_cds rt
                            WHERE      (rt.curr_cd = sb.curr_cd) AND (xch_rt_dt =
                                                       (SELECT     MAX(xch_rt_dt) AS Expr1
                                                         FROM          xrf_curr_cds
                                                         WHERE      (rt.curr_cd = sb.curr_cd)))) END END, 0) AS subject_prem_amt_usd, 
                      isnull(CASE WHEN sb.curr_cd = '001' THEN SUM(estim_prem_amt) ELSE CASE WHEN xch_rt IS NOT NULL THEN SUM(estim_prem_amt) 
                      * CONVERT(numeric(18, 6), xch_rt) ELSE SUM(estim_prem_amt) *
                          (SELECT     xch_rt
                            FROM          xrf_curr_cds rt
                            WHERE      (rt.curr_cd = sb.curr_cd) AND (xch_rt_dt =
                                                       (SELECT     MAX(xch_rt_dt) AS Expr1
                                                         FROM          xrf_curr_cds
                                                         WHERE      (rt.curr_cd = sb.curr_cd)))) END END, 0) AS estim_prem_amt_usd, 
                      isnull(CASE WHEN sb.curr_cd = '001' THEN SUM(deposit_prem_amt) ELSE CASE WHEN xch_rt IS NOT NULL THEN SUM(deposit_prem_amt) 
                      * CONVERT(numeric(18, 6), xch_rt) ELSE SUM(deposit_prem_amt) *
                          (SELECT     xch_rt
                            FROM          xrf_curr_cds rt
                            WHERE      (rt.curr_cd = sb.curr_cd) AND (xch_rt_dt =
                                                       (SELECT     MAX(xch_rt_dt) AS Expr1
                                                         FROM          xrf_curr_cds
                                                         WHERE      (rt.curr_cd = sb.curr_cd)))) END END, 0) AS deposit_prem_amt_usd, 
                      isnull(CASE WHEN sb.curr_cd = '001' THEN SUM(flat_min_prem_amt) ELSE CASE WHEN xch_rt IS NOT NULL THEN SUM(flat_min_prem_amt) 
                      * CONVERT(numeric(18, 6), xch_rt) ELSE SUM(flat_min_prem_amt) *
                          (SELECT     xch_rt
                            FROM          xrf_curr_cds rt
                            WHERE      (rt.curr_cd = sb.curr_cd) AND (xch_rt_dt =
                                                       (SELECT     MAX(xch_rt_dt) AS Expr1
                                                         FROM          xrf_curr_cds
                                                         WHERE      (rt.curr_cd = sb.curr_cd)))) END END, 0) AS flat_min_prem_amt_usd, isnull(SUM(trc_estim_prem_us), 0) 
                      AS trc_estim_prem_us, isnull(SUM(init_epi_usd), 0) AS init_epi_usd, isnull(CASE WHEN sb.curr_cd = '001' THEN SUM(brkr_fee_amt) 
                      ELSE CASE WHEN xch_rt IS NOT NULL THEN SUM(brkr_fee_amt) * CONVERT(numeric(18, 6), xch_rt) ELSE SUM(brkr_fee_amt) *
                          (SELECT     xch_rt
                            FROM          xrf_curr_cds rt
                            WHERE      (rt.curr_cd = sb.curr_cd) AND (xch_rt_dt =
                                                       (SELECT     MAX(xch_rt_dt) AS Expr1
                                                         FROM          xrf_curr_cds
                                                         WHERE      (rt.curr_cd = sb.curr_cd)))) END END, 0) AS brkr_fee_amt_usd
FROM         EDW_UW_03SubjBus sb INNER JOIN
                      EDW_UW_01General ON sb.trty_key = EDW_UW_01General.trty_key
GROUP BY sb.trty_no, sb.und_yr, sb.section_no, sb.curr_cd, sb.prem_adj_dt, prem_adj_dt_final, sb.xch_rt, EDW_UW_01General.estim_sign_ln_pct


