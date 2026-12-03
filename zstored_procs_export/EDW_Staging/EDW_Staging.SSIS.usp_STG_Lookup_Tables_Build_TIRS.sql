-- Database: EDW_Staging
-- Schema: SSIS
-- Procedure: usp_STG_Lookup_Tables_Build_TIRS



CREATE PROCEDURE [SSIS].[usp_STG_Lookup_Tables_Build_TIRS]
AS /*****************************************************************************
	**		Name:	SSIS.usp_STG_Lookup_Tables_Build_TIRS
	
	**		07/24/2009	Rohit Motiani	Initial Version 
	**      11/02/2010	Rohit Motiani	Removed all lloyds lookup tables and put them in  
										seperate stored procs  
	**		04/24/2011	Rohit Motiani	Added code to populate OB currency in EDW_TIRS_ROE
	**		10/10/2011	Rohit Motiani	Added Code to populate -9999 in EDW_TIRS_ROE
			12/28/12	rmm				proc template
	**      12/31/12    Tom Q			Added ASLOB to RAS_BASE_CLM and TIRS_PREMIUM_ASLOB TABLE
	**      13/5/2      Tom Q			Added Date of Loss to RAS_BASE_CLM and TIRS_PREMIUM_ASLOB TABLE
	**      13/28/3     Tom Q           Revised TIRS Loss Desc table to go directly to source
	**      13/16/4     Tom Q           Added Solvency 2 classes to UEPR LOB table
	**      13/23/4     Tom Q           Added 3 x tables for usd and original limits, estimated premiums and retentions
	**		13/26/7		Tom Q			Changed Logic for UW base currency in RAS_BASE
	**		13/28/8		Tom Q			Added distinct to RAS_BASE source queries to avoid doubling up on 4 contracts with 2 in the same year
	**		13/31/8		Tom Q			Added logic to avoid PK violation on EDW_TIRS_ROE
	**		13/16/9		Max G			Added Cash Loss Advance and Cash Loss Refund fields to LOOKUP_TIRS_RAS_BASE
	**		13/30/9		Max G			Added cutoff reg date field to RAS_BASE
	**		13/08/10	Tom Q			Assumed ICP Table addition
	**		13/20/11	Gray E			Altered ICP Table to use SunGL company DB codes instead of carrier codes (Due to overlap with London, Zurich)
	**		14/15/4		Tom Q			Revised ICP Logic for lloyds as per new rules from Guy Ritchie INC0149067
	**		14/23/4		Tom Q			Added logic to Assumed ICP table to remove duplicates
	**		14/18/8		Max G			Added logic to set ICP to 0 when icpflag is 0
	**		02/12/2014	Max G			lloyds ICP logic to set rate to > = 2014 instead of = 2014.  Also set default to null instead of .99
	**		02/20/2014	Tom Q			Logic for AWAL
	**		07/02/2015	Tom Q			remove RAS_BASE and RAS_BASE_CLM
	**		07/13/2015	Tom P			update LOOKUP_TIRS_SECTION_LOBS & LOOKUP_TIRS_PREMIUM_ASLOBS code to use temp table instead of sub query
	**		03/09/2016	Tom Q			RI_Summary data
	**		04/05/2016  Max	G			2016 ICP Logic
	**		08/04/2022	Colin D			PTE-258 drop unused lookup tables as they are not to be recoded to use new reinsurance platform (Phoenix project)
	**		04/12/2023	Colin D			re-adding previously dropped tables as wanted for reporting: LOOKUP_TIRS_ACCT_UEPR_LOB, LOOKUP_TIRS_ACCT_LOBS & LOOKUP_TIRS_SECTION_LOBS
	******************************************************************************/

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
		
 
  
  
-- Subdepartment Factors - AGE  
        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_TIRS_ACT_SUBDEPT_AGE' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_TIRS_ACT_SUBDEPT_AGE;  
  
    /* PTE-258 drop unused lookup tables
        SELECT  xrf_sub_dept_cds.sub_dept_nm AS SubDepartment ,
                xrf_sub_dept_cds.dept_nm AS Department ,
                xrf_sub_dept_cds.division_nm AS Division ,
                xrf_country.desc_txt AS Country ,
                sec_users.full_name AS LastModifiedBy ,
                ibnr_subdept.touch_dt AS LastModified ,
                ibnr_age_factors.age AS Age ,
                ibnr_age_factors.ibnr_qs AS IBNR_QuotaShare ,
                ibnr_age_factors.ibnr_xol AS IBNR_XOL ,
                ibnr_age_factors.ibnr_fac AS IBNR_Fac ,
                ibnr_age_factors.unpaid_qs AS Unpaid_QuotaShare ,
                ibnr_age_factors.unpaid_xol AS Unpaid_XOL ,
                ibnr_age_factors.unpaid_fac AS Unpaid_Fac ,
                ibnr_age_factors.prem_qs AS WPLag_QuotaShare ,
                ibnr_age_factors.prem_xol AS WPLag_XOL ,
                ibnr_age_factors.prem_fac AS WPLag_Fac ,
                ibnr_age_factors.earned_prem_qs AS EPLag_QuotaShare ,
                ibnr_age_factors.earned_prem_xol AS EPLag_XOL ,
                ibnr_age_factors.earned_prem_fac AS EPLag_Fac
        INTO    EDW_PREPROD.dbo.LOOKUP_TIRS_ACT_SUBDEPT_AGE
        FROM    SRC_TIRS_DB.dbo.ibnr_subdept ibnr_subdept
                INNER JOIN SRC_TIRS_DB.dbo.xrf_country xrf_country ON ibnr_subdept.country_cd = xrf_country.country_cd
                INNER JOIN SRC_TIRS_DB.dbo.xrf_sub_dept_cds xrf_sub_dept_cds ON ibnr_subdept.subdept_key = xrf_sub_dept_cds.sub_dept_key
                INNER JOIN SRC_TIRS_DB.dbo.sec_users sec_users ON ibnr_subdept.touch_id = sec_users.employee_key
                INNER JOIN SRC_TIRS_DB.dbo.ibnr_age_factors ibnr_age_factors ON ibnr_subdept.cnty_subdept_key = ibnr_age_factors.cnty_subdept_key;  
  */
  
  
-- Subdepartment Factors - ELR  
        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_TIRS_ACT_SUBDEPT_ELR' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_TIRS_ACT_SUBDEPT_ELR;  
  
  /* PTE-258 drop unused lookup tables
        SELECT  xrf_sub_dept_cds.sub_dept_nm AS SubDepartment ,
                xrf_sub_dept_cds.dept_nm AS Department ,
                xrf_sub_dept_cds.division_nm AS Division ,
                xrf_country.desc_txt AS Country ,
                sec_users.full_name AS LastModifiedBy ,
                ibnr_subdept.touch_dt AS LastModified ,
                ibnr_elr.und_yr AS UWYear ,
                ibnr_elr.elr_qs AS ELR_QuotaShare ,
                ibnr_elr.elr_xol AS ELR_XOL ,
                ibnr_elr.elr_fac AS ELR_Fac ,
                ibnr_elr.touch_dt AS ELR_TouchDate ,
                sec_users_1.full_name AS ELR_LastModified
        INTO    EDW_PREPROD.dbo.LOOKUP_TIRS_ACT_SUBDEPT_ELR
        FROM    SRC_TIRS_DB.dbo.ibnr_subdept ibnr_subdept
                INNER JOIN SRC_TIRS_DB.dbo.xrf_country xrf_country ON ibnr_subdept.country_cd = xrf_country.country_cd
                INNER JOIN SRC_TIRS_DB.dbo.xrf_sub_dept_cds xrf_sub_dept_cds ON ibnr_subdept.subdept_key = xrf_sub_dept_cds.sub_dept_key
                INNER JOIN SRC_TIRS_DB.dbo.sec_users sec_users ON ibnr_subdept.touch_id = sec_users.employee_key
                INNER JOIN SRC_TIRS_DB.dbo.ibnr_elr ibnr_elr ON ibnr_subdept.cnty_subdept_key = ibnr_elr.cnty_subdept_key
                INNER JOIN SRC_TIRS_DB.dbo.sec_users sec_users_1 ON ibnr_elr.touch_id = sec_users_1.employee_key;  
  */
  
-- Overrides  
        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_TIRS_ACT_OVERRIDES' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_TIRS_ACT_OVERRIDES;  
  
  /* PTE-258 drop unused lookup tables
        SELECT  trty_master.trty_no AS TreatyNumber ,
                trty_master.und_yr AS UWYear ,
                trty_master.trty_nm AS TreatyName ,
                sub_dept_cds.division_nm AS DivisionName ,
                sub_dept_cds.dept_nm AS DepartmentName ,
                sub_dept_cds.sub_dept_nm AS SubDepartmentName ,
                rpt_ofc.rpt_ofc_nm AS ReportingOffice ,
                sec_users_1.full_name AS LastModifiedBy ,
                ibnr_overrides.touch_dt AS LastModified ,
                ibnr_overrides.comments AS Comments ,
                ibnr_overrides.comments_dt AS CommentDate ,
                ibnr_overrides.exp_loss_cost_amt AS ExpectedLossCost ,
                ibnr_overrides.estim_lrat_pct AS ExpectedLossRatio ,
                ibnr_overrides.lrat_pct AS FixedLossRatio ,
                ibnr_overrides.ultimate_prem_amt AS UltimatePremium ,
                ibnr_overrides.over_comm_rsrv AS CommissionReserve ,
                ibnr_overrides.over_ncr_rsrv AS NoClaimsRebateReserve ,
                ibnr_overrides.over_sldg_rsrv AS SlidingScaleReserve ,
                ibnr_overrides.reinstmt_prem_amt AS ReinstatementPremium
        INTO    EDW_PREPROD.dbo.LOOKUP_TIRS_ACT_OVERRIDES
        FROM    SRC_TIRS_DB.dbo.trty_master trty_master
                LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_sub_dept_cds sub_dept_cds ON trty_master.sub_dept_key = sub_dept_cds.sub_dept_key
                LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_rpt_ofc rpt_ofc ON trty_master.rpt_ofc_cd = rpt_ofc.rpt_ofc_cd
                INNER JOIN SRC_TIRS_DB.dbo.ibnr_overrides ibnr_overrides ON trty_master.trty_key = ibnr_overrides.trty_key
                INNER JOIN SRC_TIRS_DB.dbo.sec_users sec_users_1 ON ibnr_overrides.touch_id = sec_users_1.employee_key;  
--ORDER BY trty_master.trty_no, trty_master.und_yr, ibnr_overrides.touch_dt  
  */
  
