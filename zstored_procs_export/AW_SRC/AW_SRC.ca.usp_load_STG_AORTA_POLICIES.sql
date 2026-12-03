-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_STG_AORTA_POLICIES


CREATE PROCEDURE [ca].[usp_load_STG_AORTA_POLICIES]
AS

	/*****************************************************************************
	**		Name:	 [ca].[usp_load_AORTA_POLICIES]
	**		Desc:
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		?			?					Initial Version
	**		2021-06-29	Colin Daley			Adding to ETL Controller
	**
	******************************************************************************/

SET TRANSACTION ISOLATION LEVEL READ UNCOMMITTED;
SET NOCOUNT ON;

-- SET ANSI_WARNINGS OFF
DECLARE @vs_process_name VARCHAR(100),
	@vn_last_processed_event_id BIGINT,
	@vn_max_event_id BIGINT,
	@vdt_process_start_datetime DATETIME,
	@vdt_process_end_datetime DATETIME,
	@vn_rows_processed BIGINT,
	@vdt_data_datetime DATETIME,
	@vs_user_message VARCHAR(8000),
	@vn_error INT,
	@vn_error_severity INT,
	@vn_error_state INT,
	@vs_object_name VARCHAR(50);

SET @vn_error = 0;
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID);
SET @vn_rows_processed = 0;
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP;

