-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_llyds_lookup_lloyds_openbox_monthly_update


CREATE PROCEDURE ssis.usp_llyds_lookup_lloyds_openbox_monthly_update
AS

 /*****************************************************************************
  **   Name:		SSIS.usp_llyds_lookup_lloyds_openbox_monthly_update
  **   Desc:		
  **   Tables:	
  **               
  **
  **    Date:		      Author:            Description:
  **    ----------    ------------       ----------------------------
  **    ?             ?                  Initial creation.
  **    06/03/2015    Robert Mc Gonigle  Moved code that effects EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
  **                                     from edw_preprod.dbo.usp_lloyds_post_build
  **                                     to this proc for easier maintenance.
  **                                     AccuRev 1454, INC0210119, CCB #5163.			
  **	07/01/2016    Kevin Broderick	 Migrate DeductionPct update back to usp_llyds_lookup_lloyds_openbox_update
  **	11/27/2018    Tom Pickrell	 Remove cumulative_binder_master_net_premium_USD update to table LOOKUP_LLOYDS_OPENBOX_MONTHLY from this proc
  **                                     and move to usp_STG_Lookup_Tables_Build_Others so it runs after the audit report
  **	16/09/2020	  Colin Daley		 EDW-5602: where parent policy is not found in -1 year, search -2 year, but only if expiry of parent within 90 days of inception of child policy
  **	01/01/2021    Chris OToole       SD-136850 correct reportingDate AP date and cutoff date
  **	2021-06-29	Gray Eastaugh		Move cumulative_binder_master_net_premium_USD update back to this proc as the update has been refactored 
  **    2022-05-12  Masha Shatveman		Update UMR in ATT_PLCY_EDW for OpenBox policies
  **	2023-02-17	CDA					SD-225292: Add update for RETURNPREMIUMROE
  **    2023-09-26  Robert Mc Gonigle    Bug fix in '--update parent child references' block.
  **	2024-07-08  Subodh K			SD-292632 Bug Fix for UMR Update --Add  period filter to get correct UMR for EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
 ******************************************************************************/
  
    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
    DECLARE 
		@v_process_name VARCHAR(100) ,
        @v_last_processed_event_id BIGINT ,
        @v_max_event_id BIGINT ,
        @v_process_start_datetime DATETIME ,
        @v_process_end_datetime DATETIME ,
        @v_rows_processed BIGINT ,
        @v_data_datetime DATETIME ,
        @v_user_message VARCHAR(8000) ,
        @v_error INT ,
        @v_error_severity INT ,
        @v_error_state INT ,
        @v_object_name VARCHAR(50) ,
        @vs_cut_off_date VARCHAR(10)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 
        
        DECLARE     
			@vs_accounting_period VARCHAR(10) ,
            @vdt_current_date DATETIME ,
            @vn_accounting_period INT= 0 ,
            @vdt_accounting_date DATETIME ,
            @vs_sql AS NVARCHAR(4000)

			/***********************************
			Get currentdate minus the time part
			************************************/
        SELECT  @vdt_current_date = CONVERT(DATETIME, CONVERT(VARCHAR(10), GETDATE(), 101)) ---get current date

        SELECT @vs_accounting_period = ReportingMonth
		FROM [dbo].[tvf_GetReportingPeriodDetails] (GETDATE())

        SELECT  @vn_accounting_period = CAST(( REPLACE(@vs_accounting_period,'/', '') ) AS INT)---get accounting period in INT
-- Begin SD-136850
    --    SELECT  @vdt_accounting_date = MIN(Date_time)
    --    FROM    EARNINGS.dbo.STG_TDS_EP_TIME
    --    WHERE   DT_ACCTPERIOD = @vs_accounting_period--get accounting date for the accounting period
        SELECT  @vdt_accounting_date = MIN(LOOKUP_TIME_PERIOD.JoinAPDate) ,
                @vs_cut_off_date =CONVERT(VARCHAR,  MAX(CASE WHEN LOOKUP_TIME_PERIOD.JoinDate='9999-12-31 03:00:00.000' THEN null ELSE [JoinDate] END), 112) 
        FROM    [EDW_PREPROD].[dbo].[LOOKUP_TIME_PERIOD] LOOKUP_TIME_PERIOD
        WHERE   LOOKUP_TIME_PERIOD.period = @vs_accounting_period; --get accounting date for the accounting period