-- Reporting Pattern overrrides  
        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_TIRS_ACT_RPT_PATT_OVERRIDES' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_TIRS_ACT_RPT_PATT_OVERRIDES;  
  
  /* PTE-258 drop unused lookup tables
        SELECT  trty_master.trty_no AS TreatyNumber ,
                trty_master.und_yr AS UWYear ,
                trty_master.trty_nm AS TreatyName ,
                sub_dept_cds.division_nm AS DivisionName ,
                sub_dept_cds.dept_nm AS DepartmentName ,
                sub_dept_cds.sub_dept_nm AS SubDepartmentName ,
                rpt_ofc.rpt_ofc_nm AS ReportingOffice ,
                ibnr_fac_overrides.age ,
                ibnr_fac_overrides.ibnr_pct AS IBNR_Factor ,
                ibnr_fac_overrides.unpaid_pct AS Unpaid_Factor ,
                ibnr_fac_overrides.prem_pct AS Wriitten_Premium_Lag ,
                ibnr_fac_overrides.earned_prem_pct AS Earned_Premium_Lag ,
                sec_users_1.full_name AS Last_Modified_By ,
                ibnr_fac_overrides.touch_dt AS Last_Modified
        INTO    EDW_PREPROD.dbo.LOOKUP_TIRS_ACT_RPT_PATT_OVERRIDES
        FROM    SRC_TIRS_DB.dbo.sec_users sec_users_1
                INNER JOIN SRC_TIRS_DB.dbo.ibnr_fac_overrides ibnr_fac_overrides ON sec_users_1.employee_key = ibnr_fac_overrides.touch_id
                INNER JOIN SRC_TIRS_DB.dbo.trty_master trty_master ON ibnr_fac_overrides.trty_key = trty_master.trty_key
                LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_sub_dept_cds sub_dept_cds ON trty_master.sub_dept_key = sub_dept_cds.sub_dept_key
                LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_rpt_ofc rpt_ofc ON trty_master.rpt_ofc_cd = rpt_ofc.rpt_ofc_cd;    
  */
  
-- TIRS User rights table  
        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_TIRS_AUDIT' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_TIRS_AUDIT;  
  
  
        SELECT  users.employee_key ,
                users.unix_login ,
                users.processing_office ,
                users.full_name ,
                users.active_flag ,
                users.stamp ,
                users.sec_uw_flg ,
                users.sec_uw_type ,
                users.sec_examiner_flg ,
                users.sec_title ,
                users.developer_flg ,
                users.internet_id ,
                users.phone_no ,
                users.first_name ,
                users.last_name ,
                users.dba_access_flg ,
                users.root_access_flg ,
                privs.[module] ,
                privs.[action] ,
                privs.amount ,
                privs.stamp AS Expr1 ,
                users.employee_num ,
                ofc.rpt_ofc_nm
        INTO    EDW_PREPROD.dbo.LOOKUP_TIRS_AUDIT
        FROM    SRC_TIRS_DB.dbo.sec_users users
                LEFT OUTER JOIN --rmotiani removed TIRS reference  
                SRC_TIRS_DB.dbo.sec_privs privs ON users.employee_key = privs.employee_key
                LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_rpt_ofc ofc ON ofc.rpt_ofc_cd = users.processing_office
        ORDER BY users.employee_key ,
                users.stamp ,
                users.full_name ,
                users.unix_login;  
  
  
  
  
-- LOOKUP TIRS LOSS DESC   
-- Tom Quinn 08-Oct-2008  
---USE EDW_PREPROD  
  
  
  
        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_TIRS_LOSSDESC' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_TIRS_LOSSDESC;  
  
        SELECT DISTINCT
                TIRS_CLM_CD AS Claim_Code ,
                CONVERT(INT, TIRS_CLM_CD) AS Claim_Code_Numeric ,  
-- len(convert(varchar(8000),cn.loss_desc)) as LossDescLength,  
                CASE WHEN CONVERT(VARCHAR(8000), cn.loss_desc) IS NULL THEN ''
                     WHEN CHARINDEX(' ', CONVERT(VARCHAR(8000), cn.loss_desc),
                                    250) = 0
                     THEN SUBSTRING(CONVERT(VARCHAR(8000), cn.loss_desc), 1,
                                    LEN(CONVERT(VARCHAR(8000), cn.loss_desc)))
                     ELSE SUBSTRING(CONVERT(VARCHAR(8000), cn.loss_desc), 1,
                                    CHARINDEX(' ',
                                              CONVERT(VARCHAR(8000), cn.loss_desc),
                                              250))
                END AS DescLine1 ,
                CASE WHEN LEN(CONVERT(VARCHAR(8000), cn.loss_desc)) > 250
                     THEN SUBSTRING(CONVERT(VARCHAR(8000), cn.loss_desc),
                                    CHARINDEX(' ',
                                              CONVERT(VARCHAR(8000), cn.loss_desc),
                                              251),
                                    CHARINDEX(' ',
                                              CONVERT(VARCHAR(8000), cn.loss_desc),
                                              250))
                     ELSE ''
                END AS DescLine2 ,
                CASE WHEN LEN(CONVERT(VARCHAR(8000), cn.loss_desc)) > 500
                     THEN SUBSTRING(CONVERT(VARCHAR(8000), cn.loss_desc),
                                    CHARINDEX(' ',
                                              CONVERT(VARCHAR(8000), cn.loss_desc),
                                              501),
                                    CHARINDEX(' ',
                                              CONVERT(VARCHAR(8000), cn.loss_desc),
                                              251))
                     ELSE ''
                END AS DescLine3 ,
                CASE WHEN LEN(CONVERT(VARCHAR(8000), cn.loss_desc)) > 750
                     THEN SUBSTRING(CONVERT(VARCHAR(8000), cn.loss_desc),
                                    CHARINDEX(' ',
                                              CONVERT(VARCHAR(8000), cn.loss_desc),
                                              751),
                                    CHARINDEX(' ',
                                              CONVERT(VARCHAR(8000), cn.loss_desc),
                                              501))
                     ELSE ''
                END AS DescLine4 ,
                CASE WHEN LEN(CONVERT(VARCHAR(8000), cn.loss_desc)) > 1000
                     THEN SUBSTRING(CONVERT(VARCHAR(8000), cn.loss_desc),
                                    CHARINDEX(' ',
                                              CONVERT(VARCHAR(8000), cn.loss_desc),
                                              1001),
                                    CHARINDEX(' ',
                                              CONVERT(VARCHAR(8000), cn.loss_desc),
                                              751))
                     ELSE ''
                END AS DescLine5 ,
                CASE WHEN LEN(CONVERT(VARCHAR(8000), cn.loss_desc)) > 1250
                     THEN SUBSTRING(CONVERT(VARCHAR(8000), cn.loss_desc),
                                    CHARINDEX(' ',
                                              CONVERT(VARCHAR(8000), cn.loss_desc),
                                              1251),
                                    CHARINDEX(' ',
                                              CONVERT(VARCHAR(8000), cn.loss_desc),
                                              1001))
                     ELSE ''
                END AS DescLine6 ,
                CASE WHEN LEN(CONVERT(VARCHAR(8000), cn.loss_desc)) > 1500
                     THEN SUBSTRING(CONVERT(VARCHAR(8000), cn.loss_desc),
                                    CHARINDEX(' ',
                                              CONVERT(VARCHAR(8000), cn.loss_desc),
                                              1501),
                                    CHARINDEX(' ',
                                              CONVERT(VARCHAR(8000), cn.loss_desc),
                                              1251))
                     ELSE ''
                END AS DescLine7 ,
                CASE WHEN LEN(CONVERT(VARCHAR(8000), cn.loss_desc)) > 1750
                     THEN SUBSTRING(CONVERT(VARCHAR(8000), cn.loss_desc),
                                    CHARINDEX(' ',
                                              CONVERT(VARCHAR(8000), cn.loss_desc),
                                              1751),
                                    CHARINDEX(' ',
                                              CONVERT(VARCHAR(8000), cn.loss_desc),
                                              1501))
                     ELSE ''
                END AS DescLine8
        INTO    EDW_PREPROD.dbo.LOOKUP_TIRS_LOSSDESC
        FROM    EDW_PREPROD.dbo.MAP_TIRS_CLM clm
                INNER JOIN SRC_TIRS_DB.dbo.claim_notes cn ON cn.clm_key = clm.TIRS_CLM_CD -- Tom Quinn 2013/03/26
        WHERE   1 = 1
                AND ISNUMERIC(TIRS_CLM_CD) = 1 ---added by rmotiani 02/09/2011 to prevent OB codes  
                AND clm.TIRS_CLM_CD <> 'Not classified at this level'
                AND clm.END_DATE = '12/31/9999';  
  
  
        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_TIRS_REPORT_OFFICE' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_TIRS_REPORT_OFFICE;  
  
        SELECT  LTRIM(RTRIM(rpt_ofc_nm)) COLLATE Latin1_General_CI_AI AS ReportingOfficeName ,
                LTRIM(RTRIM(rpt_ofc_cd)) COLLATE Latin1_General_CI_AI AS ReportingOfficeCode ,
                trty_or_fac_flg COLLATE Latin1_General_CI_AI AS TreatyFACFlag ,
                rpt_ofc_addr COLLATE Latin1_General_CI_AI AS ReportingOfficeAddress ,
                rpt_ofc_city AS ReportingOfficeCity ,
                rpt_ofc_zip AS ReportingOfficeZip ,
                rpt_ofc_country AS ReportingOfficeCountry ,
                rpt_ofc_phone_no AS ReportingOfficePhone ,
                rpt_ofc_fax_no AS ReportingOfficeFax
        INTO    EDW_PREPROD.dbo.LOOKUP_TIRS_REPORT_OFFICE
        FROM    SRC_TIRS_DB.dbo.xrf_rpt_ofc;---rmotiani remeoved reference to TIRS  
  
  
        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_TIRS_CLAIM_COUNTS' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_TIRS_CLAIM_COUNTS;  
  
-- lookup tirs claim counts based upon status  
        SELECT   
