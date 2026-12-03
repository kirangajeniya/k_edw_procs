-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_Dashboard_TIRS_Create_Reporting_Tables


-- [SSIS].[usp_Dashboard_TIRS_Create_Reporting_Tables]
CREATE PROCEDURE [SSIS].[usp_Dashboard_TIRS_Create_Reporting_Tables]
AS /**********************************************************************************
**     Name:    usp_Dashboard_Create_Reporting_Tables
**     Desc:    Populate dashboard
**     Tables:  
** 	   
**
**
**		Date:       Author:         Description:
**		----------	------------    -------------------------------------
**		08/01/2010	Tom Quinn		Initial Version
**		09/19/2011	Rohit Motiani	Added code for updating New Renew flag for OB
**		10/03/2011	Tom Quinn		Claims NEW and Region Logic
		12/28/12	rmm				proc template	
		06/17/2013	tq				Change Signs on Brokerage and Commission for OB Data		
		09/05/2013	tq				Add ceding country to dash_Final_OB
		10/23/2013  tq              Add temp fix for RI Claims 
		04/01/2014  tq              Fixed issue with null version_no causing records to drop out on contracts	
		02/02/2016  tq              T2 code change
		02/29/2016  tq              Added LCodes and MBU
		06/14/2016  tq              Added flag for assumed transactions only when calculating written premium
		11/23/2016	GE				Add original currency code for written premium transactions
		24/02/2022	Colin Daley		PTE-236 Disable Claims_Final table loads as no longer in use 
**********************************************************************************/
    SET NOCOUNT ON;
   -- SET ANSI_WARNINGS OFF 
	
    DECLARE @vs_process_name VARCHAR(100) ,
        @vn_last_processed_event_id BIGINT ,
        @vn_max_event_id BIGINT ,
        @vdt_process_start_datetime DATETIME ,
        @vdt_process_end_datetime DATETIME ,
        @vn_rows_processed BIGINT ,
        @vdt_data_datetime DATETIME ,
        @vs_user_message VARCHAR(8000) ,
        @vn_error INT ,
        @vn_error_severity INT ,
        @vn_error_state INT ,
        @vs_object_name VARCHAR(50);

    SET @vn_error = 0;
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID);
    SET @vn_rows_processed = 0;
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

    BEGIN TRY 

        BEGIN TRANSACTION; 
		


        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'dash_Broker' )
            DROP TABLE EDW_Staging.dbo.dash_Broker;


        SELECT  DISTINCT
                brk.brkr_br_key ,
                prod.addr_1 AS brkr_addr1 ,
                prod.addr_2 AS brkr_addr2 ,
                prod.addr_3 AS brkr_addr3 ,
                prod.city AS brkr_city ,
                prod.full_nm AS brkr_full_nm ,
                prod.parent_key AS brkr_parent_key ,
                prod.prod_key AS brkr_key ,
                prod.status_flg AS brkr_status_flg ,
                prod.tax_id AS brkr_tax_id ,
                prod.telephone AS brkr_telephone ,
                prod.zip_cd AS brkr_zip_cd ,
                prod.prod_br_key AS brkr_prod_br_key ,
                prod.prod_no AS brkr_prod_no ,
                prod.state AS brkr_state ,
                ct.desc_txt AS brkr_country ,
                ISNULL(grp.MasterBrokerGroup, 'OTHER') AS BrokerGroup ,
                ISNULL(zone.BrokerZone, 'Uncoded') AS BrokerProductionRegion
        INTO    EDW_Staging.dbo.dash_Broker
        FROM    SRC_TIRS_DB.dbo.trty_master brk
                LEFT OUTER JOIN SRC_TIRS_DB.dbo.vw_producer prod ON brk.brkr_br_key = prod.prod_br_key
                INNER JOIN [SRC_TIRS_DB].[dbo].[xrf_country] ct ON prod.country = ct.country_cd
                LEFT OUTER JOIN [EDW_Staging].[dbo].[MAP_BROKER_GROUPS] grp ON CONVERT(VARCHAR(50), brkr_br_key) = grp.BrokerCode
                LEFT OUTER JOIN EDW_Staging.dbo.map_broker_zone zone ON zone.DomicileState = prod.state
        WHERE   brk.brkr_br_key IS NOT NULL;


        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'dashCeding' )
            DROP TABLE EDW_Staging.dbo.dashCeding;


        SELECT  DISTINCT
                brk.ceding_co_br_key ,
                prod.addr_1 AS ceding_addr1 ,
                prod.addr_2 AS ceding_addr2 ,
                prod.addr_3 AS ceding_addr3 ,
                prod.city AS ceding_city ,
                prod.full_nm AS ceding_full_nm ,
                prod.parent_key AS ceding_parent_key ,
                prod.prod_key AS ceding_prod_key ,
                prod.status_flg AS ceding_status_flg ,
                prod.tax_id AS ceding_tax_id ,
                prod.telephone AS ceding_telephone ,
                prod.zip_cd AS ceding_zip_cd ,
                prod.prod_br_key AS ceding_prod_br_key ,
                prod.prod_no AS ceding_prod_no ,
                prod.state AS ceding_state ,
                ct.desc_txt AS ceding_country
        INTO    EDW_Staging.dbo.dashCeding
        FROM    SRC_TIRS_DB.dbo.trty_master brk
                LEFT OUTER JOIN SRC_TIRS_DB.dbo.vw_producer prod ON brk.ceding_co_br_key = prod.prod_br_key
                INNER JOIN [SRC_TIRS_DB].[dbo].[xrf_country] ct ON prod.country = ct.country_cd
        WHERE   brk.ceding_co_br_key IS NOT NULL;



        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'dash_writtenpremium' )
            DROP TABLE EDW_Staging.dbo.dash_writtenpremium;
		

		-- create writtenpremium table
        SELECT  contract_nbr ,
                rpt_ofc_nm ,
                MBU ,
                L01 ,
                L02 ,
                L03 ,
                L06 ,
                L10 ,
                RPTCURR1_CD ,
                RPTCURR2_CD ,
                GD1 ,
                acctperiod ,
                SUM(WrittenPremium) WrittenPremium ,
                SUM(Brokerage) Brokerage ,
                SUM(Commission) Commission,
				OrigCurCode
        INTO    EDW_Staging.dbo.dash_writtenpremium
        FROM    ( SELECT    CONVERT(VARCHAR(20), tm.[trty_no])
                            + CONVERT(VARCHAR(20), tm.[und_yr]) AS contract_nbr ,
                            ro.rpt_ofc_nm ,
  --ISNULL(ab.doc_no,ab.doc_key) doc_no,
                            MBU = L.MBU COLLATE Latin1_General_CI_AI ,
                            L01 = L.L1 COLLATE Latin1_General_CI_AI ,
                            L02 = LMAP.L02 COLLATE Latin1_General_CI_AI ,
                            L03 = LMAP.L03 COLLATE Latin1_General_CI_AI ,
                            L06 = L.l6  COLLATE Latin1_General_CI_AI ,
                            L10 = CASE WHEN ro.rpt_ofc_nm IN ( 'Miami',
                                                              'NY Treaty',
                                                              'NY Fac' )
                                       THEN A.ASLOBCode
                                       WHEN ro.rpt_ofc_nm IN ( 'Labuan' )
                                            AND tm.offshore_onshore_cd = 'SGTF'
                                       THEN 'MYTF'
                                       WHEN ro.rpt_ofc_nm IN ( 'Labuan' )
                                            AND tm.offshore_onshore_cd = 'OFSG'
                                       THEN 'OFGTF'
                                       WHEN ro.rpt_ofc_nm IN ( 'Singapore' )
                                            AND tm.offshore_onshore_cd = 'SGTF'
                                       THEN 'SGTF'
                                       WHEN ro.rpt_ofc_nm IN ( 'Singapore' )
                                            AND tm.offshore_onshore_cd = 'OFSG'
                                       THEN 'OFGTF'
                                       WHEN ro.rpt_ofc_nm IN ( 'Lloyds',
                                                              'Lloyds China' )
                                            AND tm.offshore_onshore_cd = 'SGTF'
                                       THEN CAST (ad.und_yr AS CHAR(4))
                                            + 'SGTF'
                                       WHEN ro.rpt_ofc_nm IN ( 'Lloyds',
                                                              'Lloyds China' )
                                            AND tm.offshore_onshore_cd = 'OFSG'
                                       THEN CAST (ad.und_yr AS CHAR(4))
                                            + 'OFGTF'
                                       WHEN ro.rpt_ofc_nm IN (
                                            'Miami Lloyds Coverholder' )
                                       THEN CAST (ad.und_yr AS CHAR(4))
                                       ELSE ''
                                  END COLLATE Latin1_General_CI_AI ,
                            RPTCURR1_CD = L.RPT_CURR_CODE_1 COLLATE Latin1_General_CI_AI ,
                            RPTCURR2_CD = L.RPT_CURR_CODE_2 COLLATE Latin1_General_CI_AI ,
                            GD1 = 'TIRS' COLLATE Latin1_General_CI_AI	
				--,ab.prem_wr
				--,ab.brokerage
				--,ab.comm
				--,ad.curr_cd
				--,xc.curr_iso_cd
                            ,
                            CONVERT(VARCHAR(7),YEAR(ad.reg_dt) * 1000 + MONTH(ad.reg_dt)) acctperiod
				--,ccc.xch_rt
                            ,
                            CONVERT(DECIMAL(18, 2), ccc.xch_rt * ab.prem_wr) WrittenPremium ,
                            CONVERT(DECIMAL(18, 2), ccc.xch_rt * ab.brokerage) Brokerage ,
                            CONVERT(DECIMAL(18, 2), ccc.xch_rt * ab.comm) Commission,
							xc.curr_iso_cd AS OrigCurCode
                  FROM      SRC_TIRS_DB.dbo.acct_byline ab
                            INNER JOIN SRC_TIRS_DB.dbo.acct_doc ad ON ab.doc_key = ad.doc_key
                            LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_rpt_ofc ro ON ad.rpt_ofc_cd = ro.rpt_ofc_cd
                            LEFT OUTER JOIN SRC_TIRS_DB.dbo.trty_master tm ON tm.trty_key = ad.trty_key
                            LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_sub_dept_cds
                            AS sd ON tm.sub_dept_key = sd.sub_dept_key
                            LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_sun_tcode_mappings TC ON TC.rpt_ofc_cd = ro.rpt_ofc_cd
                                                              AND TC.sub_dept_key = sd.sub_dept_key
                                                              AND ad.und_yr = TC.und_yr
                            LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_lob_cds lob ON lob.lob_cd = ab.pr_cls_cd
                            LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_annl_stmt_line aslob ON lob.annl_stmt_key = aslob.annl_stmt_key
                            LEFT OUTER JOIN EDW_Staging.[dbo].[TIRS_ASLOBCodeMapping] AM ON AM.pro_xol_flg = tm.pro_xol_flg COLLATE Latin1_General_CI_AI
                                                              AND AM.annl_stmt_ln = aslob.annl_stmt_ln COLLATE Latin1_General_CI_AI
                            LEFT JOIN [EDW_Staging].dbo.TIRS_BranchCodeMapping BM ON ro.rpt_ofc_nm COLLATE Latin1_General_CI_AI = BM.[rpt_ofc_nm]
                            LEFT JOIN DM_DataStandard.[SunGL].[ASLOBMap] A ON A.EdwASLOBCode = AM.aslob COLLATE DATABASE_DEFAULT
                            LEFT JOIN DM_DataStandard.tirs.LegalEntity L ON ro.rpt_ofc_nm COLLATE DATABASE_DEFAULT = L.rpt_ofc_nm
                            LEFT JOIN SRC_TIRS_DB.dbo.xrf_curr_names xc ON xc.curr_cd = ad.curr_cd
                            LEFT JOIN SRC_TIRS_DB.dbo.xrf_curr_cds ccc ON ccc.curr_cd = ad.curr_cd
                                                              AND ad.reg_dt = ccc.xch_rt_dt
				--OUTER APPLY  GET_TIRS_L3Mapping (ro.rpt_ofc_nm, sd.division_nm,sd.dept_nm,sd.sub_dept_nm,cast (tm.und_yr COLLATE DATABASE_DEFAULT AS char(4)), sd.pro_cas_flg  ) LMAP			
                            OUTER APPLY ( SELECT TOP 1
                                                    *
                                          FROM      DM_DataStandard.tirs.L02_L03_Mapping LMAP
                                          WHERE     1 = 1
                                                    AND ISNULL(NULLIF(CAST(LMAP.rpt_ofc_nm AS VARCHAR(100)),
                                                              '%'),
                                                              ISNULL(ro.rpt_ofc_nm COLLATE DATABASE_DEFAULT,
                                                              '')) = ISNULL(ro.rpt_ofc_nm COLLATE DATABASE_DEFAULT,
                                                              '')
                                                    AND ISNULL(NULLIF(CAST(LMAP.DIV_NAME AS VARCHAR(100)),
                                                              '%'),
                                                              ISNULL(sd.division_nm COLLATE DATABASE_DEFAULT,
                                                              '')) = ISNULL(sd.division_nm COLLATE DATABASE_DEFAULT,
                                                              '')
                                                    AND ISNULL(NULLIF(CAST(LMAP.DEPT_NAME AS VARCHAR(100)),
                                                              '%'),
                                                              ISNULL(sd.dept_nm COLLATE DATABASE_DEFAULT,
                                                              '')) = ISNULL(sd.dept_nm COLLATE DATABASE_DEFAULT,
                                                              '')
                                                    AND ISNULL(NULLIF(CAST(LMAP.SUB_DEPT_NAME AS VARCHAR(100)),
                                                              '%'),
                                                              ISNULL(sd.sub_dept_nm COLLATE DATABASE_DEFAULT,
                                                              '')) = ISNULL(sd.sub_dept_nm COLLATE DATABASE_DEFAULT,
                                                              '')
                                                    AND ISNULL(NULLIF(CAST(LMAP.YearOfAccount AS VARCHAR(100)),
                                                              '%'),
                                                              ISNULL(CAST(tm.und_yr COLLATE DATABASE_DEFAULT AS CHAR(4)),
                                                              '')) = ISNULL(CAST(tm.und_yr COLLATE DATABASE_DEFAULT AS CHAR(4)),
                                                              '')
                                                    AND ISNULL(NULLIF(CAST(LMAP.T9 AS VARCHAR(100)),
                                                              '%'),
                                                              ISNULL(sd.pro_cas_flg  COLLATE DATABASE_DEFAULT,
                                                              '')) = ISNULL(sd.pro_cas_flg COLLATE DATABASE_DEFAULT,
                                                              '')
                                                    AND ISNULL(NULLIF(CAST(LMAP.PolicySource AS VARCHAR(100)),
                                                              '%'), 'TIRS') = 'TIRS'
                                          ORDER BY  Priority_Key DESC
                                        ) LMAP
                  WHERE     ad.status_flg = 'P'
                            AND ad.reg_dt IS NOT NULL
                            AND ad.assumed_ceded_flg = 'A'
                            AND ab.prem_wr + ab.brokerage + ab.comm <> 0
        --AND CONVERT(VARCHAR(20), tm.[trty_no])
        --+ CONVERT(VARCHAR(20), tm.[und_yr]) = '127712012'
                ) t1
        GROUP BY contract_nbr ,
                rpt_ofc_nm ,
                MBU ,
                L01 ,
                L02 ,
                L03 ,
                L06 ,
                L10 ,
                RPTCURR1_CD ,
                RPTCURR2_CD ,
                GD1 ,
                acctperiod,
				OrigCurCode;		