--End SD-136850

						/* Start logic */


			
				/***********************************
				Update PreviousReportingPeriod
				**********************************/
        UPDATE  LM
        SET     PreviousReportingPeriod = ( SELECT  CAST(REPLACE(MAX(MONTH_CODE),
                                                              'M', '') AS INT)
                                            FROM    EDW_PREPROD.dbo.MAP_TIME mt
                                            WHERE   mt.K1PERIOD_OF_TIME < LM.ReportingDate
                                                    AND ISNUMERIC(REPLACE(MONTH_CODE,
                                                              'M', '')) = 1
                                          )---get previuos reporting period
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LM
        WHERE   1 = 1
                AND LM.ReportingPeriodNumeric = @vn_accounting_period---update current accounting period records

				/***********************************
				Update Reporting Year
				**********************************/
        UPDATE  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
        SET     ReportingYear = CAST(( LEFT(CAST(ReportingPeriodNumeric AS VARCHAR),
                                            4) ) AS INT)
        WHERE   1 = 1
                AND ReportingYear IS NULL
                AND ReportingPeriodNumeric = @vn_accounting_period--update current accounting period records

								
				/********************
				Monthly movement columns
				********************/

        UPDATE  LM
        SET     Written_Premium_Net_Original_Reporting_Monthly_Movement = ISNULL(LM.Written_Premium_Net_Original_Reporting,
                                                              0)
                - ISNULL(LM_PREV.Written_Premium_Net_Original_Reporting, 0) ,
                Written_Premium_Net_USD_Reporting_Monthly_Movement = ISNULL(LM.Written_Premium_Net_USD_Reporting,
                                                              0)
                - ISNULL(LM_PREV.Written_Premium_Net_USD_Reporting, 0) ,
                Written_Premium_USD_Reporting_Monthly_Movement = ISNULL(LM.Written_Premium_USD_Reporting,
                                                              0)
                - ISNULL(LM_PREV.Written_Premium_USD_Reporting, 0) ,
                Written_Premium_Original_Reporting_Monthly_Movement = ISNULL(LM.Written_Premium_Original_Reporting,
                                                              0)
                - ISNULL(LM_PREV.Written_Premium_Original_Reporting, 0) ,
                Miscellaneous_Expenses_USD_Reporting_Monthly_Movement = ISNULL(LM.Miscellaneous_Expenses_USD_Reporting,
                                                              0)
                - ISNULL(LM_PREV.Miscellaneous_Expenses_USD_Reporting, 0) ,
                Miscellaneous_Expenses_Original_Reporting_Monthly_Movement = ISNULL(LM.Miscellaneous_Expenses_Original_Reporting,
                                                              0)
                - ISNULL(LM_PREV.Miscellaneous_Expenses_Original_Reporting, 0) ,
                Tax_USD_Reporting_Monthly_Movement = ISNULL(LM.Tax_USD_Reporting,
                                                            0)
                - ISNULL(LM_PREV.Tax_USD_Reporting, 0) ,
                Tax_Original_Reporting_Monthly_Movement = ISNULL(LM.Tax_Original_Reporting,
                                                              0)
                - ISNULL(LM_PREV.Tax_Original_Reporting, 0) ,
                Brokerage_USD_Reporting_Monthly_Movement = ISNULL(LM.Brokerage_USD_Reporting,
                                                              0)
                - ISNULL(LM_PREV.Brokerage_USD_Reporting, 0) ,
                Brokerage_Original_Reporting_Monthly_Movement = ISNULL(LM.Brokerage_Original_Reporting,
                                                              0)
                - ISNULL(LM_PREV.Brokerage_Original_Reporting, 0) ,
                Commission_USD_Reporting_Monthly_Movement = ISNULL(LM.Commission_USD_Reporting,
                                                              0)
                - ISNULL(LM_PREV.Commission_USD_Reporting, 0) ,
                Commission_Original_Reporting_Monthly_Movement = ISNULL(LM.Commission_Original_Reporting,
                                                              0)
                - ISNULL(LM_PREV.Commission_Original_Reporting, 0) ,
                SignedLinePercentReporting_Monthly_Movement = ISNULL(LM.SignedLinePercentReporting,
                                                              0)
                - ISNULL(LM_PREV.SignedLinePercentReporting, 0)
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LM
                LEFT JOIN ( SELECT  ReportingPeriodNumeric ,
                                    SectionReference ,
                                    OriginalCurrencyCode ,
                                    Written_Premium_Net_Original_Reporting ,
                                    Written_Premium_Net_USD_Reporting ,
                                    Written_Premium_USD_Reporting ,
                                    Written_Premium_Original_Reporting ,
                                    Miscellaneous_Expenses_USD_Reporting ,
                                    Miscellaneous_Expenses_Original_Reporting ,
                                    Tax_USD_Reporting ,
                                    Tax_Original_Reporting ,
                                    Brokerage_USD_Reporting ,
                                    Brokerage_Original_Reporting ,
                                    Commission_USD_Reporting ,
                                    Commission_Original_Reporting ,
                                    SignedLinePercentReporting
                            FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
                          ) LM_PREV ---get the previous mont measures
                ON LM.PreviousReportingPeriod = LM_PREV.ReportingPeriodNumeric---join previous reporting period
                   AND LM.SectionReference = LM_PREV.SectionReference---join previous section reference
                   AND LM.OriginalCurrencyCode = LM_PREV.OriginalCurrencyCode---join previous original currency
        WHERE   LM.ReportingPeriodNumeric = @vn_accounting_period--for the current accounting period

				/************************************
				YTD columns
				************************************/

        UPDATE  LM
        SET     Written_Premium_Net_Original_Reporting_YTD = ( SELECT
                                                              ISNULL(SUM(Written_Premium_Net_Original_Reporting_Monthly_Movement),
                                                              0)
                                                              FROM
                                                              EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER---get sum of measures from prevoius reportingperiod
                                                              WHERE
                                                              LMINNER.SectionReference = LM.SectionReference  --join section reference
                                                              AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode --join original currency
                                                              AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                              AND LMINNER.ReportingPeriodNumeric <= LM.ReportingPeriodNumeric--join reporting period
                                                              
                                                             ) ,
                Written_Premium_Net_USD_Reporting_YTD = ( SELECT
                                                              ISNULL(SUM(Written_Premium_Net_USD_Reporting_Monthly_Movement),
                                                              0)
                                                          FROM
                                                              EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER---get sum of measures from prevoius reportingperiod
                                                          WHERE
                                                              LMINNER.SectionReference = LM.SectionReference--join section reference
                                                              AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode--join original currency 
                                                              AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                              AND LMINNER.ReportingPeriodNumeric <= LM.ReportingPeriodNumeric--join reporting period
                                                          
                                                        ) ,
                Written_Premium_USD_Reporting_YTD = ( SELECT  ISNULL(SUM(Written_Premium_USD_Reporting_Monthly_Movement),
                                                              0)
                                                      FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER---get sum of measures from prevoius reportingperiod
                                                      WHERE   LMINNER.SectionReference = LM.SectionReference--join section reference
                                                              AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode --join original currency
                                                              AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                              AND LMINNER.ReportingPeriodNumeric <= LM.ReportingPeriodNumeric--join reporting period
                                                      
                                                    ) ,
                Written_Premium_Original_Reporting_YTD = ( SELECT
                                                              ISNULL(SUM(Written_Premium_Original_Reporting_Monthly_Movement),
                                                              0)
                                                           FROM
                                                              EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER---get sum of measures from prevoius reportingperiod
                                                           WHERE
                                                              LMINNER.SectionReference = LM.SectionReference--join section reference
                                                              AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode  --join original currency
                                                              AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                              AND LMINNER.ReportingPeriodNumeric <= LM.ReportingPeriodNumeric--join reporting period
                                                           
                                                         ) ,
                Miscellaneous_Expenses_USD_Reporting_YTD = ( SELECT
                                                              ISNULL(SUM(Miscellaneous_Expenses_USD_Reporting_Monthly_Movement),
                                                              0)
                                                             FROM
                                                              EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER---get sum of measures from prevoius reportingperiod
                                                             WHERE
                                                              LMINNER.SectionReference = LM.SectionReference--join section reference
                                                              AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode --join original currency
                                                              AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                              AND LMINNER.ReportingPeriodNumeric <= LM.ReportingPeriodNumeric--join reporting period
                                                             
                                                           ) ,
                Miscellaneous_Expenses_Original_Reporting_YTD = ( SELECT
                                                              ISNULL(SUM(Miscellaneous_Expenses_Original_Reporting_Monthly_Movement),
                                                              0)
                                                              FROM
                                                              EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER--get sum of measures from prevoius reportingperiod
                                                              WHERE
                                                              LMINNER.SectionReference = LM.SectionReference--join section reference
                                                              AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode--join original currency 
                                                              AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                              AND LMINNER.ReportingPeriodNumeric <= LM.ReportingPeriodNumeric--join reporting period
                                                              ) ,
                Tax_USD_Reporting_YTD = ( SELECT    ISNULL(SUM(Tax_USD_Reporting_Monthly_Movement),
                                                           0)
                                          FROM      EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER--get sum of measures from prevoius reportingperiod
                                          WHERE     LMINNER.SectionReference = LM.SectionReference--join section reference
                                                    AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode--join original currency
                                                    AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                    AND LMINNER.ReportingPeriodNumeric <= LM.ReportingPeriodNumeric--join reporting period
                                          
                                        ) ,
                Tax_Original_Reporting_YTD = ( SELECT   ISNULL(SUM(Tax_Original_Reporting_Monthly_Movement),
                                                              0)
                                               FROM     EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER--get sum of measures from prevoius reportingperiod
                                               WHERE    LMINNER.SectionReference = LM.SectionReference--join section reference
                                                        AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode --join original currency
                                                        AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                        AND LMINNER.ReportingPeriodNumeric <= LM.ReportingPeriodNumeric--join reporting period
                                               
                                             ) ,
                Brokerage_USD_Reporting_YTD = ( SELECT  ISNULL(SUM(Brokerage_USD_Reporting_Monthly_Movement),
                                                              0)
                                                FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER--get sum of measures from prevoius reportingperiod
                                                WHERE   LMINNER.SectionReference = LM.SectionReference--join section reference
                                                        AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode--join original currency
                                                        AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                        AND LMINNER.ReportingPeriodNumeric <= LM.ReportingPeriodNumeric--join reporting period
                                                
                                              ) ,
                Brokerage_Original_Reporting_YTD = ( SELECT ISNULL(SUM(Brokerage_Original_Reporting_Monthly_Movement),
                                                              0)
                                                     FROM   EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER--get sum of measures from prevoius reportingperiod
                                                     WHERE  LMINNER.SectionReference = LM.SectionReference--join section reference
                                                            AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode--join original currency 
                                                            AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                            AND LMINNER.ReportingPeriodNumeric <= LM.ReportingPeriodNumeric--join reporting period
                                                     
                                                   ) ,
                Commission_USD_Reporting_YTD = ( SELECT ISNULL(SUM(Commission_USD_Reporting_Monthly_Movement),
                                                              0)
                                                 FROM   EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER--get sum of measures from prevoius reportingperiod
                                                 WHERE  LMINNER.SectionReference = LM.SectionReference--join section reference
                                                        AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode --join original currency
                                                        AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                        AND LMINNER.ReportingPeriodNumeric <= LM.ReportingPeriodNumeric--join reporting period
                                                 
                                               ) ,
                Commission_Original_Reporting_YTD = ( SELECT  ISNULL(SUM(Commission_Original_Reporting_Monthly_Movement),
                                                              0)
                                                      FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER--get sum of measures from prevoius reportingperiod
                                                      WHERE   LMINNER.SectionReference = LM.SectionReference--join section reference
                                                              AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode--join original currency 
                                                              AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                              AND LMINNER.ReportingPeriodNumeric <= LM.ReportingPeriodNumeric--join reporting period
                                                      
                                                    ) ,
                SignedLinePercentReporting_YTD = ( SELECT   ISNULL(SUM(SignedLinePercentReporting_Monthly_Movement),
                                                              0)
                                                   FROM     EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER--get sum of measures from prevoius reportingperiod
                                                   WHERE    LMINNER.SectionReference = LM.SectionReference--join section reference
                                                            AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode--join original currency 
                                                            AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                            AND LMINNER.ReportingPeriodNumeric <= LM.ReportingPeriodNumeric--join reporting period
                                                   
                                                 )
        FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LM
        WHERE   1 = 1
                AND LM.ReportingPeriodNumeric = @vn_accounting_period--reporting period=accounting period


			

--add PMD data

--pmd adjusted expiry date

		UPDATE EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
		SET pmd_adjusted_policy_expiry_date = DATEADD(dd,1,expirydate)
		WHERE ReportingDate = (@vdt_accounting_date);
		
--update parent child references

		IF OBJECT_ID('tempdb.dbo.#parchild') IS NOT NULL
		BEGIN
			DROP TABLE #parchild;
		END; 

--openbox parent child
--with parchild as
--(
select b.policynumber as policynumber,
a.policynumber as parent_policynumber
INTO #parchild
from edw_preprod.dbo.lookup_lloyds_openbox a
inner join EDW_PREPROD.dbo.lookup_lloyds_openbox b 
on left(a.policynumber,7) = left(b.policynumber,7)  
and right(a.policynumber,1) = right(b.policynumber,1)  
--EDW-5602 start
and (-- search previous year
	cast(substring(a.policynumber,8,2) as integer) = cast(substring(b.policynumber,8,2) as integer) -1 
	-- search -2 years where parent expiry within 90 days of child inception
	or (cast(substring(a.policynumber,8,2) as integer) = cast(substring(b.policynumber,8,2) as integer) -2 
		and datediff(dd, a.expirydate, b.inceptiondate) < 91)
	) --EDW-5602 end
and a.policynumber not like '%/%' and a.policynumber like 'P%'
and b.policynumber not like '%/%' and b.policynumber like 'P%'

union

--tirs parent/child
select 
b.policynumber as policynumber,
a.policynumber as parent_policynumber
from 
edw_preprod.dbo.lookup_lloyds_openbox a
inner join
EDW_PREPROD.dbo.lookup_lloyds_openbox b 
on
left(a.policynumber,5) = left(b.policynumber,5)  
and
cast(right(a.policynumber,4) as integer) = cast(right(b.policynumber,4) as integer) -1 
and
a.businesstype='Assumed' and a.policynumber not like 'P%'
and
b.businesstype='Assumed' and b.policynumber not like 'P%'

union

--genius parent/child
select 
b.policynumber as policynumber,
a.policynumber as parent_policynumber
from 
edw_preprod.dbo.lookup_lloyds_openbox a
inner join
EDW_PREPROD.dbo.lookup_lloyds_openbox b 
on
left(a.policynumber,7) = left(b.policynumber,7)  
and
cast(right(a.policynumber,3) as integer) = cast(right(b.policynumber,3) as integer) -1 
and
a.businesstype='Direct' and a.policynumber like '%/%'
and
b.businesstype='Direct' and b.policynumber like '%/%'
--)

		IF OBJECT_ID('tempdb.dbo.#parchild2') IS NOT NULL
		BEGIN
			DROP TABLE #parchild2;
		END; 