DISTINCT        CONVERT(FLOAT, TIRS_CLM_CD) AS TIRS_CLM_CD_FLOAT ,
                [START_DATE] ,
                [END_DATE] ,
                CONVERT(VARCHAR(4), YEAR(START_DATE)) + '/' + REPLICATE('0',
                                                              2
                                                              - LEN(MONTH(START_DATE)))
                + CONVERT(VARCHAR(2), MONTH(START_DATE)) AS START_PERIOD ,
                CONVERT(VARCHAR(4), YEAR(END_DATE)) + '/' + REPLICATE('0',
                                                              2
                                                              - LEN(MONTH(END_DATE)))
                + CONVERT(VARCHAR(2), MONTH(END_DATE)) AS END_PERIOD ,
                [TIRS_CLM_CD]  
      --,[TIRS_CLM_STATUS_CD_NAME]  
                ,
                TIRS_CLM_STATUS_CD_NAME AS tirs_clm_status_name ,
                [TIRS_CLM_STATUS_CD]
        INTO    [EDW_PREPROD].[dbo].LOOKUP_TIRS_CLAIM_COUNTS
        FROM    [EDW_PREPROD].[dbo].[MAP_TIRS_CLM]
        WHERE   TIRS_CLM_CD NOT IN ( 'Not classified at this level', '-9999' )
                AND ISNUMERIC(TIRS_CLM_CD) = 1; ---added by rmotiani 02/09/2011 to prevent OB codes  

-- tirs doc checks david glover 28-May-2010 tq  
        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_TIRS_DOC_CHECK' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_TIRS_DOC_CHECK;  

 /* PTE-258 drop unused lookup tables
        SELECT  doc_key ,
                invoice_no ,
                acct_from_dt ,
                acct_to_dt ,
                due_dt ,
                receive_dt ,
                doc_type_cd ,
                reg_dt
        INTO    EDW_PREPROD.dbo.LOOKUP_TIRS_DOC_CHECK
        FROM    SRC_TIRS_DB.dbo.acct_doc
        WHERE   ( acct_to_dt > '01/01/2020' )
                OR ( acct_from_dt > '01/01/2020' )
                OR ( due_dt > '01/01/2020' );   
*/  
  
/*****************************************  
 Added by tq 11-05-2010  
 Table required for TIRS Cats  
   
*****************************************/  
  
        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_TIRS_CATS' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_TIRS_CATS;  
  
        SELECT  cat_key AS CLM_CAT_CD ,
                cat_nm AS CLM_CAT_NM ,
                cat_desc AS CLM_CAT_DESC ,
                cat_iso_cd AS CLM_CAT_ISO_CD ,
                cat_lunco_cd AS CLM_CAT_LUNCO_CD ,
                cat_yr AS CLM_CAT_YR ,
                cat_from_dt AS CLM_CAT_FROM_DT ,
                cat_to_dt AS CLM_CAT_TO_DT
        INTO    EDW_PREPROD.dbo.LOOKUP_TIRS_CATS
        FROM    SRC_TIRS_DB.dbo.xrf_cat;  
   
/*****************************************  
 Added by tq 11-07-2010  
 Table required for TIRS LOBs and ASLOBs  
   
*****************************************/  
  
        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_TIRS_SECTION_LOBS' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_TIRS_SECTION_LOBS;  

        SELECT  CONTRACT_NBR ,
                CNTRCT_SEC_NBR
        INTO    #temp_mcc
        FROM    EDW_PREPROD.dbo.MAP_CONTRACT mc
                INNER JOIN EDW_PREPROD.dbo.ATT_CNTRCT_SEC sec ON mc.CNTRCT_SEC = sec.BE_ID
                                                              AND mc.END_DATE = '12/31/9999'
                                                              AND sec.END_DATE = '12/31/9999'
                                                              AND CNTRCT_SEC_NBR <> 'Not classified at this level';

        SELECT  mcc.CONTRACT_NBR ,
                mcc.CNTRCT_SEC_NBR ,
                lob.lob_cd AS LOB_CD ,
                lob.desc_txt AS LOB_NM ,
                aslob.annl_stmt_ln AS ASLOB_CD ,
                aslob.desc_txt AS ASLOB_NM
        INTO    EDW_PREPROD.dbo.LOOKUP_TIRS_SECTION_LOBS
        FROM    SRC_TIRS_DB.dbo.trty_lob tl
                INNER JOIN SRC_TIRS_DB.dbo.trty_master tm ON tl.trty_key = tm.trty_key
                INNER JOIN SRC_TIRS_DB.dbo.trty_section ts ON ts.section_key = tl.section_key
                                                              AND ts.trty_key = tl.trty_key
                INNER JOIN SRC_TIRS_DB.dbo.xrf_lob_cds lob ON lob.lob_cd = tl.lob_cd
                INNER JOIN SRC_TIRS_DB.dbo.xrf_annl_stmt_line aslob ON lob.annl_stmt_key = aslob.annl_stmt_key
                INNER JOIN #temp_mcc mcc ON mcc.CNTRCT_SEC_NBR COLLATE DATABASE_DEFAULT = LTRIM(RTRIM(tm.trty_no))
                                            + LTRIM(RTRIM(tm.und_yr))
                                            + CONVERT(VARCHAR(2), ts.section_no);  

   
        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_TIRS_ACCT_LOBS' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_TIRS_ACCT_LOBS;  

        SELECT  LTRIM(RTRIM(CONVERT(VARCHAR(10), trty_no)))
                + LTRIM(RTRIM(CONVERT(VARCHAR(10), underwriting_year))) COLLATE Latin1_General_CI_AI AS CONTRACT_NBR ,
                doc_no ,
                lob
        INTO    EDW_PREPROD.dbo.LOOKUP_TIRS_ACCT_LOBS
        FROM    SRC_TIRS_DB.dbo.EDW_ACCTS_MasterView;  

        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_TIRS_ACCT_UEPR_LOB' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_TIRS_ACCT_UEPR_LOB;  

        SELECT  LTRIM(RTRIM(CONVERT(VARCHAR(10), mv.trty_no)))
                + LTRIM(RTRIM(CONVERT(VARCHAR(10), mv.underwriting_year))) COLLATE Latin1_General_CI_AI AS CONTRACT_NBR ,
                mc.rpt_ofc_nm ,
                unearned_prem AS UEPR_ORIG ,
                dac_assets AS DAC_ORIG ,
                unearned_prem_usd AS UEPR_USD ,
                dac_assets_usd AS DAC_USD ,
                lob COLLATE Latin1_General_CI_AI AS LOB ,
                doc_no AS DOCUMENT_NBR ,
                CONVERT(DATETIME, acct_to_dt) AS ACCT_TO_DATE ,
                CONVERT(DATETIME, reg_dt) AS REG_DATE ,
                mv.orig_curr_cd AS ORIG_CURR_CD ,
                ISNULL(rs.solvency_II_regulatory_key, '9999') AS solvency_II_regulatory_key
        INTO    EDW_PREPROD.dbo.LOOKUP_TIRS_ACCT_UEPR_LOB
        FROM    SRC_TIRS_DB.dbo.EDW_ACCTS_MasterView mv
                INNER JOIN SRC_TIRS_DB.dbo.EDW_UW_01General mc ON mc.trty_key = mv.trty_key
                LEFT OUTER JOIN EDW_PREPROD.WHSUSR.RS_RI_ACCT rs ON rs.DOCUMENT_NUMBER = CONVERT(VARCHAR(25), mv.doc_no)
                                                              AND lob = rs.LOB_NAME COLLATE DATABASE_DEFAULT
        WHERE   ( unearned_prem + dac_assets + unearned_prem_usd
                  + dac_assets_usd ) <> 0;  
  
/*****************************************  
 Added by tq 11-29-2010  
 Table required for TIRS Security  
   
*****************************************/  
        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_TIRS_USERS' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_TIRS_USERS;  
  
        SELECT  CONVERT(VARCHAR(50), employee_key) COLLATE Latin1_General_CI_AI AS TIRS_EMP_KEY ,
                full_name AS FULL_NM ,
                active_flag AS ACTIVE_FLG
        INTO    EDW_PREPROD.dbo.LOOKUP_TIRS_USERS
        FROM    SRC_TIRS_DB.dbo.sec_users;  
  
/*****************************************  
 Added by tq 09-07-2011 
 Table required for T9 Code Mappings
   
*****************************************/  
-- delete existing mappings except uncoded
        DELETE  FROM EDW_PREPROD.dbo.LOOKUP_TIRS_T9_CODES
        WHERE   SUB_DEPT_CD <> '-9999';
  
  -- insert new values
        INSERT  INTO EDW_PREPROD.dbo.LOOKUP_TIRS_T9_CODES
                SELECT DISTINCT
                        CONVERT(VARCHAR(255), [sub_dept_key]) AS SUB_DEPT_CD ,
                        [pro_cas_flg] AS T9_CODE
                FROM    [SRC_TIRS_DB].[dbo].[xrf_sub_dept_cds];

