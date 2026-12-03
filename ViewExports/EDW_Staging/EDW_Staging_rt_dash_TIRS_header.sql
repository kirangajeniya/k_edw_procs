


/*SELECT * FROM EDW_Staging.dbo.MAP_BROKER_GROUPS*/

--DROP VIEW [rt].[dash_TIRS_header]
CREATE VIEW [rt].[dash_TIRS_header]
AS
SELECT DISTINCT 
                      x.contract_nbr, x.trty_nm, x.division_nm, x.dept_nm, x.sub_dept_nm, x.curr_uw, x.rpt_ofc_nm, CAST(x.trty_no AS varchar(75)) AS trty_no, 
                      CAST(x.und_yr AS varchar(75)) AS und_yr, CAST(x.trty_key AS varchar(75)) AS trty_key, x.status_text, x.status_text_actual, x.assumed_ceded_flg, x.pro_xol_flg, 
                      x.new_renew_flg, x.actual_sign_pct, CAST(x.BRKR_COMPANY_CD AS varchar(175)) AS BRKR_COMPANY_CD, ISNULL(bg.MasterBrokerGroup, 'OTHER') AS brkr_group,
                       CAST(x.CEDNG_COMPANY_CD AS varchar(175)) AS CEDNG_COMPANY_CD, ISNULL(pp.full_nm, 'OTHER') AS ceding_group, x.broker, x.city, x.state, x.BRKR_CONT, 
                      x.ceding, x.RECVD_DT, x.INCEPT_DT, x.EXP_DT, x.EFF_DT, x.trc_estim_prem_us, x.trc_limit_us, x.ContractType, x.Region, x.ReportingOffice, 
                      CAST(x.retention_amt AS float) AS retention_amt, x.trty_or_fac_flg, x.related_key, ISNULL(ISNULL(x.related_Nbr,trel2.subRelated), trel1.trtyRelated) AS related_Nbr, ISNULL(ISNULL(x.related_Link,trel2.subLink),trel1.trtyLink) AS related_Link