SELECT ob.policynumber 
, p.parent_policynumber as parent_policy_reference
, c.policynumber AS child_policy_reference
, ROW_NUMBER() OVER ( PARTITION BY ob.SectionReference ORDER BY p.parent_policynumber, c.policynumber) AS RowNum
INTO #parchild2
from edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX_monthly ob
left outer join #parchild p on ob.policynumber=p.policynumber
left outer join #parchild c on ob.policynumber=c.parent_policynumber
where ob.ReportingDate = @vdt_accounting_date;
--AND ob.SectionReference IN ('P18106V17AA', 'P18106V19AA', 'P18478N17AA', 'P18478N19AA')

--SELECT * FROM #parchild2 WHERE SectionReference IN ('P18106V17AA', 'P18106V19AA', 'P18478N17AA', 'P18478N19AA')

update ob
set parent_policy_reference = p.parent_policy_reference
,child_policy_reference = p.child_policy_reference
from edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX_monthly ob
left outer join #parchild2 p on ob.policynumber=p.policynumber AND p.RowNum = 1
where ob.ReportingDate = @vdt_accounting_date;

--baseline key field error and pmd renewal flags
update EDW_PREPROD.dbo.lookup_lloyds_openbox_monthly set is_key_field_error=0, is_pmd_renewal=0 where reportingdate=@vdt_accounting_date

--update pricing details
update m
set
is_PMD_renewal=case p.is_pmd_non_renewal when 'N' then 1 else 0 end,
ActualBenchmarkLossRatioPercent=p.Expected_Loss_Ratio_Perc ,
deduction_excess_limit_percent=p.Deductibles_Limits_Perc ,
breadth_of_cover_percent=p.Breadth_of_Cover_Perc ,
other_factors_percent=p.All_Other_Factors_Perc ,
pure_rate_change_percent=p.Pure_Rate_Change_Perc
from 
edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY m,
edw_staging.dbo.TBL_PRICING_PMD p
where 
m.PolicyNumber=p.policynumber collate database_default and
m.reportingdate=@vdt_accounting_date;

--update legacy tirs policies
UPDATE EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
		SET 
		ActualBenchmarkLossRatioPercent=isnull(tirs.lloyds_loss_ratio,0),
		deduction_excess_limit_percent = ISNULL(tirs.Deductibles_Limits, 0),
		breadth_of_cover_percent = ISNULL(tirs.Breadth_of_Cover, 0),
		other_factors_percent = ISNULL(tirs.All_other_Factors, 0),
		pure_rate_change_percent = ISNULL(tirs.Pure_Rate_Change, 0),
		is_PMD_renewal = case upper(tirs.PMD_Renewal) when 'NO' then 0 else 1 end
		FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY llo
		INNER JOIN EDW_PREPROD.lloyds.PMD_Summary_TIRS tirs
			ON llo.PolicyNumber = tirs.TIRS_Policy_No
		where llo.ReportingDate = @vdt_accounting_date 
		and llo.policynumber not in (select policynumber collate database_default from edw_staging.dbo.TBL_PRICING_PMD)
		and llo.yoa='2014';


--look for key field errors
with parent as
(select
ob.policynumber,
coalesce(rs.riskcode collate database_default,ob.riskcode collate database_default) riskcode,
LloydsCountryCode,
OriginalCurrencyCode,
class,
case when branch in (
'AWAC Singapore Lloyds',
'AWAC Miami Lloyds',
'Lloyds',
'Miami Lloyds Coverholder',
'Latin America',
'AWAC Bermuda Lloyds'
) then 'ASC'
else 'NSC'
end as service_co_ind,
case  
when BrokerCode = 'LR0388' then 'JPN' 
when Branch = 'Lloyds China' then 'CHN' 
when Branch = 'AWAC Brussels Lloyds' then 'EU' 
else DistributionChannel end  AS dist_channel
from 
edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY ob left outer join edw_preprod.lloyds.TBL_LLYDS_RISKSPLITS rs
on
ob.PolicyNumber = rs.policynumber 
where
ReportingDate = @vdt_accounting_date),


child as
(select
ob.policynumber,
parent_policy_reference,
coalesce(rs.riskcode collate database_default,ob.riskcode collate database_default) riskcode,
LloydsCountryCode,
OriginalCurrencyCode,
class,
case when branch in (
'AWAC Singapore Lloyds',
'AWAC Miami Lloyds',
'Lloyds',
'Miami Lloyds Coverholder',
'Latin America',
'AWAC Bermuda Lloyds'
) then 'ASC'
else 'NSC'
end as service_co_ind,
case  
when BrokerCode = 'LR0388' then 'JPN' 
when Branch = 'Lloyds China' then 'CHN' 
when Branch = 'AWAC Brussels Lloyds' then 'EU' 
else DistributionChannel end  AS dist_channel
from 
edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY ob left outer join edw_preprod.lloyds.TBL_LLYDS_RISKSPLITS rs 
on
ob.PolicyNumber = rs.policynumber 
where
ReportingDate = @vdt_accounting_date and 
is_PMD_renewal=1 and 
parent_policy_reference is not null) 

update 
edw_preprod.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
set is_key_field_error=1
where policynumber in
(select 
child.PolicyNumber
from
child left outer join parent on
child.parent_policy_reference=parent.policynumber and
child.riskcode=parent.riskcode and
child.LloydsCountryCode = parent.LloydsCountryCode and
child.OriginalCurrencyCode = parent.OriginalCurrencyCode and
child.Class = parent.Class and
child.service_co_ind=parent.service_co_ind and
child.dist_channel=parent.dist_channel
where parent.policynumber is null)
and reportingdate = @vdt_accounting_date;







		

		-- epi_monthly_movement_orig_100
		UPDATE x
   SET x.epi_monthly_movement_orig_100 = y.epi_monthly_movement_orig_100
  FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY x
   INNER JOIN (
    SELECT DISTINCT a.PolicyNumber ,
     a.master_epi_orig_100 , 
     a.ReportingPeriodNumeric ,
     a.agreement_type ,
     a.master_epi_orig_100 - COALESCE(b.master_epi_orig_100,0) epi_monthly_movement_orig_100
    FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY a
     LEFT JOIN EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY b
      ON a.PolicyNumber = b.PolicyNumber
      AND a.agreement_type = b.agreement_type
      AND DATEADD(MONTH,1,b.cutoff_reporting_period_date) = a.cutoff_reporting_period_date
    ) y
   ON x.PolicyNumber = y.PolicyNumber
   AND x.agreement_type = y.agreement_type
   AND x.ReportingPeriodNumeric = y.ReportingPeriodNumeric
  WHERE 1 = 1
   AND x.agreement_type LIKE 'MASTER%'   
   AND x.epi_monthly_movement_orig_100 IS NULL

		-- binder_master_return_ROE and cumulative_binder_master_net_premium_ROE
		UPDATE lkp
			SET binder_master_return_ROE=  CASE 
												WHEN binder_master_policy_currency IN ( 'USD', 'GBP' )
													THEN 1.00
												ELSE 
													CASE 
														WHEN CURR.PMD_EXCHANGE_RATE IS NULL
															THEN CURR_USD.PMD_EXCHANGE_RATE * binder_master_policy_currency_ROE
													ELSE CURR.PMD_EXCHANGE_RATE
												END
											END
				, cumulative_binder_master_net_premium_return_ROE =  CASE 
											WHEN binder_master_policy_currency = 'USD'
												THEN 1.00
											ELSE 
												CURR_USD.PMD_EXCHANGE_RATE
											END
		FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY lkp
			LEFT JOIN SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE CURR
				ON LKP.OriginalCurrencyCode = CURR.CURRENCY_CODE_FROM COLLATE DATABASE_DEFAULT
				AND lkp.YOA = CURR.YOA
			LEFT JOIN SRC_LLOYDS_DB.lkp.LLOYDS_PMD_CURRENCY_EXCHANGE_RATE CURR_USD ON lkp.YOA = CURR_USD.YOA
				AND CURR_USD.CURRENCY_CODE_FROM = 'USD'
		WHERE 1 = 1
			AND lkp.agreement_type LIKE 'MASTER%'
			AND (lkp.binder_master_return_ROE IS NULL
				OR lkp.binder_master_return_ROE = 0)						