/*****************************************  
 Added by tq 11-Apr-2012
 Tables required for 
 Treaty Reinsurance Analysis Report    
*****************************************/ 
/*
        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_TIRS_RAS_BASE' )
            DROP TABLE  edw_preprod.dbo.LOOKUP_TIRS_RAS_BASE

        SELECT  mc.RPT_OFF_NAME ,
                mc.CONTRACT_NBR ,
                LEFT(mc.CONTRACT_NBR, 5) AS TREATY_NBR ,
                ACCT_TO_DT.K2PERIOD_OF_TIME AS acct_to_dt ,
                MAX(ACCT_TO_DT.K2PERIOD_OF_TIME_1) AS maxacctto ,
                mc.CLMS_PROCSS_CLM_DEPT ,
                REG_DT.K2PERIOD_OF_TIME AS reg_date ,
                REG_DT_ADJUSTED.K2PERIOD_OF_TIME AS adjusted_reg_date ,
                doctype.TIRS_ACCT_DOC_TYP_NAME AS doc_type ,
                curr.TIRS_ORIG_CURR_NAME ,
                curr.TIRS_ORIG_CURR_CD ,
                rs.LOB_NAME ,
                MAX(mc.PRO_RATA_XOL_NAME) AS ProRata ,
                SUM(rs.UNERND_PREM) AS uepr ,
                SUM(rs.DAC_ASST) AS dac ,
                SUM(rs.OS_LOSS) AS os_loss ,
                SUM(rs.OS_LOSS_EXP) AS os_loss_exp ,
                mc.UNDERWRITING_YEAR ,
                mc.INCEPT_DT ,
                mc.EXP_DT ,
                mc.EFF_DT ,
                mc.DIV_NAME ,
                mc.DEPT_NAME ,
                mc.CEDNG_COMPANY_NAME ,
                mc.CONTRACT_NAME ,
                mc.CEDING_COUNTRY ,
                mc.EXPOS_TERR_NAME ,
                sif_oif_icp.ICPFlag ,
                sif_oif_icp.SIF_OIF ,
                llom.T2Code AS FINANCIAL_LOB ,
                ISNULL(t9.T9_CODE, 'N/A') AS T9_CODE ,
-- tq jul-26-2013
                ISNULL(uwcurr.base_curr_cd, 'N/A') AS ORIG_CURR_CD_UW ,
                ISNULL(uwcurr.base_curr_nm, 'N/A') AS ORIG_CURR_NAME_UW ,
-- tq 21-may-2012
                SUM(rs.LOSS_PAID) AS LOSS_PAID ,
                SUM(rs.LOSS_PAID_USD) AS LOSS_PAID_USD ,
                SUM(rs.LOSS_EXP_PAID) AS LOSS_EXP_PAID ,
                SUM(rs.LOSS_EXP_PAID_USD) AS LOSS_EXP_PAID_USD ,
-- tq aug-14-2012
                SUM(rs.OS_LOSS_USD) AS os_loss_usd ,
                SUM(rs.OS_LOSS_EXP_USD) AS os_loss_exp_usd ,
-- tq nov-15-2012
                SUM(rs.TIRS_LAE) AS LAE ,
                SUM(rs.TIRS_LAE_USD) AS LAE_USD ,
                SUM(rs.WRTN_PREM) AS WRTN_PREM ,
                SUM(rs.WRTN_PREM_USD) AS WRTN_PREM_USD ,
                SUM(rs.COMM) AS COMM ,
                SUM(rs.COMM_USD) AS COMM_USD ,
-- tq jan-10-2013
                mc.TIRS_UW_ASSM_CEDED_NAME ,
                mc.TIRS_UW_ASSM_CEDED_CD ,
--MG SEP-12-2013
                SUM(RS.CASH_LOSS_ADV_AMT) AS CASH_LOSS_ADV_AMT ,
                SUM(RS.CASH_LOSS_ADV_AMT_USD) AS CASH_LOSS_ADV_AMT_USD ,
                SUM(RS.CASH_LOSS_REFUND) AS CASH_LOSS_REFUND ,
                SUM(RS.CASH_LOSS_REFUND_USD) AS CASH_LOSS_REFUND_USD
        INTO    edw_preprod.dbo.LOOKUP_TIRS_RAS_BASE
        FROM    EDW_PREPROD.WHSUSR.RS_RI_Acct rs
                LEFT JOIN EDW_PREPROD.dbo.MAP_TIME REG_DT_ADJUSTED ON REG_DT_ADJUSTED.BE_ID = rs.ADJUSTED_TIRS_ACCT_RGTN_DAY__OID ,
                EDW_PREPROD.dbo.MAP_CONTRACT mc ,
                EDW_PREPROD.dbo.ATT_CNTRCT_SEC mcs ,
                EDW_PREPROD.dbo.MAP_TIME ACCT_TO_DT ,
                EDW_PREPROD.dbo.MAP_TIME REG_DT ,
                EDW_PREPROD.dbo.MAP_TIRS_ACCT_DOC_TYP doctype ,
                EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR curr ,
                ( SELECT DISTINCT
                            LTRIM(RTRIM(trty_no)) + LTRIM(RTRIM(und_yr)) COLLATE database_default AS ContractNumber ,
                            ISNULL(CONVERT(VARCHAR(10), icp_ceded_flg),
                                   'Uncoded') AS ICPFlag ,
                            ISNULL(CONVERT(VARCHAR(10), offshore_onshore_cd),
                                   'Uncoded') AS SIF_OIF
                  FROM      SRC_TIRS_DB.dbo.trty_master
                ) sif_oif_icp ,
                ( SELECT    *
                  FROM      EDW_PREPROD.dbo.LOOKUP_TIRS_T9_CODES
                ) t9 ,
-- tq jul-26-2013
                ( SELECT DISTINCT
                            CONVERT(VARCHAR(10), trty_no)
                            + CONVERT(VARCHAR(10), und_yr) AS CONTRACT_NBR ,
                            base_curr_cd ,
                            cn.curr_nm base_curr_nm
                  FROM      SRC_TIRS_DB.dbo.trty_master tm
                            INNER JOIN SRC_TIRS_DB.dbo.xrf_curr_names cn ON cn.curr_cd = tm.base_curr_cd
                ) uwcurr ,
                EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY llom
        WHERE   mc.START_DATE <= GETDATE()
                AND mc.END_DATE > GETDATE()
                AND mcs.START_DATE <= GETDATE()
                AND mcs.END_DATE > GETDATE()
                AND mcs.BE_ID = mc.CNTRCT_SEC
                AND rs.CONTRACT_OID = mc.BE_ID
                AND curr.BE_ID = rs.TIRS_ORIG_TIRS_ORIG_CURR_
                AND rs.TIRS_ACCT_DOC_TYP_OID = doctype.BE_ID
                AND REG_DT.BE_ID = rs.TIRS_ACCT_RGTN_DAY__OID
                AND ACCT_TO_DT.BE_ID = rs.TIRS_ACCT_ACCT_TO_DAY__OI
                AND sif_oif_icp.ContractNumber = mc.CONTRACT_NBR
                AND t9.SUB_DEPT_CD COLLATE DATABASE_DEFAULT = mc.SUB_DEPT_CD
                AND uwcurr.CONTRACT_NBR = mc.CONTRACT_NBR COLLATE DATABASE_DEFAULT
                AND llom.PolicyNumber COLLATE DATABASE_DEFAULT = mc.CONTRACT_NBR
                AND CONVERT(NVARCHAR(30), llom.ReportingPeriodNumeric) = REPLACE(REG_DT.MONTH_CODE,
                                                              'M', '')
                AND mc.PLCY_SRC = 'TIRS'
        GROUP BY mc.CONTRACT_NBR ,
                ACCT_TO_DT.K2PERIOD_OF_TIME ,
                mc.CLMS_PROCSS_CLM_DEPT ,
                REG_DT.K2PERIOD_OF_TIME ,
                REG_DT_ADJUSTED.K2PERIOD_OF_TIME ,
                doctype.TIRS_ACCT_DOC_TYP_NAME ,
                curr.TIRS_ORIG_CURR_NAME ,
                mc.RPT_OFF_NAME ,
                curr.TIRS_ORIG_CURR_CD ,
                rs.LOB_NAME ,
                mc.UNDERWRITING_YEAR ,
                mc.INCEPT_DT ,
                mc.EXP_DT ,
                mc.EFF_DT ,
                mc.DIV_NAME ,
                mc.DEPT_NAME ,
                mc.CEDNG_COMPANY_NAME ,
                mc.CONTRACT_NAME ,
                mc.CEDING_COUNTRY ,
                mc.EXPOS_TERR_NAME ,
                sif_oif_icp.ICPFlag ,
                sif_oif_icp.SIF_OIF ,
                mc.FINANCIAL_LOB ,
                t9.T9_CODE ,
                ISNULL(uwcurr.base_curr_cd, 'N/A') ,
                ISNULL(uwcurr.base_curr_nm, 'N/A') ,
                mc.TIRS_UW_ASSM_CEDED_NAME ,
                mc.TIRS_UW_ASSM_CEDED_CD ,
                llom.T2Code

-- clms
        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_TIRS_RAS_BASE_CLM' )
            DROP TABLE edw_preprod.dbo.LOOKUP_TIRS_RAS_BASE_CLM

        SELECT  mcc.CONTRACT_NBR ,
                SUBSTRING(mcc.CONTRACT_NBR, 1, 5) AS TREATY_NUMBER ,
                clm.TIRS_CLM_TYP_NAME ,
                mcc.RPT_OFF_NAME ,
                mcc.CLMS_PROCSS_CLM_DEPT ,
                clmcurr.TIRS_ORIG_CURR_NAME ,
                clmcurr.TIRS_ORIG_CURR_CD ,
                clm.TIRS_LOB_NAME ,
                clm.US_EXCH_RATE ,
                MIN(clm.US_EXCH_RATE) AS MIN_US_EXCH_RATE ,
                SUM(rsc.CLAIM_TOTAL_PA_1) AS CLAIM_TOTAL_PAID_ORIG ,
                SUM(rsc.CLAIM_TOTAL_PAID) AS CLAIM_TOTAL_PAID ,
                SUM(rsc.CHNG_AC_R_1) AS CHNG_AC_RES_ORIG ,
                SUM(rsc.CHNG_AC_RES) AS CHNG_AC_RES ,
                SUM(rsc.CHNG_L_1) AS CHNG_LAE_ORIG ,
                SUM(rsc.CHNG_LAE) AS CHNG_LAE ,
                SUM(rsc.CHNG_R_1) AS CHNG_RES_ORIG ,
                SUM(rsc.CHNG_RES) AS CHNG_RES ,
                rd.K2PERIOD_OF_TIME AS RegDate ,
                SUM(rsc.CHG_TOTAL_INCURR_1) AS CHANGE_IN_TOTAL_INCURRED_ORIG ,
                SUM(rsc.CHANGE_IN_TOTAL_INCURRED) AS CHANGE_IN_TOTAL_INCURRED ,
                SUM(rsc.EXPNS_A_1) AS EXPENSE_AMT_ORIG ,
                SUM(rsc.EXPNS_AMT) AS EXPENSE_AMT ,
                ISNULL(aslob.annl_stmt_ln, 'Uncoded') COLLATE Latin1_General_CI_AI AS ASLOB ,
                ISNULL(aslob.aslob_text, 'Uncoded') AS ASLOB_TEXT ,
                DOL.K2PERIOD_OF_TIME AS LOSS_DATE
        INTO    edw_preprod.dbo.LOOKUP_TIRS_RAS_BASE_CLM
        FROM    EDW_PREPROD.dbo.MAP_CONTRACT mcc ,
                EDW_PREPROD.dbo.ATT_CNTRCT_SEC mcsc ,
                EDW_PREPROD.dbo.MAP_TIRS_CLM clm ,
                EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR clmcurr ,
                EDW_PREPROD.WHSUSR.RS_RI_Claims rsc ,
                EDW_PREPROD.dbo.MAP_TIME rd ,
                ( SELECT DISTINCT
                            ab.pr_cls_cd ,
                            lob.desc_txt AS lob_text ,
                            aslob.annl_stmt_ln ,
                            aslob.desc_txt AS aslob_text
                  FROM      SRC_TIRS_DB.dbo.acct_byline ab
                            INNER JOIN SRC_TIRS_DB.dbo.acct_doc ad ON ad.doc_key = ab.doc_key
                            INNER JOIN SRC_TIRS_DB.dbo.xrf_lob_cds lob ON lob.lob_cd = ab.pr_cls_cd
                            INNER JOIN SRC_TIRS_DB.dbo.xrf_annl_stmt_line aslob ON lob.annl_stmt_key = aslob.annl_stmt_key
                ) aslob ,
                EDW_PREPROD.dbo.MAP_TIME DOL
        WHERE   mcc.END_DATE = '12/31/9999'
                AND mcsc.END_DATE = '12/31/9999'
                AND mcsc.BE_ID = mcc.CNTRCT_SEC
                AND clm.END_DATE = '12/31/9999'
                AND clm.TIRS_CLM_TYP_NAME NOT  IN ( 'Informational Only',
                                                    'Sub Claim' )
                AND mcc.PLCY_SRC = 'TIRS'
                AND mcc.CLMS_PROCSS_CLM_DEPT = 'Y'
                AND mcsc.BE_ID = rsc.CNTRCT_SEC_OID
                AND clm.BE_ID = rsc.CLM_TXN_OID
                AND clmcurr.BE_ID = rsc.TIRS_ORIG_CURR_OID
                AND rsc.TIRS_CLM_REGT_DT_DAY__OID = rd.BE_ID
                AND rsc.TIRS_CLM_LOSS_DT_DAY__OID = DOL.BE_ID
                AND aslob.lob_text = clm.TIRS_LOB_NAME COLLATE database_default
        GROUP BY mcc.CONTRACT_NBR ,
                clm.TIRS_CLM_TYP_NAME ,
                mcc.RPT_OFF_NAME ,
                clm.US_EXCH_RATE ,
                mcc.CLMS_PROCSS_CLM_DEPT ,
                clmcurr.TIRS_ORIG_CURR_NAME ,
                clmcurr.TIRS_ORIG_CURR_CD ,
                clm.TIRS_LOB_NAME ,
                rd.K2PERIOD_OF_TIME ,
                annl_stmt_ln ,
                aslob.aslob_text ,
                DOL.K2PERIOD_OF_TIME 
*/

        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_TIRS_CLAIMS_XREFS' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_TIRS_CLAIMS_XREFS;

        SELECT DISTINCT
                cc.clm_key ,
                xf.clm_group_key ,
                COUNT(DISTINCT CONVERT(VARCHAR(30), xf1.clm_key)) AS countxrefs ,
                mtc.TIRS_CLM_NAME
        INTO    EDW_PREPROD.dbo.LOOKUP_TIRS_CLAIMS_XREFS
        FROM    SRC_TIRS_DB.dbo.claim cc
                LEFT OUTER JOIN SRC_TIRS_DB.dbo.claim_xrefs xf ON xf.clm_key = cc.clm_key
                LEFT OUTER JOIN SRC_TIRS_DB.dbo.claim_xrefs xf1 ON xf.clm_group_key = xf1.clm_group_key
                INNER JOIN EDW_PREPROD.dbo.MAP_TIRS_CLM mtc ON mtc.TIRS_CLM_CD = cc.clm_key
                                                              AND mtc.TIRS_CLM_CD <> 'Not classified at this level'
                                                              AND mtc.TIRS_CLM_CD NOT LIKE 'LCL%'
        WHERE   1 = 1
                AND xf.clm_group_key IS NOT NULL
        GROUP BY cc.clm_key ,
                xf.clm_group_key ,
                mtc.TIRS_CLM_NAME
        ORDER BY 1;


        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_TIRS_PREMIUM_ASLOBS' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_TIRS_PREMIUM_ASLOBS;

 /* PTE-258 drop unused lookup tables
        SELECT DISTINCT
                ab.pr_cls_cd ,
                lob.desc_txt AS lob_text ,
                aslob.annl_stmt_ln ,
                aslob.desc_txt AS aslob_text
        INTO    #temp_aslob
        FROM    SRC_TIRS_DB.dbo.acct_byline ab
                INNER JOIN SRC_TIRS_DB.dbo.acct_doc ad ON ad.doc_key = ab.doc_key
                INNER JOIN SRC_TIRS_DB.dbo.xrf_lob_cds lob ON lob.lob_cd = ab.pr_cls_cd
                INNER JOIN SRC_TIRS_DB.dbo.xrf_annl_stmt_line aslob ON lob.annl_stmt_key = aslob.annl_stmt_key;

        SELECT  mc.CONTRACT_NBR ,
                mc.RPT_OFF_NAME ,
                rs.LOB_NAME ,
                MAP_REGT_DT.K2PERIOD_OF_TIME AS REG_DT ,
                curr.TIRS_ORIG_CURR_NAME AS ORIG_CURR_NAME ,
                curr.TIRS_ORIG_CURR_CD ,
                SUM(rs.WRTN_PREM) AS WRTN_PREM ,
                SUM(rs.WRTN_PREM_USD) AS WRTN_PREM_USD ,
                SUM(rs.TIRS_ACCT_BRKRG) AS TIRS_ACCT_BRKRG ,
                SUM(rs.TIRS_ACCT_BRKRG_USD) AS TIRS_ACCT_BRKRG_USD ,
                SUM(rs.COMM) AS COMM ,
                SUM(rs.COMM_USD) AS COMM_USD ,
                ISNULL(aslob.annl_stmt_ln, 'Uncoded') COLLATE Latin1_General_CI_AI AS ASLOB ,
                ISNULL(aslob.aslob_text, 'Uncoded') AS ASLOB_TEXT ,
                doctype.TIRS_ACCT_DOC_TYP_CD AS DOC_TYPE ,
                doctype.TIRS_ACCT_DOC_TYP_NAME AS DOC_TYPE_TEXT ,
                SUM(rs.LOSS_PAID) AS LOSS_PAID ,
                SUM(rs.LOSS_PAID_USD) AS LOSS_PAID_USD ,
                SUM(rs.OS_LOSS) AS OS_LOSS ,
                SUM(rs.OS_LOSS_USD) AS OS_LOSS_USD ,
                SUM(rs.OS_LOSS_EXP) AS OS_LOSS_EXP ,
                SUM(rs.OS_LOSS_EXP_USD) AS OS_LOSS_EXP_USD ,
                SUM(rs.UNERND_PREM) AS UNERND_PREM ,
                SUM(rs.UNERND_PREM_USD) AS UNERND_PREM_USD ,
                SUM(rs.DAC_ASST) AS DAC_ASST ,
                SUM(rs.DAC_ASST_USD) AS DAC_ASST_USD ,
                MAP_ACCT_TO_DT.K2PERIOD_OF_TIME AS ACCT_TO_DT ,
                SUM(rs.TIRS_LAE) AS TIRS_LAE ,
                SUM(rs.TIRS_LAE_USD) AS TIRS_LAE_USD ,
                SUM(rs.CASH_LOSS_ADV_AMT) AS CASH_LOSS_ADV_AMT ,
                SUM(rs.CASH_LOSS_ADV_AMT_USD) AS CASH_LOSS_ADV_AMT_USD ,
                SUM(rs.CASH_LOSS_REFUND) AS CASH_LOSS_REFUND ,
                SUM(rs.CASH_LOSS_REFUND_USD) AS CASH_LOSS_REFUND_USD ,
-- tq jan-10-2013
                mc.TIRS_UW_ASSM_CEDED_NAME ,
                mc.TIRS_UW_ASSM_CEDED_CD
        INTO    EDW_PREPROD.dbo.LOOKUP_TIRS_PREMIUM_ASLOBS
        FROM    EDW_PREPROD.dbo.MAP_CONTRACT mc
                INNER JOIN EDW_PREPROD.dbo.ATT_CNTRCT_SEC cs ON cs.BE_ID = mc.CNTRCT_SEC
                                                              AND cs.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.WHSUSR.RS_RI_ACCT rs ON rs.CONTRACT_OID = mc.BE_ID
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME MAP_REGT_DT ON MAP_REGT_DT.BE_ID = rs.TIRS_ACCT_RGTN_DAY__OID
                INNER JOIN EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR curr ON curr.BE_ID = rs.TIRS_ORIG_TIRS_ORIG_CURR_
                INNER JOIN EDW_PREPROD.dbo.MAP_TIRS_ACCT_DOC_TYP doctype ON doctype.BE_ID = rs.TIRS_ACCT_DOC_TYP_OID
                                                              AND doctype.END_DATE = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.MAP_TIME MAP_ACCT_TO_DT ON MAP_ACCT_TO_DT.BE_ID = rs.TIRS_ACCT_ACCT_TO_DAY__OI
                LEFT OUTER JOIN #temp_aslob aslob ON aslob.lob_text = rs.LOB_NAME COLLATE DATABASE_DEFAULT
        WHERE   mc.END_DATE = '12/31/9999'
        GROUP BY mc.CONTRACT_NBR ,
                mc.RPT_OFF_NAME ,
                rs.LOB_NAME ,
                MAP_REGT_DT.K2PERIOD_OF_TIME ,
                curr.TIRS_ORIG_CURR_NAME ,
                curr.TIRS_ORIG_CURR_CD ,
                aslob.annl_stmt_ln ,
                aslob.aslob_text ,
                doctype.TIRS_ACCT_DOC_TYP_CD ,
                doctype.TIRS_ACCT_DOC_TYP_NAME ,
                MAP_ACCT_TO_DT.K2PERIOD_OF_TIME ,
                mc.TIRS_UW_ASSM_CEDED_NAME ,
                mc.TIRS_UW_ASSM_CEDED_CD;
*/


