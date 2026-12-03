-- Database: SRC_LLOYDS_DB
-- Schema: SSIS
-- Procedure: usp_LLYDS_TBL_Claim_Llyds_Create


CREATE PROCEDURE [SSIS].[usp_LLYDS_TBL_Claim_Llyds_Create]
AS /**********************************************************************************************************
**     Name:    usp_LLYDS_TBL_Claim_Llyds_Create
**     Desc:    Populates Consolidated table EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS with LLOYDS AND TIRS data	
**     Tables:  
** 				EDW_PREPROD.dbo.TBL_CLAIM_LLYDS
**
**		Date:       Author:         Description:
**		----------	------------    -------------------------------------
**		07/26/2011	Emil Pinkhasov  Initial Version 
**      07/26/2011	Emil Pinkhasov  Create table TBL_Claim_Llyds
**		07/27/2011	Jeff Devine		Cleaned up and put in Proc Template
**		08/17/2011	Jeff Devine		Added changes per modifications to template
**		08/30/2011	Rohit Motiani	Removed superflous joins and conditions
**		09/11/2011	Rohit Motiani	Included document type='Portfolio'
**		10/03/2011	Rohit Motiani	Modified query for OB Assumed Claims
**		10/09/2011	Rohit Motiani	Added RANK() functions for TIRS='N' Claims Reserves only to get records for Max accounted to date.
									Note there can be more than one record for the same accounted to date and hence a RANK()
									function as opposed to a ROWNUMBER()
**		10/10/2011	Rohit Motiani	Modified OB Assumed Indemnity and Fee. Added exists claims for lclaimmoveentkey and 
									ltransactionkey									
**		10/10/2011	Rohit Motiani	Modified Loss Description field to pull Cat description based on Gideon's email
**		04/10/2012	Simon Assender	Changed Rank function to get rid of the manual hacks. With Paul Creedon
**    	10/17/2012	rmm				added filter CLAIM_TOTAL_PAID <> 16200
**		10/25/2012	Paul Creedon	Corrected logic for TIRS externally handled claims
**		12/07/2012	Simon Assender	Added Miami Lloyds Coverholder by changing all references to MAP_CONTRACT.RPT_OFF_NAME to RPT_OFF_CD and values 10, 15
**		03/26/2013	Paul Creedon	Removed existing data hack as the underlying issue has been resolved upstream
**		31/12/2015	Kevin Broderick	Added criteria to OB Direct load to prevent Procede records leaking in.
**		28/01/2015	Kevin Broderick Reassign claim on sec ref 213673426 to C version of policy
*********************************************************************************************************/

    SET NOCOUNT ON
    SET ANSI_WARNINGS OFF 
	
	
    IF EXISTS ( SELECT  *
                FROM    EDW_PREPROD.DBO.SYSOBJECTS
                WHERE   NAME = 'TBL_CLAIM_LLYDS' ) 
        BEGIN
            TRUNCATE TABLE EDW_PREPROD.LLOYDS.TBL_CLAIM_LLYDS
        END

	
    DECLARE @v_process_name VARCHAR(100) ,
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
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.'
        + OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

			/* Logic starts here */
	
			UPDATE EDW_PREPROD.WHSUSR.RS_RI_CLAIMS 
			SET CNTRCT_SEC_OID = '213673426'
			WHERE TRANSACTION_REFERENCE = 'E425A928-D3B0-4EAC-BB60-91F84189293E'
	

---build the work tables for TIRS externally handled claims

--indemnity

--check for existence of temporary work tables and delete if ness
IF OBJECT_ID('tempdb..#tirstemp') IS NOT NULL EXEC('drop table #tirstemp');
IF OBJECT_ID('tempdb..#tirstemp2') IS NOT NULL EXEC('drop table #tirstemp2');
IF OBJECT_ID('tempdb..#tirstemp3') IS NOT NULL EXEC('drop table #tirstemp3');
 
SELECT 
PolicySource ,
BusinessType ,
PolicyNumber ,
PolicySectionReference ,
ClaimsReference ,
EventCode ,
DateClaimAdvised ,
sum(TotalOutstandingSettlement) as TotalOutstandingSettlement ,
sum(TotalOutstandingOriginal) as TotalOutstandingOriginal ,
sum(TotalOutstandingUSD) as TotalOutstandingUSD ,
sum(TotalPaidSettlement) as TotalPaidSettlement ,
sum(TotalPaidOriginal) as TotalPaidOriginal ,
sum(TotalPaidUSD) as TotalPaidUSD ,
sum(TotalIncurredSettlement) as TotalIncurredSettlement ,
sum(TotalIncurredOriginal) as TotalIncurredOriginal ,
sum(TotalIncurredUSD) as TotalIncurredUSD ,
lClaimMovementKey ,
SettROE,
SettCurrCode,
PaidROEOrig,
OrigCurrCode,
ReserveROEOrig,
ReserveCurrCode,
ReserveROESett ,
ClaimMovementDate ,
isRI ,
RIOverride ,
sum(AuthNetLossAndALAEPaid) as AuthNetLossAndALAEPaid ,
-- Fee
sum(LAE) as LAE ,
sum(LAEUSD) as LAEUSD ,
-- Indemnity 
sum(IndemnityTIRSOriginal) as IndemnityTIRSOriginal ,
sum(IndemnityTIRSUSD) AS IndemnityTIRSUSD ,
CatCode ,
DateOfLoss ,
SeverityCode ,
TIRSCurrencyCodeSett ,
TIRSCurrencyCodeOrig ,
TIRSCurrencyCodeReserve ,
PaymentTypeCode ,
LossDescription ,
ClaimsProcessedFlag ,
TIRSRegistratedDate ,
ExternalLossFlag,
acct_to_dt,
accounting_period_key,
accounting_period_date,
insert_datetime,
row_number() over (partition by policynumber,OrigCurrCode order by ClaimMovementDate) as row
into #tirstemp
from
      (SELECT DISTINCT
      'TIRS' AS PolicySource ,
      'Assumed' AS BusinessType ,
      CASE
        WHEN MAP_CONTRACT.CONTRACT_REFERENCE <> ''
        THEN MAP_CONTRACT.CONTRACT_REFERENCE
        ELSE MAP_CONTRACT.CONTRACT_NBR
      END AS PolicyNumber ,
	  MAP_CONTRACT.SECTION_REFERENCE AS PolicySectionReference ,
      RANK() OVER ( PARTITION BY MAP_CONTRACT.CONTRACT_NBR, MAP_REGT_DT.K2PERIOD_OF_TIME,TIRS_ROE.K1CURRENCY_CODE ORDER BY MAP_ACCT_TO_DT.K2PERIOD_OF_TIME DESC ) AS RowNum ,
      'NA' AS ClaimsReference ,
      'NA' AS EventCode ,
      '01/01/1900' AS DateClaimAdvised ,
      CONVERT(DECIMAL(20,2), 0) AS TotalOutstandingSettlement ,
      CAST(FACT_ACCT.OS_LOSS AS DECIMAL(20,2)) AS TotalOutstandingOriginal ,--FACT_ACCT.OS_LOSS_EXP
      CAST(FACT_ACCT.OS_LOSS_USD AS DECIMAL(20,2)) AS TotalOutstandingUSD ,--FACT_ACCT.OS_LOSS_EXP_USD
      CONVERT(DECIMAL(20,2), 0) AS TotalPaidSettlement ,
      CONVERT(DECIMAL(20,2), 0) AS TotalPaidOriginal ,
      CONVERT(DECIMAL(20,2), 0) AS TotalPaidUSD ,
      CONVERT(DECIMAL(20,2), 0) AS TotalIncurredSettlement ,
      FACT_ACCT.OS_LOSS AS TotalIncurredOriginal ,--FACT_ACCT.OS_LOSS_EXP
      FACT_ACCT.OS_LOSS_USD AS TotalIncurredUSD ,--FACT_ACCT.OS_LOSS_EXP_USD
      '' AS lClaimMovementKey ,
      SettROE = CAST(CASE
        WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
        THEN 1
        ELSE 0
        END AS NUMERIC(18,
        7)) ,
      SettCurrCode = CAST(TIRS_ROE.K1CURRENCY_CODE AS VARCHAR(10)) ,
      PaidROEOrig = CAST(CASE
        WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
        THEN 1
        ELSE 0
        END AS NUMERIC(18,
        7)) ,
      OrigCurrCode = CAST(TIRS_ROE.K1CURRENCY_CODE AS VARCHAR(10)) ,
      ReserveROEOrig = CAST(CASE
        WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
        THEN 1
        ELSE 0
        END AS NUMERIC(18,
        7)) ,
      ReserveCurrCode = CAST(TIRS_ROE.K1CURRENCY_CODE AS VARCHAR(10)) ,
      ReserveROESett = CAST(CASE
        WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
        THEN 1
        ELSE 0
        END AS NUMERIC(18,
        7)) ,
      MAP_REGT_DT.K2PERIOD_OF_TIME AS ClaimMovementDate ,
      CONVERT(BIT, NULL) AS isRI ,
      0 AS RIOverride ,
      CONVERT(DECIMAL(20,2), 0) AS AuthNetLossAndALAEPaid ,
      -- Fee
      CONVERT(DECIMAL(20,2), 0) AS LAE ,
      CONVERT(DECIMAL(20,2), 0) AS LAEUSD ,
      -- Indemnity 
      CONVERT(DECIMAL(20,2), 0) AS IndemnityTIRSOriginal ,
      CONVERT(DECIMAL(20,2), 0) AS IndemnityTIRSUSD ,
      CAST('' AS VARCHAR(10)) AS CatCode ,
      '01/01/1900' AS DateOfLoss ,
      'NA' AS SeverityCode ,
      TIRSCurrencyCodeSett = CAST(TIRS_ROE.TIRS_CURRENCY_CODE AS VARCHAR(10)) ,--CAST('NA' AS VARCHAR(10))
      TIRSCurrencyCodeOrig = CAST(TIRS_ROE.TIRS_CURRENCY_CODE AS VARCHAR(10)) ,--CAST('NA' AS VARCHAR(10))
      TIRSCurrencyCodeReserve = CAST(TIRS_ROE.TIRS_CURRENCY_CODE AS VARCHAR(10)) ,--CAST('NA' AS VARCHAR(10))
      'Indemnity' AS PaymentTypeCode ,--'Fee'
      'NA' AS LossDescription ,
      MAP_CONTRACT.CLMS_PROCSS_CLM_DEPT AS ClaimsProcessedFlag ,
      MAP_REGT_DT.K2PERIOD_OF_TIME AS TIRSRegistratedDate ,
      1 AS ExternalLossFlag
      ,FACT_ACCT.DOCUMENT_NUMBER,
      MAP_ACCT_TO_DT.K2PERIOD_OF_TIME as acct_to_dt,
	  ap.accounting_period_key AS accounting_period_key,
 	  mt_regdate.K2PERIOD_OF_TIME AS accounting_period_date,
	  mt_regdate.K2PERIOD_OF_TIME AS insert_datetime
      FROM      
      EDW_PREPROD.WHSUSR.RS_RI_Acct FACT_ACCT
      INNER JOIN EDW_PREPROD.dbo.MAP_TIME MAP_ACCT_TO_DT 
      ON MAP_ACCT_TO_DT.BE_ID = FACT_ACCT.TIRS_ACCT_ACCT_TO_DAY__OI
      INNER JOIN EDW_PREPROD.dbo.MAP_TIME MAP_REGT_DT 
      ON MAP_REGT_DT.BE_ID = FACT_ACCT.TIRS_ACCT_RGTN_DAY__OID
      INNER JOIN EDW_PREPROD.dbo.MAP_TIRS_ACCT_DOC_TYP MAP_DOCUMENT_TYPE
      ON FACT_ACCT.TIRS_ACCT_DOC_TYP_OID = MAP_DOCUMENT_TYPE.BE_ID
      INNER JOIN EDW_PREPROD.dbo.MAP_CONTRACT_edw MAP_CONTRACT
      ON FACT_ACCT.CONTRACT_OID = MAP_CONTRACT.BE_ID 
      INNER JOIN EDW_PREPROD.dbo.ATT_CNTRCT_SEC ATT_CNTRCT_SEC 
      ON ATT_CNTRCT_SEC.BE_ID = MAP_CONTRACT.CNTRCT_SEC
      INNER JOIN EDW_PREPROD..MAP_TIRS_ORIG_CURR oc 
      ON oc.BE_ID = FACT_ACCT.TIRS_ORIG_TIRS_ORIG_CURR_
      INNER JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE TIRS_ROE
      ON TIRS_ROE.TIRS_CURRENCY_CODE = oc.TIRS_ORIG_CURR_CD
	  INNER JOIN EDW_PREPROD.dbo.MAP_TIME mt_regdate
	  ON mt_regdate.BE_ID = FACT_ACCT.TIRS_ACCT_RGTN_DAY__OID
	  INNER JOIN Insight.dbo.accounting_periods ap
		ON mt_regdate.K2PERIOD_OF_TIME = ap.accounting_period_start_date
      WHERE     
      MAP_CONTRACT.START_DATE <= GETDATE()       
      AND MAP_CONTRACT.END_DATE > GETDATE()
      AND ATT_CNTRCT_SEC.START_DATE <= GETDATE()
      AND ATT_CNTRCT_SEC.END_DATE > GETDATE()
      AND MAP_CONTRACT.CLMS_PROCSS_CLM_DEPT = 'N' -- Get only external claims
      AND MAP_DOCUMENT_TYPE.TIRS_ACCT_DOC_TYP_NAME IN ('Reported','Portfolio' )
      AND ( MAP_CONTRACT.PLCY_SRC = 'TIRS'
      AND MAP_CONTRACT.RPT_OFF_CD in ('10', '15', '16')) --Get TIRS Lloyds
      AND oc.end_date = '9999-12-31') tirs
where 
rownum =1 --only select the rows 1st in the ranking
group by
PolicySource ,
BusinessType ,
PolicyNumber ,
PolicySectionReference ,
ClaimsReference ,
EventCode ,
DateClaimAdvised ,
lClaimMovementKey ,
SettROE,
SettCurrCode,
PaidROEOrig,
OrigCurrCode,
ReserveROEOrig,
ReserveCurrCode,
ReserveROESett ,
ClaimMovementDate ,
isRI ,
RIOverride ,
CatCode ,
DateOfLoss ,
SeverityCode ,
TIRSCurrencyCodeSett ,
TIRSCurrencyCodeOrig ,
TIRSCurrencyCodeReserve ,
PaymentTypeCode ,
LossDescription ,
ClaimsProcessedFlag ,
TIRSRegistratedDate ,
ExternalLossFlag
,acct_to_dt,
accounting_period_key,
accounting_period_date,
insert_datetime;

