-- Database: EDW_Staging
-- Schema: tirs
-- Procedure: refresh_dash_TIRS_header


CREATE PROCEDURE [tirs].[refresh_dash_TIRS_header]

/*
-- Author: 			N Reilly
-- Date:			Mar 15 2011 
-- Description: 	Drops and recreates dash_TIRS_header table.  Needs to be removed in the future.
-- 11-01-2013	TQ	Added Distinct to selects
-- 29-Jan-2013	TQ	Added isnulls to limits and changed source to be section_recap
-- 14-Mar-2014	TQ	USD Limits fix for column trc_limit_us 
-- 19-Mar-2014	TQ	Additional columns for RI Portal 
-- 29-Apr-2014	TQ	Logic around index creation and fig to error logging
-- 17-Jun-2014  TQ  switched to RT table trty master and producer
-- 26-Jun-2014	TQ	Add default handling for NULL related links and remove year filter for submissions
-- 17-Jul-2014	TQ	Change logic for limit and retention amounts to get values from Section number 1 unless accum limit flag checked
-- 29-Jul-2014	TQ	Update logic for limit and retention amounts to avoid dupes
-- 04-Nov-2014	TQ	Switch to dash_TIRS_Header_Load table to avoid contention
-- 24-Nov-2014	RMG	Made population of final table a MERGE to avoid dirty reads.
--                  AccuRev 1076, CCB INC0179596, CCB 4452.
-- 30-Dec-2014	TQ	Switch TechnicalAssistant field to use Actuarial (actrl_id) and rt table
-- 13-Apr-2015	TQ	Change for status for Bound OB policies in TIRs
-- 25-Jun-2015	TQ	Add Loss Ratio
-- 25-Apr-2016	TQ	Add Deposit Premium
-- 12-Jul-2016	TQ	fix trty_nm update   
-- 25-Jul  promote patch
-- 5-Jan-2021	TP	refactor 2 tirs rt header RI portal and submission updates to use less memory
*/
AS
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @v_process_name VARCHAR(100) ,
        @v_source_name VARCHAR(75) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_checkpoint BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT; 

    SET @v_error = 0;
    SET @v_process_name = 'refresh_dash_TIRS_header';
    SET @v_source_name = 'AW_SRC.tirs.xrf_rpt_ofc';

    SET @v_rows_processed = 0;
    SET @v_process_start_datetime = CURRENT_TIMESTAMP;

    SELECT  @v_max_event_id = max_processed_event_id
    FROM    ETL.dbo.etl_controller
    WHERE   process_name = @v_process_name;

    SELECT  @v_data_datetime = data_datetime
    FROM    ETL.dbo.etl_controller
    WHERE   destination_table = @v_source_name;

    BEGIN TRY
        BEGIN TRANSACTION;
        SET NOCOUNT ON; 