/* additional original and USD value tables for estimates, limits and retentions */
-- Estimated premiums
        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'dash_TIRS_EstimatedPremium' )
            DROP TABLE EDW_Staging.dbo.dash_TIRS_EstimatedPremium;

 /* PTE-258 drop unused lookup tables
        SELECT  CONVERT(VARCHAR(20), tm.[trty_no])
                + CONVERT(VARCHAR(20), tm.[und_yr]) AS contract_nbr ,
                curr.curr_iso_cd ,
                curr.curr_nm ,
                MAX(estim_prem_amt) AS estim_prem_amt_orig ,
                MAX(estim_prem_amt) * ( actual_sign_pct / 100 ) AS estim_prem_amt_orig_aw ,
                MAX(estim_prem_amt) * cc.xch_rt AS estim_prem_amt_usd ,
                MAX(estim_prem_amt) * ( actual_sign_pct / 100 ) * cc.xch_rt AS estim_prem_amt_usd_aw
        INTO    EDW_Staging.dbo.dash_TIRS_EstimatedPremium
        FROM    SRC_TIRS_DB.dbo.trty_premium prm
                INNER JOIN SRC_TIRS_DB.dbo.xrf_curr_names curr ON prm.curr_cd = curr.curr_cd
                INNER JOIN SRC_TIRS_DB.dbo.trty_master tm ON tm.trty_key = prm.trty_key
                INNER JOIN SRC_TIRS_DB.dbo.xrf_curr_cds cc ON cc.curr_cd = prm.curr_cd
                                                              AND latest_rates_flg = 'Y'
        GROUP BY tm.[trty_no] ,
                tm.[und_yr] ,
                curr.curr_iso_cd ,
                curr.curr_nm ,
                tm.actual_sign_pct ,
                cc.xch_rt;
*/

