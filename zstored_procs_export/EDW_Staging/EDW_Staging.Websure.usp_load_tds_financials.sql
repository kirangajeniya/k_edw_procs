-- Database: EDW_Staging
-- Schema: Websure
-- Procedure: usp_load_tds_financials


CREATE PROCEDURE [Websure].[usp_load_tds_financials]
AS
	/************************************************************************************************************************************************************
    **
	**		Name:	Websure.usp_load_tds_financials
	**		Desc:	This proc stages Websure.usp_load_TDS_Account data
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		???			???					Initial version.
	**		2021-01-25  Colin Daley			WEB-324: adding partition date logic so current period is staged, instead of all data
	**										Changing delete from staging table to truncate
	**		2021-03-28  Colin Daley			SD-147683: if the partition date is > current date we override to use the start of the current month
 	**		2021-04-20  Brent Dej           Add logic for new legal fee insurer ARAG Legal
	**		2021-07-06	Max Hill			Replace filter based on partition date with configurable amount of days. Transactions from the end of months were being lost
	**		2021-07-20	Colin Daley			SD-160423 - revert to partition date (minus five days to cover any potential issues at month end). Configurable days doesn't work for allocations
	**		2021-09-15	Tom Pickrell		create index on temp table #PoliciesAndSectionCodes for update optimzation for rd1 code
	**		2023-06-07	Tom Pickrell		Put future incepting websure policies in the accounting period of the policy inception date instead of the current accounting period
    **      2023-07-31  Robert McGonigle    SD-248769 Remove hard-coded UK tax.
    **      2023-08-17  ststeedman          SD-234950 Accounting Treatment Update - Websure - Cyber: Removed 'ARGO' from three IN clauses and WEBARGCYB elsewhere
    **      2023-09-22  ststeedman          SD-234950 Accounting Treatment Update - Websure - Cyber: Modified filter to use prior month end close date instead of partition date
    **      2024-02-01  Brent Dej           SD-270955 Include new Scheme 692 (GM Commericial UKC)
    **	    2024-07-11	SnGaikwad			#SF-47 Update code to map IRE transactions to Dublin deprtmentcode.
    **      2024-11-26  Robert McGonigle    SD-314433 Change fx rate JOIN to use ISO Code.
	************************************************************************************************************************************************************/

    SET NOCOUNT ON;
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

		-- Set Source key --
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources
        WHERE   source_name = 'Websure';

		/*Get the max available currency exchange rate date*/
		DECLARE @max_available_rate_date VARCHAR(10);
		SELECT  @max_available_rate_date = MAX(JoinMonth)
		FROM    EDW_PREPROD..LOOKUP_GENIUS_CURRENCYRATES;
		
		/* Get current partition date */
 		DECLARE @vdt_partition_date DATETIME;
		SELECT  @vdt_partition_date = current_partition_date
		FROM    EDW_PREPROD.dbo.partition_manager
		WHERE   table_name = 'ALL';

		/* Get current start date */
		DECLARE @vdt_curr_start_date DATETIME;
		SELECT @vdt_curr_start_date = MAX(CloseDate) + 1
		FROM EDW_PREPROD.dbo.LOOKUP_MONTH_END
		WHERE CloseDate < @vdt_partition_date;

--table to map Websure countries to EDW tax codes
IF EXISTS ( SELECT  *
            FROM    tempdb.dbo.sysobjects
            WHERE   id = OBJECT_ID('tempdb.dbo.#CountryToRevenueCodeMapping') )
  DROP TABLE #CountryToRevenueCodeMapping;

CREATE TABLE #CountryToRevenueCodeMapping
(
  Websure_IPTCountryCode varchar(10) NULL
  , EDW_RevenueCode varchar(100) NULL
)

INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('AU', 'I02')  -- 'Austria'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('AUS', 'I01')  -- 'Australia'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('BEL', 'I03') -- 'Belgium'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('BRA', 'I33') -- 'Brazil'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('BUL', 'I41') -- 'Bulgaria'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('CHI', 'I25') -- 'Chile'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('CZE', 'Not classified at this level') -- Czech Republic - do not have
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('DEN', 'I05') -- 'Denmark'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('ESP', 'I21') -- 'Spain'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('ESPN', 'I21') -- 'Spain'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('FIN', 'I06') -- 'Finland'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('FRA', 'I07') -- 'France'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('GB', 'I23') -- 'UK'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('GBCI', 'I23') -- 'UK'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('GBIM', 'I23') -- 'UK'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('GER', 'I08') -- 'Germany'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('HK', 'Not classified at this level') -- Hong Kong - do not have
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('HUN', 'I39') -- 'Hungary'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('IE', 'I11') -- 'Ireland'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('ITA', 'I12') -- 'Italy'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('LUX', 'I14') -- 'Luxembourg'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('MAL', 'I15') -- 'Malta'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('NED', 'I17') -- 'Netherlands'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('POR', 'I19') -- 'Portugal'
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('SA', 'Not classified at this level') -- South Africa - do not have
INSERT INTO #CountryToRevenueCodeMapping (Websure_IPTCountryCode, EDW_RevenueCode) VALUES ('USA', 'Not classified at this level') -- USA - do not have


/*
SELECT * FROM #tds_coverage;

*/

--SELECT * FROM #tds_coverage


--SELECT * FROM  AW_STG.websure.qryEDW_PremiumTransactions  WHERE SchemeCode = 612

		--stage tds data at item-section level--
        IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#tds_coverage') )
        DROP TABLE #tds_coverage;

--this gives us a correct premium value per policy (although there are null locations)
SELECT (LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(p.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(p.PolicyCode AS VARCHAR(10))) AS PolicyCode
, p.CoverFrom, p.CoverTo, p.PolicyEndorsementNumber, p.CreationDate, t.OriginalCurrency
, nlt.PostingDate AS TransDate ,
nlt.PostingDate AS PostingDate ,
CAST(NULL AS varchar(10)) AS ReportingMonth ,
t.TransType ,
t.TransID ,
t.AgentCode,
t.ClientCode,
SUBSTRING(LEFT(i.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', i.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', i.PremiumID) - 1) END) AS PremiumID,
 CASE t.IntermediaryID WHEN 'UWNET' THEN 'PRM' ELSE 'BRK' END AS RevenueCode ,
 ISNULL(t.LocationCode, 99999) AS LocationCode, SUM(ISNULL(t.PremiumOCY, 0.0)) AS TransactionAmount
 , 1 AS GrossPremiumRank
 INTO #tds_coverage
FROM AW_STG.websure.qryEDW_Policy p
JOIN AW_STG.websure.qryEDW_PremiumTransactions t
ON p.PolicyCode = t.PolicyCode
JOIN AW_STG.websure.qryEDW_NLTransactions nlt
ON t.PolicyCode = nlt.PolicyCode
AND t.TransID = nlt.TransID
AND t.AccountCode = nlt.AccountCode
AND t.DepartmentCode = nlt.DepartmentCode
--AND t.HandlerCode = nlt.HandlerCode
JOIN AW_STG.websure.qryEDW_PolicyInsuredItem i ON t.PolicyCode = i.PolicyCode
AND t.InsuredID = i.InsuredID
WHERE 1 = 1
--AND p.PolicyCode = 203713
AND p.SchemeCode IN (612, 672, 692)  -- 2024-02-01 BDej  SD-270955 Include new Scheme 692 (GM Commericial UKC)
AND nlt.PostingDate >= @vdt_curr_start_date

