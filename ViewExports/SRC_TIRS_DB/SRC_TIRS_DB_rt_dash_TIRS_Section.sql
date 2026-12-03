
CREATE VIEW  [rt].[dash_TIRS_Section] AS

        SELECT  sb.trty_no ,
                sb.und_yr ,
                LTRIM(RTRIM(sb.trty_no)) + LTRIM(RTRIM(sb.und_yr)) AS contract_nbr ,
                REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(section_no,
                                                              '10', 'J'), '2',
                                                              'B'), '3', 'C'),
                                                              '1', 'A'), '4',
                                                              'D'), '5', 'E'),
                                                '6', 'F'), '7', 'G'), '8', 'H'),
                        '9', 'I') AS section ,
                trty_type_text ,
                lb.desc_txt AS lob ,
                lmt_amt_us ,
                trc_limit_us ,
                estim_prem_amt ,
                trc_estim_prem_us ,
                ISNULL(ced_comm_flat_pct, 0) AS ced_comm_flat_pct ,
                ISNULL(brkr_pct, 0) AS brkr_pct ,
                ISNULL(brkr_base_text, 'Uncoded') AS brkr_base_text ,
                ISNULL(actual_sign_ln_pct, 0) AS actual_sign_ln_pct ,
                CASE WHEN tm.rpt_ofc_cd IN ( '04', '05' ) THEN 'USA'
                     ELSE 'INTERNATIONAL'
                END AS Region ,
                ro.rpt_ofc_nm AS ReportingOffice
        --INTO    edw_staging.dbo.dash_TIRS_Section
        FROM    src_tirs_db.dbo.EDW_UW_03SubjBus sb (NOLOCK)
                INNER JOIN SRC_TIRS_DB.rt.xrf_lob_cds lb (NOLOCK) ON lb.lob_cd = sb.lob_cd
                INNER JOIN SRC_TIRS_DB.rt.trty_master tm (NOLOCK) ON tm.trty_key = sb.trty_key
                INNER JOIN SRC_TIRS_DB.rt.xrf_rpt_ofc ro (NOLOCK) ON tm.rpt_ofc_cd = ro.rpt_ofc_cd