-- Retention and Limit
        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'dash_TIRS_RetentionLimit' )
            DROP TABLE EDW_Staging.dbo.dash_TIRS_RetentionLimit;

/* PTE-258 drop unused lookup tables
        SELECT  CONVERT(VARCHAR(20), tm.[trty_no])
                + CONVERT(VARCHAR(20), tm.[und_yr]) AS contract_nbr ,
                curr.curr_iso_cd ,
                curr.curr_nm ,
                MAX(retention_amt) AS retention_amt_orig ,
                MAX(lmt_amt) AS lmt_amt_orig ,
                MAX(retention_amt) * ( actual_sign_pct / 100 ) AS retention_amt_orig_aw ,
                MAX(retention_amt) * cc.xch_rt AS retention_amt_usd ,
                MAX(retention_amt) * ( actual_sign_pct / 100 ) * cc.xch_rt AS retention_amt_usd_aw ,
                MAX(lmt_amt) * ( actual_sign_pct / 100 ) AS lmt_amt_orig_aw ,
                MAX(lmt_amt) * ( actual_sign_pct / 100 ) * cc.xch_rt AS lmt_amt_usd_aw
        INTO    EDW_Staging.dbo.dash_TIRS_RetentionLimit
        FROM    SRC_TIRS_DB.dbo.trty_limit lmt
                INNER JOIN SRC_TIRS_DB.dbo.xrf_curr_names curr ON lmt.curr_cd = curr.curr_cd
                INNER JOIN SRC_TIRS_DB.dbo.trty_master tm ON tm.trty_key = lmt.trty_key
                INNER JOIN SRC_TIRS_DB.dbo.xrf_curr_cds cc ON cc.curr_cd = lmt.curr_cd
                                                              AND latest_rates_flg = 'Y'
        GROUP BY tm.[trty_no] ,
                tm.[und_yr] ,
                curr.curr_iso_cd ,
                curr.curr_nm ,
                tm.actual_sign_pct ,
                cc.xch_rt;
*/

-- OCC Limit
        IF EXISTS ( SELECT  *
                    FROM    EDW_Staging.dbo.sysobjects
                    WHERE   name = 'dash_TIRS_OCCLimit' )
            DROP TABLE EDW_Staging.dbo.dash_TIRS_OCCLimit;

 /* PTE-258 drop unused lookup tables
        SELECT  CONVERT(VARCHAR(20), tm.[trty_no])
                + CONVERT(VARCHAR(20), tm.[und_yr]) AS contract_nbr ,
                curr.curr_iso_cd ,
                curr.curr_nm ,
                tm.actual_sign_pct ,
                MAX(occ_lmt_amt) AS occ_lmt_amt_orig ,
                MAX(occ_lmt_amt) * ( actual_sign_pct / 100 ) AS occ_lmt_amt_orig_aw ,
                MAX(occ_lmt_amt) * cc.xch_rt AS occ_lmt_amt_usd ,
                MAX(occ_lmt_amt) * ( actual_sign_pct / 100 ) * cc.xch_rt AS occ_lmt_amt_usd_aw
        INTO    EDW_Staging.dbo.dash_TIRS_OCCLimit
        FROM    SRC_TIRS_DB.dbo.trty_loss_limit lmt
                INNER JOIN SRC_TIRS_DB.dbo.trty_master tm ON tm.trty_key = lmt.trty_key
                INNER JOIN SRC_TIRS_DB.dbo.xrf_curr_names curr ON tm.base_curr_cd = curr.curr_cd
                INNER JOIN SRC_TIRS_DB.dbo.xrf_curr_cds cc ON cc.curr_cd = tm.base_curr_cd
                                                              AND latest_rates_flg = 'Y'
        WHERE   occ_lmt_amt IS NOT NULL
        GROUP BY tm.[trty_no] ,
                tm.[und_yr] ,
                curr.curr_iso_cd ,
                curr.curr_nm ,
                tm.actual_sign_pct ,
                cc.xch_rt;
*/

-- Lookup TIRS Assumed ICP
        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'LOOKUP_ASSUMED_ICP' )
            DROP TABLE EDW_PREPROD.dbo.LOOKUP_ASSUMED_ICP;

-- TIRS data
        SELECT  t1.*
        INTO    EDW_PREPROD.dbo.LOOKUP_ASSUMED_ICP
        FROM    (
-- non-Lloyds
                  SELECT 
DISTINCT                    CONTRACT_NBR  COLLATE Latin1_General_CI_AI PolicyNumber ,
                            xro.rpt_ofc_nm COLLATE DATABASE_DEFAULT Branch ,
                            co_short_nm COLLATE DATABASE_DEFAULT Carrier ,
--case 
--when rpt_ofc_nm = 'Singapore' then 'Y'
--when tm.icp_ceded_flg = '' then 'N'
--else 
--isnull(tm.icp_ceded_flg,'N') end collate database_default icpflag,
                            'Y' AS ICPFLAG ,
                            mc.EFF_DT InceptionDate ,
                            mc.DIV_NAME COLLATE DATABASE_DEFAULT ProductGroup ,
                            mc.DEPT_NAME COLLATE DATABASE_DEFAULT Department ,
                            CASE WHEN mc.PRO_RATA_XOL_CD = 'X'
                                      AND mc.RPT_OFF_NAME NOT LIKE '%FAC%'
                                 THEN 'RXL'
                                 WHEN mc.PRO_RATA_XOL_CD = 'X'
                                      AND mc.RPT_OFF_NAME LIKE '%FAC%'
                                 THEN 'FAC'
                                 WHEN mc.PRO_RATA_XOL_CD = 'P'
                                      AND mc.RPT_OFF_NAME LIKE '%FAC%'
                                 THEN 'FAC'
                                 ELSE 'RTY'
                            END COLLATE DATABASE_DEFAULT PolicyTypeCode ,
                            CASE WHEN mc.PRO_RATA_XOL_CD = 'X'
                                      AND mc.RPT_OFF_NAME NOT LIKE '%FAC%'
                                 THEN 'NON-PROPORTIONAL TREATY'
                                 WHEN mc.PRO_RATA_XOL_CD = 'X'
                                      AND mc.RPT_OFF_NAME LIKE '%FAC%'
                                 THEN 'NON-PROPORTIONAL FAC'
                                 WHEN mc.PRO_RATA_XOL_CD = 'P'
                                      AND mc.RPT_OFF_NAME LIKE '%FAC%'
                                 THEN 'PROPORTIONAL FAC'
                                 ELSE 'PROPORTIONAL TREATY'
                            END COLLATE DATABASE_DEFAULT PolicyTypeName ,
                            mc.CEDING_COUNTRY COLLATE DATABASE_DEFAULT AssuredCountryName ,
                            CASE WHEN rpt_ofc_nm = 'Singapore' THEN 0.85
                                 WHEN rpt_ofc_nm = 'Labuan' THEN 0.0
                                 WHEN co_short_nm IN ( 'AWA', 'AWAC' ) THEN 0
                                 WHEN co_short_nm IN ( 'ARL', 'ALO', 'ARS',
                                                       'AWAR' ) THEN 0.85
                                 WHEN co_short_nm IN ( 'AUR', 'AWRE' )
                                 THEN 0.70
                                 WHEN co_short_nm IN ( 'ASO', 'AWSW' )
                                 THEN 0.0
                                 ELSE NULL
                            END AS PremiumICP ,
                            CASE WHEN rpt_ofc_nm = 'Singapore' THEN 0.85
                                 WHEN rpt_ofc_nm = 'Labuan' THEN 0.0
                                 WHEN co_short_nm IN ( 'AWA', 'AWAC' ) THEN 0			-- Bermuda
                                 WHEN co_short_nm IN ( 'ARL', 'ARS', 'ALO',
                                                       'AWAR' ) THEN 0.85 -- Zurich, London and remapped London
                                 WHEN co_short_nm IN ( 'AUR', 'AWRE' )
                                 THEN 0.70		-- US RE
                                 WHEN co_short_nm IN ( 'ASO', 'AWSW' )
                                 THEN 0.0		-- Swiss OpCo
                                 ELSE NULL
                            END AS LossICP
                  FROM      SRC_TIRS_DB.dbo.xrf_rpt_ofc xro
                            INNER JOIN SRC_TIRS_DB.dbo.trty_master tm ON tm.rpt_ofc_cd = xro.rpt_ofc_cd
                            INNER JOIN EDW_PREPROD.dbo.MAP_CONTRACT mc ON CONVERT(VARCHAR(10), tm.trty_no)
                                                              + CONVERT(VARCHAR(10), tm.und_yr) = mc.CONTRACT_NBR COLLATE DATABASE_DEFAULT
                                                              AND mc.END_DATE = '12/31/9999'
                  WHERE     co_short_nm NOT IN ( 'LSL', 'AWLL', 'AWAL' )
                  UNION ALL
-- Lloyds Data
                  SELECT    PolicyNumber COLLATE Latin1_General_CI_AI PolicyNumber ,
                            Branch COLLATE DATABASE_DEFAULT Branch ,
                            'LSL' COLLATE DATABASE_DEFAULT Carrier ,
                            icpflag  COLLATE DATABASE_DEFAULT icpflag ,
                            InceptionDate ,
                            ProductGroup COLLATE DATABASE_DEFAULT ProductGroup ,
                            Department COLLATE DATABASE_DEFAULT Department ,
                            PolicyTypeCode COLLATE DATABASE_DEFAULT PolicyTypeCode ,
                            PolicyTypeName COLLATE DATABASE_DEFAULT PolicyTypeName ,
                            AssuredCountryName COLLATE DATABASE_DEFAULT AssuredCountryName ,
                            CASE 
							--2016 always .3
								 WHEN YOA >= '2016' THEN .3
							--icpflag ='N' then 0
								 WHEN icpflag = 'N' AND YOA < '2016' THEN 0
                                 WHEN icpflag = 'Y'
                                 THEN
	-- prior to 2013
                                      CASE WHEN YOA < '2013' THEN 0.50

	-- 2013
                                           WHEN YOA = '2013'
                                                AND Branch = 'Lloyds' -- Singapore
                                                THEN 0.273
                                           WHEN YOA = '2013'
                                                AND Branch = 'Miami Lloyds Coverholder'
                                           THEN 0.272
                                           WHEN YOA IN ( '2014','2015') THEN 0.45
	-- London > 12/31/2012 > property cat
                                           ELSE NULL
	--0.99
                                      END
                            END AS PremiumICP ,
                                 CASE 
								--2016 always .3
									  WHEN  YOA >= '2016' THEN .3
								--icpflag ='N' then 0
									  WHEN icpflag = 'N' AND YOA < '2016' THEN 0
									  WHEN icpflag = 'Y' THEN
	-- prior to 2013
                                      CASE WHEN YOA < '2013' THEN 0.50

	-- 2013
                                           WHEN YOA = '2013' THEN 0.30
                                           WHEN YOA IN ( '2014','2015') THEN 0.45
	-- London > 12/31/2012 > property cat
                                           ELSE NULL
	--0.99
                                      END
                            END AS LossICP
                  FROM      ( SELECT DISTINCT
                                        PolicyNumber COLLATE Latin1_General_CI_AI PolicyNumber ,
                                        Branch COLLATE DATABASE_DEFAULT Branch ,
                                        'LSL' COLLATE DATABASE_DEFAULT Carrier ,
                                        ICPFlag  COLLATE DATABASE_DEFAULT icpflag ,
                                        InceptionDate ,
                                        ProductGroup COLLATE DATABASE_DEFAULT ProductGroup ,
                                        Department COLLATE DATABASE_DEFAULT Department ,
                                        PolicyTypeCode COLLATE DATABASE_DEFAULT PolicyTypeCode ,
                                        PolicyTypeName COLLATE DATABASE_DEFAULT PolicyTypeName ,
                                        AssuredCountryName COLLATE DATABASE_DEFAULT AssuredCountryName ,
                                        YOA
                              FROM      EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX
                              WHERE     BusinessType = 'Assumed'
                                        AND SectionStatus <> 'Void'
                            ) t
                ) t1;