--AND COALESCE((NULLIF(nlt.DepartmentCode, 'GUL')), SUBSTRING(nlt.AccountCode, 1, 2)) = 'AW'
--AND CASE WHEN NULLIF(nlt.DepartmentCode, 'GUL') IS NULL AND SUBSTRING(nlt.AccountCode, 1, 2) = 'AW' THEN 'AWE' ELSE nlt.DepartmentCode END = 'AWE'  -- old

        --proposed
        AND CASE
              WHEN NULLIF(nlt.DepartmentCode, 'GUL') IS NULL AND SUBSTRING(nlt.AccountCode, 1, 2) = 'AW' THEN 'AWE'   -- NULL or GUL
              WHEN nlt.DepartmentCode = 'MAN' AND SUBSTRING(nlt.AccountCode, 1, 2) = 'AW' THEN 'AWE'  -- MAN
			  WHEN nlt.DepartmentCode = 'DUB' AND SUBSTRING(nlt.AccountCode, 1, 2) = 'AW' THEN 'AWE'  -- DUB
              ELSE nlt.DepartmentCode
            END IN ('AWE', 'MAN', 'DUB')


--AND nlt.CancelsRef IS NULL
AND nlt.AccountCode NOT IN ('ABBEY', 'ARAG')  -- seperate query for these
--AND p.PolicyStatus IN ('OnRisk', 'Cancelled', 'Lapsed')
GROUP BY (LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(p.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(p.PolicyCode AS VARCHAR(10)))
, p.CoverFrom, p.CoverTo, p.PolicyEndorsementNumber, p.CreationDate, t.OriginalCurrency
--, p.PolicyStatus
--, nlt.DepartmentCode
, nlt.PostingDate
, ISNULL(t.LocationCode, 99999), t.TransType, t.TransID, t.AgentCode, t.ClientCode, CASE t.IntermediaryID WHEN 'UWNET' THEN 'PRM' ELSE 'BRK' END
,SUBSTRING(LEFT(i.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', i.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', i.PremiumID) - 1) END)

UNION

SELECT (LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(p.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(p.PolicyCode AS VARCHAR(10))) AS PolicyCode
, p.CoverFrom, p.CoverTo, p.PolicyEndorsementNumber, p.CreationDate, t.OriginalCurrency
, nlt.PostingDate AS TransDate ,
nlt.PostingDate AS PostingDate ,
CAST(NULL AS varchar(10)) AS ReportingMonth ,
t.TransType ,
t.TransID ,
t.AgentCode,
t.ClientCode,
SUBSTRING(LEFT(i.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', i.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', i.PremiumID) - 1) END) AS PremiumID,

crcm.EDW_RevenueCode AS RevenueCode ,

 ISNULL(t.LocationCode, 99999) AS LocationCode, SUM(ISNULL(t.IPTOCY, 0.0)) AS TransactionAmount
 , 0 AS GrossPremiumRank
FROM AW_STG.websure.qryEDW_Policy p
JOIN AW_STG.websure.qryEDW_PremiumTransactions t
ON p.PolicyCode = t.PolicyCode
JOIN AW_STG.websure.qryEDW_NLTransactions nlt
ON t.PolicyCode = nlt.PolicyCode
AND t.TransID = nlt.TransID
AND t.AccountCode = nlt.AccountCode
AND t.DepartmentCode = nlt.DepartmentCode
--AND t.HandlerCode = nlt.HandlerCode
JOIN AW_STG.websure.qryEDW_PolicyInsuredItem i ON p.PolicyCode = i.PolicyCode
AND t.InsuredID = i.InsuredID

LEFT JOIN #CountryToRevenueCodeMapping crcm
ON t.IPTCode = crcm.Websure_IPTCountryCode

WHERE 1 = 1
--AND p.PolicyCode = 118052
AND p.SchemeCode IN (612, 672, 692) 
AND nlt.PostingDate >= @vdt_curr_start_date
AND nlt.AccountCode NOT IN ('ABBEY', 'ARAG')  -- seperate query for these
--AND nlt.CancelsRef IS NULL
--AND p.PolicyStatus IN ('OnRisk', 'Cancelled', 'Lapsed')  -- we no longer filter by policy status, everything with a premium or nl transaction gets included

--AND COALESCE((NULLIF(nlt.DepartmentCode, 'GUL')), SUBSTRING(nlt.AccountCode, 1, 2)) = 'AW'
--AND CASE WHEN NULLIF(nlt.DepartmentCode, 'GUL') IS NULL AND SUBSTRING(nlt.AccountCode, 1, 2) = 'AW' THEN 'AWE' ELSE nlt.DepartmentCode END = 'AWE'  -- old

        --proposed
        AND CASE
              WHEN NULLIF(nlt.DepartmentCode, 'GUL') IS NULL AND SUBSTRING(nlt.AccountCode, 1, 2) = 'AW' THEN 'AWE'   -- NULL or GUL
              WHEN nlt.DepartmentCode = 'MAN' AND SUBSTRING(nlt.AccountCode, 1, 2) = 'AW' THEN 'AWE'  -- MAN
			  WHEN nlt.DepartmentCode = 'DUB' AND SUBSTRING(nlt.AccountCode, 1, 2) = 'AW' THEN 'AWE'  -- DUB
              ELSE nlt.DepartmentCode
            END IN ('AWE', 'MAN', 'DUB')

GROUP BY (LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(p.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(p.PolicyCode AS VARCHAR(10)))
, p.CoverFrom, p.CoverTo, p.PolicyEndorsementNumber, p.CreationDate, t.OriginalCurrency
--, p.PolicyStatus
--, nlt.DepartmentCode
, nlt.PostingDate
, ISNULL(t.LocationCode, 99999), t.TransType, t.TransID, t.AgentCode, t.ClientCode
,SUBSTRING(LEFT(i.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', i.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', i.PremiumID) - 1) END)
, crcm.EDW_RevenueCode

UNION

SELECT --nlt.TransID, MIN(nlt.PostingDate)

(LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(p.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(p.PolicyCode AS VARCHAR(10))) AS PolicyCode
, p.CoverFrom, p.CoverTo, p.PolicyEndorsementNumber, p.CreationDate, t.OriginalCurrency
, nlt.PostingDate AS TransDate ,
nlt.PostingDate AS PostingDate ,
CAST(NULL AS varchar(10)) AS ReportingMonth ,
t.TransType ,
t.TransID ,
t.AgentCode,
t.ClientCode,
SUBSTRING(LEFT(i.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', i.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', i.PremiumID) - 1) END) AS PremiumID,
 CASE t.AccountCode WHEN 'ABBEY' THEN 'WEBABBLEG' WHEN 'ARAG' THEN 'WEBARAGLE' ELSE 'XXX' END AS RevenueCode ,
 ISNULL(t.LocationCode, 99999) AS LocationCode, SUM(ISNULL(t.PremiumOCY, 0.0) + ISNULL(t.IPTSCY, 0.0)) AS TransactionAmount
 , 1 AS GrossPremiumRank
FROM AW_STG.websure.qryEDW_Policy p
JOIN AW_STG.websure.qryEDW_PremiumTransactions t
ON p.PolicyCode = t.PolicyCode
JOIN AW_STG.websure.qryEDW_NLTransactions nlt
ON t.PolicyCode = nlt.PolicyCode
AND t.TransID = nlt.TransID
AND t.AccountCode = nlt.AccountCode
AND t.DepartmentCode = nlt.DepartmentCode
--AND t.HandlerCode = nlt.HandlerCode
JOIN AW_STG.websure.qryEDW_PolicyInsuredItem i ON t.PolicyCode = i.PolicyCode
AND t.InsuredID = i.InsuredID
WHERE 1 = 1
--AND p.PolicyCode = 291463
AND p.SchemeCode IN (612, 672, 692) 
AND nlt.PostingDate >= @vdt_curr_start_date

--AND COALESCE((NULLIF(nlt.DepartmentCode, 'GUL')), SUBSTRING(nlt.AccountCode, 1, 2)) = 'AW'
--AND CASE WHEN NULLIF(nlt.DepartmentCode, 'GUL') IS NULL AND SUBSTRING(nlt.AccountCode, 1, 2) = 'AW' THEN 'AWE' ELSE nlt.DepartmentCode END = 'AWE'  -- old

        --proposed
        AND CASE
              WHEN NULLIF(nlt.DepartmentCode, 'GUL') IS NULL AND SUBSTRING(nlt.AccountCode, 1, 2) = 'AW' THEN 'AWE'   -- NULL or GUL
              WHEN nlt.DepartmentCode = 'MAN' AND SUBSTRING(nlt.AccountCode, 1, 2) = 'AW' THEN 'AWE'  -- MAN
			  WHEN nlt.DepartmentCode = 'DUB' AND SUBSTRING(nlt.AccountCode, 1, 2) = 'AW' THEN 'AWE'  -- DUB
              ELSE nlt.DepartmentCode
            END IN ('AWE', 'MAN', 'DUB')