/*
(start) (end) code moved from EDW_PREPROD.dbo.usp_lloyds_post_build
*/				
				
		/* script to handle cut off reporting periods N.B THIS CODE NEEDS TO BE AMMENDED SHOULD THE TABLE COLUMNS BE RENAMED, ADDED TO, OR REMOVED */		
		
                SELECT  @vdt_current_date = CONVERT(DATETIME, CONVERT(VARCHAR(10), GETDATE(), 101)) ---get current date

                SELECT  @vs_accounting_period = ReportingMonth
                FROM    [SRC_LLOYDS_DB].[dbo].[tvf_GetReportingPeriodDetails](GETDATE())	

                SELECT  @vn_accounting_period = CAST(( REPLACE(@vs_accounting_period,
                                                              '/', '') ) AS INT)---get accounting period in INT
-- Begin SD-136850
                --SELECT  @vdt_accounting_date = MIN(Date_time) ,
                --        @vs_cut_off_date = CONVERT(VARCHAR, MAX(Date_time), 112)
                --FROM    EARNINGS.dbo.STG_TDS_EP_TIME
                --WHERE   DT_ACCTPERIOD = @vs_accounting_period--get accounting date for the accounting period
        SELECT  @vdt_accounting_date = MIN(LOOKUP_TIME_PERIOD.JoinAPDate) ,
                @vs_cut_off_date =CONVERT(VARCHAR,  MAX(CASE WHEN LOOKUP_TIME_PERIOD.JoinDate='9999-12-31 03:00:00.000' THEN null ELSE [JoinDate] END), 112) 
        FROM    [EDW_PREPROD].[dbo].[LOOKUP_TIME_PERIOD] LOOKUP_TIME_PERIOD
        WHERE   LOOKUP_TIME_PERIOD.period = @vs_accounting_period; --get accounting date for the accounting period
