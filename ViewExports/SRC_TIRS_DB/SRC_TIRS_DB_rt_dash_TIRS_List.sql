

CREATE VIEW rt.[dash_TIRS_List]
AS
    SELECT  LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) AS contract_nbr ,
            trty_no ,
            CAST(und_yr AS CHAR(4)) AS und_yr ,
            trty_nm ,
            division_nm ,
            CONVERT(VARCHAR(20), 'Treaty') AS ContractType ,
            CASE WHEN tm.status_flg IN ( 'A', 'T' ) THEN 'Active'
                 WHEN tm.status_flg = 'C' THEN 'Canceled'
                 ELSE 'Temporary'
            END AS Status ,
            CONVERT(DATETIME, tm.effective_dt) AS eff_dt ,
            us.full_name AS curr_uw ,
            CASE WHEN tm.rpt_ofc_cd IN ( '04', '05' ) THEN 'USA'
                 ELSE 'INTERNATIONAL'
            END AS Region ,
            ro.rpt_ofc_nm AS ReportingOffice ,
            tm.trty_or_fac_flg
/*into edw_staging.dbo.dash_TIRS_List*/
    FROM    [SRC_TIRS_DB].rt.[trty_master] tm (NOLOCK) /* 4791*/
            INNER JOIN SRC_TIRS_DB.rt.xrf_sub_dept_cds sd (NOLOCK) ON sd.sub_dept_key = tm.sub_dept_key
            INNER JOIN SRC_TIRS_DB.rt.sec_users us (NOLOCK) ON us.employee_key = tm.und_id_current
            INNER JOIN SRC_TIRS_DB.rt.xrf_rpt_ofc ro (NOLOCK) ON tm.rpt_ofc_cd = ro.rpt_ofc_cd
    WHERE   rpt_ofc_nm <> 'Bermuda Fac'
    UNION ALL
/*INSERT  INTO edw_staging.dbo.dash_TIRS_List*/
    SELECT   LTRIM(RTRIM(tm.submis_key))
                        + case when tm.eff_dt is null then (CONVERT(VARCHAR(10), YEAR(tmo.create_dt))) else (CONVERT(VARCHAR(10), YEAR(tm.eff_dt))) end AS contract_nbr ,
            tm.submis_key AS trty_no ,
            CAST(CASE WHEN YEAR(tm.eff_dt) IS NULL THEN '2010'
                      ELSE YEAR(tm.eff_dt)
                 END AS CHAR(4)) AS und_yr ,
            tm.contract_nm AS trty_nm ,
            division_nm ,
            'Submission' AS ContractType ,
            CASE WHEN sa.action_no IN ( 6 )
                      AND CASE WHEN YEAR(tm.eff_dt) IS NULL THEN GETDATE()
                               ELSE tm.eff_dt
                          END <= ( DATEADD("year", -2, GETDATE()) )
                 THEN 'Dead'
                 WHEN sa.action_no IN ( 1, 7 ) THEN 'Bound'
                 WHEN sa.action_no IN ( 2, 4, 9 ) THEN 'Dead'
                 ELSE 'Pending'
            END AS Status ,
            tm.eff_dt ,
            us.full_name AS curr_uw ,
            CASE WHEN tm.rpt_ofc_cd IN ( '04', '05' ) THEN 'USA'
                 ELSE 'INTERNATIONAL'
            END AS Region ,
            ro.rpt_ofc_nm AS ReportingOffice ,
            tm.trty_or_fac_flg
    FROM    SRC_TIRS_DB.rt.trty_submis tm
            INNER JOIN SRC_TIRS_DB.rt.xrf_sub_dept_cds sd (NOLOCK) ON sd.sub_dept_key = tm.sub_dept_key
            INNER JOIN SRC_TIRS_DB.rt.xrf_sub_actions sa (NOLOCK) ON sa.action_no = tm.action_no
            INNER JOIN SRC_TIRS_DB.rt.sec_users us (NOLOCK) ON us.employee_key = tm.und_id
            INNER JOIN SRC_TIRS_DB.rt.xrf_rpt_ofc ro (NOLOCK) ON tm.rpt_ofc_cd = ro.rpt_ofc_cd
             left outer join SRC_TIRS_DB.dbo.trty_submis tmo (NOLOCK) on tm.submis_key = tmo.submis_key
    WHERE   rpt_ofc_nm <> 'Bermuda Fac'
            AND case when tm.eff_dt is null then (CONVERT(VARCHAR(10), YEAR(tmo.create_dt))) else (CONVERT(VARCHAR(10), YEAR(tm.eff_dt))) 
                             
                        END > 2009 ;