AND nlt.AccountCode IN ('ABBEY', 'ARAG')
GROUP BY (LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(p.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(p.PolicyCode AS VARCHAR(10)))
, p.CoverFrom, p.CoverTo, p.PolicyEndorsementNumber, p.CreationDate, t.OriginalCurrency
--, p.PolicyStatus
--, nlt.DepartmentCode
, nlt.PostingDate
, ISNULL(t.LocationCode, 99999), t.TransType, t.TransID, t.AgentCode, t.ClientCode, CASE t.AccountCode WHEN 'ABBEY' THEN 'WEBABBLEG' WHEN 'ARAG' THEN 'WEBARAGLE' ELSE 'XXX' END
,SUBSTRING(LEFT(i.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', i.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', i.PremiumID) - 1) END)

/*
SELECT * FROM #tds_coverage WHERE PolicyCode = '142743/291463' AND PremiumID = 'CLE' ORDER BY RevenueCode
SELECT * FROM #tds_coverage WHERE PolicyCode = '155793/209763' AND PremiumID = 'CLE' ORDER BY RevenueCode

ORDER BY PremiumID, RevenueCode, LocationCode, TransactionAmount

SELECT * FROM aw_stg.websure.qryEDW_PremiumTransactions WHERE TransID = 195473
SELECT * FROM aw_stg.websure.qryEDW_NLTransactions WHERE TransID = 195473
*

SELECT DISTINCT ContractCode FROM aw_stg.websure.qryEDW_PremiumTransactions WHERE AccountCode IN ('ABBEY')
SELECT DISTINCT ContractCode FROM aw_stg.websure.qryEDW_PremiumTransactions WHERE AccountCode IN ('ARGO')

SELECT * FROM aw_stg.websure.qryEDW_PremiumTransactions WHERE AccountCode IN ('ARGO')
SELECT * FROM aw_stg.websure.qryEDW_PremiumTransactions WHERE TransID = 155763

--we need a way to get the abbey argo brk amount into the abbey argo bucket, so that it doesn't go into the aw brk bucket

SELECT * FROM #tds_coverage_ranked WHERE PolicyCode = '142743/291463'
ORDER BY PremiumID, RevenueCode, LocationCode, TransactionAmount

SELECT * FROM #tds_gross WHERE PolicyCode = '142743/291463'  -- cle (abbey premium id in this example) has the correct amount
*/

--there is an issue where we have 42 records with CY but they have no Argo account code, we've reversed them (identifiying them as argo)
--so we need to ensure we log them as argo when we reload them

-- UPDATE #tds_coverage
-- SET RevenueCode = 'WEBARGCYB'
-- WHERE PremiumID = 'CY'
-- AND RevenueCode = 'PRM'


      IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#tds_coverage_ranked') )
        DROP TABLE #tds_coverage_ranked;

      SELECT PolicyCode, CoverFrom, CoverTo, PolicyEndorsementNumber, CreationDate, OriginalCurrency, TransDate,
             PostingDate , ReportingMonth , TransType , TransID, AgentCode, ClientCode, PremiumID, LocationCode, RevenueCode , SUM(TransactionAmount) AS TransactionAmount
             --, RANK() OVER (PARTITION BY PolicyCode, PremiumID, LocationCode, AgentCode, PostingDate ORDER BY PolicyCode, PremiumID, LocationCode, AgentCode, PostingDate) AS GrossPremiumRank
			 --, RANK() OVER (PARTITION BY PolicyCode, PremiumID, TransID ORDER BY PremiumID, PostingDate) AS GrossPremiumRank
      INTO #tds_coverage_ranked
      FROM #tds_coverage
      --WHERE PolicyCode = 212643
      WHERE 1 = 1
      --AND PremiumID = 'ZZ'
      AND RevenueCode IN ('PRM', 'WEBABBLEG', 'WEBARAGLE')
	  GROUP BY PolicyCode, CoverFrom, CoverTo, PolicyEndorsementNumber, CreationDate, OriginalCurrency, TransDate,
             PostingDate , ReportingMonth , TransType , TransID, AgentCode, ClientCode, PremiumID, LocationCode, RevenueCode


	  --need a rank value for brk also?
	  --SELECT * FROM #tds_coverage_ranked WHERE PolicyCode = 203203 ORDER BY PremiumID, RevenueCode, TransactionAmount, GrossPremiumRank
	  --SELECT * FROM #tds_coverage_ranked WHERE PolicyCode = 203203  ORDER BY PremiumID,
--SELECT PolicyCode, PremiumID, LocationCode, AgentCode, TransactionAmount FROM #tds_coverage_ranked WHERE PolicyCode = 203203 ORDER BY PremiumID, PostingDate--, TransactionAmount, GrossPremiumRank
/*
      UPDATE tds
      SET tds.GrossPremiumRank = tdsr.GrossPremiumRank
--SELECT tds.PremiumID, tds.LocationCode, tds.TransactionAmount, tds.GrossPremiumRank, tdsr.GrossPremiumRank
      FROM #tds_coverage tds
      JOIN #tds_coverage_ranked tdsr
      ON tds.PolicyCode = tdsr.PolicyCode
      AND tds.CoverFrom = tdsr.CoverFrom
      AND tds.CoverTo = tdsr.CoverTo
      AND tds.PolicyEndorsementNumber = tdsr.PolicyEndorsementNumber
      AND tds.CreationDate = tdsr.CreationDate
      AND tds.OriginalCurrency = tdsr.OriginalCurrency
      AND tds.TransDate = tdsr.TransDate
      AND tds.PostingDate = tdsr.PostingDate
      AND tds.TransType = tdsr.TransType
      AND tds.TransID = tdsr.TransID
      AND tds.AgentCode = tdsr.AgentCode
      AND tds.ClientCode = tdsr.ClientCode
      AND tds.PremiumID = tdsr.PremiumID
      AND tds.RevenueCode = tdsr.RevenueCode
      WHERE 1 = 1
	--  AND tds.PolicyCode = 203203
--ORDER BY tds.PremiumID, tds.LocationCode, tds.TransactionAmount, tds.GrossPremiumRank, tdsr.GrossPremiumRank
*/
	  --this is differnt from uat at this point
	--  SELECT * FROM #tds_coverage WHERE PolicyCode = 203203 ORDER BY PremiumID, RevenueCode, TransactionAmount, GrossPremiumRank

       --For each policy, update the PRM amount to be the gross premium, i.e. prm + brk
       IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#tds_gross') )
        DROP TABLE #tds_gross;