--        SELECT  c.CONTRACT_NBR ,
--                rd.YEAR__NAME + REPLICATE('0', 3 - LEN(rd.MONTH_OF_YEAR_CODE))
--                + ( rd.MONTH_OF_YEAR_CODE ) AS acctperiod ,
--                SUM(rs.WRTN_PREM_USD) AS WrittenPremium ,
--                SUM(rs.TIRS_ACCT_BRKRG_USD) AS Brokerage ,
--                SUM(rs.COMM_USD) AS Commission
--        --INTO    EDW_Staging.dbo.dash_writtenpremium
--        FROM    EDW_PREPROD.dbo.MAP_CONTRACT c ,
--                EDW_PREPROD.dbo.MAP_TIME rd ,
--                EDW_PREPROD.WHSUSR.RS_RI_ACCT rs
--        WHERE   c.END_DATE = '12/31/9999'
--                AND rs.CONTRACT_OID = c.BE_ID
--                AND rd.BE_ID = rs.TIRS_ACCT_RGTN_DAY__OID
----and c.CONTRACT_NBR  = '111982008'
----and contract_nbr = '107652006'
--GROUP BY        c.CONTRACT_NBR ,
--                rd.YEAR__NAME + REPLICATE('0', 3 - LEN(rd.MONTH_OF_YEAR_CODE))
--                + ( rd.MONTH_OF_YEAR_CODE )
--        HAVING  ( SUM(rs.WRTN_PREM_USD) + SUM(rs.TIRS_ACCT_BRKRG_USD)
--                  + SUM(rs.COMM_USD) ) <> 0
--        ORDER BY 1 ,
--                2;



        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'dash_Contract_base_v' )
            DROP TABLE EDW_Staging.dbo.dash_Contract_base_v;



        SELECT  MAX(ISNULL(gen.version_no, 1)) AS ver ,
                CONVERT(VARCHAR(20), gen.[trty_no])
                + CONVERT(VARCHAR(20), gen.[und_yr]) AS contract_nbr ,
                tc.t2_code
        INTO    EDW_Staging.dbo.dash_Contract_base_v
        FROM    [SRC_TIRS_DB].[dbo].[EDW_UW_01General] gen
                INNER JOIN [SRC_TIRS_DB].[dbo].[trty_master] br ON gen.trty_key = br.trty_key
                INNER JOIN SRC_TIRS_DB.dbo.xrf_sub_dept_cds sdd ON sdd.sub_dept_key = br.sub_dept_key
                INNER JOIN SRC_TIRS_DB.dbo.xrf_sun_tcode_mappings tc ON tc.sub_dept_key = br.sub_dept_key
                                                              AND tc.und_yr = br.und_yr
                                                              AND tc.rpt_ofc_cd = br.rpt_ofc_cd
        GROUP BY CONVERT(VARCHAR(20), gen.[trty_no])
                + CONVERT(VARCHAR(20), gen.[und_yr]) ,
                tc.t2_code;



        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'dash_Contract_base' )
            DROP TABLE EDW_Staging.dbo.dash_Contract_base;



        SELECT DISTINCT
                'Reinsurance' AS bus_type ,
                CONVERT(VARCHAR(20), gen.[trty_no])
                + CONVERT(VARCHAR(20), gen.[und_yr]) AS contract_nbr ,
                gen.[trty_nm] ,
                [trty_or_fac_text] ,
                [division_nm] ,
                [dept_nm] ,
                [sub_dept_nm] ,
                [curr_uw] ,
                [country_text] ,
                [exposure_nm] ,
                [rpt_ofc_nm] ,
                CASE WHEN [rpt_ofc_nm] IN ( 'NY Fac', 'NY Treaty', 'Miami',
                                            'Miami Lloyds Coverholder' )
                     THEN 'USA'
                     WHEN [rpt_ofc_nm] IN ( 'Zurich', 'Lloyds',
                                            'Latin America' ) THEN 'Europe'
                     WHEN [rpt_ofc_nm] IN ( 'Singapore', 'Lloyds China' )
                     THEN 'Asia'
                     WHEN [rpt_ofc_nm] IN ( 'International', 'Bermuda Fac',
                                            'Bermuda Treaty', 'IPC RE' )
                     THEN 'Bermuda'
                     ELSE 'Uncoded'
                END AS Region ,
                [status_text] ,
                gen.[create_dt] ,
                gen.[assumed_ceded_flg] ,
                gen.[pro_xol_flg] ,
                gen.[new_renew_flg] ,
                [tot_trc_estim_prem_us] ,
                [tot_trc_limit_us] ,
                br.ceding_co_br_key ,
                br.brkr_br_key ,
                br.inception_dt ,
                br.expiration_dt ,
                br.effective_dt ,
                v.t2_code
        INTO    EDW_Staging.dbo.dash_Contract_base
        FROM    [SRC_TIRS_DB].[dbo].[EDW_UW_01General] gen
                INNER JOIN EDW_Staging.dbo.dash_Contract_base_v v ON CONVERT(VARCHAR(20), gen.[trty_no])
                                                              + CONVERT(VARCHAR(20), gen.[und_yr]) = v.contract_nbr
                                                              AND ISNULL(gen.version_no,
                                                              1) = v.ver
                INNER JOIN [SRC_TIRS_DB].[dbo].[trty_master] br ON gen.trty_key = br.trty_key;