-- Drop tables
        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'RI_Summary' )
            DROP TABLE EDW_PREPROD.dbo.RI_Summary;

        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'RI_Summary_Estimates' )
            DROP TABLE EDW_PREPROD.dbo.RI_Summary_Estimates;

        IF EXISTS ( SELECT  *
                    FROM    EDW_PREPROD.dbo.sysobjects
                    WHERE   name = 'RI_Summary_Final' )
            DROP TABLE EDW_PREPROD.dbo.RI_Summary_Final;

 /* PTE-258 drop unused lookup tables
-- Base Query
        WITH    underwriting
                  AS ( SELECT   RPT_OFF_NAME ,
                                mce.CONTRACT_NBR ,
                                CASE WHEN mce.CONTRACT_NAME = 'Unknown'
                                     THEN mce.CEDNG_COMPANY_NAME
                                     ELSE mce.CONTRACT_NAME
                                END CONTRACT_NAME ,
                                mce.EFF_DT ,
                                mce.EXP_DT ,
                                mce.DIV_NAME ,
                                mce.DEPT_NAME ,
                                mce.SUB_DEPT_NAME ,
                                CUR_UW_NAME ,
                                mce.CEDNG_COMPANY_NAME ,
                                mce.CEDING_COUNTRY ,
                                mce.BRKR_COMPANY_NAME ,
                                mce.PRO_RATA_XOL_NAME ,
                                CASE WHEN mce.EXP_DT >= GETDATE()
                                     THEN 'InForce'
                                     ELSE 'Expired'
                                END AS InForceFlag ,
                                mce.PLCY_SRC AS PolicySource ,
                                mce.PRO_RATA_XOL_NAME ProRataXOL ,
                                SUM(SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD) WRTN_PREM ,
                                SUM(SUMMABLE_UEPR_USD) UEPR ,
                                SUM(SUMMABLE_WRTN_PREM_ALL_DOC_TYPES_USD)
                                - SUM(SUMMABLE_UEPR_USD) EP ,
                                SUM(rs.SUMMABLE_Commission_USD) comm ,
                                SUM(rs.SUMMABLE_Overrider_Commission_USD) override ,
                                SUM(rs.SUMMABLE_Deferred_Commission_USD) defcom ,
                                SUM(rs.SUMMABLE_Brokerage_USD) brok ,
                                SUM(rs.SUMMABLE_tax_nonrefund_USD) taxnorefund ,
                                SUM(rs.SUMMABLE_tax_on_prem_USD) premtax ,
                                SUM(rs.SUMMABLE_Tax_refund_USD) taxrefund
                       FROM     EDW_PREPROD.dbo.MAP_CONTRACT_EDW mce
                                INNER JOIN EDW_PREPROD..RS_TIRS_UNDERWRITING rs ON mce.CONTRACT_NBR = rs.CONTRACT_NBR
                       WHERE    --RPT_OFF_NAME IN ( 'Miami',
                                 --                 'Miami Lloyds Coverholder',
                                 --                 'Latin America' )
                                --AND 
								CNTRCT_SEC = '$NOOID'
                       GROUP BY RPT_OFF_NAME ,
                                mce.CONTRACT_NBR ,
                                CASE WHEN mce.CONTRACT_NAME = 'Unknown'
                                     THEN mce.CEDNG_COMPANY_NAME
                                     ELSE mce.CONTRACT_NAME
                                END ,
                                mce.EFF_DT ,
                                mce.EXP_DT ,
                                mce.DIV_NAME ,
                                mce.DEPT_NAME ,
                                mce.SUB_DEPT_NAME ,
                                CUR_UW_NAME ,
                                CASE WHEN mce.EXP_DT >= GETDATE()
                                     THEN 'InForce'
                                     ELSE 'Expired'
                                END ,
                                mce.PLCY_SRC ,
                                mce.PRO_RATA_XOL_NAME ,
                                mce.CEDNG_COMPANY_NAME ,
                                mce.CEDING_COUNTRY ,
                                mce.BRKR_COMPANY_NAME
                     ),
                claims
                  AS ( SELECT   RPT_OFF_NAME ,
                                mce.CONTRACT_NBR ,
                                CASE WHEN mce.CONTRACT_NAME = 'Unknown'
                                     THEN mce.CEDNG_COMPANY_NAME
                                     ELSE mce.CONTRACT_NAME
                                END CONTRACT_NAME ,
                                mce.EFF_DT ,
                                mce.EXP_DT ,
                                mce.DIV_NAME ,
                                mce.DEPT_NAME ,
                                mce.SUB_DEPT_NAME ,
                                CUR_UW_NAME ,
                                mce.CEDNG_COMPANY_NAME ,
                                mce.CEDING_COUNTRY ,
                                mce.BRKR_COMPANY_NAME ,
                                mce.PRO_RATA_XOL_NAME ,
                                CASE WHEN mce.EXP_DT >= GETDATE()
                                     THEN 'InForce'
                                     ELSE 'Expired'
                                END AS InForceFlag ,
                                mce.PLCY_SRC AS PolicySource ,
                                mce.PRO_RATA_XOL_NAME ProRataXOL ,
                                SUM(rsc.SUMMABLE_LOSS_PAID_USD) loss_pd ,
                                SUM(rsc.SUMMABLE_LAE_USD) LAE ,
                                SUM(rsc.SUMMABLE_OS_LOSS * roe.EXCHANGE_RATE) os_loss ,
                                SUM(rsc.SUMMABLE_OS_LOSS_EXP
                                    * roe.EXCHANGE_RATE) os_loss_exp ,
                                SUM(rsc.SUMMABLE_LOSS_PAID_USD)
                                + SUM(rsc.SUMMABLE_OS_LOSS * roe.EXCHANGE_RATE) incurred
                       FROM     EDW_PREPROD.dbo.MAP_CONTRACT_EDW mce
                                INNER JOIN EDW_PREPROD..RS_TIRS_CLAIMS rsc ON rsc.CONTRACT_NBR = mce.CONTRACT_NBR
                                INNER JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE roe ON rsc.TIRS_ORIG_CURR_CD = roe.TIRS_CURRENCY_CODE
                                                              AND roe.LATEST_RATES_FLG = 'Y'
                       WHERE    1 = 1
                                AND 
						--RPT_OFF_NAME IN ( 'Miami', 'Miami Lloyds Coverholder',
                        --                  'Latin America' ) AND 
                                CNTRCT_SEC = '$NOOID'
                       GROUP BY RPT_OFF_NAME ,
                                mce.CONTRACT_NBR ,
                                CASE WHEN mce.CONTRACT_NAME = 'Unknown'
                                     THEN mce.CEDNG_COMPANY_NAME
                                     ELSE mce.CONTRACT_NAME
                                END ,
                                mce.EFF_DT ,
                                mce.EXP_DT ,
                                mce.DIV_NAME ,
                                mce.DEPT_NAME ,
                                mce.SUB_DEPT_NAME ,
                                CUR_UW_NAME ,
                                CASE WHEN mce.EXP_DT >= GETDATE()
                                     THEN 'InForce'
                                     ELSE 'Expired'
                                END ,
                                mce.PLCY_SRC ,
                                mce.PRO_RATA_XOL_NAME ,
                                mce.CEDNG_COMPANY_NAME ,
                                mce.CEDING_COUNTRY ,
                                mce.BRKR_COMPANY_NAME
                     )
            SELECT  COALESCE(U.RPT_OFF_NAME, C.RPT_OFF_NAME) AS ReportingOffice ,
                    COALESCE(U.CONTRACT_NBR, C.CONTRACT_NBR) COLLATE Latin1_General_CI_AI AS ContractNumber ,
                    COALESCE(U.CONTRACT_NAME, C.CONTRACT_NAME) AS ContractName ,
                    COALESCE(U.EFF_DT, C.EFF_DT) AS EffectiveDate ,
                    COALESCE(U.EXP_DT, C.EXP_DT) AS ExpiryDate ,
                    COALESCE(U.InForceFlag, C.InForceFlag) AS InforceFlag ,
                    COALESCE(U.DIV_NAME, C.DIV_NAME) AS DivisionName ,
                    COALESCE(U.DEPT_NAME, C.DEPT_NAME) AS DepartmentName ,
                    COALESCE(U.SUB_DEPT_NAME, C.SUB_DEPT_NAME) AS SubDepartmentName ,
                    COALESCE(U.CUR_UW_NAME, C.CUR_UW_NAME) AS CurrentUnderwriter ,
                    COALESCE(U.CEDNG_COMPANY_NAME, C.CEDNG_COMPANY_NAME) AS CedingCompany ,
                    COALESCE(U.CEDING_COUNTRY, C.CEDING_COUNTRY) AS CedingCountry ,
                    COALESCE(U.BRKR_COMPANY_NAME, C.BRKR_COMPANY_NAME) AS BrokerCompany ,
                    COALESCE(U.PolicySource, C.PolicySource) AS PolicySource ,
                    COALESCE(U.ProRataXOL, C.ProRataXOL) AS ProRataXOL ,
                    CASE WHEN COALESCE(U.ProRataXOL, C.ProRataXOL) = 'XOL'
                         THEN 0 -- depositamount 
                         WHEN COALESCE(U.ProRataXOL, C.ProRataXOL) = 'Pro Rata'
                         THEN ISNULL(U.WRTN_PREM, 0) - ISNULL(U.UEPR, 0) -- estimated - unearned
                    END AS CalculatedAmount ,
                    ISNULL(U.WRTN_PREM, 0) WrittenPremium ,
                    ISNULL(U.UEPR, 0) UnearnedPremium ,
                    ISNULL(U.EP, 0) EarnedPremium ,
                    ISNULL(U.comm, 0) Commission ,
                    ISNULL(U.override, 0) OverriderCommission ,
                    ISNULL(U.defcom, 0) DeferredCommission ,
                    ISNULL(U.brok, 0) Brokerage ,
                    ISNULL(U.taxnorefund, 0) TaxNoRefund ,
                    ISNULL(U.premtax, 0) PremiumTax ,
                    ISNULL(U.taxrefund, 0) TaxRefund ,
                    ISNULL(C.loss_pd, 0) LossPaid ,
                    ISNULL(C.LAE, 0) LAE ,
                    ISNULL(C.os_loss, 0) OSLoss ,
                    ISNULL(C.os_loss_exp, 0) OSLossExpense ,
                    ISNULL(C.incurred, 0) IncurredAmounts
            INTO    EDW_PREPROD.dbo.RI_Summary
            FROM    underwriting U
                    FULL OUTER
JOIN claims C ON U.CONTRACT_NBR = C.CONTRACT_NBR
            ORDER BY 12 ,
                    2;

-- Estimates Query
        SELECT  CONVERT(VARCHAR(10), tm.trty_no)
                + CONVERT(VARCHAR(10), tm.und_yr) COLLATE Latin1_General_CI_AI ContractNumber ,
                SUM(tsr.trc_estim_prem_us) EstimatedPremiumUS
        INTO    EDW_PREPROD.dbo.RI_Summary_Estimates
        FROM    SRC_TIRS_DB.dbo.trty_master tm
                INNER JOIN SRC_TIRS_DB.dbo.trty_section ts ON ts.trty_key = tm.trty_key
                LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_rpt_ofc ro ON tm.rpt_ofc_cd = ro.rpt_ofc_cd
                LEFT OUTER JOIN SRC_TIRS_DB.dbo.trty_acq_xpns acq ON acq.section_key = ts.section_key
                                                              AND acq.trty_key = ts.trty_key
                LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_brkr_base_cds brk ON brk.brkr_base_cd = acq.brkr_base_cd
                LEFT OUTER JOIN SRC_TIRS_DB.dbo.trty_section_recap tsr ON tsr.section_key = ts.section_key
                                                              AND tsr.trty_key = ts.trty_key
        WHERE   1 = 1
        --AND ro.rpt_ofc_nm IN ( 'Miami', 'Miami Lloyds Coverholder',
          --                     'Latin America' )
GROUP BY        CONVERT(VARCHAR(10), tm.trty_no)
                + CONVERT(VARCHAR(10), tm.und_yr) COLLATE Latin1_General_CI_AI
        ORDER BY 1;

-- Final Query
        SELECT  base.ReportingOffice ,
                base.ContractNumber ,
                RIGHT(base.ContractNumber, 4) AS UW_Year ,
                LEFT(base.ContractNumber, LEN(base.ContractNumber) - 4) AS TreatyNumber ,
                base.ContractName ,
                base.EffectiveDate ,
                base.ExpiryDate ,
                base.InforceFlag ,
                base.DivisionName ,
                base.DepartmentName ,
                base.SubDepartmentName ,
                base.CurrentUnderwriter ,
                base.CedingCompany ,
                base.CedingCountry ,
                ctrymap.MAPPED_COUNTRY ,
                base.BrokerCompany ,
                base.PolicySource ,
                base.ProRataXOL ,
                base.DivisionName + ': ' + base.ProRataXOL Class ,
                CASE WHEN PolicySource = 'OPENBOX' THEN base.WrittenPremium
                     ELSE ep.EstimatedPremiumUS
                END AS WrittenPremium ,
                base.UnearnedPremium ,
                base.EarnedPremium ,
                base.UnearnedPremium + base.EarnedPremium UEP_Plus_EP ,
                CASE WHEN CASE WHEN PolicySource = 'OPENBOX'
                               THEN base.WrittenPremium
                               ELSE ep.EstimatedPremiumUS
                          END = 0 THEN 0
                     ELSE CASE WHEN PolicySource = 'OPENBOX'
                               THEN ( base.UnearnedPremium
                                      + base.EarnedPremium )
                                    / base.WrittenPremium
                               ELSE ( base.UnearnedPremium
                                      + base.EarnedPremium )
                                    / ep.EstimatedPremiumUS
                          END
                END UEP_Plus_EP_Div_WP ,
                base.Commission ,
                base.OverriderCommission ,
                base.DeferredCommission ,
                base.Commission + base.OverriderCommission
                + base.DeferredCommission AS TotalCommission ,
                CASE WHEN base.UnearnedPremium + base.EarnedPremium = 0 THEN 0
                     ELSE ( base.Commission + base.OverriderCommission
                            + base.DeferredCommission )
                          / ( base.UnearnedPremium + base.EarnedPremium )
                END AS Comm_Div_UEP_Plus_EP ,
                base.Brokerage ,
                CASE WHEN base.UnearnedPremium + base.EarnedPremium = 0 THEN 0
                     ELSE ( base.Brokerage ) / ( base.UnearnedPremium
                                                 + base.EarnedPremium )
                END AS Brok_Div_UEP_Plus_EP ,
                base.TaxNoRefund ,
                base.PremiumTax ,
                base.TaxRefund ,
                base.TaxNoRefund + base.PremiumTax + base.TaxRefund TotalTax ,
                CASE WHEN base.UnearnedPremium + base.EarnedPremium = 0 THEN 0
                     ELSE ( base.TaxNoRefund + base.PremiumTax
                            + base.TaxRefund ) / ( base.UnearnedPremium
                                                   + base.EarnedPremium )
                END AS Tax_Div_UEP_Plus_EP ,
                base.LossPaid ,
                CASE WHEN base.EarnedPremium = 0 THEN 0
                     ELSE base.LossPaid / base.EarnedPremium
                END PaidLoss_Div_EP ,
                base.LAE ,
                base.OSLoss ,
                base.OSLossExpense ,
                base.IncurredAmounts ,
                CASE WHEN base.EarnedPremium = 0 THEN 0
                     ELSE base.IncurredAmounts / base.EarnedPremium
                END Incurred_Div_EP ,

		-- m
                CASE WHEN base.UnearnedPremium + base.EarnedPremium = 0 THEN 0
                     ELSE ( base.Commission + base.OverriderCommission
                            + base.DeferredCommission )
                          / ( base.UnearnedPremium + base.EarnedPremium )
                END
                + CASE WHEN base.UnearnedPremium + base.EarnedPremium = 0
                       THEN 0
                       ELSE ( base.Brokerage ) / ( base.UnearnedPremium
                                                   + base.EarnedPremium )
                  END
                + CASE WHEN base.UnearnedPremium + base.EarnedPremium = 0
                       THEN 0
                       ELSE ( base.TaxNoRefund + base.PremiumTax
                              + base.TaxRefund ) / ( base.UnearnedPremium
                                                     + base.EarnedPremium )
                  END + CASE WHEN base.EarnedPremium = 0 THEN 0
                             ELSE base.IncurredAmounts / base.EarnedPremium
                        END AS CR ,
                CASE WHEN base.ReportingOffice = 'Latin America'
                     THEN CASE WHEN PolicySource = 'TIRS' THEN 'AWAC Europe'
                               ELSE 'London Lloyds'
                          END
                     ELSE base.ReportingOffice
                END Subsidiary
        INTO    EDW_PREPROD.dbo.RI_Summary_Final
        FROM    EDW_PREPROD.dbo.RI_Summary base
                LEFT OUTER JOIN EDW_PREPROD.dbo.RI_Summary_Estimates ep ON base.ContractNumber = ep.ContractNumber
                LEFT OUTER JOIN DM_DataStandard.dbo.SOURCE_TO_ISO_COUNTRY ctrymap ON ctrymap.SOURCE_COUNTRY = base.CedingCountry COLLATE Latin1_General_CI_AI; 


		--== END RI Summary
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