--select the outstanding amounts into the work table #tirstemp2
select 
row_number() over (partition by a.policynumber,a.OrigCurrCode order by a.ClaimMovementDate) as row,
a.policynumber as policynumber,
a.policysectionreference as policysectionreference,
a.OrigCurrCode as OrigCurrCode,
a.ClaimMovementDate,
0 as TotalOutstandingSettlement,
sum(case when b.claimmovementdate <= a.claimmovementdate then b.totaloutstandingoriginal else 0 end) as TotalOutstandingOriginal,
sum(case when b.claimmovementdate <= a.claimmovementdate then b.TotalOutstandingUSD else 0 end) as TotalOutstandingUSD,
0 as TotalPaidSettlement,
0 as TotalPaidOriginal,
0 as TotalPaidUSD,
0 as TotalIncurredSettlement,
sum(case when b.claimmovementdate <= a.claimmovementdate then b.TotalIncurredOriginal else 0 end) as TotalIncurredOriginal,
sum(case when b.claimmovementdate <= a.claimmovementdate then b.TotalIncurredUSD else 0 end) as TotalIncurredUSD,
0 as AuthNetLossAndALAEPaid,
0 as LAE,
0 as LAEUSD,
0 as IndemnityTIRSOriginal,
0 as IndemnityTIRSUSD,
a.PolicySource ,
a.BusinessType ,
a.ClaimsReference ,
a.EventCode ,
a.DateClaimAdvised ,
a.lClaimMovementKey ,
a.SettROE,
a.SettCurrCode,
a.PaidROEOrig,
a.ReserveROEOrig,
a.ReserveCurrCode,
a.ReserveROESett ,
a.isRI ,
a.RIOverride ,
a.CatCode ,
a.DateOfLoss ,
a.SeverityCode ,
a.TIRSCurrencyCodeSett ,
a.TIRSCurrencyCodeOrig ,
a.TIRSCurrencyCodeReserve ,
a.PaymentTypeCode ,
a.LossDescription ,
a.ClaimsProcessedFlag ,
a.TIRSRegistratedDate ,
a.ExternalLossFlag,
a.acct_to_dt,
a.accounting_period_key,
a.accounting_period_date,
a.insert_datetime
into #tirstemp2
from #tirstemp a
inner join #tirstemp b 
on a.policynumber=b.policynumber 
	AND a.PolicySectionReference = b.PolicySectionReference
	AND a.OrigCurrCode=b.OrigCurrCode 
	AND a.acct_to_dt=b.acct_to_dt
inner join
        (select distinct --this query finds the max accounted to date for each record, this should already be taken care of, but the existing logic couldnt handle 133092011 as it too and fro acc periods
        a.policynumber as policynumber,
		a.policysectionreference AS policysectionreference ,
        a.OrigCurrCode as ccy,
        a.ClaimMovementDate,
        max(b.acct_to_dt) over (partition by a.policynumber,a.OrigCurrCode,a.claimmovementdate) as max_acct_dt
        from #tirstemp a
        inner join #tirstemp b 
        on a.policynumber=b.policynumber and
        a.OrigCurrCode=b.OrigCurrCode and b.row <= a.row) max
on max.policynumber= a.policynumber AND max.policysectionreference = a.policysectionreference and max.ccy=a.origcurrcode and max.claimmovementdate=a.claimmovementdate and max.max_acct_dt=a.acct_to_dt
group by
a.policynumber ,
a.policysectionreference ,
a.OrigCurrCode ,
a.ClaimMovementDate,
a.PolicySource ,
a.BusinessType ,
a.ClaimsReference ,
a.EventCode ,
a.DateClaimAdvised ,
a.lClaimMovementKey ,
a.SettROE,
a.SettCurrCode,
a.PaidROEOrig,
a.ReserveROEOrig,
a.ReserveCurrCode,
a.ReserveROESett ,
a.isRI ,
a.RIOverride ,
a.CatCode ,
a.DateOfLoss ,
a.SeverityCode ,
a.TIRSCurrencyCodeSett ,
a.TIRSCurrencyCodeOrig ,
a.TIRSCurrencyCodeReserve ,
a.PaymentTypeCode ,
a.LossDescription ,
a.ClaimsProcessedFlag ,
a.TIRSRegistratedDate ,
a.ExternalLossFlag,
a.acct_to_dt,
a.accounting_period_key,
a.accounting_period_date,
a.insert_datetime


  
--calculate the movement amounts by self joining on the previous rownum
select 
a.PolicySource ,
a.BusinessType ,
a.policynumber ,
a.policysectionreference ,
a.ClaimsReference ,
a.EventCode ,
a.DateClaimAdvised ,
0 as TotalOutstandingSettlement,
sum(isnull(a.TotalOutstandingOriginal,0) - isnull(b.TotalOutstandingOriginal,0)) as TotalOutstandingOriginal,
sum(isnull(a.TotalOutstandingUSD,0) - isnull(b.TotalOutstandingUSD,0)) as TotalOutstandingUSD,
0 as TotalPaidSettlement,
0 as TotalPaidOriginal,
0 as TotalPaidUSD,
0 as TotalIncurredSettlement,
sum(isnull(a.TotalIncurredOriginal,0) - isnull(b.TotalIncurredOriginal,0)) as TotalIncurredOriginal,
sum(isnull(a.TotalIncurredUSD,0) - isnull(b.TotalIncurredUSD,0)) as TotalIncurredUSD,
a.lClaimMovementKey ,
a.SettROE,
a.SettCurrCode,
a.PaidROEOrig,
a.OrigCurrCode,
a.ReserveROEOrig,
a.ReserveCurrCode,
a.ReserveROESett ,
a.ClaimMovementDate,
a.isRI ,
a.RIOverride ,
0 as AuthNetLossAndALAEPaid,
0 as LAE,
0 as LAEUSD,
0 as IndemnityTIRSOriginal,
0 as IndemnityTIRSUSD,
a.CatCode ,
a.DateOfLoss ,
a.SeverityCode ,
a.TIRSCurrencyCodeSett ,
a.TIRSCurrencyCodeOrig ,
a.TIRSCurrencyCodeReserve ,
a.PaymentTypeCode ,
a.LossDescription ,
a.ClaimsProcessedFlag ,
a.TIRSRegistratedDate ,
a.ExternalLossFlag,
a.accounting_period_key,
a.accounting_period_date,
a.insert_datetime,
0 as document_number
into #tirstemp3
from
#tirstemp2 a 
left outer join #tirstemp2 b 
on a.policynumber=b.policynumber 
	AND a.policysectionreference = b.policysectionreference 
	AND a.OrigCurrCode=b.OrigCurrCode 
	AND a.row=b.row+1 --join to itself on the previous row
group by
a.policynumber ,
a.policysectionreference ,
a.OrigCurrCode ,
a.ClaimMovementDate,
a.PolicySource ,
a.BusinessType ,
a.ClaimsReference ,
a.EventCode ,
a.DateClaimAdvised ,
a.lClaimMovementKey ,
a.SettROE,
a.SettCurrCode,
a.PaidROEOrig,
a.ReserveROEOrig,
a.ReserveCurrCode,
a.ReserveROESett ,
a.isRI ,
a.RIOverride ,
a.CatCode ,
a.DateOfLoss ,
a.SeverityCode ,
a.TIRSCurrencyCodeSett ,
a.TIRSCurrencyCodeOrig ,
a.TIRSCurrencyCodeReserve ,
a.PaymentTypeCode ,
a.LossDescription ,
a.ClaimsProcessedFlag ,
a.TIRSRegistratedDate ,
a.ExternalLossFlag,
a.accounting_period_key,
a.accounting_period_date,
a.insert_datetime;   

--Fee

--check for existence of temporary work tables and delete if ness
IF OBJECT_ID('tempdb..#tirstemp4') IS NOT NULL EXEC('drop table #tirstemp4');
IF OBJECT_ID('tempdb..#tirstemp5') IS NOT NULL EXEC('drop table #tirstemp5');
IF OBJECT_ID('tempdb..#tirstemp6') IS NOT NULL EXEC('drop table #tirstemp6');
 
SELECT 
PolicySource ,
BusinessType ,
PolicyNumber ,
policysectionreference ,
ClaimsReference ,
EventCode ,
DateClaimAdvised ,
sum(TotalOutstandingSettlement) as TotalOutstandingSettlement ,
sum(TotalOutstandingOriginal) as TotalOutstandingOriginal ,
sum(TotalOutstandingUSD) as TotalOutstandingUSD ,
sum(TotalPaidSettlement) as TotalPaidSettlement ,
sum(TotalPaidOriginal) as TotalPaidOriginal ,
sum(TotalPaidUSD) as TotalPaidUSD ,
sum(TotalIncurredSettlement) as TotalIncurredSettlement ,
sum(TotalIncurredOriginal) as TotalIncurredOriginal ,
sum(TotalIncurredUSD) as TotalIncurredUSD ,
lClaimMovementKey ,
SettROE,
SettCurrCode,
PaidROEOrig,
OrigCurrCode,
ReserveROEOrig,
ReserveCurrCode,
ReserveROESett ,
ClaimMovementDate ,
isRI ,
RIOverride ,
sum(AuthNetLossAndALAEPaid) as AuthNetLossAndALAEPaid ,
-- Fee
sum(LAE) as LAE ,
sum(LAEUSD) as LAEUSD ,
-- Indemnity 
sum(IndemnityTIRSOriginal) as IndemnityTIRSOriginal ,
sum(IndemnityTIRSUSD) AS IndemnityTIRSUSD ,
CatCode ,
DateOfLoss ,
SeverityCode ,
TIRSCurrencyCodeSett ,
TIRSCurrencyCodeOrig ,
TIRSCurrencyCodeReserve ,
PaymentTypeCode ,
LossDescription ,
ClaimsProcessedFlag ,
TIRSRegistratedDate ,
ExternalLossFlag,
acct_to_dt,
accounting_period_key,
accounting_period_date,
insert_datetime
,row_number() over (partition by policynumber,OrigCurrCode order by ClaimMovementDate) as row
into #tirstemp4
from
      (SELECT DISTINCT
      'TIRS' AS PolicySource ,
      'Assumed' AS BusinessType ,
      CASE
        WHEN MAP_CONTRACT.CONTRACT_REFERENCE <> ''
        THEN MAP_CONTRACT.CONTRACT_REFERENCE
        ELSE MAP_CONTRACT.CONTRACT_NBR
      END AS PolicyNumber ,
	  MAP_CONTRACT.SECTION_REFERENCE AS policysectionreference ,
      RANK() OVER ( PARTITION BY MAP_CONTRACT.CONTRACT_NBR, MAP_REGT_DT.K2PERIOD_OF_TIME,TIRS_ROE.K1CURRENCY_CODE ORDER BY MAP_ACCT_TO_DT.K2PERIOD_OF_TIME DESC ) AS RowNum ,
      'NA' AS ClaimsReference ,
      'NA' AS EventCode ,
      '01/01/1900' AS DateClaimAdvised ,
      CONVERT(DECIMAL(20,2), 0) AS TotalOutstandingSettlement ,
      CAST(FACT_ACCT.OS_LOSS_EXP AS DECIMAL(20,2)) AS TotalOutstandingOriginal ,
      CAST(FACT_ACCT.OS_LOSS_EXP_USD AS DECIMAL(20,2)) AS TotalOutstandingUSD ,
      CONVERT(DECIMAL(20,2), 0) AS TotalPaidSettlement ,
      CONVERT(DECIMAL(20,2), 0) AS TotalPaidOriginal ,
      CONVERT(DECIMAL(20,2), 0) AS TotalPaidUSD ,
      CONVERT(DECIMAL(20,2), 0) AS TotalIncurredSettlement ,
      FACT_ACCT.OS_LOSS_EXP AS TotalIncurredOriginal ,
      FACT_ACCT.OS_LOSS_EXP_USD AS TotalIncurredUSD ,
      '' AS lClaimMovementKey ,
      SettROE = CAST(CASE
        WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
        THEN 1
        ELSE 0
        END AS NUMERIC(18,
        7)) ,
      SettCurrCode = CAST(TIRS_ROE.K1CURRENCY_CODE AS VARCHAR(10)) ,
      PaidROEOrig = CAST(CASE
        WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
        THEN 1
        ELSE 0
        END AS NUMERIC(18,
        7)) ,
      OrigCurrCode = CAST(TIRS_ROE.K1CURRENCY_CODE AS VARCHAR(10)) ,
      ReserveROEOrig = CAST(CASE
        WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
        THEN 1
        ELSE 0
        END AS NUMERIC(18,
        7)) ,
      ReserveCurrCode = CAST(TIRS_ROE.K1CURRENCY_CODE AS VARCHAR(10)) ,
      ReserveROESett = CAST(CASE
        WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
        THEN 1
        ELSE 0
        END AS NUMERIC(18,
        7)) ,
      MAP_REGT_DT.K2PERIOD_OF_TIME AS ClaimMovementDate ,
      CONVERT(BIT, NULL) AS isRI ,
      0 AS RIOverride ,
      CONVERT(DECIMAL(20,2), 0) AS AuthNetLossAndALAEPaid ,
      -- Fee
      CONVERT(DECIMAL(20,2), 0) AS LAE ,
      CONVERT(DECIMAL(20,2), 0) AS LAEUSD ,
      -- Indemnity 
      CONVERT(DECIMAL(20,2), 0) AS IndemnityTIRSOriginal ,
      CONVERT(DECIMAL(20,2), 0) AS IndemnityTIRSUSD ,
      CAST('' AS VARCHAR(10)) AS CatCode ,
      '01/01/1900' AS DateOfLoss ,
      'NA' AS SeverityCode ,
      TIRSCurrencyCodeSett = CAST('NA' AS VARCHAR(10)) ,
      TIRSCurrencyCodeOrig = CAST('NA' AS VARCHAR(10)) ,
      TIRSCurrencyCodeReserve = CAST('NA' AS VARCHAR(10)) ,
      'Fee' AS PaymentTypeCode ,
      'NA' AS LossDescription ,
      MAP_CONTRACT.CLMS_PROCSS_CLM_DEPT AS ClaimsProcessedFlag ,
      MAP_REGT_DT.K2PERIOD_OF_TIME AS TIRSRegistratedDate ,
      1 AS ExternalLossFlag
      ,FACT_ACCT.DOCUMENT_NUMBER,
      MAP_ACCT_TO_DT.K2PERIOD_OF_TIME as acct_to_dt,
	  ap.accounting_period_key AS accounting_period_key,
 	  mt_regdate.K2PERIOD_OF_TIME AS accounting_period_date,
	  mt_regdate.K2PERIOD_OF_TIME AS insert_datetime
      FROM      
      EDW_PREPROD.WHSUSR.RS_RI_Acct FACT_ACCT
      INNER JOIN EDW_PREPROD.dbo.MAP_TIME MAP_ACCT_TO_DT 
      ON MAP_ACCT_TO_DT.BE_ID = FACT_ACCT.TIRS_ACCT_ACCT_TO_DAY__OI
      INNER JOIN EDW_PREPROD.dbo.MAP_TIME MAP_REGT_DT 
      ON MAP_REGT_DT.BE_ID = FACT_ACCT.TIRS_ACCT_RGTN_DAY__OID
      INNER JOIN EDW_PREPROD.dbo.MAP_TIRS_ACCT_DOC_TYP MAP_DOCUMENT_TYPE
      ON FACT_ACCT.TIRS_ACCT_DOC_TYP_OID = MAP_DOCUMENT_TYPE.BE_ID
      INNER JOIN EDW_PREPROD.dbo.map_contract_edw MAP_CONTRACT 
      ON FACT_ACCT.CONTRACT_OID = MAP_CONTRACT.BE_ID 
      INNER JOIN EDW_PREPROD.dbo.ATT_CNTRCT_SEC ATT_CNTRCT_SEC 
      ON ATT_CNTRCT_SEC.BE_ID = MAP_CONTRACT.CNTRCT_SEC
      INNER JOIN EDW_PREPROD..MAP_TIRS_ORIG_CURR oc 
      ON oc.BE_ID = FACT_ACCT.TIRS_ORIG_TIRS_ORIG_CURR_
      INNER JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE TIRS_ROE
      ON TIRS_ROE.TIRS_CURRENCY_CODE = oc.TIRS_ORIG_CURR_CD
	  INNER JOIN EDW_PREPROD.dbo.MAP_TIME mt_regdate
	  ON mt_regdate.BE_ID = FACT_ACCT.TIRS_ACCT_RGTN_DAY__OID
	  INNER JOIN Insight.dbo.accounting_periods ap
		ON mt_regdate.K2PERIOD_OF_TIME = ap.accounting_period_start_date
      WHERE     
      MAP_CONTRACT.START_DATE <= GETDATE()       
      AND MAP_CONTRACT.END_DATE > GETDATE()
      AND ATT_CNTRCT_SEC.START_DATE <= GETDATE()
      AND ATT_CNTRCT_SEC.END_DATE > GETDATE()
      AND MAP_CONTRACT.CLMS_PROCSS_CLM_DEPT = 'N' -- Get only external claims
      AND MAP_DOCUMENT_TYPE.TIRS_ACCT_DOC_TYP_NAME IN ('Reported','Portfolio' )
      AND ( MAP_CONTRACT.PLCY_SRC = 'TIRS'
      AND MAP_CONTRACT.RPT_OFF_CD in ('10', '15', '16')) --Get TIRS Lloyds
      AND oc.end_date = '9999-12-31') tirs
