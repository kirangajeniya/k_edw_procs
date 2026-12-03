-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: sp_rpt_Producer_Earning


CREATE PROC [dbo].[sp_rpt_Producer_Earning]
    @AccountPeriod VARCHAR(7) ,
    @BrokerGroupCode VARCHAR(1000) ,
    @BranchGroupCode VARCHAR(1000) ,
    @BranchCode VARCHAR(1000) ,
    @BrokerCode VARCHAR(1000)
AS 
    BEGIN
--	DECLARE @AccountPeriod varchar(7)
--set @AccountPeriod='2009/06'
        SET NOCOUNT ON 

        EXEC etl.audit.log_isql_etl_start @ps_table_name = 'dbo.sp_rpt_Producer_Earning'
	

        DECLARE @CurrentYearPeriodStart VARCHAR(7)
        DECLARE @CurrentYearPeriodEnd VARCHAR(7)
        DECLARE @PriorYearPeriodStart VARCHAR(7)
        DECLARE @PriorYearPeriodEnd VARCHAR(7)
        DECLARE @Prior2YearPeriodStart VARCHAR(7)
        DECLARE @Prior2YearPeriodEnd VARCHAR(7)

        SET @CurrentYearPeriodStart = LEFT(@AccountPeriod, 5) + '01'
        SET @CurrentYearPeriodEnd = @AccountPeriod
        SET @PriorYearPeriodStart = CAST(( CAST(LEFT(@AccountPeriod, 4) AS INT)
                                           - 1 ) AS VARCHAR(4)) + '/01'
        SET @PriorYearPeriodEnd = CAST(( CAST(LEFT(@AccountPeriod, 4) AS INT)
                                         - 1 ) AS VARCHAR(4)) + '/12'
        SET @Prior2YearPeriodStart = CAST(( CAST(LEFT(@AccountPeriod, 4) AS INT)
                                            - 2 ) AS VARCHAR(4)) + '/01'
        SET @Prior2YearPeriodEnd = CAST(( CAST(LEFT(@AccountPeriod, 4) AS INT)
                                          - 2 ) AS VARCHAR(4)) + '/12'


        SELECT  [Policy Number] ,
                AccountingPeriod ,
                CAST(LEFT(AccountingPeriod, 4) AS VARCHAR(4)) AS AccountingPeriodYear ,
                CAST(RIGHT(AccountingPeriod, 2) AS VARCHAR(2)) AS AccountingPeriodMonth ,
                Branch ,
                TransactionBranchCode ,
                [Earned Premium (USD)] ,
                BranchGroup ,
                BRKRGRP_NAME AS [Broker Group] ,
                BRKRGRP_CD AS [Broker Group Code] ,
                [Product Department Name] ,
                [Product Department Code] ,
                CASE [Product Department Name]
                  WHEN 'Fronted Property' THEN 'General Property'
                  WHEN 'Property' THEN 'General Property'
                  WHEN 'Healthcare PL' THEN 'Healthcare'
                  WHEN 'Professional Lines' THEN 'Professional Liability'
                  WHEN 'European Errors and Omissions'
                  THEN 'Professional Liability'
                  ELSE [Product Department Name]
                END AS [Revised Product Department Name] ,
                CASE WHEN AccountingPeriod BETWEEN @CurrentYearPeriodStart
                                           AND     @CurrentYearPeriodEnd
                     THEN [Earned Premium (USD)]
                     ELSE 0
                END AS [YTD Earned Premium(USD)] ,
                CASE WHEN AccountingPeriod BETWEEN @PriorYearPeriodStart
                                           AND     @PriorYearPeriodEnd
                     THEN [Earned Premium (USD)]
                     ELSE 0
                END AS [Prior YE Earned Premium(USD)] ,
                CASE WHEN AccountingPeriod BETWEEN @Prior2YearPeriodStart
                                           AND     @Prior2YearPeriodEnd
                     THEN [Earned Premium (USD)]
                     ELSE 0
                END AS [Prior Prior YE Earned Premium(USD)]
        INTO    #tmpStep1
        FROM    EARNINGS.dbo.tbl_ep_gp
        WHERE   [Product Department Name] NOT IN ( '-9999', 'Chubb Business',
                                                   'Lexington MGA',
                                                   'Fronted Property' )
                AND AccountingPeriod BETWEEN @Prior2YearPeriodStart
                                     AND     @AccountPeriod 