-- fix contract dupes
        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'dash_Contract_dupes' )
            DROP TABLE EDW_Staging.dbo.dash_Contract_dupes;

        SELECT  contract_nbr ,
                COUNT(contract_nbr) AS counter
        INTO    EDW_Staging.dbo.dash_Contract_dupes
        FROM    EDW_Staging.dbo.dash_Contract_base c
        GROUP BY contract_nbr
        HAVING  COUNT(contract_nbr) > 1;

        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'dash_Contract_dupes_date' )
            DROP TABLE EDW_Staging.dbo.dash_Contract_dupes_date;

        SELECT  contract_nbr ,
                MIN(create_dt) AS create_dt
        INTO    EDW_Staging.dbo.dash_Contract_dupes_date
        FROM    EDW_Staging.dbo.dash_Contract_base c
        WHERE   contract_nbr IN (
                SELECT  contract_nbr
                FROM    EDW_Staging.dbo.dash_Contract_dupes )
        GROUP BY contract_nbr;


        UPDATE  EDW_Staging.dbo.dash_Contract_base
        SET     bus_type = 'DELETE'
        FROM    EDW_Staging.dbo.dash_Contract_base c
                INNER JOIN EDW_Staging.dbo.dash_Contract_dupes_date d ON d.contract_nbr = c.contract_nbr
                                                              AND d.create_dt = c.create_dt;


        DELETE  FROM EDW_Staging.dbo.dash_Contract_base
        WHERE   bus_type = 'DELETE';




        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'dash_Limit_base' )
            DROP TABLE EDW_Staging.dbo.dash_Limit_base;


        SELECT  CONVERT(VARCHAR(20), [trty_no])
                + CONVERT(VARCHAR(20), [und_yr]) AS contract_nbr ,
                MAX(occ_lmt_amt_awac) AS occ_lmt_amt_awac
        INTO    EDW_Staging.dbo.dash_Limit_base
        FROM    SRC_TIRS_DB.dbo.EDW_UW_05LossLimitsTreaty
        WHERE   occ_lmt_amt_awac IS NOT NULL
        GROUP BY CONVERT(VARCHAR(20), [trty_no])
                + CONVERT(VARCHAR(20), [und_yr]);


        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'dash_Final' )
            DROP TABLE EDW_Staging.dbo.dash_Final;


        SELECT DISTINCT
                bus_type ,
                c.contract_nbr ,
                [trty_nm] ,
                [trty_or_fac_text] ,
                [division_nm] ,
                CASE WHEN sub_dept_nm = 'Crop Reinsurance' THEN [sub_dept_nm]
                     ELSE [dept_nm]
                END AS dept_nm -- fix for separate coding for crop
                ,
                [sub_dept_nm] ,
                [curr_uw] ,
                [country_text] ,
                [exposure_nm] ,
                c.[rpt_ofc_nm] ,
                Region ,
                [status_text] ,
                [create_dt] ,
                [assumed_ceded_flg] ,
                [pro_xol_flg] ,
                [new_renew_flg] ,
                [tot_trc_estim_prem_us] ,
                [tot_trc_limit_us] ,
                ISNULL(l.occ_lmt_amt_awac, 0) AS occ_lmt_amt_awac ,
                b.* ,
                ced.* ,
                ISNULL(wp.acctperiod, '1900001') AS acctperiod ,
                CASE WHEN [assumed_ceded_flg] = 'C' THEN 0
                     ELSE ISNULL(wp.WrittenPremium, 0)
                END AS writtenpremium ,
                inception_dt ,
                expiration_dt ,
                effective_dt ,
                ISNULL(wp.Brokerage, 0) AS brokerage ,
                ISNULL(wp.Commission, 0) AS commission ,
                c.t2_code ,
                MBU ,
                L01 ,
                L02 ,
                L03 ,
                L06 ,
                L10 ,
                RPTCURR1_CD ,
                RPTCURR2_CD ,
                GD1,
				OrigCurCode
        INTO    EDW_Staging.dbo.dash_Final
        FROM    EDW_Staging.dbo.dash_Contract_base c
                LEFT OUTER JOIN EDW_Staging.dbo.dash_Limit_base l ON c.contract_nbr = l.contract_nbr