where 
rownum =1 --only select the rows 1st in the ranking
group by
PolicySource ,
BusinessType ,
PolicyNumber ,
policysectionreference ,
ClaimsReference ,
EventCode ,
DateClaimAdvised ,
lClaimMovementKey ,
SettROE,
SettCurrCode,
PaidROEOrig,
OrigCurrCode,
ReserveROEOrig,
ReserveCurrCode,
ReserveROESett ,
ClaimMovementDate ,
isRI ,
RIOverride ,
CatCode ,
DateOfLoss ,
SeverityCode ,
TIRSCurrencyCodeSett ,
TIRSCurrencyCodeOrig ,
TIRSCurrencyCodeReserve ,
PaymentTypeCode ,
LossDescription ,
ClaimsProcessedFlag ,
TIRSRegistratedDate ,
ExternalLossFlag
,acct_to_dt,
accounting_period_key,
accounting_period_date,
insert_datetime;

--select the outstanding amounts into the work table #tirstemp5
select 
row_number() over (partition by a.policynumber,a.OrigCurrCode order by a.ClaimMovementDate) as row,
a.policynumber as policynumber,
a.policysectionreference AS policysectionreference ,
a.OrigCurrCode as OrigCurrCode,
a.ClaimMovementDate,
0 as TotalOutstandingSettlement,
sum(case when b.claimmovementdate <= a.claimmovementdate then b.totaloutstandingoriginal else 0 end) as TotalOutstandingOriginal,
sum(case when b.claimmovementdate <= a.claimmovementdate then b.TotalOutstandingUSD else 0 end) as TotalOutstandingUSD,
0 as TotalPaidSettlement,
0 as TotalPaidOriginal,
0 as TotalPaidUSD,
0 as TotalIncurredSettlement,
sum(case when b.claimmovementdate <= a.claimmovementdate then b.TotalIncurredOriginal else 0 end) as TotalIncurredOriginal,
sum(case when b.claimmovementdate <= a.claimmovementdate then b.TotalIncurredUSD else 0 end) as TotalIncurredUSD,
0 as AuthNetLossAndALAEPaid,
0 as LAE,
0 as LAEUSD,
0 as IndemnityTIRSOriginal,
0 as IndemnityTIRSUSD,
a.PolicySource ,
a.BusinessType ,
a.ClaimsReference ,
a.EventCode ,
a.DateClaimAdvised ,
a.lClaimMovementKey ,
a.SettROE,
a.SettCurrCode,
a.PaidROEOrig,
a.ReserveROEOrig,
a.ReserveCurrCode,
a.ReserveROESett ,
a.isRI ,
a.RIOverride ,
a.CatCode ,
a.DateOfLoss ,
a.SeverityCode ,
a.TIRSCurrencyCodeSett ,
a.TIRSCurrencyCodeOrig ,
a.TIRSCurrencyCodeReserve ,
a.PaymentTypeCode ,
a.LossDescription ,
a.ClaimsProcessedFlag ,
a.TIRSRegistratedDate ,
a.ExternalLossFlag,
a.acct_to_dt,
a.accounting_period_key,
a.accounting_period_date,
a.insert_datetime
into #tirstemp5
from #tirstemp4 a
inner join #tirstemp4 b 
on a.policynumber=b.policynumber 
	AND a.policysectionreference = b.policysectionreference
	AND a.OrigCurrCode=b.OrigCurrCode 
	AND a.acct_to_dt=b.acct_to_dt
inner join
        (select distinct --this query finds the max accounted to date for each record, this should already be taken care of, but the existing logic couldnt handle 133092011 as it too and fro acc periods
        a.policynumber as policynumber,
		a.policysectionreference as policysectionreference,
        a.OrigCurrCode as ccy,
        a.ClaimMovementDate,
        max(b.acct_to_dt) over (partition by a.policynumber,a.OrigCurrCode,a.claimmovementdate) as max_acct_dt
        from #tirstemp4 a
        inner join #tirstemp4 b 
        on a.policynumber=b.policynumber and
        a.OrigCurrCode=b.OrigCurrCode and b.row <= a.row) max
on max.policynumber= a.policynumber AND MAX.policysectionreference = a.policysectionreference and max.ccy=a.origcurrcode and max.claimmovementdate=a.claimmovementdate and max.max_acct_dt=a.acct_to_dt
group by
a.policynumber ,
a.policysectionreference ,
a.OrigCurrCode ,
a.ClaimMovementDate,
a.PolicySource ,
a.BusinessType ,
a.ClaimsReference ,
a.EventCode ,
a.DateClaimAdvised ,
a.lClaimMovementKey ,
a.SettROE,
a.SettCurrCode,
a.PaidROEOrig,
a.ReserveROEOrig,
a.ReserveCurrCode,
a.ReserveROESett ,
a.isRI ,
a.RIOverride ,
a.CatCode ,
a.DateOfLoss ,
a.SeverityCode ,
a.TIRSCurrencyCodeSett ,
a.TIRSCurrencyCodeOrig ,
a.TIRSCurrencyCodeReserve ,
a.PaymentTypeCode ,
a.LossDescription ,
a.ClaimsProcessedFlag ,
a.TIRSRegistratedDate ,
a.ExternalLossFlag,
a.acct_to_dt,
a.accounting_period_key,
a.accounting_period_date,
a.insert_datetime


  
--calculate the movement amounts by self joining on the previous rownum
select 
a.PolicySource ,
a.BusinessType ,
a.policynumber ,
a.policysectionreference ,
a.ClaimsReference ,
a.EventCode ,
a.DateClaimAdvised ,
0 as TotalOutstandingSettlement,
sum(isnull(a.TotalOutstandingOriginal,0) - isnull(b.TotalOutstandingOriginal,0)) as TotalOutstandingOriginal,
sum(isnull(a.TotalOutstandingUSD,0) - isnull(b.TotalOutstandingUSD,0)) as TotalOutstandingUSD,
0 as TotalPaidSettlement,
0 as TotalPaidOriginal,
0 as TotalPaidUSD,
0 as TotalIncurredSettlement,
sum(isnull(a.TotalIncurredOriginal,0) - isnull(b.TotalIncurredOriginal,0)) as TotalIncurredOriginal,
sum(isnull(a.TotalIncurredUSD,0) - isnull(b.TotalIncurredUSD,0)) as TotalIncurredUSD,
a.lClaimMovementKey ,
a.SettROE,
a.SettCurrCode,
a.PaidROEOrig,
a.OrigCurrCode,
a.ReserveROEOrig,
a.ReserveCurrCode,
a.ReserveROESett ,
a.ClaimMovementDate,
a.isRI ,
a.RIOverride ,
0 as AuthNetLossAndALAEPaid,
0 as LAE,
0 as LAEUSD,
0 as IndemnityTIRSOriginal,
0 as IndemnityTIRSUSD,
a.CatCode ,
a.DateOfLoss ,
a.SeverityCode ,
a.TIRSCurrencyCodeSett ,
a.TIRSCurrencyCodeOrig ,
a.TIRSCurrencyCodeReserve ,
a.PaymentTypeCode ,
a.LossDescription ,
a.ClaimsProcessedFlag ,
a.TIRSRegistratedDate ,
a.ExternalLossFlag,
a.accounting_period_key,
a.accounting_period_date,
a.insert_datetime,
0 as document_number
into #tirstemp6
from
#tirstemp5 a 
left outer join #tirstemp5 b 
on a.policynumber=b.policynumber AND a.policysectionreference = b.policysectionreference and a.OrigCurrCode=b.OrigCurrCode and a.row=b.row+1 --join to itself on the previous row
group by
a.policynumber ,
a.policysectionreference ,
a.OrigCurrCode ,
a.ClaimMovementDate,
a.PolicySource ,
a.BusinessType ,
a.ClaimsReference ,
a.EventCode ,
a.DateClaimAdvised ,
a.lClaimMovementKey ,
a.SettROE,
a.SettCurrCode,
a.PaidROEOrig,
a.ReserveROEOrig,
a.ReserveCurrCode,
a.ReserveROESett ,
a.isRI ,
a.RIOverride ,
a.CatCode ,
a.DateOfLoss ,
a.SeverityCode ,
a.TIRSCurrencyCodeSett ,
a.TIRSCurrencyCodeOrig ,
a.TIRSCurrencyCodeReserve ,
a.PaymentTypeCode ,
a.LossDescription ,
a.ClaimsProcessedFlag ,
a.TIRSRegistratedDate ,
a.ExternalLossFlag,
a.accounting_period_key,
a.accounting_period_date,
a.insert_datetime;