---- Header
        TRUNCATE TABLE EDW_Staging.dbo.dash_TIRS_Header_Load;

        INSERT  INTO [EDW_Staging].[dbo].[dash_TIRS_Header_Load]
                ( [contract_nbr] ,
                  [trty_nm] ,
                  [division_nm] ,
                  [dept_nm] ,
                  [sub_dept_nm] ,
                  [curr_uw] ,
                  [rpt_ofc_nm] ,
                  [trty_no] ,
                  [und_yr] ,
                  [trty_key] ,
                  [status_text] ,
                  [status_text_actual] ,
                  [assumed_ceded_flg] ,
                  [pro_xol_flg] ,
                  [new_renew_flg] ,
                  [actual_sign_pct] ,
                  [BRKR_COMPANY_CD] ,
                  [BRKR_GROUP] ,
                  [CEDNG_COMPANY_CD] ,
                  [CEDING_GROUP] ,
                  [broker] ,
                  [city] ,
                  [state] ,
                  [BRKR_CONT] ,
                  [ceding] ,
                  [RECVD_DT] ,
                  [INCEPT_DT] ,
                  [EXP_DT] ,
                  [EFF_DT] ,
                  [trc_estim_prem_us] ,
                  [trc_limit_us] ,
                  [100pct_lmt_amt_us] ,
                  [ContractType] ,
                  [Region] ,
                  [ReportingOffice] ,
                  [retention_amt] ,
                  [trty_or_fac_flg] ,
                  [related_key] ,
                  [related_Nbr] ,
                  [related_Link] ,
                  [TechnicalAssistant] ,
                  [GroupName] ,
                  [Priority] ,
                  [LossRatio] ,
                  [DepositPremiumAmountUSDOurShare]
                )
                SELECT  DISTINCT
                        CONVERT(VARCHAR(75), LTRIM(RTRIM(c.trty_no))
                        + LTRIM(RTRIM(c.und_yr))) AS contract_nbr ,
                        CONVERT(VARCHAR(175), c.trty_nm) AS trty_nm ,
                        CONVERT(VARCHAR(75), xsd.division_nm) AS division_nm ,
                        CONVERT(VARCHAR(75), xsd.dept_nm) AS dept_nm ,
                        CONVERT(VARCHAR(75), xsd.sub_dept_nm) AS sub_dept_nm ,
                        CONVERT(VARCHAR(75), xsu.full_name) AS curr_uw ,
                        CONVERT(VARCHAR(75), ro.rpt_ofc_nm) AS rpt_ofc_nm ,
                        CONVERT(VARCHAR(75), c.trty_no) AS trty_no ,
                        CONVERT(VARCHAR(75), c.und_yr) AS und_yr ,
                        CONVERT(VARCHAR(75), trty_key) AS trty_key ,
                        CONVERT(VARCHAR(75), CASE WHEN CASE c.status_flg
                                                         WHEN 'A'
                                                         THEN 'Active'
                                                         WHEN 'C'
                                                         THEN 'Cancelled'
                                                         ELSE 'Temporary'
                                                       END = 'Temporary'
                                                  THEN 'Active'
                                                  ELSE CASE c.status_flg
                                                         WHEN 'A'
                                                         THEN 'Active'
                                                         WHEN 'C'
                                                         THEN 'Cancelled'
                                                         ELSE 'Temporary'
                                                       END
                                             END) AS status_text ,
                        CONVERT(VARCHAR(75), CASE WHEN CASE c.status_flg
                                                         WHEN 'A'
                                                         THEN 'Active'
                                                         WHEN 'C'
                                                         THEN 'Cancelled'
                                                         ELSE 'Temporary'
                                                       END = 'Temporary'
                                                  THEN 'Active'
                                                  ELSE CASE c.status_flg
                                                         WHEN 'A'
                                                         THEN 'Active'
                                                         WHEN 'C'
                                                         THEN 'Cancelled'
                                                         ELSE 'Temporary'
                                                       END
                                             END) AS status_text_actual ,
                        CONVERT(VARCHAR(75), ISNULL(c.assumed_ceded_flg, 'U')) AS assumed_ceded_flg ,
                        CONVERT(VARCHAR(75), ISNULL(c.pro_xol_flg, 'U')) AS pro_xol_flg ,
                        CONVERT(VARCHAR(75), ISNULL(new_renew_flg, 'U')) AS new_renew_flg ,
                        CONVERT(VARCHAR(75), ISNULL(actual_sign_pct, 0)) AS actual_sign_pct ,
                        CONVERT(VARCHAR(175), b.BRKR_COMPANY_CD) AS BRKR_COMPANY_CD ,
                        CONVERT(VARCHAR(75), NULL) AS BRKR_GROUP ,
                        CONVERT(VARCHAR(175), b.CEDNG_COMPANY_CD) AS CEDNG_COMPANY_CD ,
                        CONVERT(VARCHAR(125), NULL) AS CEDING_GROUP ,
                        CONVERT(VARCHAR(175), ISNULL(brk.full_nm, 'Uncoded')) AS broker ,
                        CONVERT(VARCHAR(175), ISNULL(brk.city, 'Uncoded')) AS city ,
                        CONVERT(VARCHAR(175), ISNULL(brk.state, 'Uncoded')) AS state ,
                        CONVERT(VARCHAR(175), ISNULL(BRKR_CONT, '')) AS BRKR_CONT ,
                        CONVERT(VARCHAR(175), ISNULL(ced.full_nm, 'Uncoded')) AS ceding ,
                        CONVERT(DATETIME, NULL) AS RECVD_DT ,
                        CONVERT(DATETIME, b.INCEPT_DT) AS INCEPT_DT ,
                        CONVERT(DATETIME, b.EXP_DT) AS EXP_DT ,
                        CONVERT(DATETIME, b.EFF_DT) AS EFF_DT ,
                        ISNULL(facts.trc_estim_prem_us, 0) AS trc_estim_prem_us ,
                        CASE WHEN ISNULL(limits.accum_lmt_flg, 'N') = 'Y'
                             THEN ISNULL(facts.trc_limit_us, 0)
                             ELSE ISNULL(limits.trc_limit_us_s1, 0)
                        END trc_limit_us ,
                        CASE WHEN ISNULL(limits.accum_lmt_flg, 'N') = 'Y'
                             THEN ISNULL(facts.lmt_amt_us, 0)
                             ELSE ISNULL(limits.lmt_amt_us_s1, 0)
                        END [100pct_lmt_amt_us] ,
                        --ISNULL(limits.trc_limit_us, 0) AS trc_limit_us ,
                        --ISNULL(limits.lmt_amt_us, 0) AS [100pct_lmt_amt_us] ,
                        CONVERT(VARCHAR(20), 'Treaty') AS ContractType ,
                        CASE WHEN c.rpt_ofc_cd IN ( '04', '05' ) THEN 'USA'
                             ELSE 'INTERNATIONAL'
                        END AS Region ,
                        ro.rpt_ofc_nm AS ReportingOffice ,
                        CONVERT(FLOAT, ISNULL(limits.retention_us_s1, 0)) AS retention_amt ,
                        c.trty_or_fac_flg ,
                        CONVERT(VARCHAR(20), trty_submis.submis_key) AS related_key ,
                        CONVERT(VARCHAR(20), NULL) AS related_Nbr ,
                        CONVERT(VARCHAR(175), NULL) AS related_Link ,
                        CONVERT(VARCHAR(50), NULL) AS TechnicalAssistant ,
                        CONVERT(VARCHAR(50), NULL) AS GroupName ,
                        CONVERT(VARCHAR(25), NULL) AS Priority ,
                        CONVERT(DECIMAL(12, 6), ISNULL(c.loss_ratio, 0)) AS LossRatio ,
                        ISNULL(depPrem.DepositPremiumAmountUSDOurShare, 0) DepositPremiumAmountUSDOurShare
                FROM    SRC_TIRS_DB.rt.trty_master c
                        INNER JOIN SRC_TIRS_DB.rt.vw_LKP_TIRS_UW_Contract_BrokerDates b ON c.trty_no = b.trty_no
                                                              AND c.und_yr = b.und_yr
                        LEFT OUTER JOIN SRC_TIRS_DB.rt.vw_producer brk ON brk.prod_br_key = b.BRKR_COMPANY_CD
                        LEFT OUTER JOIN SRC_TIRS_DB.rt.vw_producer ced ON ced.prod_br_key = b.CEDNG_COMPANY_CD
                        INNER JOIN SRC_TIRS_DB.rt.xrf_rpt_ofc ro ON c.rpt_ofc_cd = ro.rpt_ofc_cd 
                -- 
                        INNER JOIN SRC_TIRS_DB.rt.xrf_sub_dept_cds xsd ON xsd.sub_dept_key = c.sub_dept_key
                        INNER JOIN SRC_TIRS_DB.rt.sec_users xsu ON xsu.employee_key = c.und_id_current
                        LEFT JOIN SRC_TIRS_DB.rt.trty_submis AS trty_submis ON ( c.und_yr = trty_submis.renew_und_yr )
                                                              AND ( c.trty_no = trty_submis.renew_trty_no )
                --
                        LEFT OUTER JOIN ( SELECT    tm.trty_no ,
                                                    tm.und_yr ,
                                                    SUM(trc_estim_prem_us) trc_estim_prem_us ,
                                                    SUM(trc_limit_us) trc_limit_us ,
                                                    SUM(retention_us) retention_us ,
                                                    SUM(lmt_amt_us) lmt_amt_us
                                          FROM      SRC_TIRS_DB.rt.trty_section_recap tp
                                                    INNER JOIN SRC_TIRS_DB.rt.trty_master tm ON tm.trty_key = tp.trty_key
                                          GROUP BY  tm.trty_no ,
                                                    tm.und_yr
                                        ) facts ON facts.trty_no = c.trty_no
                                                   AND facts.und_yr = c.und_yr
                        LEFT OUTER JOIN ( SELECT    tm.trty_no ,
                                                    tm.und_yr ,
                                                    SUM(trc_limit_us) trc_limit_us_s1 ,
                                                    SUM(retention_us) retention_us_s1 ,
                                                    SUM(lmt_amt_us) lmt_amt_us_s1 ,
                                                    tl.accum_lmt_flg
                                          FROM      SRC_TIRS_DB.rt.trty_section_recap tp
                                                    INNER JOIN SRC_TIRS_DB.rt.trty_section ts ON ts.trty_key = tp.trty_key
                                                              AND ts.section_key = tp.section_key
                                                              AND ts.section_no = 1
                                                    INNER JOIN SRC_TIRS_DB.rt.trty_master tm ON tm.trty_key = tp.trty_key
                                                    INNER JOIN SRC_TIRS_DB.dbo.trty_limit tl ON tl.trty_key = ts.trty_key
                                                              AND tl.section_key = ts.section_key
                                                              AND ts.section_no = 1
                                                              AND tl.accum_lmt_flg = 'Y'
                                          GROUP BY  tm.trty_no ,
                                                    tm.und_yr ,
                                                    tl.accum_lmt_flg
                                        ) limits ON limits.trty_no = c.trty_no
                                                    AND limits.und_yr = c.und_yr
                        LEFT OUTER JOIN ( SELECT    trty_no ,
                                                    und_yr ,
                                                    SUM(deposit_prem_amt_usd) deposit_prem_amt_usd ,
                                                    SUM(DepositPremiumAmountUSDOurShare) DepositPremiumAmountUSDOurShare
                                          FROM      ( SELECT  tm.trty_no ,
                                                              tm.und_yr ,
                                                              tp.curr_cd ,
                                                              xxx.xch_rt ,
                                                              xxx.curr_nm ,
                                                              xxx.curr_iso_cd ,
                                                              co_ins_factor_prem ,
                                                              actual_sign_pct ,
                                                              SUM(deposit_prem_amt) deposit_prem_amt ,
                                                              SUM(deposit_prem_amt)
                                                              * xxx.xch_rt deposit_prem_amt_usd ,
                                                              CASE
                                                              WHEN co_ins_factor_prem = 'Y'
                                                              THEN ( ( 100
                                                              - co_ins_factor_pct )
                                                              / 100 )
                                                              ELSE 1
                                                              END
                                                              * CASE
                                                              WHEN tm.trty_or_fac_flg = 'F'
                                                              THEN 1
                                                              ELSE ( tm.actual_sign_pct
                                                              / 100 )
                                                              END
                                                              * ISNULL(( SUM(deposit_prem_amt)
                                                              * xxx.xch_rt ),
                                                              0) AS DepositPremiumAmountUSDOurShare
                                                      FROM    SRC_TIRS_DB.dbo.trty_premium tp
                                                              INNER JOIN SRC_TIRS_DB.rt.trty_section ts ON ts.section_key = tp.section_key
                                                              AND tp.trty_key = ts.trty_key
                                                              INNER JOIN SRC_TIRS_DB.rt.trty_master tm ON tm.trty_key = tp.trty_key
                                                              INNER JOIN SRC_TIRS_DB.dbo.xrf_curr_cds xxx ON xxx.curr_cd = tp.curr_cd
                                                              AND xxx.latest_rates_flg = 'Y'
                                                      WHERE   ISNULL(tp.deposit_prem_amt,
                                                              0) <> 0
                                                      GROUP BY tm.trty_no ,
                                                              tm.und_yr ,
                                                              tp.curr_cd ,
                                                              xxx.xch_rt ,
                                                              xxx.curr_nm ,
                                                              xxx.curr_iso_cd ,
                                                              co_ins_factor_prem ,
                                                              co_ins_factor_pct ,
                                                              tm.trty_or_fac_flg ,
                                                              tm.actual_sign_pct
                                                    ) t1
                                          GROUP BY  trty_no ,
                                                    und_yr
                                        ) depPrem ON depPrem.trty_no = c.trty_no
                                                     AND depPrem.und_yr = c.und_yr;          


      
      