-- Claims by Calendar Year
        SELECT  plcy_nbr ,
                assrd_name ,
                branch_cd ,
                branch_name ,
                BRCHGRP_CD ,
                BRCH_GRP_NAME ,
                BRKR_CD ,
                BRKR_NAME ,
                BRKRGRP_CD ,
                BRKRGRP_NAME ,
                PLCY_PROD_GRP_CD ,
                PLCY_PROD_DEPT_CD ,
                CASE [PLCY_PROD_DEPT_NAME]
                  WHEN 'Fronted Property' THEN 'General Property'
                  WHEN 'Property' THEN 'General Property'
                  WHEN 'Healthcare PL' THEN 'Healthcare'
                  WHEN 'Professional Lines' THEN 'Professional Liability'
                  WHEN 'European Errors and Omissions'
                  THEN 'Professional Liability'
                  ELSE [PLCY_PROD_DEPT_NAME]
                END AS [Revised Product Department Name] ,
                CASE WHEN LOB_CD IN ( 'ENER' ) THEN 'Energy'
                     ELSE PLCY_PROD_DEPT_NAME
                END AS [Product Department Name] ,
                CASE PLCY_PROD_DEPT_NAME
                  WHEN 'Energy' THEN 'PROPERTY'
                  WHEN 'Program Business' THEN 'PROGRAM BUSINESS'
                  ELSE PLCY_PROD_GRP_NAME
                END AS [Product Group NAme] ,
                RIGHT(clm.LVL1_CAT_CD, 4) + RIGHT(clm.LVL2_CAT_CD, 4) AS [Property ISO Code] ,
                REPLACE(rptmonth.month_code, 'M', '/') AS ReportingPeriod ,
                SUM(( CLM_PD_USD + CLM_RES_USD )) AS [Gross Loss & ALAE Incurred (USD)] ,
                SUM(CASE WHEN REPLACE(rptmonth.month_code, 'M', '/') BETWEEN @CurrentYearPeriodStart
                                                              AND
                                                              @CurrentYearPeriodEnd
                         THEN ( CLM_PD_USD + CLM_RES_USD )
                         ELSE 0
                    END) AS [YTD Gross Loss & ALAE Incurred] ,
                SUM(CASE WHEN REPLACE(rptmonth.month_code, 'M', '/') BETWEEN @PriorYearPeriodStart
                                                              AND
                                                              @PriorYearPeriodEnd
                         THEN ( CLM_PD_USD + CLM_RES_USD )
                         ELSE 0
                    END) AS [Prior YE Gross Loss & ALAE Incurred] ,
                SUM(CASE WHEN REPLACE(rptmonth.month_code, 'M', '/') BETWEEN @Prior2YearPeriodStart
                                                              AND
                                                              @Prior2YearPeriodEnd
                         THEN ( CLM_PD_USD + CLM_RES_USD )
                         ELSE 0
                    END) AS [Prior Prior YE Gross Loss & ALAE Incurred]
        INTO    #tmp2
        FROM    edw_preprod.dbo.map_policy_direct pol
                INNER JOIN edw_preprod.dbo.map_clm_edw clm ON pol.be_id = clm.MSTR_PLCY_PARENT
                INNER JOIN edw_preprod.whsusr.rs_direct_claim rsclm ON clm.be_id = rsclm.clm_sect_oid
                INNER JOIN edw_preprod.dbo.map_time rptmonth ON rsclm.REPORTING_DAY__OID = rptmonth.be_id
                INNER JOIN edw_preprod.dbo.ATT_AMOUNT_RETAINED_FLAG amt_ret ON rsclm.AMOUNT_RETAINED_FLAG_OID = amt_ret.be_id
                                                              AND amt_ret.end_date = '12/31/9999'
        WHERE   PLCY_PROD_DEPT_NAME NOT IN ( '-9999', 'Chubb Business',
                                             'Lexington MGA',
                                             'Fronted Property' )
                AND amt_ret.be_name <> 'Retained'
                AND BRKRGRP_CD IN ( @BrokerGroupCode )
                AND BRCHGRP_CD IN ( @BranchGroupCode )
                AND branch_cd IN ( @BranchCode )
                AND brkr_cd IN ( @BrokerCode )
        GROUP BY plcy_nbr ,
                assrd_name ,
                branch_cd ,
                branch_name ,
                BRCHGRP_CD ,
                BRCH_GRP_NAME ,
                BRKR_CD ,
                BRKR_NAME ,
                BRKRGRP_CD ,
                BRKRGRP_NAME ,
                PLCY_PROD_GRP_CD ,
                PLCY_PROD_DEPT_CD ,
                CASE [PLCY_PROD_DEPT_NAME]
                  WHEN 'Fronted Property' THEN 'General Property'
                  WHEN 'Property' THEN 'General Property'
                  WHEN 'Healthcare PL' THEN 'Healthcare'
                  WHEN 'Professional Lines' THEN 'Professional Liability'
                  WHEN 'European Errors and Omissions'
                  THEN 'Professional Liability'
                  ELSE [PLCY_PROD_DEPT_NAME]
                END ,
                CASE WHEN LOB_CD IN ( 'ENER' ) THEN 'Energy'
                     ELSE PLCY_PROD_DEPT_NAME
                END ,
                CASE PLCY_PROD_DEPT_NAME
                  WHEN 'Energy' THEN 'PROPERTY'
                  WHEN 'Program Business' THEN 'PROGRAM BUSINESS'
                  ELSE PLCY_PROD_GRP_NAME
                END ,
                RIGHT(clm.LVL1_CAT_CD, 4) + RIGHT(clm.LVL2_CAT_CD, 4) ,
                REPLACE(rptmonth.month_code, 'M', '/')
		
-- JOIN TWO Above tables

        EXEC etl.audit.log_isql_etl_end @ps_table_name = 'dbo.sp_rpt_Producer_Earning' 
	

    END