-- 3779
                INNER JOIN EDW_Staging.dbo.dash_Broker b ON b.brkr_br_key = c.brkr_br_key
                INNER JOIN EDW_Staging.dbo.dashCeding ced ON ced.ceding_co_br_key = c.ceding_co_br_key
                LEFT OUTER JOIN EDW_Staging.dbo.dash_writtenpremium wp ON wp.CONTRACT_NBR = c.contract_nbr COLLATE DATABASE_DEFAULT
        ORDER BY 2;

-- select * from EDW_Staging.dbo.dash_Final
-- openbox assumed policies
-- tq 02-Feb-2011
-- drop table edw_staging.dbo.dash_Final_OB_XX
        TRUNCATE TABLE EDW_Staging.dbo.dash_Final_OB;
--select * from edw_staging.dbo.dash_Final_OB;
--alter table edw_staging.dbo.dash_Final_OB alter column ceding_country varchar(75);

        INSERT  INTO EDW_Staging.dbo.dash_Final_OB
                SELECT  'Reinsurance' AS bus_type ,
                        PolicyNumber AS contract_nbr ,
                        AssuredCompany AS trty_nm ,
                        CASE WHEN PolicyTypeName LIKE '%Treaty%' THEN 'Treaty'
                             ELSE 'FAC'
                        END AS trty_or_fac_text ,
                        ProductGroup AS division_nm ,
                        Department AS dept_nm ,
                        LineOfBusinessName AS sub_dept_nm ,
                        Underwriter AS curr_uw ,
                        RiskLocationCountryName AS country_text ,
                        RiskLocationCountryName AS exposure_nm ,
                        Branch AS rpt_ofc_nm ,
                        Branch AS Region ,
                        PolicyStatus AS status_text ,
                        InceptionDate AS create_dt ,
                        'A' AS assumed_ceded_flg ,
                        CASE WHEN PolicyTypeCode = 'RXL' THEN 'X'
                             ELSE 'P'
                        END AS pro_xol_flg ,
                        'N' AS new_renew_flg ,
                        Written_Premium_USD_Reporting AS tot_trc_estim_prem_us ,
                        PolicyExposureUSD AS tot_trc_limit_us ,
                        '0.000000000000' AS occ_lmt_amt_awac ,
                        lkpm.BrokerCode AS brkr_br_key ,
                        '' AS brkr_addr1 ,
                        '' AS brkr_addr2 ,
                        '' AS brkr_addr3 ,
                        '' AS brkr_city ,
                        BrokerCompany AS brkr_full_nm ,
                        lkpm.BrokerCode AS brkr_parent_key ,
                        lkpm.BrokerCode AS brkr_key ,
                        ' A' AS brkr_status_flg ,
                        '' AS brkr_tax_id ,
                        '' AS brkr_telephone ,
                        '' AS brkr_zip_cd ,
                        lkpm.BrokerCode AS brkr_prod_br_key ,
                        lkpm.BrokerCode AS brkr_prod_no ,
                        '' AS brkr_state ,
                        '' AS brkr_country ,
                        ISNULL(grp.MasterBrokerGroup, 'OTHER') AS BrokerGroup ,
                        'Europe' AS BrokerProductionRegion ,
                        '' AS ceding_co_br_key ,
                        '' AS ceding_addr1 ,
                        '' AS ceding_addr2 ,
                        '' AS ceding_addr3 ,
                        '' AS ceding_city ,
                        AssuredCompany AS ceding_full_nm ,
                        '' AS ceding_parent_key ,
                        '' AS ceding_prod_key ,
                        'A' AS ceding_status_flg ,
                        '' AS ceding_tax_id ,
                        '' AS ceding_telephone ,
                        '' AS ceding_zip_cd ,
                        '' AS ceding_prod_br_key ,
                        '' AS ceding_prod_no ,
                        '' AS ceding_state ,
                        CONVERT(VARCHAR(75), '') AS ceding_country ,
                        ReportingPeriodNumeric AS acctperiod ,
                        ISNULL(Written_Premium_USD_Reporting_Monthly_Movement,
                               0) AS writtenpremium ,
                        InceptionDate AS inception_dt ,
                        ExpiryDate AS expiration_dt ,
                        InceptionDate AS effective_dt ,
                        ISNULL(Brokerage_USD_Reporting_Monthly_Movement, 0)
                        * -1 AS brokerage ,
                        ISNULL(Commission_USD_Reporting_Monthly_Movement, 0)
                        * -1 AS commission ,
                        MBU = 'LYC' ,
                        L01 = 'LSL' ,
                        L02 = LMAP.L02 COLLATE Latin1_General_CI_AI ,
                        L03 = LMAP.L03 COLLATE Latin1_General_CI_AI ,
                        L06 = 'LLON' ,
                        L10 = lkpm.YOA ,
                        RPTCURR1_CD = 'GBP' ,
                        RPTCURR2_CD = '' ,
                        GD1 = 'OPENBOX',
						lkpm.OriginalCurrencyCode

 --into edw_staging.dbo.dash_Final_OB