--WHERE LTRIM(RTRIM(c.trty_no)) + LTRIM(RTRIM(c.und_yr)) = ''
 
        --UPDATE  th
      --  SET     retention_amt = tr.retention_amt
       -- FROM    EDW_Staging.dbo.dash_TIRS_Header th
       --         INNER JOIN src_tirs_db.rt.dash_TIRS_Retention tr ON th.contract_nbr = tr.contract_nbr ;
 
        INSERT  INTO [EDW_Staging].[dbo].[dash_TIRS_Header_Load]
                ( [contract_nbr] ,
                  [trty_nm] ,
                  [division_nm] ,
                  [dept_nm] ,
                  [sub_dept_nm] ,
                  [curr_uw] ,
                  [rpt_ofc_nm] ,
                  [trty_no] ,
                  [und_yr] ,
                  [trty_key] ,
                  [status_text] ,
                  [status_text_actual] ,
                  [assumed_ceded_flg] ,
                  [pro_xol_flg] ,
                  [new_renew_flg] ,
                  [actual_sign_pct] ,
                  [BRKR_COMPANY_CD] ,
                  [BRKR_GROUP] ,
                  [CEDNG_COMPANY_CD] ,
                  [CEDING_GROUP] ,
                  [broker] ,
                  [city] ,
                  [state] ,
                  [BRKR_CONT] ,
                  [ceding] ,
                  [RECVD_DT] ,
                  [INCEPT_DT] ,
                  [EXP_DT] ,
                  [EFF_DT] ,
                  [trc_estim_prem_us] ,
                  [trc_limit_us] ,
                  [100pct_lmt_amt_us] ,
                  [ContractType] ,
                  [Region] ,
                  [ReportingOffice] ,
                  [retention_amt] ,
                  [trty_or_fac_flg] ,
                  [related_key] ,
                  [related_Nbr] ,
                  [related_Link] ,
                  [TechnicalAssistant] ,
                  [GroupName] ,
                  [Priority] ,
                  [LossRatio] ,
                  [DepositPremiumAmountUSDOurShare]
                )
                SELECT  
                DISTINCT
                        LTRIM(RTRIM(tm.submis_key))
                        + CASE WHEN tm.eff_dt IS NULL
                               THEN ( CONVERT(VARCHAR(10), YEAR(tmo.create_dt)) )
                               ELSE ( CONVERT(VARCHAR(10), YEAR(tm.eff_dt)) )
                          END AS contract_nbr ,
                        tm.contract_nm AS trty_nm ,
                        division_nm ,
                        dept_nm ,
                        sub_dept_nm ,
                        us.full_name AS curr_uw ,
                        ro.rpt_ofc_nm ,
                        tm.submis_key AS trty_no ,
                        CASE WHEN tm.eff_dt IS NULL THEN YEAR(tmo.create_dt)
                             ELSE YEAR(tm.eff_dt)
                        END AS und_yr ,
                        tm.submis_key AS trty_key ,
                        CASE WHEN tm.decline_cd = '54' THEN 'Bound'
                             WHEN sa.action_no IN ( 6 )
                                  AND CASE WHEN YEAR(tm.eff_dt) IS NULL
                                           THEN GETDATE()
                                           ELSE tm.eff_dt
                                      END <= ( DATEADD("year", -2, GETDATE()) )
                             THEN 'Dead'
                             WHEN sa.action_no IN ( 1, 7 ) THEN 'Bound'
							 ------
                             WHEN sa.action_no IN ( 2, 4, 9 ) THEN 'Dead'
                             ELSE 'Pending'
                        END AS status_text ,
                        sa.action_desc AS status_text_actual ,
                        'S' AS assumed_ceded_flg ,
                        tm.pro_xol_flg ,
                        tm.new_renewal_flg ,
                        '0' AS actual_sign_pct ,
                        tm.brkr_br_key AS BRKR_COMPANY_CD ,
                        CONVERT(VARCHAR(75), NULL) AS BRKR_GROUP ,
                        tm.ced_br_key AS CEDNG_COMPANY_CD ,
                        CONVERT(VARCHAR(125), NULL) AS CEDING_GROUP ,
                        ISNULL(brk.full_nm, 'Uncoded') AS broker ,
                        ISNULL(brk.city, 'Uncoded') AS city ,
                        ISNULL(brk.state, 'Uncoded') AS state ,
                        ISNULL(tm.brkr_contact_nm, '') AS BRKR_CONT ,
                        ISNULL(ced.full_nm, 'Uncoded') AS ceding ,
                        tm.recvd_dt AS RECVD_DT ,
                        NULL AS INCEPT_DT ,
                        NULL AS EXP_DT ,
                        tm.eff_dt AS EFF_DT ,
                        ISNULL(tm.est_prem, 0) AS trc_estim_prem_us ,
                        ISNULL(tm.trty_lmt, 0) AS trc_limit_us ,
                        ISNULL(tm.trty_lmt, 0) AS [100pct_lmt_amt_us] ,
                        'Submission' AS ContractType ,
                        CASE WHEN tm.rpt_ofc_cd IN ( '04', '05' ) THEN 'USA'
                             ELSE 'INTERNATIONAL'
                        END AS Region ,
                        ro.rpt_ofc_nm AS ReportingOffice ,
                        ISNULL(tm.retention_amt, 0) AS retention_amt ,
                        tm.trty_or_fac_flg ,
                        CONVERT(VARCHAR(20), tm.assign_trty_key) AS related_key ,
                        CONVERT(VARCHAR(20), NULL) AS related_Nbr ,
                        CONVERT(VARCHAR(175), NULL) AS related_Link ,
                        CONVERT(VARCHAR(50), NULL) AS TechnicalAssistant ,
                        CONVERT(VARCHAR(50), NULL) AS GroupName ,
                        CONVERT(VARCHAR(25), NULL) AS Priority ,
                        CONVERT(DECIMAL(12, 6), 0) AS LossRatio ,
                        CONVERT(DECIMAL(38, 6), 0) AS DepositPremiumAmountUSDOurShare
                FROM    SRC_TIRS_DB.rt.trty_submis tm
                        INNER JOIN SRC_TIRS_DB.rt.xrf_sub_dept_cds sd ON sd.sub_dept_key = tm.sub_dept_key
                        INNER JOIN SRC_TIRS_DB.rt.xrf_rpt_ofc ro ON tm.rpt_ofc_cd = ro.rpt_ofc_cd
                        INNER JOIN SRC_TIRS_DB.rt.xrf_sub_actions sa ON sa.action_no = tm.action_no
                        LEFT OUTER JOIN SRC_TIRS_DB.rt.vw_producer brk ON brk.prod_br_key = tm.brkr_br_key
                        LEFT OUTER JOIN SRC_TIRS_DB.rt.vw_producer ced ON ced.prod_br_key = tm.ced_br_key
                        LEFT OUTER JOIN ( SELECT DISTINCT
                                                    full_name ,
                                                    employee_key
                                          FROM      SRC_TIRS_DB.rt.sec_users
                                        ) us ON us.employee_key = tm.und_id
                        LEFT OUTER JOIN SRC_TIRS_DB.dbo.trty_submis tmo ON tm.submis_key = tmo.submis_key;

                       /*
                WHERE   CASE WHEN tm.eff_dt IS NULL
                             THEN ( CONVERT(VARCHAR(10), YEAR(tmo.create_dt)) )
                             ELSE ( CONVERT(VARCHAR(10), YEAR(tm.eff_dt)) )
                        END > 2009;
*/

        SET @v_rows_processed = ROWCOUNT_BIG();
   
