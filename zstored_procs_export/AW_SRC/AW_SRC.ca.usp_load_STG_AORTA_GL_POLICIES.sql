-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_STG_AORTA_GL_POLICIES


CREATE PROCEDURE ca.usp_load_STG_AORTA_GL_POLICIES
AS
	IF OBJECT_ID(N'tempdb..#pols') IS NOT NULL
	BEGIN
		DROP TABLE #pols
	END

	IF OBJECT_ID(N'tempdb..#p_rev') IS NOT NULL
	BEGIN
		DROP TABLE #p_rev
	END

	IF OBJECT_ID(N'tempdb..#comm') IS NOT NULL
	BEGIN
		DROP TABLE #comm
	END

	IF OBJECT_ID(N'tempdb..#COUNTRY') IS NOT NULL
	BEGIN
		DROP TABLE #COUNTRY
	END

	IF OBJECT_ID(N'tempdb..#pcontact') IS NOT NULL
	BEGIN
		DROP TABLE #pcontact
	END

	IF OBJECT_ID(N'tempdb..#ptx') IS NOT NULL
	BEGIN
		DROP TABLE #ptx
	END

	IF OBJECT_ID(N'tempdb..#balmin') IS NOT NULL
	BEGIN
		DROP TABLE #balmin
	END

	IF OBJECT_ID(N'tempdb..#premium_one') IS NOT NULL
	BEGIN
		DROP TABLE #premium_one
	END

	IF OBJECT_ID(N'tempdb..#premium_two') IS NOT NULL
	BEGIN
		DROP TABLE #premium_two
	END

	IF OBJECT_ID(N'tempdb..#surplus') IS NOT NULL
	BEGIN
		DROP TABLE #surplus
	END

	SELECT ENTITY_REFERENCE
	INTO #pols
	FROM ca.RT_MIS_QUOTE_POLICIES
	WHERE DATE_MODIFIED > GETDATE() - 2
		AND TRANSACTION_ACTION IN (
			'cancellation'
			,'changeExpiration'
			,'changeNameAddress'
			,'changeProducer'
			,'convertQuote'
			,'createPolicy'
			,'endorsePolicy'
			,'finalAudit'
			,'quoteEndorseConvert'
			,'redoPolicy'
			,'redoPostBooking'
			,'redoPolicyEndorsement'
			,'reinstatement'
			,'reinstatementAudit'
			,'renewPolicy'
			,'reverseEndorsement'
			,'rewrite'
			,'reviseFinalAudit'
			,'cancelAudit'
			)
		AND ENTITY_TYPE = 'POLICY'
		AND BOOKING_DATE IS NOT NULL
		AND DISPLAY_POLICY_NUMBER LIKE '6004%'

	SELECT p.DISPLAY_POLICY_NUMBER
		,p.RENEWAL_COUNTER
		,MAX(p.REVISION_NUMBER) AS MAX_REVISION_NUMBER
	INTO #p_rev
	FROM AW_SRC.ca.RT_MIS_QUOTE_POLICIES p
	INNER JOIN #pols ON p.ENTITY_REFERENCE = #pols.ENTITY_REFERENCE
	GROUP BY p.DISPLAY_POLICY_NUMBER
		,p.RENEWAL_COUNTER

	SELECT *
	INTO #COUNTRY
	FROM (
		SELECT ISO_ALPHA_2_CODE
			,ISO_ALPHA_3_CODE
			,SOURCE_COUNTRY
			,RANK() OVER (
				PARTITION BY ISO_ALPHA_3_CODE ORDER BY SOURCE_COUNTRY
				) AS r
		FROM DM_DataStandard.dbo.SOURCE_TO_ISO_COUNTRY
		WHERE LEN(ISO_ALPHA_2_CODE) = 2
		) COUNTRY
	WHERE r = 1

	SELECT  DISTINCT
        pol.ENTITY_REFERENCE ,
		spr.SPR_PRODUCER_CODE AS PRODUCER_CODE,
        MAX(SCO_DRAGON_PRODUCER_CONTACT_ID) AS SCO_DRAGON_PRODUCER_CONTACT_ID
	INTO #pcontact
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
			INNER JOIN #pcontact ON #pcontact.ENTITY_REFERENCE = comm.MPM_POLICY_REFERENCE
							AND #pcontact.PRODUCER_CODE = comm.MPM_PRODUCER_CODE
		) x
	WHERE  r = 1
	GROUP BY x.ENTITY_REFERENCE
			, x.PRODUCER_CODE

	SELECT DISTINCT pol.ENTITY_REFERENCE
		,pol.DISPLAY_POLICY_NUMBER
		,SUM(acv.MCO_TRANSACTION_PREMIUM) AS TRANSACTION_PREMIUM_TOTAL
	INTO #ptx
	FROM ca.RT_MIS_QUOTE_POLICIES pol
	INNER JOIN ca.MIS_COVERAGES acv ON pol.ENTITY_REFERENCE = acv.MCO_POLICY_REFERENCE
	INNER JOIN ca.LOOKUP_COVERALL_AORTA_GL_COVERAGE_MAPPING cvm ON cvm.COVERALL_COVERAGE_CODE = acv.MCO_CTI_COVERAGE_CODE
	INNER JOIN #pols ON pol.ENTITY_REFERENCE = #pols.ENTITY_REFERENCE
	GROUP BY pol.ENTITY_REFERENCE
		,pol.DISPLAY_POLICY_NUMBER

	SELECT DISTINCT pol.ENTITY_REFERENCE
		,pol.DISPLAY_POLICY_NUMBER
		,SUM(acv.MCO_TRANSACTION_PREMIUM) AS TRANSACTION_PREMIUM_TOTAL
	INTO #balmin
	FROM ca.RT_MIS_QUOTE_POLICIES pol
	INNER JOIN ca.MIS_COVERAGES acv ON pol.ENTITY_REFERENCE = acv.MCO_POLICY_REFERENCE
	INNER JOIN #pols ON pol.ENTITY_REFERENCE = #pols.ENTITY_REFERENCE
	WHERE acv.MCO_CTI_COVERAGE_CODE IN (
			'BAL-MIN'
			,'RETAIN-MIN'
			,'POL-WAIVE-COV'
			,'POL_WAIVE_SURC'
			)
	GROUP BY pol.ENTITY_REFERENCE
		,pol.DISPLAY_POLICY_NUMBER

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

	SELECT pol.GID AS gid
		,pol.ENTITY_REFERENCE AS entity_reference
		,CASE
			WHEN pol.c_pre_pol_no IS NOT NULL
				AND pol.RENEWAL_COUNTER = 0
				AND pol.REVISION_NUMBER = 0
				THEN CAST(pol.GID AS VARCHAR(255)) + '30'
			ELSE CONCAT (
					CAST(pol.GID AS VARCHAR(255))
					,att.TRANSACTION_TYPE
					)
			END AS TransactionId
		,CASE
			WHEN pol.c_pre_pol_no IS NOT NULL
				AND pol.RENEWAL_COUNTER = 0
				AND pol.REVISION_NUMBER = 0
				THEN '30'
			ELSE att.TRANSACTION_TYPE
			END AS TransactionType
		,GETDATE() AS DateCreated
		,GETDATE() AS DateModified
		,GETDATE() AS insert_datetime
		,pol.DISPLAY_POLICY_NUMBER AS PolicyNumber
		,'Casualty General Liability' AS ProductCode
		,COALESCE(subs.DATE_CREATED, '9999-12-31') AS SubmissionEnteredDate
		,pol.EFFECTIVE_DATE AS PolicyEffectiveDate
		,pol.EXPIRATION_DATE AS PolicyExpirationDate
		,iso.AORTA_COMPANY_NAME_CODE AS IssuingCompany
		,CASE
			WHEN pol.C_PRE_POL_NO IS NOT NULL THEN pol.C_PRE_POL_NO
			WHEN pol.C_PRE_POL_NO != '' THEN pol.C_PRE_POL_NO
			WHEN SUBSTRING(pol.ENTITY_REFERENCE, 15, 1) != '0' THEN pol.DISPLAY_POLICY_NUMBER
			ELSE NULL
		END AS ExpiringPolicyNumber
		,CASE mpf.MPF_VALID_PAY_OPTION_ID
			WHEN '2' THEN '5'
			WHEN '7' THEN '7'
			WHEN '3' THEN '14'
			WHEN '4' THEN '15'
			WHEN '1' THEN '1'
			ELSE '0'
		END AS BillingFrequency
		,'1' AS BillingMethod
		,ins.ID AS InsuredId
		,ins.BUSINESS_NAME AS InsuredName
		,COALESCE(iad.LINE_1, '???') AS InsuredAddressLine1
		,iad.LINE_2 AS InsuredAddressLine2
		,COALESCE(iad.CITY, '???') AS InsuredCity
		,COALESCE(iad.STATE_CODE, '???') AS InsuredSubdivision
		,COALESCE(iad.ZIP_CODE, '???') AS InsuredPostalCode
		,COALESCE(iad.COUNTY, '???') AS InsuredCounty
		,#COUNTRY.ISO_ALPHA_2_CODE AS InsuredCountry
		,0 AS InsuredPublicIndicator
		,--'N'
		ins.NAICS_CODE AS InsuredNAICS
		,ins.SIC_CODE AS InsuredSIC
		,ico.WEB_SITE AS InsuredWebSite
		,ico.E_MAIL AS InsuredEmail
		,ico.FAX AS InsuredFax
		,ico.PHONE_1 AS InsuredPhone
		,ins.FEIN AS InsuredFEIN
		,prd.C_DRAGON_ID AS ProducerId
		,COALESCE(#pcontact.SCO_DRAGON_PRODUCER_CONTACT_ID, '-1') AS ProducerContactId
		,pol.C_PRODUCT_SEG AS ProductSegment
		,CASE
			WHEN CHARINDEX(' ', pol.UNDERWRITER_NAME) > 0 THEN SUBSTRING(pol.UNDERWRITER_NAME, 1, CHARINDEX(' ', pol.UNDERWRITER_NAME) - 1)
			ELSE pol.UNDERWRITER_NAME
		 END AS UnderwriterFirstName
		,CASE
			WHEN CHARINDEX(' ', pol.UNDERWRITER_NAME) > 0 THEN SUBSTRING(pol.UNDERWRITER_NAME, CHARINDEX(' ', pol.UNDERWRITER_NAME) + 1, LEN(pol.UNDERWRITER_NAME))
			ELSE pol.UNDERWRITER_NAME
		END AS UnderwriterLastName
		,pol.C_BRANCH_NAME AS Branch
		,subs.C_BUSINESS_TYPE AS BusinessType
		,ins.SIC_CODE AS SpecialIndustryClass
		,COALESCE(pol.TRANS_EFFECTIVE_DATE, '9999-12-31') AS TransactionEffectiveDate
		,COALESCE(GETDATE(), '9999-12-31') AS TransactionProcessedDate
		,COALESCE(pol.c_policy_issue_date, '9999-12-31') AS TransactionIssueDate
		,CASE
			WHEN pol.TRANSACTION_ACTION = 'cancellation' THEN pol.TRANS_EFFECTIVE_DATE
			WHEN pol.TRANSACTION_ACTION = 'cancelAudit' THEN pol.TRANS_EFFECTIVE_DATE
			ELSE NULL
		END AS TransactionCancellationDate
		,CASE pol.TRANSACTION_ACTION
			WHEN 'cancellation' THEN 'F'
			WHEN 'cancelAudit' THEN 'F'
			ELSE NULL
		END AS TransactionCancellationType
		,'United States Dollar (USD)' AS GrossPremiumCurrency
		,pol.TRANSACTION_PREMIUM AS GrossPremiumAmount
		,acv.MCO_CTI_COVERAGE_CODE AS CoverallCoverageCode
		,cvm.AORTA_COVERAGE_CODE AS CoverageType
		,'USA' AS PremiumCountry
		,COALESCE(iad.STATE_CODE, '???') AS PremiumSubdivision
		,'United States Dollar (USD)' AS PremiumAllocationCurrency
		,acv.MCO_TRANSACTION_PREMIUM AS PremiumAllocationAmount
		,COALESCE(#comm.COMMISSION_PERCENT, 0) AS PrgmAdmCommissionPercentage
		,COALESCE(#comm.COMMISSION_PERCENT, 0) * acv.MCO_TRANSACTION_PREMIUM AS PrgmAdmCommissionAmount
		,COALESCE(stf.surcharge_allocation, 0) AS PremiumAllocationSurcharges
		,COALESCE(stf.tax_allocation, 0) AS PremiumAllocationMiscTaxes
		,COALESCE(stf.fee_allocation, 0) AS PremiumAllocationPolicyFees
		,CASE
			WHEN prp.C_DEF_COST = 'EL' THEN 1
			WHEN prp.C_DEF_COST = 'DEL' THEN 0
			ELSE 0
		END AS DefenseInside
		,CASE iso.Insurer_Code
			WHEN 'AWIC' THEN 1
			WHEN 'AWSLIC' THEN 0
			ELSE - 1
		END AS AdmittedIndicator
		,CASE
			WHEN pol.TRANSACTION_ACTION IN ('rewrite') THEN polPrev.EFFECTIVE_DATE
			WHEN pol.TRANSACTION_ACTION IN ('convertQuote') THEN quotePrev.EFFECTIVE_DATE
			WHEN pol.TRANSACTION_ACTION = 'redoPolicy' AND pol.revision_number = '0' AND pol.IS_REWRITE = 'Y' THEN p_rev_pol.EFFECTIVE_DATE
			ELSE NULL
		END AS AffiliatedPolicyEffectiveDate
		,CASE
			WHEN pol.TRANSACTION_ACTION IN ('rewrite') THEN polPrev.EXPIRATION_DATE
			WHEN pol.TRANSACTION_ACTION IN ('convertQuote') THEN quotePrev.EFFECTIVE_DATE
			WHEN pol.TRANSACTION_ACTION = 'redoPolicy' AND pol.revision_number = '0' AND pol.IS_REWRITE = 'Y' THEN p_rev_pol.EXPIRATION_DATE
			ELSE NULL
		END AS AffiliatedPolicyExpirationDate
		,nyftz.NYFTZ_CLASS_NUMBER AS NYFTZClass
		,nyftz.NYFTZ_CLASS_CODE AS NYFTZStatCode
		,pol.C_REINSURED_DESIG AS ReinsuranceDesignation
		,COALESCE(subs.DATE_CREATED, '9999-12-31') AS SubStatusDate
		,CASE prp.COMBINED_SINGLE_LIMIT
			WHEN 'Y' THEN prp.DISP_EACH_OCC_LIMIT_CSL
			ELSE prp.DISP_EACH_OCC_LIMIT_PCO
		END AS ExtraCoverageField01
		,prp.DMG_PRMS_RNTD_LMT_AMT AS ExtraCoverageField02
		,CASE prp.MED_EXPENSE_LIMIT
			WHEN 'EXCL' THEN ''
			WHEN 'E10000' THEN prp.MED_EXPENSE_LMT_AMT
			ELSE prp.MED_EXPENSE_LIMIT
		END AS ExtraCoverageField03
		,prp.PERSONAL_AD_INJURY_LIMIT AS ExtraCoverageField04
		,CASE prp.COMBINED_SINGLE_LIMIT
			WHEN 'Y' THEN prp.DISP_GEN_AGG_LIMIT_CSL
			ELSE prp.DISP_GEN_AGG_LIMIT_PCO
		END AS ExtraCoverageField05
		,COALESCE(prp.DISP_PRDCO_AGGLIMIT_CSL, prp.C_PRD_PRG_LIM) AS ExtraCoverageField06
		,emb.DISP_EACH_EMP_LIMIT_EBL AS ExtraCoverageField08
		,liq.DISP_EACH_COMM_CAU_LIMIT AS ExtraCoverageField10
		,COALESCE(plt.DISP_EACH_POLL_INC_LIM, COALESCE(plt.DISP_AGGREGATE_LIMIT, plt.DISP_LMT_EXT_AGGREGATE_LMT)) AS ExtraCoverageField11
		,COALESCE(edl.DISP_EAC_ELE_DAT_IN_LI_EDL, COALESCE(edl.DISP_LOSS_ELEC_DT_LMT_EDL, edl.DISP_AGGREGATE_LIMIT_EDL)) AS ExtraCoverageField12
		,CASE prp.PREM_OP_DEDUCT
			WHEN 'COMBINED' THEN prp.PREM_OPS_BI_PD_COMB_DEDUCT
			ELSE COALESCE(prp.PREM_OPS_BI_DEDUCT, prp.PRMOPS_PRPTY_DMG_DEDCT)
		END AS ExtraCoverageField14
		,lpd.C_AGG_STOP_AMT AS ExtraCoverageField15
		,CASE prp.PRODUCTS_DEDUCT
			WHEN 'COMBINED' THEN prp.PRODUCTS_BI_PD_COMB_DEDUCT
			ELSE COALESCE(prp.PRODUCTS_BI_DEDUCT, prp.PRODUCTS_PD_DEDUCT)
		END AS ExtraCoverageField16
		,prp.C_PREM_BI_PD_SIR_DED AS ExtraCoverageField18
		,prp.C_PROD_BI_PD_SIR_DED AS ExtraCoverageField20
		,emb.EACH_EMP_DEDUCT_EBL AS ExtraCoverageField22
		,lpw.DEDUCTIBLE_AMOUNT AS ExtraCoverageField23
		,CASE liq.DEDUCTIBLE_APPLICATION
			WHEN 'OCC' THEN liq.PER_COMMON_CAUSE_DED
			ELSE liq.PER_CLAIM_DEDUCTIBLE
		END AS ExtraCoverageField25
		,plt.BI_PD_COMB_DEDUCT_AMOUNT AS ExtraCoverageField27
		,plt.C_BIPD_COMB_SIR_POL_AMT AS ExtraCoverageField28
		,edl.BI_PD_COMB_DEDUCT_AMOUNT AS ExtraCoverageField29
		,edl.C_BIPD_COMB_SIR_EDL_AMT AS ExtraCoverageField30
		,lgl.C_PROGRAM_TYPE AS ProgramType
		,CASE
			WHEN COALESCE(prp.occ_coverage_basis, 'N') = 'Y' THEN 1
			WHEN COALESCE(prp.claims_made_cov_basis, 'N') = 'Y' THEN 0
			ELSE 1
		END AS Occurrence ,
		SurplusLinesAgentName ,
		SurplusLinesAddressLine1 ,
		SurplusLinesAddressLine2 ,
		SurplusLinesCity	,
		SurplusLinesSubdivision	,
		SurplusLinesPostalCode ,
		SurplusLinesLicenseNumber ,
		SurplusLinesNJTRX 
	INTO #premium_one
	FROM AW_SRC.ca.RT_MIS_QUOTE_POLICIES pol
	INNER JOIN #pols ON pol.ENTITY_REFERENCE = #pols.ENTITY_REFERENCE
	INNER JOIN EDW_PREPROD.dbo.LOOKUP_STAT_INSURER_FEIN_NAIC_ISO_ISS iso ON pol.COMPANY_CODE = iso.INSURER_SHORT_CODE COLLATE DATABASE_DEFAULT
	INNER JOIN AW_SRC.ca.RT_MIS_INSUREDS ins ON pol.ENTITY_REFERENCE = ins.ENTITY_REFERENCE
	LEFT JOIN ca.RT_MIS_ADDRESSES iad ON iad.FK_COLUMN_VALUE = ins.GID
		AND iad.FK_COLUMN_NAME = 'INSURED_ADDRESS'
		AND iad.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
	LEFT JOIN ca.RT_MIS_CONTACTS ico ON ico.FK_COLUMN_VALUE = ins.GID
		AND ico.FK_COLUMN_NAME = 'INSURED'
	LEFT JOIN ca.RT_MIS_C_SUBMISSION subs ON subs.ENTITY_REFERENCE = pol.SUBMISSION_ID
	LEFT JOIN ca.VW_MIS_GL_EMP_BENEFITS_LIAB emb ON pol.ENTITY_REFERENCE = emb.ENTITY_REFERENCE
	LEFT JOIN ca.VW_MIS_GL_LIQUOR_LIAB liq ON pol.ENTITY_REFERENCE = liq.ENTITY_REFERENCE
	LEFT JOIN ca.VW_MIS_GL_POLLUTION_LIABILITY plt ON pol.ENTITY_REFERENCE = plt.ENTITY_REFERENCE
	LEFT JOIN ca.VW_MIS_GL_ELECTRO_DATA_LIAB edl ON pol.ENTITY_REFERENCE = edl.ENTITY_REFERENCE
	LEFT JOIN ca.vw_mis_gl_premops_products prp ON pol.ENTITY_REFERENCE = prp.ENTITY_REFERENCE
	LEFT JOIN ca.VW_MIS_GL_LTD_PRD_WITHD_EXP lpw ON pol.ENTITY_REFERENCE = lpw.ENTITY_REFERENCE
	LEFT JOIN ca.VW_MIS_GL_SPORTS_PARTICIPANTS spp ON pol.ENTITY_REFERENCE = spp.ENTITY_REFERENCE
	LEFT JOIN ca.mis_coverages acv ON pol.ENTITY_REFERENCE = acv.MCO_POLICY_REFERENCE
	LEFT JOIN ca.LOOKUP_COVERALL_AORTA_GL_COVERAGE_MAPPING cvm ON cvm.COVERALL_COVERAGE_CODE = acv.MCO_CTI_COVERAGE_CODE
	LEFT JOIN ca.RT_MIS_LX_NYFTZ nyftz ON pol.ENTITY_REFERENCE = nyftz.ENTITY_REFERENCE
	LEFT JOIN ca.RT_MIS_QUOTE_POLICIES polPrev ON pol.ENTITY_REFERENCE = polPrev.NEW_ENTITY_REFERENCE
	LEFT JOIN ca.RT_MIS_QUOTE_POLICIES quotePrev ON pol.OLD_ENTITY_REFERENCE = quotePrev.NEW_ENTITY_REFERENCE
	LEFT JOIN #p_rev ON pol.DISPLAY_POLICY_NUMBER = #p_rev.DISPLAY_POLICY_NUMBER
		AND pol.RENEWAL_COUNTER - 1 = #p_rev.RENEWAL_COUNTER
	LEFT JOIN AW_SRC.ca.RT_MIS_QUOTE_POLICIES p_rev_pol ON pol.DISPLAY_POLICY_NUMBER = p_rev_pol.DISPLAY_POLICY_NUMBER
		AND #p_rev.RENEWAL_COUNTER = p_rev_pol.RENEWAL_COUNTER
		AND #p_rev.MAX_REVISION_NUMBER = p_rev_pol.REVISION_NUMBER
	LEFT JOIN ca.RT_MIS_PRODUCERS prd ON prd.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
		AND prd.PRODUCER_OF_RECORD = 'Y'
	LEFT JOIN ca.VW_MIS_C_LOSS_PREM_DET lpd ON lpd.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
	LEFT JOIN ca.MIS_LOOKUPS l ON LEFT(l.MIL_TARGET_ELEMENT_VALUE,
                    2) = acv.MCO_COVERAGE_STATE
                    AND l.MIL_SOURCE = 'RI'
                    AND l.MIL_SOURCE_ELEMENT_NAME = 'State'
	LEFT JOIN ca.VW_LOOKUP_SURCHARGE_TAX_FEE_GL stf ON stf.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
		AND stf.COVERAGE_CODE = acv.MCO_CTI_COVERAGE_CODE
		AND stf.state_code = l.mil_source_element_value
		AND stf.cov_amount = acv.MCO_TRANSACTION_PREMIUM
		AND stf.MCO_COVERAGE_PART_REFERENCE = acv.MCO_COVERAGE_PART_REFERENCE
		AND stf.MCO_RISK_REFERENCE = acv.MCO_RISK_REFERENCE
		AND stf.MCO_COVERAGE_REFERENCE = acv.MCO_COVERAGE_REFERENCE
	LEFT JOIN #comm ON pol.ENTITY_REFERENCE = #comm.ENTITY_REFERENCE
	LEFT JOIN #COUNTRY ON iad.COUNTRY_CODE = #COUNTRY.ISO_ALPHA_3_CODE
	LEFT JOIN #pcontact ON pol.ENTITY_REFERENCE = #pcontact.ENTITY_REFERENCE
	LEFT JOIN ca.MIS_POLICY_FINANCIALS mpf ON pol.ENTITY_REFERENCE = mpf.MPF_POLICY_REFERENCE
	LEFT JOIN ca.VW_MIS_LOB_GL lgl ON pol.ENTITY_REFERENCE = lgl.ENTITY_REFERENCE
	LEFT JOIN ca.vw_mis_nextgen_audit_details fa ON fa.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
		AND pol.TRANSACTION_ACTION IN ('finalAudit' ,'reviseFinalAudit' )
	LEFT JOIN #surplus ON pol.ENTITY_REFERENCE = #surplus.ENTITY_REFERENCE
	INNER JOIN ca.LOOKUP_AORTA_TRANSACTION_TYPES att ON att.TRANSACTION_ACTION = pol.TRANSACTION_ACTION
		AND att.IS_REWRITE = pol.IS_REWRITE
		AND CASE
			WHEN pol.TRANSACTION_ACTION IN (
					'convertQuote'
					,'redoPolicy'
					,'redoPolicy'
					,'redoPostBooking'
					)
				THEN pol.RENEWAL_INDICATOR
			ELSE 'X'
			END = att.RENEWAL_INDICATOR
		AND CASE
			WHEN pol.TRANSACTION_ACTION IN (
					'finalAudit'
					,'reviseFinalAudit'
					)
				THEN COALESCE(fa.REPORTING_FREQUENCY, 'Semiannual')
			ELSE 'X'
			END = att.REPORTING_FREQUENCY
	WHERE acv.MCO_CTI_COVERAGE_CODE IN (
			SELECT DISTINCT COVERALL_COVERAGE_CODE
			FROM ca.LOOKUP_COVERALL_AORTA_GL_COVERAGE_MAPPING
			)
		AND acv.MCO_CTI_COVERAGE_CODE NOT IN (
			'BAL-MIN'
			,'RETAIN-MIN'
			,'POL-WAIVE-COV'
			,'POL_WAIVE_SURC'
			)

	SELECT DISTINCT pol.ENTITY_REFERENCE
		,pol.DISPLAY_POLICY_NUMBER
		,SUM(acv.MCO_TRANSACTION_PREMIUM) AS TRANSACTION_PREMIUM_COVERAGE
		,cvm.AORTA_COVERAGE_CODE
		,CAST(CASE
				WHEN SUM(acv.MCO_TRANSACTION_PREMIUM) - #ptx.TRANSACTION_PREMIUM_TOTAL = 0 THEN 1
				ELSE SUM(acv.MCO_TRANSACTION_PREMIUM) / (
						CASE
							WHEN #ptx.TRANSACTION_PREMIUM_TOTAL = 0 THEN 1
							ELSE #ptx.TRANSACTION_PREMIUM_TOTAL
							END * 1.0
						)
				END AS DECIMAL(20, 2)) AS TRANSACTION_PREMIUM_TOTAL_PERCENT
		,#balmin.TRANSACTION_PREMIUM_TOTAL AS BALMIN_TRANSACTION_PREMIUM_TOTAL
		,CAST((
				CASE
					WHEN SUM(acv.MCO_TRANSACTION_PREMIUM) - #ptx.TRANSACTION_PREMIUM_TOTAL = 0 THEN #balmin.TRANSACTION_PREMIUM_TOTAL
					ELSE (
							SUM(acv.MCO_TRANSACTION_PREMIUM) / CAST((
									CASE
										WHEN #ptx.TRANSACTION_PREMIUM_TOTAL = 0 THEN 1
										ELSE #ptx.TRANSACTION_PREMIUM_TOTAL
										END * 1.0
									) AS DECIMAL(20, 2))
							) * #balmin.TRANSACTION_PREMIUM_TOTAL
					END
				) AS DECIMAL(20, 2)) AS TRANSACTION_PREMIUM_ALLOCATION
	INTO #premium_two
	FROM ca.RT_MIS_QUOTE_POLICIES pol
	INNER JOIN ca.MIS_COVERAGES acv ON pol.ENTITY_REFERENCE = acv.MCO_POLICY_REFERENCE
	INNER JOIN ca.LOOKUP_COVERALL_AORTA_GL_COVERAGE_MAPPING cvm ON cvm.COVERALL_COVERAGE_CODE = acv.MCO_CTI_COVERAGE_CODE
	INNER JOIN #ptx ON #ptx.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
	INNER JOIN #balmin ON #balmin.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
	INNER JOIN #pols ON pol.ENTITY_REFERENCE = #pols.ENTITY_REFERENCE
	WHERE pol.DISPLAY_POLICY_NUMBER LIKE '6004-%'
		AND AORTA_COVERAGE_CODE IN (
			'PREMOPS'
			,'PRODOPS'
			,'GLTERROR'
			)
	GROUP BY pol.ENTITY_REFERENCE
		,pol.DISPLAY_POLICY_NUMBER
		,cvm.AORTA_COVERAGE_CODE
		,#ptx.TRANSACTION_PREMIUM_TOTAL
		,#balmin.TRANSACTION_PREMIUM_TOTAL

	INSERT INTO ca.STG_AORTA_GL_POLICIES (
		gid
		,EntityReference
		,TransactionId
		,TransactionType
		,DateCreated
		,DateModified
		,PolicyNumber
		,ProductCode
		,SubmissionEnteredDate
		,PolicyEffectiveDate
		,PolicyExpirationDate
		,IssuingCompany
		,ExpiringPolicyNumber
		,BillingFrequency
		,BillingMethod
		,InsuredId
		,InsuredName
		,InsuredAddressLine1
		,InsuredAddressLine2
		,InsuredCity
		,InsuredSubdivision
		,InsuredPostalCode
		,InsuredCounty
		,InsuredCountry
		,InsuredPublicIndicator
		,InsuredNAICS
		,InsuredSIC
		,InsuredWebSite
		,InsuredEmail
		,InsuredFax
		,InsuredPhone
		,InsuredFEIN
		,ProductSegment
		,UnderwriterFirstName
		,UnderwriterLastName
		,Branch
		,BusinessType
		,SpecialIndustryClass
		,TransactionEffectiveDate
		,TransactionProcessedDate
		,TransactionIssueDate
		,TransactionCancellationDate
		,TransactionCancellationType
		,GrossPremiumCurrency
		,GrossPremiumAmount
		,CoverageType
		,PremiumCountry
		,PremiumSubdivision
		,PremiumAllocationCurrency
		,PremiumAllocationAmount
		,PrgmAdmCommissionPercentage
		,PrgmAdmCommissionAmount
		,PremiumAllocationSurcharges
		,PremiumAllocationMiscTaxes
		,PremiumAllocationPolicyFees
		,DefenseInside
		,AdmittedIndicator
		,AffiliatedPolicyEffectiveDate
		,AffiliatedPolicyExpirationDate
		,NYFTZClass
		,NYFTZStatCode
		,ReinsuranceDesignation
		,SubStatusDate
		,ProducerId
		,ProducerContactId
		,ExtraCoverageField01
		,ExtraCoverageField02
		,ExtraCoverageField03
		,ExtraCoverageField04
		,ExtraCoverageField05
		,ExtraCoverageField06
		,ExtraCoverageField08
		,ExtraCoverageField10
		,ExtraCoverageField11
		,ExtraCoverageField12
		,ExtraCoverageField14
		,ExtraCoverageField15
		,ExtraCoverageField16
		,ExtraCoverageField18
		,ExtraCoverageField20
		,ExtraCoverageField22
		,ExtraCoverageField23
		,ExtraCoverageField25
		,ExtraCoverageField27
		,ExtraCoverageField28
		,ExtraCoverageField29
		,ExtraCoverageField30
		,ProgramType
		,Occurrence
		,SurplusLinesAgentName
		,SurplusLinesAddressLine1
		,SurplusLinesAddressLine2 
		,SurplusLinesCity
		,SurplusLinesSubdivision
		,SurplusLinesPostalCode
		,SurplusLinesLicenseNumber
		,SurplusLinesNJTRX 
		)
	SELECT gid
		,x.entity_reference
		,TransactionId
		,TransactionType
		,DateCreated
		,DateModified
		,PolicyNumber
		,ProductCode
		,SubmissionEnteredDate
		,PolicyEffectiveDate
		,PolicyExpirationDate
		,IssuingCompany
		,ExpiringPolicyNumber
		,BillingFrequency
		,BillingMethod
		,InsuredId
		,InsuredName
		,InsuredAddressLine1
		,InsuredAddressLine2
		,InsuredCity
		,InsuredSubdivision
		,InsuredPostalCode
		,InsuredCounty
		,InsuredCountry
		,InsuredPublicIndicator
		,InsuredNAICS
		,InsuredSIC
		,InsuredWebSite
		,InsuredEmail
		,InsuredFax
		,InsuredPhone
		,InsuredFEIN
		,ProductSegment
		,UnderwriterFirstName
		,UnderwriterLastName
		,Branch
		,BusinessType
		,SpecialIndustryClass
		,TransactionEffectiveDate
		,TransactionProcessedDate
		,TransactionIssueDate
		,TransactionCancellationDate
		,TransactionCancellationType
		,GrossPremiumCurrency
		,GrossPremiumAmount
		,CoverageType
		,PremiumCountry
		,PremiumSubdivision
		,PremiumAllocationCurrency
		,CAST(SUM(PremiumAllocationAmount) + COALESCE(y.TRANSACTION_PREMIUM_ALLOCATION, 0) AS DECIMAL(20, 2)) AS PremiumAllocationAmount
		,PrgmAdmCommissionPercentage
		,CAST((SUM(PremiumAllocationAmount) + COALESCE(y.TRANSACTION_PREMIUM_ALLOCATION, 0)) * PrgmAdmCommissionPercentage AS DECIMAL(20, 2)) AS PrgmAdmCommissionAmount
		,SUM(PremiumAllocationSurcharges) AS PremiumAllocationSurcharges
		,SUM(PremiumAllocationMiscTaxes) AS PremiumAllocationMiscTaxes
		,SUM(PremiumAllocationPolicyFees) AS PremiumAllocationPolicyFees
		,DefenseInside
		,AdmittedIndicator
		,AffiliatedPolicyEffectiveDate
		,AffiliatedPolicyExpirationDate
		,NYFTZClass
		,NYFTZStatCode
		,ReinsuranceDesignation
		,SubStatusDate
		,ProducerId
		,ProducerContactId
		,CASE CoverageType
			WHEN 'PREMOPS'
				THEN ExtraCoverageField01
			ELSE NULL
			END AS ExtraCoverageField01
		,CASE CoverageType
			WHEN 'PREMOPS'
				THEN ExtraCoverageField02
			ELSE NULL
			END AS ExtraCoverageField02
		,CASE CoverageType
			WHEN 'PREMOPS'
				THEN ExtraCoverageField03
			ELSE NULL
			END AS ExtraCoverageField03
		,CASE CoverageType
			WHEN 'PREMOPS'
				THEN ExtraCoverageField04
			ELSE NULL
			END AS ExtraCoverageField04
		,CASE CoverageType
			WHEN 'PREMOPS'
				THEN ExtraCoverageField05
			ELSE NULL
			END AS ExtraCoverageField05
		,CASE CoverageType
			WHEN 'PREMOPS'
				THEN ExtraCoverageField06
			ELSE NULL
			END AS ExtraCoverageField06
		,CASE CoverageType
			WHEN 'PREMOPS'
				THEN ExtraCoverageField08
			ELSE NULL
			END AS ExtraCoverageField08
		,CASE CoverageType
			WHEN 'PRODOPS'
				THEN ExtraCoverageField10
			ELSE NULL
			END AS ExtraCoverageField10
		,CASE CoverageType
			WHEN 'PREMOPS'
				THEN ExtraCoverageField11
			ELSE NULL
			END AS ExtraCoverageField11
		,CASE CoverageType
			WHEN 'PREMOPS'
				THEN ExtraCoverageField12
			ELSE NULL
			END AS ExtraCoverageField12
		,CASE CoverageType
			WHEN 'PREMOPS'
				THEN ExtraCoverageField14
			ELSE NULL
			END AS ExtraCoverageField14
		,CASE CoverageType
			WHEN 'PREMOPS'
				THEN ExtraCoverageField15
			ELSE NULL
			END AS ExtraCoverageField15
		,CASE CoverageType
			WHEN 'PRODOPS'
				THEN ExtraCoverageField16
			ELSE NULL
			END AS ExtraCoverageField16
		,CASE CoverageType
			WHEN 'PREMOPS'
				THEN ExtraCoverageField18
			ELSE NULL
			END AS ExtraCoverageField18
		,CASE CoverageType
			WHEN 'PRODOPS'
				THEN ExtraCoverageField20
			ELSE NULL
			END AS ExtraCoverageField20
		,CASE CoverageType
			WHEN 'PREMOPS'
				THEN ExtraCoverageField22
			ELSE NULL
			END AS ExtraCoverageField22
		,CASE CoverageType
			WHEN 'PRODOPS'
				THEN ExtraCoverageField23
			ELSE NULL
			END AS ExtraCoverageField23
		,CASE CoverageType
			WHEN 'PRODOPS'
				THEN ExtraCoverageField25
			ELSE NULL
			END AS ExtraCoverageField25
		,CASE CoverageType
			WHEN 'PREMOPS'
				THEN ExtraCoverageField27
			ELSE NULL
			END AS ExtraCoverageField27
		,CASE CoverageType
			WHEN 'PREMOPS'
				THEN ExtraCoverageField28
			ELSE NULL
			END AS ExtraCoverageField28
		,CASE CoverageType
			WHEN 'PREMOPS'
				THEN ExtraCoverageField29
			ELSE NULL
			END AS ExtraCoverageField29
		,CASE CoverageType
			WHEN 'PREMOPS'
				THEN ExtraCoverageField30
			ELSE NULL
			END AS ExtraCoverageField30
		,ProgramType
		,Occurrence
		,SurplusLinesAgentName
		,SurplusLinesAddressLine1
		,SurplusLinesAddressLine2 
		,SurplusLinesCity
		,SurplusLinesSubdivision
		,SurplusLinesPostalCode
		,SurplusLinesLicenseNumber
		,SurplusLinesNJTRX 
	FROM (
		SELECT gid
			,entity_reference
			,TransactionId
			,TransactionType
			,DateCreated
			,DateModified
			,insert_datetime
			,PolicyNumber
			,ProductCode
			,SubmissionEnteredDate
			,PolicyEffectiveDate
			,PolicyExpirationDate
			,IssuingCompany
			,ExpiringPolicyNumber
			,BillingFrequency
			,BillingMethod
			,InsuredId
			,InsuredName
			,InsuredAddressLine1
			,InsuredAddressLine2
			,InsuredCity
			,InsuredSubdivision
			,InsuredPostalCode
			,InsuredCounty
			,InsuredCountry
			,InsuredPublicIndicator
			,InsuredNAICS
			,InsuredSIC
			,InsuredWebSite
			,InsuredEmail
			,InsuredFax
			,InsuredPhone
			,InsuredFEIN
			,ProducerId
			,ProducerContactId
			,ProductSegment
			,UnderwriterFirstName
			,UnderwriterLastName
			,Branch
			,BusinessType
			,SpecialIndustryClass
			,TransactionEffectiveDate
			,TransactionProcessedDate
			,TransactionIssueDate
			,TransactionCancellationDate
			,TransactionCancellationType
			,GrossPremiumCurrency
			,GrossPremiumAmount
			,CoverallCoverageCode
			,CoverageType
			,PremiumCountry
			,PremiumSubdivision
			,PremiumAllocationCurrency
			,PremiumAllocationAmount
			,PrgmAdmCommissionPercentage
			,PrgmAdmCommissionAmount
			,PremiumAllocationSurcharges
			,PremiumAllocationMiscTaxes
			,PremiumAllocationPolicyFees
			,DefenseInside
			,AdmittedIndicator
			,AffiliatedPolicyEffectiveDate
			,AffiliatedPolicyExpirationDate
			,NYFTZClass
			,NYFTZStatCode
			,ReinsuranceDesignation
			,SubStatusDate
			,ExtraCoverageField01
			,ExtraCoverageField02
			,ExtraCoverageField03
			,ExtraCoverageField04
			,ExtraCoverageField05
			,ExtraCoverageField06
			,ExtraCoverageField08
			,ExtraCoverageField10
			,ExtraCoverageField11
			,ExtraCoverageField12
			,ExtraCoverageField14
			,ExtraCoverageField15
			,ExtraCoverageField16
			,ExtraCoverageField18
			,ExtraCoverageField20
			,ExtraCoverageField22
			,ExtraCoverageField23
			,ExtraCoverageField25
			,ExtraCoverageField27
			,ExtraCoverageField28
			,ExtraCoverageField29
			,ExtraCoverageField30
			,ProgramType
			,Occurrence
			,SurplusLinesAgentName
			,SurplusLinesAddressLine1
			,SurplusLinesAddressLine2 
			,SurplusLinesCity
			,SurplusLinesSubdivision
			,SurplusLinesPostalCode
			,SurplusLinesLicenseNumber
			,SurplusLinesNJTRX 
		FROM #premium_one
		) AS X
	-- This section to calculate BAL-MIN allocations between PREMOPS and PRODOPS
	LEFT JOIN (
		SELECT ENTITY_REFERENCE
			,DISPLAY_POLICY_NUMBER
			,TRANSACTION_PREMIUM_COVERAGE
			,AORTA_COVERAGE_CODE
			,TRANSACTION_PREMIUM_TOTAL_PERCENT
			,BALMIN_TRANSACTION_PREMIUM_TOTAL
			,TRANSACTION_PREMIUM_ALLOCATION
		FROM #premium_two
		) y ON y.ENTITY_REFERENCE = X.entity_reference
		AND y.AORTA_COVERAGE_CODE = X.CoverageType
	GROUP BY gid
		,x.entity_reference
		,TransactionId
		,TransactionType
		,DateCreated
		,DateModified
		,insert_datetime
		,PolicyNumber
		,ProductCode
		,SubmissionEnteredDate
		,PolicyEffectiveDate
		,PolicyExpirationDate
		,IssuingCompany
		,ExpiringPolicyNumber
		,X.BillingFrequency
		,BillingMethod
		,InsuredId
		,InsuredName
		,InsuredAddressLine1
		,InsuredAddressLine2
		,InsuredCity
		,InsuredSubdivision
		,InsuredPostalCode
		,InsuredCounty
		,InsuredCountry
		,InsuredPublicIndicator
		,InsuredNAICS
		,InsuredSIC
		,InsuredWebSite
		,InsuredEmail
		,InsuredFax
		,InsuredPhone
		,InsuredFEIN
		,ProductSegment
		,UnderwriterFirstName
		,UnderwriterLastName
		,Branch
		,BusinessType
		,SpecialIndustryClass
		,TransactionEffectiveDate
		,TransactionProcessedDate
		,TransactionIssueDate
		,TransactionCancellationDate
		,TransactionCancellationType
		,GrossPremiumCurrency
		,GrossPremiumAmount
		,CoverageType
		,PremiumCountry
		,PremiumSubdivision
		,PremiumAllocationCurrency
		,PrgmAdmCommissionPercentage
		,DefenseInside
		,AdmittedIndicator
		,AffiliatedPolicyEffectiveDate
		,AffiliatedPolicyExpirationDate
		,NYFTZClass
		,NYFTZStatCode
		,ReinsuranceDesignation
		,SubStatusDate
		,ProducerId
		,ProducerContactId
		,ExtraCoverageField01
		,ExtraCoverageField02
		,ExtraCoverageField03
		,ExtraCoverageField04
		,ExtraCoverageField05
		,ExtraCoverageField06
		,ExtraCoverageField08
		,ExtraCoverageField10
		,ExtraCoverageField11
		,ExtraCoverageField12
		,ExtraCoverageField14
		,ExtraCoverageField15
		,ExtraCoverageField16
		,ExtraCoverageField18
		,ExtraCoverageField20
		,ExtraCoverageField22
		,ExtraCoverageField23
		,ExtraCoverageField25
		,ExtraCoverageField27
		,ExtraCoverageField28
		,ExtraCoverageField29
		,ExtraCoverageField30
		,y.TRANSACTION_PREMIUM_ALLOCATION
		,ProgramType
		,Occurrence
		,SurplusLinesAgentName
		,SurplusLinesAddressLine1
		,SurplusLinesAddressLine2 
		,SurplusLinesCity
		,SurplusLinesSubdivision
		,SurplusLinesPostalCode
		,SurplusLinesLicenseNumber
		,SurplusLinesNJTRX 