BEGIN TRY
	BEGIN TRANSACTION;

	IF OBJECT_ID(N'tempdb..#p_rev') IS NOT NULL
	BEGIN
		DROP TABLE #p_rev
	END

	IF OBJECT_ID(N'tempdb..#pols') IS NOT NULL
	BEGIN
		DROP TABLE #pols
	END

	IF OBJECT_ID(N'tempdb..#covall') IS NOT NULL
	BEGIN
		DROP TABLE #covall
	END

	IF OBJECT_ID(N'tempdb..#reimb') IS NOT NULL
	BEGIN
		DROP TABLE #reimb
	END

	IF OBJECT_ID(N'tempdb..#p_contact') IS NOT NULL
	BEGIN
		DROP TABLE #p_contact
	END

	IF OBJECT_ID(N'tempdb..#premium_one') IS NOT NULL
	BEGIN
		DROP TABLE #premium_one
	END

	IF OBJECT_ID(N'tempdb..#premium_two') IS NOT NULL
	BEGIN
		DROP TABLE #premium_two
	END

	IF OBJECT_ID(N'tempdb..#comm') IS NOT NULL
	BEGIN
		DROP TABLE #comm
	END

	IF OBJECT_ID(N'tempdb..#liab') IS NOT NULL
	BEGIN
		DROP TABLE #liab
	END

	IF OBJECT_ID(N'tempdb..#lMod') IS NOT NULL
	BEGIN
		DROP TABLE #lMod
	END

	IF OBJECT_ID(N'tempdb..#ptx') IS NOT NULL
	BEGIN
		DROP TABLE #ptx
	END

	IF OBJECT_ID(N'tempdb..#balmin') IS NOT NULL
	BEGIN
		DROP TABLE #balmin
	END

	IF OBJECT_ID(N'tempdb..#rcount') IS NOT NULL
	BEGIN
		DROP TABLE #rcount
	END

	IF OBJECT_ID(N'tempdb..#surplus') IS NOT NULL
	BEGIN
		DROP TABLE #surplus
	END

	SELECT ENTITY_REFERENCE
	INTO #pols
	FROM ca.RT_MIS_QUOTE_POLICIES
	WHERE     1 = 1
    AND TRANSACTION_ACTION IN ( 'cancellation',
                                'changeExpiration',
                                'changeNameAddress',
                                'changeProducer',
                                'convertQuote',
                                'createPolicy',
                                'endorsePolicy',
                                'finalAudit',
                                'quoteEndorseConvert',
                                'redoPolicy',
                                'redoPostBooking',
                                'redoPolicyEndorsement',
                                'reinstatement',
                                'reinstatementAudit',
                                'renewPolicy',
                                'reverseEndorsement',
                                'rewrite' ,
								'reviseFinalAudit' ,
								'cancelAudit')
    AND ENTITY_TYPE = 'POLICY'
    AND DATE_MODIFIED > GETDATE() - 2
    AND BOOKING_DATE > '2018-04-15 23:59'
	AND BOOKING_DATE IS NOT NULL
	AND DISPLAY_POLICY_NUMBER LIKE '6000%'

	SELECT DISPLAY_POLICY_NUMBER
		, RENEWAL_COUNTER
		, MAX(REVISION_NUMBER) AS MAX_REVISION_NUMBER
	INTO #p_rev
	FROM AW_SRC.ca.RT_MIS_QUOTE_POLICIES x
  INNER JOIN #pols ON #pols.ENTITY_REFERENCE = x.ENTITY_REFERENCE
	GROUP BY DISPLAY_POLICY_NUMBER
		, RENEWAL_COUNTER

	SELECT MAX(c.GID) AS GID
		, c.ENTITY_REFERENCE
		, COVERAGE_CODE
		, VEHICLE_NO
		, MAX(LIMIT) AS LIMIT
		, MIN(DEDUCTIBLE) AS DEDUCTIBLE
	INTO #covall
	FROM ca.RT_MIS_CA_ALL_COVERAGES c
	INNER JOIN ca.RT_MIS_QUOTE_POLICIES p ON c.ENTITY_REFERENCE = p.ENTITY_REFERENCE
	INNER JOIN #pols ON #pols.ENTITY_REFERENCE = c.ENTITY_REFERENCE
	GROUP BY c.ENTITY_REFERENCE
		, COVERAGE_CODE
		, VEHICLE_NO

	SELECT  x.ENTITY_REFERENCE ,
        MAX(MAX_AMOUNT_PER_DAY) max_amount_per_day ,
        MAX(MAX_AMT_FOR_ANY_ONE_PERIOD) max_amt_for_any_one_period
	INTO #reimb
	FROM    ca.RT_MIS_COV_CA_RENT_REIMBURSE x
  INNER JOIN #pols ON #pols.ENTITY_REFERENCE = x.ENTITY_REFERENCE
	GROUP BY x.ENTITY_REFERENCE

	SELECT  DISTINCT
        pol.ENTITY_REFERENCE ,
		spr.SPR_PRODUCER_CODE AS PRODUCER_CODE,
        MAX(SCO_DRAGON_PRODUCER_CONTACT_ID) AS SCO_DRAGON_PRODUCER_CONTACT_ID
	INTO #p_contact
	FROM    ca.RT_MIS_PRODUCERS mis
			INNER JOIN ca.SHL_PRODUCERS spr ON spr.SPR_PRODUCER_CODE = mis.PRODUCER_CODE
			INNER JOIN ca.MIS_CONTACTS ON MCN_ENTITY_REFERENCE = ENTITY_REFERENCE
					  AND MCN_FK_COLUMN_NAME = 'PRODUCER_CONTACT'
			INNER JOIN ca.MIS_FOLDER_OBJ_CONTACTS_ASSN ON SPR_PRODUCER_ID = MFC_ENTITY_REFERENCE
			INNER JOIN ca.SDB_CONTACTS sco ON sco.SCO_ID = MFC_CONTACT_ID
											AND CASE WHEN RIGHT(REPLACE(MCN_CONTACT_NAME, ' ',''),2) = 'NA'
													THEN LEFT(REPLACE(MCN_CONTACT_NAME, ' ',''), LEN(REPLACE(MCN_CONTACT_NAME, ' ','')) - 2)
													ELSE REPLACE(MCN_CONTACT_NAME, ' ','') 
												END = REPLACE(COALESCE(SCO_TITLE,'')
														+ COALESCE(SCO_FIRST_NAME, '')
														+ COALESCE(SCO_MIDDLE_NAME, '')
														+ COALESCE(SCO_LAST_NAME, '')
														+ COALESCE(REPLACE(SCO_SUFFIX,'NA',''), ''),' ','')
			INNER JOIN ca.RT_MIS_QUOTE_POLICIES pol ON mis.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
					  AND mis.PRODUCER_OF_RECORD = 'Y'
			INNER JOIN #pols ON #pols.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
	GROUP BY pol.ENTITY_REFERENCE
			, spr.SPR_PRODUCER_CODE

	SELECT DISTINCT
		x.ENTITY_REFERENCE ,
		x.PRODUCER_CODE ,
		SUM(COMMISSION) AS COMMISSION ,
		SUM(COMMISSION_PERCENT) AS COMMISSION_PERCENT
	INTO #comm
	FROM   ( SELECT  RANK() OVER ( PARTITION BY MPM_POLICY_REFERENCE
								ORDER BY COALESCE(MPM_COMMISSION, 0) + COALESCE(MPM_ADJUSTED_COMMISSION, 0) DESC, REPLACE(CONVERT(VARCHAR(10), MPM_DATE_MODIFIED, 112) + CONVERT(VARCHAR(30), MPM_DATE_MODIFIED, 108),':','') DESC,
								( COALESCE(MPM_COMM_PLAN_COMM, 0) + COALESCE(MPM_COMM_PLAN_ADJUSTMENT, 0) ) * .01 ASC ) AS r ,
					MPM_POLICY_REFERENCE AS ENTITY_REFERENCE ,
					MPM_PRODUCER_CODE AS PRODUCER_CODE ,
					COALESCE(MPM_COMMISSION, 0) + COALESCE(MPM_ADJUSTED_COMMISSION, 0) AS COMMISSION ,
					(COALESCE(MPM_COMM_PLAN_COMM, 0) + COALESCE(MPM_COMM_PLAN_ADJUSTMENT, 0)) * .01 AS COMMISSION_PERCENT ,
					MPM_DATE_CREATED AS DATE_CREATED
			FROM    ca.VW_MIS_POLICY_COMMS_FEES comm
      INNER JOIN #pols ON #pols.ENTITY_REFERENCE = comm.MPM_POLICY_REFERENCE
      INNER JOIN #p_contact ON #p_contact.ENTITY_REFERENCE =comm.MPM_POLICY_REFERENCE
							AND #p_contact.PRODUCER_CODE = comm.MPM_PRODUCER_CODE
		) x
	WHERE  r = 1
	GROUP BY x.ENTITY_REFERENCE
			, x.PRODUCER_CODE

	SELECT  GID,
		x.ENTITY_REFERENCE ,
        MAX(COMBINED_SINGLE_LIMIT_DISP) combined_single_limit_disp
	INTO #liab
	FROM    ca.RT_MIS_COV_CA_LIABILITY x
  INNER JOIN #pols ON #pols.ENTITY_REFERENCE = x.ENTITY_REFERENCE
	GROUP BY GID, x.ENTITY_REFERENCE

	SELECT DISTINCT
		pol.ENTITY_REFERENCE ,
		pol.DISPLAY_POLICY_NUMBER ,
		SUM(acv.MCO_TRANSACTION_PREMIUM) AS TRANSACTION_PREMIUM_TOTAL
	INTO #ptx
	FROM   ca.RT_MIS_QUOTE_POLICIES pol
		INNER JOIN ca.MIS_COVERAGES acv ON pol.ENTITY_REFERENCE = acv.MCO_POLICY_REFERENCE
		INNER JOIN ca.LOOKUP_AORTA_COVERAGE_TYPES cvm ON cvm.coverallCoverageCode = acv.MCO_CTI_COVERAGE_CODE
    INNER JOIN #pols ON #pols.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
	GROUP BY pol.ENTITY_REFERENCE ,
		pol.DISPLAY_POLICY_NUMBER

	SELECT pol.DISPLAY_POLICY_NUMBER AS DISPLAY_POLICY_NUMBER ,
		pol.RENEWAL_COUNTER AS RENEWAL_COUNTER ,
		MIN(pol.BOOKING_DATE) AS MIN_BOOKING_DATE ,
		MIN(pol.REVISION_NUMBER) AS MIN_REVISION_NUMBER
	INTO #lMod
	FROM ca.RT_MIS_QUOTE_POLICIES pol
	INNER JOIN #pols ON #pols.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
	GROUP BY pol.DISPLAY_POLICY_NUMBER ,
	pol.RENEWAL_COUNTER

	SELECT DISTINCT
		pol.ENTITY_REFERENCE ,
		pol.DISPLAY_POLICY_NUMBER ,
		SUM(acv.MCO_TRANSACTION_PREMIUM) AS TRANSACTION_PREMIUM_TOTAL
	INTO #balmin
	FROM   ca.RT_MIS_QUOTE_POLICIES pol
			INNER JOIN ca.MIS_COVERAGES acv ON pol.ENTITY_REFERENCE = acv.MCO_POLICY_REFERENCE
      INNER JOIN #pols ON #pols.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
	WHERE 1 = 1
	AND acv.MCO_CTI_COVERAGE_CODE IN ('BAL-MIN', 'RETAIN-MIN','POL-WAIVE-COV','POL_WAIVE_SURC')
	GROUP BY pol.ENTITY_REFERENCE ,
			pol.DISPLAY_POLICY_NUMBER

	SELECT x.ENTITY_REFERENCE
		, COUNT(*) AS rcount
	INTO #rcount
	FROM (
	SELECT DISTINCT pol.ENTITY_REFERENCE
			, cvm.aortaCoverageType
	 FROM   ca.RT_MIS_QUOTE_POLICIES pol
			INNER JOIN ca.MIS_COVERAGES acv ON pol.ENTITY_REFERENCE = acv.MCO_POLICY_REFERENCE
			INNER JOIN ca.LOOKUP_AORTA_COVERAGE_TYPES cvm ON cvm.coverallCoverageCode = acv.MCO_CTI_COVERAGE_CODE
    	INNER JOIN #pols ON #pols.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
	GROUP BY pol.ENTITY_REFERENCE , cvm.aortaCoverageType) AS x
	GROUP BY x.ENTITY_REFERENCE

	SELECT s.entity_reference,
		   C_CONTACT_NAME,
		   C_AGENCY_NAME AS SurplusLinesAgentName,
		   LINE_1 AS SurplusLinesAddressLine1,
		   LINE_2 AS SurplusLinesAddressLine2,
		   CITY AS SurplusLinesCity,
		   STATE_CODE AS SurplusLinesSubdivision,
		   ZIP_CODE AS SurplusLinesPostalCode,
		   C_SUR_LICENSE_NO AS SurplusLinesLicenseNumber,
		   C_SUR_TRANSACTION_NO AS SurplusLinesNJTRX,
		   E_MAIL
	INTO #surplus
	FROM ca.RT_MIS_C_SURPLUS_LINE s
	INNER JOIN #pols ON #pols.ENTITY_REFERENCE = s.ENTITY_REFERENCE
	left join ca.RT_MIS_ADDRESSES a on a.entity_reference = s.entity_reference and a.fk_column_name = 'C_SURPLUS_ADDRESS'
	left join ca.RT_MIS_CONTACTS c on c.entity_reference = s.entity_reference and a.fk_column_name = 'C_SURPLUS_CONTACT'

	SELECT DISTINCT
            ROW_NUMBER() OVER ( PARTITION BY pol.ENTITY_REFERENCE ORDER BY pol.ENTITY_REFERENCE ) AS r ,
            pol.GID ,
            pol.ENTITY_REFERENCE ,
            pol.DATE_CREATED ,
            pol.DATE_MODIFIED ,
            pol.DISPLAY_POLICY_NUMBER AS PolicyNumber ,
            COALESCE(subs.DATE_CREATED,'9999-12-31') AS SubmissionEnteredDate ,
            pol.EFFECTIVE_DATE AS PolicyEffectiveDate ,
            pol.EXPIRATION_DATE AS PolicyExpirationDate ,
            iso.AORTA_COMPANY_NAME_CODE AS IssuingCompany ,
            CASE WHEN SUBSTRING(pol.ENTITY_REFERENCE, 15,
                                1) != '0'
                    THEN pol.DISPLAY_POLICY_NUMBER
                    ELSE NULL
            END AS ExpiringPolicyNumber ,
            insureds.ID AS InsuredId ,
            insureds.BUSINESS_NAME AS InsuredName ,
            insured_addresses.LINE_1 AS InsuredAddressLine1 ,
            insured_addresses.LINE_2 AS InsuredAddressLine2 ,
            insured_addresses.CITY AS InsuredCity ,
            insured_addresses.STATE_CODE AS InsuredSubdivision ,
            insured_addresses.ZIP_CODE AS InsuredPostalCode ,
            insured_addresses.COUNTY AS InsuredCounty ,
            COALESCE(insured_addresses.COUNTRY_CODE, 'USA') AS InsuredCountry ,
            insureds.NAICS_CODE AS InsuredNAICS ,
            insureds.SIC_CODE AS InsuredSIC ,
            NULL AS InsuredDandBNumber ,
            insured_contacts.WEB_SITE AS InsuredWebSite ,
            insured_contacts.E_MAIL AS InsuredEmail ,
            insured_contacts.PHONE_1 AS InsuredPhone ,
            insured_contacts.FAX AS InsuredFax ,
            insureds.FEIN AS InsuredFEIN ,
            prd.C_DRAGON_ID AS ProducerIdd ,
            #p_contact.SCO_DRAGON_PRODUCER_CONTACT_ID AS ProducerContactId ,
            CASE WHEN pol.UNDERWRITER_NAME IN (
                        'Karen Crawford', 'Beth McCormick' )
                    THEN 'Medical'
                    ELSE pol.C_PRODUCT_SEG
            END AS ProductSegment ,
            CASE WHEN CHARINDEX(' ', pol.UNDERWRITER_NAME) > 0
                    THEN SUBSTRING(pol.UNDERWRITER_NAME, 1,
                                CHARINDEX(' ',
                                            pol.UNDERWRITER_NAME)
                                - 1)
                    ELSE pol.UNDERWRITER_NAME
            END AS UnderwriterFirstName ,
            CASE WHEN CHARINDEX(' ', pol.UNDERWRITER_NAME) > 0
                    THEN SUBSTRING(pol.UNDERWRITER_NAME,
                                CHARINDEX(' ',
                                            pol.UNDERWRITER_NAME)
                                + 1,
                                LEN(pol.UNDERWRITER_NAME))
                    ELSE pol.UNDERWRITER_NAME
            END AS UnderwriterLastName ,
            pol.C_BRANCH_NAME AS Branch ,
            subs.C_BUSINESS_TYPE AS BusinessType ,
            CAST(pol.GID AS VARCHAR(255)) + att.TRANSACTION_TYPE AS TransactionId ,
            att.TRANSACTION_TYPE AS TransactionType ,
            COALESCE(pol.TRANS_EFFECTIVE_DATE,
                        '9999-12-31') AS TransactionEffectiveDate ,
            COALESCE(GETDATE(), '9999-12-31') AS TransactionProcessedDate ,
            COALESCE(pol.c_policy_issue_date, '9999-12-31') AS TransactionIssueDate ,
            CASE WHEN pol.TRANSACTION_ACTION = 'cancellation' THEN pol.TRANS_EFFECTIVE_DATE
					WHEN pol.TRANSACTION_ACTION = 'cancelAudit' THEN pol.TRANS_EFFECTIVE_DATE
                    ELSE NULL
            END AS TransactionCancellationDate ,
            CASE pol.TRANSACTION_ACTION
                WHEN 'cancellation' THEN 'F'
				WHEN 'cancelAudit' THEN 'F'
                ELSE NULL
            END AS TransactionCancellationType ,
            pol.TRANSACTION_PREMIUM AS GrossPremiumAmount ,
            cov.MCO_CTI_COVERAGE_CODE AS CoverageCode ,
            ctyp.aortaCoverageType AS CoverageType ,
            cov.MCO_TRANSACTION_PREMIUM AS premiumAllocationAmount,
            COALESCE(states.[State Code] collate database_default,
					veh.RISK_STATE,
                        insured_addresses.STATE_CODE) AS PremiumSubdivision ,
            CASE WHEN COALESCE(#comm.COMMISSION_PERCENT, 0) > 0
                    THEN COALESCE(#comm.COMMISSION_PERCENT, 0)
                    ELSE 0
            END AS PrgmAdmCommissionPercentage ,
            CASE WHEN ABS(COALESCE(#comm.COMMISSION_PERCENT,
                                    0)) > 0
                    THEN cov.MCO_TRANSACTION_PREMIUM
                        * ( COALESCE(#comm.COMMISSION_PERCENT,
                                    0) )
                    ELSE 0
            END AS PrgmAdmCommissionAmount ,
            COALESCE(stf.sur_pct, 0) AS PremiumAllocationSurcharges ,
            COALESCE(stf.tax_pct, 0) AS PremiumAllocationMiscTaxes ,
            COALESCE(stf.fee_pct, 0) AS PremiumAllocationPolicyFees ,
            NULL AS PremiumAllocationMiscFees ,
            #covall.LIMIT AS PerClaimLimit ,
            NULL AS AggregateLimit ,
            #covall.DEDUCTIBLE AS PerClaimDeductible ,
            CASE WHEN pol.TRANSACTION_ACTION IN (
                        'rewrite')
                    THEN polPrev.EFFECTIVE_DATE
					WHEN pol.TRANSACTION_ACTION IN (
                        'convertQuote' )
                    THEN p_rev_pol.EFFECTIVE_DATE
                    WHEN pol.TRANSACTION_ACTION = 'redoPolicy' AND pol.revision_number = '0' AND pol.IS_REWRITE = 'Y'
					THEN p_rev_pol.EFFECTIVE_DATE
					ELSE NULL
            END AS AffiliatedPolicyEffectiveDate ,
            CASE WHEN pol.TRANSACTION_ACTION IN (
                        'rewrite')
                    THEN polPrev.EXPIRATION_DATE
					WHEN pol.TRANSACTION_ACTION IN (
                        'convertQuote' )
                    THEN p_rev_pol.EXPIRATION_DATE
                    WHEN pol.TRANSACTION_ACTION = 'redoPolicy' AND pol.revision_number = '0' AND pol.IS_REWRITE = 'Y'
					THEN p_rev_pol.EXPIRATION_DATE
					ELSE NULL
            END AS AffiliatedPolicyExpirationDate ,
            nyftz.NYFTZ_CLASS_NUMBER AS NYFTZClass ,
            nyftz.NYFTZ_CLASS_CODE AS NYFTZStatCode ,
            pol.C_REINSURED_DESIG AS ReinsuranceDesignation ,
            ( COALESCE(#liab.combined_single_limit_disp, 0) ) AS extracoveragefield01 ,
            CASE cov.MCO_CTI_COVERAGE_CODE
                WHEN 'PIP'
                THEN ( COALESCE(CAST(#covall.LIMIT AS INTEGER),
                                0) )
            END AS extracoveragefield02 ,
            CASE cov.MCO_CTI_COVERAGE_CODE
                WHEN 'MEDPAY'
                THEN ( COALESCE(CAST(#covall.LIMIT AS INTEGER),
                                0) )
            END AS extracoveragefield03 ,
            CASE cov.MCO_CTI_COVERAGE_CODE
                WHEN 'UM'
                THEN ( COALESCE(CAST(#covall.LIMIT AS INTEGER),
                                0) )
            END AS extracoveragefield04 ,
            CASE cov.MCO_CTI_COVERAGE_CODE
                WHEN 'UIM'
                THEN ( COALESCE(CAST(#covall.LIMIT AS INTEGER),
                                0) )
            END AS extracoveragefield05 ,
            CASE cov.MCO_CTI_COVERAGE_CODE
                WHEN 'HA-LIAB'
                THEN ( COALESCE(CAST(#covall.LIMIT AS INTEGER),
                                0) )
            END AS extracoveragefield06 ,
            CASE cov.MCO_CTI_COVERAGE_CODE
                WHEN 'TOWING'
                THEN ( COALESCE(CAST(#covall.LIMIT AS INTEGER),
                                0) )
            END AS extracoveragefield07 ,
            ( COALESCE(#reimb.max_amount_per_day, 0) ) AS extracoveragefield08 ,
            ( COALESCE(#reimb.max_amt_for_any_one_period, 0) ) AS extracoveragefield09 ,
            CASE cov.MCO_CTI_COVERAGE_CODE
                WHEN 'OTC'
                THEN ( COALESCE(#covall.DEDUCTIBLE, 0) )
            END AS extracoveragefield10 ,
            CASE cov.MCO_CTI_COVERAGE_CODE
                WHEN 'COLL'
                THEN ( COALESCE(#covall.DEDUCTIBLE, 0) )
            END AS extracoveragefield11 ,
            CASE cov.MCO_CTI_COVERAGE_CODE
                WHEN 'HA-COLL'
                THEN ( COALESCE(#covall.DEDUCTIBLE, 0) )
            END AS extracoveragefield12 ,
			SurplusLinesAgentName ,
			SurplusLinesAddressLine1 ,
			SurplusLinesAddressLine2 ,
			SurplusLinesCity	,
			SurplusLinesSubdivision	,
			SurplusLinesPostalCode ,
			SurplusLinesLicenseNumber ,
			SurplusLinesNJTRX 
	INTO #premium_one
    FROM      ca.RT_MIS_QUOTE_POLICIES pol
			INNER JOIN #pols ON pol.ENTITY_REFERENCE = #pols.ENTITY_REFERENCE
            INNER JOIN ca.MIS_COVERAGES cov ON cov.MCO_POLICY_REFERENCE = pol.ENTITY_REFERENCE
			INNER JOIN ca.MIS_LOOKUPS lkp ON cov.MCO_COVERAGE_STATE = lkp.MIL_TARGET_ELEMENT_VALUE
									AND lkp.MIL_SOURCE_ELEMENT_NAME = 'State'
									AND lkp.MIL_TARGET_ELEMENT_NAME = 'StateCode'
									AND lkp.MIL_SOURCE = 'RI'
			LEFT JOIN EDW_PREPROD.dbo.LOOKUP_STAT_ADMITTED_STATES_NEW states ON cov.MCO_COVERAGE_STATE = states.[ISO State Code] collate database_default
            INNER JOIN ca.LOOKUP_AORTA_COVERAGE_TYPES ctyp ON cov.MCO_CTI_COVERAGE_CODE = ctyp.coverallCoverageCode
            LEFT JOIN ca.RT_MIS_C_SUBMISSION subs ON subs.ENTITY_REFERENCE = pol.SUBMISSION_ID
            INNER JOIN EDW_PREPROD.dbo.LOOKUP_STAT_INSURER_FEIN_NAIC_ISO_ISS iso ON pol.COMPANY_CODE = iso.INSURER_SHORT_CODE COLLATE DATABASE_DEFAULT
            LEFT JOIN ca.RT_MIS_INSUREDS insureds ON insureds.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
            LEFT JOIN ca.RT_MIS_PRODUCERS prd ON prd.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
                                            AND prd.PRODUCER_OF_RECORD = 'Y'
            LEFT JOIN ca.RT_MIS_ADDRESSES insured_addresses ON insured_addresses.FK_COLUMN_VALUE = insureds.GID
                                            AND insured_addresses.FK_COLUMN_NAME = 'INSURED_ADDRESS'
											AND insured_addresses.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
            LEFT JOIN ca.RT_MIS_CONTACTS insured_contacts ON insured_contacts.FK_COLUMN_VALUE = insureds.GID
                                            AND insured_contacts.FK_COLUMN_NAME = 'INSURED'
			LEFT JOIN #surplus ON pol.ENTITY_REFERENCE = #surplus.ENTITY_REFERENCE
            INNER JOIN ca.MIS_RISKS rsk ON MCO_RISK_REFERENCE = MRI_RISK_REFERENCE
                                            AND MCO_POLICY_REFERENCE = MRI_POLICY_REFERENCE
            LEFT JOIN ca.RT_MIS_VEHICLES veh ON cov.MCO_POLICY_REFERENCE = veh.ENTITY_REFERENCE
                                            AND MRI_RISK_UNIT_NUMBER = veh.VEHICLE_NO
            LEFT JOIN ca.RT_MIS_LX_NYFTZ nyftz ON pol.ENTITY_REFERENCE = nyftz.ENTITY_REFERENCE
            LEFT JOIN ca.RT_MIS_QUOTE_POLICIES polPrev ON pol.ENTITY_REFERENCE = polPrev.NEW_ENTITY_REFERENCE
			LEFT JOIN ca.RT_MIS_QUOTE_POLICIES quotePrev ON pol.OLD_ENTITY_REFERENCE = quotePrev.NEW_ENTITY_REFERENCE
			LEFT JOIN #p_rev ON pol.DISPLAY_POLICY_NUMBER = #p_rev.DISPLAY_POLICY_NUMBER
																AND pol.RENEWAL_COUNTER - 1 = #p_rev.RENEWAL_COUNTER
						LEFT JOIN AW_SRC.ca.RT_MIS_QUOTE_POLICIES p_rev_pol ON pol.DISPLAY_POLICY_NUMBER = p_rev_pol.DISPLAY_POLICY_NUMBER
																	AND #p_rev.RENEWAL_COUNTER = p_rev_pol.RENEWAL_COUNTER
																	AND #p_rev.MAX_REVISION_NUMBER = p_rev_pol.REVISION_NUMBER
            LEFT JOIN #covall ON #covall.ENTITY_REFERENCE = cov.MCO_POLICY_REFERENCE
                                            AND #covall.COVERAGE_CODE = cov.MCO_CTI_COVERAGE_CODE
                                            AND #covall.VEHICLE_NO = rsk.MRI_RISK_UNIT_NUMBER
			LEFT JOIN ca.VW_LOOKUP_SURCHARGE_TAX_FEE stf ON stf.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
														AND COALESCE(stf.VEHICLE_NO,0) = COALESCE(veh.VEHICLE_NO,0)
														AND stf.COVERAGE_CODE = cov.MCO_CTI_COVERAGE_CODE
														AND stf.state_code = lkp.MIL_SOURCE_ELEMENT_VALUE
														AND stf.cov_amount = cov.MCO_TRANSACTION_PREMIUM
														AND stf.MCO_COVERAGE_PART_REFERENCE = cov.MCO_COVERAGE_PART_REFERENCE
														AND stf.MCO_RISK_REFERENCE = cov.MCO_RISK_REFERENCE
														AND stf.MCO_COVERAGE_REFERENCE = cov.MCO_COVERAGE_REFERENCE
            LEFT JOIN #reimb ON #reimb.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
            LEFT JOIN #p_contact ON pol.ENTITY_REFERENCE = #p_contact.ENTITY_REFERENCE
            LEFT JOIN #comm ON pol.ENTITY_REFERENCE = #comm.ENTITY_REFERENCE
            LEFT JOIN #liab ON #liab.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
								AND #liab.GID = #covall.GID
            INNER JOIN #lMod ON #lMod.DISPLAY_POLICY_NUMBER = pol.DISPLAY_POLICY_NUMBER
                                    AND #lMod.RENEWAL_COUNTER = pol.RENEWAL_COUNTER
                                    AND #lMod.MIN_BOOKING_DATE > '2018-04-15 23:59'
			LEFT JOIN ca.vw_mis_nextgen_audit_details fa ON fa.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
									AND pol.TRANSACTION_ACTION in ('finalAudit','reviseFinalAudit')
			INNER JOIN ca.LOOKUP_AORTA_TRANSACTION_TYPES att ON att.TRANSACTION_ACTION = pol.TRANSACTION_ACTION
															AND att.IS_REWRITE = pol.IS_REWRITE
															AND CASE
																	WHEN pol.TRANSACTION_ACTION IN ('convertQuote','redoPolicy','redoPolicy','redoPostBooking') THEN pol.RENEWAL_INDICATOR
																	ELSE 'X'
																END = att.RENEWAL_INDICATOR
															AND CASE
																	WHEN pol.TRANSACTION_ACTION in ('finalAudit','reviseFinalAudit') THEN COALESCE(fa.REPORTING_FREQUENCY,'Semiannual')
																	ELSE 'X'
																END = att.REPORTING_FREQUENCY

	SELECT DISTINCT
			pol.ENTITY_REFERENCE ,
			pol.DISPLAY_POLICY_NUMBER ,
			SUM(acv.MCO_TRANSACTION_PREMIUM) AS TRANSACTION_PREMIUM_COVERAGE ,
			cvm.aortaCoverageType AS AORTA_COVERAGE_CODE ,
			#ptx.TRANSACTION_PREMIUM_TOTAL ,
			CASE
				WHEN #ptx.TRANSACTION_PREMIUM_TOTAL = 0 THEN
					1 / (#rcount.rcount * 1.0)
				WHEN #ptx.TRANSACTION_PREMIUM_TOTAL <> 0 THEN
					SUM(acv.MCO_TRANSACTION_PREMIUM) / ( #ptx.TRANSACTION_PREMIUM_TOTAL * 1.0 )
				ELSE 0
			END AS TRANSACTION_PREMIUM_TOTAL_PERCENT ,
			#balmin.TRANSACTION_PREMIUM_TOTAL AS BALMIN_TRANSACTION_PREMIUM_TOTAL ,
			CASE
				WHEN #ptx.TRANSACTION_PREMIUM_TOTAL = 0 THEN
					#balmin.TRANSACTION_PREMIUM_TOTAL * (1 / (#rcount.rcount * 1.0))
				WHEN #ptx.TRANSACTION_PREMIUM_TOTAL <> 0 THEN
					(SUM(acv.MCO_TRANSACTION_PREMIUM) / ( #ptx.TRANSACTION_PREMIUM_TOTAL * 1.0 )) * (#balmin.TRANSACTION_PREMIUM_TOTAL)
				ELSE 0
			END AS TRANSACTION_PREMIUM_ALLOCATION
	INTO #premium_two
	FROM    ca.RT_MIS_QUOTE_POLICIES pol
			INNER JOIN #pols ON pol.ENTITY_REFERENCE = #pols.ENTITY_REFERENCE
			INNER JOIN ca.MIS_COVERAGES acv ON pol.ENTITY_REFERENCE = acv.MCO_POLICY_REFERENCE
			INNER JOIN ca.LOOKUP_AORTA_COVERAGE_TYPES cvm ON cvm.coverallCoverageCode = acv.MCO_CTI_COVERAGE_CODE
			INNER JOIN #ptx ON #ptx.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
			INNER JOIN #balmin ON #balmin.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
			INNER JOIN #rcount ON pol.ENTITY_REFERENCE = #rcount.ENTITY_REFERENCE
	WHERE   1 = 1
	GROUP BY pol.ENTITY_REFERENCE ,
			pol.DISPLAY_POLICY_NUMBER ,
			cvm.aortaCoverageType ,
			#rcount.rcount,
			#ptx.TRANSACTION_PREMIUM_TOTAL ,
			#balmin.TRANSACTION_PREMIUM_TOTAL

    INSERT  INTO ca.STG_AORTA_POLICIES
            ( gid ,
              EntityReference ,
              DateCreated ,
              DateModified ,
              PolicyNumber ,
              SubmissionEnteredDate ,
              PolicyEffectiveDate ,
              PolicyExpirationDate ,
              IssuingCompany ,
              ExpiringPolicyNumber ,
              InsuredId ,
              InsuredName ,
              InsuredAddressLine1 ,
              InsuredAddressLine2 ,
              InsuredCity ,
              InsuredSubdivision ,
              InsuredPostalCode ,
              InsuredCounty ,
              InsuredCountry ,
              InsuredNAICS ,
              InsuredSIC ,
              InsuredDandBNumber ,
              InsuredWebSite ,
              InsuredEmail ,
              InsuredPhone ,
              InsuredFax ,
              InsuredFEIN ,
              ProducerId ,
              ProducerContactId ,
              ProductSegment ,
              UnderwriterFirstName ,
              UnderwriterLastName ,
              Branch ,
              BusinessType ,
              TransactionId ,
              TransactionType ,
              TransactionEffectiveDate ,
              TransactionProcessedDate ,
              TransactionIssueDate ,
              TransactionCancellationDate ,
              TransactionCancellationType ,
              GrossPremiumAmount ,
              CoverageType ,
              PremiumAllocationAmount ,
              PremiumSubdivision ,
              PrgmAdmCommissionPercentage ,
              PrgmAdmCommissionAmount ,
              PremiumAllocationSurcharges ,
              PremiumAllocationMiscTaxes ,
              PremiumAllocationPolicyFees ,
              PremiumAllocationMiscFees ,
              PerClaimLimit ,
              AggregateLimit ,
              PerClaimDeductible ,
              AffiliatedPolicyEffectiveDate ,
              AffiliatedPolicyExpirationDate ,
              NYFTZClass ,
              NYFTZStatCode ,
              ReinsuranceDesignation ,
              ExtraCoverageField01 ,
              ExtraCoverageField02 ,
              ExtraCoverageField03 ,
              ExtraCoverageField04 ,
              ExtraCoverageField05 ,
              ExtraCoverageField06 ,
              ExtraCoverageField07 ,
              ExtraCoverageField08 ,
              ExtraCoverageField09 ,
              ExtraCoverageField10 ,
              ExtraCoverageField11 ,
              ExtraCoverageField12 ,
			  SurplusLinesAgentName ,
			  SurplusLinesAddressLine1 ,
			  SurplusLinesAddressLine2 ,
			  SurplusLinesCity	,
			  SurplusLinesSubdivision	,
			  SurplusLinesPostalCode ,
			  SurplusLinesLicenseNumber ,
			  SurplusLinesNJTRX
            )
            SELECT  GID ,
                    x.ENTITY_REFERENCE ,
                    DATE_CREATED ,
                    DATE_MODIFIED ,
                    PolicyNumber ,
                    SubmissionEnteredDate ,
                    PolicyEffectiveDate ,
                    PolicyExpirationDate ,
                    IssuingCompany ,
                    ExpiringPolicyNumber ,
                    InsuredId ,
                    InsuredName ,
                    InsuredAddressLine1 ,
                    InsuredAddressLine2 ,
                    InsuredCity ,
                    InsuredSubdivision ,
                    InsuredPostalCode ,
                    InsuredCounty ,
                    InsuredCountry ,
                    InsuredNAICS ,
                    InsuredSIC ,
                    InsuredDandBNumber ,
                    InsuredWebSite ,
                    InsuredEmail ,
                    InsuredPhone ,
                    InsuredFax ,
                    InsuredFEIN ,
                    ProducerIdd ,
                    ProducerContactId ,
                    ProductSegment ,
                    UnderwriterFirstName ,
                    UnderwriterLastName ,
                    Branch ,
                    BusinessType ,
                    TransactionId ,
                    TransactionType ,
                    TransactionEffectiveDate ,
                    TransactionProcessedDate ,
                    TransactionIssueDate ,
                    TransactionCancellationDate ,
                    TransactionCancellationType ,
                    GrossPremiumAmount ,
                    CoverageType ,
                    CAST(SUM(PremiumAllocationAmount) + COALESCE(y.TRANSACTION_PREMIUM_ALLOCATION,0) AS DECIMAL(20,2)) AS PremiumAllocationAmount,
                    PremiumSubdivision ,
                    PrgmAdmCommissionPercentage ,
                    SUM(PrgmAdmCommissionAmount) AS PrgmAdmCommissionAmount ,
                    SUM(PremiumAllocationSurcharges) AS PremiumAllocationSurcharges ,
                    SUM(PremiumAllocationMiscTaxes) AS PremiumAllocationMiscTaxes ,
                    SUM(PremiumAllocationPolicyFees) AS PremiumAllocationPolicyFees ,
                    PremiumAllocationMiscFees ,
                    MAX(PerClaimLimit) AS PerClaimLimit,
                    AggregateLimit ,
                    MAX(PerClaimDeductible) AS PerClaimDeductible,
                    AffiliatedPolicyEffectiveDate ,
                    AffiliatedPolicyExpirationDate ,
                    NYFTZClass ,
                    NYFTZStatCode ,
                    ReinsuranceDesignation ,
                    MAX(extracoveragefield01) AS extracoveragefield01 ,
                    MAX(extracoveragefield02) AS extracoveragefield02 ,
                    MAX(extracoveragefield03) AS extracoveragefield03 ,
                    MAX(extracoveragefield04) AS extracoveragefield04 ,
                    MAX(extracoveragefield05) AS extracoveragefield05 ,
                    MAX(extracoveragefield06) AS extracoveragefield06 ,
                    MAX(extracoveragefield07) AS extracoveragefield07 ,
                    MAX(extracoveragefield08) AS extracoveragefield08 ,
                    MAX(extracoveragefield09) AS extracoveragefield09 ,
                    MIN(extracoveragefield10) AS extracoveragefield10 ,
                    MIN(extracoveragefield11) AS extracoveragefield11 ,
                    MIN(extracoveragefield12) AS extracoveragefield12 ,
				    SurplusLinesAgentName ,
				    SurplusLinesAddressLine1 ,
				    SurplusLinesAddressLine2 ,
				    SurplusLinesCity	,
				    SurplusLinesSubdivision	,
				    SurplusLinesPostalCode ,
				    SurplusLinesLicenseNumber ,
				    SurplusLinesNJTRX
            FROM    ( SELECT r
							, GID
							, ENTITY_REFERENCE
							, DATE_CREATED
							, DATE_MODIFIED
							, PolicyNumber
							, SubmissionEnteredDate
							, PolicyEffectiveDate
							, PolicyExpirationDate
							, IssuingCompany
							, ExpiringPolicyNumber
							, InsuredId
							, InsuredName
							, InsuredAddressLine1
							, InsuredAddressLine2
							, InsuredCity
							, InsuredSubdivision
							, InsuredPostalCode
							, InsuredCounty
							, InsuredCountry
							, InsuredNAICS
							, InsuredSIC
							, InsuredDandBNumber
							, InsuredWebSite
							, InsuredEmail
							, InsuredPhone
							, InsuredFax
							, InsuredFEIN
							, ProducerIdd
							, ProducerContactId
							, ProductSegment
							, UnderwriterFirstName
							, UnderwriterLastName
							, Branch
							, BusinessType
							, TransactionId
							, TransactionType
							, TransactionEffectiveDate
							, TransactionProcessedDate
							, TransactionIssueDate
							, TransactionCancellationDate
							, TransactionCancellationType
							, GrossPremiumAmount
							, CoverageCode
							, CoverageType
							, premiumAllocationAmount
							, PremiumSubdivision
							, PrgmAdmCommissionPercentage
							, PrgmAdmCommissionAmount
							, PremiumAllocationSurcharges
							, PremiumAllocationMiscTaxes
							, PremiumAllocationPolicyFees
							, PremiumAllocationMiscFees
							, PerClaimLimit
							, AggregateLimit
							, PerClaimDeductible
							, AffiliatedPolicyEffectiveDate
							, AffiliatedPolicyExpirationDate
							, NYFTZClass
							, NYFTZStatCode
							, ReinsuranceDesignation
							, extracoveragefield01
							, extracoveragefield02
							, extracoveragefield03
							, extracoveragefield04
							, extracoveragefield05
							, extracoveragefield06
							, extracoveragefield07
							, extracoveragefield08
							, extracoveragefield09
							, extracoveragefield10
							, extracoveragefield11
							, extracoveragefield12
							, SurplusLinesAgentName 
							, SurplusLinesAddressLine1 
							, SurplusLinesAddressLine2 
							, SurplusLinesCity	
							, SurplusLinesSubdivision	
							, SurplusLinesPostalCode 
							, SurplusLinesLicenseNumber 
							, SurplusLinesNJTRX 
						FROM #premium_one
                    ) x
					--left join for bal-min and retain-min allocation
					LEFT JOIN (
						SELECT ENTITY_REFERENCE
							, DISPLAY_POLICY_NUMBER
							, TRANSACTION_PREMIUM_COVERAGE
							, AORTA_COVERAGE_CODE
							, TRANSACTION_PREMIUM_TOTAL
							, TRANSACTION_PREMIUM_TOTAL_PERCENT
							, BALMIN_TRANSACTION_PREMIUM_TOTAL
							, TRANSACTION_PREMIUM_ALLOCATION
						FROM #premium_two
					) y ON y.ENTITY_REFERENCE = x.ENTITY_REFERENCE
						AND y.AORTA_COVERAGE_CODE = x.CoverageType
            GROUP BY GID ,
                    x.ENTITY_REFERENCE ,
                    DATE_CREATED ,
                    DATE_MODIFIED ,
                    PolicyNumber ,
                    SubmissionEnteredDate ,
                    PolicyEffectiveDate ,
                    PolicyExpirationDate ,
                    IssuingCompany ,
                    ExpiringPolicyNumber ,
                    InsuredId ,
                    InsuredName ,
                    InsuredAddressLine1 ,
                    InsuredAddressLine2 ,
                    InsuredCity ,
                    InsuredSubdivision ,
                    InsuredPostalCode ,
                    InsuredCounty ,
                    InsuredCountry ,
                    InsuredNAICS ,
                    InsuredSIC ,
                    InsuredDandBNumber ,
                    InsuredWebSite ,
                    InsuredEmail ,
                    InsuredPhone ,
                    InsuredFax ,
                    InsuredFEIN ,
                    ProducerIdd ,
                    ProducerContactId ,
                    ProductSegment ,
                    UnderwriterFirstName ,
                    UnderwriterLastName ,
                    Branch ,
                    BusinessType ,
                    TransactionId ,
                    TransactionType ,
                    TransactionEffectiveDate ,
                    TransactionProcessedDate ,
                    TransactionIssueDate ,
                    TransactionCancellationDate ,
                    TransactionCancellationType ,
                    GrossPremiumAmount ,
                    CoverageType ,
                    PremiumSubdivision ,
                    PrgmAdmCommissionPercentage ,
                    PremiumAllocationMiscFees ,
                    --PerClaimLimit ,
                    AggregateLimit ,
                    --PerClaimDeductible ,
                    AffiliatedPolicyEffectiveDate ,
                    AffiliatedPolicyExpirationDate ,
                    NYFTZClass ,
                    NYFTZStatCode ,
                    ReinsuranceDesignation ,
					y.TRANSACTION_PREMIUM_ALLOCATION ,
					SurplusLinesAgentName ,
					SurplusLinesAddressLine1 ,
					SurplusLinesAddressLine2 ,
					SurplusLinesCity	,
					SurplusLinesSubdivision	,
					SurplusLinesPostalCode ,
					SurplusLinesLicenseNumber ,
					SurplusLinesNJTRX


	/*Gather info for etl_controller*/
	SET @vn_rows_processed = ROWCOUNT_BIG();
	SET @vn_last_processed_event_id = SCOPE_IDENTITY();
	SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;

	SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id);

	SELECT @vdt_data_datetime = (
			SELECT sql_date
			FROM ETL.dbo.day
			WHERE today = 1
			);

	/*Update etl_controller:*/
	EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
		@pn_rows_processed = @vn_rows_processed,
		@pdt_data_datetime = @vdt_data_datetime,
		@pdt_process_start_datetime = @vdt_process_start_datetime,
		@pdt_process_end_datetime = @vdt_process_end_datetime,
		@pn_error_number = @vn_error,
		@ps_comment = NULL,
		@pn_max_processed_event_id = @vn_max_event_id;

	COMMIT TRANSACTION;
END TRY

BEGIN CATCH
	IF @@TRANCOUNT > 0
	BEGIN
		ROLLBACK TRANSACTION;
	END;

	SET @vdt_process_end_datetime = CURRENT_TIMESTAMP;
	SET @vs_user_message = 'Error: Loading destination_table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.';

	/*Update etl_controller:*/
	EXEC ETL.dbo.update_etl_controller @ps_process_name = @vs_process_name,
		@pn_rows_processed = @vn_rows_processed,
		@pdt_process_start_datetime = @vdt_process_start_datetime,
		@pdt_data_datetime = @vdt_data_datetime,
		@pdt_process_end_datetime = @vdt_process_end_datetime,
		@pn_error_number = @vn_error,
		@ps_comment = @vs_user_message,
		@pn_max_processed_event_id = @vn_max_event_id;

	/*Log error in error_log table */
	EXEC ETL.dbo.insert_error_log @process_name = @vs_process_name,
		@object_name = @vs_object_name,
		@user_message = @vs_user_message,
		@status = 0,
		@remedy = 'Contact EDW team';

	/*Raise error to SQL Agent*/
	SET @vs_user_message = ERROR_MESSAGE();
	SET @vn_error_severity = ERROR_SEVERITY();
	SET @vn_error_state = ERROR_STATE();

	RAISERROR (
			@vs_user_message,
			@vn_error_severity,
			@vn_error_state
			);
END CATCH;