-- update broker groups
        UPDATE  EDW_Staging.dbo.dash_TIRS_Header_Load
        SET     BRKR_GROUP = ISNULL(bg.MasterBrokerGroup, 'OTHER')
        FROM    EDW_Staging.dbo.dash_TIRS_Header_Load th
                LEFT OUTER JOIN EDW_Staging.dbo.MAP_BROKER_GROUPS bg ( NOLOCK ) ON th.BRKR_COMPANY_CD = bg.BrokerCode;

-- update ceding groups
        UPDATE  EDW_Staging.dbo.dash_TIRS_Header_Load
        SET     CEDING_GROUP = ISNULL(pp.full_nm, 'OTHER')
        FROM    EDW_Staging.dbo.dash_TIRS_Header_Load th
                LEFT OUTER JOIN SRC_TIRS_DB.rt.vw_producer p ( NOLOCK ) ON p.prod_br_key = th.CEDNG_COMPANY_CD
                LEFT OUTER JOIN SRC_TIRS_DB.rt.vw_producer pp ( NOLOCK ) ON p.parent_key = pp.prod_key;

       -- Add default handling for NULL related links         
        UPDATE  EDW_Staging.dbo.dash_TIRS_Header_Load
        SET     related_Nbr = contract_nbr
        WHERE   related_Nbr IS NULL;

		-- Loss Ratio
        UPDATE  th
        SET     th.LossRatio = lr.loss_ratio
        FROM    EDW_Staging.dbo.dash_TIRS_Header_Load th
                INNER JOIN ( SELECT DISTINCT
                                    CONVERT(VARCHAR(75), LTRIM(RTRIM(c.trty_no))
                                    + LTRIM(RTRIM(c.und_yr))) AS contract_nbr ,
                                    ISNULL(loss_ratio, 0) AS loss_ratio
                             FROM   SRC_TIRS_DB.dbo.trty_master c
                           ) lr ON lr.contract_nbr = th.contract_nbr;

		-- related numbers
        UPDATE  th
        SET     related_Nbr = trtyRelated ,
                related_Link = trtyLink
        FROM    EDW_Staging.dbo.dash_TIRS_Header_Load th
                INNER JOIN SRC_TIRS_DB.rt.dash_TIRS_Related trel ( NOLOCK ) ON th.contract_nbr = trel.sub_nbr;

        UPDATE  th
        SET     related_Nbr = subRelated ,
                related_Link = subLink
        FROM    EDW_Staging.dbo.dash_TIRS_Header_Load th
                INNER JOIN SRC_TIRS_DB.rt.dash_TIRS_Related trel ( NOLOCK ) ON th.contract_nbr = trel.contract_nbr;

		-- RI portal updates
		-- treaties
        SELECT CONVERT(VARCHAR(10), tm.trty_no) + CONVERT(VARCHAR(10), tm.und_yr) contract_nbr ,
               ISNULL(tg.desc_txt, '') AS GroupName ,
               ISNULL(su.full_name, '') AS TechnicalAssistant ,
               ISNULL(pri.desc_txt, '') AS Priority
        into   #temp_tirs_rt_load_update1
        FROM   SRC_TIRS_DB.rt.trty_master tm
               LEFT OUTER JOIN SRC_TIRS_DB.rt.sec_users su ( NOLOCK ) ON su.employee_key = tm.actrl_id
               LEFT OUTER JOIN SRC_TIRS_DB.rt.trty_groups tg ( NOLOCK ) ON tg.group_key = tm.group_key
               LEFT OUTER JOIN SRC_TIRS_DB.rt.xrf_priority_cds pri ( NOLOCK ) ON pri.priority_cd = tm.priority_cd

        UPDATE  th
        SET     TechnicalAssistant = getVals.TechnicalAssistant ,
                GroupName = getVals.GroupName ,
                Priority = getVals.Priority
        FROM    EDW_Staging.dbo.dash_TIRS_Header_Load th
                INNER JOIN #temp_tirs_rt_load_update1 getVals ON getVals.contract_nbr = th.contract_nbr

			
		-- submissions
        SELECT LTRIM(RTRIM(tm.submis_key))
               + CASE WHEN tm.eff_dt IS NULL
                      THEN ( CONVERT(VARCHAR(10), YEAR(tmo.create_dt)) )
                      ELSE ( CONVERT(VARCHAR(10), YEAR(tm.eff_dt)) ) END AS contract_nbr , 
               ISNULL(tg.desc_txt, '') AS GroupName ,
               ISNULL(su.full_name, '') AS TechnicalAssistant
		into   #temp_tirs_rt_load_update2
        FROM   SRC_TIRS_DB.rt.trty_submis tm
               LEFT OUTER JOIN SRC_TIRS_DB.rt.trty_submis tmo ( NOLOCK ) ON tm.submis_key = tmo.submis_key
               LEFT OUTER JOIN SRC_TIRS_DB.rt.sec_users su ( NOLOCK ) ON su.employee_key = tm.actrl_id
               LEFT OUTER JOIN SRC_TIRS_DB.rt.trty_groups tg ( NOLOCK ) ON tg.group_key = tm.group_key

        UPDATE  th
        SET     TechnicalAssistant = getVals.TechnicalAssistant ,
                GroupName = getVals.GroupName
        FROM    EDW_Staging.dbo.dash_TIRS_Header_Load th
                INNER JOIN #temp_tirs_rt_load_update2 getVals ON getVals.contract_nbr = th.contract_nbr


 UPDATE EDW_Staging.dbo.dash_TIRS_Header_Load
 SET hash_value = SUBSTRING(master.dbo.fn_varbintohexstr(HashBytes('SHA1',
           ( CAST(ISNULL(contract_nbr,0) AS VARCHAR(255))
                  + CAST(ISNULL(trty_nm,0) AS VARCHAR(255))
                  + CAST(ISNULL(division_nm,0) AS VARCHAR(255))
                  + CAST(ISNULL(dept_nm,0) AS VARCHAR(255))
                  + CAST(ISNULL(sub_dept_nm,0) AS VARCHAR(255))
                  + CAST(ISNULL(curr_uw,0) AS VARCHAR(255))
                  + CAST(ISNULL(rpt_ofc_nm,0) AS VARCHAR(255))
                  + CAST(ISNULL(trty_no,0) AS VARCHAR(255))
                  + CAST(ISNULL(und_yr,0) AS VARCHAR(255))
                  + CAST(ISNULL(trty_key,0) AS VARCHAR(255))
                  + CAST(ISNULL(status_text,0) AS VARCHAR(255))
                  + CAST(ISNULL(status_text_actual,0) AS VARCHAR(255))
                  + CAST(ISNULL(assumed_ceded_flg,0) AS VARCHAR(255))
                  + CAST(ISNULL(pro_xol_flg,0) AS VARCHAR(255))
                  + CAST(ISNULL(new_renew_flg,0) AS VARCHAR(255))
                  + CAST(ISNULL(actual_sign_pct,0) AS VARCHAR(255))
                  + CAST(ISNULL(BRKR_COMPANY_CD,0) AS VARCHAR(255))
                  + CAST(ISNULL(BRKR_GROUP,0) AS VARCHAR(255))
                  + CAST(ISNULL(CEDNG_COMPANY_CD,0) AS VARCHAR(255))
                  + CAST(ISNULL(CEDING_GROUP,0) AS VARCHAR(255))
                  + CAST(ISNULL(broker,0) AS VARCHAR(255))
                  + CAST(ISNULL(city,0) AS VARCHAR(255))
                  + CAST(ISNULL(state,0) AS VARCHAR(255))
                  + CAST(ISNULL(BRKR_CONT,0) AS VARCHAR(255))
                  + CAST(ISNULL(ceding,0) AS VARCHAR(255))
                  + CAST(ISNULL(RECVD_DT,0) AS VARCHAR(255))
                  + CAST(ISNULL(INCEPT_DT,0) AS VARCHAR(255))
                  + CAST(ISNULL(EXP_DT,0) AS VARCHAR(255))
                  + CAST(ISNULL(EFF_DT,0) AS VARCHAR(255))
                  + CAST(ISNULL(trc_estim_prem_us,0) AS VARCHAR(255))
                  + CAST(ISNULL(trc_limit_us,0) AS VARCHAR(255))
                  + CAST(ISNULL([100pct_lmt_amt_us],0) AS VARCHAR(255))
                  + CAST(ISNULL(ContractType,0) AS VARCHAR(255))
                  + CAST(ISNULL(Region,0) AS VARCHAR(255))
                  + CAST(ISNULL(ReportingOffice,0) AS VARCHAR(255))
                  + CAST(ISNULL(retention_amt,0) AS VARCHAR(255))
                  + CAST(ISNULL(TechnicalAssistant,0) AS VARCHAR(255))
                  + CAST(ISNULL(GroupName,0) AS VARCHAR(255))
                  + CAST(ISNULL(Priority,0) AS VARCHAR(255))
                  + CAST(ISNULL(trty_or_fac_flg,0) AS VARCHAR(255))
                  + CAST(ISNULL(related_key,0) AS VARCHAR(255))
                  + CAST(ISNULL(related_Nbr,0) AS VARCHAR(255))
                  + CAST(ISNULL(related_Link,0) AS VARCHAR(255))
                  + CAST(ISNULL(LossRatio,0) AS VARCHAR(255))
                  + CAST(ISNULL(DepositPremiumAmountUSDOurShare,0) AS VARCHAR(255)) ))),
                      3, 32)