--End SD-136850
		
		
                SELECT DISTINCT
                        MAP_POLICY_DIRECT.PLCY_NBR AS policyno
                INTO    #cutoffpolicies
                FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT ,
                        EDW_PREPROD.WHSUSR.RS_Direct_Underwriting ,
                        EDW_PREPROD.dbo.ATT_PLCY_EDW ,
                        EDW_PREPROD.dbo.MAP_TIME MAP_TIME_ACCOUNTINGPERIOD
                WHERE   MAP_POLICY_DIRECT.BE_ID = RS_Direct_Underwriting.DIRECT_MSTR_PLCY_OID
                        AND ATT_PLCY_EDW.MSTR_PLCY_CD = MAP_POLICY_DIRECT.MSTR_PLCY_CD
                        AND ADJ_ACCT_PERIOD_MONTH__OI <> ACCOUNTING_PERIOD_MONTH__
                        AND MAP_POLICY_DIRECT.BRANCH_NAME like '%lloyds%'
                        AND RS_Direct_Underwriting.ACCOUNTING_PERIOD_MONTH__ = MAP_TIME_ACCOUNTINGPERIOD.BE_ID
                GROUP BY MAP_POLICY_DIRECT.PLCY_NBR
                HAVING  SUM(NETPREMIUMUSD) <> 0;
		
		--insert TIRS cut off policies into the temp table cutoffpolicies table...these are hardcoded until RI in EDW supports cutoff
                INSERT  INTO #cutoffpolicies
                        ( policyno )
                VALUES  ( '129672012' ),
                        ( '129682012' ),
                        ( '129692012' ),
                        ( '129702012' ),
                        ( '130112012' ),
                        ( '130122012' ),
                        ( '130182012' ),
                        ( '130192012' ),
                        ( '130202012' ),
                        ( '130212012' ),
                        ( '130242012' ),
                        ( '139452012' ),
                        ( '139462012' ),
                        ( '139472012' ),
                        ( '139602012' ),
                        ( '139612012' ),
                        ( '139622012' ),
                        ( '139832012' ),
                        ( '139902012' ),
                        ( '139912012' ),
                        ( '139922012' ),
                        ( '139932012' ),
                        ( '139942012' ),
                        ( '139952012' ),
                        ( '139962012' ),
                        ( '139972012' ),
                        ( '139982012' ),
                        ( '139992012' ),
                        ( '140002012' ),
                        ( '140012012' ),
                        ( '140412012' ),
                        ( '140422012' ),
                        ( '140432012' ),
                        ( '140442012' ),
                        ( '140712012' ),
                        ( '140802012' ),
                        ( '150622012' ),
                        ( '150632012' ),
                        ( '150642012' ),
                        ( '150652012' ),
                        ( '150662012' ),
                        ( '150672012' );

		--spoil the cutoff rep date and period for the non cut off policy records
                UPDATE  edw_preprod.dbo.lookup_lloyds_openbox_monthly
                SET     cutoff_reporting_period_numeric = 1000000
                        + reportingperiodnumeric ,
                        cutoff_reporting_period_date = '1-jan-9999'
                WHERE   reportingperiodnumeric < 1000000
                        AND reportingdate = @vdt_accounting_date
                        AND policynumber IN ( SELECT    policyno
                                              FROM      #cutoffpolicies );

		--delete any preexisting cut off records
                DELETE  FROM edw_preprod.dbo.lookup_lloyds_openbox_monthly
                WHERE   policynumber IN ( SELECT    policyno
                                          FROM      #cutoffpolicies )
                        AND cutoff_reporting_period_date = @vdt_accounting_date
                        AND reportingperiodnumeric > 1000000


		--create the other month entries
                INSERT  INTO EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
                        ( ReportingPeriodNumeric ,
                          SectionReference ,
                          OriginalCurrencyCode ,
                          BusinessType ,
                          PolicyNumber ,
                          PolicyStatus ,
                          SectionStatus ,
                          InceptionDate ,
                          ExpiryDate ,
                          BrokerCompany ,
                          AssuredCompany ,
                          ProductGroup ,
                          Department ,
                          Branch ,
                          LloydsLeader1Description ,
                          LloydsLeader2Description ,
                          PUCCode ,
                          PUC ,
                          Underwriter ,
                          WrittenLinePercent ,
                          EstimatedLinePercent ,
                          SignedLinePercent ,
                          Written_Premium_USD ,
                          Written_Premium_Original ,
                          Written_Premium_Net_USD ,
                          Written_Premium_Net_Original ,
                          Ceding_Commission_USD ,
                          Ceding_Commission_Original ,
                          Gross_Brokerage_USD ,
                          Gross_Brokerage_Original ,
                          Miscellaneous_Expenses_USD ,
                          Miscellaneous_Expenses_Original ,
                          Net_Brokerage_USD ,
                          Net_Brokerage_Original ,
                          Survey_Fees_USD ,
                          Survey_Fees_Original ,
                          Tax_USD ,
                          Tax_Original ,
                          Engineering_Fees_USD ,
                          Engineering_Fees_Original ,
                          Brokerage_USD ,
                          Brokerage_Original ,
                          Commission_USD ,
                          Commission_Original ,
                          Written_Premium_USD_100Percent ,
                          Written_Premium_Original_100Percent ,
                          Written_Premium_Net_USD_100Percent ,
                          Written_Premium_Net_Original_100Percent ,
                          Ceding_Commission_USD_100Percent ,
                          Ceding_Commission_Original_100Percent ,
                          Gross_Brokerage_USD_100Percent ,
                          Gross_Brokerage_Original_100Percent ,
                          Miscellaneous_Expenses_USD_100Percent ,
                          Miscellaneous_Expenses_Original_100Percent ,
                          Net_Brokerage_USD_100Percent ,
                          Net_Brokerage_Original_100Percent ,
                          Survey_Fees_USD_100Percent ,
                          Survey_Fees_Original_100Percent ,
                          Tax_USD_100Percent ,
                          Tax_Original_100Percent ,
                          Engineering_Fees_USD_100Percent ,
                          Engineering_Fees_Original_100Percent ,
                          Brokerage_USD_100Percent ,
                          Brokerage_Original_100Percent ,
                          Commission_USD_100Percent ,
                          Commission_Original_100Percent ,
                          Written_Premium_USD_Signed ,
                          Written_Premium_Original_Signed ,
                          Written_Premium_Net_USD_Signed ,
                          Written_Premium_Net_Original_Signed ,
                          Ceding_Commission_USD_Signed ,
                          Ceding_Commission_Original_Signed ,
                          Gross_Brokerage_USD_Signed ,
                          Gross_Brokerage_Original_Signed ,
                          Miscellaneous_Expenses_USD_Signed ,
                          Miscellaneous_Expenses_Original_Signed ,
                          Net_Brokerage_USD_Signed ,
                          Net_Brokerage_Original_Signed ,
                          Survey_Fees_USD_Signed ,
                          Survey_Fees_Original_Signed ,
                          Tax_USD_Signed ,
                          Tax_Original_Signed ,
                          Engineering_Fees_USD_Signed ,
                          Engineering_Fees_Original_Signed ,
                          Brokerage_USD_Signed ,
                          Brokerage_Original_Signed ,
                          Commission_USD_Signed ,
                          Commission_Original_Signed ,
                          Written_Premium_USD_Reporting ,
                          Written_Premium_Original_Reporting ,
                          Written_Premium_Net_USD_Reporting ,
                          Written_Premium_Net_Original_Reporting ,
                          Ceding_Commission_USD_Reporting ,
                          Ceding_Commission_Original_Reporting ,
                          Gross_Brokerage_USD_Reporting ,
                          Gross_Brokerage_Original_Reporting ,
                          Miscellaneous_Expenses_USD_Reporting ,
                          Miscellaneous_Expenses_Original_Reporting ,
                          Net_Brokerage_USD_Reporting ,
                          Net_Brokerage_Original_Reporting ,
                          Survey_Fees_USD_Reporting ,
                          Survey_Fees_Original_Reporting ,
                          Tax_USD_Reporting ,
                          Tax_Original_Reporting ,
                          Engineering_Fees_USD_Reporting ,
                          Engineering_Fees_Original_Reporting ,
                          Brokerage_USD_Reporting ,
                          Brokerage_Original_Reporting ,
                          Commission_USD_Reporting ,
                          Commission_Original_Reporting ,
                          AssuredRegionCode ,
                          AssuredRegionName ,
                          AssuredCountryCode ,
                          AssuredCountryName ,
                          AssuredStateCode ,
                          AssuredStateName ,
                          RiskLocationRegionCode ,
                          RiskLocationRegionName ,
                          RiskLocationCountryCode ,
                          RiskLocationCountryName ,
                          RiskLocationStateCode ,
                          RiskLocationStateName ,
                          LineOfBusinessCode ,
                          LineOfBusinessName ,
                          PolicyTypeCode ,
                          PolicyTypeName ,
                          UMR ,
                          LloydsPolicyTypeCode ,
                          RiskCode ,
                          ProductGroupCode ,
                          DepartmentCode ,
                          COB ,
                          LloydsLeader ,
                          ReportingROE ,
                          LloydsCountryCode ,
                          ReturnPremiumCCY ,
                          BrokerCode ,
                          YOA ,
                          Class ,
                          SingleRiskFlag ,
                          DistributionChannel ,
                          SettlementCurrency ,
                          SettlementExchangeDifference ,
                          FILCode ,
                          FILCode2 ,
                          FILCode4 ,
                          BenchmarkPrice ,
                          SIF_OIF ,
                          ReturnPremiumROE ,
                          BrokerOrderPct ,
                          PolicyPremiumCurrency ,
                          PolicyPremiumROE ,
                          Written_Premium_Policy_100Percent ,
                          Written_Premium_Net_Policy_100Percent ,
                          Written_Premium_Policy ,
                          Written_Premium_Net_Policy ,
                          Written_Premium_Policy_Signed ,
                          Written_Premium_Net_Policy_Signed ,
                          Written_Premium_Policy_Reporting ,
                          Written_Premium_Net_Policy_Reporting ,
                          PolicyLimitCurrency ,
                          PolicyLimitOrig ,
                          PolicyLimitUSD ,
                          PolicyLimitROE ,
                          PolicyExcessOrig ,
                          PolicyExcessUSD ,
                          PolicyExposureOrig_Reporting ,
                          PolicyExposureUSD_Reporting ,
                          ActualSignedLinePercent ,
                          Written_Premium_Return_Reporting ,
                          Written_Premium_Net_Return_Reporting ,
                          Written_Premium_AcquisitionCost_Return_Reporting ,
                          SignedLinePercentReporting ,
                          Written_Premium_Return_Reporting_100Percent ,
                          Written_Premium_Net_Return_Reporting_100Percent ,
                          Written_Premium_Net_CNV_Reporting ,
                          Written_Premium_CNV_Reporting ,
                          Written_Premium_CNV_Reporting_100Percent ,
                          CessionPercentage ,
                          ReturnSettlementROE ,
                          SettlementExchangeDifference_Return_Reporting ,
                          SettlementExchangeDifference_CNV_Reporting ,
                          ReturnSettlementCCY ,
                          ActiveDate ,
                          DeductionPct ,
                          AccountingPeriod ,
                          PolicyRiskLocationCountryName ,
                          PolicyLloydsCountryCode ,
                          TIVCCY ,
                          TIVROE ,
                          TIVOrig ,
                          TIVUSD ,
                          PredictedSettlementCCY ,
                          PredictedSettlementROE ,
                          T2Code ,
                          T9Code ,
                          TrustFundCode ,
                          TrustFundName ,
                          SettlementROE_Signed ,
                          PolicyExposureOrig ,
                          PolicyExposureUSD ,
                          PolicyExposureOrig_Signed ,
                          PolicyExposureUSD_Signed ,
                          SegmentalClassFlag ,
                          SegmentalClass ,
                          SegmentalClassFlagKey ,
                          Written_Premium_Net_Original_Reporting_Monthly_Movement ,
                          PreviousReportingPeriod ,
                          Written_Premium_Net_USD_Reporting_Monthly_Movement ,
                          Written_Premium_Net_Original_Reporting_YTD ,
                          Written_Premium_Net_USD_Reporting_YTD ,
                          ReportingYear ,
                          Written_Premium_USD_Reporting_Monthly_Movement ,
                          Written_Premium_Original_Reporting_Monthly_Movement ,
                          Miscellaneous_Expenses_USD_Reporting_Monthly_Movement ,
                          Miscellaneous_Expenses_Original_Reporting_Monthly_Movement ,
                          Tax_USD_Reporting_Monthly_Movement ,
                          Tax_Original_Reporting_Monthly_Movement ,
                          Brokerage_USD_Reporting_Monthly_Movement ,
                          Brokerage_Original_Reporting_Monthly_Movement ,
                          Commission_USD_Reporting_Monthly_Movement ,
                          Commission_Original_Reporting_Monthly_Movement ,
                          Written_Premium_USD_Reporting_YTD ,
                          Written_Premium_Original_Reporting_YTD ,
                          Miscellaneous_Expenses_USD_Reporting_YTD ,
                          Miscellaneous_Expenses_Original_Reporting_YTD ,
                          Tax_USD_Reporting_YTD ,
                          Tax_Original_Reporting_YTD ,
                          Brokerage_USD_Reporting_YTD ,
                          Brokerage_Original_Reporting_YTD ,
                          Commission_USD_Reporting_YTD ,
                          Commission_Original_Reporting_YTD ,
                          ReportingDate ,
                          ReportingPeriod ,
                          SignedLinePercentReporting_Monthly_Movement ,
                          SignedLinePercentReporting_YTD ,
                          PolicySigningStatus ,
                          ActualBenchmarkLossRatioPercent ,
                          COBBusinessPlanLossRatioPercent ,
						  COBBusinessPlanGrossLossRatioPercent,
                          OnshoreOffshoreFlag ,
                          ICPFlag ,
                          expiring_premium ,
                          deduction_excess_limit_percent ,
                          breadth_of_cover_percent ,
                          other_factors_percent ,
                          change_in_deductions_percent ,
                          pure_rate_change_percent ,
                          current_premium_to_100_percent ,
                          aw_combined_ratio ,
                          parent_pmd_key ,
                          pmd_key ,
                          has_pmd_child ,
                          has_pmd_parent ,
                          is_renewal_data_complete ,
                          pmd_processing_errors_key ,
                          renewal_premium_balancing_item_original_amount ,
                          pmd_adjusted_policy_expiry_date ,
                          section_reference_key ,
                          parent_section_reference_key ,
                          fac_percent ,
                          treaty_percent ,
                          fac_commission_percent ,
                          brokerage_percent ,
                          Written_Premium_AcquisitionCost_Return_CNV_Reporting ,
                          cutoff_reporting_period_date ,
                          cutoff_reporting_period_numeric ,
                          solvency_II_class_desc ,
                          brokergroup ,
                          [is_key_field_error] ,
                          [is_renewal_complete_error] ,
                          [is_starting_premium_missing_error] ,
                          [starting_premium_100] ,
                          [expiring_premium_percent] ,
                          [is_renewal] ,
                          [was_renewed] ,
                          [is_new_buiness] ,
                          [is_PMD_renewal] ,
                          [parent_policy_reference] ,
                          [child_policy_reference] ,
                          agreement_type ,
                          master_policy ,
                          bordereau_frequency ,
                          master_epi_orig_100 ,
                          TypeOfExclusionQualifier ,  -- AR#1258
                          TypeOfTerrorismArrangement ,  -- AR#1258
                          BTRIAEXCLUDED , -- AR#1258
						  CoverholderPIN,
						  renewaltype,
						  reassuredname
                        )
                        ( SELECT    1000000 + reportingperiodnumeric ,
                                    SectionReference ,
                                    OriginalCurrencyCode ,
                                    BusinessType ,
                                    PolicyNumber ,
                                    PolicyStatus ,
                                    SectionStatus ,
                                    InceptionDate ,
                                    ExpiryDate ,
                                    BrokerCompany ,
                                    AssuredCompany ,
                                    ProductGroup ,
                                    Department ,
                                    Branch ,
                                    LloydsLeader1Description ,
                                    LloydsLeader2Description ,
                                    PUCCode ,
                                    PUC ,
                                    Underwriter ,
                                    WrittenLinePercent ,
                                    EstimatedLinePercent ,
                                    SignedLinePercent ,
                                    Written_Premium_USD ,
                                    Written_Premium_Original ,
                                    Written_Premium_Net_USD ,
                                    Written_Premium_Net_Original ,
                                    Ceding_Commission_USD ,
                                    Ceding_Commission_Original ,
                                    Gross_Brokerage_USD ,
                                    Gross_Brokerage_Original ,
                                    Miscellaneous_Expenses_USD ,
                                    Miscellaneous_Expenses_Original ,
                                    Net_Brokerage_USD ,
                                    Net_Brokerage_Original ,
                                    Survey_Fees_USD ,
                                    Survey_Fees_Original ,
                                    Tax_USD ,
                                    Tax_Original ,
                                    Engineering_Fees_USD ,
                                    Engineering_Fees_Original ,
                                    Brokerage_USD ,
                                    Brokerage_Original ,
                                    Commission_USD ,
                                    Commission_Original ,
                                    Written_Premium_USD_100Percent ,
                                    Written_Premium_Original_100Percent ,
                                    Written_Premium_Net_USD_100Percent ,
                                    Written_Premium_Net_Original_100Percent ,
                                    Ceding_Commission_USD_100Percent ,
                                    Ceding_Commission_Original_100Percent ,
                                    Gross_Brokerage_USD_100Percent ,
                                    Gross_Brokerage_Original_100Percent ,
                                    Miscellaneous_Expenses_USD_100Percent ,
                                    Miscellaneous_Expenses_Original_100Percent ,
                                    Net_Brokerage_USD_100Percent ,
                                    Net_Brokerage_Original_100Percent ,
                                    Survey_Fees_USD_100Percent ,
                                    Survey_Fees_Original_100Percent ,
                                    Tax_USD_100Percent ,
                                    Tax_Original_100Percent ,
                                    Engineering_Fees_USD_100Percent ,
                                    Engineering_Fees_Original_100Percent ,
                                    Brokerage_USD_100Percent ,
                                    Brokerage_Original_100Percent ,
                                    Commission_USD_100Percent ,
                                    Commission_Original_100Percent ,
                                    Written_Premium_USD_Signed ,
                                    Written_Premium_Original_Signed ,
                                    Written_Premium_Net_USD_Signed ,
                                    Written_Premium_Net_Original_Signed ,
                                    Ceding_Commission_USD_Signed ,
                                    Ceding_Commission_Original_Signed ,
                                    Gross_Brokerage_USD_Signed ,
                                    Gross_Brokerage_Original_Signed ,
                                    Miscellaneous_Expenses_USD_Signed ,
                                    Miscellaneous_Expenses_Original_Signed ,
                                    Net_Brokerage_USD_Signed ,
                                    Net_Brokerage_Original_Signed ,
                                    Survey_Fees_USD_Signed ,
                                    Survey_Fees_Original_Signed ,
                                    Tax_USD_Signed ,
                                    Tax_Original_Signed ,
                                    Engineering_Fees_USD_Signed ,
                                    Engineering_Fees_Original_Signed ,
                                    Brokerage_USD_Signed ,
                                    Brokerage_Original_Signed ,
                                    Commission_USD_Signed ,
                                    Commission_Original_Signed ,
                                    Written_Premium_USD_Reporting ,
                                    Written_Premium_Original_Reporting ,
                                    Written_Premium_Net_USD_Reporting ,
                                    Written_Premium_Net_Original_Reporting ,
                                    Ceding_Commission_USD_Reporting ,
                                    Ceding_Commission_Original_Reporting ,
                                    Gross_Brokerage_USD_Reporting ,
                                    Gross_Brokerage_Original_Reporting ,
                                    Miscellaneous_Expenses_USD_Reporting ,
                                    Miscellaneous_Expenses_Original_Reporting ,
                                    Net_Brokerage_USD_Reporting ,
                                    Net_Brokerage_Original_Reporting ,
                                    Survey_Fees_USD_Reporting ,
                                    Survey_Fees_Original_Reporting ,
                                    Tax_USD_Reporting ,
                                    Tax_Original_Reporting ,
                                    Engineering_Fees_USD_Reporting ,
                                    Engineering_Fees_Original_Reporting ,
                                    Brokerage_USD_Reporting ,
                                    Brokerage_Original_Reporting ,
                                    Commission_USD_Reporting ,
                                    Commission_Original_Reporting ,
                                    AssuredRegionCode ,
                                    AssuredRegionName ,
                                    AssuredCountryCode ,
                                    AssuredCountryName ,
                                    AssuredStateCode ,
                                    AssuredStateName ,
                                    RiskLocationRegionCode ,
                                    RiskLocationRegionName ,
                                    RiskLocationCountryCode ,
                                    RiskLocationCountryName ,
                                    RiskLocationStateCode ,
                                    RiskLocationStateName ,
                                    LineOfBusinessCode ,
                                    LineOfBusinessName ,
                                    PolicyTypeCode ,
                                    PolicyTypeName ,
                                    UMR ,
                                    LloydsPolicyTypeCode ,
                                    RiskCode ,
                                    ProductGroupCode ,
                                    DepartmentCode ,
                                    COB ,
                                    LloydsLeader ,
                                    ReportingROE ,
                                    LloydsCountryCode ,
                                    ReturnPremiumCCY ,
                                    BrokerCode ,
                                    YOA ,
                                    Class ,
                                    SingleRiskFlag ,
                                    DistributionChannel ,
                                    SettlementCurrency ,
                                    SettlementExchangeDifference ,
                                    FILCode ,
                                    FILCode2 ,
                                    FILCode4 ,
                                    BenchmarkPrice ,
                                    SIF_OIF ,
                                    ReturnPremiumROE ,
                                    BrokerOrderPct ,
                                    PolicyPremiumCurrency ,
                                    PolicyPremiumROE ,
                                    Written_Premium_Policy_100Percent ,
                                    Written_Premium_Net_Policy_100Percent ,
                                    Written_Premium_Policy ,
                                    Written_Premium_Net_Policy ,
                                    Written_Premium_Policy_Signed ,
                                    Written_Premium_Net_Policy_Signed ,
                                    Written_Premium_Policy_Reporting ,
                                    Written_Premium_Net_Policy_Reporting ,
                                    PolicyLimitCurrency ,
                                    PolicyLimitOrig ,
                                    PolicyLimitUSD ,
                                    PolicyLimitROE ,
                                    PolicyExcessOrig ,
                                    PolicyExcessUSD ,
                                    PolicyExposureOrig_Reporting ,
                                    PolicyExposureUSD_Reporting ,
                                    ActualSignedLinePercent ,
                                    Written_Premium_Return_Reporting ,
                                    Written_Premium_Net_Return_Reporting ,
                                    Written_Premium_AcquisitionCost_Return_Reporting ,
                                    SignedLinePercentReporting ,
                                    Written_Premium_Return_Reporting_100Percent ,
                                    Written_Premium_Net_Return_Reporting_100Percent ,
                                    Written_Premium_Net_CNV_Reporting ,
                                    Written_Premium_CNV_Reporting ,
                                    Written_Premium_CNV_Reporting_100Percent ,
                                    CessionPercentage ,
                                    ReturnSettlementROE ,
                                    SettlementExchangeDifference_Return_Reporting ,
                                    SettlementExchangeDifference_CNV_Reporting ,
                                    ReturnSettlementCCY ,
                                    ActiveDate ,
                                    DeductionPct ,
                                    AccountingPeriod ,
                                    PolicyRiskLocationCountryName ,
                                    PolicyLloydsCountryCode ,
                                    TIVCCY ,
                                    TIVROE ,
                                    TIVOrig ,
                                    TIVUSD ,
                                    PredictedSettlementCCY ,
                                    PredictedSettlementROE ,
                                    T2Code ,
                                    T9Code ,
                                    TrustFundCode ,
                                    TrustFundName ,
                                    SettlementROE_Signed ,
                                    PolicyExposureOrig ,
                                    PolicyExposureUSD ,
                                    PolicyExposureOrig_Signed ,
                                    PolicyExposureUSD_Signed ,
                                    SegmentalClassFlag ,
                                    SegmentalClass ,
                                    SegmentalClassFlagKey ,
                                    Written_Premium_Net_Original_Reporting_Monthly_Movement ,
                                    PreviousReportingPeriod ,
                                    Written_Premium_Net_USD_Reporting_Monthly_Movement ,
                                    Written_Premium_Net_Original_Reporting_YTD ,
                                    Written_Premium_Net_USD_Reporting_YTD ,
                                    ReportingYear ,
                                    Written_Premium_USD_Reporting_Monthly_Movement ,
                                    Written_Premium_Original_Reporting_Monthly_Movement ,
                                    Miscellaneous_Expenses_USD_Reporting_Monthly_Movement ,
                                    Miscellaneous_Expenses_Original_Reporting_Monthly_Movement ,
                                    Tax_USD_Reporting_Monthly_Movement ,
                                    Tax_Original_Reporting_Monthly_Movement ,
                                    Brokerage_USD_Reporting_Monthly_Movement ,
                                    Brokerage_Original_Reporting_Monthly_Movement ,
                                    Commission_USD_Reporting_Monthly_Movement ,
                                    Commission_Original_Reporting_Monthly_Movement ,
                                    Written_Premium_USD_Reporting_YTD ,
                                    Written_Premium_Original_Reporting_YTD ,
                                    Miscellaneous_Expenses_USD_Reporting_YTD ,
                                    Miscellaneous_Expenses_Original_Reporting_YTD ,
                                    Tax_USD_Reporting_YTD ,
                                    Tax_Original_Reporting_YTD ,
                                    Brokerage_USD_Reporting_YTD ,
                                    Brokerage_Original_Reporting_YTD ,
                                    Commission_USD_Reporting_YTD ,
                                    Commission_Original_Reporting_YTD ,
                                    '01-jan-9999' AS ReportingDate ,
                                    '9999/01' AS ReportingPeriod ,
                                    SignedLinePercentReporting_Monthly_Movement ,
                                    SignedLinePercentReporting_YTD ,
                                    PolicySigningStatus ,
                                    ActualBenchmarkLossRatioPercent ,
                                    COBBusinessPlanLossRatioPercent ,
									COBBusinessPlanGrossLossRatioPercent,
                                    OnshoreOffshoreFlag ,
                                    ICPFlag ,
                                    expiring_premium ,
                                    deduction_excess_limit_percent ,
                                    breadth_of_cover_percent ,
                                    other_factors_percent ,
                                    change_in_deductions_percent ,
                                    pure_rate_change_percent ,
                                    current_premium_to_100_percent ,
                                    aw_combined_ratio ,
                                    parent_pmd_key ,
                                    pmd_key ,
                                    has_pmd_child ,
                                    has_pmd_parent ,
                                    is_renewal_data_complete ,
                                    pmd_processing_errors_key ,
                                    renewal_premium_balancing_item_original_amount ,
                                    pmd_adjusted_policy_expiry_date ,
                                    section_reference_key ,
                                    parent_section_reference_key ,
                                    fac_percent ,
                                    treaty_percent ,
                                    fac_commission_percent ,
                                    brokerage_percent ,
                                    Written_Premium_AcquisitionCost_Return_CNV_Reporting ,
                                    reportingdate AS cutoff_reporting_period_date ,
                                    reportingperiodnumeric AS cutoff_reporting_period_numeric ,
                                    solvency_II_class_desc ,
                                    brokergroup ,
                                    [is_key_field_error] ,
                                    [is_renewal_complete_error] ,
                                    [is_starting_premium_missing_error] ,
                                    [starting_premium_100] ,
                                    [expiring_premium_percent] ,
                                    [is_renewal] ,
                                    [was_renewed] ,
                                    [is_new_buiness] ,
                                    [is_PMD_renewal] ,
                                    [parent_policy_reference] ,
                                    [child_policy_reference] ,
                                    agreement_type ,
                                    master_policy ,
                                    bordereau_frequency ,
                                    master_epi_orig_100 ,
                                    TypeOfExclusionQualifier ,  -- AR#1258
                                    TypeOfTerrorismArrangement ,  -- AR#1258
                                    BTRIAEXCLUDED , -- AR#1258
									CoverholderPIN,
									renewaltype,
									reassuredname
                          FROM      EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
                          WHERE     reportingperiodnumeric < 1000000
                                    AND policynumber IN ( SELECT
                                                              policyno
                                                          FROM
                                                              #cutoffpolicies )
                                    AND reportingdate = @vdt_accounting_date
                        );						


		--update the movements for the cut off records
				/********************
				Monthly movement columns
				********************/

                UPDATE  LM
                SET     Written_Premium_Net_Original_Reporting_Monthly_Movement = ISNULL(LM.Written_Premium_Net_Original_Reporting,
                                                              0)
                        - ISNULL(LM_PREV.Written_Premium_Net_Original_Reporting,
                                 0) ,
                        Written_Premium_Net_USD_Reporting_Monthly_Movement = ISNULL(LM.Written_Premium_Net_USD_Reporting,
                                                              0)
                        - ISNULL(LM_PREV.Written_Premium_Net_USD_Reporting, 0) ,
                        Written_Premium_USD_Reporting_Monthly_Movement = ISNULL(LM.Written_Premium_USD_Reporting,
                                                              0)
                        - ISNULL(LM_PREV.Written_Premium_USD_Reporting, 0) ,
                        Written_Premium_Original_Reporting_Monthly_Movement = ISNULL(LM.Written_Premium_Original_Reporting,
                                                              0)
                        - ISNULL(LM_PREV.Written_Premium_Original_Reporting, 0) ,
                        Miscellaneous_Expenses_USD_Reporting_Monthly_Movement = ISNULL(LM.Miscellaneous_Expenses_USD_Reporting,
                                                              0)
                        - ISNULL(LM_PREV.Miscellaneous_Expenses_USD_Reporting,
                                 0) ,
                        Miscellaneous_Expenses_Original_Reporting_Monthly_Movement = ISNULL(LM.Miscellaneous_Expenses_Original_Reporting,
                                                              0)
                        - ISNULL(LM_PREV.Miscellaneous_Expenses_Original_Reporting,
                                 0) ,
                        Tax_USD_Reporting_Monthly_Movement = ISNULL(LM.Tax_USD_Reporting,
                                                              0)
                        - ISNULL(LM_PREV.Tax_USD_Reporting, 0) ,
                        Tax_Original_Reporting_Monthly_Movement = ISNULL(LM.Tax_Original_Reporting,
                                                              0)
                        - ISNULL(LM_PREV.Tax_Original_Reporting, 0) ,
                        Brokerage_USD_Reporting_Monthly_Movement = ISNULL(LM.Brokerage_USD_Reporting,
                                                              0)
                        - ISNULL(LM_PREV.Brokerage_USD_Reporting, 0) ,
                        Brokerage_Original_Reporting_Monthly_Movement = ISNULL(LM.Brokerage_Original_Reporting,
                                                              0)
                        - ISNULL(LM_PREV.Brokerage_Original_Reporting, 0) ,
                        Commission_USD_Reporting_Monthly_Movement = ISNULL(LM.Commission_USD_Reporting,
                                                              0)
                        - ISNULL(LM_PREV.Commission_USD_Reporting, 0) ,
                        Commission_Original_Reporting_Monthly_Movement = ISNULL(LM.Commission_Original_Reporting,
                                                              0)
                        - ISNULL(LM_PREV.Commission_Original_Reporting, 0) ,
                        SignedLinePercentReporting_Monthly_Movement = ISNULL(LM.SignedLinePercentReporting,
                                                              0)
                        - ISNULL(LM_PREV.SignedLinePercentReporting, 0)
                FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LM
                        LEFT JOIN ( SELECT  cutoff_Reporting_Period_Numeric ,
                                            SectionReference ,
                                            OriginalCurrencyCode ,
                                            Written_Premium_Net_Original_Reporting ,
                                            Written_Premium_Net_USD_Reporting ,
                                            Written_Premium_USD_Reporting ,
                                            Written_Premium_Original_Reporting ,
                                            Miscellaneous_Expenses_USD_Reporting ,
                                            Miscellaneous_Expenses_Original_Reporting ,
                                            Tax_USD_Reporting ,
                                            Tax_Original_Reporting ,
                                            Brokerage_USD_Reporting ,
                                            Brokerage_Original_Reporting ,
                                            Commission_USD_Reporting ,
                                            Commission_Original_Reporting ,
                                            SignedLinePercentReporting
                                    FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
                                  ) LM_PREV ---get the previous month measures
                        ON LM.PreviousReportingPeriod = LM_PREV.cutoff_Reporting_Period_Numeric---join previous reporting period
                           AND LM.SectionReference = LM_PREV.SectionReference---join previous section reference
                           AND LM.OriginalCurrencyCode = LM_PREV.OriginalCurrencyCode---join previous original currency
                WHERE   LM.policynumber IN ( SELECT policyno
                                             FROM   #cutoffpolicies )
                        AND LM.cutoff_reporting_period_numeric < 1000000; -- dont alter non cut off records

				/************************************
				YTD columns
				************************************/

                UPDATE  LM
                SET     Written_Premium_Net_Original_Reporting_YTD = ( SELECT
                                                              ISNULL(SUM(Written_Premium_Net_Original_Reporting_Monthly_Movement),
                                                              0)
                                                              FROM
                                                              EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER---get sum of measures from prevoius reportingperiod
                                                              WHERE
                                                              LMINNER.SectionReference = LM.SectionReference  --join section reference
                                                              AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode --join original currency
                                                              AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                              AND LMINNER.cutoff_reporting_period_numeric <= LM.cutoff_reporting_period_numeric
                                                              ) ,--join reporting period,
                        Written_Premium_Net_USD_Reporting_YTD = ( SELECT
                                                              ISNULL(SUM(Written_Premium_Net_USD_Reporting_Monthly_Movement),
                                                              0)
                                                              FROM
                                                              EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER---get sum of measures from prevoius reportingperiod
                                                              WHERE
                                                              LMINNER.SectionReference = LM.SectionReference--join section reference
                                                              AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode--join original currency 
                                                              AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                              AND LMINNER.cutoff_reporting_period_numeric <= LM.cutoff_reporting_period_numeric
                                                              ) ,
                        Written_Premium_USD_Reporting_YTD = ( SELECT
                                                              ISNULL(SUM(Written_Premium_USD_Reporting_Monthly_Movement),
                                                              0)
                                                              FROM
                                                              EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER---get sum of measures from prevoius reportingperiod
                                                              WHERE
                                                              LMINNER.SectionReference = LM.SectionReference--join section reference
                                                              AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode --join original currency
                                                              AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                              AND LMINNER.cutoff_reporting_period_numeric <= LM.cutoff_reporting_period_numeric
                                                            ) ,
                        Written_Premium_Original_Reporting_YTD = ( SELECT
                                                              ISNULL(SUM(Written_Premium_Original_Reporting_Monthly_Movement),
                                                              0)
                                                              FROM
                                                              EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER---get sum of measures from prevoius reportingperiod
                                                              WHERE
                                                              LMINNER.SectionReference = LM.SectionReference--join section reference
                                                              AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode  --join original currency
                                                              AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                              AND LMINNER.cutoff_reporting_period_numeric <= LM.cutoff_reporting_period_numeric
                                                              ) ,
                        Miscellaneous_Expenses_USD_Reporting_YTD = ( SELECT
                                                              ISNULL(SUM(Miscellaneous_Expenses_USD_Reporting_Monthly_Movement),
                                                              0)
                                                              FROM
                                                              EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER---get sum of measures from prevoius reportingperiod
                                                              WHERE
                                                              LMINNER.SectionReference = LM.SectionReference--join section reference
                                                              AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode --join original currency
                                                              AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                              AND LMINNER.cutoff_reporting_period_numeric <= LM.cutoff_reporting_period_numeric
                                                              ) ,
                        Miscellaneous_Expenses_Original_Reporting_YTD = ( SELECT
                                                              ISNULL(SUM(Miscellaneous_Expenses_Original_Reporting_Monthly_Movement),
                                                              0)
                                                              FROM
                                                              EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER--get sum of measures from prevoius reportingperiod
                                                              WHERE
                                                              LMINNER.SectionReference = LM.SectionReference--join section reference
                                                              AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode--join original currency 
                                                              AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                              AND LMINNER.cutoff_reporting_period_numeric <= LM.cutoff_reporting_period_numeric
                                                              ) ,
                        Tax_USD_Reporting_YTD = ( SELECT    ISNULL(SUM(Tax_USD_Reporting_Monthly_Movement),
                                                              0)
                                                  FROM      EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER--get sum of measures from prevoius reportingperiod
                                                  WHERE     LMINNER.SectionReference = LM.SectionReference--join section reference
                                                            AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode--join original currency
                                                            AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                            AND LMINNER.cutoff_reporting_period_numeric <= LM.cutoff_reporting_period_numeric
                                                ) ,
                        Tax_Original_Reporting_YTD = ( SELECT ISNULL(SUM(Tax_Original_Reporting_Monthly_Movement),
                                                              0)
                                                       FROM   EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER--get sum of measures from prevoius reportingperiod
                                                       WHERE  LMINNER.SectionReference = LM.SectionReference--join section reference
                                                              AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode --join original currency
                                                              AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                              AND LMINNER.cutoff_reporting_period_numeric <= LM.cutoff_reporting_period_numeric
                                                     ) ,
                        Brokerage_USD_Reporting_YTD = ( SELECT
                                                              ISNULL(SUM(Brokerage_USD_Reporting_Monthly_Movement),
                                                              0)
                                                        FROM  EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER--get sum of measures from prevoius reportingperiod
                                                        WHERE LMINNER.SectionReference = LM.SectionReference--join section reference
                                                              AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode--join original currency
                                                              AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                              AND LMINNER.cutoff_reporting_period_numeric <= LM.cutoff_reporting_period_numeric
                                                      ) ,
                        Brokerage_Original_Reporting_YTD = ( SELECT
                                                              ISNULL(SUM(Brokerage_Original_Reporting_Monthly_Movement),
                                                              0)
                                                             FROM
                                                              EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER--get sum of measures from prevoius reportingperiod
                                                             WHERE
                                                              LMINNER.SectionReference = LM.SectionReference--join section reference
                                                              AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode--join original currency 
                                                              AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                              AND LMINNER.cutoff_reporting_period_numeric <= LM.cutoff_reporting_period_numeric
                                                           ) ,
                        Commission_USD_Reporting_YTD = ( SELECT
                                                              ISNULL(SUM(Commission_USD_Reporting_Monthly_Movement),
                                                              0)
                                                         FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER--get sum of measures from prevoius reportingperiod
                                                         WHERE
                                                              LMINNER.SectionReference = LM.SectionReference--join section reference
                                                              AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode --join original currency
                                                              AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                              AND LMINNER.cutoff_reporting_period_numeric <= LM.cutoff_reporting_period_numeric
                                                       ) ,
                        Commission_Original_Reporting_YTD = ( SELECT
                                                              ISNULL(SUM(Commission_Original_Reporting_Monthly_Movement),
                                                              0)
                                                              FROM
                                                              EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER--get sum of measures from prevoius reportingperiod
                                                              WHERE
                                                              LMINNER.SectionReference = LM.SectionReference--join section reference
                                                              AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode--join original currency 
                                                              AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                              AND LMINNER.cutoff_reporting_period_numeric <= LM.cutoff_reporting_period_numeric
                                                            ) ,
                        SignedLinePercentReporting_YTD = ( SELECT
                                                              ISNULL(SUM(SignedLinePercentReporting_Monthly_Movement),
                                                              0)
                                                           FROM
                                                              EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LMINNER--get sum of measures from prevoius reportingperiod
                                                           WHERE
                                                              LMINNER.SectionReference = LM.SectionReference--join section reference
                                                              AND LMINNER.OriginalCurrencyCode = LM.OriginalCurrencyCode--join original currency 
                                                              AND LMINNER.ReportingYear = LM.ReportingYear--join reporting year
                                                              AND LMINNER.cutoff_reporting_period_numeric <= LM.cutoff_reporting_period_numeric
                                                         )
                FROM    EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LM
                WHERE   LM.policynumber IN ( SELECT policyno
                                             FROM   #cutoffpolicies )
                        AND cutoff_reporting_period_numeric < 1000000; -- dont alter non cut off records
        
                DROP TABLE #cutoffpolicies;

				
		/* end of script to handle cut off reporting periods*/	

		DECLARE @PeriodNumeric INT
		SELECT @PeriodNumeric=FORMAT(current_partition_date,'yyyyMM')  FROM EDW_PREPROD.dbo.partition_manager

		UPDATE x
			SET x.cumulative_binder_master_net_premium_USD = ISNULL(y.Written_Premium_Net_USD,0)
		FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY x
			LEFT JOIN (
		SELECT master_policy, SUM(Written_Premium_Net_USD) AS Written_Premium_Net_USD FROM
			(
				SELECT master_policy ,
					SUM(Written_Premium_Net_USD) Written_Premium_Net_USD
				FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY 
				WHERE ReportingPeriodNumeric=@PeriodNumeric
					AND agreement_type NOT LIKE 'MASTER%'
				GROUP BY master_policy 
				UNION ALL
				SELECT PolicyNumber AS master_policy,
					SUM(Written_Premium_Net_USD) Written_Premium_Net_USD
				FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY 
				WHERE ReportingPeriodNumeric=@PeriodNumeric
					AND agreement_type  LIKE 'MASTER%'
				GROUP BY PolicyNumber
			) TotalPrem
		GROUP BY 	master_policy
				) y
			ON x.PolicyNumber = y.master_policy
		WHERE 
			reportingperiodnumeric=@PeriodNumeric
			AND x.agreement_type LIKE 'MASTER%'
/*
(end) code moved from EDW_PREPROD.dbo.usp_lloyds_post_build
*/				

		/*Update UMR in ATT_PLCY_EDW for OpenBox policies*/
		UPDATE ATT
		SET BrokerUMR = UMR
		FROM 
		EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
		JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ATT ON PolicyNumber = ATT.PLCY_NBR
		WHERE  UMR is not NULL
		and POLICY_SOURCE='OPENBOX'
		--SD-292632 Add  period filter to get correct UMR for current period else will have old period UMR 
		AND reportingPeriodNumeric = @PeriodNumeric  
		/* End of Logic */

		--SD-225292: additional update for master policy reportingroe
		update EDW_PREPROD.dbo.lookup_lloyds_openbox_monthly
		set
		reportingroe=binder_master_policy_currency_roe,
		returnpremiumroe=binder_master_return_roe
		where
		reportingperiodnumeric=@PeriodNumeric and
		agreement_type is not null and
		isnull(reportingroe,0)=0 and
		binder_master_policy_currency=originalcurrencycode
			
						
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
        /*Update etl_controller:*/
                       
        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = NULL,
            @pn_max_processed_event_id = @v_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @v_process_end_datetime = CURRENT_TIMESTAMP

        SET @v_user_message = 'Error: Updating LOOKUP_LLOYDS_OPENBOX_MONTHLY between '
            + CAST(@v_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@v_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

        EXEC etl.dbo.update_etl_controller @ps_process_name = @v_process_name,
            @pn_rows_processed = @v_rows_processed,
            @pdt_process_start_datetime = @v_process_start_datetime,
            @pdt_data_datetime = @v_data_datetime,
            @pdt_process_end_datetime = @v_process_end_datetime,
            @pn_error_number = @v_error, @ps_comment = @v_user_message,
            @pn_max_processed_event_id = @v_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @v_process_name,
            @object_name = @v_object_name, @user_message = @v_user_message,
            @status = 0, @remedy = 'Contact EDW team'

			/*Raise error to SQL Agent*/

        SET @v_user_message = ERROR_MESSAGE() ;
        SET @v_error_severity = ERROR_SEVERITY() ;
        SET @v_error_state = ERROR_STATE() ;

        RAISERROR ( @v_user_message, @v_error_severity, @v_error_state )
			
    END CATCH	