--SELECT M.RPT_OFF_NAME
                FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY lkpm
                        LEFT OUTER JOIN [EDW_Staging].[dbo].[MAP_BROKER_GROUPS] grp ON grp.BrokerCode = 'LR'
                                                              + lkpm.BrokerCode COLLATE DATABASE_DEFAULT
                        LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_CONTRACT_EDW M ON M.CONTRACT_REFERENCE = lkpm.PolicyNumber AND M.CNTRCT_SEC = '$NOOID'
                        OUTER APPLY ( SELECT TOP 1
                                                *

                                      FROM      DM_DataStandard.tirs.L02_L03_Mapping LMAP
                                      WHERE     1 = 1
                                                AND ISNULL(NULLIF(CAST(LMAP.rpt_ofc_nm AS VARCHAR(100)),
                                                              '%'),
                                                           ISNULL(M.RPT_OFF_NAME COLLATE DATABASE_DEFAULT,
                                                              '')) = ISNULL(M.RPT_OFF_NAME COLLATE DATABASE_DEFAULT,
                                                              '')
                                                AND ISNULL(NULLIF(CAST(LMAP.DIV_NAME AS VARCHAR(100)),
                                                              '%'),
                                                           ISNULL(M.DIV_NAME COLLATE DATABASE_DEFAULT,
                                                              '')) = ISNULL(M.DIV_NAME COLLATE DATABASE_DEFAULT,
                                                              '')
                                                AND ISNULL(NULLIF(CAST(LMAP.DEPT_NAME AS VARCHAR(100)),
                                                              '%'),
                                                           ISNULL(M.DEPT_NAME COLLATE DATABASE_DEFAULT,
                                                              '')) = ISNULL(M.DEPT_NAME COLLATE DATABASE_DEFAULT,
                                                              '')
                                                AND ISNULL(NULLIF(CAST(LMAP.SUB_DEPT_NAME AS VARCHAR(100)),
                                                              '%'),
                                                           ISNULL(M.SUB_DEPT_NAME COLLATE DATABASE_DEFAULT,
                                                              '')) = ISNULL(M.SUB_DEPT_NAME COLLATE DATABASE_DEFAULT,
                                                              '')
                                                AND ISNULL(NULLIF(CAST(LMAP.YearOfAccount AS VARCHAR(100)),
                                                              '%'),
                                                           ISNULL(CAST(lkpm.YOA COLLATE Latin1_General_CI_AI AS CHAR(4)),
                                                              '')) = ISNULL(CAST(lkpm.YOA  COLLATE Latin1_General_CI_AI AS CHAR(4)),
                                                              '')
                                                AND ISNULL(NULLIF(CAST(LMAP.T9 AS VARCHAR(100)),
                                                              '%'),
                                                           ISNULL(M.T9_CODE  COLLATE DATABASE_DEFAULT,
                                                              '')) = ISNULL(M.T9_CODE COLLATE DATABASE_DEFAULT,
                                                              '')
                                                AND ISNULL(NULLIF(CAST(LMAP.PolicySource AS VARCHAR(100)),
                                                              '%'),
                                                           ISNULL(M.PLCY_SRC  COLLATE DATABASE_DEFAULT,
                                                              '')) = ISNULL(M.PLCY_SRC COLLATE DATABASE_DEFAULT,
                                                              '')
                                      ORDER BY  Priority_Key DESC
                                    ) LMAP
                WHERE   lkpm.BusinessType = 'Assumed'
                        AND lkpm.Branch NOT IN ( 'Lloyds',
                                                 'Miami Lloyds Coverholder',
                                                 'Lloyds China' );
 
 
 