--End of building work tables for TIRS externally handled claims

        
		INSERT  INTO EDW_PREPROD.lloyds.TBL_CLAIM_LLYDS
                ( PolicySource ,
                  BusinessType ,
                  PolicyNumber ,
				  PolicySectionReference ,
                  ClaimsReference ,
                  EventCode ,
                  DateClaimAdvised ,
                  TotalOutstandingSettlement ,
                  TotalOutstandingOriginal ,
                  TotalOutstandingUSD ,
                  TotalPaidSettlement ,
                  TotalPaidOriginal ,
                  TotalPaidUSD ,
                  TotalIncurredSettlement ,
                  TotalIncurredOriginal ,
                  TotalIncurredUSD ,
                  lClaimMovementKey ,
                  SettROE ,
                  SettCurrCode ,
                  PaidROEOrig ,
                  OrigCurrCode ,
                  ReserveROEOrig ,
                  ReserveCurrCode ,
                  ReserveROESett ,
                  ClaimMovementDate ,
                  isRI ,
                  RIOverride ,
                  AuthNetLossAndALAEPaid ,
                  LAE ,
                  LAEUSD ,
                  IndemnityTIRSOriginal ,
                  IndemnityTIRSUSD ,
                  CatCode ,
                  DateOfLoss ,
                  SeverityCode ,
                  TIRSCurrencyCodeSett ,
                  TIRSCurrencyCodeOrig ,
                  TIRSCurrencyCodeReserve ,
                  PaymentTypeCode ,
                  LossDescription ,
                  ClaimsProcessedFlag ,
                  TIRSRegistratedDate -- only for TIRS External 
                  ,
                  ExternalLossFlag ,
                  document_number,
				  claim_handler,
				  claim_status,
				  accounting_period_key,
 				  accounting_period_date,
				  insert_datetime
					
                )
                SELECT  *
                FROM    ( SELECT    'OPENBOX' AS PolicySource ,
                                    'Direct' AS BusinessType ,
                                    ISNULL(T2.PLCY_NBR, '') AS PolicyNumber ,
									t2.SECT_TYPE AS PolicySectionReference ,
                                    ISNULL(MAP_CLM.CLM_MSTR_REF, '') AS ClaimsReference ,
                                    CONVERT(VARCHAR(10), '') AS EventCode ,
                                    MAP_CLM.ADVSD_DT AS DateClaimAdvised ,-- date, WHEN claim first time reported
                                    RS_Direct_Claims.MVMT_AMT_SETT AS TotalOutstandingSettlement ,
                                    RS_Direct_Claims.MVMT_AMT AS TotalOutstandingOriginal ,
                                    RS_Direct_Claims.MVMT_AMT_USD AS TotalOutstandingUSD ,
                                    CASE WHEN SUBSTRING(RS_Direct_Claims.CLM_TXN_HDR,
                                                        4, 2) <> 'RI'
                                         THEN RS_Direct_Claims.CLM_PD_SETT
                                         ELSE RS_Direct_Claims.CLM_PD_RI_SETT
                                    END AS TotalPaidSettlement ,
                                    CASE WHEN SUBSTRING(RS_Direct_Claims.CLM_TXN_HDR,
                                                        4, 2) <> 'RI'
                                         THEN RS_Direct_Claims.CLM_PD_ORIG
                                         ELSE RS_Direct_Claims.CLM_PD_RI_ORIG
                                    END AS TotalPaidOriginal ,
                                    CASE WHEN SUBSTRING(RS_Direct_Claims.CLM_TXN_HDR,
                                                        4, 2) <> 'RI'
                                         THEN RS_Direct_Claims.CLM_PD_USD
                                         ELSE RS_Direct_Claims.CLM_PD_RI_USD
                                    END AS TotalPaidUSD ,
                                    CONVERT(DECIMAL(20, 2), 0) AS TotalIncurredSettlement ,
                                    CONVERT(DECIMAL(20, 2), 0) AS TotalIncurredOriginal ,
                                    CONVERT(DECIMAL(20, 2), 0) AS TotalIncurredUSD ,
                                    RS_Direct_Claims.lClaimMovementKey AS lClaimMovementKey ,
                                    CONVERT(NUMERIC(18, 8), NULL) AS SettROE ,
                                    CONVERT(VARCHAR(10), '-9999') COLLATE Latin1_General_CI_AI AS SettCurrCode ,
                                    CONVERT(NUMERIC(18, 8), NULL) AS PaidROEOrig ,
                                    CONVERT(VARCHAR(10), '-9999') COLLATE Latin1_General_CI_AI AS OrigCurrCode ,
                                    CONVERT(NUMERIC(18, 8), NULL) AS ReserveROEOrig ,
                                    CONVERT(VARCHAR(10), '-9999') COLLATE Latin1_General_CI_AI AS ReserveCurrCode ,
                                    CONVERT(NUMERIC(18, 8), NULL) AS ReserveROESett ,
                                    CONVERT(DATETIME, '01/01/1900') AS ClaimMovementDate ,
                                    CASE WHEN SUBSTRING(RS_Direct_Claims.CLM_TXN_HDR,
                                                        4, 2) <> 'RI' THEN 0
                                         ELSE 1
                                    END AS isRI ,
                                    CASE WHEN SUBSTRING(RS_Direct_Claims.CLM_TXN_HDR,
                                                        4, 2) <> 'RI' THEN 0
                                         ELSE 0
                                    END AS RIOverride , -- always keep 0 for now
                                    CASE WHEN SUBSTRING(RS_Direct_Claims.CLM_TXN_HDR,
                                                        4, 2) <> 'RI'
                                         THEN ( RS_Direct_Claims.CLM_IND_PD_ORIG
                                                + RS_Direct_Claims.CLM_EXP_PD_ORIG )
                                         ELSE ( RS_Direct_Claims.CLM_IND_PD_RI_ORIG
                                                + RS_Direct_Claims.CLM_EXP_PD_RI_ORIG )
                                    END AS AuthNetLossAndALAEPaid ,
                                    CASE WHEN SUBSTRING(RS_Direct_Claims.CLM_TXN_HDR,
                                                        4, 2) <> 'RI'
                                         THEN ( RS_Direct_Claims.CLM_DEF_PD_ORIG
                                                + RS_Direct_Claims.CLM_LIT_PD_ORIG
                                                + RS_Direct_Claims.CLM_LEG_PD_ORIG
                                                + RS_Direct_Claims.CLM_ALAE_PD_ORIG )
                                         ELSE ( RS_Direct_Claims.CLM_DEF_PD_RI_ORIG
                                                + RS_Direct_Claims.CLM_LIT_PD_RI_ORIG
                                                + RS_Direct_Claims.CLM_LEG_PD_RI_ORIG
                                                + RS_Direct_Claims.CLM_ALAE_PD_RI_ORIG )
                                    END AS LAE ,
                                    CASE WHEN SUBSTRING(RS_Direct_Claims.CLM_TXN_HDR,
                                                        4, 2) <> 'RI'
                                         THEN ( RS_Direct_Claims.CLM_DEF_PD_USD
                                                + RS_Direct_Claims.CLM_LIT_PD_USD
                                                + RS_Direct_Claims.CLM_LEG_PD_USD
                                                + RS_Direct_Claims.CLM_ALAE_PD_USD )
                                         ELSE ( RS_Direct_Claims.CLM_DEF_PD_RI_USD
                                                + RS_Direct_Claims.CLM_LIT_PD_RI_USD
                                                + RS_Direct_Claims.CLM_LEG_PD_RI_USD
                                                + RS_Direct_Claims.CLM_ALAE_PD_RI_USD )
                                    END AS LAEUSD ,
                                    0.00 AS IndemnityTIRSOriginal ,
                                    0.00 AS IndemnityTIRSUSD ,
                                    MAP_CLM.CAT_CD AS CatCode ,
                                    MAP_CLM.DT_LOSS_FROM AS DateOfLoss ,
                                    '' AS SeverityCode ,
                                    '' AS TIRSCurrencyCodeSett ,
                                    '' AS TIRSCurrencyCodeOrig ,
                                    '' AS TIRSCurrencyCodeReserve ,
                                    '' AS PaymentTypeCode ,
                                    MAP_CLM.CAT_DESC AS LossDescription ,
                                    '' AS ClaimsProcessedFlag ,
                                    CONVERT(DATETIME, '01/01/1900') AS TIRSRegistratedDate ,
                                    NULL AS ExternalLossFlag ,
                                    NULL AS document_number,
									MAP_CLM.CLM_HNDLR_NAME as claim_handler,
									MAP_CLM.CLM_STAT_NAME as claim_status,
									NULL AS accounting_period_key,
 									NULL AS accounting_period_date,
									NULL AS insert_datetime
                          FROM      ( SELECT    MAP_CLM.MSTR_PLCY_PARENT ,
                                                MAP_CLM.ADVSD_DT ,
                                                MAP_CLM.BE_ID AS BE_ID ,
                                                MAP_CLM.CLM_MSTR_REF AS CLM_MSTR_REF ,
                                                MAP_CLM.LVL1_CAT_CD CAT_CD ,
                                                MAP_CLM.LVL1_CAT_NAME AS CAT_DESC ,
                                                MAP_CLM.DT_LOSS_FROM DT_LOSS_FROM,
												MAP_CLM.CLM_HNDLR_NAME,
												MAP_CLM.CLM_STAT_NAME
                                      FROM      EDW_PREPROD.dbo.MAP_CLM_EDW MAP_CLM
                                      WHERE     MAP_CLM.clm_mstr_ref <> '-9999'
                                                AND MAP_CLM.CLM_SECT <> '$NOOID' -- Only records out of this condition
                                      
                                    ) MAP_CLM
                                    LEFT OUTER JOIN -- Get LOB NAME
			( ( SELECT  MAP_POLICY_DIRECT.BE_ID AS BE_ID ,
                        MAP_POLICY_DIRECT.LOB_NAME AS LOB_NAME ,
                        MAP_POLICY_DIRECT.PLCY_NBR AS PLCY_NBR ,
						MAP_POLICY_DIRECT.SECT_TYPE AS SECT_TYPE 
                FROM    EDW_PREPROD.dbo.MAP_POLICY_DIRECT MAP_POLICY_DIRECT 
                        INNER JOIN EDW_PREPROD.dbo.ATT_COV_EDW ATT_PLCY_COV_DIRECT
							ON MAP_POLICY_DIRECT.COV = ATT_PLCY_COV_DIRECT.BE_ID
						INNER JOIN EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_EDW ATT_PLCY_SECT_DET_DIRECT 
							ON MAP_POLICY_DIRECT.PLCY_SECT_DET = ATT_PLCY_SECT_DET_DIRECT.BE_ID
                WHERE   
                        ATT_PLCY_COV_DIRECT.START_DATE <= GETDATE()
                        AND ATT_PLCY_COV_DIRECT.END_DATE > GETDATE()
                        AND ATT_PLCY_SECT_DET_DIRECT.START_DATE <= GETDATE()
                        AND ATT_PLCY_SECT_DET_DIRECT.END_DATE > GETDATE()      
              ) T2
              INNER JOIN -- GET Direct AND Ceded Claims
              EDW_PREPROD.WHSUSR.RS_Direct_Claim RS_Direct_Claims ON T2.BE_ID = RS_Direct_Claims.DIRECT_MSTR_PLCY_OID
            ) ON MAP_CLM.BE_ID = RS_Direct_Claims.CLM_SECT_OID
                          WHERE     RS_Direct_Claims.DIRECT_MSTR_PLCY_OID LIKE 'LSD%' and CLM_TXN_HDR not like 'PROCEDE%'	-- Only OB Policies
						  AND RS_Direct_Claims.lClaimMovementKey IS NOT NULL


			-- Assumed Claims:Indemnity OPENBOX
                          UNION ALL
                          SELECT    'OPENBOX' AS PolicySource ,
                                    'Assumed' AS BusinessType ,
                                    CASE WHEN MAP_CONTRACT.CONTRACT_REFERENCE <> ''
                                         THEN MAP_CONTRACT.CONTRACT_REFERENCE
                                         ELSE MAP_CONTRACT.CONTRACT_NBR
                                    END AS PolicyNumber ,
									MAP_CONTRACT.SECTION_REFERENCE AS PolicySectionReference ,
                                    CASE WHEN ( CASE WHEN MAP_CONTRACT.CONTRACT_REFERENCE <> ''
                                                     THEN MAP_CONTRACT.CONTRACT_REFERENCE
                                                     ELSE MAP_CONTRACT.CONTRACT_NBR
                                                END ) NOT LIKE 'P%'
                                         THEN MAP_CLAIMS.TIRS_CLM_CD
                                         ELSE MAP_CLAIMS.CRSS_REF_CLM_NBR
                                    END AS ClaimsReference ,
                                    ISNULL(CAST(MAP_CLAIMS.CLM_CAT_CD AS VARCHAR(10)),
                                           '') AS EventCode ,
                                    ISNULL(MAP_CLAIMS.CLAIM_MASTER_ENTRY_DATE,
                                           '01/01/1900') AS DateClaimAdvised ,
                                    CONVERT(DECIMAL(20, 2), 0) AS TotalOutstandingSettlement ,
                                    CAST(( FACT_CLAIMS.CHNG_R_1
                                           + FACT_CLAIMS.CHNG_AC_R_1
                                           + FACT_CLAIMS.CHNG_RES_F_1 ) AS DECIMAL(20,
                                                              2)) AS TotalOutstandingOriginal ,
                                    CAST(( FACT_CLAIMS.CHNG_RES
                                           + FACT_CLAIMS.CHNG_AC_RES
                                           + FACT_CLAIMS.CHNG_RES_FGU ) AS DECIMAL(20,
                                                              2)) AS TotalOutstandingUSD ,
                                    CONVERT(DECIMAL(20, 2), 0) AS TotalPaidSettlement ,
                                    FACT_CLAIMS.IDMNT_A_1 AS TotalPaidOriginal ,
                                    FACT_CLAIMS.IDMNT_AMT AS TotalPaidUSD ,
                                    CONVERT(DECIMAL(20, 2), 0) AS TotalIncurredSettlement ,
                                    ( ( FACT_CLAIMS.CHNG_R_1
                                        + FACT_CLAIMS.CHNG_AC_R_1
                                        + FACT_CLAIMS.CHNG_RES_F_1 )
                                      + FACT_CLAIMS.IDMNT_A_1 ) AS TotalIncurredOriginal ,
                                    ( ( FACT_CLAIMS.CHNG_RES
                                        + FACT_CLAIMS.CHNG_AC_RES
                                        + FACT_CLAIMS.CHNG_RES_FGU )
                                      + FACT_CLAIMS.IDMNT_AMT ) AS TotalIncurredUSD ,
			--
                                    CASE WHEN SUBSTRING(MAP_CLAIMS.CLM_TXN_CD,
                                                        1, 4) = 'LCLM'
                                         THEN SUBSTRING(MAP_CLAIMS.CLM_TXN_CD,
                                                        5, 10)
                                         ELSE ''
                                    END AS lClaimMovementKey ,
                                    CAST(0 AS NUMERIC(18, 8)) AS SettROE ,
                                    CAST('-9999' AS VARCHAR(10)) AS SettCurrCode ,
                                    CAST(0 AS NUMERIC(18, 0)) AS PaidROEOrig ,
                                    CAST('-9999' AS VARCHAR(10)) AS OrigCurrCode ,
                                    CAST(0 AS NUMERIC(18, 8)) AS ReserveROEOrig ,
                                    CAST('-9999' AS VARCHAR(10)) AS ReserveCurrCode ,
                                    CAST(0 AS NUMERIC(18, 8)) AS ReserveROESett ,
                                    ISNULL(FACT_CLAIMS.TIRS_CLM_ENTR_DT_PERIOD_O,
                                           '01/01/1900') AS ClaimMovementDate ,
                                    CONVERT(BIT, NULL) AS isRI ,
                                    0 AS RIOverride ,
                                    FACT_CLAIMS.IDMNT_AMT AS AuthNetLossAndALAEPaid ,

			-- Fee
                                    CONVERT(DECIMAL(20, 2), 0) AS LAE ,
                                    CONVERT(DECIMAL(20, 2), 0) AS LAEUSD ,

			-- Indemnity 
                                    FACT_CLAIMS.IDMNT_A_1 AS IndemnityTIRSOriginal ,
                                    FACT_CLAIMS.IDMNT_AMT AS IndemnityTIRSUSD ,
                                    ISNULL(CAST(MAP_CLAIMS.CLM_CAT_CD AS VARCHAR(10)),
                                           '') AS CatCode ,
                                    time.K2PERIOD_OF_TIME AS DateOfLoss ,
                                    '' AS SeverityCode ,
                                    CAST('-9999' AS VARCHAR(10)) AS TIRSCurrencyCodeSett ,
                                    CAST('-9999' AS VARCHAR(10)) AS TIRSCurrencyCodeOrig ,
                                    CAST('-9999' AS VARCHAR(10)) AS TIRSCurrencyCodeReserve ,
                                    'Indemnity' AS PaymentTypeCode ,
                                    MAP_CLAIMS.CLM_CAT_NAME AS LossDescription ,
                                    MAP_CONTRACT.CLMS_PROCSS_CLM_DEPT AS ClaimsProcessedFlag ,
                                    CONVERT(DATETIME, '01/01/1900') AS TIRSRegistratedDate ,
                                    NULL AS ExternalLossFlag ,
                                    NULL AS document_number,
									MAP_CLAIMS.EXMNR_NAME,
									MAP_CLAIMS.TIRS_CLM_STATUS_CD_NAME,
									NULL AS accounting_period_key,
 									NULL AS accounting_period_date,
									NULL AS insert_datetime
                          FROM      EDW_PREPROD.WHSUSR.RS_RI_Claims FACT_CLAIMS
                                    JOIN EDW_PREPROD.dbo.map_contract_edw MAP_CONTRACT -- Define Assumed OB Claims
                                    ON MAP_CONTRACT.BE_ID = FACT_CLAIMS.CNTRCT_SEC_OID
                                       AND MAP_CONTRACT.START_DATE <= GETDATE()
                                       AND MAP_CONTRACT.END_DATE > GETDATE()
                                       AND MAP_CONTRACT.PLCY_SRC = 'OPENBOX'
                                    JOIN EDW_PREPROD.dbo.MAP_TIRS_CLM MAP_CLAIMS -- Get Fields Related to  MAP_CLAIMS
                                    ON MAP_CLAIMS.BE_ID = FACT_CLAIMS.CLM_TXN_OID
                                    LEFT JOIN EDW_PREPROD.dbo.MAP_TIME time -- Get Fields Related to MAP_TIME 
                                    ON time.be_id = FACT_CLAIMS.TIRS_CLM_LOSS_DT_DAY__OID									
                          WHERE     1 = 1
                                   -- AND ( MAP_CONTRACT.PLCY_SRC = 'OPENBOX' )-- only OpenBox claims
								    AND MAP_CLAIMS.END_DATE = '9999-12-31'
                                    AND SUBSTRING(MAP_CLAIMS.CLM_TXN_CD, 1, 4) = 'LCLM'
                                    AND EXISTS ( SELECT 1
                                                 FROM   SRC_LLOYDS_DB.dbo.ClaimMovement CM
                                                 WHERE  CM.lClaimMovementKey = CONVERT(INT, SUBSTRING(MAP_CLAIMS.CLM_TXN_CD,
                                                              5, 10))
                                                        AND CM.lTransactionTypeKey = 15 )
										
										
										

							-- Assumed Claims: Fee - OPENBOX
							--***********************
                          UNION ALL
                          SELECT    'OPENBOX' AS PolicySource ,
                                    'Assumed' AS BusinessType ,
                                    CASE WHEN MAP_CONTRACT.CONTRACT_REFERENCE <> ''
                                         THEN MAP_CONTRACT.CONTRACT_REFERENCE
                                         ELSE MAP_CONTRACT.CONTRACT_NBR
                                    END AS PolicyNumber ,
									MAP_CONTRACT.SECTION_REFERENCE AS PolicySectionReference ,
                                    CASE WHEN ( CASE WHEN MAP_CONTRACT.CONTRACT_REFERENCE <> ''
                                                     THEN MAP_CONTRACT.CONTRACT_REFERENCE
                                                     ELSE MAP_CONTRACT.CONTRACT_NBR
                                                END ) NOT LIKE 'P%'
                                         THEN MAP_CLAIMS.TIRS_CLM_CD
                                         ELSE MAP_CLAIMS.CRSS_REF_CLM_NBR
                                    END AS ClaimsReference ,
                                    ISNULL(CAST(MAP_CLAIMS.CLM_CAT_CD AS VARCHAR(10)),
                                           '') AS EventCode ,
                                    ISNULL(MAP_CLAIMS.CLAIM_MASTER_ENTRY_DATE,
                                           '01/01/1900') AS DateClaimAdvised ,
                                    CONVERT(DECIMAL(20, 2), 0) AS TotalOutstandingSettlement ,
                                    CAST(( FACT_CLAIMS.CHNG_L_1 ) AS DECIMAL(20,
                                                              2)) AS TotalOutstandingOriginal ,
                                    CAST(( FACT_CLAIMS.CHNG_LAE ) AS DECIMAL(20,
                                                              2)) AS TotalOutstandingUSD ,
                                    CONVERT(DECIMAL(20, 2), 0) AS TotalPaidSettlement ,
                                    ( FACT_CLAIMS.EXPNS_A_1
                                      + FACT_CLAIMS.AWAC_EXP_1 ) AS TotalPaidOriginal ,
                                    ( FACT_CLAIMS.EXPNS_AMT
                                      + FACT_CLAIMS.AWAC_EXPNS ) AS TotalPaidUSD ,
                                    CONVERT(DECIMAL(20, 2), 0) AS TotalIncurredSettlement ,
                                    ( FACT_CLAIMS.CHNG_L_1
                                      + ( FACT_CLAIMS.EXPNS_A_1
                                          + FACT_CLAIMS.AWAC_EXP_1 ) ) AS TotalIncurredOriginal ,
                                    ( FACT_CLAIMS.CHNG_LAE
                                      + ( FACT_CLAIMS.EXPNS_AMT
                                          + FACT_CLAIMS.AWAC_EXPNS ) ) AS TotalIncurredUSD ,
                                    CASE WHEN SUBSTRING(MAP_CLAIMS.CLM_TXN_CD,
                                                        1, 4) = 'LCLM'
                                         THEN SUBSTRING(MAP_CLAIMS.CLM_TXN_CD,
                                                        5, 10)
                                         ELSE ''
                                    END AS lClaimMovementKey ,
                                    CAST(0 AS NUMERIC(18, 8)) AS SettROE ,
                                    CAST('-9999' AS VARCHAR(10)) AS SettCurrCode ,
                                    CAST(0 AS NUMERIC(18, 0)) AS PaidROEOrig ,
                                    CAST('-9999' AS VARCHAR(10)) AS OrigCurrCode ,
                                    CAST(0 AS NUMERIC(18, 8)) AS ReserveROEOrig ,
                                    CAST('-9999' AS VARCHAR(10)) AS ReserveCurrCode ,
                                    CAST(0 AS NUMERIC(18, 8)) AS ReserveROESett ,
                                    ISNULL(FACT_CLAIMS.TIRS_CLM_ENTR_DT_PERIOD_O,
                                           '01/01/1900') AS ClaimMovementDate ,
                                    CONVERT(BIT, NULL) AS isRI ,
                                    0 AS RIOverride ,
                                    ( FACT_CLAIMS.EXPNS_AMT
                                      + FACT_CLAIMS.AWAC_EXPNS ) AS AuthNetLossAndALAEPaid , 

			-- Fee
                                    ( FACT_CLAIMS.EXPNS_A_1
                                      + FACT_CLAIMS.AWAC_EXP_1 ) AS LAE ,
                                    ( FACT_CLAIMS.EXPNS_AMT
                                      + FACT_CLAIMS.AWAC_EXPNS ) AS LAEUSD ,

			-- Indemnity 
                                    CONVERT(DECIMAL(20, 2), 0) AS IndemnityTIRSOriginal ,
                                    CONVERT(DECIMAL(20, 2), 0) AS IndemnityTIRSUSD ,
                                    ISNULL(CAST(MAP_CLAIMS.CLM_CAT_CD AS VARCHAR(10)),
                                           '') AS CatCode ,
                                    time.K2PERIOD_OF_TIME AS DateOfLoss ,
                                    '' AS SeverityCode ,
                                    CAST('-9999' AS VARCHAR(10)) AS TIRSCurrencyCodeSett ,
                                    CAST('-9999' AS VARCHAR(10)) AS TIRSCurrencyCodeOrig ,
                                    CAST('-9999' AS VARCHAR(10)) AS TIRSCurrencyCodeReserve ,
                                    'Fee' AS PaymentTypeCode ,
                                    MAP_CLAIMS.CLM_CAT_NAME AS LossDescription ,
                                    MAP_CONTRACT.CLMS_PROCSS_CLM_DEPT AS ClaimsProcessedFlag ,
                                    CONVERT(DATETIME, '01/01/1900') AS TIRSRegistratedDate ,
                                    NULL AS ExternalLossFlag ,
                                    NULL AS document_number,
									MAP_CLAIMS.EXMNR_NAME,
									MAP_CLAIMS.TIRS_CLM_STATUS_CD_NAME,
									NULL AS accounting_period_key,
 									NULL AS accounting_period_date,
									NULL AS insert_datetime
                          FROM      EDW_PREPROD.WHSUSR.RS_RI_Claims FACT_CLAIMS
                                    JOIN EDW_PREPROD.dbo.map_contract_edw MAP_CONTRACT -- Define Assumed OB Claims
                                    ON MAP_CONTRACT.BE_ID = FACT_CLAIMS.CNTRCT_SEC_OID
                                       AND MAP_CONTRACT.START_DATE <= GETDATE()
                                       AND MAP_CONTRACT.END_DATE > GETDATE()
                                       AND ( MAP_CONTRACT.PLCY_SRC = 'OPENBOX' )
                                    JOIN EDW_PREPROD.dbo.MAP_TIRS_CLM MAP_CLAIMS -- Get Fields Related to  MAP_CLAIMS
                                    ON MAP_CLAIMS.BE_ID = FACT_CLAIMS.CLM_TXN_OID
                                    LEFT JOIN EDW_PREPROD.dbo.MAP_TIME time -- Get Fields Related to MAP_TIME 
                                    ON time.be_id = FACT_CLAIMS.TIRS_CLM_LOSS_DT_DAY__OID
                          WHERE     1 = 1
                                    --AND ( MAP_CONTRACT.PLCY_SRC = 'OPENBOX' )-- only OpenBox claims
                                    AND SUBSTRING(MAP_CLAIMS.CLM_TXN_CD, 1, 4) = 'LCLM'
                                    AND EXISTS ( SELECT 1
                                                 FROM   SRC_LLOYDS_DB.dbo.ClaimMovement CM
                                                 WHERE  CM.lClaimMovementKey = CONVERT(INT, SUBSTRING(MAP_CLAIMS.CLM_TXN_CD,
                                                              5, 10))
                                                        AND CM.lTransactionTypeKey = 16 )
										
										

			-- Internal Claim Process ('Y')
			--*****************************
                          UNION ALL

			-- Assumed Claims: Indemnity TIRS 'Y'
			--**************************
                          SELECT    PolicySource ,
                                    BusinessType ,
                                    PolicyNumber ,
									PolicySectionReference ,
                                    ClaimsReference ,
                                    EventCode ,
                                    DateClaimAdvised ,
                                    SUM(TotalOutstandingSettlement) AS TotalOutstandingSettlement ,
                                    SUM(TotalOutstandingOriginal) AS TotalOutstandingOriginal ,
                                    SUM(TotalOutstandingUSD) AS TotalOutstandingUSD ,
                                    SUM(TotalPaidSettlement) AS TotalPaidSettlement ,
                                    SUM(TotalPaidOriginal) AS TotalPaidOriginal ,
                                    SUM(TotalPaidUSD) AS TotalPaidUSD ,
                                    SUM(TotalIncurredSettlement) AS TotalIncurredSettlement ,
                                    SUM(TotalIncurredOriginal) AS TotalIncurredOriginal ,
                                    SUM(TotalIncurredUSD) AS TotalIncurredUSD ,
                                    lClaimMovementKey ,
                                    SettROE ,
                                    SettCurrCode ,
                                    PaidROEOrig ,
                                    OrigCurrCode ,
                                    ReserveROEOrig ,
                                    ReserveCurrCode ,
                                    ReserveROESett ,
                                    ClaimMovementDate ,
                                    isRI ,
                                    RIOverride ,
                                    SUM(AuthNetLossAndALAEPaid) AS AuthNetLossAndALAEPaid ,
                                    SUM(LAE) AS LAE ,
                                    SUM(LAEUSD) AS LAEUSD ,
                                    SUM(IndemnityTIRSOriginal) AS IndemnityTIRSOriginal ,
                                    SUM(IndemnityTIRSUSD) AS IndemnityTIRSUSD ,
                                    CatCode ,
                                    DateOfLoss ,
                                    SeverityCode ,
                                    TIRSCurrencyCodeSett ,
                                    TIRSCurrencyCodeOrig ,
                                    TIRSCurrencyCodeReserve ,
                                    PaymentTypeCode ,
                                    LossDescription ,
                                    ClaimsProcessedFlag ,
                                    TIRSRegistratedDate ,
                                    ExternalLossFlag ,
                                    document_number,
									claim_handler,
									claim_status,
									accounting_period_key,
 									accounting_period_date,
									insert_datetime
                          FROM      ( SELECT    'TIRS' AS PolicySource ,
                                                'Assumed' AS BusinessType ,
                                                CASE WHEN MAP_CONTRACT.CONTRACT_REFERENCE <> ''
                                                     THEN MAP_CONTRACT.CONTRACT_REFERENCE
                                                     ELSE MAP_CONTRACT.CONTRACT_NBR
                                                END AS PolicyNumber ,
												MAP_CONTRACT.SECTION_REFERENCE AS PolicySectionReference ,
                                                CASE WHEN ( CASE
                                                              WHEN MAP_CONTRACT.CONTRACT_REFERENCE <> ''
                                                              THEN MAP_CONTRACT.CONTRACT_REFERENCE
                                                              ELSE MAP_CONTRACT.CONTRACT_NBR
                                                            END ) NOT LIKE 'P%'
                                                     THEN MAP_CLAIMS.TIRS_CLM_CD
                                                     ELSE MAP_CLAIMS.CRSS_REF_CLM_NBR
                                                END AS ClaimsReference ,
                                                ISNULL(CAST(MAP_CLAIMS.CLM_CAT_CD AS VARCHAR(10)),
                                                       '') AS EventCode ,
                                                ISNULL(MAP_CLAIMS.CLAIM_MASTER_ENTRY_DATE,
                                                       '01/01/1900') AS DateClaimAdvised ,
                                                CONVERT(DECIMAL(20, 2), 0) AS TotalOutstandingSettlement ,
                                                CAST(( FACT_CLAIMS.CHNG_R_1
                                                       + FACT_CLAIMS.CHNG_AC_R_1
                                                       + FACT_CLAIMS.CHNG_RES_F_1 ) AS DECIMAL(20,
                                                              2)) AS TotalOutstandingOriginal ,
                                                CAST(( FACT_CLAIMS.CHNG_RES
                                                       + FACT_CLAIMS.CHNG_AC_RES
                                                       + FACT_CLAIMS.CHNG_RES_FGU ) AS DECIMAL(20,
                                                              2)) AS TotalOutstandingUSD ,
                                                CONVERT(DECIMAL(20, 2), 0) AS TotalPaidSettlement ,
                                                FACT_CLAIMS.IDMNT_A_1 AS TotalPaidOriginal ,
                                                FACT_CLAIMS.IDMNT_AMT AS TotalPaidUSD ,
                                                CONVERT(DECIMAL(20, 2), 0) AS TotalIncurredSettlement ,
                                                ( ( FACT_CLAIMS.CHNG_R_1
                                                    + FACT_CLAIMS.CHNG_AC_R_1
                                                    + FACT_CLAIMS.CHNG_RES_F_1 )
                                                  + FACT_CLAIMS.IDMNT_A_1 ) AS TotalIncurredOriginal ,
                                                ( ( FACT_CLAIMS.CHNG_RES
                                                    + FACT_CLAIMS.CHNG_AC_RES
                                                    + FACT_CLAIMS.CHNG_RES_FGU )
                                                  + FACT_CLAIMS.IDMNT_AMT ) AS TotalIncurredUSD ,
			--
                                                CASE WHEN SUBSTRING(MAP_CLAIMS.CLM_TXN_CD,
                                                              1, 4) = 'LCLM'
                                                     THEN SUBSTRING(MAP_CLAIMS.CLM_TXN_CD,
                                                              5, 10)
                                                     ELSE ''
                                                END AS lClaimMovementKey ,
                                                ISNULL(CAST(FACT_CASH.SettExchngRate AS NUMERIC(18,
                                                              8)), 0) AS SettROE ,
                                                ISNULL(CAST(TIRS_ROE2.K1CURRENCY_CODE AS VARCHAR(10)),
                                                       '-9999') AS SettCurrCode ,
                                                ISNULL(CAST(TIRS_ROE1.EXCHANGE_RATE AS NUMERIC(18,
                                                              8)), 0) AS PaidROEOrig ,
                                                ISNULL(CAST(TIRS_ROE1.K1CURRENCY_CODE AS VARCHAR(10)),
                                                       '-9999') AS OrigCurrCode ,
                                                ISNULL(CAST(TIRS_ROE1.EXCHANGE_RATE AS NUMERIC(18,
                                                              8)), 0) AS ReserveROEOrig ,
                                                ISNULL(CAST(TIRS_ROE1.K1CURRENCY_CODE AS VARCHAR(10)),
                                                       '-9999') AS ReserveCurrCode ,
                                                ISNULL(CAST(FACT_CASH.SettExchngRate AS NUMERIC(18,
                                                              8)), 0) AS ReserveROESett ,
                                                ISNULL(FACT_CLAIMS.TIRS_CLM_ENTR_DT_PERIOD_O,
                                                       '01/01/1900') AS ClaimMovementDate ,
                                                CONVERT(BIT, NULL) AS isRI ,
                                                0 AS RIOverride ,
                                                FACT_CLAIMS.IDMNT_AMT AS AuthNetLossAndALAEPaid ,

			-- Fee
                                                CONVERT(DECIMAL(20, 2), 0) AS LAE ,
                                                CONVERT(DECIMAL(20, 2), 0) AS LAEUSD ,

			-- Indemnity 
                                                FACT_CLAIMS.IDMNT_A_1 AS IndemnityTIRSOriginal ,
                                                FACT_CLAIMS.IDMNT_AMT AS IndemnityTIRSUSD ,
                                                ISNULL(CAST(MAP_CLAIMS.CLM_CAT_CD AS VARCHAR(10)),
                                                       '') AS CatCode ,
                                                time.K2PERIOD_OF_TIME AS DateOfLoss ,
                                                MAP_CLAIMS.CLM_NTR_CD AS SeverityCode ,
                                                ISNULL(CAST(curr2.TIRS_ORIG_CURR_CD AS VARCHAR(10)),
                                                       '-9999') AS TIRSCurrencyCodeSett ,
                                                ISNULL(CAST(curr1.TIRS_ORIG_CURR_CD AS VARCHAR(10)),
                                                       '-9999') AS TIRSCurrencyCodeOrig ,
                                                ISNULL(CAST(curr1.TIRS_ORIG_CURR_CD AS VARCHAR(10)),
                                                       '-9999') AS TIRSCurrencyCodeReserve ,
                                                'Indemnity' AS PaymentTypeCode ,
                                                left(MAP_CLAIMS.CLM_CAT_NAME + ' ' + isnull(MAP_CLAIMS.LOSS_DESC_TEXT,''),'255') AS LossDescription ,
                                                MAP_CONTRACT.CLMS_PROCSS_CLM_DEPT AS ClaimsProcessedFlag ,
                                                CONVERT(DATETIME, '01/01/1900') AS TIRSRegistratedDate ,
                                                NULL AS ExternalLossFlag ,
                                                NULL AS DOCUMENT_NUMBER,
												MAP_CLAIMS.EXMNR_NAME as claim_handler,
												MAP_CLAIMS.TIRS_CLM_STATUS_CD_NAME as claim_status,
												ap.accounting_period_key AS accounting_period_key,
 												mt_regdate.K2PERIOD_OF_TIME AS accounting_period_date,
												mt_regdate.K2PERIOD_OF_TIME AS insert_datetime
                                      FROM      EDW_PREPROD.WHSUSR.RS_RI_Claims FACT_CLAIMS
                                                JOIN EDW_PREPROD.dbo.map_contract_edw MAP_CONTRACT -- Define Assumed OB Claims
                                                ON MAP_CONTRACT.BE_ID = FACT_CLAIMS.CNTRCT_SEC_OID
                                                JOIN EDW_PREPROD.dbo.MAP_TIRS_CLM MAP_CLAIMS -- Get Fields Related to  MAP_CLAIMS
                                                ON MAP_CLAIMS.BE_ID = FACT_CLAIMS.CLM_TXN_OID
                                                LEFT JOIN EDW_PREPROD.dbo.MAP_LEDGER MAP_LEDGER -- Get Fields Related to  MAP_LEDGER
                                                ON MAP_CLAIMS.RECON_KEY = MAP_LEDGER.RECON_CD
                                                LEFT JOIN EDW_PREPROD.WHSUSR.RS_RI_CASH FACT_CASH -- Define Reserve AND Payment(for reserve no cash records exist)
                                                ON FACT_CASH.RECON_OID = MAP_LEDGER.BE_ID
                                                LEFT JOIN EDW_PREPROD.dbo.MAP_TIME time -- Get Fields Related to MAP_TIME 
                                                ON time.be_id = FACT_CLAIMS.TIRS_CLM_LOSS_DT_DAY__OID
                                                LEFT JOIN EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR curr1 -- Get Currency Original
                                                ON FACT_CLAIMS.TIRS_ORIG_CURR_OID = curr1.BE_ID
                                                LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE TIRS_ROE1 -- Get Only ROE for Data Entry for Currency Original 
                                                ON TIRS_ROE1.TIRS_CURRENCY_CODE = curr1.TIRS_ORIG_CURR_CD
                                                   AND SUBSTRING(CONVERT(CHAR(10), TIRS_ROE1.K1PERIOD_OF_TIME, 120),
                                                              1, 7) = SUBSTRING(CONVERT(CHAR(10), FACT_CLAIMS.TIRS_CLM_ENTR_DT_PERIOD_O, 120),
                                                              1, 7)
                                                LEFT JOIN EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR curr2 -- Get Currency settle
                                                ON FACT_CASH.TIRS_SETT_TIRS_ORIG_CURR_ = curr2.BE_ID
                                                LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE TIRS_ROE2 -- Get Only ROE for Data Entry for Currency settle 
                                                ON TIRS_ROE2.TIRS_CURRENCY_CODE = curr2.TIRS_ORIG_CURR_CD
                                                   AND SUBSTRING(CONVERT(CHAR(10), TIRS_ROE2.K1PERIOD_OF_TIME, 120),
                                                              1, 7) = SUBSTRING(CONVERT(CHAR(10), FACT_CLAIMS.TIRS_CLM_ENTR_DT_PERIOD_O, 120),
                                                              1, 7)
												INNER JOIN EDW_PREPROD.dbo.MAP_TIME mt_regdate
													ON mt_regdate.BE_ID = FACT_CLAIMS.TIRS_CLM_REGT_DT_DAY__OID
												INNER JOIN Insight.dbo.accounting_periods ap
													ON mt_regdate.K2PERIOD_OF_TIME = ap.accounting_period_start_date
                                      WHERE     1 = 1
												AND MAP_CLAIMS.TIRS_CLM_TYP_NAME  not in  ('Informational Only', 'Sub Claim')
                                                AND MAP_CLAIMS.START_DATE <= GETDATE()
                                                AND MAP_CLAIMS.END_DATE > GETDATE()
                                                AND MAP_CONTRACT.START_DATE <= GETDATE()
                                                AND MAP_CONTRACT.END_DATE > GETDATE()
                                                AND MAP_LEDGER.START_DATE <= GETDATE()
                                                AND MAP_LEDGER.END_DATE > GETDATE()
                                                AND ( MAP_CONTRACT.PLCY_SRC = 'TIRS'
                                                      AND MAP_CONTRACT.RPT_OFF_CD in ('10', '15', '16')
                                                    )--TIRS Lloyds
                                                    
                                                AND MAP_CONTRACT.CLMS_PROCSS_CLM_DEPT = 'Y'
-- only TIRS Lloyds claims
                                      UNION ALL

			-- Assumed Claims: Fee TIRS 'Y'
			--***********************
                                      SELECT    'TIRS' AS PolicySource ,
                                                'Assumed' AS BusinessType ,
                                                CASE WHEN MAP_CONTRACT.CONTRACT_REFERENCE <> ''
                                                     THEN MAP_CONTRACT.CONTRACT_REFERENCE
                                                     ELSE MAP_CONTRACT.CONTRACT_NBR
                                                END AS PolicyNumber ,
												MAP_CONTRACT.SECTION_REFERENCE AS PolicySectionReference ,
                                                CASE WHEN ( CASE
                                                              WHEN MAP_CONTRACT.CONTRACT_REFERENCE <> ''
                                                              THEN MAP_CONTRACT.CONTRACT_REFERENCE
                                                              ELSE MAP_CONTRACT.CONTRACT_NBR
                                                            END ) NOT LIKE 'P%'
                                                     THEN MAP_CLAIMS.TIRS_CLM_CD
                                                     ELSE MAP_CLAIMS.CRSS_REF_CLM_NBR
                                                END AS ClaimsReference ,
                                                ISNULL(CAST(MAP_CLAIMS.CLM_CAT_CD AS VARCHAR(10)),
                                                       '') AS EventCode ,
                                                ISNULL(MAP_CLAIMS.CLAIM_MASTER_ENTRY_DATE,
                                                       '01/01/1900') AS DateClaimAdvised ,
                                                CONVERT(DECIMAL(20, 2), 0) AS TotalOutstandingSettlement ,
                                                CAST(( FACT_CLAIMS.CHNG_L_1 ) AS DECIMAL(20,
                                                              2)) AS TotalOutstandingOriginal ,
                                                CAST(( FACT_CLAIMS.CHNG_LAE ) AS DECIMAL(20,
                                                              2)) AS TotalOutstandingUSD ,
                                                CONVERT(DECIMAL(20, 2), 0) AS TotalPaidSettlement ,
                                                ( FACT_CLAIMS.EXPNS_A_1
                                                  + FACT_CLAIMS.AWAC_EXP_1 ) AS TotalPaidOriginal ,
                                                ( FACT_CLAIMS.EXPNS_AMT
                                                  + FACT_CLAIMS.AWAC_EXPNS ) AS TotalPaidUSD ,
                                                CONVERT(DECIMAL(20, 2), 0) AS TotalIncurredSettlement ,
                                                ( FACT_CLAIMS.CHNG_L_1
                                                  + ( FACT_CLAIMS.EXPNS_A_1
                                                      + FACT_CLAIMS.AWAC_EXP_1 ) ) AS TotalIncurredOriginal ,
                                                ( FACT_CLAIMS.CHNG_LAE
                                                  + ( FACT_CLAIMS.EXPNS_AMT
                                                      + FACT_CLAIMS.AWAC_EXPNS ) ) AS TotalIncurredUSD ,
                                                CASE WHEN SUBSTRING(MAP_CLAIMS.CLM_TXN_CD,
                                                              1, 4) = 'LCLM'
                                                     THEN SUBSTRING(MAP_CLAIMS.CLM_TXN_CD,
                                                              5, 10)
                                                     ELSE ''
                                                END AS lClaimMovementKey ,
                                                ISNULL(CAST(FACT_CASH.SettExchngRate AS NUMERIC(18,
                                                              8)), 0) AS SettROE ,
                                                ISNULL(CAST(TIRS_ROE2.K1CURRENCY_CODE AS VARCHAR(10)),
                                                       '-9999') AS SettCurrCode ,
                                                ISNULL(CAST(TIRS_ROE1.EXCHANGE_RATE AS NUMERIC(18,
                                                              8)), 0) AS PaidROEOrig ,
                                                ISNULL(CAST(TIRS_ROE1.K1CURRENCY_CODE AS VARCHAR(10)),
                                                       '-9999') AS OrigCurrCode ,
                                                ISNULL(CAST(TIRS_ROE1.EXCHANGE_RATE AS NUMERIC(18,
                                                              8)), 0) AS ReserveROEOrig ,
                                                ISNULL(CAST(TIRS_ROE1.K1CURRENCY_CODE AS VARCHAR(10)),
                                                       '-9999') AS ReserveCurrCode ,
                                                ISNULL(CAST(FACT_CASH.SettExchngRate AS NUMERIC(18,
                                                              8)), 0) AS ReserveROESett ,
                                                ISNULL(FACT_CLAIMS.TIRS_CLM_ENTR_DT_PERIOD_O,
                                                       '01/01/1900') AS ClaimMovementDate ,
                                                CONVERT(BIT, NULL) AS isRI ,
                                                0 AS RIOverride ,
                                                ( FACT_CLAIMS.EXPNS_AMT
                                                  + FACT_CLAIMS.AWAC_EXPNS ) AS AuthNetLossAndALAEPaid , 

			-- Fee
                                                ( FACT_CLAIMS.EXPNS_A_1
                                                  + FACT_CLAIMS.AWAC_EXP_1 ) AS LAE ,
                                                ( FACT_CLAIMS.EXPNS_AMT
                                                  + FACT_CLAIMS.AWAC_EXPNS ) AS LAEUSD ,

			-- Indemnity 
                                                CONVERT(DECIMAL(20, 2), 0) AS IndemnityTIRSOriginal ,
                                                CONVERT(DECIMAL(20, 2), 0) AS IndemnityTIRSUSD ,
                                                ISNULL(CAST(MAP_CLAIMS.CLM_CAT_CD AS VARCHAR(10)),
                                                       '') AS CatCode ,
                                                time.K2PERIOD_OF_TIME AS DateOfLoss ,
                                                MAP_CLAIMS.CLM_NTR_CD AS SeverityCode ,
                                                ISNULL(CAST(curr2.TIRS_ORIG_CURR_CD AS VARCHAR(10)),
                                                       '-9999') AS TIRSCurrencyCodeSett ,
                                                ISNULL(CAST(curr1.TIRS_ORIG_CURR_CD AS VARCHAR(10)),
                                                       '-9999') AS TIRSCurrencyCodeOrig ,
                                                ISNULL(CAST(curr1.TIRS_ORIG_CURR_CD AS VARCHAR(10)),
                                                       '-9999') AS TIRSCurrencyCodeReserve ,
                                                'Fee' AS PaymentTypeCode ,
                                               -- MAP_CLAIMS.CLM_CAT_NAME AS LossDescription ,
												 left(MAP_CLAIMS.CLM_CAT_NAME + ' ' + isnull(MAP_CLAIMS.LOSS_DESC_TEXT,''),'255') AS LossDescription ,
                                                MAP_CONTRACT.CLMS_PROCSS_CLM_DEPT AS ClaimsProcessedFlag ,
                                                CONVERT(DATETIME, '01/01/1900') AS TIRSRegistratedDate ,
                                                NULL AS ExternalLossFlag ,
                                                NULL AS DOCUMENT_NUMBER,
												MAP_CLAIMS.EXMNR_NAME,
												MAP_CLAIMS.TIRS_CLM_STATUS_CD_NAME,
												ap.accounting_period_key AS accounting_period_key,
 												mt_regdate.K2PERIOD_OF_TIME AS accounting_period_date,
												mt_regdate.K2PERIOD_OF_TIME AS insert_datetime
                                      FROM      EDW_PREPROD.WHSUSR.RS_RI_Claims FACT_CLAIMS
                                                JOIN EDW_PREPROD.dbo.map_contract_edw MAP_CONTRACT -- Define Assumed OB Claims
                                                ON MAP_CONTRACT.BE_ID = FACT_CLAIMS.CNTRCT_SEC_OID
                                                JOIN EDW_PREPROD.dbo.MAP_TIRS_CLM MAP_CLAIMS -- Get Fields Related to  MAP_CLAIMS
                                                ON MAP_CLAIMS.BE_ID = FACT_CLAIMS.CLM_TXN_OID
                                                LEFT JOIN EDW_PREPROD.dbo.MAP_LEDGER MAP_LEDGER -- Get Fields Related to  MAP_LEDGER
                                                ON MAP_CLAIMS.RECON_KEY = MAP_LEDGER.RECON_CD
                                                LEFT JOIN EDW_PREPROD.WHSUSR.RS_RI_CASH FACT_CASH -- Define Reserve AND Payment(for reserve no cash records exist)
                                                ON FACT_CASH.RECON_OID = MAP_LEDGER.BE_ID
                                                LEFT JOIN EDW_PREPROD.dbo.MAP_TIME time -- Get Fields Related to MAP_TIME 
                                                ON time.be_id = FACT_CLAIMS.TIRS_CLM_LOSS_DT_DAY__OID
                                                LEFT JOIN EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR curr1 -- Get Currency Original									
                                                ON FACT_CLAIMS.TIRS_ORIG_CURR_OID = curr1.BE_ID
                                                LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE TIRS_ROE1 -- Get Only ROE for Data Entry for Currency Original
                                                ON TIRS_ROE1.TIRS_CURRENCY_CODE = curr1.TIRS_ORIG_CURR_CD
                                                   AND SUBSTRING(CONVERT(CHAR(10), TIRS_ROE1.K1PERIOD_OF_TIME, 120),
                                                              1, 7) = SUBSTRING(CONVERT(CHAR(10), FACT_CLAIMS.TIRS_CLM_ENTR_DT_PERIOD_O, 120),
                                                              1, 7)
                                                LEFT JOIN EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR curr2 -- Get Currency settle
                                                ON FACT_CASH.TIRS_SETT_TIRS_ORIG_CURR_ = curr2.BE_ID
                                                LEFT JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE TIRS_ROE2 -- Get Only ROE for Data Entry for Currency settle
                                                ON TIRS_ROE2.TIRS_CURRENCY_CODE = curr2.TIRS_ORIG_CURR_CD
                                                   AND SUBSTRING(CONVERT(CHAR(10), TIRS_ROE2.K1PERIOD_OF_TIME, 120),
                                                              1, 7) = SUBSTRING(CONVERT(CHAR(10), FACT_CLAIMS.TIRS_CLM_ENTR_DT_PERIOD_O, 120),
                                                              1, 7)
												INNER JOIN EDW_PREPROD.dbo.MAP_TIME mt_regdate
													ON mt_regdate.BE_ID = FACT_CLAIMS.TIRS_CLM_REGT_DT_DAY__OID
												INNER JOIN Insight.dbo.accounting_periods ap
													ON mt_regdate.K2PERIOD_OF_TIME = ap.accounting_period_start_date
                                      WHERE     1 = 1
                                      			--AND MAP_CLAIMS.TIRS_CLM_TYP_NAME  not in  ('Informational Only', 'Sub Claim')
                                                AND MAP_CLAIMS.START_DATE <= GETDATE()
                                                AND MAP_CLAIMS.END_DATE > GETDATE()
                                                AND MAP_CONTRACT.START_DATE <= GETDATE()
                                                AND MAP_CONTRACT.END_DATE > GETDATE()
                                                AND MAP_LEDGER.START_DATE <= GETDATE()
                                                AND MAP_LEDGER.END_DATE > GETDATE()
                                                AND ( MAP_CONTRACT.PLCY_SRC = 'TIRS'
                                                      AND MAP_CONTRACT.RPT_OFF_CD in ('10', '15', '16')
                                                    )--TIRS Lloyds
                                                AND MAP_CONTRACT.CLMS_PROCSS_CLM_DEPT = 'Y'
						

			--***********************************
			-- External Claim Process ('N') only TIRS claims
			--***********************************
                                      UNION ALL

			-- Assumed Claims: Indemnity TIRS 'N'
			--**********************************
			-- Payment goes by transaction
			--**************************
                                      SELECT   DISTINCT
                                                'TIRS' AS PolicySource ,
                                                'Assumed' AS BusinessType ,
                                                CASE WHEN MAP_CONTRACT.CONTRACT_REFERENCE <> ''
                                                     THEN MAP_CONTRACT.CONTRACT_REFERENCE
                                                     ELSE MAP_CONTRACT.CONTRACT_NBR
                                                END AS PolicyNumber ,
												MAP_CONTRACT.SECTION_REFERENCE AS PolicySectionReference ,
                                                'NA' AS ClaimsReference ,
                                                'NA' AS EventCode ,
                                                '01/01/1900' AS DateClaimAdvised ,
                                                CONVERT(DECIMAL(20, 2), 0) AS TotalOutstandingSettlement ,
                                                CONVERT(DECIMAL(20, 2), 0) AS TotalOutstandingOriginal ,
                                                CONVERT(DECIMAL(20, 2), 0) AS TotalOutstandingUSD ,
                                                CONVERT(DECIMAL(20, 2), 0) AS TotalPaidSettlement ,
                                                FACT_ACCT.LOSS_PAID AS TotalPaidOriginal ,
                                                FACT_ACCT.LOSS_PAID_USD AS TotalPaidUSD ,
                                                CONVERT(DECIMAL(20, 2), 0) AS TotalIncurredSettlement ,
                                                FACT_ACCT.LOSS_PAID AS TotalIncurredOriginal ,
                                                FACT_ACCT.LOSS_PAID_USD AS TotalIncurredUSD ,
                                                '' AS lClaimMovementKey ,
                                                SettROE = CAST(CASE
                                                              WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
                                                              THEN 1
                                                              ELSE 0
                                                              END AS NUMERIC(18,
                                                              7)) ,
                                                SettCurrCode = CAST(TIRS_ROE.K1CURRENCY_CODE AS VARCHAR(10)) ,
                                                PaidROEOrig = CAST(CASE
                                                              WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
                                                              THEN 1
                                                              ELSE 0
                                                              END AS NUMERIC(18,
                                                              7)) ,
                                                OrigCurrCode = CAST(TIRS_ROE.K1CURRENCY_CODE AS VARCHAR(10)) ,
                                                ReserveROEOrig = CAST(CASE
                                                              WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
                                                              THEN 1
                                                              ELSE 0
                                                              END AS NUMERIC(18,
                                                              7)) ,
                                                ReserveCurrCode = CAST(TIRS_ROE.K1CURRENCY_CODE AS VARCHAR(10)) ,
                                                ReserveROESett = CAST(CASE
                                                              WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
                                                              THEN 1
                                                              ELSE 0
                                                              END AS NUMERIC(18,
                                                              7)) ,
                                                MAP_REGT_DT.K2PERIOD_OF_TIME AS ClaimMovementDate ,
                                                CONVERT(BIT, NULL) AS isRI ,
                                                0 AS RIOverride ,
                                                FACT_ACCT.LOSS_PAID AS AuthNetLossAndALAEPaid ,
			-- Fee
                                                CONVERT(DECIMAL(20, 2), 0) AS LAE ,
                                                CONVERT(DECIMAL(20, 2), 0) AS LAEUSD ,
			-- Indemnity 
                                                FACT_ACCT.LOSS_PAID AS IndemnityTIRSOriginal ,
                                                FACT_ACCT.LOSS_PAID_USD AS IndemnityTIRSUSD ,
                                                CAST('' AS VARCHAR(10)) AS CatCode ,
                                                '01/01/1900' AS DateOfLoss ,
                                                'NA' AS SeverityCode ,
                                                TIRSCurrencyCodeSett = CAST(TIRS_ROE.TIRS_CURRENCY_CODE AS VARCHAR(10)) ,
                                                TIRSCurrencyCodeOrig = CAST(TIRS_ROE.TIRS_CURRENCY_CODE AS VARCHAR(10)) ,
                                                TIRSCurrencyCodeReserve = CAST(TIRS_ROE.TIRS_CURRENCY_CODE AS VARCHAR(10)) ,
                                                'Indemnity' AS PaymentTypeCode ,
                                                'NA' AS LossDescription ,
                                                MAP_CONTRACT.CLMS_PROCSS_CLM_DEPT AS ClaimsProcessedFlag ,
                                                MAP_REGT_DT.K2PERIOD_OF_TIME AS TIRSRegistratedDate ,
                                                0 AS ExternalLossFlag ,
                                                FACT_ACCT.DOCUMENT_NUMBER,
												'' as EXMNR_NAME,
												'' as TIRS_CLM_STATUS_CD_NAME,
												ap.accounting_period_key AS accounting_period_key,
 												mt_regdate.K2PERIOD_OF_TIME AS accounting_period_date,
												mt_regdate.K2PERIOD_OF_TIME AS insert_datetime
                                      FROM      EDW_PREPROD.WHSUSR.RS_RI_Acct FACT_ACCT 
												INNER JOIN EDW_PREPROD.dbo.MAP_TIME MAP_ACCT_TO_DT 
													ON MAP_ACCT_TO_DT.BE_ID = FACT_ACCT.TIRS_ACCT_ACCT_TO_DAY__OI
												INNER JOIN EDW_PREPROD.dbo.MAP_TIME MAP_REGT_DT 
													ON MAP_REGT_DT.BE_ID = FACT_ACCT.TIRS_ACCT_RGTN_DAY__OID-- Get info based on registration date
												INNER JOIN EDW_PREPROD.dbo.MAP_TIRS_ACCT_DOC_TYP MAP_DOCUMENT_TYPE 
													ON FACT_ACCT.TIRS_ACCT_DOC_TYP_OID = MAP_DOCUMENT_TYPE.BE_ID
                                                INNER JOIN EDW_PREPROD.dbo.map_contract_edw MAP_CONTRACT 
													ON FACT_ACCT.CONTRACT_OID = MAP_CONTRACT.BE_ID
												INNER JOIN EDW_PREPROD.dbo.ATT_CNTRCT_SEC ATT_CNTRCT_SEC
													ON ATT_CNTRCT_SEC.BE_ID = MAP_CONTRACT.CNTRCT_SEC
                                                INNER JOIN EDW_PREPROD.dbo.MAP_TIRS_ORIG_CURR oc 
													ON oc.BE_ID = FACT_ACCT.TIRS_ORIG_TIRS_ORIG_CURR_
                                                INNER JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE TIRS_ROE
													ON TIRS_ROE.TIRS_CURRENCY_CODE = oc.TIRS_ORIG_CURR_CD
												INNER JOIN EDW_PREPROD.dbo.MAP_TIME mt_regdate
													ON mt_regdate.BE_ID = FACT_ACCT.TIRS_ACCT_RGTN_DAY__OID
												INNER JOIN Insight.dbo.accounting_periods ap
													ON mt_regdate.K2PERIOD_OF_TIME = ap.accounting_period_start_date
												
                                      WHERE     MAP_CONTRACT.START_DATE <= GETDATE()
                                                AND MAP_CONTRACT.END_DATE > GETDATE()
                                                AND ATT_CNTRCT_SEC.START_DATE <= GETDATE()
                                                AND ATT_CNTRCT_SEC.END_DATE > GETDATE()
                                                AND MAP_CONTRACT.CLMS_PROCSS_CLM_DEPT = 'N' -- Get only external claims
                                                AND MAP_DOCUMENT_TYPE.TIRS_ACCT_DOC_TYP_NAME IN ('Reported', 'Portfolio' )
                                                AND ( MAP_CONTRACT.PLCY_SRC = 'TIRS'
                                                      AND MAP_CONTRACT.RPT_OFF_CD in ('10', '15', '16')
                                                    )--TIRS Lloyds
                                                AND oc.end_date = '9999-12-31'

                                      UNION ALL



			-- Assumed Claims: Indemnity TIRS 'N'
			-- Losses goes by max date 
			--**************************
                                      SELECT    PolicySource COLLATE Latin1_General_CI_AI,
                                                BusinessType COLLATE Latin1_General_CI_AI,
                                                PolicyNumber COLLATE Latin1_General_CI_AI,
												'' COLLATE Latin1_General_CI_AI AS PolicySectionReference,
                                                ClaimsReference COLLATE Latin1_General_CI_AI,
                                                EventCode COLLATE Latin1_General_CI_AI,
                                                DateClaimAdvised ,
                                                TotalOutstandingSettlement ,
                                                TotalOutstandingOriginal ,
                                                TotalOutstandingUSD ,
                                                TotalPaidSettlement ,
                                                TotalPaidOriginal ,
                                                TotalPaidUSD ,
                                                TotalIncurredSettlement ,
                                                TotalIncurredOriginal ,
                                                TotalIncurredUSD ,
                                                lClaimMovementKey COLLATE Latin1_General_CI_AI,
                                                SettROE ,
                                                SettCurrCode COLLATE Latin1_General_CI_AI,
                                                PaidROEOrig ,
                                                OrigCurrCode COLLATE Latin1_General_CI_AI,
                                                ReserveROEOrig ,
                                                ReserveCurrCode COLLATE Latin1_General_CI_AI,
                                                ReserveROESett ,
                                                ClaimMovementDate ,
                                                isRI ,
                                                RIOverride ,
                                                AuthNetLossAndALAEPaid ,
                                                LAE ,
                                                LAEUSD ,
                                                IndemnityTIRSOriginal ,
                                                IndemnityTIRSUSD ,
                                                CatCode COLLATE Latin1_General_CI_AI,
                                                DateOfLoss ,
                                                SeverityCode COLLATE Latin1_General_CI_AI,
                                                TIRSCurrencyCodeSett COLLATE Latin1_General_CI_AI,
                                                TIRSCurrencyCodeOrig COLLATE Latin1_General_CI_AI,
                                                TIRSCurrencyCodeReserve COLLATE Latin1_General_CI_AI,
                                                PaymentTypeCode COLLATE Latin1_General_CI_AI,
                                                LossDescription COLLATE Latin1_General_CI_AI,
                                                ClaimsProcessedFlag COLLATE Latin1_General_CI_AI,
                                                TIRSRegistratedDate ,
                                                ExternalLossFlag ,
                                                DOCUMENT_NUMBER ,
												'' as claim_handler,
												'' as claim_status,
												accounting_period_key,
 												accounting_period_date,
												insert_datetime
                                      FROM      #tirstemp3
                                      UNION ALL

			-- Assumed Claims: Fee TIRS 'N'
			--**************************
			-- Payment goes by transaction
                                      SELECT DISTINCT
                                                'TIRS' AS PolicySource ,
                                                'Assumed' AS BusinessType ,
                                                CASE WHEN MAP_CONTRACT.CONTRACT_REFERENCE <> ''
                                                     THEN MAP_CONTRACT.CONTRACT_REFERENCE
                                                     ELSE MAP_CONTRACT.CONTRACT_NBR
                                                END AS PolicyNumber ,
												MAP_CONTRACT.SECTION_REFERENCE AS PolicySectionReference ,
                                                'NA' AS ClaimsReference ,
                                                'NA' AS EventCode ,
                                                '01/01/1900' AS DateClaimAdvised ,
                                                CONVERT(DECIMAL(20, 2), 0) AS TotalOutstandingSettlement ,
                                                CONVERT(DECIMAL(20, 2), 0) AS TotalOutstandingOriginal ,
                                                CONVERT(DECIMAL(20, 2), 0) AS TotalOutstandingUSD ,
                                                CONVERT(DECIMAL(20, 2), 0) AS TotalPaidSettlement ,
                                                FACT_ACCT.TIRS_LAE AS TotalPaidOriginal ,
                                                FACT_ACCT.TIRS_LAE_USD AS TotalPaidUSD ,
                                                CONVERT(DECIMAL(20, 2), 0) AS TotalIncurredSettlement ,
                                                FACT_ACCT.TIRS_LAE AS TotalIncurredOriginal ,
                                                FACT_ACCT.TIRS_LAE_USD AS TotalIncurredUSD ,
                                                '' AS lClaimMovementKey ,
                                                SettROE = CAST(CASE
                                                              WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
                                                              THEN 1
                                                              ELSE 0
                                                              END AS NUMERIC(18,
                                                              7)) ,
                                                SettCurrCode = CAST(TIRS_ROE.K1CURRENCY_CODE AS VARCHAR(10)) ,
                                                PaidROEOrig = CAST(CASE
                                                              WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
                                                              THEN 1
                                                              ELSE 0
                                                              END AS NUMERIC(18,
                                                              7)) ,
                                                OrigCurrCode = CAST(TIRS_ROE.K1CURRENCY_CODE AS VARCHAR(10)) ,
                                                ReserveROEOrig = CAST(CASE
                                                              WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
                                                              THEN 1
                                                              ELSE 0
                                                              END AS NUMERIC(18,
                                                              7)) ,
                                                ReserveCurrCode = CAST(TIRS_ROE.K1CURRENCY_CODE AS VARCHAR(10)) ,
                                                ReserveROESett = CAST(CASE
                                                              WHEN TIRS_ROE.K1CURRENCY_CODE = 'USD'
                                                              THEN 1
                                                              ELSE 0
                                                              END AS NUMERIC(18,
                                                              7)) ,
                                                MAP_REGT_DT.K2PERIOD_OF_TIME AS ClaimMovementDate ,
                                                CONVERT(BIT, NULL) AS isRI ,
                                                0 AS RIOverride ,
                                                CONVERT(DECIMAL(20, 2), 0) AS AuthNetLossAndALAEPaid ,

			-- Fee
                                                FACT_ACCT.TIRS_LAE AS LAE ,
                                                FACT_ACCT.TIRS_LAE_USD AS LAEUSD ,

			-- Indemnity 
                                                CONVERT(DECIMAL(20, 2), 0) AS IndemnityTIRSOriginal ,
                                                CONVERT(DECIMAL(20, 2), 0) AS IndemnityTIRSUSD ,
                                                CAST('' AS VARCHAR(10)) AS CatCode ,
                                                '01/01/1900' AS DateOfLoss ,
                                                'NA' AS SeverityCode ,
                                                CAST('NA' AS VARCHAR(10)) AS TIRSCurrencyCodeSett ,
                                                CAST('NA' AS VARCHAR(10)) AS TIRSCurrencyCodeOrig ,
                                                CAST('NA' AS VARCHAR(10)) AS TIRSCurrencyCodeReserve ,
                                                'Fee' AS PaymentTypeCode ,
                                                'NA' AS LossDescription ,
                                                MAP_CONTRACT.CLMS_PROCSS_CLM_DEPT AS ClaimsProcessedFlag ,
                                                MAP_REGT_DT.K2PERIOD_OF_TIME AS TIRSRegistratedDate ,
                                                0 AS ExternalLossFlag ,
                                                FACT_ACCT.DOCUMENT_NUMBER,
												'' as EXMNR_NAME,
												'' as TIRS_CLM_STATUS_CD_NAME,
												ap.accounting_period_key accounting_period_key,
 												mt_regdate.K2PERIOD_OF_TIME AS accounting_period_date,
												mt_regdate.K2PERIOD_OF_TIME AS insert_datetime
                                      FROM      EDW_PREPROD.WHSUSR.RS_RI_Acct FACT_ACCT
															INNER JOIN EDW_PREPROD.dbo.MAP_TIME MAP_ACCT_TO_DT 
																ON MAP_ACCT_TO_DT.BE_ID = FACT_ACCT.TIRS_ACCT_ACCT_TO_DAY__OI
															INNER JOIN EDW_PREPROD.dbo.MAP_TIME MAP_REGT_DT 
																ON MAP_REGT_DT.BE_ID = FACT_ACCT.TIRS_ACCT_RGTN_DAY__OID
															INNER JOIN EDW_PREPROD.dbo.MAP_TIRS_ACCT_DOC_TYP MAP_DOCUMENT_TYPE
																ON FACT_ACCT.TIRS_ACCT_DOC_TYP_OID = MAP_DOCUMENT_TYPE.BE_ID
															INNER JOIN EDW_PREPROD.dbo.map_contract_edw MAP_CONTRACT 
																ON FACT_ACCT.CONTRACT_OID = MAP_CONTRACT.BE_ID
                                                            INNER JOIN EDW_PREPROD.dbo.ATT_CNTRCT_SEC ATT_CNTRCT_SEC 
																ON ATT_CNTRCT_SEC.BE_ID = MAP_CONTRACT.CNTRCT_SEC
                                                            INNER JOIN EDW_PREPROD..MAP_TIRS_ORIG_CURR oc 
																ON oc.BE_ID = FACT_ACCT.TIRS_ORIG_TIRS_ORIG_CURR_
                                                            INNER JOIN EDW_PREPROD.dbo.EDW_TIRS_ROE TIRS_ROE
																ON TIRS_ROE.TIRS_CURRENCY_CODE = oc.TIRS_ORIG_CURR_CD
															INNER JOIN EDW_PREPROD.dbo.MAP_TIME mt_regdate
																ON mt_regdate.BE_ID = FACT_ACCT.TIRS_ACCT_RGTN_DAY__OID
														    INNER JOIN Insight.dbo.accounting_periods ap
																ON mt_regdate.K2PERIOD_OF_TIME = ap.accounting_period_start_date
                                      WHERE     MAP_CONTRACT.START_DATE <= GETDATE()
												--AND MAP_CLAIMS.TIRS_CLM_TYP_NAME  not in  ('Informational Only', 'Sub Claim')
                                                AND MAP_CONTRACT.END_DATE > GETDATE()
                                                AND ATT_CNTRCT_SEC.START_DATE <= GETDATE()
                                                AND ATT_CNTRCT_SEC.END_DATE > GETDATE()
                                                AND MAP_CONTRACT.CLMS_PROCSS_CLM_DEPT = 'N' -- Get only external claims
                                                AND MAP_DOCUMENT_TYPE.TIRS_ACCT_DOC_TYP_NAME IN (
                                                'Reported', 'Portfolio' )
                                                AND ( MAP_CONTRACT.PLCY_SRC = 'TIRS'
                                                      AND MAP_CONTRACT.RPT_OFF_CD in ('10', '15', '16')
                                                    )
                                                AND oc.end_date = '9999-12-31'
							
							  
			 
			 --*** Losses by max date 'Fee' TIRS external
                                      UNION ALL
                                      SELECT    PolicySource COLLATE Latin1_General_CI_AI,
                                                BusinessType COLLATE Latin1_General_CI_AI,
                                                PolicyNumber COLLATE Latin1_General_CI_AI,
												PolicySectionReference COLLATE Latin1_General_CI_AI,
                                                ClaimsReference COLLATE Latin1_General_CI_AI,
                                                EventCode COLLATE Latin1_General_CI_AI,
                                                DateClaimAdvised ,
                                                TotalOutstandingSettlement ,
                                                TotalOutstandingOriginal ,
                                                TotalOutstandingUSD ,
                                                TotalPaidSettlement ,
                                                TotalPaidOriginal ,
                                                TotalPaidUSD ,
                                                TotalIncurredSettlement ,
                                                TotalIncurredOriginal ,
                                                TotalIncurredUSD ,
                                                lClaimMovementKey COLLATE Latin1_General_CI_AI,
                                                SettROE ,
                                                SettCurrCode COLLATE Latin1_General_CI_AI,
                                                PaidROEOrig ,
                                                OrigCurrCode COLLATE Latin1_General_CI_AI,
                                                ReserveROEOrig ,
                                                ReserveCurrCode COLLATE Latin1_General_CI_AI,
                                                ReserveROESett ,
                                                ClaimMovementDate ,
                                                isRI ,
                                                RIOverride ,
                                                AuthNetLossAndALAEPaid ,
                                                LAE ,
                                                LAEUSD ,
                                                IndemnityTIRSOriginal ,
                                                IndemnityTIRSUSD ,
                                                CatCode COLLATE Latin1_General_CI_AI,
                                                DateOfLoss ,
                                                SeverityCode COLLATE Latin1_General_CI_AI,
                                                TIRSCurrencyCodeSett COLLATE Latin1_General_CI_AI,
                                                TIRSCurrencyCodeOrig COLLATE Latin1_General_CI_AI,
                                                TIRSCurrencyCodeReserve COLLATE Latin1_General_CI_AI,
                                                PaymentTypeCode COLLATE Latin1_General_CI_AI,
                                                LossDescription COLLATE Latin1_General_CI_AI,
                                                ClaimsProcessedFlag COLLATE Latin1_General_CI_AI,
                                                TIRSRegistratedDate ,
                                                ExternalLossFlag ,
                                                DOCUMENT_NUMBER,
												'' as EXMNR_NAME,
												'' as TIRS_CLM_STATUS_CD_NAME,
												accounting_period_key,
 												accounting_period_date,
												insert_datetime
                                      FROM      #tirstemp6 ) AS tirs_only
                          GROUP BY  PolicySource ,
                                    BusinessType ,
                                    PolicyNumber ,
									PolicySectionReference ,
                                    ClaimsReference ,
                                    EventCode ,
                                    DateClaimAdvised ,
                                    lClaimMovementKey ,
                                    SettROE ,
                                    SettCurrCode ,
                                    PaidROEOrig ,
                                    OrigCurrCode ,
                                    ReserveROEOrig ,
                                    ReserveCurrCode ,
                                    ReserveROESett ,
                                    ClaimMovementDate ,
                                    isRI ,
                                    RIOverride ,
                                    CatCode ,
                                    DateOfLoss ,
                                    SeverityCode ,
                                    TIRSCurrencyCodeSett ,
                                    TIRSCurrencyCodeOrig ,
                                    TIRSCurrencyCodeReserve ,
                                    PaymentTypeCode ,
                                    LossDescription ,
                                    ClaimsProcessedFlag ,
                                    TIRSRegistratedDate ,
                                    ExternalLossFlag ,
                                    document_number,
									claim_handler,
									claim_status,
									accounting_period_key,
 									accounting_period_date,
									insert_datetime
                        ) t1;
						
		
			/* Logic completed */
						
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

        SET @v_user_message = 'Error: Loading EDW_PREPROD.LLOYDS.TBL_CLAIM_LLYDS between '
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