-- Disable index
        IF EXISTS ( SELECT  *
                    FROM    sys.indexes
                    WHERE   object_id = OBJECT_ID(N'[dash_TIRS_Header]')
                            AND name = N'NCI_TIRSHEADER_CONTRACT' )
            ALTER INDEX [NCI_TIRSHEADER_CONTRACT] ON dbo.dash_TIRS_Header DISABLE;


-- Start of new code for AccuRev 1076

  -- Create a temporary table to hold the output of the merge.
  -- This is for debugging purposes and to give us an accurate row count.
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.##dash_TIRS_Header') )
            DROP TABLE ##dash_TIRS_Header;

        CREATE TABLE ##dash_TIRS_Header
            (
              MergeAction VARCHAR(10) NULL ,
              [contract_nbr] [VARCHAR](75) NULL ,
              [trty_nm] [VARCHAR](175) NULL ,
              [division_nm] [VARCHAR](75) NULL ,
              [dept_nm] [VARCHAR](75) NULL ,
              [sub_dept_nm] [VARCHAR](75) NULL ,
              [curr_uw] [VARCHAR](75) NULL ,
              [rpt_ofc_nm] [VARCHAR](75) NULL ,
              [trty_no] [VARCHAR](75) NULL ,
              [und_yr] [VARCHAR](75) NULL ,
              [trty_key] [VARCHAR](75) NULL ,
              [status_text] [VARCHAR](75) NULL ,
              [status_text_actual] [VARCHAR](75) NULL ,
              [assumed_ceded_flg] [VARCHAR](75) NULL ,
              [pro_xol_flg] [VARCHAR](75) NULL ,
              [new_renew_flg] [VARCHAR](75) NULL ,
              [actual_sign_pct] [VARCHAR](75) NULL ,
              [BRKR_COMPANY_CD] [VARCHAR](175) NULL ,
              [BRKR_GROUP] [VARCHAR](75) NULL ,
              [CEDNG_COMPANY_CD] [VARCHAR](175) NULL ,
              [CEDING_GROUP] [VARCHAR](125) NULL ,
              [broker] [VARCHAR](175) NULL ,
              [city] [VARCHAR](175) NULL ,
              [state] [VARCHAR](175) NULL ,
              [BRKR_CONT] [VARCHAR](175) NULL ,
              [ceding] [VARCHAR](175) NULL ,
              [RECVD_DT] [DATETIME] NULL ,
              [INCEPT_DT] [DATETIME] NULL ,
              [EXP_DT] [DATETIME] NULL ,
              [EFF_DT] [DATETIME] NULL ,
              [trc_estim_prem_us] [NUMERIC](38, 2) NULL ,
              [trc_limit_us] [NUMERIC](38, 2) NULL ,
              [100pct_lmt_amt_us] [NUMERIC](38, 2) NULL ,
              [ContractType] [VARCHAR](20) NULL ,
              [Region] [VARCHAR](13) NULL ,
              [ReportingOffice] [VARCHAR](25) NULL ,
              [retention_amt] [FLOAT] NULL ,
              TechnicalAssistant [VARCHAR](50) NULL ,
              GroupName [VARCHAR](50) NULL ,
              [Priority] [VARCHAR](25) NULL ,
              [trty_or_fac_flg] [CHAR](1) NULL ,
              [related_key] [VARCHAR](20) NULL ,
              [related_Nbr] [VARCHAR](20) NULL ,
              [related_Link] [VARCHAR](175) NULL ,
              LossRatio DECIMAL(12, 6) NULL ,
              [DepositPremiumAmountUSDOurShare] [DECIMAL](38, 6) NULL ,
              hash_value NVARCHAR(MAX) NULL
            );         

        MERGE EDW_Staging.dbo.dash_TIRS_Header AS target
        USING
            ( SELECT    contract_nbr ,
                        trty_nm ,
                        division_nm ,
                        dept_nm ,
                        sub_dept_nm ,
                        curr_uw ,
                        rpt_ofc_nm ,
                        trty_no ,
                        und_yr ,
                        trty_key ,
                        status_text ,
                        status_text_actual ,
                        assumed_ceded_flg ,
                        pro_xol_flg ,
                        new_renew_flg ,
                        actual_sign_pct ,
                        BRKR_COMPANY_CD ,
                        BRKR_GROUP ,
                        CEDNG_COMPANY_CD ,
                        CEDING_GROUP ,
                        broker ,
                        city ,
                        state ,
                        BRKR_CONT ,
                        ceding ,
                        RECVD_DT ,
                        INCEPT_DT ,
                        EXP_DT ,
                        EFF_DT ,
                        trc_estim_prem_us ,
                        trc_limit_us ,
                        [100pct_lmt_amt_us] ,
                        ContractType ,
                        Region ,
                        ReportingOffice ,
                        retention_amt ,
                        TechnicalAssistant ,
                        GroupName ,
                        Priority ,
                        trty_or_fac_flg ,
                        related_key ,
                        related_Nbr ,
                        related_Link ,
                        LossRatio ,
                        DepositPremiumAmountUSDOurShare ,
                        hash_value
              FROM      EDW_Staging.dbo.dash_TIRS_Header_Load
            ) AS source
        --these fields are our composite key, in the event of duplicates, add some columns here.
        ON ( ISNULL(target.contract_nbr, 0) = ISNULL(source.contract_nbr, 0) )
            AND ( ISNULL(target.trty_no, 0) = ISNULL(source.trty_no, 0) )
            AND ( ISNULL(target.trty_key, 0) = ISNULL(source.trty_key, 0) )
            AND ( ISNULL(target.BRKR_COMPANY_CD, 0) = ISNULL(source.BRKR_COMPANY_CD,
                                                             0) )
            AND ( ISNULL(target.CEDNG_COMPANY_CD, 0) = ISNULL(source.CEDNG_COMPANY_CD,
                                                              0) )
            AND ( ISNULL(target.related_key, 0) = ISNULL(source.related_key, 0) )
            AND ( ISNULL(target.related_Nbr, 0) = ISNULL(source.related_Nbr, 0) )
        WHEN MATCHED
        AND ( target.hash_value != source.hash_value )
            THEN
            UPDATE SET
					target.trty_nm = source.trty_nm ,
                    target.division_nm = source.division_nm ,
                    target.dept_nm = source.dept_nm ,
                    target.sub_dept_nm = source.sub_dept_nm ,
                    target.curr_uw = source.curr_uw ,
                    target.rpt_ofc_nm = source.rpt_ofc_nm ,
                    target.und_yr = source.und_yr ,
                    target.status_text = source.status_text ,
                    target.status_text_actual = source.status_text_actual ,
                    target.assumed_ceded_flg = source.assumed_ceded_flg ,
                    target.pro_xol_flg = source.pro_xol_flg ,
                    target.new_renew_flg = source.new_renew_flg ,
                    target.actual_sign_pct = source.actual_sign_pct ,
                    target.BRKR_GROUP = source.BRKR_GROUP ,
                    target.CEDING_GROUP = source.CEDING_GROUP ,
                    target.broker = source.broker ,
                    target.city = source.city ,
                    target.state = source.state ,
                    target.BRKR_CONT = source.BRKR_CONT ,
                    target.ceding = source.ceding ,
                    target.RECVD_DT = source.RECVD_DT ,
                    target.INCEPT_DT = source.INCEPT_DT ,
                    target.EXP_DT = source.EXP_DT ,
                    target.EFF_DT = source.EFF_DT ,
                    target.trc_estim_prem_us = source.trc_estim_prem_us ,
                    target.trc_limit_us = source.trc_limit_us ,
                    target.[100pct_lmt_amt_us] = source.[100pct_lmt_amt_us] ,
                    target.ContractType = source.ContractType ,
                    target.Region = source.Region ,
                    target.ReportingOffice = source.ReportingOffice ,
                    target.retention_amt = source.retention_amt ,
                    target.TechnicalAssistant = source.TechnicalAssistant ,
                    target.GroupName = source.GroupName ,
                    target.Priority = source.Priority ,
                    target.trty_or_fac_flg = source.trty_or_fac_flg ,
                    target.related_Link = source.related_Link ,
                    target.LossRatio = source.LossRatio ,
                    target.DepositPremiumAmountUSDOurShare = source.DepositPremiumAmountUSDOurShare ,
                    target.hash_value = source.hash_value
        WHEN NOT MATCHED BY TARGET THEN
            INSERT ( contract_nbr ,
                     trty_nm ,
                     division_nm ,
                     dept_nm ,
                     sub_dept_nm ,
                     curr_uw ,
                     rpt_ofc_nm ,
                     trty_no ,
                     und_yr ,
                     trty_key ,
                     status_text ,
                     status_text_actual ,
                     assumed_ceded_flg ,
                     pro_xol_flg ,
                     new_renew_flg ,
                     actual_sign_pct ,
                     BRKR_COMPANY_CD ,
                     BRKR_GROUP ,
                     CEDNG_COMPANY_CD ,
                     CEDING_GROUP ,
                     broker ,
                     city ,
                     state ,
                     BRKR_CONT ,
                     ceding ,
                     RECVD_DT ,
                     INCEPT_DT ,
                     EXP_DT ,
                     EFF_DT ,
                     trc_estim_prem_us ,
                     trc_limit_us ,
                     [100pct_lmt_amt_us] ,
                     ContractType ,
                     Region ,
                     ReportingOffice ,
                     retention_amt ,
                     TechnicalAssistant ,
                     GroupName ,
                     Priority ,
                     trty_or_fac_flg ,
                     related_key ,
                     related_Nbr ,
                     related_Link ,
                     LossRatio ,
                     DepositPremiumAmountUSDOurShare ,
                     hash_value
                   )
            VALUES ( source.contract_nbr ,
                     source.trty_nm ,
                     source.division_nm ,
                     source.dept_nm ,
                     source.sub_dept_nm ,
                     source.curr_uw ,
                     source.rpt_ofc_nm ,
                     source.trty_no ,
                     source.und_yr ,
                     source.trty_key ,
                     source.status_text ,
                     source.status_text_actual ,
                     source.assumed_ceded_flg ,
                     source.pro_xol_flg ,
                     source.new_renew_flg ,
                     source.actual_sign_pct ,
                     source.BRKR_COMPANY_CD ,
                     source.BRKR_GROUP ,
                     source.CEDNG_COMPANY_CD ,
                     source.CEDING_GROUP ,
                     source.broker ,
                     source.city ,
                     source.state ,
                     source.BRKR_CONT ,
                     source.ceding ,
                     source.RECVD_DT ,
                     source.INCEPT_DT ,
                     source.EXP_DT ,
                     source.EFF_DT ,
                     source.trc_estim_prem_us ,
                     source.trc_limit_us ,
                     source.[100pct_lmt_amt_us] ,
                     source.ContractType ,
                     source.Region ,
                     source.ReportingOffice ,
                     source.retention_amt ,
                     source.TechnicalAssistant ,
                     source.GroupName ,
                     source.Priority ,
                     source.trty_or_fac_flg ,
                     source.related_key ,
                     source.related_Nbr ,
                     source.related_Link ,
                     source.LossRatio ,
                     source.DepositPremiumAmountUSDOurShare ,
                     source.hash_value
                   )
        WHEN NOT MATCHED BY SOURCE AND contract_nbr IS NOT NULL THEN
            DELETE
        OUTPUT
            $Action MergeAction ,
            source.contract_nbr ,
            source.trty_nm ,
            source.division_nm ,
            source.dept_nm ,
            source.sub_dept_nm ,
            source.curr_uw ,
            source.rpt_ofc_nm ,
            source.trty_no ,
            source.und_yr ,
            source.trty_key ,
            source.status_text ,
            source.status_text_actual ,
            source.assumed_ceded_flg ,
            source.pro_xol_flg ,
            source.new_renew_flg ,
            source.actual_sign_pct ,
            source.BRKR_COMPANY_CD ,
            source.BRKR_GROUP ,
            source.CEDNG_COMPANY_CD ,
            source.CEDING_GROUP ,
            source.broker ,
            source.city ,
            source.state ,
            source.BRKR_CONT ,
            source.ceding ,
            source.RECVD_DT ,
            source.INCEPT_DT ,
            source.EXP_DT ,
            source.EFF_DT ,
            source.trc_estim_prem_us ,
            source.trc_limit_us ,
            source.[100pct_lmt_amt_us] ,
            source.ContractType ,
            source.Region ,
            source.ReportingOffice ,
            source.retention_amt ,
            source.TechnicalAssistant ,
            source.GroupName ,
            source.Priority ,
            source.trty_or_fac_flg ,
            source.related_key ,
            source.related_Nbr ,
            source.related_Link ,
            source.LossRatio ,
            source.DepositPremiumAmountUSDOurShare ,
            SOURCE.hash_value
            INTO ##dash_TIRS_Header;

        SELECT  @v_rows_processed = COUNT(*)
        FROM    ##dash_TIRS_Header
        WHERE   MergeAction IN ( 'INSERT', 'UPDATE', 'DELETE' )
                AND contract_nbr IS NOT NULL;