FROM         (SELECT     th.contract_nbr, th.trty_nm, th.division_nm, th.dept_nm, th.sub_dept_nm, th.curr_uw, th.rpt_ofc_nm, th.trty_no, th.und_yr, th.trty_key, th.status_text, 
                                              th.status_text_actual, th.assumed_ceded_flg, th.pro_xol_flg, th.new_renew_flg, th.actual_sign_pct, th.BRKR_COMPANY_CD, th.BRKR_GROUP, 
                                              th.CEDNG_COMPANY_CD, th.CEDING_GROUP, th.broker, th.city, th.state, th.BRKR_CONT, th.ceding, th.RECVD_DT, th.INCEPT_DT, th.EXP_DT, th.EFF_DT, 
                                              th.trc_estim_prem_us, th.trc_limit_us, th.ContractType, th.Region, th.ReportingOffice, tr.retention_amt, th.trty_or_fac_flg, th.related_key, th.related_Nbr, 
                                              th.related_Link
                       FROM          (SELECT     CONVERT(VARCHAR(75), LTRIM(RTRIM(c.trty_no)) + LTRIM(RTRIM(c.und_yr))) AS contract_nbr, CONVERT(VARCHAR(175), c.trty_nm) AS trty_nm, 
                                                                      CONVERT(VARCHAR(75), c.division_nm) AS division_nm, CONVERT(VARCHAR(75), c.dept_nm) AS dept_nm, CONVERT(VARCHAR(75), 
                                                                      c.sub_dept_nm) AS sub_dept_nm, CONVERT(VARCHAR(75), c.curr_uw) AS curr_uw, CONVERT(VARCHAR(75), c.rpt_ofc_nm) AS rpt_ofc_nm, 
                                                                      CONVERT(VARCHAR(75), c.trty_no) AS trty_no, CONVERT(VARCHAR(75), c.und_yr) AS und_yr, CONVERT(VARCHAR(75), c.trty_key) AS trty_key, 
                                                                      CONVERT(VARCHAR(75), CASE WHEN status_text = 'Temporary' THEN 'Active' ELSE status_text END) AS status_text, CONVERT(VARCHAR(75), 
                                                                      CASE WHEN status_text = 'Temporary' THEN 'Active' ELSE status_text END) AS status_text_actual, CONVERT(VARCHAR(75), 
                                                                      c.assumed_ceded_flg) AS assumed_ceded_flg, CONVERT(VARCHAR(75), c.pro_xol_flg) AS pro_xol_flg, CONVERT(VARCHAR(75), 
                                                                      c.new_renew_flg) AS new_renew_flg, CONVERT(VARCHAR(75), c.actual_sign_pct) AS actual_sign_pct, CONVERT(VARCHAR(175), 
                                                                      b.BRKR_COMPANY_CD) AS BRKR_COMPANY_CD, CONVERT(VARCHAR(75), NULL) AS BRKR_GROUP, CONVERT(VARCHAR(175), 
                                                                      b.CEDNG_COMPANY_CD) AS CEDNG_COMPANY_CD, CONVERT(VARCHAR(125), NULL) AS CEDING_GROUP, CONVERT(VARCHAR(175), 
                                                                      brk.full_nm) AS broker, CONVERT(VARCHAR(175), brk.city) AS city, CONVERT(VARCHAR(175), brk.state) AS state, CONVERT(VARCHAR(175), 
                                                                      ISNULL(b.BRKR_CONT, '')) AS BRKR_CONT, CONVERT(VARCHAR(175), ced.full_nm) AS ceding, CONVERT(DATETIME, NULL) AS RECVD_DT, 
                                                                      CONVERT(DATETIME, b.INCEPT_DT) AS INCEPT_DT, CONVERT(DATETIME, b.EXP_DT) AS EXP_DT, CONVERT(DATETIME, b.EFF_DT) AS EFF_DT,
                                                                          (SELECT     SUM(trc_estim_prem_us) AS trc_estim_prem_us
                                                                            FROM          SRC_TIRS_DB.dbo.EDW_UW_03SubjBus AS sb
                                                                            WHERE      (trty_no = c.trty_no) AND (und_yr = c.und_yr)) AS trc_estim_prem_us,
                                                                          (SELECT     SUM(trc_limit_us) AS trc_limit_us
                                                                            FROM          SRC_TIRS_DB.dbo.EDW_UW_03SubjBus AS sb
                                                                            WHERE      (trty_no = c.trty_no) AND (und_yr = c.und_yr)) AS trc_limit_us, CONVERT(VARCHAR(20), 'Treaty') AS ContractType, 
                                                                      CASE WHEN c.rpt_ofc_cd IN ('04', '05') THEN 'USA' ELSE 'INTERNATIONAL' END AS Region, ro.rpt_ofc_nm AS ReportingOffice, CONVERT(FLOAT, 
                                                                      0) AS retention_amt, c.trty_or_fac_flg, CONVERT(VARCHAR(20), c.submis_key) AS related_key, CONVERT(VARCHAR(20), NULL) AS related_Nbr, 
                                                                      CONVERT(VARCHAR(175), NULL) AS related_Link
                                               FROM          SRC_TIRS_DB.dbo.EDW_UW_01General AS c INNER JOIN
                                                                      SRC_TIRS_DB.SSIS.vw_LKP_TIRS_UW_Contract_BrokerDates AS b ON c.trty_no = b.trty_no AND c.und_yr = b.und_yr INNER JOIN
                                                                      SRC_TIRS_DB.dbo.vw_producer AS brk ON brk.prod_br_key = b.BRKR_COMPANY_CD INNER JOIN
                                                                      SRC_TIRS_DB.dbo.vw_producer AS ced ON ced.prod_br_key = b.CEDNG_COMPANY_CD INNER JOIN
                                                                      SRC_TIRS_DB.rt.xrf_rpt_ofc AS ro ON c.rpt_ofc_cd = ro.rpt_ofc_cd) AS th LEFT OUTER JOIN
                                              rt.dash_TIRS_Retention AS tr ON th.contract_nbr = tr.contract_nbr
                       UNION ALL
                       SELECT     LTRIM(RTRIM(tm.submis_key)) + CONVERT(VARCHAR(10), YEAR(tm.eff_dt)) AS contract_nbr, tm.contract_nm AS trty_nm, sd.division_nm, sd.dept_nm, 
                                             sd.sub_dept_nm, us.full_name AS curr_uw, ro.rpt_ofc_nm, tm.submis_key AS trty_no, YEAR(tm.eff_dt) AS und_yr, tm.submis_key AS trty_key, 
                                             CASE WHEN sa.action_no IN (1, 7) THEN 'Bound' WHEN sa.action_no IN (2, 4) THEN 'Dead' ELSE 'Pending' END AS status_text, 
                                             sa.action_desc AS status_text_actual, 'S' AS assumed_ceded_flg, tm.pro_xol_flg, tm.new_renewal_flg, '0' AS actual_sign_pct, 
                                             tm.brkr_br_key AS BRKR_COMPANY_CD, CONVERT(VARCHAR(75), NULL) AS BRKR_GROUP, tm.ced_br_key AS CEDNG_COMPANY_CD, 
                                             CONVERT(VARCHAR(125), NULL) AS CEDING_GROUP, brk.full_nm AS broker, brk.city, brk.state, ISNULL(tm.brkr_contact_nm, '') AS BRKR_CONT, 
                                             ced.full_nm AS ceding, tm.recvd_dt AS RECVD_DT, NULL AS INCEPT_DT, NULL AS EXP_DT, tm.eff_dt AS EFF_DT, ISNULL(tm.est_prem, 0) 
                                             AS trc_estim_prem_us, ISNULL(tm.trty_lmt, 0) AS trc_limit_us, 'Submission' AS ContractType, CASE WHEN tm.rpt_ofc_cd IN ('04', '05') 
                                             THEN 'USA' ELSE 'INTERNATIONAL' END AS Region, ro.rpt_ofc_nm AS ReportingOffice, ISNULL(tm.retention_amt, 0) AS retention_amt, tm.trty_or_fac_flg, 
                                             CONVERT(VARCHAR(20), tm.assign_trty_key) AS related_key, CONVERT(VARCHAR(20), NULL) AS related_Nbr, CONVERT(VARCHAR(175), NULL) 
                                             AS related_Link
                       FROM         SRC_TIRS_DB.rt.trty_submis AS tm INNER JOIN
                                             SRC_TIRS_DB.rt.xrf_sub_dept_cds AS sd ON sd.sub_dept_key = tm.sub_dept_key INNER JOIN
                                             SRC_TIRS_DB.rt.xrf_rpt_ofc AS ro ON tm.rpt_ofc_cd = ro.rpt_ofc_cd INNER JOIN
                                             SRC_TIRS_DB.rt.xrf_sub_actions AS sa ON sa.action_no = tm.action_no INNER JOIN
                                             SRC_TIRS_DB.dbo.vw_producer AS brk ON brk.prod_br_key = tm.brkr_br_key INNER JOIN
                                             SRC_TIRS_DB.dbo.vw_producer AS ced ON ced.prod_br_key = tm.ced_br_key INNER JOIN
                                             SRC_TIRS_DB.rt.sec_users AS us ON us.employee_key = tm.und_id) AS x LEFT OUTER JOIN
                      EDW_Staging.dbo.MAP_BROKER_GROUPS AS bg ON x.BRKR_COMPANY_CD = bg.BrokerCode AND bg.BRK_SOURCE = 'TIRS' LEFT OUTER JOIN
                      SRC_TIRS_DB.dbo.vw_producer AS p ON p.prod_br_key = x.CEDNG_COMPANY_CD LEFT OUTER JOIN
                      SRC_TIRS_DB.dbo.vw_producer AS pp ON p.parent_key = pp.prod_key
						LEFT JOIN edw_staging.rt.dash_TIRS_Related trel1 ON x.contract_nbr = trel1.sub_nbr 
					LEFT JOIN edw_staging.rt.dash_TIRS_Related trel2 ON x.contract_nbr = trel2.contract_nbr 