SELECT PolicyCode, AgentCode, PremiumID, LocationCode, TransID, SUM(Premium) + SUM(Deductions) AS GrossPremium
       INTO #tds_gross
       FROM
       (
       SELECT cov.PolicyCode, cov.AgentCode, cov.PremiumID, cov.LocationCode, cov.TransID, SUM(cov.TransactionAmount) AS Premium, 0 AS Deductions
       FROM #tds_coverage cov
       WHERE RevenueCode = 'PRM'
       --AND PolicyCode IN (203203)
       AND PremiumID NOT IN ('CLE')
       GROUP BY cov.PolicyCode, cov.AgentCode, cov.PremiumID, cov.LocationCode, cov.TransID
       UNION
       SELECT cov.PolicyCode, cov.AgentCode, cov.PremiumID, cov.LocationCode, cov.TransID, 0 AS Premium, SUM(cov.TransactionAmount) AS Deductions
       FROM #tds_coverage cov
       WHERE RevenueCode NOT IN ('PRM')

	   AND RevenueCode NOT IN (SELECT DISTINCT EDW_RevenueCode FROM #CountryToRevenueCodeMapping)

       --AND PolicyCode IN (203203)
       AND PremiumID NOT IN ('CLE')
       GROUP BY cov.PolicyCode, cov.AgentCode, cov.PremiumID, cov.LocationCode, cov.TransID
       )l
       GROUP BY PolicyCode, AgentCode, PremiumID, LocationCode, TransID

--have  aseperate gross query for cle
		       IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#tds_grossAbbey') )
        DROP TABLE #tds_grossAbbey;

SELECT PolicyCode, AgentCode, PremiumID, LocationCode, TransID, SUM(Premium) + SUM(Deductions) AS GrossPremium
       INTO #tds_grossAbbey
       FROM
       (
       --for the Abbey records, the PRM reload values are correct here
       SELECT cov.PolicyCode, cov.AgentCode, cov.PremiumID, cov.LocationCode, cov.TransID, SUM(cov.TransactionAmount) AS Premium, 0 AS Deductions
       FROM #tds_coverage cov
       WHERE RevenueCode IN ('PRM', 'WEBABBLEG', 'WEBARAGLE')
       --WHERE RevenueCode IN ('PRM')
--       AND PolicyCode IN ('142743/291463', '155793/209763')
       AND PremiumID IN ('CLE')
       GROUP BY cov.PolicyCode, cov.AgentCode, cov.PremiumID, cov.LocationCode, cov.TransID
       UNION
       SELECT cov.PolicyCode, cov.AgentCode, cov.PremiumID, cov.LocationCode, cov.TransID, 0 AS Premium, SUM(cov.TransactionAmount) AS Deductions
       FROM #tds_coverage cov
       --WHERE RevenueCode IN ('I23')  -- only add the AW tax
	   WHERE RevenueCode IN (SELECT DISTINCT EDW_RevenueCode FROM #CountryToRevenueCodeMapping)

--       AND PolicyCode IN ('142743/291463', '155793/209763')
       AND PremiumID IN ('CLE')
       GROUP BY cov.PolicyCode, cov.AgentCode, cov.PremiumID, cov.LocationCode, cov.TransID
       )l
       GROUP BY PolicyCode, AgentCode, PremiumID, LocationCode, TransID
	   --rank is differnt in uat in tdscoverage at thispoint
              --SELECT * FROM #tds_coverage        WHERE PolicyCode IN (203203) ORDER BY PremiumID, RevenueCode, LocationCode, TransID, TransactionAmount
			  --SELECT * FROM #tds_gross        WHERE PolicyCode IN (203203) ORDER BY PremiumID,LocationCode,GrossPremiumRank, GrossPremium-- AND PremiumID = 'BI' AND RevenueCode = 'PRM'


       UPDATE cov
       SET cov.TransactionAmount = gp.GrossPremium
       FROM #tds_coverage cov
       JOIN #tds_gross gp
       ON cov.PolicyCode = gp.PolicyCode
       AND cov.PremiumID = gp.PremiumID
       AND cov.LocationCode = gp.LocationCode
       AND cov.AgentCode = gp.AgentCode
       AND cov.TransID = gp.TransID
       WHERE 1 = 1
       AND cov.RevenueCode = 'PRM'
       AND cov.PremiumID NOT IN ('CLE')


       UPDATE cov
       SET cov.TransactionAmount = gp.GrossPremium
       FROM #tds_coverage cov
       JOIN #tds_grossAbbey gp
       ON cov.PolicyCode = gp.PolicyCode
       AND cov.PremiumID = gp.PremiumID
       AND cov.LocationCode = gp.LocationCode
       AND cov.AgentCode = gp.AgentCode
       AND cov.TransID = gp.TransID
       WHERE 1 = 1
       AND cov.RevenueCode IN ('WEBABBLEG', 'WEBARAGLE')
       --AND cov.RevenueCode IN ('PRM')
       AND cov.PremiumID IN ('CLE')

       --before we do the next update, we should remove any Abbey argo brokerage amounts - but how do we find them?
       --We might also want to remove the BRK amounts from the gross Abbey premium
       --get a list of records with
       IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#tds_abbey') )
        DROP TABLE #tds_abbey;

       SELECT DISTINCT cov.PolicyCode, cov.PremiumID, cov.LocationCode, cov.AgentCode, cov.TransID, cov.RevenueCode
       INTO #tds_abbey
       FROM #tds_coverage cov
       WHERE cov.RevenueCode IN ('WEBABBLEG', 'WEBARAGLE')
       ORDER BY cov.PolicyCode, cov.PremiumID, cov.LocationCode, cov.AgentCode, cov.TransID, cov.RevenueCode


--       SELECT * FROM #tds_abbey WHERE PolicyCode IN ('142743/291463', '155793/209763') ORDER BY PolicyCode, PremiumID
--       SELECT * FROM #tds_coverage WHERE PolicyCode IN ('142743/291463', '155793/209763') AND PremiumID = 'CLE' ORDER BY PolicyCode, RevenueCode

       --before we delete anything, we need to remove the BRK amounts from the 'WEBABBLEG', 'WEBARGCYB' values
       --UPDATE cov
       --SET cov.TransactionAmount = (cov.TransactionAmount - brk.TransactionAmount)
       --FROM #tds_coverage cov
       --JOIN #tds_coverage brk
       --ON cov.PolicyCode = brk.PolicyCode
       --AND cov.PremiumID = brk.PremiumID
       --AND cov.AgentCode = brk.AgentCode
       --AND cov.TransID = brk.TransID
       --AND cov.RevenueCode IN ('WEBABBLEG', 'WEBARGCYB')
       --AND brk.RevenueCode = 'BRK'
       --WHERE cov.PolicyCode IN ('142743/291463', '155793/209763') AND cov.PremiumID = 'CLE'
--       WHERE cov.RevenueCode NOT IN ('WEBABBLEG', 'WEBARGCYB')



       --We'll also be deleting PRM amounts from CLE here - including the AW amounts - is that correct? No
       --SELECT *
       DELETE cov
       FROM #tds_coverage cov
       JOIN #tds_abbey tda
       ON cov.PolicyCode = tda.PolicyCode
       AND cov.PremiumID = tda.PremiumID
       AND cov.AgentCode = tda.AgentCode
       AND cov.TransID = tda.TransID
       WHERE cov.RevenueCode NOT IN ('WEBABBLEG', 'WEBARAGLE')
       --AND cov.PolicyCode IN ('142743/291463', '155793/209763')
       --ORDER BY cov.PolicyCode, cov.PremiumID, cov.RevenueCode, cov.LocationCode, cov.TransactionAmount

       UPDATE #tds_coverage
       SET TransactionAmount = (TransactionAmount * -1)
       WHERE RevenueCode NOT IN ('PRM', 'WEBABBLEG', 'WEBARAGLE')
	   AND RevenueCode NOT IN (SELECT DISTINCT EDW_RevenueCode FROM #CountryToRevenueCodeMapping)
       --AND TransactionAmount > 0  -- some tax values might already be -ve

		--ORDER BY p.PolicyCode, i.InsuredID, i.LineNumber, p.CreationDate

--SELECT * FROM AW_STG.websure.qryEDW_PremiumTransactions WHERE TransactionKey IN (26175, 26176)

				--SELECT * FROM #tds_coverage;
				--1,619,333.05
				--SELECT SUM(TransactionAmount) FROM #tds_coverage;
				--SELECT * FROM #tds_coverage;

				--1,619,333.05 - total available should match the total with the joins above.
				--otherwise we're excluding some data.
				--SELECT SUM(PremiumOCY) FROM AW_STG.websure.qryEDW_PremiumTransactions WHERE SchemeCode = 612
/*
       --determine the correct accounting period
       IF EXISTS ( SELECT  *
                    FROM    tempdb.dbo.sysobjects
                    WHERE   id = OBJECT_ID('tempdb.dbo.#AccountingPeriods') )
        DROP TABLE #AccountingPeriods;

       SELECT ap_previous.accounting_period_close_date AS MonthStartDateTime
       , lme.ReportingMonth AS ReportingMonth
       , ap.accounting_period_close_date AS MonthEndDateTime
       INTO #AccountingPeriods
       FROM EDW_PREPROD.dbo.accounting_periods ap
       LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap_previous
       ON (ap.accounting_period_key - 1)  = (ap_previous.accounting_period_key)
       LEFT JOIN EDW_PREPROD.dbo.LOOKUP_MONTH_END lme_previous
       ON CAST(ap_previous.accounting_period_close_date AS DATE) = lme_previous.CloseDate
       LEFT JOIN EDW_PREPROD.dbo.LOOKUP_MONTH_END lme
       ON CAST(ap.accounting_period_close_date AS DATE) = lme.CloseDate
       LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap_next
       ON (ap.accounting_period_key + 1)  = (ap_next.accounting_period_key)
       LEFT JOIN EDW_PREPROD.dbo.LOOKUP_MONTH_END lme_next
       ON CAST(ap_next.accounting_period_close_date AS DATE) = lme_next.CloseDate

	   --We want the start and end month dates to be as close to midnight as possible
	   UPDATE #AccountingPeriods
	   SET MonthStartDateTime = DATEADD(SECOND, -1, (DATEADD(dd, 1, CAST(CAST(MonthStartDateTime AS date) AS datetime))))
	   , MonthEndDateTime = DATEADD(SECOND, -1, (DATEADD(dd, 1, CAST(CAST(MonthEndDateTime AS date) AS datetime))))
	   WHERE MonthStartDateTime >= '2017-12-15 15:00:00.000'

--       SELECT * FROM #tds_coverage cov ORDER BY cov.PeriodDate

			 UPDATE cov
       SET cov.ReportingMonth = REPLACE(ap.ReportingMonth, '/', 'M')
       FROM #tds_coverage cov
       LEFT JOIN #AccountingPeriods ap
       --ON cov.CoverFrom BETWEEN ap.MonthStartDateTime AND ap.MonthEndDateTime
	   ON cov.TransDate BETWEEN ap.MonthStartDateTime AND ap.MonthEndDateTime
	   */


				/*delete table before load*/
				TRUNCATE TABLE  EDW_Staging.Websure.TDS_Financials;


                INSERT  INTO EDW_Staging.Websure.TDS_Financials
                        ( PolicyCoverageCode ,
                          RIPolicyCoverageCode ,
                          PolicySectionDetailCode ,
                          RIPolicySectionDetailCode ,
                          Time_TransactionDate ,
                          Time_AccountingDate ,
                          Time_ReportingDate ,
                          Time_EntryDate ,
                          Time_AccountedFromDate ,
                          Time_AccountedToDate ,
                          Time_AccountingPeriod ,
                          Time_GeniusTransactionDate ,
                          Participant_MajorParticipantCode ,
                          Participant_MinorParticipantCode ,
                          JournalTypeCode ,
                          TransactionTypeCode ,
                          RevenueCode ,
                          OrigCurrencyCode ,
                          GrossRICode ,
                          PremiumFlag ,
                          AccumulationSequence ,
                          TransactionAmount ,
                          TransactionAmountUSD ,
                          ExchangeRate ,
                          AuditNumber ,
                          CededPremiumPercentage ,
                          StatsLedgerSeq ,
                          EarningsStart ,
                          EarningsEnd ,
                          TotalEarningDays ,
                          Participant_ShareOfWhole ,
                          StatsHeaderSeq ,
                          PayeeCode ,
                          ClaimsSectionCode ,
                          StatsSecSeq ,
                          StatsAmtSeq ,
                          StatsPostingSeq ,
                          OrigBrkrCode ,
                          TransactionBranchCode ,
                          TransactionBrokerCode ,
                          TransactionInsurerCode ,
                          TransactionAssuredCode ,
                          NarrativeGroupCode ,
						  TRANSACTION_REFERENCE ,
                          TransDesc ,
                          TransactionRef1 ,
                          TransactionRef2 ,
                          ClosedAmtOrig ,
                          ClosedAmtAcct ,
                          TotAllocAmtOrig ,
                          TotAllocAmtUSD ,
                          SettXDiffUSD ,
                          WriteOffOrig ,
                          WriteOffUSD ,
                          WriteOffSett ,
                          WriteOffSettCurr ,
                          SettlementDueDate ,
                          AllocationStatus ,
                          TotUnallocAmtOrig ,
                          TotUnallocAmtUSD ,
                          PreAllocationGroup ,
                          LineOfBusinessCode ,
                          LineOfBusiness ,
                          TransactionASLOB ,
                          ICP ,
                          ICPFlag ,
                          Time_AdjustedAccountingPeriod ,
                          policy_code ,
                          loaded_by_subquery ,
                          source_key ,
                          transaction_product_dept_code ,
                          reporting_currency_code_1 ,
                          reporting_currency_code_2 ,
                          reporting_currency_rate_1 ,
                          reporting_currency_rate_2 ,
						  REINSDESIGNATIONCODE1 ,
						  REINSDESIGNATIONCODE2,
						  PostingDate
				        )
                        SELECT  '-9999' AS PolicyCoverageCode ,
                                '-9999' AS RIPolicyCoverageCode ,
                                (CAST(cov.PolicyCode AS VARCHAR)
                                + '_' + cov.PremiumID
                                + '_' + CAST(cov.LocationCode AS VARCHAR)) AS PolicySectionDetailCode ,
                                --CAST(cov.PolicyCode AS VARCHAR) + '_'
                                --+ CAST(cov.InsuredID AS VARCHAR) + '_'
                                --+ CAST(cov.LineNumber AS VARCHAR) AS PolicySectionDetailCode ,
                                '-9999' AS RIPolicySectionDetailCode ,
								d.new_transaction_date AS Time_TransactionDate ,
                                --cov.ReportingMonth + 'D01' AS Time_AccountingDate ,
								LEFT(trn_d.kalido_join_date, 7) + 'D01' AS Time_AccountingDate ,
								LEFT(trn_d.kalido_join_date, 7) + 'D01' AS Time_ReportingDate
								--,ent_d.kalido_join_date AS Time_EntryDate 		--revised
								,trn_d.kalido_join_date AS Time_EntryDate
								,com_d.kalido_join_date AS Time_AccountedFromDate
								,exp_d.kalido_join_date AS Time_AccountedToDate
								,LEFT(trn_d.kalido_join_date, 7) AS Time_AccountingPeriod
								,trn_d.kalido_join_date AS Time_GeniusTransactionDate ,
                                '-9999' AS Participant_MajorParticipantCode ,
                                '-9999' AS Participant_MinorParticipantCode ,
                                '3' AS JournalTypeCode ,
                                ty.EDW_TransactionTypeCode AS TransactionTypeCode ,
                                cov.RevenueCode ,
                                cov.OriginalCurrency AS OrigCurrencyCode ,
                                '1' AS GrossRICode ,
                                ( CASE WHEN cov.RevenueCode = 'PRM' THEN 'Y'
                                       ELSE '-9999'
                                  END ) AS PremiumFlag ,
                                ( CASE WHEN cov.RevenueCode IN ( 'PRM' )
                                       THEN '1'
                                       WHEN cov.RevenueCode IN ( 'COM', 'BRK' )
                                       THEN '2'
                                       ELSE '-9999'
                                  END ) AS AccumulationSequence ,
                                cov.TransactionAmount AS TransactionAmount ,
                                cov.TransactionAmount * x.ExchangeRate AS TransactionAmountUSD ,
                                x.ExchangeRate AS ExchangeRate ,
                                NULL AS AuditNumber ,
                                0.00 AS CededPremiumPercentage ,
                                NULL AS StatsLedgerSeq ,
                                cov.CoverFrom AS EarningsStart ,
                                cov.CoverTo AS EarningsEnd ,
                                DATEDIFF(DAY, cov.CoverFrom, cov.CoverTo) AS TotalEarningDays ,
                                0.00 AS Participant_ShareOfWhole ,
                                0 AS StatsHeaderSeq ,
                                '-9999' AS PayeeCode ,
                                '-9999' AS ClaimsSectionCode ,
                                0 AS StatsSecSeq ,
                                0 AS StatsAmtSeq ,
                                0 AS StatsPostingSeq ,
                                '-9999' AS OrigBrkrCode ,
                                'LONDON' AS TransactionBranchCode ,  --  old - update this later?
--                                ( 'WEB' + cov.AgentCode ) AS TransactionBrokerCode ,
                                REPLACE((CASE WHEN cov.AgentCode IS NULL THEN '-9999'
                                WHEN cov.AgentCode = '' THEN '-9999'
                                WHEN LEN(cov.AgentCode) > 7 THEN LEFT(cov.AgentCode, 10)
                                ELSE 'WEB' + cov.AgentCode END), '*', '') AS TransactionBrokerCode ,
                                --'WEBAW' AS TransactionInsurerCode ,  -- this has to match an att_TRANSACTION_INSURER entry
								'AWAE' AS TransactionInsurerCode ,  -- this has to match an att_TRANSACTION_INSURER entry
                                ( 'WEB' + CAST(cov.ClientCode AS VARCHAR) ) AS TransactionAssuredCode ,  -- this has to match an att_TRANSACTION_ASSURED entry
                                '-9999' AS NarrativeGroupCode ,
								cov.TransID AS TRANSACTION_REFERENCE,
							    ( CASE WHEN cov.RevenueCode IN ( 'PRM' ) THEN 'Premium'
				      WHEN cov.RevenueCode IN ( 'WEBABBLEG' ) THEN 'Websure Abbey Legal'
                                      WHEN cov.RevenueCode IN ( 'WEBARAGLE' ) THEN 'Websure ARAG Legal'
                                    --   WHEN cov.RevenueCode IN ( 'WEBARGCYB' ) THEN 'Websure Argo Cyber'
                                      WHEN cov.RevenueCode IN ( 'COM' ) THEN 'Commission'
                                      WHEN cov.RevenueCode IN ( 'BRK' ) THEN 'Brokerage'
                                      WHEN cov.RevenueCode IN ( 'I23' ) THEN 'UK Premium Tax - Addition'
                                      ELSE 'Not classified at this level'
                                  END ) AS TransDesc ,
                                cov.PolicyCode AS TransactionRef1 ,
                                --cov.PolicyEndorsementNumber AS TransactionRef2 ,
                                cov.TransID AS TransactionRef2 ,
                                0.00 AS ClosedAmtOrig ,
                                0.00 AS ClosedAmtAcct ,
                                cov.TransactionAmount AS TotAllocAmtOrig ,
                                cov.TransactionAmount * x.ExchangeRate AS TotAllocAmtUSD ,
                                0.00 AS SettXDiffUSD ,
                                0.00 AS WriteOffOrig ,
                                0.00 AS WriteOffUSD ,
                                0.00 AS WriteOffSett ,
                                0.00 AS WriteOffSettCurr ,
                                NULL AS SettlementDueDate ,
                                1 AS AllocationStatus ,
                                0.00 AS TotUnallocAmtOrig ,
                                0.00 AS TotUnallocAmtUSD ,
                                NULL AS PreAllocationGroup ,
                                --'CD' AS LineOfBusinessCode ,
                                --cov.PremiumID AS LineOfBusiness
								LOB.SectionCode AS LineOfBusinessCode,
								LOB.SectionName AS LineOfBusiness,
                                '-9999' AS TransactionASLOB ,
                                0.85 AS ICP ,
                                'Gross' AS ICPFlag ,
                                --cov.ReportingMonth AS Time_AdjustedAccountingPeriod ,
								LEFT(trn_d.kalido_join_date, 7) AS Time_AdjustedAccountingPeriod ,
                                cov.PolicyCode AS policy_code ,
                                1 AS loaded_by_subquery
								,@source_key AS source_key ,
                                'CD' AS transaction_product_dept_code ,
                                'GBP' AS reporting_currency_code_1 ,
                                NULL AS reporting_currency_code_2 ,
                                1 AS reporting_currency_rate_1 ,
                                NULL AS reporting_currency_rate_2,
								NULL AS REINSDESIGNATIONCODE1,
								NULL AS REINSDESIGNATIONCODE2,
								pd.new_transaction_date AS PostingDate -- NR adding this to feed into the audit number function so that the audit numbers don't shift.
                        FROM    #tds_coverage cov
                                LEFT JOIN DM_DataStandard.websure.TransactionTypeMap ty ON ty.websure_TransactionTypeCode = cov.TransType
                                LEFT JOIN DM_DataStandard.websure.PolicyLOB LOB ON LOB.websureSectioncode = cov.PremiumID

								--LEFT OUTER JOIN ETL.dbo.day ent_d ON CAST(CAST(cov.PostingDate AS DATE) AS DATETIME) = ent_d.sql_date
								LEFT OUTER JOIN ETL.dbo.day com_d ON CAST(CAST(cov.CoverFrom AS DATE) AS DATETIME) = com_d.sql_date
								LEFT OUTER JOIN ETL.dbo.day exp_d ON CAST(CAST(cov.CoverTo AS DATE) AS DATETIME) = exp_d.sql_date
								/* NR getdate() ie runtime of this proc will determine the transaction date and ultimately the accounting period
								a transaction will go into. The TDS ssis package only inserts new rows into edw so a new row will go in with the getdate()
								transaction date.
								*/
								--CROSS APPLY AW_STG.dbo.get_transaction_date (GETDATE(),CAST(CAST(cov.coverFrom AS DATE) AS DATETIME)) d
								CROSS APPLY AW_STG.dbo.get_transaction_date (CAST((CAST(@vdt_process_start_datetime AS DATE)) AS DATETIME),CAST((CAST(cov.CoverFrom AS DATE)) AS DATETIME)) d
								/* posting date was originally being used as the date we determined the new transaction date with.
								to avoid a shift in the audit numbers the below pd join has been added to retain consistent audit number generation
								*/
								CROSS APPLY AW_STG.dbo.get_transaction_date (CAST((CAST(cov.PostingDate AS DATE)) AS DATETIME),CAST((CAST(cov.PostingDate AS DATE)) AS DATETIME)) pd
								--CROSS APPLY AW_STG.dbo.get_transaction_date (CAST(CAST(cov.PostingDate AS DATE)),CAST(CAST(cov.coverFrom AS DATE) AS DATETIME)) pd
								LEFT OUTER JOIN ETL.dbo.day trn_d ON d.new_transaction_date = trn_d.sql_date
								LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES AS x
													ON cov.OriginalCurrency = x.ISOCode COLLATE DATABASE_DEFAULT
													AND x.JoinMonth = (CASE WHEN trn_d.accounting_period_code > @max_available_rate_date THEN @max_available_rate_date ELSE trn_d.accounting_period_code END)

        --                        LEFT JOIN EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES
        --                        AS x ON cov.OriginalCurrency = x.CurrencyCode COLLATE DATABASE_DEFAULT
        --                                AND x.JoinMonth = ( CASE
        --                                                      WHEN REPLACE(cov.ReportingMonth, 'M', '/') > @max_available_rate_date
        --                                                      THEN @max_available_rate_date
        --                                                      ELSE REPLACE(cov.ReportingMonth, 'M', '/')
        --                                                    END )
								--LEFT JOIN etl.dbo.day gtran ON gtran.sql_date = CAST(cov.TransDate AS DATE)
                        WHERE cov.TransactionAmount != 0
						AND cov.TransID NOT IN ('654983', '661013', '663813', '665973') -- TEMPORARY FIX TO AVOID INCLUDING A REVERSAL OF A TEST RECORD IN THE CURRENT PERIOD RMG 08/03/2023

--'654983',  -- original test transaction
--'661013', -- reversal of original test transaction
--'663813', -- second test transaction
--'665973' -- reversal of second test transaction
--674183  - third test transaction
--674413 -- reversal of third test transaction


/*
UPDATE t
SET Time_TransactionDate = nd.new_transaction_date
, Time_AccountingPeriod = REPLACE(correct_ap.accounting_period_code,'/','M')
, Time_AdjustedAccountingPeriod = REPLACE(correct_ap.accounting_period_code,'/','M')

SELECT    ap.accounting_period_start_date,ap.accounting_period_close_date,ap.accounting_period_code,t.Time_TransactionDate,
        CAST(p.PolicyInceptionDate AS DATETIME) AS PolicyInceptionDate,p.PolicyCode
		,nd.new_transaction_date,
        correct_ap.accounting_period_code AS correct_accountingperiod
		,correct_ap.accounting_period_date AS correct_accountingperioddate

FROM    EDW_Staging.Websure.TDS_Financials t
        LEFT JOIN EDW_PREPROD.dbo.accounting_periods ap ON ap.accounting_period_code = REPLACE(t.Time_AccountingPeriod,'M','/')
        LEFT JOIN EDW_Staging.Websure.Policy p ON p.source_key = t.source_key AND p.PolicyCode = t.TransactionRef1
        CROSS APPLY AW_STG.dbo.get_transaction_date(t.Time_TransactionDate,CAST(p.PolicyInceptionDate AS DATETIME)) nd
        LEFT JOIN EDW_PREPROD.dbo.accounting_periods correct_ap ON nd.accounting_period_key = correct_ap.accounting_period_key
WHERE    t.source_key=11
        AND t.Time_TransactionDate > ap.accounting_period_close_date

*/
UPDATE tds
SET tds.TransactionBranchCode = CASE WHEN pt.DepartmentCode IN ('MAN') THEN 'MANCHESTER'
                                     WHEN pt.DepartmentCode IN ('DUB') THEN 'DUBLIN'
                                     -- There are cases where a transaction has no associated policy or department, so we need to determine the branch based on the account code
									 WHEN NULLIF(pt.DepartmentCode, '') IS NULL THEN
										CASE WHEN pt.Accountcode IN ('IREEURBANK','IREUSDBANK') THEN 'DUBLIN' ELSE 'LONDON' END
									 ELSE 'LONDON'
							    END  -- proposed
--SELECT tds.TRANSACTION_REFERENCE, pt.TransID, pt.DepartmentCode
FROM EDW_Staging.Websure.TDS_Financials tds
LEFT JOIN AW_STG.websure.qryEDW_PremiumTransactions pt
ON tds.TRANSACTION_REFERENCE = pt.TransID

UPDATE tds
SET tds.TransDesc = ISNULL(map.REV_CD_NAME, 'Not classified at this level')
FROM EDW_Staging.Websure.TDS_Financials tds
--LEFT JOIN #CountryToRevenueCodeMapping crcm
--ON tds.RevenueCode = crcm.EDW_RevenueCode
LEFT JOIN EDW_PREPROD.dbo.MAP_REVENUE_CODE_EDW map
ON tds.RevenueCode COLLATE DATABASE_DEFAULT = map.REV_CD_CD

        --
		--  START CODE BLOCK TO GET RD CODES
		--

		--First populate a temporary table with our policies and section codes
		IF EXISTS ( SELECT  *
					FROM    tempdb.dbo.sysobjects
					WHERE   id = OBJECT_ID('tempdb.dbo.#PoliciesAndSectionCodes') )
			DROP TABLE #PoliciesAndSectionCodes;

		SELECT DISTINCT (LTRIM(RTRIM(ISNULL(NULLIF(SUBSTRING(wpolicy.CertificateNumber,1,15), ''), '-9999'))) + '/' + CAST(wpolicy.PolicyCode AS VARCHAR(10))) AS PolicyCode
            , SUBSTRING(LEFT(qItem.PremiumID, 4), 1, CASE WHEN (CHARINDEX(' ', qItem.PremiumID) - 1) <= 0 THEN 4 ELSE (CHARINDEX(' ', qItem.PremiumID) - 1) END) AS SectionCode
			, CAST(NULL AS VARCHAR(20)) AS REINSDESIGNATIONCODE1
			, CAST(NULL AS VARCHAR(20)) AS REINSDESIGNATIONCODE2
		INTO #PoliciesAndSectionCodes
		FROM aw_stg.websure.qryEDW_Policy wpolicy
        JOIN aw_stg.websure.qryEDW_PolicyInsuredItem qItem
        ON qItem.PolicyCode = wpolicy.PolicyCode
        WHERE 1 = 1
        AND wpolicy.SchemeCode IN (612, 672, 692) 
		AND wpolicy.CoverFrom  >= '2017-12-16'
		AND qItem.PremiumID IS NOT NULL

		--SELECT * FROM #PoliciesAndSectionCodes WHERE REINSDESIGNATIONCODE1 IS NOT NULL

		--
		-- Reinsurance Designation Code
		--

		--SELECT DISTINCT REINSDESIGNATIONCODE1, REINSDESIGNATIONCODE2 FROM EDW_PREPROD.WHSUSR.RS_DIRECT_UNDERWRITING WHERE source_key = 11

		UPDATE wpolicy
			SET REINSDESIGNATIONCODE1 = CASE
			    WHEN SectionCode = 'BD' THEN ext.ExtraInfo45  -- 'Book Debts' AKA Bad Debts
				WHEN SectionCode = 'BI' THEN ext.ExtraInfo45  -- 'BI Perils' - Business Interruption
				WHEN SectionCode = 'CLE' THEN ext.ExtraInfo45 -- 'CLE' - Commercial Legal Expenses
				WHEN SectionCode = 'CLL' THEN ext.ExtraInfo39  -- 'D && O' - Corporate Legal Liability
				WHEN SectionCode = 'CP' THEN ext.ExtraInfo46  -- 'CAR' - Contract Plant
				WHEN SectionCode = 'CW' THEN ext.ExtraInfo45  -- 'CAR' - Contract Works
				WHEN SectionCode = 'CY' THEN ext.ExtraInfo45  -- Cyber
				WHEN SectionCode = 'DO' THEN ext.ExtraInfo37  -- 'D && O' - Directors and Officers
				WHEN SectionCode = 'EL' THEN ext.ExtraInfo45  -- 'Liability' - Employers Liability
				WHEN SectionCode = 'EPL' THEN ext.ExtraInfo38  -- 'D && O' - Employment Practices Liability Section
				WHEN SectionCode = 'GIT' THEN ext.ExtraInfo45  -- Goods In Transit
				WHEN SectionCode = 'HE' THEN ext.ExtraInfo45  -- Healthcare
				WHEN SectionCode = 'MB' THEN ext.ExtraInfo45  -- Machinery Breakdown/Engineering
				WHEN SectionCode = 'MY' THEN ext.ExtraInfo45  -- Money
				WHEN SectionCode = 'PA' THEN ext.ExtraInfo48  -- 'Liability' - Personal Accident
				WHEN SectionCode = 'PD' THEN ext.ExtraInfo45  -- 'PD Perils' - Property Damage
				WHEN SectionCode = 'PI' THEN ext.ExtraInfo45  -- 'PI Q' - Professional Indemnity
				WHEN SectionCode = 'PL' THEN ext.ExtraInfo46  -- 'Liability' - Public Liability
				WHEN SectionCode = 'PR' THEN ext.ExtraInfo47  -- 'Liability' - Products Liability
				WHEN SectionCode = 'SIAR' THEN ext.ExtraInfo46  -- 'PD Perils' - Specified Items All Risks
				WHEN SectionCode = 'TR' THEN ext.ExtraInfo45  -- 'TER' - Terrorism
				WHEN SectionCode = 'ZZ' THEN ext.ExtraInfo45  -- Policy Adjustments
				ELSE ext.ExtraInfo45
			END --AS REINSDESIGNATIONCODE1
		FROM #PoliciesAndSectionCodes wpolicy
		LEFT JOIN aw_stg.websure.tblExtraInfo ext   -- we have no ZZ section code in tblExtraInfo
		--ON ext.RecordID = wpolicy.PolicyCode
		ON ext.RecordID = SUBSTRING(wpolicy.PolicyCode, ((CHARINDEX('/', wpolicy.PolicyCode)) + 1), 8)
		AND CASE
			    WHEN wpolicy.SectionCode = 'BD' THEN 'Book Debts'
				WHEN wpolicy.SectionCode = 'CP' THEN 'CAR'
				WHEN wpolicy.SectionCode = 'CW' THEN 'CAR'
				WHEN wpolicy.SectionCode = 'CY' THEN 'Cyber'
				WHEN wpolicy.SectionCode = 'HE' THEN 'Healthcare'
				WHEN wpolicy.SectionCode = 'EL' THEN 'Liability'
				WHEN wpolicy.SectionCode = 'PA' THEN 'Liability'
				WHEN wpolicy.SectionCode = 'PL' THEN 'Liability'
				WHEN wpolicy.SectionCode = 'PR' THEN 'Liability'
				WHEN wpolicy.SectionCode = 'TR' THEN 'Terror'
				WHEN wpolicy.SectionCode = 'PI' THEN 'PI Q'
        WHEN wpolicy.SectionCode = 'CLL' THEN 'DO'
        WHEN wpolicy.SectionCode = 'EPL' THEN 'DO'
		ELSE wpolicy.SectionCode END = ext.TabName
        WHERE 1 = 1

		CREATE NONCLUSTERED INDEX idx_tmp_PoliciesAndSectionCodes
		ON #PoliciesAndSectionCodes ([PolicyCode],[SectionCode])
		INCLUDE ([REINSDESIGNATIONCODE1])

		--SELECT Policy_Code, PolicySectionDetailCode
		--, (SUBSTRING(PolicySectionDetailCode, ((CHARINDEX('/', PolicySectionDetailCode)) + 1), LEN(PolicySectionDetailCode)))
		--, SUBSTRING((SUBSTRING(sd.PolicySectionDetailCode, ((CHARINDEX('/', sd.PolicySectionDetailCode)) + 1), LEN(sd.PolicySectionDetailCode))), 1, ((CHARINDEX('_', (SUBSTRING(sd.PolicySectionDetailCode, ((CHARINDEX('/', sd.PolicySectionDetailCode)) + 1), LEN(sd.PolicySectionDetailCode))), 8)) - 1))
		-- FROM EDW_Staging.Websure.TDS_Financials sd

		UPDATE sd
		SET REINSDESIGNATIONCODE1 = lim.REINSDESIGNATIONCODE1
--		SELECT sd.Policy_Code, lim.PolicyCode
--		,sd.PolicySectionDetailCode
--		,REVERSE(SUBSTRING((REVERSE(sd.PolicySectionDetailCode)), (CHARINDEX('_', REVERSE(sd.PolicySectionDetailCode)) + 1), (LEN(sd.PolicySectionDetailCode) - (CHARINDEX('_', REVERSE(sd.PolicySectionDetailCode))))))
----		,SUBSTRING((SUBSTRING(sd.PolicySectionDetailCode, ((CHARINDEX('/', sd.PolicySectionDetailCode)) + 1), LEN(sd.PolicySectionDetailCode))), 1, ((CHARINDEX('_', (SUBSTRING(sd.PolicySectionDetailCode, ((CHARINDEX('/', sd.PolicySectionDetailCode)) + 1), LEN(sd.PolicySectionDetailCode))), 8)) - 1))
--		,(lim.PolicyCode + '_' + lim.SectionCode) AS  tempValue
--		,sd.REINSDESIGNATIONCODE1, lim.REINSDESIGNATIONCODE1
		FROM EDW_Staging.Websure.TDS_Financials sd
		JOIN #PoliciesAndSectionCodes lim
		ON sd.Policy_Code = lim.PolicyCode
		--AND sd.SectionCode = (lim.PolicyCode + '_' + lim.SectionCode)
		AND REVERSE(SUBSTRING((REVERSE(sd.PolicySectionDetailCode)), (CHARINDEX('_', REVERSE(sd.PolicySectionDetailCode)) + 1), (LEN(sd.PolicySectionDetailCode) - (CHARINDEX('_', REVERSE(sd.PolicySectionDetailCode))))))
		= (lim.PolicyCode + '_' + lim.SectionCode)
		--AND SUBSTRING((SUBSTRING(sd.PolicySectionDetailCode, ((CHARINDEX('/', sd.PolicySectionDetailCode)) + 1), LEN(sd.PolicySectionDetailCode))), 1, ((CHARINDEX('_', (SUBSTRING(sd.PolicySectionDetailCode, ((CHARINDEX('/', sd.PolicySectionDetailCode)) + 1), LEN(sd.PolicySectionDetailCode))), 8)) - 1))
		 --= (lim.PolicyCode + '_' + lim.SectionCode)
		WHERE sd.REINSDESIGNATIONCODE1 IS NULL
		AND lim.REINSDESIGNATIONCODE1 IS NOT NULL

  --  UPDATE sd
		--SET REINSDESIGNATIONCODE1 = 'RD101'
		--FROM EDW_Staging.Websure.TDS_Financials sd

		UPDATE EDW_Staging.Websure.TDS_Financials
		SET REINSDESIGNATIONCODE1 = CASE
                                  WHEN REINSDESIGNATIONCODE1 IS NULL THEN 'RD101'
                                  --WHEN REINSDESIGNATIONCODE1 LIKE 'RD%' THEN REINSDESIGNATIONCODE1
                                  WHEN REINSDESIGNATIONCODE1 = 'coveredbytreaty' THEN 'RD101'
                                  WHEN REINSDESIGNATIONCODE1 = 'Nett' THEN 'RD104'
                                  ELSE 'RD101'
                                END

        --
		--  END CODE BLOCK TO GET RD CODES
		--

		--Generate Audit numbers--
        UPDATE  EDW_Staging.Websure.TDS_Financials
        SET     AuditNumber = CAST(HASHBYTES('MD5',
                                             CONCAT(PolicySectionDetailCode,
                                                    RIPolicySectionDetailCode,
                                                    Participant_MajorParticipantCode,
                                                    TransactionAmount,
                                                    CASE WHEN RevenueCode = 'Not classified at this level' THEN 'Not_classified_at_this_level' ELSE RevenueCode END,
                                                    TransactionRef2,
                                                    PostingDate)) AS VARCHAR(32)),
				concatenated_audit_string = CONCAT(PolicySectionDetailCode,'_',
                                                    RIPolicySectionDetailCode,'_',
                                                    Participant_MajorParticipantCode,'_',
                                                    TransactionAmount,'_',
                                                    CASE WHEN RevenueCode = 'Not classified at this level' THEN 'Not_classified_at_this_level' ELSE RevenueCode END,'_',
                                                    TransactionRef2,'_',
                                                    PostingDate)
        WHERE   source_key = @source_key;

     --Only 2018 and later entries should be in the TDS
     --DELETE FROM EDW_Staging.Websure.TDS_Financials
     --WHERE CAST((SUBSTRING(Time_AccountingPeriod, 1, 4)) AS int) < 2018

	 DELETE FROM EDW_Staging.Websure.TDS_Financials WHERE policy_code NOT IN (SELECT PolicyCode FROM [EDW_Staging].[Websure].[Policy])


	 --Set the SettlementDueDate
	 UPDATE fin
	 SET SettlementDueDate = CAST(nlt.DueDate AS DATE)
	 FROM EDW_Staging.[Websure].[tds_financials] fin
	 JOIN AW_STG.Websure.qryEDW_NLTransactions nlt
	 ON fin.TRANSACTION_REFERENCE = nlt.TransID

     SELECT @vn_rows_processed = COUNT(*) FROM EDW_Staging.Websure.TDS_Financials

--End of Code--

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

        SET @vs_user_message = 'Error: Loading table_name between '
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