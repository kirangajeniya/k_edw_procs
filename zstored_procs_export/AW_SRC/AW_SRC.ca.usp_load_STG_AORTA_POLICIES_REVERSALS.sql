-- Database: AW_SRC
-- Schema: ca
-- Procedure: usp_load_STG_AORTA_POLICIES_REVERSALS


CREATE PROCEDURE [ca].[usp_load_STG_AORTA_POLICIES_REVERSALS]
AS	
	/*****************************************************************************
	**		Name:	 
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

    WITH    y AS ( SELECT   1 KEY_NUM ,
                            1 ROW_NUM
                   UNION
                   SELECT   1 ,
                            2
                 )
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
                        ENTITY_REFERENCE ,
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
                        SUM(PremiumAllocationAmount) AS PremiumAllocationAmount ,
                        PremiumSubdivision ,
                        PrgmAdmCommissionPercentage ,
                        SUM(PrgmAdmCommissionAmount) AS PrgmAdmCommissionAmount ,
						SUM(PremiumAllocationSurcharges) AS PremiumAllocationSurcharges ,
						SUM(PremiumAllocationMiscTaxes) AS PremiumAllocationMiscTaxes ,
						SUM(PremiumAllocationPolicyFees) AS PremiumAllocationPolicyFees ,
                        PremiumAllocationMiscFees ,
                        MAX(PerClaimLimit) AS PerClaimLimit ,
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
                FROM    ( SELECT     DISTINCT
                                    ROW_NUMBER() OVER ( PARTITION BY pol.ENTITY_REFERENCE ORDER BY pol.ENTITY_REFERENCE ) AS r ,
                                    pol.GID ,
                                    pol.ENTITY_REFERENCE ,
                                    pol.DATE_CREATED ,
                                    pol.DATE_MODIFIED ,
                                    pol.DISPLAY_POLICY_NUMBER AS PolicyNumber ,
                                    COALESCE(subs.DATE_CREATED,'9999-12-31') AS SubmissionEnteredDate ,
                                    CASE y.ROW_NUM
                                      WHEN 1 THEN polPrev.EFFECTIVE_DATE
                                      WHEN 2 THEN pol.EFFECTIVE_DATE
                                    END AS PolicyEffectiveDate ,
									CASE y.ROW_NUM
                                      WHEN 1 THEN polPrev.EXPIRATION_DATE
                                      WHEN 2 THEN pol.EXPIRATION_DATE
                                    END AS PolicyExpirationDate ,
                                    iso.AORTA_COMPANY_NAME_CODE AS IssuingCompany ,
                                    CASE WHEN SUBSTRING(pol.ENTITY_REFERENCE,
                                                        15, 1) != '0'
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
                                    COALESCE(insured_addresses.COUNTRY_CODE,
                                             'USA') AS InsuredCountry ,
                                    insureds.NAICS_CODE AS InsuredNAICS ,
                                    insureds.SIC_CODE AS InsuredSIC ,
                                    NULL AS InsuredDandBNumber ,
                                    insured_contacts.WEB_SITE AS InsuredWebSite ,
                                    insured_contacts.E_MAIL AS InsuredEmail ,
                                    insured_contacts.PHONE_1 AS InsuredPhone ,
                                    insured_contacts.FAX AS InsuredFax ,
                                    insureds.FEIN AS InsuredFEIN ,
                                    prd.C_DRAGON_ID AS ProducerIdd ,
                                    pcontact.SCO_DRAGON_PRODUCER_CONTACT_ID AS ProducerContactId ,
                                    CASE WHEN pol.UNDERWRITER_NAME IN (
                                              'Karen Crawford',
                                              'Beth McCormick' )
                                         THEN 'Medical'
                                         ELSE pol.C_PRODUCT_SEG
                                    END AS ProductSegment ,
                                    CASE WHEN CHARINDEX(' ',
                                                        pol.UNDERWRITER_NAME) > 0
                                         THEN SUBSTRING(pol.UNDERWRITER_NAME,
                                                        1,
                                                        CHARINDEX(' ',
                                                              pol.UNDERWRITER_NAME)
                                                        - 1)
                                         ELSE pol.UNDERWRITER_NAME
                                    END AS UnderwriterFirstName ,
                                    CASE WHEN CHARINDEX(' ',
                                                        pol.UNDERWRITER_NAME) > 0
                                         THEN SUBSTRING(pol.UNDERWRITER_NAME,
                                                        CHARINDEX(' ',
                                                              pol.UNDERWRITER_NAME)
                                                        + 1,
                                                        LEN(pol.UNDERWRITER_NAME))
                                         ELSE pol.UNDERWRITER_NAME
                                    END AS UnderwriterLastName ,
                                    CASE y.ROW_NUM
                                      WHEN 1 THEN oldPol.C_BRANCH_NAME
                                      WHEN 2 THEN pol.C_BRANCH_NAME
                                    END AS Branch ,
                                    subs.C_BUSINESS_TYPE AS BusinessType ,
                                    CASE y.ROW_NUM
                                      WHEN 1
                                      THEN CAST(CAST(pol.GID AS VARCHAR(255))
                                           + '55' AS VARCHAR(255))
                                      WHEN 2
                                      THEN CAST(CAST(pol.GID AS VARCHAR(255))
                                           + '70' AS VARCHAR(255))
                                    END AS TransactionId ,
                                    CASE y.ROW_NUM
                                      WHEN 1 THEN 55
                                      WHEN 2 THEN 70
                                    END AS TransactionType ,
                                    COALESCE(pol.TRANS_EFFECTIVE_DATE,
                                             '9999-12-31') AS TransactionEffectiveDate ,
                                    COALESCE(GETDATE(), '9999-12-31') AS TransactionProcessedDate ,
                                    COALESCE(pol.TRANS_EFFECTIVE_DATE,
                                             '9999-12-31') AS TransactionIssueDate ,
                                    CASE y.ROW_NUM
                                      WHEN 1 THEN pol.TRANS_EFFECTIVE_DATE
                                    END AS TransactionCancellationDate ,
                                    CASE y.ROW_NUM
                                      WHEN 1 THEN 'F'
                                    END AS TransactionCancellationType ,
                                    CASE y.ROW_NUM
                                      WHEN 1
                                      THEN oldPol.WRITTEN_PREMIUM * -1
                                      WHEN 2 THEN pol.WRITTEN_PREMIUM
                                    END AS GrossPremiumAmount ,
                                    cov.MCO_CTI_COVERAGE_CODE AS CoverageCode ,
                                    ctyp.aortaCoverageType AS CoverageType ,
                                    CASE y.ROW_NUM
                                      WHEN 1
                                      THEN oldPol.COVERAGE_WRITTEN_PREMIUM * -1
                                      WHEN 2 THEN cov.MCO_TRANSACTION_PREMIUM + oldPol.COVERAGE_WRITTEN_PREMIUM
                                    END AS PremiumAllocationAmount ,
                                    COALESCE(veh.RISK_STATE,
                                             insured_addresses.STATE_CODE) AS PremiumSubdivision ,
                                    CASE WHEN COALESCE(comm.COMMISSION_PERCENT,
                                                       0) > 0
                                         THEN COALESCE(comm.COMMISSION_PERCENT,
                                                       0)
                                         ELSE 0
                                    END AS PrgmAdmCommissionPercentage ,
                                    CASE WHEN ABS(COALESCE(comm.COMMISSION_PERCENT, 0)) > 0 AND y.ROW_NUM = 1
                                         THEN oldpol.COVERAGE_WRITTEN_PREMIUM * -1 * ( COALESCE(comm.COMMISSION_PERCENT,0) )
										 WHEN ABS(COALESCE(comm.COMMISSION_PERCENT, 0)) > 0 AND y.ROW_NUM = 2
                                         THEN oldpol.COVERAGE_WRITTEN_PREMIUM * ( COALESCE(comm.COMMISSION_PERCENT,0) )
                                         ELSE 0
                                    END AS PrgmAdmCommissionAmount ,
                                    CASE
										WHEN y.ROW_NUM = 1 THEN oldpol.PremiumAllocationSurcharges * -1
										WHEN y.ROW_NUM = 2 THEN oldpol.PremiumAllocationSurcharges
									END AS PremiumAllocationSurcharges ,
									CASE
										WHEN y.ROW_NUM = 1 THEN oldpol.PremiumAllocationMiscTaxes * -1
										WHEN y.ROW_NUM = 2 THEN oldpol.PremiumAllocationMiscTaxes
									END AS PremiumAllocationMiscTaxes ,
									CASE
										WHEN y.ROW_NUM = 1 THEN oldpol.PremiumAllocationFees * -1
										WHEN y.ROW_NUM = 2 THEN oldpol.PremiumAllocationFees
									END AS PremiumAllocationPolicyFees ,
                                    NULL AS PremiumAllocationMiscFees ,
                                    covall.LIMIT AS PerClaimLimit ,
                                    NULL AS AggregateLimit ,
                                    covall.DEDUCTIBLE AS PerClaimDeductible ,
                                    CASE WHEN y.ROW_NUM = 2 AND pol.TRANSACTION_ACTION IN (
                                              'changeBranch', 'reinsuranceDesignation', 'changeEffectiveDate' )
                                         THEN polPrev.EFFECTIVE_DATE
                                         ELSE NULL
                                    END AS AffiliatedPolicyEffectiveDate ,
                                    CASE WHEN y.ROW_NUM = 2 AND pol.TRANSACTION_ACTION IN (
                                              'changeBranch', 'reinsuranceDesignation', 'changeEffectiveDate' )
                                         THEN polPrev.EXPIRATION_DATE
                                         ELSE NULL
                                    END AS AffiliatedPolicyExpirationDate ,
                                    nyftz.NYFTZ_CLASS_NUMBER AS NYFTZClass ,
                                    nyftz.NYFTZ_CLASS_CODE AS NYFTZStatCode ,
                                    pol.C_REINSURED_DESIG AS ReinsuranceDesignation ,
                                    ( COALESCE(liab.combined_single_limit_disp,
                                               0) ) AS extracoveragefield01 ,
                                    CASE cov.MCO_CTI_COVERAGE_CODE
                                      WHEN 'PIP'
                                      THEN ( COALESCE(CAST(covall.LIMIT AS INTEGER),
                                                      0) )
                                    END AS extracoveragefield02 ,
                                    CASE cov.MCO_CTI_COVERAGE_CODE
                                      WHEN 'MEDPAY'
                                      THEN ( COALESCE(CAST(covall.LIMIT AS INTEGER),
                                                      0) )
                                    END AS extracoveragefield03 ,
                                    CASE cov.MCO_CTI_COVERAGE_CODE
                                      WHEN 'UM'
                                      THEN ( COALESCE(CAST(covall.LIMIT AS INTEGER),
                                                      0) )
                                    END AS extracoveragefield04 ,
                                    CASE cov.MCO_CTI_COVERAGE_CODE
                                      WHEN 'UIM'
                                      THEN ( COALESCE(CAST(covall.LIMIT AS INTEGER),
                                                      0) )
                                    END AS extracoveragefield05 ,
                                    CASE cov.MCO_CTI_COVERAGE_CODE
                                      WHEN 'HA-LIAB'
                                      THEN ( COALESCE(CAST(covall.LIMIT AS INTEGER),
                                                      0) )
                                    END AS extracoveragefield06 ,
                                    CASE cov.MCO_CTI_COVERAGE_CODE
                                      WHEN 'TOWING'
                                      THEN ( COALESCE(CAST(covall.LIMIT AS INTEGER),
                                                      0) )
                                    END AS extracoveragefield07 ,
                                    ( COALESCE(reimb.max_amount_per_day, 0) ) AS extracoveragefield08 ,
                                    ( COALESCE(reimb.max_amt_for_any_one_period,
                                               0) ) AS extracoveragefield09 ,
                                    CASE cov.MCO_CTI_COVERAGE_CODE
                                      WHEN 'OTC'
                                      THEN ( COALESCE(covall.DEDUCTIBLE, 0) )
                                    END AS extracoveragefield10 ,
                                    CASE cov.MCO_CTI_COVERAGE_CODE
                                      WHEN 'COLL'
                                      THEN ( COALESCE(covall.DEDUCTIBLE, 0) )
                                    END AS extracoveragefield11 ,
                                    CASE cov.MCO_CTI_COVERAGE_CODE
                                      WHEN 'HA-COLL'
                                      THEN ( COALESCE(covall.DEDUCTIBLE, 0) )
                                    END AS extracoveragefield12 ,
									s.C_AGENCY_NAME AS SurplusLinesAgentName,
								    a.LINE_1 AS SurplusLinesAddressLine1,
								    a.LINE_2 AS SurplusLinesAddressLine2,
								    a.CITY AS SurplusLinesCity,
								    a.STATE_CODE AS SurplusLinesSubdivision,
								    a.ZIP_CODE AS SurplusLinesPostalCode,
								    s.C_SUR_LICENSE_NO AS SurplusLinesLicenseNumber,
								    s.C_SUR_TRANSACTION_NO AS SurplusLinesNJTRX
                          FROM      ca.RT_MIS_QUOTE_POLICIES pol
                                    INNER JOIN ca.MIS_COVERAGES cov ON cov.MCO_POLICY_REFERENCE = pol.ENTITY_REFERENCE
									INNER JOIN ca.MIS_LOOKUPS lkp ON cov.MCO_COVERAGE_STATE = lkp.MIL_TARGET_ELEMENT_VALUE
										AND lkp.MIL_SOURCE_ELEMENT_NAME = 'State'
										AND lkp.MIL_TARGET_ELEMENT_NAME = 'StateCode'
										AND lkp.MIL_SOURCE = 'RI'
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
									LEFT JOIN ca.RT_MIS_C_SURPLUS_LINE s ON s.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
									left join ca.RT_MIS_ADDRESSES a on a.entity_reference = s.entity_reference and a.fk_column_name = 'C_SURPLUS_ADDRESS'
									left join ca.RT_MIS_CONTACTS c on c.entity_reference = s.entity_reference and a.fk_column_name = 'C_SURPLUS_CONTACT'
                                    INNER JOIN ca.MIS_RISKS rsk ON MCO_RISK_REFERENCE = MRI_RISK_REFERENCE
                                                              AND MCO_POLICY_REFERENCE = MRI_POLICY_REFERENCE
                                    LEFT JOIN ca.RT_MIS_VEHICLES veh ON cov.MCO_POLICY_REFERENCE = veh.ENTITY_REFERENCE
                                                              AND MRI_RISK_UNIT_NUMBER = veh.VEHICLE_NO
                                    LEFT JOIN ca.RT_MIS_LX_NYFTZ nyftz ON pol.ENTITY_REFERENCE = nyftz.ENTITY_REFERENCE
                                    LEFT JOIN ca.RT_MIS_QUOTE_POLICIES polPrev ON pol.COMPANY_CODE = polPrev.COMPANY_CODE
																			AND pol.PRODUCT_CODE = polPrev.PRODUCT_CODE
																			AND pol.POLICY_NUMBER = polPrev.POLICY_NUMBER
																			AND pol.RENEWAL_COUNTER = polPrev.RENEWAL_COUNTER
																			AND pol.REVISION_NUMBER - 1 = polPrev.REVISION_NUMBER
																			AND pol.REVISION_NUMBER > 0
                                    LEFT JOIN (SELECT MAX(GID) AS GID
											, ENTITY_REFERENCE
											, COVERAGE_CODE
											, VEHICLE_NO
											, LIMIT
											, DEDUCTIBLE
											FROM ca.RT_MIS_CA_ALL_COVERAGES
											GROUP BY ENTITY_REFERENCE
											, COVERAGE_CODE
											, VEHICLE_NO
											, LIMIT
											, DEDUCTIBLE) covall ON covall.ENTITY_REFERENCE = cov.MCO_POLICY_REFERENCE
                                                              AND covall.COVERAGE_CODE = cov.MCO_CTI_COVERAGE_CODE
                                                              AND covall.VEHICLE_NO = rsk.MRI_RISK_UNIT_NUMBER
									LEFT JOIN ca.VW_LOOKUP_SURCHARGE_TAX_FEE stf ON stf.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
															AND COALESCE(stf.VEHICLE_NO,0) = COALESCE(veh.VEHICLE_NO,0)
															AND stf.COVERAGE_CODE = cov.MCO_CTI_COVERAGE_CODE
															AND stf.state_code = lkp.MIL_SOURCE_ELEMENT_VALUE
															AND stf.cov_amount = cov.MCO_TRANSACTION_PREMIUM
															AND stf.MCO_COVERAGE_PART_REFERENCE = cov.MCO_COVERAGE_PART_REFERENCE
															AND stf.MCO_RISK_REFERENCE = cov.MCO_RISK_REFERENCE
															AND stf.MCO_COVERAGE_REFERENCE = cov.MCO_COVERAGE_REFERENCE
                                    LEFT JOIN ( SELECT  ENTITY_REFERENCE ,
                                                        MAX(MAX_AMOUNT_PER_DAY) max_amount_per_day ,
                                                        MAX(MAX_AMT_FOR_ANY_ONE_PERIOD) max_amt_for_any_one_period
                                                FROM    ca.RT_MIS_COV_CA_RENT_REIMBURSE
                                                GROUP BY ENTITY_REFERENCE
                                              ) reimb ON reimb.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
                                    LEFT JOIN ( SELECT  DISTINCT
                                                        pol.ENTITY_REFERENCE ,
                                                        SCO_DRAGON_PRODUCER_CONTACT_ID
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
                                                WHERE   pol.ENTITY_TYPE = 'POLICY'
                                                        AND pol.BOOKING_DATE IS NOT NULL
                                                        AND pol.DATE_MODIFIED > ( GETDATE()
                                                              - 7 )
                                              ) pcontact ON pol.ENTITY_REFERENCE = pcontact.ENTITY_REFERENCE
                                    INNER JOIN ( SELECT DISTINCT
                                                        ENTITY_REFERENCE ,
                                                        COMMISSION ,
                                                        COMMISSION_PERCENT
                                                 FROM   ( SELECT
                                                              RANK() OVER ( PARTITION BY MPM_POLICY_REFERENCE ORDER BY REPLACE(CONVERT(VARCHAR(10), MPM_DATE_MODIFIED, 112) + CONVERT(VARCHAR(30), MPM_DATE_MODIFIED, 108),':','') DESC, ( COALESCE(MPM_COMM_PLAN_COMM,
                                                              0)
                                                              + COALESCE(MPM_COMM_PLAN_ADJUSTMENT,
                                                              0) ) * .01 ASC ) AS r ,
                                                              MPM_POLICY_REFERENCE AS ENTITY_REFERENCE ,
                                                              COALESCE(MPM_COMMISSION,
                                                              0)
                                                              + COALESCE(MPM_ADJUSTED_COMMISSION,
                                                              0) AS COMMISSION ,
                                                              ( COALESCE(MPM_COMM_PLAN_COMM,
                                                              0)
                                                              + COALESCE(MPM_COMM_PLAN_ADJUSTMENT,
                                                              0) ) * .01 AS COMMISSION_PERCENT ,
                                                              MPM_DATE_CREATED AS DATE_CREATED
                                                          FROM
                                                              ca.VW_MIS_POLICY_COMMS_FEES comm
                                                        ) x
                                                 WHERE  r = 1
                                               ) comm ON pol.ENTITY_REFERENCE = comm.ENTITY_REFERENCE
                                    LEFT JOIN ( SELECT  GID,
													ENTITY_REFERENCE ,
                                                    MAX(COMBINED_SINGLE_LIMIT_DISP) combined_single_limit_disp
                                            FROM    ca.RT_MIS_COV_CA_LIABILITY
                                            GROUP BY GID, ENTITY_REFERENCE
                                          ) liab ON liab.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
													AND liab.GID = covall.GID
                                    INNER JOIN ( SELECT pol.DISPLAY_POLICY_NUMBER AS DISPLAY_POLICY_NUMBER ,
                                                        pol.RENEWAL_COUNTER AS RENEWAL_COUNTER ,
                                                        MIN(pol.BOOKING_DATE) AS MIN_BOOKING_DATE ,
                                                        MIN(pol.REVISION_NUMBER) AS MIN_REVISION_NUMBER
                                                 FROM   ca.RT_MIS_QUOTE_POLICIES pol
                                                 WHERE  1 = 1
                                                        AND ENTITY_TYPE = 'POLICY'
                                                        AND pol.BOOKING_DATE IS NOT NULL
                                                 GROUP BY pol.DISPLAY_POLICY_NUMBER ,
                                                        pol.RENEWAL_COUNTER
                                               ) lMod ON lMod.DISPLAY_POLICY_NUMBER = pol.DISPLAY_POLICY_NUMBER
                                                         AND lMod.RENEWAL_COUNTER = pol.RENEWAL_COUNTER
                                                         AND lMod.MIN_BOOKING_DATE > '2018-04-15 23:59'
                                    INNER JOIN (SELECT  oldPol.ENTITY_REFERENCE ,
														oldPol.C_BRANCH_NAME ,
														cov.COVERAGE_CODE ,
														COALESCE(cov.VEHICLE_NO, 0) AS VEHICLE_NO ,
														cov.WRITTEN_PREMIUM AS COVERAGE_WRITTEN_PREMIUM ,
														oldPol.WRITTEN_PREMIUM ,
														stf.sur_pct AS PremiumAllocationSurcharges,
														stf.tax_pct AS PremiumAllocationMiscTaxes ,
														stf.fee_pct AS PremiumAllocationFees
												FROM    ca.RT_MIS_QUOTE_POLICIES pol
														INNER JOIN ca.RT_MIS_QUOTE_POLICIES oldPol ON pol.OLD_ENTITY_REFERENCE = oldPol.ENTITY_REFERENCE
														INNER JOIN ca.RT_MIS_CA_ALL_COVERAGES cov ON oldPol.ENTITY_REFERENCE = cov.ENTITY_REFERENCE
														LEFT JOIN ca.VW_LOOKUP_SURCHARGE_TAX_FEE stf ON oldpol.ENTITY_REFERENCE = stf.ENTITY_REFERENCE
																									AND COALESCE(cov.VEHICLE_NO, 0) = COALESCE(stf.VEHICLE_NO, 0)
																									AND cov.COVERAGE_CODE = stf.coverage_code
												WHERE   1 = 1
														AND pol.ENTITY_TYPE = 'POLICY'
														AND pol.DATE_MODIFIED > GETDATE() - 7
														AND pol.BOOKING_DATE > '2018-04-15 23:59'
														AND pol.BOOKING_DATE IS NOT NULL
														AND pol.DISPLAY_POLICY_NUMBER LIKE '6000%') oldPol ON pol.OLD_ENTITY_REFERENCE = oldPol.ENTITY_REFERENCE
																										AND cov.MCO_CTI_COVERAGE_CODE = oldPol.COVERAGE_CODE
																										AND COALESCE(MRI_RISK_UNIT_NUMBER,0) = oldPol.VEHICLE_NO
                                    INNER JOIN y ON 1 = y.KEY_NUM
                          WHERE     1 = 1
                                    AND pol.TRANSACTION_ACTION IN (
                                    'changeBranch', 'reinsuranceDesignation', 'changeEffectiveDate' )
                                    AND pol.ENTITY_TYPE = 'POLICY'
                                    AND pol.DATE_MODIFIED > GETDATE() - 7
                                    AND pol.BOOKING_DATE > '2018-04-15 23:59'
                            --AND pol.ENTITY_REFERENCE LIKE 'PAUCA000000720100_'
									AND pol.BOOKING_DATE IS NOT NULL
									AND pol.DISPLAY_POLICY_NUMBER LIKE '6000%'
                        ) x
                GROUP BY GID ,
                        ENTITY_REFERENCE ,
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