--  End of new code for AccuRev 1076

/*
        IF EXISTS ( SELECT  1
                    FROM    [EDW_Staging].[dbo].[dash_TIRS_Header_Load] )
            TRUNCATE TABLE EDW_Staging.dbo.dash_TIRS_Header;

        IF EXISTS ( SELECT  1
                    FROM    [EDW_Staging].[dbo].[dash_TIRS_Header_Load] )
            INSERT  INTO [EDW_Staging].[dbo].[dash_TIRS_Header]
                    SELECT  *
                    FROM    [EDW_Staging].[dbo].[dash_TIRS_Header_Load]
*/


				----Enable Index
        IF EXISTS ( SELECT  *
                    FROM    sys.indexes
                    WHERE   object_id = OBJECT_ID(N'[dash_TIRS_Header]')
                            AND name = N'NCI_TIRSHEADER_CONTRACT' )
            ALTER INDEX [NCI_TIRSHEADER_CONTRACT] ON dbo.dash_TIRS_Header REBUILD;
				

/*Collect values for the etl_contoller:*/

        SET @v_last_processed_event_id = ISNULL(SCOPE_IDENTITY(),
                                                @v_last_processed_event_id);

        SET @v_process_end_datetime = CURRENT_TIMESTAMP;

        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id);


/*Update etl_controller:*/
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @v_max_event_id;	

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

/*Update etl_controller:*/
        SET @v_process_end_datetime = CURRENT_TIMESTAMP;
        SET @v_error = ERROR_NUMBER();
        SET @v_error_severity = ERROR_SEVERITY();
        SET @v_error_state = ERROR_STATE();

        SET @v_user_message = 'Error: Loading ' + @v_process_name
            + ' data between event range '
            + ISNULL(CAST(@v_data_datetime AS VARCHAR), 'NULL') + ' and '
            + ISNULL(CAST(@v_process_end_datetime AS VARCHAR), 'NULL') + ' .';

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id;

/*Log error in error_log table */
        EXEC ETL.dbo.insert_error_log @process_name = @v_process_name,
            @user_message = @v_user_message, @status = 0,
            @remedy = 'Contact DB-DW';

/*Raise error to SQL Agent*/
        SET @v_user_message = @v_user_message + ERROR_MESSAGE();
        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state );

    END CATCH;