/*********************************
Update Renewal\Non-Renewal flag
rmotiani 09/20/2011
*********************************/

        UPDATE  OB
        SET     new_renew_flg = CASE WHEN ISNULL(P.lRenewalPolicyKey, 0) = 0
                                          OR P.lRenewalPolicyKey = P.lPolicyKey
                                     THEN 'N'
                                     ELSE 'R'
                                END
        FROM    EDW_Staging.dbo.dash_Final_OB OB
                JOIN SRC_LLOYDS_DB.dbo.Policy P ON OB.contract_nbr = P.sPolicyReference COLLATE DATABASE_DEFAULT; --on policy reference

-- update ceding country
        UPDATE  OB
        SET     ceding_country = cc.sCountry
        FROM    EDW_Staging.dbo.dash_Final_OB OB
                INNER JOIN ( SELECT c.sCountry ,
                                    p.sPolicyReference
                             FROM   SRC_LLOYDS_DB.dbo.Policy p
                                    INNER JOIN SRC_LLOYDS_DB.dbo.ZoneCountry c ON p.lReinsuredDomicileKey = c.lCountryKey
                           ) cc ON cc.sPolicyReference = OB.contract_nbr COLLATE DATABASE_DEFAULT;
 
 /*PTE-236 Disable Claims_Final table loads as no longer in use 
        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'dash_TIRS_Claims_Final' )
            DROP TABLE EDW_Staging.dbo.dash_TIRS_Claims_Final;


        SELECT  c.RPT_OFF_NAME ,
                c.DIV_NAME ,
                c.DEPT_NAME ,
                c.CONTRACT_NBR ,
                c.CEDNG_COMPANY_NAME AS CEDING_CO ,
                map.CLMT AS CLAIMANT ,
                '' AS SEVERITY_CODE ,
                map.TIRS_CLM_CD ,
                reg_dt.K2PERIOD_OF_TIME AS REG_DATE ,
                loss_dt.K2PERIOD_OF_TIME AS LOSS_DATE ,
                map.CLM_CAT_NAME ,
                map.CLM_CAT_CD ,
                map.CLM_NTR_NAME ,
                map.TIRS_CLM_STATUS_CD_NAME ,
                map.TIRS_LOB_NAME ,
                map.TIRS_CLM_TYP_NAME ,
                map.INJR_TYP_NAME ,
                map.EXMNR_NAME ,
                map.INSRD ,
                SUM(rs.AWAC_EXPNS) AS AWAC_EXPNS ,
                SUM(rs.CHNG_AC_RES) AS CHNG_AC_RES ,
                SUM(rs.CHNG_LAE) AS CHNG_LAE ,
                SUM(rs.CHNG_RES) AS CHNG_RES ,
                SUM(rs.CHNG_AC_RES) + SUM(rs.CHNG_LAE) + SUM(rs.CHNG_RES) AS CLAIM_TOTAL_RESERVE ,
                SUM(rs.CLAIM_TOTAL_PAID) AS CLAIM_TOTAL_PAID ,
                SUM(rs.CHNG_AC_RES) + SUM(rs.CHNG_LAE) + SUM(rs.CHNG_RES) AS NET_CLAIM_TOTAL_RESERVE ,
                SUM(rs.CLAIM_TOTAL_PAID) AS NET_CLAIM_TOTAL_PAID ,
                SUM(rs.CHANGE_IN_TOTAL_INCURRED) AS CHANGE_IN_TOTAL_INCURRED
        INTO    EDW_Staging.dbo.dash_TIRS_Claims_Final
        FROM    EDW_PREPROD.dbo.MAP_CONTRACT c ,
                EDW_PREPROD.dbo.ATT_CNTRCT_SEC sec ,
                EDW_PREPROD.dbo.MAP_TIRS_CLM map ,
                EDW_PREPROD.dbo.MAP_TIME reg_dt ,
                EDW_PREPROD.dbo.MAP_TIME loss_dt ,
                EDW_PREPROD.WHSUSR.RS_RI_CLAIMS rs
        WHERE   c.END_DATE = '12/31/9999'
                AND sec.END_DATE = '12/31/9999'
                AND sec.BE_ID = c.CNTRCT_SEC
                AND map.END_DATE = '12/31/9999'
                AND map.TIRS_CLM_TYP_NAME NOT  IN ( 'Informational Only' )
                AND sec.BE_ID = rs.CNTRCT_SEC_OID
                AND map.BE_ID = rs.CLM_TXN_OID
                AND reg_dt.BE_ID = rs.TIRS_CLM_REGT_DT_DAY__OID
                AND loss_dt.BE_ID = rs.TIRS_CLM_LOSS_DT_DAY__OID
        GROUP BY c.RPT_OFF_NAME ,
                c.DIV_NAME ,
                c.DEPT_NAME ,
                c.CONTRACT_NBR ,
                map.TIRS_CLM_CD ,
                reg_dt.K2PERIOD_OF_TIME ,
                loss_dt.K2PERIOD_OF_TIME ,
                map.CLM_CAT_NAME ,
                map.CLM_CAT_CD ,
                map.CLM_NTR_NAME ,
                map.TIRS_CLM_STATUS_CD_NAME ,
                map.TIRS_LOB_NAME ,
                map.TIRS_CLM_TYP_NAME ,
                map.INJR_TYP_NAME ,
                map.EXMNR_NAME ,
                map.INSRD ,
                c.CEDNG_COMPANY_NAME ,
                map.CLMT;


        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'dash_TIRS_Claims_Final_NEW' )
            DROP TABLE EDW_Staging.dbo.dash_TIRS_Claims_Final_NEW;


        SELECT  map.INSRD AS ASSRD_NAME ,
                map.CLMT AS CLAIMANT_NAME ,
                c.CONTRACT_NBR AS PLCY_NBR ,
                c.RPT_OFF_NAME AS BRANCH_NAME ,
                c.DIV_NAME AS PLCY_PROD_DEPT_NAME ,
                c.DEPT_NAME AS PLCY_LOB_NAME ,
                map.TIRS_CLM_CD AS CLM_MSTR_REF ,
                map.TIRS_CLM_STATUS_CD_NAME AS CLM_STAT_NAME ,
                loss_dt.K2PERIOD_OF_TIME AS DT_LOSS_FROM ,
                map.CLM_NTR_NAME AS LOSS_CAUSE_NAME ,
                '' AS ACTN_CD ,
                '' AS SEVERITY_CODE ,
                map.CLM_CAT_NAME AS LVL1_CAT_NAME ,
                map.CLM_CAT_CD AS LVL1_CAT_CD ,
                map.EXMNR_NAME AS CLM_HNDLR_NAME ,
                map.INJR_TYP_NAME AS CLM_NAME ,
                'TIRS' AS CLAIM_SOURCE ,
                reg_dt.K2PERIOD_OF_TIME AS Reporting_Date ,
                SUM(rs.CLAIM_TOTAL_PAID) AS CLM_PD_USD ,
                0.00 AS CLM_PD_RI_USD ,
                SUM(rs.CLAIM_TOTAL_PAID) AS CLM_PD_NET_USD ,
                SUM(rs.CHNG_AC_RES) + SUM(rs.CHNG_LAE) + SUM(rs.CHNG_RES) AS CLM_RES_USD ,
                0.00 AS CLM_RES_RI_USD ,
                SUM(rs.CHNG_AC_RES) + SUM(rs.CHNG_LAE) + SUM(rs.CHNG_RES) AS CLM_RES_NET_USD ,
                map.TIRS_LOB_CD AS PROD_CD ,
                map.TIRS_LOB_NAME AS PROD_NAME ,
                map.CLM_NTR_CD AS LOSS_CAUSE_CD ,
                map.STT_CD AS LOSS_AREA_CD ,
                map.STT_NAME AS LOSS_AREA_NAME ,
                adv_dt.K2PERIOD_OF_TIME AS ADVSD_DT ,
                entry_dt.K2PERIOD_OF_TIME AS TXN_DT ,
                map.PAYEE AS PAYEE_NAME ,
                lkp_usertouch.FULL_NM AS CLM_USR_NAME ,
                entry_dt.K2PERIOD_OF_TIME AS entry_DT ,
                clsd_dt.K2PERIOD_OF_TIME AS CLM_CLOSED_DATE ,
                SUM(rs.CLAIM_TOTAL_PAID) + SUM(rs.CHNG_AC_RES)
                + SUM(rs.CHNG_LAE) + SUM(rs.CHNG_RES) AS CLM_INCURRED ,
                SUM(rs.IDMNT_AMT) AS CLM_IND_PD_USD ,
                0 AS CLM_EXP_PD_USD ,
                SUM(rs.EXPNS_AMT) AS CLM_ALAE_PD_USD ,
                SUM(rs.AWAC_EXPNS) AS CLM_DEF_PD_USD ,
                0 AS CLM_LIT_PD_USD ,
                0 AS CLM_LEG_PD_USD ,
                0 AS CLM_SAL_PD_USD ,
                0 AS CLM_SUB_PD_USD ,
                SUM(rs.CHNG_AC_RES) + SUM(rs.CHNG_RES) AS CLM_IND_RES_USD ,
                0 AS CLM_EXP_RES_USD ,
                SUM(rs.CHNG_LAE) AS CLM_ALAE_RES_USD ,
                0 AS CLM_DEF_RES_USD ,
                0 AS CLM_LIT_RES_USD ,
                0 AS CLM_LEG_RES_USD ,
                0 AS CLM_SAL_RES_USD ,
                0 AS CLM_SUB_RES_USD , 

-- ceded paid amts
                0.00 AS CLM_IND_PD_RI_USD ,
                0.00 AS CLM_EXP_PD_RI_USD ,
                0.00 AS CLM_ALAE_PD_RI_USD ,
                0.00 AS CLM_DEF_PD_RI_USD ,
                0.00 AS CLM_LIT_PD_RI_USD ,
                0.00 AS CLM_LEG_PD_RI_USD ,
                0.00 AS CLM_SAL_PD_RI_USD ,
                0.00 AS CLM_SUB_PD_RI_USD , 

-- ceded res amts
                0.00 AS CLM_IND_RES_RI_USD ,
                0.00 AS CLM_EXP_RES_RI_USD ,
                0.00 AS CLM_ALAE_RES_RI_USD ,
                0.00 AS CLM_DEF_RES_RI_USD ,
                0.00 AS CLM_LIT_RES_RI_USD ,
                0.00 AS CLM_LEG_RES_RI_USD ,
                0.00 AS CLM_SAL_RES_RI_USD ,
                0.00 AS CLM_SUB_RES_RI_USD , 

-- ivos dedictibles
                0.00 AS DEF_DED_PD ,
                0.00 AS DEF_DED_RES ,
                0.00 AS DEF_DED_RECOVERED ,
                0.00 AS IND_DED_PD ,
                0.00 AS IND_DED_RES ,
                0.00 AS IND_DED_RECOVERED ,
                0.00 AS LAE_RECOVERED ,
                0.00 AS IND_OTHER_RECOVERED ,
                map.CLAIM_MASTER_ENTRY_DATE AS ATTACHMENT_DT ,
                '' AS ACTN_SEVERITY_CODE ,
                '' AS CLM_CREATOR
	

--sum(rs.AWAC_EXPNS) AS AWAC_EXPNS, 
--sum(rs.CHNG_AC_RES) AS CHNG_AC_RES, 
--sum(rs.CHNG_LAE) AS CHNG_LAE, 
--sum(rs.CHNG_RES) AS CHNG_RES, 
--sum(rs.CHNG_AC_RES) + sum(rs.CHNG_LAE) + sum(rs.CHNG_RES) AS CLAIM_TOTAL_RESERVE, 

--sum(rs.CHNG_AC_RES) + sum(rs.CHNG_LAE) + sum(rs.CHNG_RES) AS NET_CLAIM_TOTAL_RESERVE, 
--sum(rs.CLAIM_TOTAL_PAID) AS NET_CLAIM_TOTAL_PAID, 
--sum(rs.CHANGE_IN_TOTAL_INCURRED) AS CHANGE_IN_TOTAL_INCURRED
        INTO    EDW_Staging.dbo.dash_TIRS_Claims_Final_NEW
        FROM    EDW_PREPROD.dbo.MAP_CONTRACT c ,
                EDW_PREPROD.dbo.ATT_CNTRCT_SEC sec ,
                EDW_PREPROD.dbo.MAP_TIRS_CLM map ,
                EDW_PREPROD.dbo.MAP_TIME reg_dt ,
                EDW_PREPROD.dbo.MAP_TIME loss_dt ,
                EDW_PREPROD.WHSUSR.RS_RI_CLAIMS rs ,
                EDW_PREPROD.dbo.MAP_TIME clsd_dt ,
                EDW_PREPROD.dbo.MAP_TIME adv_dt ,
                EDW_PREPROD.dbo.LOOKUP_TIRS_USERS lkp_usertouch ,
                EDW_PREPROD.dbo.MAP_TIME entry_dt
        WHERE   c.END_DATE = '12/31/9999'
                AND sec.END_DATE = '12/31/9999'
                AND sec.BE_ID = c.CNTRCT_SEC
                AND map.END_DATE = '12/31/9999'
                AND map.TIRS_CLM_TYP_NAME NOT  IN ( 'Informational Only' )
                AND sec.BE_ID = rs.CNTRCT_SEC_OID
                AND map.BE_ID = rs.CLM_TXN_OID
                AND reg_dt.BE_ID = rs.TIRS_CLM_REGT_DT_DAY__OID
                AND loss_dt.BE_ID = rs.TIRS_CLM_LOSS_DT_DAY__OID
                AND clsd_dt.BE_ID = rs.TIRS_CLM_CDNT_CLSD_DT_DAY
                AND adv_dt.BE_ID = rs.TIRS_CLM_RPRT_DT_DAY__OID
                AND lkp_usertouch.TIRS_EMP_KEY = map.TCH_ID
                AND entry_dt.BE_ID = rs.TIRS_CLM_ENTR_DT_DAY__OID
--and TIRS_CLM_CD = '1000'
        GROUP BY c.RPT_OFF_NAME ,
                c.DIV_NAME ,
                c.DEPT_NAME ,
                c.CONTRACT_NBR ,
                map.TIRS_CLM_CD ,
                reg_dt.K2PERIOD_OF_TIME ,
                loss_dt.K2PERIOD_OF_TIME ,
                map.CLM_CAT_NAME ,
                map.CLM_CAT_CD ,
                map.CLM_NTR_NAME ,
                map.TIRS_CLM_STATUS_CD_NAME ,
                map.TIRS_LOB_NAME ,
                map.TIRS_CLM_TYP_NAME ,
                map.INJR_TYP_NAME ,
                map.EXMNR_NAME ,
                map.INSRD ,
                c.CEDNG_COMPANY_NAME ,
                map.CLMT ,
                map.CLM_NTR_CD ,
                map.STT_CD ,
                map.STT_NAME ,
                map.CLAIM_MASTER_ENTRY_DATE ,
                clsd_dt.K2PERIOD_OF_TIME ,
                map.TIRS_LOB_CD ,
                adv_dt.K2PERIOD_OF_TIME ,
                map.PAYEE ,
                lkp_usertouch.FULL_NM ,
                entry_dt.K2PERIOD_OF_TIME;

-- temp fix for RI Claims
        TRUNCATE TABLE EDW_Staging.dbo.dash_TIRS_Claims_Final_NEW;
*/
						
		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG();
        SET @vn_last_processed_event_id = SCOPE_IDENTITY();
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                          @vn_max_event_id);
                                         
        SELECT  @vdt_data_datetime = ( SELECT   sql_date
                                       FROM     ETL.dbo.day
                                       WHERE    today = 1
                                     );    

		/*Update etl_controller:*/
                       
        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @vn_max_event_id;						
						
        COMMIT TRANSACTION; 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0
            BEGIN
                ROLLBACK TRANSACTION;
            END;

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.';

		/*Update etl_controller:*/

        EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id;
            
		/*Log error in error_log table */

        EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team';

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE();
        SET @vn_error_severity = ERROR_SEVERITY();
        SET @vn_error_state = ERROR_STATE();

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state );

    END CATCH;