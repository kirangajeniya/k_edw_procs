-- Database: EDW_Staging
-- Schema: Dragon
-- Procedure: usp_load_Policy


CREATE PROCEDURE [Dragon].[usp_load_Policy]
AS

   /*****************************************************************************
	**		Name:	Dragon.Dragon.usp_load_Policy
	**		Desc:	Load Dragon Policy Tables
	**      Modifier:
	**	CDA 03-26-2020 Add SUBSIC, SUBAUDITFREQUENCY,SUBPREMAUDITAPPDATE,SUBPREMAUDITBROKERDATE
	
**		08/16/2021	 Pavan Modem	[EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_DOBROAD] 
**		03/22/2022	 Sonal Pathak	1 new column added to DOBROAD and DOPUB
**		04/03/2023	 Tom Pickrell	Update underwriter code for Jackson Schroeder to avoid duplicate underwriter code with Vault underwriter
**		06/10/2024	 Pratik Agrawal	Added CASE condition for [HQ_Country] field to fetch INSUREDCOUNTRY from EDW_PREPROD.dbo.LOOKUP_SUBMISSION 
**		29/08/2024	 Colin Daley	DE-77 adding number of employees
**		28/11/2024	 Robert Mc Gonigle  SD-312697 Adding Submission fields : SURPLUS_LINES_HOME_STATE, SURPLUS_LINES_ENTITY, SURPLUS_LINES_NPN.
**		20/06/2025	 Vladyslav Kovalov	RPT-11 adding a new field IPO_DESPAC_SPAC_REVERSE_MERGER
**		24/10/2025	 V. Gryniuk		DENG-263 Performance Optimization
	******************************************************************************/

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

		/*--set Source key --*/
        DECLARE @source_key TINYINT;
        SELECT  @source_key = source_key
        FROM    Insight.dbo.sources WITH (NOLOCK)
        WHERE   source_name = 'DRAGON';
        
			DELETE FROM EDW_Staging.dbo.MAP_DRW_POLICY WHERE PolicyCode LIKE 'CLM%'

			MERGE EDW_Staging.dbo.MAP_DRW_POLICY AS Dest
    USING 
        ( 
				SELECT  [PolicyCode] = case when LEN(pol.subid) < 6 then REPLICATE('0',  6 - LEN(pol.subid)) + pol.subid else pol.subid end, 
							[PolicyName] = isnull(left(LS.INSUREDNAME,200), ins.CompanyName), 
							[PolicyEndorsementNumber] = '000', 
							[MasterEndorsementStartDate] = CASE WHEN MONTH(pol.subeffdate) < 10
																THEN '0'
																ELSE ''
														   END
							+ CONVERT(VARCHAR(2),  MONTH(pol.subeffdate)) + '/'
							+ CASE WHEN DAY(pol.subeffdate) < 10 THEN '0'
								   ELSE ''
							  END + CONVERT(VARCHAR(2),  DAY(pol.subeffdate)) + '/'
							+ CONVERT(VARCHAR(4),  YEAR(pol.subeffdate)), 
							[MasterEndorsementEndDate] = CASE WHEN MONTH(pol.subexpdate) < 10
															  THEN '0'
															  ELSE ''
														 END
							+ CONVERT(VARCHAR(2),  MONTH(pol.subexpdate)) + '/'
							+ CASE WHEN DAY(pol.subexpdate) < 10 THEN '0'
								   ELSE ''
							  END + CONVERT(VARCHAR(2),  DAY(pol.subexpdate)) + '/'
							+ CONVERT(VARCHAR(4),  YEAR(pol.subexpdate)), 
							[Kalido_TransactionDateTime] = CASE WHEN MONTH(pol.subeffdate) < 10
																THEN '0'
																ELSE ''
														   END
							+ CONVERT(VARCHAR(2),  MONTH(pol.subeffdate)) + '/'
							+ CASE WHEN DAY(pol.subeffdate) < 10 THEN '0'
								   ELSE ''
							  END + CONVERT(VARCHAR(2),  DAY(pol.subeffdate)) + '/'
							+ CONVERT(VARCHAR(4),  YEAR(pol.subeffdate)), 
							[PolicyReferenceID] = ISNULL(pol.subpolicyno, case when LEN(pol.subid) < 6 then REPLICATE('0', 6 - LEN(pol.subid)) + pol.subid else pol.subid end), 
							[PolicyRenewalOf] = 'NewPolicy', 
							[LastUpdatedDate] = ISNULL(CASE WHEN MONTH(pol.lastupdatedate) < 10
															THEN '0'
															ELSE ''
													   END
													   + CONVERT(VARCHAR(2),  MONTH(pol.lastupdatedate))
													   + '/'
													   + CASE WHEN DAY(pol.lastupdatedate) < 10
															  THEN '0'
															  ELSE ''
														 END
													   + CONVERT(VARCHAR(2),  DAY(pol.lastupdatedate))
													   + '/'
													   + CONVERT(VARCHAR(4),  YEAR(pol.lastupdatedate)), 
													   '01/01/1900'), 
							[AWAC_Percent_Share] = '.0000000', 
							[Commission_Percent] = CASE WHEN pol.subcommrate IS NULL
														THEN '0.0000000'
														WHEN pol.subcommrate = '0'
														THEN '0.0000000'
														WHEN LEN(CONVERT(VARCHAR(20),  CONVERT(FLOAT,  pol.subcommrate)
																 * 100)) = 1
														THEN CONVERT(VARCHAR(20),  CONVERT(FLOAT,  pol.subcommrate)
															 * 100) + '.0000000'
														WHEN LEN(CONVERT(VARCHAR(20),  CONVERT(FLOAT,  pol.subcommrate)
																 * 100)) = 2
														THEN CONVERT(VARCHAR(20),  CONVERT(FLOAT,  pol.subcommrate)
															 * 100) + '.0000000'
														ELSE CONVERT(VARCHAR(20),  CONVERT(FLOAT,  pol.subcommrate)
															 * 100)
															 + REPLICATE('0', 
																  10
																  - LEN(CONVERT(VARCHAR(20),  CONVERT(FLOAT,  pol.subcommrate)
																  * 100)))
												   END, 
							[ReasonCode] = ISNULL(mapreason.awreasoncode,  '-9999'),		
							[CancellationTermsCode] = '-9999', 
							[ProductCode] = ISNULL(UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(productcode, 
																  ' ',  ''),  '/', 
																  ''),  '-',  ''), 
																  '&',  ''),  25)), 
												   '-9999'), 
							[PolicyTermCode] = DATEDIFF(month,  pol.subeffdate, 
														pol.subexpdate), 
							[PolicyFormCode] = CASE WHEN policyform IS NULL
													THEN '-9999'
													ELSE LTRIM(RTRIM('DRPF_'
																  + REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(policyform, 
																  '-',  '_'),  ' ', 
																  ''),  '/',  ''), 
																  '(',  '_'),  ')', 
																  '_')))
											   END, 
							[BranchCode] = isnull(brn.BRANCHCD,'FARMGTN'),
							[PolicyCoverageTypeCode] = policycoveragetypecode, 
							[InwardOutwardCode] = '1',  -- inwards
							[PolicyTypeCode] = ISNULL(lob.ProductGroupCode,'-9999'), 
							[NewRenewalCode] = CASE WHEN pol.subrenewalindicator = 'Y'
													THEN '2'
													ELSE '1'
											   END, 
							[InstallmentFrequencyCode] = '01',  -- single
							[PolicyStatusCode] = ISNULL(stat.AWStatusCode,  '-9999'), 
							[PolicyRecordTypeCode] = CASE WHEN pol.subpolicyno IS NULL
														  THEN '2'
														  ELSE '1'
													 END,  -- 1=policy,  2=quote
							[CountryOfOriginCode] = CAST(ISNULL(ins.domicilecountry,  'USA') AS VARCHAR(5)), 
							[NoOfInstallmentsCode] = '-9999', 
							[Employee_UnderwriterCode] = ISNULL(CASE
																  WHEN LTRIM(RTRIM(pol.subundfirstname))
																  + ' '
																  + LTRIM(RTRIM(pol.subundlastname)) = 'Jeff Anderson'
																  THEN 'JEA'
																  WHEN LTRIM(RTRIM(pol.subundfirstname))
																  + ' '
																  + LTRIM(RTRIM(pol.subundlastname)) = 'Jackson Schroeder'
																  THEN 'JASCER2'
																  WHEN LTRIM(RTRIM(pol.subundfirstname))
																  + ' '
																  + LTRIM(RTRIM(pol.subundlastname)) = 'Doug Markey'
																  THEN 'DOUMAR'
																  WHEN LTRIM(RTRIM(pol.subundfirstname))
																  + ' '
																  + LTRIM(RTRIM(pol.subundlastname)) = 'Margaret Hyland'
																  THEN 'MARHYN'
																  WHEN LTRIM(RTRIM(pol.subundfirstname))
																  + ' '
																  + LTRIM(RTRIM(pol.subundlastname)) = 'Sue Ann Bauer'
																  THEN 'SUABAU'
																  ELSE UPPER(LEFT(LTRIM(RTRIM(pol.subundfirstname)), 
																  2)
																  + LEFT(LTRIM(RTRIM(pol.subundlastname)), 
																  2)
																  + RIGHT(LTRIM(RTRIM(pol.subundlastname)), 
																  2))
																END,  '-9999'), 
							[Employee_UACode] = '-9999', 
							[BrokerContact_BrokerCode] = ISNULL(brkcon.brokercontactcode, 
																'-9999'), 
							[BrokerContact_OrigBrokerCode] = '-9999', 
							[Company_BrokerCode] = ISNULL(brk.companycode,  '-9999'), 
							[Company_InsuredCode] = CASE WHEN carrier_abbrev IS NULL
														 THEN '-9999'
														 ELSE carrier_abbrev
													END, 
							[Company_AssuredCode] = ISNULL(ins.companycode, '-9999'), 
							[Company_ReAssuredCode] = '-9999', 
							[Company_RSCBrokerCode] = '-9999', 
							[Company_OriginatingBrokerCode] = '-9999', 
							[CompanyCaptiveCode] = '-9999', 
							[LOBCode] = NULL,  ---- seee LineOfBusinessCode below
							[PolicyInceptionDate] = CASE WHEN MONTH(pol.subeffdate) < 10
														 THEN '0'
														 ELSE ''
													END
							+ CONVERT(VARCHAR(2),  MONTH(pol.subeffdate)) + '/'
							+ CASE WHEN DAY(pol.subeffdate) < 10 THEN '0'
								   ELSE ''
							  END + CONVERT(VARCHAR(2),  DAY(pol.subeffdate)) + '/'
							+ CONVERT(VARCHAR(4),  YEAR(pol.subeffdate)), 
							[PolicyExpiryDate] = CASE WHEN MONTH(pol.subexpdate) < 10
													  THEN '0'
													  ELSE ''
												 END
							+ CONVERT(VARCHAR(2),  MONTH(pol.subexpdate)) + '/'
							+ CASE WHEN DAY(pol.subexpdate) < 10 THEN '0'
								   ELSE ''
							  END + CONVERT(VARCHAR(2),  DAY(pol.subexpdate)) + '/'
							+ CONVERT(VARCHAR(4),  YEAR(pol.subexpdate)), 
							[PolicyWrittenDate] = ISNULL(CASE WHEN MONTH(subbounddate) < 10
															  THEN '0'
															  ELSE ''
														 END
														 + CONVERT(VARCHAR(2),  MONTH(subbounddate))
														 + '/'
														 + CASE WHEN DAY(subbounddate) < 10
																THEN '0'
																ELSE ''
														   END
														 + CONVERT(VARCHAR(2),  DAY(subbounddate))
														 + '/'
														 + CONVERT(VARCHAR(4),  YEAR(subbounddate)), 
														 '01/01/1900'), 
							[UnderwritingYear] = YEAR(pol.subeffdate), 
							[PolicyInternalStatusCode] = '1',  -- current
							[PLCY_RENEW_BUS_CD] = pol.subrenewalindicator, 
							[PLCY_ASSMD_DIRECT_CD] = CASE WHEN pol.SUBREINSURANCEONLY = 'Y'
														  THEN 'A'
														  ELSE 'D'
													 END,  -- direct (if sub_reinsusrnace = Y then assumed else direct)
				-- [DEPT_CD] revised by Tom Q on 2009-10-19 to add GC and prop
							[DEPT_CD] = CASE WHEN SUBAWPRODUCTLINE = 'P1'
											 THEN 'P1'
											 ELSE SUBAWLOBCODE
										END, 
							[SKELETON_CD] = '0',  -- not skeleton
							[AUTH_CD] = CASE WHEN pol.subpolicyno IS NULL THEN '2'
											 ELSE '1'
										END,  -- 1=auth(policy),  2=unauth(quote), 
							[DateRecieved] = CASE WHEN MONTH(pol.subenterdate) < 10
												  THEN '0'
												  ELSE ''
											 END
							+ CONVERT(VARCHAR(2),  MONTH(pol.subenterdate)) + '/'
							+ CASE WHEN DAY(pol.subenterdate) < 10 THEN '0'
								   ELSE ''
							  END + CONVERT(VARCHAR(2),  DAY(pol.subenterdate)) + '/'
							+ CONVERT(VARCHAR(4),  YEAR(pol.subenterdate)), 
							[BoundDate] = ISNULL(CASE WHEN MONTH(subbounddate) < 10
													  THEN '0'
													  ELSE ''
												 END
												 + CONVERT(VARCHAR(2),  MONTH(subbounddate))
												 + '/'
												 + CASE WHEN DAY(subbounddate) < 10
														THEN '0'
														ELSE ''
												   END
												 + CONVERT(VARCHAR(2),  DAY(subbounddate))
												 + '/'
												 + CONVERT(VARCHAR(4),  YEAR(subbounddate)), 
												 '01/01/1900'), 
							[DateQuoted] = CASE WHEN MONTH(pol.subenterdate) < 10
												THEN '0'
												ELSE ''
										   END
							+ CONVERT(VARCHAR(2),  MONTH(pol.subenterdate)) + '/'
							+ CASE WHEN DAY(pol.subenterdate) < 10 THEN '0'
								   ELSE ''
							  END + CONVERT(VARCHAR(2),  DAY(pol.subenterdate)) + '/'
							+ CONVERT(VARCHAR(4),  YEAR(pol.subenterdate)), 
							[PendingLitDate] = '01/01/1900', 
							[LineOfBusinessCode] = ISNULL(lob.LOB_CD,  '-9999'),  -- check
							[PUCCode] = ISNULL(pol.PUC_CODE,  '-9999'), 
							[SectionCode] = ISNULL(lob.sectioncode,  '-9999'), 
							[FET_Percent] = NULL, 
							[Other_Percent] = NULL, 
							[Tax_Percent] = NULL, 
							[Comm_Percent] = CASE WHEN pol.subcommrate IS NULL
												  THEN '0.0000000'
												  WHEN pol.subcommrate = '0'
												  THEN '0.0000000'
												  WHEN LEN(CONVERT(VARCHAR(20),  CONVERT(FLOAT,  pol.subcommrate)
														   * 100)) = 2
												  THEN CONVERT(VARCHAR(20),  CONVERT(FLOAT,  pol.subcommrate)
													   * 100) + '.0000000'
												  ELSE CONVERT(VARCHAR(20),  CONVERT(FLOAT,  pol.subcommrate)
													   * 100) + REPLICATE('0', 
																  10
																  - LEN(CONVERT(VARCHAR(20),  CONVERT(FLOAT,  pol.subcommrate)
																  * 100)))
											 END, 
							[RSC_Comm_Percent] = NULL, 
							[RI_Override_Percent] = NULL, 
							[IPT_Tax_Flat_Amount] = NULL, 
							[HQ_State] = case when LS.INSUREDSTATE is null then ISNULL(ins.DomicileState,  '-9999') else
							                         case LS.INSUREDSTATE
													   when 'England' then 'UKENG'
                                                       when 'Scotland' then 'UKSCO'
                                                       when 'Guernsey' then 'UKGU'
                                                       when 'Isle of Man' then 'UKIM'
                                                       when 'Isle of Wight' then 'UKIW'
                                                       when 'Jersey' then 'UKJE'
                                                       when 'Northern Ireland' then 'UKNI'
                                                       when 'Wales' then 'UKWA'
                                                       when 'QC' then 'QB'
                                                       else  LS.INSUREDSTATE collate database_default END END , 
							[HQ_Country] = CASE WHEN LS.INSUREDCOUNTRY IS NULL THEN CAST(ISNULL(ins.domicilecountry,  'USA') AS VARCHAR(5)) ELSE 
                                                     CASE LS.INSUREDCOUNTRY 
														when 'United States' then 'USA'
														when 'Canada' then 'CANAD'
														when 'United Kingdom' then 'UK'
														when 'Bermuda' then 'BERMU'
														when 'Switzerland' then 'SWITZ'
														when 'Italy' then 'ITALY'
														when 'Colombia' then 'COLOM'
														when 'France' then 'FRANC'
														when 'Germany' then 'GERMA'
														when 'Gibraltar' then 'GIBRA'
														when 'Hong Kong' then 'HKONG'
														when 'Ireland' then 'IRE'
														when 'Luxembourg' then 'LUXEM'
														when 'Malta' then 'MALTA'
														when 'Mexico' then 'MEXIC'
														when 'Spain' then 'SPAIN'
														else 'USA' END END, 
							[HQ_Region] = CASE WHEN LS.INSUREDCOUNTRY IS NULL THEN ISNULL(ins.domicileregion,  'NAMER') else
                                                     CASE LS.INSUREDCOUNTRY 
                                                        when 'United States' then 'NAMER'
                                                        when 'Canada' then 'NAMER'
                                                        when 'United Kingdom' then 'EUROP'
													    when 'Bermuda' then 'CARIB'
                                                        when 'Switzerland' then 'EUROP'
                                                        when 'Italy' then 'EUROP'
														when 'Colombia' then 'SAMER'
                                                        when 'France' then 'EUROP'
                                                        when 'Germany' then 'EUROP'
                                                        when 'Gibraltar' then 'EUROP'
														when 'Hong Kong' then 'ASIA'
                                                        when 'Ireland' then 'EUROP'
                                                        when 'Luxembourg' then 'EUROP'
                                                        when 'Malta' then 'EUROP'
                                                        when 'Mexico' then 'CAMER'
                                                        when 'Spain' then 'EUROP'
                                                        else 'NAMER' END END, 
							[LossAdjusterCode] = '-9999', 
							[AdmittedFlag] = CASE pol.subadmitted
											   WHEN 'Yes' THEN 'Y'
											   WHEN 'No' THEN 'N'
											   ELSE 'Uncoded'
											 END, 
							[ICP] = CASE WHEN CONVERT(DATETIME,  pol.subeffdate) >= '10/20/2008'
										 THEN '0.7'
										 ELSE '0'
									END, 
							[ICP_FLAG] = CASE WHEN CONVERT(DATETIME,  pol.subeffdate) >= '01/01/2008'
											  THEN 'Gross'
											  ELSE 'Net'
										 END, 
							[USBusType] = CASE WHEN subawt2code = 'Runoff'THEN subawt2code
											   WHEN pol.subbusinesstype = 'B' THEN 'Brokerage'
											   WHEN pol.subbusinesstype = 'S' THEN 'Specialty'
											   WHEN pol.subbusinesstype = 'I' THEN 'International'
											   ELSE 'Uncoded'
										  END, 
							[USBusTypeFlag] = CASE WHEN subawt2code = 'Runoff'
												   THEN 'X'
												   WHEN pol.subbusinesstype IN ( 'B', 'S','I' )
												   THEN pol.subbusinesstype
												   ELSE '-9999'
											  END, 
							[CountType] = NULL, 
							[CountAmount] = NULL, 
							[ADRLevel] = NULL, 
							[PGM_RevenuePerPolicy] = NULL, 
							[PGM_PrimaryClass] = NULL, 
							[PGM_SecondaryClass] = NULL, 
							[PolicySource] = 'DRAGON', 
							[PolicySubProduct] = subawt2code, 
							[DRPrimaryExcess] = ISNULL(pol.subprimaryExcess,  'Uncoded'), 
							[DRPublicFlag] = ISNULL(pol.subpublic,  'Uncoded'), 
							[DRReinsuranceOnly] = ISNULL(pol.SUBREINSURANCEONLY,  'Uncoded'), 
							[DRSubDefenseIVO] = ISNULL(pol.SubDefenseIVO,  'Uncoded'), 
							[DRSource] = ISNULL(pol.source,  'Uncoded'), 
							[DRSubprogram] = ISNULL(pol.subprogram,  'Uncoded'), 
							[DRTypeOfOrg] = ISNULL(pol.type_of_org,  'Uncoded'), 
							[DRTypeOfOrgID] = ISNULL(pol.type_of_org_id,  '-9999'), 
							[DRSideADIC] = ISNULL(pol.a_side_dic,  'Uncoded'), 
							[DRASPN] = ISNULL(pol.aspn,  'Uncoded'), 
							[DRCoreCraft] = ISNULL(pol.subcorecraft,  'Uncoded'), 
							[DRGoalGroup] = ISNULL(subgoalgroup,  'Uncoded'), 
							[DRPlanGroup] = ISNULL(subplangroup,  'Uncoded'), 
							[DRLineOfBusiness] = ISNULL(sublineofbusiness,  'Uncoded'), 
							[DRLeadGroup] = ISNULL(subleadgroup,  'Uncoded'), 
							[DRStatusComments] = LEFT(pol.substatuscomments,  200), 
							[DRSubmissionID] = case when LEN(pol.subid) < 6 then REPLICATE('0',  6 - LEN(pol.subid)) + pol.subid else pol.subid end, 
							PGM_ProgramManager = CASE WHEN subawt2code = 'Programs' THEN pol.SubProgram ELSE NULL END, 
							[DRPolicyNumber] = ISNULL(pol.subpolicyno, case when LEN(pol.subid) < 6 then REPLICATE('0',  6 - LEN(pol.subid)) + pol.subid else pol.subid end), 
							DRSUBAWPRODUCTLINE = ISNULL(SUBAWPRODUCTLINE,  'Uncoded'), 
							GENIUSEXPIRINGPOLICYNUM = GENIUSEXPIRINGPOLICYNUM, 
							POLICY_HAS_SUBJECTIVITIES = pol.POLICY_HAS_SUBJECTIVITIES, 
							SUBMARKETCAP = pol.SUBMARKETCAP, 
							SUBTOTALASSETS = pol.SUBTOTALASSETS, 
							SUBTOTALREVENUE = pol.SUBTOTALREVENUE, 
							SUBNYFTZCLASS = pol.SUBNYFTZCLASS, 
							SUBNYFTZCODE = pol.SUBNYFTZCODE, 
							SURPLUS_LINES_CONTACT_NAME = pol.SURPLUS_LINES_CONTACT_NAME, 
							SURPLUS_LINES_AGENCY_NAME = pol.SURPLUS_LINES_AGENCY_NAME, 
							SURPLUS_LINES_ADDRESS_1 = pol.SURPLUS_LINES_ADDRESS_1, 
							SURPLUS_LINES_ADDRESS_2 = pol.SURPLUS_LINES_ADDRESS_2, 
							SURPLUS_LINES_CITY = pol.SURPLUS_LINES_CITY, 
							SURPLUS_LINES_STATE = pol.SURPLUS_LINES_STATE, 
							SURPLUS_LINES_ZIP_CODE = pol.SURPLUS_LINES_ZIP_CODE, 
							SURPLUS_LINES_LICENSE_NUMBER = pol.SURPLUS_LINES_LICENSE_NUMBER, 
							SURPLUS_LINES_NJ_TRX_NUMBER = pol.SURPLUS_LINES_NJ_TRX_NUMBER, 
							SURPLUS_LINES_NH_EMP_ID_NUMBER = pol.SURPLUS_LINES_NH_EMP_ID_NUMBER, 
							SUBTREATYALLOC = pol.SUBTREATYALLOC, 
							CONSTRUCTION = CONSTRUCTION, 
							SUBPREMOPSATTACH = SUBPREMOPSATTACH, 
							SUBPREMOPSPRIMARYLIMIT = SUBPREMOPSPRIMARYLIMIT, 
							SUBPRODUCTSATTACH = SUBPRODUCTSATTACH, 
							SUBPRODUCTSPRIMARYLIMIT = SUBPRODUCTSPRIMARYLIMIT, 
							SUBAUTOATTACH = SUBAUTOATTACH, 
							SUBAUTOPRIMARYLIMIT = SUBAUTOPRIMARYLIMIT, 
							SUBPOLLUTIONATTACH = SUBPOLLUTIONATTACH, 
							SUBPOLLUTIONPRIMARYLIMIT = SUBPOLLUTIONPRIMARYLIMIT, 
							SUBLIMIT37 = SUBLIMIT37, 
							SUBLIMIT38 = SUBLIMIT38, 
							SUBLIMIT39 = SUBLIMIT39, 
							SUBLIMIT40 = SUBLIMIT40, 
							SUBLIMIT41 = SUBLIMIT41, 
							SUBLIMIT42 = SUBLIMIT42, 
							SUBLIMIT43 = SUBLIMIT43, 
							SUBLIMIT44 = SUBLIMIT44, 
							SUBDED18 = SUBDED18, 
							SUBDED19 = SUBDED19, 
							SUBDED20 = SUBDED20, 
							FACULTATIVE_REINSURANCE = pol.FACULTATIVE_REINSURANCE, 
							FACULTATIVE_REINSURANCE2 = pol.FACULTATIVE_REINSURANCE2, 
							SUBPRODUCTIONSEGMENTID = pol.SUBPRODUCTIONSEGMENTID, 
							SUBPRODUCTIONSEGMENTDESC = SUBPRODUCTIONSEGMENTDESC, 
							[REINSDESIGNATIONCODE1] = [REINSDESIGNATIONCODE1], 
							[REINSDESIGNATIONCODE2] = [REINSDESIGNATIONCODE2], 
							[SUBLIMIT1] = pol.[SUBLIMIT1], 
							[SUBLIMIT2] = pol.[SUBLIMIT2], 
							[SUBLIMIT3] = pol.[SUBLIMIT3], 
							[SUBLIMIT4] = pol.[SUBLIMIT4], 
							[SUBLIMIT5] = pol.[SUBLIMIT5], 
							[SUBLIMIT6] = pol.[SUBLIMIT6], 
							[SUBLIMIT7] = pol.[SUBLIMIT7], 
							[SUBLIMIT8] = pol.[SUBLIMIT8], 
							[SUBLIMIT9] = pol.[SUBLIMIT9], 
							[SUBLIMIT10] = pol.[SUBLIMIT10], 
							[SUBLIMIT11] = pol.[SUBLIMIT11], 
							[SUBLIMIT12] = pol.[SUBLIMIT12], 
							[SUBLIMIT13] = pol.[SUBLIMIT13], 
							[SUBLIMIT14] = pol.[SUBLIMIT14], 
							[SUBLIMIT15] = pol.[SUBLIMIT15], 
							[SUBLIMIT16] = pol.[SUBLIMIT16], 
							[SUBLIMIT17] = pol.[SUBLIMIT17], 
							[SUBLIMIT18] = pol.[SUBLIMIT18], 
							[SUBLIMIT19] = pol.[SUBLIMIT19], 
							[SUBLIMIT20] = pol.[SUBLIMIT20], 
							[SUBLIMIT21] = pol.[SUBLIMIT21], 
							[SUBLIMIT22] = pol.[SUBLIMIT22], 
							[SUBLIMIT23] = pol.[SUBLIMIT23], 
							[SUBLIMIT24] = pol.[SUBLIMIT24], 
							[SUBLIMIT25] = pol.[SUBLIMIT25], 
							[SUBLIMIT26] = pol.[SUBLIMIT26], 
							[SUBLIMIT27] = pol.[SUBLIMIT27], 
							[SUBLIMIT28] = pol.[SUBLIMIT28], 
							[SUBLIMIT29] = pol.[SUBLIMIT29], 
							[SUBLIMIT30] = pol.[SUBLIMIT30], 
							[SUBLIMIT31] = pol.[SUBLIMIT31], 
							[SUBLIMIT32] = pol.[SUBLIMIT32], 
							[SUBLIMIT33] = pol.[SUBLIMIT33], 
							[SUBLIMIT34] = pol.[SUBLIMIT34], 
							[SUBLIMIT35] = pol.[SUBLIMIT35], 
							[SUBLIMIT36] = pol.[SUBLIMIT36], 
							[SUBDED1] = pol.[SUBDED1], 
							[SUBDED2] = pol.[SUBDED2], 
							[SUBDED3] = pol.[SUBDED3], 
							[SUBDED4] = pol.[SUBDED4], 
							[SUBDED5] = pol.[SUBDED5], 
							[SUBDED6] = pol.[SUBDED6], 
							[SUBDED7] = pol.[SUBDED7], 
							[SUBDED8] = pol.[SUBDED8], 
							[SUBDED9] = pol.[SUBDED9], 
							[SUBDED10] = pol.[SUBDED10], 
							[SUBDED11] = pol.[SUBDED11], 
							[SUBDED12] = pol.[SUBDED12], 
							[SUBDED13] = pol.[SUBDED13], 
							[SUBDED14] = pol.[SUBDED14], 
							[SUBDED15] = pol.[SUBDED15], 
							[SUBDED16] = pol.[SUBDED16], 
							[SUBDED17] = pol.[SUBDED17], 
							[MIN_QUOTED_PREMIUM] = [MIN_QUOTED_PREMIUM], 
							pol.PROOF_ISSUANCE_DATE, 
							ISSUANCE_DATE, 
							pol.MIDTERM_ISSUANCE_DATE, 
							pol.ISSUE_COMMENT, 
							pol.SUBJECTIVITY_ALL_COMPLETE, 
							pol.EMAIL_DATE_BROKER, 
							pol.NOTES_DUE_DATE, 
							pol.NOTES_COMPLETED_SENT_DATE, 
							pol.ACCOUNTCOORDINATOR, 
							pol.SUBJECTIVITIES_FOLLOWUP_DATE, 
							pol.SUBENROLLEESNO, 
							EXP_DATE_GEN_WARRANTIES, 
							pol.SHARP_ACCOUNT, 
							pol.SUBQUOTASHARE, 
							pol.SUBLAYERPCT, 
							pol.AUDITABLE_POLICY, 
							pol.RPG_ACCOUNT, 
							ORIGINAL_CURRENCY_CODE, 
							EXCHANGE_RATE, 
							NEW_BUSINESS_RUNOFF, 
							pol.SUBCANCELLATIONDATE, 
							CATEGORY_ONTARIO, 
							INDUSTRY_CLASS_ONTARIO, 
							INDUSTRY_CLASS_CODE_ONTARIO, 
							INDUSTRY_STD_EXP_TYPE_ONTARIO, 
							EXPOSURE_UNITS_ONTARIO, 
							pol.STACKED,  
							pol.STACKED_OVER_SUBID,  
							MIN_EARN,  
							MIN_EARN_PCT, 
							HAZARDGROUP,   
							INDUSTRYCLASS, 
							pol.EARN_FULLY_AT_INCEPTION
						 , [SUBLIMIT45]
						 , [SUBLIMIT46]
						 , [SUBLIMIT47]
						 , [SUBLIMIT48]
						 , [SUBLIMIT49]
						 , [SUBLIMIT50]
						 , [SUBLIMIT51]
						 , [SUBLIMIT52]
						 , [SUBLIMIT53]
						 , [SUBLIMIT54]
						 , [SUBLIMIT55]
						 , [SUBLIMIT56]
						 , [SUBLIMIT57]
						 , [SUBLIMIT58]
						 , [SUBLIMIT59]
						 , [SUBLIMIT60]
						 , [SUBLIMIT61]
						 , [SUBLIMIT62]
						 , [SUBLIMIT63]
						 , [SUBLIMIT64]
						 , [SUBLIMIT65]
						 , [SUBLIMIT66]
						 , [SUBLIMIT67]
						 , [SUBLIMIT68]
						 , [SUBLIMIT69]
						 , [SUBLIMIT70]
						 , [SUBLIMIT71]
						 , [SUBLIMIT72]
						 , [SUBLIMIT73]
						 , [SUBLIMIT74]
						 , [SUBLIMIT75]
						 , [SUBLIMIT76]
						 , [SUBLIMIT77]
						 , [SUBLIMIT78]
						 , [SUBLIMIT79]
						 , [SUBLIMIT80]
						 , [SUBLIMIT81]
						 , [SUBLIMIT82]
						 , [SUBLIMIT83]
						 , [SUBLIMIT84]
						 , [SUBLIMIT85]
						 , [SUBLIMIT86]
						 , [SUBLIMIT87]
						 , [SUBLIMIT88]
						 , [SUBLIMIT89]
						 , [SUBDED21]
						 , [SUBDED22]
						 , [SUBDED23]
						 , [SUBDED24]
						 , [SUBDED25]
						 , [SUBDED26]
						 , [SUBDED27]
						 , [SUBDED28]
						 , [SUBDED29]
						 , [SUBDED30]
						 , [SUBDED31]
						 , [SUBDED32]
						 , [SUBDED33]
						 , [SUBDED34]
						 , [SUBDED35]
						 , [SUBDED36]
						 , [SUBDED37]
						 , [SUBDED38]
						 , [SUBDED39]
						 , [SUBDED40]
						 , [SUBDED41]
						 , [SUBDED42]
						 , [SUBDED43]
						 , [SUBDED44]
						 , [SUBDED45]
						 , [SUBDED46]
						 , [SUBDED47]
						 , [SUBDED48]
						 , pol.NON_RENEWABLE_INDICATOR
						 , STOP_LOSS_INDICATOR 
						 , pol.CEDENT_CARRIER 
						 , pol.SUBCREATEDBY		
						 , DR_PLCY_NBR = pol.subpolicyno
						 , pol.DR_SUBRETRODATE	
						 , pol.SUBPRIORPOLICYNO	
						 , pol.CANCELLATION_METHOD
						 , pol.WORKPLACE_HOTLINE
						 , pol.FULL_SRVC_OR_CONTENT_ONLY	 
						 , pol.ACC_NAME
						 , pol.ACC_REGION
						 , pol.ACC_BRANCH_OFFICE
						 , pol.ACC_UNDERWRITER
						 , pol.ACC_STATUS
						 , pol.ACC_ULTIMATE_DISPOSITION
						 , [SUBDED49]
						 , [SUBDED50]
						 , [SUBDED51]
						 , [SUBDED52]
						 , [SUBDED53]
						 , [SUBDED54]
						 , [SUBDED55]
						 , [SUBDED56]
						 , [SUBDED57]
						 , [SUBDED58]
						 , [SUBDED59]
						 , [SUBDED60]
						, pol.TRIA_ACCEPTED						
						, pol.SUBSIC
						, pol.[SUBAUDITFREQUENCY] 
						, pol.[SUBPREMAUDITAPPDATE]
						, pol.[SUBPREMAUDITBROKERDATE]

					FROM    SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC pol
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_BROKER brk ON 'DRP' + pol.subprodid = brk.companycode
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_ASSURED ins ON 'DRA' + pol.subaccid = ins.companycode
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_BROKERCONTACT brkcon ON 'DRC' + pol.subprodconid = brkcon.brokercontactcode
							LEFT OUTER JOIN DM_DATASTANDARD.dragon.Branch brn ON brn.branchname = pol.branchdesc
							LEFT OUTER JOIN DM_DATASTANDARD.dragon.MAP_LOB_DRAGON lob ON lob.LOB_CD = pol.subedwlob
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_PolicyStatus stat ON stat.substatus = pol.substatus
							LEFT OUTER JOIN edw_staging.dbo.MAP_DRW_ReasonCodes mapreason ON mapreason.subreason = pol.substatusreason 
							LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_SUBMISSION LS ON LS.SUBID = pol.SUBID
						
					where pol.SUBID IN (SELECT DISTINCT SUBID FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)
	) as SRC
	ON DEST.DRSubmissionID = SRC.DRSubmissionID
    WHEN MATCHED 
        THEN UPDATE
          SET  		 
				PolicyCode = SRC.PolicyCode, 
				PolicyName = SRC.PolicyName, 
				PolicyEndorsementNumber = SRC.PolicyEndorsementNumber, 
				MasterEndorsementStartDate = SRC.MasterEndorsementStartDate, 
				MasterEndorsementEndDate = SRC.MasterEndorsementEndDate, 
				Kalido_TransactionDateTime = SRC.Kalido_TransactionDateTime, 
				PolicyReferenceID = SRC.PolicyReferenceID, 
				PolicyRenewalOf = SRC.PolicyRenewalOf, 
				LastUpdatedDate = SRC.LastUpdatedDate, 
				AWAC_Percent_Share = SRC.AWAC_Percent_Share, 
				Commission_Percent = SRC.Commission_Percent, 
				ReasonCode = SRC.ReasonCode, 
				CancellationTermsCode = SRC.CancellationTermsCode, 
				ProductCode = SRC.ProductCode, 
				PolicyTermCode = SRC.PolicyTermCode, 
				PolicyFormCode = SRC.PolicyFormCode, 
				BranchCode = SRC.BranchCode, 
				PolicyCoverageTypeCode = SRC.PolicyCoverageTypeCode, 
				InwardOutwardCode = SRC.InwardOutwardCode, 
				PolicyTypeCode = SRC.PolicyTypeCode, 
				NewRenewalCode = SRC.NewRenewalCode, 
				InstallmentFrequencyCode = SRC.InstallmentFrequencyCode, 
				PolicyStatusCode = SRC.PolicyStatusCode, 
				PolicyRecordTypeCode = SRC.PolicyRecordTypeCode, 
				CountryOfOriginCode = SRC.CountryOfOriginCode, 
				NoOfInstallmentsCode = SRC.NoOfInstallmentsCode, 
				Employee_UnderwriterCode = SRC.Employee_UnderwriterCode, 
				Employee_UACode = SRC.Employee_UACode, 
				BrokerContact_BrokerCode = SRC.BrokerContact_BrokerCode, 
				BrokerContact_OrigBrokerCode = SRC.BrokerContact_OrigBrokerCode, 
				Company_BrokerCode = SRC.Company_BrokerCode, 
				Company_InsuredCode = SRC.Company_InsuredCode, 
				Company_AssuredCode = SRC.Company_AssuredCode, 
				Company_ReAssuredCode = SRC.Company_ReAssuredCode, 
				Company_RSCBrokerCode = SRC.Company_RSCBrokerCode, 
				Company_OriginatingBrokerCode = SRC.Company_OriginatingBrokerCode, 
				CompanyCaptiveCode = SRC.CompanyCaptiveCode, 
				LOBCode = SRC.LOBCode, 
				PolicyInceptionDate = SRC.PolicyInceptionDate, 
				PolicyExpiryDate = SRC.PolicyExpiryDate, 
				PolicyWrittenDate = SRC.PolicyWrittenDate, 
				UnderwritingYear = SRC.UnderwritingYear, 
				PolicyInternalStatusCode = SRC.PolicyInternalStatusCode, 
				PLCY_RENEW_BUS_CD = SRC.PLCY_RENEW_BUS_CD, 
				PLCY_ASSMD_DIRECT_CD = SRC.PLCY_ASSMD_DIRECT_CD, 
				DEPT_CD = SRC.DEPT_CD, 
				SKELETON_CD = SRC.SKELETON_CD, 
				AUTH_CD = SRC.AUTH_CD, 
				DateRecieved = SRC.DateRecieved, 
				BoundDate = SRC.BoundDate, 
				DateQuoted = SRC.DateQuoted, 
				PendingLitDate = SRC.PendingLitDate, 
				LineOfBusinessCode = SRC.LineOfBusinessCode, 
				PUCCode = SRC.PUCCode, 
				SectionCode = SRC.SectionCode, 
				FET_Percent = SRC.FET_Percent, 
				Other_Percent = SRC.Other_Percent, 
				Tax_Percent = SRC.Tax_Percent, 
				Comm_Percent = SRC.Comm_Percent, 
				RSC_Comm_Percent = SRC.RSC_Comm_Percent, 
				RI_Override_Percent = SRC.RI_Override_Percent, 
				IPT_Tax_Flat_Amount = SRC.IPT_Tax_Flat_Amount, 
				HQ_State = SRC.HQ_State, 
				HQ_Country = SRC.HQ_Country, 
				HQ_Region = SRC.HQ_Region, 
				LossAdjusterCode = SRC.LossAdjusterCode, 
				AdmittedFlag = SRC.AdmittedFlag, 
				ICP = SRC.ICP, 
				ICP_FLAG = SRC.ICP_FLAG, 
				USBusType = SRC.USBusType, 
				USBusTypeFlag = SRC.USBusTypeFlag, 
				CountType = SRC.CountType, 
				CountAmount = SRC.CountAmount, 
				ADRLevel = SRC.ADRLevel, 
				PGM_RevenuePerPolicy = SRC.PGM_RevenuePerPolicy, 
				PGM_PrimaryClass = SRC.PGM_PrimaryClass, 
				PGM_SecondaryClass = SRC.PGM_SecondaryClass, 
				PolicySource = SRC.PolicySource, 
				PolicySubProduct = SRC.PolicySubProduct, 
				DRPrimaryExcess = SRC.DRPrimaryExcess, 
				DRPublicFlag = SRC.DRPublicFlag, 
				DRReinsuranceOnly = SRC.DRReinsuranceOnly, 
				DRSubDefenseIVO = SRC.DRSubDefenseIVO, 
				DRSource = SRC.DRSource, 
				DRSubprogram = SRC.DRSubprogram, 
				DRTypeOfOrg = SRC.DRTypeOfOrg, 
				DRTypeOfOrgID = SRC.DRTypeOfOrgID, 
				DRSideADIC = SRC.DRSideADIC, 
				DRASPN = SRC.DRASPN, 
				DRCoreCraft = SRC.DRCoreCraft, 
				DRGoalGroup = SRC.DRGoalGroup, 
				DRPlanGroup = SRC.DRPlanGroup, 
				DRLineOfBusiness = SRC.DRLineOfBusiness, 
				DRLeadGroup = SRC.DRLeadGroup, 
				DRStatusComments = SRC.DRStatusComments, 
				DRSubmissionID = SRC.DRSubmissionID, 
				PGM_ProgramManager = SRC.PGM_ProgramManager, 
				DRPolicyNumber = SRC.DRPolicyNumber, 
				DRSUBAWPRODUCTLINE = SRC.DRSUBAWPRODUCTLINE, 
				GENIUSEXPIRINGPOLICYNUM = SRC.GENIUSEXPIRINGPOLICYNUM, 
				POLICY_HAS_SUBJECTIVITIES = SRC.POLICY_HAS_SUBJECTIVITIES, 
				SUBMARKETCAP = SRC.SUBMARKETCAP, 
				SUBTOTALASSETS = SRC.SUBTOTALASSETS, 
				SUBTOTALREVENUE = SRC.SUBTOTALREVENUE, 
				SUBNYFTZCLASS = SRC.SUBNYFTZCLASS, 
				SUBNYFTZCODE = SRC.SUBNYFTZCODE, 
				SURPLUS_LINES_CONTACT_NAME = SRC.SURPLUS_LINES_CONTACT_NAME, 
				SURPLUS_LINES_AGENCY_NAME = SRC.SURPLUS_LINES_AGENCY_NAME, 
				SURPLUS_LINES_ADDRESS_1 = SRC.SURPLUS_LINES_ADDRESS_1, 
				SURPLUS_LINES_ADDRESS_2 = SRC.SURPLUS_LINES_ADDRESS_2, 
				SURPLUS_LINES_CITY = SRC.SURPLUS_LINES_CITY, 
				SURPLUS_LINES_STATE = SRC.SURPLUS_LINES_STATE, 
				SURPLUS_LINES_ZIP_CODE = SRC.SURPLUS_LINES_ZIP_CODE, 
				SURPLUS_LINES_LICENSE_NUMBER = SRC.SURPLUS_LINES_LICENSE_NUMBER, 
				SURPLUS_LINES_NJ_TRX_NUMBER = SRC.SURPLUS_LINES_NJ_TRX_NUMBER, 
				SURPLUS_LINES_NH_EMP_ID_NUMBER = SRC.SURPLUS_LINES_NH_EMP_ID_NUMBER, 
				SUBTREATYALLOC = SRC.SUBTREATYALLOC, 
				CONSTRUCTION = SRC.CONSTRUCTION, 
				SUBPREMOPSATTACH = SRC.SUBPREMOPSATTACH, 
				SUBPREMOPSPRIMARYLIMIT = SRC.SUBPREMOPSPRIMARYLIMIT, 
				SUBPRODUCTSATTACH = SRC.SUBPRODUCTSATTACH, 
				SUBPRODUCTSPRIMARYLIMIT = SRC.SUBPRODUCTSPRIMARYLIMIT, 
				SUBAUTOATTACH = SRC.SUBAUTOATTACH, 
				SUBAUTOPRIMARYLIMIT = SRC.SUBAUTOPRIMARYLIMIT, 
				SUBPOLLUTIONATTACH = SRC.SUBPOLLUTIONATTACH, 
				SUBPOLLUTIONPRIMARYLIMIT = SRC.SUBPOLLUTIONPRIMARYLIMIT, 
				SUBLIMIT37 = SRC.SUBLIMIT37, 
				SUBLIMIT38 = SRC.SUBLIMIT38, 
				SUBLIMIT39 = SRC.SUBLIMIT39, 
				SUBLIMIT40 = SRC.SUBLIMIT40, 
				SUBLIMIT41 = SRC.SUBLIMIT41, 
				SUBLIMIT42 = SRC.SUBLIMIT42, 
				SUBLIMIT43 = SRC.SUBLIMIT43, 
				SUBLIMIT44 = SRC.SUBLIMIT44, 
				SUBDED18 = SRC.SUBDED18, 
				SUBDED19 = SRC.SUBDED19, 
				SUBDED20 = SRC.SUBDED20, 
				FACULTATIVE_REINSURANCE = SRC.FACULTATIVE_REINSURANCE, 
				FACULTATIVE_REINSURANCE2 = SRC.FACULTATIVE_REINSURANCE2, 
				SUBPRODUCTIONSEGMENTID = SRC.SUBPRODUCTIONSEGMENTID, 
				SUBPRODUCTIONSEGMENTDESC = SRC.SUBPRODUCTIONSEGMENTDESC, 
				REINSDESIGNATIONCODE1 = SRC.REINSDESIGNATIONCODE1, 
				REINSDESIGNATIONCODE2 = SRC.REINSDESIGNATIONCODE2, 
				SUBLIMIT1 = SRC.SUBLIMIT1, 
				SUBLIMIT2 = SRC.SUBLIMIT2, 
				SUBLIMIT3 = SRC.SUBLIMIT3, 
				SUBLIMIT4 = SRC.SUBLIMIT4, 
				SUBLIMIT5 = SRC.SUBLIMIT5, 
				SUBLIMIT6 = SRC.SUBLIMIT6, 
				SUBLIMIT7 = SRC.SUBLIMIT7, 
				SUBLIMIT8 = SRC.SUBLIMIT8, 
				SUBLIMIT9 = SRC.SUBLIMIT9, 
				SUBLIMIT10 = SRC.SUBLIMIT10, 
				SUBLIMIT11 = SRC.SUBLIMIT11, 
				SUBLIMIT12 = SRC.SUBLIMIT12, 
				SUBLIMIT13 = SRC.SUBLIMIT13, 
				SUBLIMIT14 = SRC.SUBLIMIT14, 
				SUBLIMIT15 = SRC.SUBLIMIT15, 
				SUBLIMIT16 = SRC.SUBLIMIT16, 
				SUBLIMIT17 = SRC.SUBLIMIT17, 
				SUBLIMIT18 = SRC.SUBLIMIT18, 
				SUBLIMIT19 = SRC.SUBLIMIT19, 
				SUBLIMIT20 = SRC.SUBLIMIT20, 
				SUBLIMIT21 = SRC.SUBLIMIT21, 
				SUBLIMIT22 = SRC.SUBLIMIT22, 
				SUBLIMIT23 = SRC.SUBLIMIT23, 
				SUBLIMIT24 = SRC.SUBLIMIT24, 
				SUBLIMIT25 = SRC.SUBLIMIT25, 
				SUBLIMIT26 = SRC.SUBLIMIT26, 
				SUBLIMIT27 = SRC.SUBLIMIT27, 
				SUBLIMIT28 = SRC.SUBLIMIT28, 
				SUBLIMIT29 = SRC.SUBLIMIT29, 
				SUBLIMIT30 = SRC.SUBLIMIT30, 
				SUBLIMIT31 = SRC.SUBLIMIT31, 
				SUBLIMIT32 = SRC.SUBLIMIT32, 
				SUBLIMIT33 = SRC.SUBLIMIT33, 
				SUBLIMIT34 = SRC.SUBLIMIT34, 
				SUBLIMIT35 = SRC.SUBLIMIT35, 
				SUBLIMIT36 = SRC.SUBLIMIT36, 
				SUBDED1 = SRC.SUBDED1, 
				SUBDED2 = SRC.SUBDED2, 
				SUBDED3 = SRC.SUBDED3, 
				SUBDED4 = SRC.SUBDED4, 
				SUBDED5 = SRC.SUBDED5, 
				SUBDED6 = SRC.SUBDED6, 
				SUBDED7 = SRC.SUBDED7, 
				SUBDED8 = SRC.SUBDED8, 
				SUBDED9 = SRC.SUBDED9, 
				SUBDED10 = SRC.SUBDED10, 
				SUBDED11 = SRC.SUBDED11, 
				SUBDED12 = SRC.SUBDED12, 
				SUBDED13 = SRC.SUBDED13, 
				SUBDED14 = SRC.SUBDED14, 
				SUBDED15 = SRC.SUBDED15, 
				SUBDED16 = SRC.SUBDED16, 
				SUBDED17 = SRC.SUBDED17, 
				MIN_QUOTED_PREMIUM = SRC.MIN_QUOTED_PREMIUM, 
				PROOF_ISSUANCE_DATE = SRC.PROOF_ISSUANCE_DATE, 
				ISSUANCE_DATE = SRC.ISSUANCE_DATE, 
				MIDTERM_ISSUANCE_DATE = SRC.MIDTERM_ISSUANCE_DATE, 
				ISSUE_COMMENT = SRC.ISSUE_COMMENT, 
				SUBJECTIVITY_ALL_COMPLETE = SRC.SUBJECTIVITY_ALL_COMPLETE, 
				EMAIL_DATE_BROKER = SRC.EMAIL_DATE_BROKER, 
				NOTES_DUE_DATE = SRC.NOTES_DUE_DATE, 
				NOTES_COMPLETED_SENT_DATE = SRC.NOTES_COMPLETED_SENT_DATE, 
				ACCOUNTCOORDINATOR = SRC.ACCOUNTCOORDINATOR, 
				SUBJECTIVITIES_FOLLOWUP_DATE = SRC.SUBJECTIVITIES_FOLLOWUP_DATE, 
				SUBENROLLEESNO = SRC.SUBENROLLEESNO, 
				EXP_DATE_GEN_WARRANTIES = SRC.EXP_DATE_GEN_WARRANTIES, 
				SHARP_ACCOUNT = SRC.SHARP_ACCOUNT, 
				SUBQUOTASHARE = SRC.SUBQUOTASHARE, 
				SUBLAYERPCT = SRC.SUBLAYERPCT, 
				AUDITABLE_POLICY = SRC.AUDITABLE_POLICY, 
				RPG_ACCOUNT = SRC.RPG_ACCOUNT, 
				ORIGINAL_CURRENCY_CODE = SRC.ORIGINAL_CURRENCY_CODE, 
				EXCHANGE_RATE = SRC.EXCHANGE_RATE, 
				NEW_BUSINESS_RUNOFF = SRC.NEW_BUSINESS_RUNOFF, 
				SUBCANCELLATIONDATE = SRC.SUBCANCELLATIONDATE, 
				CATEGORY_ONTARIO = SRC.CATEGORY_ONTARIO, 
				INDUSTRY_CLASS_ONTARIO = SRC.INDUSTRY_CLASS_ONTARIO, 
				INDUSTRY_CLASS_CODE_ONTARIO = SRC.INDUSTRY_CLASS_CODE_ONTARIO, 
				INDUSTRY_STD_EXP_TYPE_ONTARIO = SRC.INDUSTRY_STD_EXP_TYPE_ONTARIO, 
				EXPOSURE_UNITS_ONTARIO = SRC.EXPOSURE_UNITS_ONTARIO, 
				STACKED = SRC.STACKED, 
				STACKED_OVER_SUBID = SRC.STACKED_OVER_SUBID, 
				MIN_EARN = SRC.MIN_EARN, 
				MIN_EARN_PCT = SRC.MIN_EARN_PCT, 
				HAZARDGROUP = SRC.HAZARDGROUP, 
				INDUSTRYCLASS = SRC.INDUSTRYCLASS, 
				EARN_FULLY_AT_INCEPTION = SRC.EARN_FULLY_AT_INCEPTION, 
				SUBLIMIT45 = SRC.SUBLIMIT45, 
				SUBLIMIT46 = SRC.SUBLIMIT46, 
				SUBLIMIT47 = SRC.SUBLIMIT47, 
				SUBLIMIT48 = SRC.SUBLIMIT48, 
				SUBLIMIT49 = SRC.SUBLIMIT49, 
				SUBLIMIT50 = SRC.SUBLIMIT50, 
				SUBLIMIT51 = SRC.SUBLIMIT51, 
				SUBLIMIT52 = SRC.SUBLIMIT52, 
				SUBLIMIT53 = SRC.SUBLIMIT53, 
				SUBLIMIT54 = SRC.SUBLIMIT54, 
				SUBLIMIT55 = SRC.SUBLIMIT55, 
				SUBLIMIT56 = SRC.SUBLIMIT56, 
				SUBLIMIT57 = SRC.SUBLIMIT57, 
				SUBLIMIT58 = SRC.SUBLIMIT58, 
				SUBLIMIT59 = SRC.SUBLIMIT59, 
				SUBLIMIT60 = SRC.SUBLIMIT60, 
				SUBLIMIT61 = SRC.SUBLIMIT61, 
				SUBLIMIT62 = SRC.SUBLIMIT62, 
				SUBLIMIT63 = SRC.SUBLIMIT63, 
				SUBLIMIT64 = SRC.SUBLIMIT64, 
				SUBLIMIT65 = SRC.SUBLIMIT65, 
				SUBLIMIT66 = SRC.SUBLIMIT66, 
				SUBLIMIT67 = SRC.SUBLIMIT67, 
				SUBLIMIT68 = SRC.SUBLIMIT68, 
				SUBLIMIT69 = SRC.SUBLIMIT69, 
				SUBLIMIT70 = SRC.SUBLIMIT70, 
				SUBLIMIT71 = SRC.SUBLIMIT71, 
				SUBLIMIT72 = SRC.SUBLIMIT72, 
				SUBLIMIT73 = SRC.SUBLIMIT73, 
				SUBLIMIT74 = SRC.SUBLIMIT74, 
				SUBLIMIT75 = SRC.SUBLIMIT75, 
				SUBLIMIT76 = SRC.SUBLIMIT76, 
				SUBLIMIT77 = SRC.SUBLIMIT77, 
				SUBLIMIT78 = SRC.SUBLIMIT78, 
				SUBLIMIT79 = SRC.SUBLIMIT79, 
				SUBLIMIT80 = SRC.SUBLIMIT80, 
				SUBLIMIT81 = SRC.SUBLIMIT81, 
				SUBLIMIT82 = SRC.SUBLIMIT82, 
				SUBLIMIT83 = SRC.SUBLIMIT83, 
				SUBLIMIT84 = SRC.SUBLIMIT84, 
				SUBLIMIT85 = SRC.SUBLIMIT85, 
				SUBLIMIT86 = SRC.SUBLIMIT86, 
				SUBLIMIT87 = SRC.SUBLIMIT87, 
				SUBLIMIT88 = SRC.SUBLIMIT88, 
				SUBLIMIT89 = SRC.SUBLIMIT89, 
				SUBDED21 = SRC.SUBDED21, 
				SUBDED22 = SRC.SUBDED22, 
				SUBDED23 = SRC.SUBDED23, 
				SUBDED24 = SRC.SUBDED24, 
				SUBDED25 = SRC.SUBDED25, 
				SUBDED26 = SRC.SUBDED26, 
				SUBDED27 = SRC.SUBDED27, 
				SUBDED28 = SRC.SUBDED28, 
				SUBDED29 = SRC.SUBDED29, 
				SUBDED30 = SRC.SUBDED30, 
				SUBDED31 = SRC.SUBDED31, 
				SUBDED32 = SRC.SUBDED32, 
				SUBDED33 = SRC.SUBDED33, 
				SUBDED34 = SRC.SUBDED34, 
				SUBDED35 = SRC.SUBDED35, 
				SUBDED36 = SRC.SUBDED36, 
				SUBDED37 = SRC.SUBDED37, 
				SUBDED38 = SRC.SUBDED38, 
				SUBDED39 = SRC.SUBDED39, 
				SUBDED40 = SRC.SUBDED40, 
				SUBDED41 = SRC.SUBDED41, 
				SUBDED42 = SRC.SUBDED42, 
				SUBDED43 = SRC.SUBDED43, 
				SUBDED44 = SRC.SUBDED44, 
				SUBDED45 = SRC.SUBDED45, 
				SUBDED46 = SRC.SUBDED46, 
				SUBDED47 = SRC.SUBDED47, 
				SUBDED48 = SRC.SUBDED48, 
				NON_RENEWABLE_INDICATOR = SRC.NON_RENEWABLE_INDICATOR, 
				STOP_LOSS_INDICATOR = SRC.STOP_LOSS_INDICATOR,
				CEDENT_CARRIER = src.CEDENT_CARRIER,
				SUBCREATEDBY = src.SUBCREATEDBY,
				DR_PLCY_NBR = src.DR_PLCY_NBR,
				DR_SUBRETRODATE	= src.DR_SUBRETRODATE,
				SUBPRIORPOLICYNO = src.SUBPRIORPOLICYNO,
				CANCELLATION_METHOD = src.CANCELLATION_METHOD,
				WORKPLACE_HOTLINE = src.WORKPLACE_HOTLINE, 
				FULL_SRVC_OR_CONTENT_ONLY = src.FULL_SRVC_OR_CONTENT_ONLY,
				ACC_NAME = src.ACC_NAME,
				ACC_REGION = src.ACC_REGION,
				ACC_BRANCH_OFFICE = src.ACC_BRANCH_OFFICE,
				ACC_UNDERWRITER = src.ACC_UNDERWRITER,
				ACC_STATUS = src.ACC_STATUS,
				ACC_ULTIMATE_DISPOSITION = src.ACC_ULTIMATE_DISPOSITION,
				SUBDED49 = SRC.SUBDED49, 
				SUBDED50 = SRC.SUBDED50, 
				SUBDED51 = SRC.SUBDED51, 
				SUBDED52 = SRC.SUBDED52, 
				SUBDED53 = SRC.SUBDED53, 
				SUBDED54 = SRC.SUBDED54, 
				SUBDED55 = SRC.SUBDED55, 
				SUBDED56 = SRC.SUBDED56, 
				SUBDED57 = SRC.SUBDED57, 
				SUBDED58 = SRC.SUBDED58, 
				SUBDED59 = SRC.SUBDED59, 
				SUBDED60 = SRC.SUBDED60, 
				TRIA_ACCEPTED = src.TRIA_ACCEPTED,
				SUBSIC = src.SUBSIC,
		  		SUBAUDITFREQUENCY = src.SUBAUDITFREQUENCY, 
	  			SUBPREMAUDITAPPDATE = src.SUBPREMAUDITAPPDATE, 
	  			SUBPREMAUDITBROKERDATE = src.SUBPREMAUDITBROKERDATE
				  
	    WHEN NOT MATCHED BY TARGET 
        THEN INSERT (	
					PolicyCode, 
					PolicyName, 
					PolicyEndorsementNumber, 
					MasterEndorsementStartDate, 
					MasterEndorsementEndDate, 
					Kalido_TransactionDateTime, 
					PolicyReferenceID, 
					PolicyRenewalOf, 
					LastUpdatedDate, 
					AWAC_Percent_Share, 
					Commission_Percent, 
					ReasonCode, 
					CancellationTermsCode, 
					ProductCode, 
					PolicyTermCode, 
					PolicyFormCode, 
					BranchCode, 
					PolicyCoverageTypeCode, 
					InwardOutwardCode, 
					PolicyTypeCode, 
					NewRenewalCode, 
					InstallmentFrequencyCode, 
					PolicyStatusCode, 
					PolicyRecordTypeCode, 
					CountryOfOriginCode, 
					NoOfInstallmentsCode, 
					Employee_UnderwriterCode, 
					Employee_UACode, 
					BrokerContact_BrokerCode, 
					BrokerContact_OrigBrokerCode, 
					Company_BrokerCode, 
					Company_InsuredCode, 
					Company_AssuredCode, 
					Company_ReAssuredCode, 
					Company_RSCBrokerCode, 
					Company_OriginatingBrokerCode, 
					CompanyCaptiveCode, 
					LOBCode, 
					PolicyInceptionDate, 
					PolicyExpiryDate, 
					PolicyWrittenDate, 
					UnderwritingYear, 
					PolicyInternalStatusCode, 
					PLCY_RENEW_BUS_CD, 
					PLCY_ASSMD_DIRECT_CD, 
					DEPT_CD, 
					SKELETON_CD, 
					AUTH_CD, 
					DateRecieved, 
					BoundDate, 
					DateQuoted, 
					PendingLitDate, 
					LineOfBusinessCode, 
					PUCCode, 
					SectionCode, 
					FET_Percent, 
					Other_Percent, 
					Tax_Percent, 
					Comm_Percent, 
					RSC_Comm_Percent, 
					RI_Override_Percent, 
					IPT_Tax_Flat_Amount, 
					HQ_State, 
					HQ_Country, 
					HQ_Region, 
					LossAdjusterCode, 
					AdmittedFlag, 
					ICP, 
					ICP_FLAG, 
					USBusType, 
					USBusTypeFlag, 
					CountType, 
					CountAmount, 
					ADRLevel, 
					PGM_RevenuePerPolicy, 
					PGM_PrimaryClass, 
					PGM_SecondaryClass, 
					PolicySource, 
					PolicySubProduct, 
					DRPrimaryExcess, 
					DRPublicFlag, 
					DRReinsuranceOnly, 
					DRSubDefenseIVO, 
					DRSource, 
					DRSubprogram, 
					DRTypeOfOrg, 
					DRTypeOfOrgID, 
					DRSideADIC, 
					DRASPN, 
					DRCoreCraft, 
					DRGoalGroup, 
					DRPlanGroup, 
					DRLineOfBusiness, 
					DRLeadGroup, 
					DRStatusComments, 
					DRSubmissionID, 
					PGM_ProgramManager, 
					DRPolicyNumber, 
					DRSUBAWPRODUCTLINE, 
					GENIUSEXPIRINGPOLICYNUM, 
					POLICY_HAS_SUBJECTIVITIES, 
					SUBMARKETCAP, 
					SUBTOTALASSETS, 
					SUBTOTALREVENUE, 
					SUBNYFTZCLASS, 
					SUBNYFTZCODE, 
					SURPLUS_LINES_CONTACT_NAME, 
					SURPLUS_LINES_AGENCY_NAME, 
					SURPLUS_LINES_ADDRESS_1, 
					SURPLUS_LINES_ADDRESS_2, 
					SURPLUS_LINES_CITY, 
					SURPLUS_LINES_STATE, 
					SURPLUS_LINES_ZIP_CODE, 
					SURPLUS_LINES_LICENSE_NUMBER, 
					SURPLUS_LINES_NJ_TRX_NUMBER, 
					SURPLUS_LINES_NH_EMP_ID_NUMBER, 
					SUBTREATYALLOC, 
					CONSTRUCTION, 
					SUBPREMOPSATTACH, 
					SUBPREMOPSPRIMARYLIMIT, 
					SUBPRODUCTSATTACH, 
					SUBPRODUCTSPRIMARYLIMIT, 
					SUBAUTOATTACH, 
					SUBAUTOPRIMARYLIMIT, 
					SUBPOLLUTIONATTACH, 
					SUBPOLLUTIONPRIMARYLIMIT, 
					SUBLIMIT37, 
					SUBLIMIT38, 
					SUBLIMIT39, 
					SUBLIMIT40, 
					SUBLIMIT41, 
					SUBLIMIT42, 
					SUBLIMIT43, 
					SUBLIMIT44, 
					SUBDED18, 
					SUBDED19, 
					SUBDED20, 
					FACULTATIVE_REINSURANCE, 
					FACULTATIVE_REINSURANCE2, 
					SUBPRODUCTIONSEGMENTID, 
					SUBPRODUCTIONSEGMENTDESC, 
					REINSDESIGNATIONCODE1, 
					REINSDESIGNATIONCODE2, 
					SUBLIMIT1, 
					SUBLIMIT2, 
					SUBLIMIT3, 
					SUBLIMIT4, 
					SUBLIMIT5, 
					SUBLIMIT6, 
					SUBLIMIT7, 
					SUBLIMIT8, 
					SUBLIMIT9, 
					SUBLIMIT10, 
					SUBLIMIT11, 
					SUBLIMIT12, 
					SUBLIMIT13, 
					SUBLIMIT14, 
					SUBLIMIT15, 
					SUBLIMIT16, 
					SUBLIMIT17, 
					SUBLIMIT18, 
					SUBLIMIT19, 
					SUBLIMIT20, 
					SUBLIMIT21, 
					SUBLIMIT22, 
					SUBLIMIT23, 
					SUBLIMIT24, 
					SUBLIMIT25, 
					SUBLIMIT26, 
					SUBLIMIT27, 
					SUBLIMIT28, 
					SUBLIMIT29, 
					SUBLIMIT30, 
					SUBLIMIT31, 
					SUBLIMIT32, 
					SUBLIMIT33, 
					SUBLIMIT34, 
					SUBLIMIT35, 
					SUBLIMIT36, 
					SUBDED1, 
					SUBDED2, 
					SUBDED3, 
					SUBDED4, 
					SUBDED5, 
					SUBDED6, 
					SUBDED7, 
					SUBDED8, 
					SUBDED9, 
					SUBDED10, 
					SUBDED11, 
					SUBDED12, 
					SUBDED13, 
					SUBDED14, 
					SUBDED15, 
					SUBDED16, 
					SUBDED17, 
					MIN_QUOTED_PREMIUM, 
					PROOF_ISSUANCE_DATE, 
					ISSUANCE_DATE, 
					MIDTERM_ISSUANCE_DATE, 
					ISSUE_COMMENT, 
					SUBJECTIVITY_ALL_COMPLETE, 
					EMAIL_DATE_BROKER, 
					NOTES_DUE_DATE, 
					NOTES_COMPLETED_SENT_DATE, 
					ACCOUNTCOORDINATOR, 
					SUBJECTIVITIES_FOLLOWUP_DATE, 
					SUBENROLLEESNO, 
					EXP_DATE_GEN_WARRANTIES, 
					SHARP_ACCOUNT, 
					SUBQUOTASHARE, 
					SUBLAYERPCT, 
					AUDITABLE_POLICY, 
					RPG_ACCOUNT, 
					ORIGINAL_CURRENCY_CODE, 
					EXCHANGE_RATE, 
					NEW_BUSINESS_RUNOFF, 
					SUBCANCELLATIONDATE, 
					CATEGORY_ONTARIO, 
					INDUSTRY_CLASS_ONTARIO, 
					INDUSTRY_CLASS_CODE_ONTARIO, 
					INDUSTRY_STD_EXP_TYPE_ONTARIO, 
					EXPOSURE_UNITS_ONTARIO, 
					STACKED, 
					STACKED_OVER_SUBID, 
					MIN_EARN, 
					MIN_EARN_PCT, 
					HAZARDGROUP, 
					INDUSTRYCLASS, 
					EARN_FULLY_AT_INCEPTION, 
					SUBLIMIT45, 
					SUBLIMIT46, 
					SUBLIMIT47, 
					SUBLIMIT48, 
					SUBLIMIT49, 
					SUBLIMIT50, 
					SUBLIMIT51, 
					SUBLIMIT52, 
					SUBLIMIT53, 
					SUBLIMIT54, 
					SUBLIMIT55, 
					SUBLIMIT56, 
					SUBLIMIT57, 
					SUBLIMIT58, 
					SUBLIMIT59, 
					SUBLIMIT60, 
					SUBLIMIT61, 
					SUBLIMIT62, 
					SUBLIMIT63, 
					SUBLIMIT64, 
					SUBLIMIT65, 
					SUBLIMIT66, 
					SUBLIMIT67, 
					SUBLIMIT68, 
					SUBLIMIT69, 
					SUBLIMIT70, 
					SUBLIMIT71, 
					SUBLIMIT72, 
					SUBLIMIT73, 
					SUBLIMIT74, 
					SUBLIMIT75, 
					SUBLIMIT76, 
					SUBLIMIT77, 
					SUBLIMIT78, 
					SUBLIMIT79, 
					SUBLIMIT80, 
					SUBLIMIT81, 
					SUBLIMIT82, 
					SUBLIMIT83, 
					SUBLIMIT84, 
					SUBLIMIT85, 
					SUBLIMIT86, 
					SUBLIMIT87, 
					SUBLIMIT88, 
					SUBLIMIT89, 
					SUBDED21, 
					SUBDED22, 
					SUBDED23, 
					SUBDED24, 
					SUBDED25, 
					SUBDED26, 
					SUBDED27, 
					SUBDED28, 
					SUBDED29, 
					SUBDED30, 
					SUBDED31, 
					SUBDED32, 
					SUBDED33, 
					SUBDED34, 
					SUBDED35, 
					SUBDED36, 
					SUBDED37, 
					SUBDED38, 
					SUBDED39, 
					SUBDED40, 
					SUBDED41, 
					SUBDED42, 
					SUBDED43, 
					SUBDED44, 
					SUBDED45, 
					SUBDED46, 
					SUBDED47, 
					SUBDED48, 
					NON_RENEWABLE_INDICATOR, 
					STOP_LOSS_INDICATOR, 
					CEDENT_CARRIER,
					SUBCREATEDBY,
					DR_PLCY_NBR,
					DR_SUBRETRODATE,
					SUBPRIORPOLICYNO,
					CANCELLATION_METHOD,
					WORKPLACE_HOTLINE, 
					FULL_SRVC_OR_CONTENT_ONLY,
					ACC_NAME,
					ACC_REGION,
					ACC_BRANCH_OFFICE,
					ACC_UNDERWRITER,
					ACC_STATUS,
					ACC_ULTIMATE_DISPOSITION,
					SUBDED49, 
					SUBDED50, 
					SUBDED51, 
					SUBDED52, 
					SUBDED53, 
					SUBDED54, 
					SUBDED55, 
					SUBDED56, 
					SUBDED57, 
					SUBDED58, 
					SUBDED59, 
					SUBDED60, 
					TRIA_ACCEPTED,
					SUBSIC,
					[SUBAUDITFREQUENCY],
					[SUBPREMAUDITAPPDATE],
					[SUBPREMAUDITBROKERDATE]

				) 
		VALUES    ( 		
					SRC.PolicyCode, 
					SRC.PolicyName, 
					SRC.PolicyEndorsementNumber, 
					SRC.MasterEndorsementStartDate, 
					SRC.MasterEndorsementEndDate, 
					SRC.Kalido_TransactionDateTime, 
					SRC.PolicyReferenceID, 
					SRC.PolicyRenewalOf, 
					SRC.LastUpdatedDate, 
					SRC.AWAC_Percent_Share, 
					SRC.Commission_Percent, 
					SRC.ReasonCode, 
					SRC.CancellationTermsCode, 
					SRC.ProductCode, 
					SRC.PolicyTermCode, 
					SRC.PolicyFormCode, 
					SRC.BranchCode, 
					SRC.PolicyCoverageTypeCode, 
					SRC.InwardOutwardCode, 
					SRC.PolicyTypeCode, 
					SRC.NewRenewalCode, 
					SRC.InstallmentFrequencyCode, 
					SRC.PolicyStatusCode, 
					SRC.PolicyRecordTypeCode, 
					SRC.CountryOfOriginCode, 
					SRC.NoOfInstallmentsCode, 
					SRC.Employee_UnderwriterCode, 
					SRC.Employee_UACode, 
					SRC.BrokerContact_BrokerCode, 
					SRC.BrokerContact_OrigBrokerCode, 
					SRC.Company_BrokerCode, 
					SRC.Company_InsuredCode, 
					SRC.Company_AssuredCode, 
					SRC.Company_ReAssuredCode, 
					SRC.Company_RSCBrokerCode, 
					SRC.Company_OriginatingBrokerCode, 
					SRC.CompanyCaptiveCode, 
					SRC.LOBCode, 
					SRC.PolicyInceptionDate, 
					SRC.PolicyExpiryDate, 
					SRC.PolicyWrittenDate, 
					SRC.UnderwritingYear, 
					SRC.PolicyInternalStatusCode, 
					SRC.PLCY_RENEW_BUS_CD, 
					SRC.PLCY_ASSMD_DIRECT_CD, 
					SRC.DEPT_CD, 
					SRC.SKELETON_CD, 
					SRC.AUTH_CD, 
					SRC.DateRecieved, 
					SRC.BoundDate, 
					SRC.DateQuoted, 
					SRC.PendingLitDate, 
					SRC.LineOfBusinessCode, 
					SRC.PUCCode, 
					SRC.SectionCode, 
					SRC.FET_Percent, 
					SRC.Other_Percent, 
					SRC.Tax_Percent, 
					SRC.Comm_Percent, 
					SRC.RSC_Comm_Percent, 
					SRC.RI_Override_Percent, 
					SRC.IPT_Tax_Flat_Amount, 
					SRC.HQ_State, 
					SRC.HQ_Country, 
					SRC.HQ_Region, 
					SRC.LossAdjusterCode, 
					SRC.AdmittedFlag, 
					SRC.ICP, 
					SRC.ICP_FLAG, 
					SRC.USBusType, 
					SRC.USBusTypeFlag, 
					SRC.CountType, 
					SRC.CountAmount, 
					SRC.ADRLevel, 
					SRC.PGM_RevenuePerPolicy, 
					SRC.PGM_PrimaryClass, 
					SRC.PGM_SecondaryClass, 
					SRC.PolicySource, 
					SRC.PolicySubProduct, 
					SRC.DRPrimaryExcess, 
					SRC.DRPublicFlag, 
					SRC.DRReinsuranceOnly, 
					SRC.DRSubDefenseIVO, 
					SRC.DRSource, 
					SRC.DRSubprogram, 
					SRC.DRTypeOfOrg, 
					SRC.DRTypeOfOrgID, 
					SRC.DRSideADIC, 
					SRC.DRASPN, 
					SRC.DRCoreCraft, 
					SRC.DRGoalGroup, 
					SRC.DRPlanGroup, 
					SRC.DRLineOfBusiness, 
					SRC.DRLeadGroup, 
					SRC.DRStatusComments, 
					SRC.DRSubmissionID, 
					SRC.PGM_ProgramManager, 
					SRC.DRPolicyNumber, 
					SRC.DRSUBAWPRODUCTLINE, 
					SRC.GENIUSEXPIRINGPOLICYNUM, 
					SRC.POLICY_HAS_SUBJECTIVITIES, 
					SRC.SUBMARKETCAP, 
					SRC.SUBTOTALASSETS, 
					SRC.SUBTOTALREVENUE, 
					SRC.SUBNYFTZCLASS, 
					SRC.SUBNYFTZCODE, 
					SRC.SURPLUS_LINES_CONTACT_NAME, 
					SRC.SURPLUS_LINES_AGENCY_NAME, 
					SRC.SURPLUS_LINES_ADDRESS_1, 
					SRC.SURPLUS_LINES_ADDRESS_2, 
					SRC.SURPLUS_LINES_CITY, 
					SRC.SURPLUS_LINES_STATE, 
					SRC.SURPLUS_LINES_ZIP_CODE, 
					SRC.SURPLUS_LINES_LICENSE_NUMBER, 
					SRC.SURPLUS_LINES_NJ_TRX_NUMBER, 
					SRC.SURPLUS_LINES_NH_EMP_ID_NUMBER, 
					SRC.SUBTREATYALLOC, 
					SRC.CONSTRUCTION, 
					SRC.SUBPREMOPSATTACH, 
					SRC.SUBPREMOPSPRIMARYLIMIT, 
					SRC.SUBPRODUCTSATTACH, 
					SRC.SUBPRODUCTSPRIMARYLIMIT, 
					SRC.SUBAUTOATTACH, 
					SRC.SUBAUTOPRIMARYLIMIT, 
					SRC.SUBPOLLUTIONATTACH, 
					SRC.SUBPOLLUTIONPRIMARYLIMIT, 
					SRC.SUBLIMIT37, 
					SRC.SUBLIMIT38, 
					SRC.SUBLIMIT39, 
					SRC.SUBLIMIT40, 
					SRC.SUBLIMIT41, 
					SRC.SUBLIMIT42, 
					SRC.SUBLIMIT43, 
					SRC.SUBLIMIT44, 
					SRC.SUBDED18, 
					SRC.SUBDED19, 
					SRC.SUBDED20, 
					SRC.FACULTATIVE_REINSURANCE, 
					SRC.FACULTATIVE_REINSURANCE2, 
					SRC.SUBPRODUCTIONSEGMENTID, 
					SRC.SUBPRODUCTIONSEGMENTDESC, 
					SRC.REINSDESIGNATIONCODE1, 
					SRC.REINSDESIGNATIONCODE2, 
					SRC.SUBLIMIT1, 
					SRC.SUBLIMIT2, 
					SRC.SUBLIMIT3, 
					SRC.SUBLIMIT4, 
					SRC.SUBLIMIT5, 
					SRC.SUBLIMIT6, 
					SRC.SUBLIMIT7, 
					SRC.SUBLIMIT8, 
					SRC.SUBLIMIT9, 
					SRC.SUBLIMIT10, 
					SRC.SUBLIMIT11, 
					SRC.SUBLIMIT12, 
					SRC.SUBLIMIT13, 
					SRC.SUBLIMIT14, 
					SRC.SUBLIMIT15, 
					SRC.SUBLIMIT16, 
					SRC.SUBLIMIT17, 
					SRC.SUBLIMIT18, 
					SRC.SUBLIMIT19, 
					SRC.SUBLIMIT20, 
					SRC.SUBLIMIT21, 
					SRC.SUBLIMIT22, 
					SRC.SUBLIMIT23, 
					SRC.SUBLIMIT24, 
					SRC.SUBLIMIT25, 
					SRC.SUBLIMIT26, 
					SRC.SUBLIMIT27, 
					SRC.SUBLIMIT28, 
					SRC.SUBLIMIT29, 
					SRC.SUBLIMIT30, 
					SRC.SUBLIMIT31, 
					SRC.SUBLIMIT32, 
					SRC.SUBLIMIT33, 
					SRC.SUBLIMIT34, 
					SRC.SUBLIMIT35, 
					SRC.SUBLIMIT36, 
					SRC.SUBDED1, 
					SRC.SUBDED2, 
					SRC.SUBDED3, 
					SRC.SUBDED4, 
					SRC.SUBDED5, 
					SRC.SUBDED6, 
					SRC.SUBDED7, 
					SRC.SUBDED8, 
					SRC.SUBDED9, 
					SRC.SUBDED10, 
					SRC.SUBDED11, 
					SRC.SUBDED12, 
					SRC.SUBDED13, 
					SRC.SUBDED14, 
					SRC.SUBDED15, 
					SRC.SUBDED16, 
					SRC.SUBDED17, 
					SRC.MIN_QUOTED_PREMIUM, 
					SRC.PROOF_ISSUANCE_DATE, 
					SRC.ISSUANCE_DATE, 
					SRC.MIDTERM_ISSUANCE_DATE, 
					SRC.ISSUE_COMMENT, 
					SRC.SUBJECTIVITY_ALL_COMPLETE, 
					SRC.EMAIL_DATE_BROKER, 
					SRC.NOTES_DUE_DATE, 
					SRC.NOTES_COMPLETED_SENT_DATE, 
					SRC.ACCOUNTCOORDINATOR, 
					SRC.SUBJECTIVITIES_FOLLOWUP_DATE, 
					SRC.SUBENROLLEESNO, 
					SRC.EXP_DATE_GEN_WARRANTIES, 
					SRC.SHARP_ACCOUNT, 
					SRC.SUBQUOTASHARE, 
					SRC.SUBLAYERPCT, 
					SRC.AUDITABLE_POLICY, 
					SRC.RPG_ACCOUNT, 
					SRC.ORIGINAL_CURRENCY_CODE, 
					SRC.EXCHANGE_RATE, 
					SRC.NEW_BUSINESS_RUNOFF, 
					SRC.SUBCANCELLATIONDATE, 
					SRC.CATEGORY_ONTARIO, 
					SRC.INDUSTRY_CLASS_ONTARIO, 
					SRC.INDUSTRY_CLASS_CODE_ONTARIO, 
					SRC.INDUSTRY_STD_EXP_TYPE_ONTARIO, 
					SRC.EXPOSURE_UNITS_ONTARIO, 
					SRC.STACKED, 
					SRC.STACKED_OVER_SUBID, 
					SRC.MIN_EARN, 
					SRC.MIN_EARN_PCT, 
					SRC.HAZARDGROUP, 
					SRC.INDUSTRYCLASS, 
					SRC.EARN_FULLY_AT_INCEPTION, 
					SRC.SUBLIMIT45, 
					SRC.SUBLIMIT46, 
					SRC.SUBLIMIT47, 
					SRC.SUBLIMIT48, 
					SRC.SUBLIMIT49, 
					SRC.SUBLIMIT50, 
					SRC.SUBLIMIT51, 
					SRC.SUBLIMIT52, 
					SRC.SUBLIMIT53, 
					SRC.SUBLIMIT54, 
					SRC.SUBLIMIT55, 
					SRC.SUBLIMIT56, 
					SRC.SUBLIMIT57, 
					SRC.SUBLIMIT58, 
					SRC.SUBLIMIT59, 
					SRC.SUBLIMIT60, 
					SRC.SUBLIMIT61, 
					SRC.SUBLIMIT62, 
					SRC.SUBLIMIT63, 
					SRC.SUBLIMIT64, 
					SRC.SUBLIMIT65, 
					SRC.SUBLIMIT66, 
					SRC.SUBLIMIT67, 
					SRC.SUBLIMIT68, 
					SRC.SUBLIMIT69, 
					SRC.SUBLIMIT70, 
					SRC.SUBLIMIT71, 
					SRC.SUBLIMIT72, 
					SRC.SUBLIMIT73, 
					SRC.SUBLIMIT74, 
					SRC.SUBLIMIT75, 
					SRC.SUBLIMIT76, 
					SRC.SUBLIMIT77, 
					SRC.SUBLIMIT78, 
					SRC.SUBLIMIT79, 
					SRC.SUBLIMIT80, 
					SRC.SUBLIMIT81, 
					SRC.SUBLIMIT82, 
					SRC.SUBLIMIT83, 
					SRC.SUBLIMIT84, 
					SRC.SUBLIMIT85, 
					SRC.SUBLIMIT86, 
					SRC.SUBLIMIT87, 
					SRC.SUBLIMIT88, 
					SRC.SUBLIMIT89, 
					SRC.SUBDED21, 
					SRC.SUBDED22, 
					SRC.SUBDED23, 
					SRC.SUBDED24, 
					SRC.SUBDED25, 
					SRC.SUBDED26, 
					SRC.SUBDED27, 
					SRC.SUBDED28, 
					SRC.SUBDED29, 
					SRC.SUBDED30, 
					SRC.SUBDED31, 
					SRC.SUBDED32, 
					SRC.SUBDED33, 
					SRC.SUBDED34, 
					SRC.SUBDED35, 
					SRC.SUBDED36, 
					SRC.SUBDED37, 
					SRC.SUBDED38, 
					SRC.SUBDED39, 
					SRC.SUBDED40, 
					SRC.SUBDED41, 
					SRC.SUBDED42, 
					SRC.SUBDED43, 
					SRC.SUBDED44, 
					SRC.SUBDED45, 
					SRC.SUBDED46, 
					SRC.SUBDED47, 
					SRC.SUBDED48, 
					SRC.NON_RENEWABLE_INDICATOR, 
					SRC.STOP_LOSS_INDICATOR,
					src.CEDENT_CARRIER,
					src.SUBCREATEDBY,
					src.DR_PLCY_NBR,
					src.DR_SUBRETRODATE,
					src.SUBPRIORPOLICYNO,
					src.CANCELLATION_METHOD,
					src.WORKPLACE_HOTLINE, 
					src.FULL_SRVC_OR_CONTENT_ONLY,
					src.ACC_NAME,
					src.ACC_REGION,
					src.ACC_BRANCH_OFFICE,
					src.ACC_UNDERWRITER,
					src.ACC_STATUS,
					src.ACC_ULTIMATE_DISPOSITION,
					SRC.SUBDED49, 
					SRC.SUBDED50, 
					SRC.SUBDED51, 
					SRC.SUBDED52, 
					SRC.SUBDED53, 
					SRC.SUBDED54, 
					SRC.SUBDED55, 
					SRC.SUBDED56, 
					SRC.SUBDED57, 
					SRC.SUBDED58, 
					SRC.SUBDED59, 
					SRC.SUBDED60, 
					src.TRIA_ACCEPTED,
					src.SUBSIC,
		  		    src.SUBAUDITFREQUENCY, 
	  				src.SUBPREMAUDITAPPDATE, 
	  				src.SUBPREMAUDITBROKERDATE

		);


				-- policy ICP for AWNAC/NUIC for Florida

			TRUNCATE TABLE EDW_Staging.dbo.MAP_DRW_POLICY_ICP
	         
			INSERT INTO EDW_Staging.dbo.MAP_DRW_POLICY_ICP
			SELECT DISTINCT case when LEN(policy_subid) < 6 then REPLICATE('0', 6 - LEN(policy_subid)) + policy_subid else policy_subid end AS subid
			FROM   SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
			WHERE  carrier_abbrev = 'AWNAC' AND policy_account_state = 'FL'

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     ICP = 0.5
			FROM    EDW_Staging.dbo.MAP_DRW_POLICY pol
					INNER JOIN EDW_Staging.dbo.MAP_DRW_POLICY_ICP icp ON pol.DRSubmissionID = icp.subid

				-- CLEANUP
				
			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     brokercontact_brokercode = '-9999'
			WHERE   brokercontact_brokercode IS NULL

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     employee_underwritercode = '-9999'
			WHERE   employee_underwritercode IS NULL

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     Company_AssuredCode = '-9999'
			WHERE   Company_AssuredCode IS NULL

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     Company_InsuredCode = 'NUIC'
			WHERE   Company_InsuredCode = 'AWNAC'
					
			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     Company_InsuredCode = 'DSI'
			WHERE   Company_InsuredCode = 'AWSLIC'

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     Company_InsuredCode = 'DNA'
			WHERE   Company_InsuredCode = 'AWSIC'
					
			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     HQ_Region = '-9999'
			WHERE   HQ_Region IS NULL

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     HQ_Country = '-9999'
			WHERE   HQ_Country IS NULL

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     HQ_State = '-9999'
			WHERE   HQ_State IS NULL

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     PolicyTermCode = '-9999'
			WHERE   PolicyTermCode IS NULL

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     PolicyName = 'Uncoded'
			WHERE   PolicyName IS NULL

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     DRStatusComments = REPLACE(REPLACE(REPLACE(DRStatusComments,CHAR(13), ''),CHAR(9), ''), ',', '')
			WHERE	DRSubmissionID in (SELECT distinct case when LEN(subid) < 6 then REPLICATE('0',  6 - LEN(subid)) + subid else subid end FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     PolicyName = REPLACE(REPLACE(PolicyName, CHAR(13), ''),CHAR(9), '')
			WHERE	DRSubmissionID in (SELECT distinct case when LEN(subid) < 6 then REPLICATE('0',  6 - LEN(subid)) + subid else subid end FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     policyinceptiondate = '01/01/1900'
			WHERE   PolicyInceptionDate = '//' OR PolicyInceptionDate IS NULL

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     policyexpirydate = '01/01/1900'
			WHERE   policyexpirydate = '//' OR policyexpirydate IS NULL

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     PolicyWrittenDate = '01/01/1900'
			WHERE   PolicyWrittenDate = '//' OR PolicyWrittenDate IS NULL

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     BoundDate = '01/01/1900'
			WHERE   BoundDate = '//' OR BoundDate IS NULL

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     DateRecieved = '01/01/1900'
			WHERE   DateRecieved = '//' OR DateRecieved IS NULL

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     DateQuoted = '01/01/1900'
			WHERE   DateQuoted = '//' OR DateQuoted IS NULL

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     PendingLitDate = '01/01/1900'
			WHERE   PendingLitDate = '//' OR PendingLitDate IS NULL

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     MasterEndorsementStartDate = '01/01/1900'
			WHERE   MasterEndorsementStartDate = '//' OR MasterEndorsementStartDate IS NULL

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     MasterEndorsementEndDate = '01/01/1900'
			WHERE   MasterEndorsementEndDate = '//' OR MasterEndorsementEndDate IS NULL

			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     Kalido_TransactionDateTime = '01/01/1900'
			WHERE   Kalido_TransactionDateTime = '//' OR Kalido_TransactionDateTime IS NULL

				-- set unique pol nbr
			UPDATE  EDW_Staging.dbo.MAP_DRW_POLICY
			SET     PolicyReferenceID = PolicyReferenceID + '/' + PolicyCode
			WHERE	DRSubmissionID in (SELECT distinct case when LEN(subid) < 6 then REPLICATE('0',  6 - LEN(subid)) + subid else subid end FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)

				-- last year's table

			IF EXISTS ( SELECT  * FROM    EDW_Staging.dbo.sysobjects WHERE   name = 'MAP_DRW_POLICY_12' ) 
				DROP TABLE EDW_Staging.dbo.MAP_DRW_POLICY_12
	          
			SELECT  *
			INTO    EDW_Staging.dbo.MAP_DRW_POLICY_12
			FROM    EDW_Staging.dbo.MAP_DRW_POLICY
			WHERE   CONVERT(DATETIME, policyexpirydate) >= GETDATE()
					OR CONVERT(DATETIME, policyinceptiondate) >= '10/20/2007'


			truncate table EDW_Staging.Dragon.Policy

			INSERT INTO EDW_Staging.Dragon.Policy
                 (
						PolicyCode,
						PolicyName,
						PolicyEndorsementNumber,
						MasterEndorsementStartDate,
						MasterEndorsementEndDate,
						Kalido_TransactionDateTime,
						PolicyReferenceID,
						PolicyRenewalOf,
						LastUpdatedDate,
						AWAC_Percent_Share,
						Commission_Percent,
						ReasonCode,
						CancellationTermsCode,
						ProductCode,
						PolicyTermCode,
						PolicyFormCode,
						BranchCode,
						PolicyCoverageTypeCode,
						InwardOutwardCode,
						PolicyTypeCode,
						NewRenewalCode,
						InstallmentFrequencyCode,
						PolicyStatusCode,
						PolicyRecordTypeCode,
						CountryOfOriginCode,
						NoOfInstallmentsCode,
						Employee_UnderwriterCode,
						Employee_UACode,
						BrokerContact_BrokerCode,
						BrokerContact_OrigBrokerCode,
						Company_BrokerCode,
						Company_InsuredCode,
						Company_AssuredCode,
						Company_ReAssuredCode,
						Company_RSCBrokerCode,
						Company_OriginatingBrokerCode,
						CompanyCaptiveCode,
						LOBCode,
						PolicyInceptionDate,
						PolicyExpiryDate,
						PolicyWrittenDate,
						UnderwritingYear,
						PolicyInternalStatusCode,
						PLCY_RENEW_BUS_CD,
						PLCY_ASSMD_DIRECT_CD,
						DEPT_CD,
						SKELETON_CD,
						AUTH_CD,
						DateRecieved,
						BoundDate,
						DateQuoted,
						PendingLitDate,
						LineOfBusinessCode,
						PUCCode,
						SectionCode,
						FET_Percent,
						Other_Percent,
						Tax_Percent,
						Comm_Percent,
						RSC_Comm_Percent,
						RI_Override_Percent,
						IPT_Tax_Flat_Amount,
						HQ_State,
						HQ_Country,
						HQ_Region,
						LossAdjusterCode,
						AdmittedFlag,
						ICP,
						ICP_FLAG,
						USBusType,
						USBusTypeFlag,
						CountType,
						CountAmount,
						ADRLevel,
						PGM_RevenuePerPolicy,
						PGM_PrimaryClass,
						PGM_SecondaryClass,
						PolicySource,
						PolicySubProduct,
						DRPrimaryExcess,
						DRPublicFlag,
						DRReinsuranceOnly,
						DRSubDefenseIVO,
						DRSource,
						DRSubprogram,
						DRTypeOfOrg,
						DRTypeOfOrgID,
						DRSideADIC,
						DRASPN,
						DRCoreCraft,
						DRGoalGroup,
						DRPlanGroup,
						DRLineOfBusiness,
						DRLeadGroup,
						DRStatusComments,
						DRSubmissionID,
						PGM_ProgramManager,
						DRSubAWProductLine,
						GENIUSEXPIRINGPOLICYNUM,
						POLICY_HAS_SUBJECTIVITIES,
						SUBMARKETCAP,
						SUBTOTALASSETS,
						SUBTOTALREVENUE,
						SUBNYFTZCLASS,
						SUBNYFTZCODE,
						SURPLUS_LINES_CONTACT_NAME,
						SURPLUS_LINES_AGENCY_NAME,
						SURPLUS_LINES_ADDRESS_1,
						SURPLUS_LINES_ADDRESS_2,
						SURPLUS_LINES_CITY,
						SURPLUS_LINES_STATE,
						SURPLUS_LINES_ZIP_CODE,
						SURPLUS_LINES_LICENSE_NUMBER,
						SURPLUS_LINES_NJ_TRX_NUMBER,
						SURPLUS_LINES_NH_EMP_ID_NUMBER,
						CONSTRUCTION,
						SUBPREMOPSATTACH,
						SUBPREMOPSPRIMARYLIMIT,
						SUBPRODUCTSATTACH,
						SUBPRODUCTSPRIMARYLIMIT,
						SUBAUTOATTACH,
						SUBAUTOPRIMARYLIMIT,
						SUBTREATYALLOC,
						SUBPOLLUTIONATTACH,
						SUBPOLLUTIONPRIMARYLIMIT,
						SUBLIMIT37,
						SUBLIMIT38,
						SUBLIMIT39,
						SUBLIMIT40,
						SUBLIMIT41,
						SUBLIMIT42,
						SUBLIMIT43,
						SUBLIMIT44,
						SUBDED18,
						SUBDED19,
						SUBDED20,
						FACULTATIVE_REINSURANCE,
						FACULTATIVE_REINSURANCE2,
						SUBPRODUCTIONSEGMENTID,
						SUBPRODUCTIONSEGMENTDESC,
						REINSDESIGNATIONCODE1,
						REINSDESIGNATIONCODE2,
						SUBLIMIT1,
						SUBLIMIT2,
						SUBLIMIT3,
						SUBLIMIT4,
						SUBLIMIT5,
						SUBLIMIT6,
						SUBLIMIT7,
						SUBLIMIT8,
						SUBLIMIT9,
						SUBLIMIT10,
						SUBLIMIT11,
						SUBLIMIT12,
						SUBLIMIT13,
						SUBLIMIT14,
						SUBLIMIT15,
						SUBLIMIT16,
						SUBLIMIT17,
						SUBLIMIT18,
						SUBLIMIT19,
						SUBLIMIT20,
						SUBLIMIT21,
						SUBLIMIT22,
						SUBLIMIT23,
						SUBLIMIT24,
						SUBLIMIT25,
						SUBLIMIT26,
						SUBLIMIT27,
						SUBLIMIT28,
						SUBLIMIT29,
						SUBLIMIT30,
						SUBLIMIT31,
						SUBLIMIT32,
						SUBLIMIT33,
						SUBLIMIT34,
						SUBLIMIT35,
						SUBLIMIT36,
						SUBDED1,
						SUBDED2,
						SUBDED3,
						SUBDED4,
						SUBDED5,
						SUBDED6,
						SUBDED7,
						SUBDED8,
						SUBDED9,
						SUBDED10,
						SUBDED11,
						SUBDED12,
						SUBDED13,
						SUBDED14,
						SUBDED15,
						SUBDED16,
						SUBDED17,
						MIN_QUOTED_PREMIUM,
						PROOF_ISSUANCE_DATE,
						ISSUANCE_DATE,
						MIDTERM_ISSUANCE_DATE,
						ISSUE_COMMENT,
						SUBJECTIVITY_ALL_COMPLETE,
						EMAIL_DATE_BROKER,
						NOTES_DUE_DATE,
						NOTES_COMPLETED_SENT_DATE,
						ACCOUNTCOORDINATOR,
						SUBJECTIVITIES_FOLLOWUP_DATE,
						SUBENROLLEESNO,
						EXP_DATE_GEN_WARRANTIES,
						SHARP_ACCOUNT,
						SUBQUOTASHARE,
						SUBLAYERPCT,
						AUDITABLE_POLICY,
						RPG_ACCOUNT,
						ORIGINAL_CURRENCY_CODE,
						EXCHANGE_RATE,
						NEW_BUSINESS_RUNOFF,
						SUBCANCELLATIONDATE,
						CATEGORY_ONTARIO,
						INDUSTRY_CLASS_ONTARIO,
						INDUSTRY_CLASS_CODE_ONTARIO,
						INDUSTRY_STD_EXP_TYPE_ONTARIO,
						EXPOSURE_UNITS_ONTARIO,
						STACKED,
						STACKED_OVER_SUBID,
						MIN_EARN,
						MIN_EARN_PCT,
						HAZARDGROUP,
						INDUSTRYCLASS,
						EARN_FULLY_AT_INCEPTION,
						SUBLIMIT45,
						SUBLIMIT46,
						SUBLIMIT47,
						SUBLIMIT48,
						SUBLIMIT49,
						SUBLIMIT50,
						SUBLIMIT51,
						SUBLIMIT52,
						SUBLIMIT53,
						SUBLIMIT54,
						SUBLIMIT55,
						SUBLIMIT56,
						SUBLIMIT57,
						SUBLIMIT58,
						SUBLIMIT59,
						SUBLIMIT60,
						SUBLIMIT61,
						SUBLIMIT62,
						SUBLIMIT63,
						SUBLIMIT64,
						SUBLIMIT65,
						SUBLIMIT66,
						SUBLIMIT67,
						SUBLIMIT68,
						SUBLIMIT69,
						SUBLIMIT70,
						SUBLIMIT71,
						SUBLIMIT72,
						SUBLIMIT73,
						SUBLIMIT74,
						SUBLIMIT75,
						SUBLIMIT76,
						SUBLIMIT77,
						SUBLIMIT78,
						SUBLIMIT79,
						SUBLIMIT80,
						SUBLIMIT81,
						SUBLIMIT82,
						SUBLIMIT83,
						SUBLIMIT84,
						SUBLIMIT85,
						SUBLIMIT86,
						SUBLIMIT87,
						SUBLIMIT88,
						SUBLIMIT89,
						SUBDED21,
						SUBDED22,
						SUBDED23,
						SUBDED24,
						SUBDED25,
						SUBDED26,
						SUBDED27,
						SUBDED28,
						SUBDED29,
						SUBDED30,
						SUBDED31,
						SUBDED32,
						SUBDED33,
						SUBDED34,
						SUBDED35,
						SUBDED36,
						SUBDED37,
						SUBDED38,
						SUBDED39,
						SUBDED40,
						SUBDED41,
						SUBDED42,
						SUBDED43,
						SUBDED44,
						SUBDED45,
						SUBDED46,
						SUBDED47,
						SUBDED48,
						NON_RENEWABLE_INDICATOR,
						STOP_LOSS_INDICATOR,
						CEDENT_CARRIER,
						SUBCREATEDBY,
						DR_PLCY_NBR,
						DR_SUBRETRODATE,
						SUBPRIORPOLICYNO,
						CANCELLATION_METHOD,
						WORKPLACE_HOTLINE, 
						FULL_SRVC_OR_CONTENT_ONLY,
						ACC_NAME,
						ACC_REGION,
						ACC_BRANCH_OFFICE,
						ACC_UNDERWRITER,
						ACC_STATUS,
						ACC_ULTIMATE_DISPOSITION,
						SUBDED49,
						SUBDED50,
						SUBDED51,
						SUBDED52,
						SUBDED53,
						SUBDED54,
						SUBDED55,
						SUBDED56,
						SUBDED57,
						SUBDED58,
						SUBDED59,
						SUBDED60,
						TRIA_ACCEPTED,
						SUBSIC,
						[SUBAUDITFREQUENCY],
						[SUBPREMAUDITAPPDATE],
						[SUBPREMAUDITBROKERDATE],
						source_key,
						ISO_CLASS_CODE,
						ISO_EXPOSURE_BASE_TYPE,
						EXPOSURE_UNITS_GENERAL_LIABILITY,
						EXPOSURE_UNITS_AUTO_LOCAL_LIGHT,
						EXPOSURE_UNITS_AUTO_LOCAL_MEDIUM,
						EXPOSURE_UNITS_AUTO_LOCAL_HEAVY,
						EXPOSURE_UNITS_AUTO_LOCAL_EXTRA_HEAVY,
						EXPOSURE_UNITS_AUTO_INTERMEDIATE_LIGHT,
						EXPOSURE_UNITS_AUTO_INTERMEDIATE_MEDIUM,
						EXPOSURE_UNITS_AUTO_INTERMEDIATE_HEAVY,
						EXPOSURE_UNITS_AUTO_INTERMEDIATE_EXTRA_HEAVY,
						EXPOSURE_UNITS_AUTO_LONGHAUL_LIGHT,
						EXPOSURE_UNITS_AUTO_LONGHAUL_MEDIUM,
						EXPOSURE_UNITS_AUTO_LONGHAUL_HEAVY,
						EXPOSURE_UNITS_AUTO_LONGHAUL_EXTRA_HEAVY,
						EXPOSURE_UNITS_PRIVATE_PASS,
						EXPOSURE_UNITS_BUS,
						EXPOSURE_UNITS_AMBULANCE,
						EXPOSURE_UNITS_POLICE,
						EXPOSURE_UNITS_TOTAL_UNITS,
						WAGE_AND_HOUR_COVERAGE,
						WAGE_AND_HOUR_SUBLIMIT,
						WAGE_AND_HOUR_RETENTION,
						WAGE_AND_HOUR_START_DATE,
						WAGE_AND_HOUR_TRAINING_COMPLETE,
						WAGE_AND_HOUR_TRAINING_COMPLETION_DATE,
						DEREG_Flag
				) 
			SELECT  'D' + PolicyCode as PolicyCode, 
				PolicyName, 
				PolicyEndorsementNumber, 
				MasterEndorsementStartDate, 
				MasterEndorsementEndDate, 
				Kalido_TransactionDateTime, 
				PolicyReferenceID, 
				PolicyRenewalOf, 
				LastUpdatedDate, 
				AWAC_Percent_Share, 
				Commission_Percent, 
				ReasonCode, 
				CancellationTermsCode, 
				ProductCode, 
				PolicyTermCode, 
				PolicyFormCode, 
				BranchCode, 
				PolicyCoverageTypeCode, 
				InwardOutwardCode, 
				PolicyTypeCode, 
				NewRenewalCode, 
				InstallmentFrequencyCode, 
				PolicyStatusCode, 
				PolicyRecordTypeCode, 
				CountryOfOriginCode, 
				NoOfInstallmentsCode, 
				Employee_UnderwriterCode, 
				Employee_UACode, 
				BrokerContact_BrokerCode, 
				BrokerContact_OrigBrokerCode, 
				Company_BrokerCode, 
				Company_InsuredCode, 
				Company_AssuredCode, 
				Company_ReAssuredCode, 
				Company_RSCBrokerCode, 
				Company_OriginatingBrokerCode, 
				CompanyCaptiveCode, 
				LOBCode, 
				PolicyInceptionDate, 
				PolicyExpiryDate, 
				PolicyWrittenDate, 
				UnderwritingYear, 
				PolicyInternalStatusCode, 
				PLCY_RENEW_BUS_CD, 
				PLCY_ASSMD_DIRECT_CD, 
				DEPT_CD, 
				SKELETON_CD, 
				AUTH_CD, 
				DateRecieved, 
				BoundDate, 
				DateQuoted, 
				PendingLitDate, 
				LineOfBusinessCode, 
				PUCCode, 
				SectionCode, 
				FET_Percent, 
				Other_Percent, 
				Tax_Percent, 
				Comm_Percent, 
				RSC_Comm_Percent, 
				RI_Override_Percent, 
				IPT_Tax_Flat_Amount, 
				HQ_State, 
				HQ_Country, 
				HQ_Region, 
				LossAdjusterCode, 
				AdmittedFlag, 
				ICP, 
				ICP_FLAG, 
				USBusType, 
				USBusTypeFlag, 
				CountType, 
				CountAmount, 
				ADRLevel, 
				PGM_RevenuePerPolicy, 
				PGM_PrimaryClass, 
				PGM_SecondaryClass, 
				PolicySource, 
				PolicySubProduct, 
				DRPrimaryExcess, 
				DRPublicFlag, 
				DRReinsuranceOnly, 
				DRSubDefenseIVO, 
				DRSource, 
				DRSubprogram, 
				DRTypeOfOrg, 
				DRTypeOfOrgID, 
				DRSideADIC, 
				DRASPN, 
				DRCoreCraft, 
				DRGoalGroup, 
				DRPlanGroup, 
				DRLineOfBusiness, 
				DRLeadGroup, 
				DRStatusComments, 
				DRSubmissionID, 
				PGM_ProgramManager, 
				DRSubAWProductLine, 
				GENIUSEXPIRINGPOLICYNUM, 
				POLICY_HAS_SUBJECTIVITIES, 
				SUBMARKETCAP, 
				SUBTOTALASSETS, 
				SUBTOTALREVENUE, 
				SUBNYFTZCLASS, 
				SUBNYFTZCODE, 
				SURPLUS_LINES_CONTACT_NAME, 
				SURPLUS_LINES_AGENCY_NAME, 
				SURPLUS_LINES_ADDRESS_1, 
				SURPLUS_LINES_ADDRESS_2, 
				SURPLUS_LINES_CITY, 
				SURPLUS_LINES_STATE, 
				SURPLUS_LINES_ZIP_CODE, 
				SURPLUS_LINES_LICENSE_NUMBER, 
				SURPLUS_LINES_NJ_TRX_NUMBER, 
				SURPLUS_LINES_NH_EMP_ID_NUMBER, 
				CONSTRUCTION, 
				SUBPREMOPSATTACH, 
				SUBPREMOPSPRIMARYLIMIT, 
				SUBPRODUCTSATTACH, 
				SUBPRODUCTSPRIMARYLIMIT, 
				SUBAUTOATTACH, 
				SUBAUTOPRIMARYLIMIT, 
				SUBTREATYALLOC, 
				SUBPOLLUTIONATTACH, 
				SUBPOLLUTIONPRIMARYLIMIT, 
				SUBLIMIT37, 
				SUBLIMIT38, 
				SUBLIMIT39, 
				SUBLIMIT40, 
				SUBLIMIT41, 
				SUBLIMIT42, 
				SUBLIMIT43, 
				SUBLIMIT44, 
				SUBDED18, 
				SUBDED19, 
				SUBDED20, 
				FACULTATIVE_REINSURANCE, 
				FACULTATIVE_REINSURANCE2, 
				SUBPRODUCTIONSEGMENTID, 
				SUBPRODUCTIONSEGMENTDESC,							
				REINSDESIGNATIONCODE1, 
				REINSDESIGNATIONCODE2, 
				SUBLIMIT1, 
				SUBLIMIT2, 
				SUBLIMIT3, 
				SUBLIMIT4, 
				SUBLIMIT5, 
				SUBLIMIT6, 
				SUBLIMIT7, 
				SUBLIMIT8, 
				SUBLIMIT9, 
				SUBLIMIT10, 
				SUBLIMIT11, 
				SUBLIMIT12, 
				SUBLIMIT13, 
				SUBLIMIT14, 
				SUBLIMIT15, 
				SUBLIMIT16, 
				SUBLIMIT17, 
				SUBLIMIT18, 
				SUBLIMIT19, 
				SUBLIMIT20, 
				SUBLIMIT21, 
				SUBLIMIT22, 
				SUBLIMIT23, 
				SUBLIMIT24, 
				SUBLIMIT25, 
				SUBLIMIT26, 
				SUBLIMIT27, 
				SUBLIMIT28, 
				SUBLIMIT29, 
				SUBLIMIT30, 
				SUBLIMIT31, 
				SUBLIMIT32, 
				SUBLIMIT33, 
				SUBLIMIT34, 
				SUBLIMIT35, 
				SUBLIMIT36, 
				SUBDED1, 
				SUBDED2, 
				SUBDED3, 
				SUBDED4, 
				SUBDED5, 
				SUBDED6, 
				SUBDED7, 
				SUBDED8, 
				SUBDED9, 
				SUBDED10, 
				SUBDED11, 
				SUBDED12, 
				SUBDED13, 
				SUBDED14, 
				SUBDED15, 
				SUBDED16, 
				SUBDED17, 
				MIN_QUOTED_PREMIUM,
				PROOF_ISSUANCE_DATE,
				ISSUANCE_DATE,
				MIDTERM_ISSUANCE_DATE,
				ISSUE_COMMENT,
				SUBJECTIVITY_ALL_COMPLETE,
				EMAIL_DATE_BROKER,
				NOTES_DUE_DATE,
				NOTES_COMPLETED_SENT_DATE,
				ACCOUNTCOORDINATOR,
		 		SUBJECTIVITIES_FOLLOWUP_DATE,
		 		SUBENROLLEESNO,
		 		EXP_DATE_GEN_WARRANTIES,
				SHARP_ACCOUNT,
				SUBQUOTASHARE,
				SUBLAYERPCT,
				AUDITABLE_POLICY,
				RPG_ACCOUNT,
				ORIGINAL_CURRENCY_CODE,
				EXCHANGE_RATE,
				NEW_BUSINESS_RUNOFF,
				SUBCANCELLATIONDATE,
				CATEGORY_ONTARIO,
				INDUSTRY_CLASS_ONTARIO,
				INDUSTRY_CLASS_CODE_ONTARIO,
				INDUSTRY_STD_EXP_TYPE_ONTARIO,
				EXPOSURE_UNITS_ONTARIO,
				STACKED, 
				STACKED_OVER_SUBID, 
				MIN_EARN, 
				MIN_EARN_PCT,
				HAZARDGROUP,  
				INDUSTRYCLASS,
				EARN_FULLY_AT_INCEPTION,
				SUBLIMIT45,
				SUBLIMIT46,
				SUBLIMIT47,
				SUBLIMIT48,
				SUBLIMIT49,
				SUBLIMIT50,
				SUBLIMIT51,
				SUBLIMIT52,
				SUBLIMIT53,
				SUBLIMIT54,
				SUBLIMIT55,
				SUBLIMIT56,
				SUBLIMIT57,
				SUBLIMIT58,
				SUBLIMIT59,
				SUBLIMIT60,
				SUBLIMIT61,
				SUBLIMIT62,
				SUBLIMIT63,
				SUBLIMIT64,
				SUBLIMIT65,
				SUBLIMIT66,
				SUBLIMIT67,
				SUBLIMIT68,
				SUBLIMIT69,
				SUBLIMIT70,
				SUBLIMIT71,
				SUBLIMIT72,
				SUBLIMIT73,
				SUBLIMIT74,
				SUBLIMIT75,
				SUBLIMIT76,
				SUBLIMIT77,
				SUBLIMIT78,
				SUBLIMIT79,
				SUBLIMIT80,
				SUBLIMIT81,
				SUBLIMIT82,
				SUBLIMIT83,
				SUBLIMIT84,
				SUBLIMIT85,
				SUBLIMIT86,
				SUBLIMIT87,
				SUBLIMIT88,
				SUBLIMIT89,
				SUBDED21,
				SUBDED22,
				SUBDED23,
				SUBDED24,
				SUBDED25,
				SUBDED26,
				SUBDED27,
				SUBDED28,
				SUBDED29,
				SUBDED30,
				SUBDED31,
				SUBDED32,
				SUBDED33,
				SUBDED34,
				SUBDED35,
				SUBDED36,
				SUBDED37,
				SUBDED38,
				SUBDED39,
				SUBDED40,
				SUBDED41,
				SUBDED42,
				SUBDED43,
				SUBDED44,
				SUBDED45,
				SUBDED46,
				SUBDED47,
				SUBDED48,
				NON_RENEWABLE_INDICATOR,
				STOP_LOSS_INDICATOR,
				CEDENT_CARRIER,
				SUBCREATEDBY,
				DR_PLCY_NBR,
				DR_SUBRETRODATE,
				SUBPRIORPOLICYNO,
				CANCELLATION_METHOD,
				WORKPLACE_HOTLINE, 
				FULL_SRVC_OR_CONTENT_ONLY,
				ACC_NAME,
				ACC_REGION,
				ACC_BRANCH_OFFICE,
				ACC_UNDERWRITER,
				ACC_STATUS,
				ACC_ULTIMATE_DISPOSITION,
				SUBDED49,
				SUBDED50,
				SUBDED51,
				SUBDED52,
				SUBDED53,
				SUBDED54,
				SUBDED55,
				SUBDED56,
				SUBDED57,
				SUBDED58,
				SUBDED59,
				SUBDED60,
				TRIA_ACCEPTED,
				SUBSIC,
				[SUBAUDITFREQUENCY],
				[SUBPREMAUDITAPPDATE],
				[SUBPREMAUDITBROKERDATE],
				@source_key,
			(CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT   number1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type = 'ISO Class Code'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type = 'ISO Class Code') 
										)
					ELSE null END) AS ISO_CLASS_CODE ,
			 (CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT  TEXT1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type = 'Exposure Base'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type ='Exposure Base')
											 )
					ELSE null END) as ISO_EXPOSURE_BASE_TYPE ,

			(CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT  number1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type = 'Exposure Base'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type ='Exposure Base')
											 )
					ELSE null END) as EXPOSURE_UNITS_GENERAL_LIABILITY ,

			 (CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT  number1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type = 'Exposure Units - Auto Local Light'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type ='Exposure Units - Auto Local Light')
											 )
					ELSE null END) as EXPOSURE_UNITS_AUTO_LOCAL_LIGHT ,

			(CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT  number1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type = 'Exposure Units - Auto Local Medium'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type ='Exposure Units - Auto Local Medium')
											 )
					ELSE null END) as EXPOSURE_UNITS_AUTO_LOCAL_MEDIUM ,

			(CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT  number1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type =  'Exposure Units - Auto Local Heavy'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type = 'Exposure Units - Auto Local Heavy')
											 )
					ELSE null END) as EXPOSURE_UNITS_AUTO_LOCAL_HEAVY  ,

			 (CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT  number1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type =  'Exposure Units - Auto Local Extra Heavy'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type = 'Exposure Units - Auto Local Extra Heavy')
											 )
					ELSE null END) as EXPOSURE_UNITS_AUTO_LOCAL_EXTRA_HEAVY  ,

			 (CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT  number1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type = 'Exposure Units - Auto Intermediate Light'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type ='Exposure Units - Auto Intermediate Light')
											 )
					ELSE null END) as EXPOSURE_UNITS_AUTO_INTERMEDIATE_LIGHT ,

			 (CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT  number1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type = 'Exposure Units - Auto Intermediate Medium'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type ='Exposure Units - Auto Intermediate Medium')
											 )
					ELSE null END) as EXPOSURE_UNITS_AUTO_INTERMEDIATE_MEDIUM ,

			 (CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT  number1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type =  'Exposure Units - Auto Intermediate Heavy'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type = 'Exposure Units - Auto Intermediate Heavy')
											 )
					ELSE null END) as EXPOSURE_UNITS_AUTO_INTERMEDIATE_HEAVY ,

			 (CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT  number1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type =  'Exposure Units - Auto Intermediate Extra Heavy'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type = 'Exposure Units - Auto Intermediate Extra Heavy')
											 )
					ELSE null END) as EXPOSURE_UNITS_AUTO_INTERMEDIATE_EXTRA_HEAVY ,

			(CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT  number1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type = 'Exposure Units - Auto Long Haul Light'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type ='Exposure Units - Auto Long Haul Light')
											 )
					ELSE null END) as EXPOSURE_UNITS_AUTO_LONGHAUL_LIGHT ,

			(CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT  number1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type = 'Exposure Units - Auto Long Haul Medium'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type ='Exposure Units - Auto Long Haul Medium')
											 )
					ELSE null END) as EXPOSURE_UNITS_AUTO_LONGHAUL_MEDIUM ,

			(CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT  number1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type =  'Exposure Units - Auto Long Haul Heavy'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type = 'Exposure Units - Auto Long Haul Heavy')
											 )
					ELSE null END) as EXPOSURE_UNITS_AUTO_LONGHAUL_HEAVY ,

			 (CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT  number1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type =  'Exposure Units - Auto Long Haul Extra Heavy'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type = 'Exposure Units - Auto Long Haul Extra Heavy')
											 )
					ELSE null END) as EXPOSURE_UNITS_AUTO_LONGHAUL_EXTRA_HEAVY ,

			(CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT  number1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type =  'Exposure Units - Private Pass'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type = 'Exposure Units - Private Pass')
											 )
					ELSE null END) as EXPOSURE_UNITS_PRIVATE_PASS ,

			(CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT  number1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type =  'Exposure Units - Bus'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type = 'Exposure Units - Bus')
											 )
				ELSE null END) as EXPOSURE_UNITS_BUS ,

			(CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT  number1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type =  'Exposure Units - Ambulance'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type = 'Exposure Units - Ambulance')
											 )
				ELSE null END) as EXPOSURE_UNITS_AMBULANCE ,

			(CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT  number1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type =  'Exposure Units - Police'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type = 'Exposure Units - Police')
											 )
				ELSE null END) as EXPOSURE_UNITS_POLICE  ,

			(CASE WHEN DRSubAWProductLine in ('C1GL', 'C1PY', 'CPC', 'C1') THEN
									(SELECT  number1
									   FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
									   WHERE DW_POLICY_1TOM.subid = DRSubmissionID
										and DW_POLICY_1TOM.type =  'Exposure Units - Total Units'
										and DW_POLICY_1TOM.transaction_id =
										   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
											 WHERE z.subid = DRSubmissionID
											 and z.type = 'Exposure Units - Total Units')
											 )
				ELSE null END) as EXPOSURE_UNITS_TOTAL_UNITS  ,

			ISNULL((SELECT text1
					  FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
					  WHERE DW_POLICY_1TOM.subid = DRSubmissionID
					and DW_POLICY_1TOM.type =  'WageHour1'
					and DW_POLICY_1TOM.transaction_id =
					   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
						 WHERE z.subid = DRSubmissionID
						 and z.type = 'WageHour1')),'No') as WAGE_AND_HOUR_COVERAGE ,

			(SELECT number1
					  FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
					  WHERE DW_POLICY_1TOM.subid = DRSubmissionID
					and DW_POLICY_1TOM.type =  'WageHour1'
					and DW_POLICY_1TOM.transaction_id =
					   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
						 WHERE z.subid = DRSubmissionID
						 and z.type = 'WageHour1')) as WAGE_AND_HOUR_SUBLIMIT ,

			(SELECT number2
					  FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
					  WHERE DW_POLICY_1TOM.subid = DRSubmissionID
					and DW_POLICY_1TOM.type =  'WageHour1'
					and DW_POLICY_1TOM.transaction_id =
					   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
						 WHERE z.subid = DRSubmissionID
						 and z.type = 'WageHour1')) as WAGE_AND_HOUR_RETENTION ,

			(SELECT date1
					  FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
					  WHERE DW_POLICY_1TOM.subid = DRSubmissionID
					and DW_POLICY_1TOM.type =  'WageHour1'
					and DW_POLICY_1TOM.transaction_id =
					   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
						 WHERE z.subid = DRSubmissionID
						 and z.type = 'WageHour1')) as WAGE_AND_HOUR_START_DATE ,

			ISNULL((SELECT text2
					  FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
					  WHERE DW_POLICY_1TOM.subid = DRSubmissionID
					and DW_POLICY_1TOM.type =  'WageHour1'
					and DW_POLICY_1TOM.transaction_id =
					   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
						 WHERE z.subid = DRSubmissionID
						 and z.type = 'WageHour1')),'No') as WAGE_AND_HOUR_TRAINING_COMPLETE ,

			(SELECT date2
					  FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM
					  WHERE DW_POLICY_1TOM.subid = DRSubmissionID
					and DW_POLICY_1TOM.type =  'WageHour1'
					and DW_POLICY_1TOM.transaction_id =
					   (SELECT  MAX(z.transaction_id) FROM SRC_DRW_DB.dbo.DW_POLICY_1TOM z
						 WHERE z.subid = DRSubmissionID
						 and z.type = 'WageHour1')) as WAGE_AND_HOUR_TRAINING_COMPLETION_DATE,
			'NO' as DEREG_Flag
		FROM    EDW_Staging.dbo.MAP_DRW_POLICY
		WHERE	DRSubmissionID in (SELECT distinct case when LEN(subid) < 6 then REPLICATE('0',  6 - LEN(subid)) + subid else subid end FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)

			UPDATE  a 
			SET		STACKED_OVER_PLCY_NBR =  b.PolicyReferenceID
			FROM    EDW_Staging.Dragon.Policy a
			INNER JOIN EDW_Staging.dbo.MAP_DRW_POLICY b
				ON a.STACKED_OVER_SUBID = b.DRSubmissionID
				WHERE a.stacked is not null
		
			SELECT distinct policy_subid as subid
			into #temp_trx_dereg
			FROM SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC
			WHERE POLICY_PRODUCT_ID LIKE '%DEREG%'

			UPDATE a                                                                                                                                                                                                                                     
			SET DEREG_Flag = 'YES'
			FROM EDW_Staging.Dragon.Policy a
			inner join #temp_trx_dereg sub 
			on sub.subid =  (CASE	WHEN LEN(CONVERT(VARCHAR(11), a.[DRSubmissionID])) < 6 
							THEN replicate('0', 6-len(CONVERT(VARCHAR(11), a.[DRSubmissionID]))) + CONVERT(VARCHAR(11), a.[DRSubmissionID]) 
							 ELSE CONVERT(VARCHAR(11), a.[DRSubmissionID]) END)

			UPDATE a                                                                                                                                                                                                                                     
			SET DEREG_Flag = UPPER(sub.dereg)
			FROM EDW_Staging.Dragon.Policy a
			inner join SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC sub 
			on sub.subid =  (CASE	WHEN LEN(CONVERT(VARCHAR(11), a.[DRSubmissionID])) < 6 
							THEN replicate('0', 6-len(CONVERT(VARCHAR(11), a.[DRSubmissionID]))) + CONVERT(VARCHAR(11), a.[DRSubmissionID]) 
							 ELSE CONVERT(VARCHAR(11), a.[DRSubmissionID]) END)
			where a.DEREG_Flag = 'NO' and sub.dereg is not null

			UPDATE  EDW_Staging.Dragon.Policy
			SET     DatePolicyDocsIssued = ISSUEDDATE ,
			        DatePolicyDocsReceivedFromBroker = LASTSUBJRECDATE
			FROM    EDW_Staging.Dragon.Policy att
				LEFT OUTER JOIN SRC_DRW_DB.dbo.V_EDW_POLICY_ISSUANCE drw_iss ON drw_iss.subid = att.DRSubmissionID

-- POLICY_DOPUB LOOKUP from Dragon Source Table: [AW_SRC].[darwin].[DW_POLICY_DOPUB]

				TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_DOPUB

				INSERT INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_DOPUB
					 (
						   [PLCY_NBR]
						   ,[SUBID]
						   ,[DRAGON_OBJECT_ID]
						   ,[DOPUB_RET_INS_AGREEMENT_A]
						   ,[DOPUB_RET_INS_AGREEMENT_B]
						   ,[DOPUB_RET_INS_AGREEMENT_C]
						   ,[DOPUB_MAX_AGG_LMT_OF_LIAB]
						   ,[TRANSACTION_ID]
						   ,[USER_SESSION_ID]
						   ,[TIMESTAMP]
						   ,[TOTAL_ASSETS]
						   ,[TOTAL_REVENUES]
						   ,[NUMBER_OF_EMPLOYEES]
						   ,[DB_CREDIT_SCORE_1]
						   ,[DB_CREDIT_SCORE_2]
						   ,[INSURING_AGREEMENT_A]
						   ,[INSURING_AGREEMENT_B]
						   ,[INSURING_AGREEMENT_C]
						   ,[ERP_PERIOD_MONTHS]
						   ,[ERP_PCT]
						   ,[ERP_PERIOD_MONTHS_2]
						   ,[ERP_PCT_2]
						   ,[ERP_PERIOD_MONTHS_3]
						   ,[ERP_PCT_3]
						   ,[IPO_INDICATOR]
						   ,[DOPUB_IND_GROUP]
						   ,[DOPUB_SUB_IND_GROUP]
						   ,[DOPUB_DER_INV_SUBLMT]
						   ,[DOPUB_CRISIS_SUBLMT]
						   ,[DOPUB_REP_AGG_SUBLMT]
						   ,[DOPUB_REP_PER_INS_SUBLMT]
						   ,[DOPUB_ASSET_AGG_SUBLMT]
						   ,[DOPUB_ASSET_PER_INS_SUBLMT]
						   ,[DOPUB_SECURITIES_RET]
						   ,[DOPUB_MA_RET]
						   ,[DOPUB_OTHER_RET]
						   ,[GPL_INDICATOR]
						   ,[CRYPTORISK_INDICATOR]
						   ,[IPO_DESPAC_SPAC_REVERSE_MERGER]
						   
						 )
						SELECT  
							att_plcy.PolicyReferenceID as PLCY_NBR
							, st.[DOPUB_SUBID] AS SUBID
							, st.[DRAGON_OBJECT_ID]
							, st.[DOPUB_RET_INS_AGREEMENT_A]
							, st.[DOPUB_RET_INS_AGREEMENT_B]
							, st.[DOPUB_RET_INS_AGREEMENT_C]
							, st.[DOPUB_MAX_AGG_LMT_OF_LIAB]
							, st.[TRANSACTION_ID]
							, st.[USER_SESSION_ID]
							, st.[TIMESTAMP]
							, st.[TOTAL_ASSETS]
							, st.[TOTAL_REVENUES]
							, st.[NUMBER_OF_EMPLOYEES]
							, st.[DB_CREDIT_SCORE_1]
							, st.[DB_CREDIT_SCORE_2]
							, st.[INSURING_AGREEMENT_A]
							, st.[INSURING_AGREEMENT_B]
							, st.[INSURING_AGREEMENT_C]
							, st.[ERP_PERIOD_MONTHS]
							, st.[ERP_PCT]
							, st.[ERP_PERIOD_MONTHS_2]
							, st.[ERP_PCT_2]
							, st.[ERP_PERIOD_MONTHS_3]
							, st.[ERP_PCT_3]
							, st.[IPO_INDICATOR]
							, st.[DOPUB_IND_GROUP]
							, st.[DOPUB_SUB_IND_GROUP]
							, st.[DOPUB_DER_INV_SUBLMT]
							, st.[DOPUB_CRISIS_SUBLMT]
							, st.[DOPUB_REP_AGG_SUBLMT]
							, st.[DOPUB_REP_PER_INS_SUBLMT]
							, st.[DOPUB_ASSET_AGG_SUBLMT]
							, st.[DOPUB_ASSET_PER_INS_SUBLMT]
							, st.[DOPUB_SECURITIES_RET]
							, st.[DOPUB_MA_RET]
							, st.[DOPUB_OTHER_RET]
							, st.[GPL_INDICATOR]
							, st.[CRYPTORISK_INDICATOR]
						    ,st.[IPO_DESPAC_SPAC_REVERSE_MERGER]
							

						  FROM AW_SRC.darwin.DW_POLICY_DOPUB AS st 
										 LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY as att_plcy 
											ON att_plcy.DRSubmissionID = st.DOPUB_SUBID
							WHERE   st.transaction_id = ( SELECT    MAX(y.transaction_id)
											FROM      AW_SRC.darwin.DW_POLICY_DOPUB y
											WHERE     st.DOPUB_SUBID = y.DOPUB_SUBID
											)
											AND att_plcy.PolicyReferenceID IS NOT NULL


-- UPDATE  IPO_INDICATOR & GPL_INDICATOR from [dbo].[LOOKUP_DRAGON_POLICY_DOPUB]

					UPDATE  a 
					SET	IPO_INDICATOR =  b.IPO_INDICATOR,
					    GPL_INDICATOR =  b.GPL_INDICATOR,
						[IPO_DESPAC_SPAC_REVERSE_MERGER] = b.[IPO_DESPAC_SPAC_REVERSE_MERGER]
					FROM    EDW_Staging.Dragon.Policy a
					INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_DOPUB b
							ON a.DRSubmissionID = b.SUBID

-- POLICY_DOBROAD LOOKUP from Dragon Source Table: [AW_SRC].[darwin].[DW_POLICY_DOBROAD] 

 TRUNCATE TABLE [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_DOBROAD];
			 INSERT INTO [EDW_PREPROD].[dbo].[LOOKUP_DRAGON_POLICY_DOBROAD]
			   (         
 					   [PLCY_NBR]
						,[SUBID]
						,[DRAGON_OBJECT_ID]
						,[DOBROAD_MAX_AGG_LMT_OF_LIAB]
						,[TRANSACTION_ID]
						,[USER_SESSION_ID]
						,[TIMESTAMP]
						,[TOTAL_ASSETS]
						,[TOTAL_REVENUES]
						,[NUMBER_OF_EMPLOYEES]
						,[DB_CREDIT_SCORE_1]
						,[DB_CREDIT_SCORE_2]
						,[TOTAL_LIMITS_PURCHASED]
						,[IPO_INDICATOR]
						-- New Columns added

						,BOARD_ACCESS_COST_SUBLMT
						,SECOND_REINSTATED_LMT

						-- 12/20/2016
						,SUBLIMIT_ASSET_PROT_COSTS
						,SUBLIMIT_ASSET_REP_COSTS
						,ERP_CIC_1YEAR
						,ERP_CIC_3YEAR
						,ERP_CIC_6YEAR
						,ERP_CIC_10YEAR
						,ERP_CNR_1YEAR
						,ERP_CNR_3YEAR
						,ERP_CNR_6YEAR
						,ERP_CNR_10YEAR
						,SINGLE_CLAIM_LIMIT
						,EXCESS_TOT_UNDERLYING
						,FIRST_REINSTATED_LMT 
						,CRYPTORISK_INDICATOR
						,[IPO_DESPAC_SPAC_REVERSE_MERGER]						
 				)
  				SELECT
 					att_plcy.PLCY_NBR as PLCY_NBR 
 					, st.[DOBROAD_SUBID] AS [SUBID] 
 					, st.[DRAGON_OBJECT_ID]
 					, st.[DOBROAD_MAX_AGG_LMT_OF_LIAB]
 					, st.[TRANSACTION_ID]
 					, st.[USER_SESSION_ID]
 					, st.[TIMESTAMP]
 					, st.[TOTAL_ASSETS]
 					, st.[TOTAL_REVENUES]
 					, st.[NUMBER_OF_EMPLOYEES]
 					, st.[DB_CREDIT_SCORE_1]
 					, st.[DB_CREDIT_SCORE_2]
 					, st.[TOTAL_LIMITS_PURCHASED]
 					, st.[IPO_INDICATOR]
					, st.BOARD_ACCESS_COST_SUBLMT
					, st.SECOND_REINSTATED_LMT  
					, st.SUBLIMIT_ASSET_PROT_COSTS
					, st.SUBLIMIT_ASSET_REP_COSTS
					, st.ERP_CIC_1YEAR
					, st.ERP_CIC_3YEAR
					, st.ERP_CIC_6YEAR
					, st.ERP_CIC_10YEAR
					, st.ERP_CNR_1YEAR
					, st.ERP_CNR_3YEAR
					, st.ERP_CNR_6YEAR
					, st.ERP_CNR_10YEAR
					, st.SINGLE_CLAIM_LIMIT
					, st.EXCESS_TOT_UNDERLYING
					, st.FIRST_REINSTATED_LMT
					, st.CRYPTORISK_INDICATOR
					, st.[IPO_DESPAC_SPAC_REVERSE_MERGER]					

			  FROM [AW_SRC].[darwin].[DW_POLICY_DOBROAD] as st

				LEFT OUTER JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW as att_plcy 
					ON att_plcy.DR_SUBMISSIONID = st.[DOBROAD_SUBID]
					AND att_plcy.END_DATE = '12/31/9999'

				WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.TRANSACTION_ID, 0))
										FROM  [AW_SRC].[darwin].[DW_POLICY_DOBROAD] y
										WHERE st.DOBROAD_SUBID = y.DOBROAD_SUBID
							)
					AND att_plcy.PLCY_NBR IS NOT NULL ;

-- UPDATE  IPO_INDICATOR & GPL_INDICATOR from [dbo].[LOOKUP_DRAGON_POLICY_DOPUB]

					UPDATE  a 
					SET	IPO_INDICATOR =  b.IPO_INDICATOR,
						[IPO_DESPAC_SPAC_REVERSE_MERGER] = b.[IPO_DESPAC_SPAC_REVERSE_MERGER]
					FROM    EDW_Staging.Dragon.Policy a
					INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_DOBROAD b
							ON a.DRSubmissionID = b.SUBID

-- LOOKUP_DRAGON_POLICY_CASUALTY

	  	TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_CASUALTY;
 		INSERT INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_CASUALTY
 		      (
 			[PLCY_NBR]
 			     ,[SUBID]
 			     ,[DRAGON_OBJECT_ID]
 			     ,[USER_SESSION_ID]
 			     ,[TIMESTAMP]
 			     ,[LIMIT1]
 			     ,[LIMIT2]
 			     ,[LIMIT3]
 			     ,[LIMIT4]
 			     ,[LIMIT5]
 			     ,[LIMIT6]
 			     ,[ATTACHMENT1]
 			     ,[ATTACHMENT2]
 			     ,[ATTACHMENT3]
 			     ,[ATTACHMENT4]
 			     ,[ATTACHMENT5]
 			     ,[ATTACHMENT6]
 			     ,[PARTOF1]
 			     ,[PARTOF2]
 			     ,[PARTOF3]
 			     ,[PARTOF4]
 			     ,[PARTOF5]
 			     ,[PARTOF6]
 			     ,[BUFFER]
 			     ,[TRANSACTION_ID]
 			     ,[PREMIUM_PREMOPS]
 			     ,[PREMIUM_PRODUCTS]
 			     ,[PREMIUM_AUTO]
 			     ,[PREMIUM_TRIA]
 			     ,[MIN_EARN]
 			     ,[MIN_EARN_PCT]
 			     ,[UMBRELLA]
 			     ,[PRIMARY_LIMIT1]
 			     ,[PRIMARY_LIMIT2]
 			     ,[PRIMARY_LIMIT3]
 			     ,[LIMIT7]
 			     ,[LIMIT8]
 			     ,[LIMIT9]
 			     ,[LIMIT10]
 			     ,[LIMIT11]
 			     ,[DED1]
 			     ,[DED2]
 			     ,[DED3]
 			     ,[DED4]
 			     ,[DED5]
 			     ,[GROSS_SALES]
 			     ,[PREMIUM_POLLUTION]
 			     ,[PREMIUM_OTHER]
 			     ,[DED6]
 			     ,[DED7]
 			     ,[PRIMARY_LIMIT4]
 			     ,[LIMIT12]
 			     ,[POLICY_TYPE]
 			     ,[CONSTRUCTION_TYPE]
				 , FIRE_EXPOSURE_UNIT
				, POLICY_EXPOSURE_UNIT
				, MIDWIVES_EXPOSURE_UNIT
				, E_AND_O_EXPOSURE_UNIT
				, POPULATION_UNIT
				, WRAP_UP_UNIT
				, LARGE_DEDUCTIBLE_PROGRAM
				, SIR_DEDUCTIBLE_GUARANTEEDCOST

 			)
 		   SELECT
				att_plcy.PolicyReferenceID as PLCY_NBR
 				, st.[SUBID]
 				, st.[DRAGON_OBJECT_ID]
 				, st.[USER_SESSION_ID]
 				, st.[TIMESTAMP]
 				, st.[LIMIT1]
 				, st.[LIMIT2]
 				, st.[LIMIT3]
 				, st.[LIMIT4]
 				, st.[LIMIT5]
 				, st.[LIMIT6]
 				, st.[ATTACHMENT1]
 				, st.[ATTACHMENT2]
 				, st.[ATTACHMENT3]
 				, st.[ATTACHMENT4]
 				, st.[ATTACHMENT5]
 				, st.[ATTACHMENT6]
 				, st.[PARTOF1]
 				, st.[PARTOF2]
 				, st.[PARTOF3]
 				, st.[PARTOF4]
 				, st.[PARTOF5]
 				, st.[PARTOF6]
 				, st.[BUFFER]
 				, st.[TRANSACTION_ID]
 				, st.[PREMIUM_PREMOPS]
 				, st.[PREMIUM_PRODUCTS]
 				, st.[PREMIUM_AUTO]
 				, st.[PREMIUM_TRIA]
 				, st.[MIN_EARN]
 				, st.[MIN_EARN_PCT]
 				, st.[UMBRELLA]
 				, st.[PRIMARY_LIMIT1]
 				, st.[PRIMARY_LIMIT2]
 				, st.[PRIMARY_LIMIT3]
 				, st.[LIMIT7]
 				, st.[LIMIT8]
 				, st.[LIMIT9]
 				, st.[LIMIT10]
 				, st.[LIMIT11]
 				, st.[DED1]
 				, st.[DED2]
 				, st.[DED3]
 				, st.[DED4]
 				, st.[DED5]
 				, st.[GROSS_SALES]
 				, st.[PREMIUM_POLLUTION]
 				, st.[PREMIUM_OTHER]
 				, st.[DED6]
 				, st.[DED7]
 				, st.[PRIMARY_LIMIT4]
 				, st.[LIMIT12]
 				, st.[POLICY_TYPE]
 				, st.[CONSTRUCTION_TYPE]
				, st.FIRE_EXPOSURE_UNIT
				, st.POLICY_EXPOSURE_UNIT
				, st.MIDWIVES_EXPOSURE_UNIT
				, st.E_AND_O_EXPOSURE_UNIT
				, st.POPULATION_UNIT
				, st.WRAP_UP_UNIT
				, st.LARGE_DEDUCTIBLE_PROGRAM
				, st.SIR_DEDUCTIBLE_GUARANTEEDCOST
 
 			FROM AW_SRC.darwin.DW_POLICY_CASUALTY as st
 				LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY as att_plcy 
 						ON att_plcy.DRSubmissionID = st.SUBID
 				
 			WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.TRANSACTION_ID, 0))
 											FROM  AW_SRC.darwin.DW_POLICY_CASUALTY y
 											WHERE st.SUBID = y.SUBID
 								)
 						AND att_plcy.PolicyReferenceID IS NOT NULL ;

-- UPDATE  [LARGE_DEDUCTIBLE_PROGRAM] & [SIR_DEDUCTIBLE_GUARANTEEDCOST] from [dbo].[LOOKUP_DRAGON_POLICY_CASUALTY] 

					UPDATE  a 
						SET	LARGE_DEDUCTIBLE_PROGRAM =  b.LARGE_DEDUCTIBLE_PROGRAM,
						SIR_DEDUCTIBLE_GUARANTEEDCOST = b.SIR_DEDUCTIBLE_GUARANTEEDCOST
					FROM    EDW_Staging.Dragon.Policy a
					INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_CASUALTY b
							ON a.DRSubmissionID = b.SUBID

-- POLICY_LPL lookup from Dragon Source Table: [AW_SRC].[darwin].[DW_POLICY_LPL]

				TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_LPL
				INSERT INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_LPL
						   ([PLCY_NBR]
						   ,[SUBID]
						   ,[LPL_LIMIT_OF_LIABILITY]
						   ,[LPL_RETENTION]
						   ,[DRAGON_OBJECT_ID]
						   ,[USER_SESSION_ID]
						   ,[TRANSACTION_ID]
						   ,[TIMESTAMP]
						   ,[LPL_AGG_LIMIT_OF_LIABILITY]
						   ,[LAWYERS_WITH_0_YEAR_PRIOR_ACTS]
						   ,[LAWYERS_WITH_1_YEAR_PRIOR_ACTS]
						   ,[LAWYERS_WITH_2_YEAR_PRIOR_ACTS]
						   ,[LAWYERS_WITH_3_YEAR_PRIOR_ACTS]
						   ,[LAWYERS_WITH_4_YEAR_PRIOR_ACTS]
						   ,[TOTAL_NUMBER_OF_LAWYERS]
						   ,[CLAIMS_FACTOR]
						   ,[RISK_MODIFIER]
						   ,[LPL_RETENTION_STRUCTURE]
						   ,[LPL_AGG_RETENTION]
						   ,[LPL_MAINT_RETENTION]
						   ,[LPL_TITLE_PERCLAIM_LIMIT]
						   ,[LPL_TITLE_AGG_LIMIT]
						   ,[LPL_TITLE_COVERAGE]
						   ,[LPL_TITLE_PREMIUM]
						   ,[LAWYERS_WITH_5_YEAR_PRIOR_ACTS]
						   ,[EARLY_REPORTED_DEDUCTIBLE]
						   ,[LAWYERS_WITH_6_YEAR_PRIOR_ACTS]
						   ,[LAWYERS_WITH_7_YEAR_PRIOR_ACTS]
						   ,[LAWYERS_WITH_8_YEAR_PRIOR_ACTS]
						   ,[LPL_LIMIT_OF_LIABILITY_ERP_IND]
						   ,[LPL_LIMIT_OF_LIABILITY_ERP_AGG]
						   ,[EXP_PER_CLAIM_LIMIT]
						   ,[EXP_AGG_LIMIT]
						   ,[EXP_PER_CLAIM_RETENTION]
						   ,[EXP_AGG_RETENTION]
						   ,[EXP_PREMIUM]
						   ,[EX_CARRIER]
						   ,[TOTAL_NUMBER_OF_ATTORNEYS]
						   ,[TOTAL_NUMBER_OF_NON_ATTORNEYS]
						   ,[TIER]
						   ,[RETAIL_AGENCY]
						   ,[RETAIL_AGENCY_ID]
						   ,[TIER_AOP]
						   ,[TIER_BI_CLASS_ACTION]
						   ,[TIER_BI_MED_MAL]
						   ,[TIER_CLAIMS]
						   ,[TIER_CLIENT_CONCENTRATION]
						   ,[TIER_DISCIPLINARY_ACTIONS_A]
						   ,[TIER_DISCIPLINARY_ACTIONS_B]
						   ,[TIER_DISCIPLINARY_ACTIONS_C]
						   ,[TIER_DUAL_CAPACITY]
						   ,[TIER_FEE_SUITS]
						   ,[TIER_MAX_CLAIM]
						   ,[TIER_NUMBER_ATTORNEYS]
						   ,[TIER_OFFICE_LOCATIONS]
						   ,[TIER_OVERDUE_BILLING]
						   ,[TIER_PLAINT_LIT_CLASS_ACTION]
						   ,[TIER_PLAINT_LIT_MED_MAL]
						   ,[TIER_STAFF_TO_ATTY_RATIO]
						   ,[LAWYER_PRIOR_PART_TIME]
						   ,[LAWYER_PRIOR_FULL_TIME]
						   ,[TIER_TOTAL_REVENUE]
						   ,[TIER_YEARS_EXPERIENCE]
						   ,[TIER_OVERALL]
						   ,[CAREER_COVERAGE]
						   ,[SUPPL_PRIV_LIMIT]
						   ,[SUPPL_PRIV_RETEN]
						   ,[NON_PROF_DO_LIMIT]
						   ,[NON_PROF_DO_RETEN]
						   ,[NON_PROF_DO_LIMIT_AGG]
						   ,[TIER_CRIMINAL]
						   ,[TIER_DISCIPLINARY_ACTIONS_D]
						   ,[TIER_REVENUE_PER_ATTORNEY]
						   ,[LAWYERS_W_1_YEAR_PRIOR_A_EXP]
						   ,[LAWYERS_W_2_YEAR_PRIOR_A_EXP]
						   ,[LAWYERS_W_3_YEAR_PRIOR_A_EXP]
						   ,[LAWYERS_W_4_YEAR_PRIOR_A_EXP]
						   ,[LAWYERS_W_5_YEAR_PRIOR_A_EXP]
						   ,[LAWYERS_W_6_YEAR_PRIOR_A_EXP]
						   ,[LAWYERS_W_7_YEAR_PRIOR_A_EXP]
						   ,[LAWYERS_W_8_YEAR_PRIOR_A_EXP]
						   ,[LAWYERS_W_CAREER_EXP]
						   ,[NO_PRO_DO_CLM_LMT_EACH_EVERY]
						   ,[NO_PRO_DO_CLM_LMT_ALL]
						   ,[NO_PRO_DO_RET_LMT_EACH_EVERY]
						   ,[PERSONAL_ERNGS_LIMIT_ALL]
						   ,[PERSONAL_ERNGS_LOST_EACH_DAY]
						   ,[PERSONAL_ERNGS_LOST_PER_CLM]
						   ,[DISCIPLIN_PROCEEDNG_LMT_EACH]
						   ,[DISCIPLIN_PROCEEDNG_LMT_ALL]
						   ,[SUBPOENA_EXPENSE_LIMIT]
						   ,[ATTORNEY_COUNT]
						   ,[ALA]
						   ,[ALA_ACCOUNT_TYPE])
				SELECT 
				    att_plcy.PolicyReferenceID as PLCY_NBR
					, st.[LPL_SUBID]
					, st.[LPL_LIMIT_OF_LIABILITY]
					, st.[LPL_RETENTION]
					, st.[DRAGON_OBJECT_ID]
					, st.[USER_SESSION_ID]
					, st.[TRANSACTION_ID]
					, st.[TIMESTAMP]
					, st.[LPL_AGG_LIMIT_OF_LIABILITY]
					, st.[LAWYERS_WITH_0_YEAR_PRIOR_ACTS]
					, st.[LAWYERS_WITH_1_YEAR_PRIOR_ACTS]
					, st.[LAWYERS_WITH_2_YEAR_PRIOR_ACTS]
					, st.[LAWYERS_WITH_3_YEAR_PRIOR_ACTS]
					, st.[LAWYERS_WITH_4_YEAR_PRIOR_ACTS]
					, st.[TOTAL_NUMBER_OF_LAWYERS]
					, st.[CLAIMS_FACTOR]
					, st.[RISK_MODIFIER]
					, st.[LPL_RETENTION_STRUCTURE]
					, st.[LPL_AGG_RETENTION]
					, st.[LPL_MAINT_RETENTION]
					, st.[LPL_TITLE_PERCLAIM_LIMIT]
					, st.[LPL_TITLE_AGG_LIMIT]
					, st.[LPL_TITLE_COVERAGE]
					, st.[LPL_TITLE_PREMIUM]
					, st.[LAWYERS_WITH_5_YEAR_PRIOR_ACTS]
					, st.[EARLY_REPORTED_DEDUCTIBLE]
					, st.[LAWYERS_WITH_6_YEAR_PRIOR_ACTS]
					, st.[LAWYERS_WITH_7_YEAR_PRIOR_ACTS]
					, st.[LAWYERS_WITH_8_YEAR_PRIOR_ACTS]
					, st.[LPL_LIMIT_OF_LIABILITY_ERP_IND]
					, st.[LPL_LIMIT_OF_LIABILITY_ERP_AGG]
					, st.[EXP_PER_CLAIM_LIMIT]
					, st.[EXP_AGG_LIMIT]
					, st.[EXP_PER_CLAIM_RETENTION]
					, st.[EXP_AGG_RETENTION]
					, st.[EXP_PREMIUM]
					, st.[EX_CARRIER]
					, st.[TOTAL_NUMBER_OF_ATTORNEYS]
					, st.[TOTAL_NUMBER_OF_NON_ATTORNEYS]
					, st.[TIER]
					, st.[RETAIL_AGENCY]
					, st.[RETAIL_AGENCY_ID]
					, st.[TIER_AOP]
					, st.[TIER_BI_CLASS_ACTION]
					, st.[TIER_BI_MED_MAL]
					, st.[TIER_CLAIMS]
					, st.[TIER_CLIENT_CONCENTRATION]
					, st.[TIER_DISCIPLINARY_ACTIONS_A]
					, st.[TIER_DISCIPLINARY_ACTIONS_B]
					, st.[TIER_DISCIPLINARY_ACTIONS_C]
					, st.[TIER_DUAL_CAPACITY]
					, st.[TIER_FEE_SUITS]
					, st.[TIER_MAX_CLAIM]
					, st.[TIER_NUMBER_ATTORNEYS]
					, st.[TIER_OFFICE_LOCATIONS]
					, st.[TIER_OVERDUE_BILLING]
					, st.[TIER_PLAINT_LIT_CLASS_ACTION]
					, st.[TIER_PLAINT_LIT_MED_MAL]
					, st.[TIER_STAFF_TO_ATTY_RATIO]
					, st.[LAWYER_PRIOR_PART_TIME]
					, st.[LAWYER_PRIOR_FULL_TIME]
					, st.[TIER_TOTAL_REVENUE]
					, st.[TIER_YEARS_EXPERIENCE]
					, st.[TIER_OVERALL]
					, st.[CAREER_COVERAGE]
					, st.[SUPPL_PRIV_LIMIT]
					, st.[SUPPL_PRIV_RETEN]
					, st.[NON_PROF_DO_LIMIT]
					, st.[NON_PROF_DO_RETEN]
					, st.[NON_PROF_DO_LIMIT_AGG]
					, st.[TIER_CRIMINAL]
					, st.[TIER_DISCIPLINARY_ACTIONS_D]
					, st.[TIER_REVENUE_PER_ATTORNEY]
					, st.[LAWYERS_W_1_YEAR_PRIOR_A_EXP]
					, st.[LAWYERS_W_2_YEAR_PRIOR_A_EXP]
					, st.[LAWYERS_W_3_YEAR_PRIOR_A_EXP]
					, st.[LAWYERS_W_4_YEAR_PRIOR_A_EXP]
					, st.[LAWYERS_W_5_YEAR_PRIOR_A_EXP]
					, st.[LAWYERS_W_6_YEAR_PRIOR_A_EXP]
					, st.[LAWYERS_W_7_YEAR_PRIOR_A_EXP]
					, st.[LAWYERS_W_8_YEAR_PRIOR_A_EXP]
					, st.[LAWYERS_W_CAREER_EXP]
					, st.[NO_PRO_DO_CLM_LMT_EACH_EVERY]
					, st.[NO_PRO_DO_CLM_LMT_ALL]
					, st.[NO_PRO_DO_RET_LMT_EACH_EVERY]
					, st.[PERSONAL_ERNGS_LIMIT_ALL]
					, st.[PERSONAL_ERNGS_LOST_EACH_DAY]
					, st.[PERSONAL_ERNGS_LOST_PER_CLM]
					, st.[DISCIPLIN_PROCEEDNG_LMT_EACH]
					, st.[DISCIPLIN_PROCEEDNG_LMT_ALL]
					, st.[SUBPOENA_EXPENSE_LIMIT]
					, st.[ATTORNEY_COUNT]
					, st.[ALA]
					, st.[ALA_ACCOUNT_TYPE]

				FROM AW_SRC.darwin.DW_POLICY_LPL as st

					LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY as att_plcy 
						ON att_plcy.DRSubmissionID = st.LPL_SUBID
				WHERE   
					st.transaction_id = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
							FROM  AW_SRC.darwin.DW_POLICY_LPL y
							WHERE st.LPL_SUBID = y.LPL_SUBID 
						) AND
						att_plcy.PolicyReferenceID IS NOT NULL ; 

			UPDATE  att_plcy 
			SET	NumLawyers = round(source.TOTAL_NUMBER_OF_LAWYERS, 0)
			FROM EDW_Staging.Dragon.Policy AS att_plcy
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_LPL AS source
					ON att_plcy.DRSubmissionID = source.SUBID

-- Update IM construction type and protection class

	TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_IMBR;
	INSERT INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_IMBR
           (
			[PLCY_NBR]
           ,[SUBID]
           ,[DRAGON_OBJECT_ID]
           ,[USER_SESSION_ID]
           ,[TRANSACTION_ID]
           ,[TIMESTAMP]
           ,[CAT_LIMIT]
           ,[THIRTYDAY_LIMIT]
           ,[ADDL_CONST_EXP_LIMIT]
           ,[ADDL_DEBRIS_LIMIT]
           ,[BUILDING_MATERIALS_LIMIT]
           ,[DIC_ADDL_CONST_EXP_LIMIT]
           ,[DIC_ADDL_SOFT_COST_30DAY_LIMIT]
           ,[DIC_ADDL_SOFT_COST_OCC_LIMIT]
           ,[DIC_EARTH_ADDL_CONST_EXP_LIMIT]
           ,[DIC_EARTH_ADDL_SOFT_COST_LIMIT]
           ,[DIC_EARTH_INCOME_COV_LIMIT]
           ,[DIC_EARTH_RENTAL_INCOME_LIMIT]
           ,[DIC_FLOOD_ADDL_CONST_EXP_LIMIT]
           ,[DIC_FLOOD_ADDL_SOFT_COST_LIMIT]
           ,[DIC_FLOOD_INCOME_COV_LIMIT]
           ,[DIC_FLOOD_RENTAL_INCOME_LIMIT]
           ,[DIC_INCOME_COVERAGE_LIMIT]
           ,[DIC_RENTAL_INCOME_LIMIT]
           ,[EARTHQUAKE_BUILDING_LIMIT]
           ,[EARTHQUAKE_CAT_LIMIT]
           ,[EARTHQUAKE_OCC_LIMIT]
           ,[EMERGENCY_REMOVAL_EXP_LIMIT]
           ,[EXISTING_BUILDING_LIMIT]
           ,[EXPEDITING_EXPENSES_LIMIT]
           ,[EXPENSES_REERECT_SCAF_LIMIT]
           ,[FLOOD_BUILDING_LIMIT]
           ,[FLOOD_CAT_LIMIT]
           ,[FLOOD_OCC_LIMIT]
           ,[FIRE_DEP_SERVICE_CHARGES_LIMIT]
           ,[FRAUD_DECEIT_LIMIT]
           ,[GENERAL_ADMIN_EXPENSES_LIMIT]
           ,[INCOME_COV_30DAY_LIMIT]
           ,[INCOME_COV_OCC_LIMIT]
           ,[OCC_LIMIT]
           ,[ORDINANCE_LAW_REPAIR_LIMIT]
           ,[PERSONAL_PROPERTY_LIMIT]
           ,[RENTAL_INCOME_30DAY_LIMIT]
           ,[RENTAL_INCOME_OCC_LIMIT]
           ,[REWARDS_LIMIT]
           ,[SEWER_BACKUP_LIMIT]
           ,[SEWER_BACKUP_COV_LIMIT]
           ,[TEMP_STORAGE_LOC_LIMIT]
           ,[TRANSIT_LIMIT]
           ,[TREES_SHRUBS_PLANTS_LIMIT]
           ,[WATERBORNE_PROPERTY_LIMIT]
           ,[PHYSICAL_DAMAGE_LIMIT]
           ,[JOBSITE_LIMIT]
           ,[AOP_DED_PCT]
           ,[EARTH_A_DED_PCT]
           ,[EARTH_B_DED_PCT]
           ,[FLOOD_A_DED_PCT]
           ,[FLOOD_B_DED_PCT]
           ,[FLOOD_C_DED_PCT]
           ,[WIND_A_DED_PCT]
           ,[WIND_B_DED_PCT]
           ,[AOP_DED]
           ,[WIND_DED]
           ,[EARTH_A_DED]
           ,[EARTH_B_DED]
           ,[FLOOD_A_DED]
           ,[FLOOD_B_DED]
           ,[FLOOD_C_DED]
           ,[WIND_A_DED]
           ,[WIND_B_DED]
           ,[EQUIP_BREAK_TESTING_DED]
           ,[QUOTA_SHARE_LIMIT]
           ,[IM7055]
           ,[IM7059]
           ,[IM7062]
           ,[IM7080]
           ,[IM7086]
           ,[IM7095]
           ,[AOP_PREMIUM]
           ,[GREEN_BUILDING_PREMIUM]
           ,[FLOOD_PREMIUM]
           ,[EARTHQUAKE_PREMIUM]
           ,[WIND_PREMIUM]
           ,[DIC_PREMIUM]
           ,[TERRORISM_PREMIUM]
           ,[POLLUTANT_CLEANUP_LIMIT]
           ,[POLLUTANTS_LIMIT]
           ,[PROPERTY_DAMAGE_LIMIT]
           ,[DIC_WAITING_PERIOD_DAYS]
           ,[EMERGENCY_REMOVAL_DAYS]
           ,[INTER_CIVIL_AUTH_WEEKS]
           ,[LIMITED_FUNGS_COV_DAYS]
           ,[WAITING_PERIOD_DAYS]
           ,[RATE_FACTOR_BASIC_LOAD]
           ,[RATE_FACTOR_DIC]
           ,[RATE_FACTOR_EARTH_LOAD]
           ,[RATE_FACTOR_FLOOD_LOAD]
           ,[RATE_FACTOR_GREEN_BUILD]
           ,[RATE_FACTOR_HIST_PRES]
           ,[LIMIT_OF_INSURANCE]
           ,[DIC_DED_DAYS]
           ,[RATE_FACTOR_CRANE]
           ,[RATE_FACTOR_ASPHALT]
           ,[RATE_FACTOR_TOOLS]
           ,[RATE_FACTOR_WATERBORNE]
           ,[RATE_FACTOR_TRAILER]
           ,[RATE_FACTOR_EQUIPMENT]
           ,[RATE_FACTOR_RENTAL]
           ,[RATE_FACTOR_COMPOSITE]
           ,[RATE_FACTOR_LEASED]
           ,[RATE_FACTOR_INCOME]
           ,[RATE_FACTOR_LOSS_COST]
           ,[RATE_FACTOR_IRPM]
           ,[EQUIP_LIMIT]
           ,[EQUIP_LEASED_OTHERS_LIMIT]
           ,[EQUIP_LOANED_OTHERS_LIMIT]
           ,[TRAILER_ONE_TRAILER_LIMIT]
           ,[TRAILER_ONE_LOSS_LIMIT]
           ,[EMPLOYEE_TOOLS_LIMIT]
           ,[FIRE_EXTINGUISHER_LIMIT]
           ,[RENTAL_REIMBURSE_LIMIT]
           ,[SPARE_PARTS_LIMIT]
           ,[CE_REP_RATE_LIMIT]
           ,[CE_DEP_PREM_LIMIT]
           ,[CE_MIN_PREM_LIMIT]
           ,[LEASED_FROM_REP_RATE_LIMIT]
           ,[LEASED_FROM_DEP_PREM_LIMIT]
           ,[LEASED_FROM_MIN_PREM_LIMIT]
           ,[LEASED_TO_REP_RATE_LIMIT]
           ,[LEASED_TO_DEP_PREM_LIMIT]
           ,[LEASED_TO_MIN_PREM_LIMIT]
           ,[FLAT_DED]
           ,[DED_PCT]
           ,[MAX_DED]
           ,[MIN_DED]
           ,[IM7007]
           ,[IM7032]
           ,[IM7033]
           ,[CO1072]
           ,[IM7032_INCOME_COV_LIMIT]
           ,[CLASSIFICATION]
           ,[AAIS_FREEFORM]
           ,[FF_PARTICIPATION_LIMIT]
           ,[FF_LIMITS_OF_INSURANCE]
           ,[FF_EQ_PARTICIPATION_LIMIT]
           ,[FF_EQ_LIMITS_OF_INSURANCE]
           ,[FF_EQ_EXCESS_OF_LIMIT]
           ,[FF_FLOOD_PARTICIPATION_LIMIT]
           ,[FF_FLOOD_LIMITS_OF_INSURANCE]
           ,[FF_FLOOD_EXCESS_OF_LIMIT]
           ,[FF_WIND_PARTICIPATION_LIMIT]
           ,[FF_WIND_LIMITS_OF_INSURANCE]
           ,[FF_WIND_EXCESS_OF_LIMIT]
           ,[FF_OTHER_PARTICIPATION_LIMIT]
           ,[FF_OTHER_LIMITS_OF_INSURANCE]
           ,[FF_OTHER_EXCESS_OF_LIMIT]
	   ,TOTAL_LAYER_LMT 
	   , CONSTRUCTION_TYPE
	   , PROTECTION_CLASS
	  )
	SELECT 	   att_plcy.PolicyReferenceID as PLCY_NBR
				  , st.[SUBID]
				  , st.[DRAGON_OBJECT_ID]
				  , st.[USER_SESSION_ID]
				  , st.[TRANSACTION_ID]
				  , st.[TIMESTAMP]
				  , st.[CAT_LIMIT]
				  , st.[THIRTYDAY_LIMIT]
				  , st.[ADDL_CONST_EXP_LIMIT]
				  , st.[ADDL_DEBRIS_LIMIT]
				  , st.[BUILDING_MATERIALS_LIMIT]
				  , st.[DIC_ADDL_CONST_EXP_LIMIT]
				  , st.[DIC_ADDL_SOFT_COST_30DAY_LIMIT]
				  , st.[DIC_ADDL_SOFT_COST_OCC_LIMIT]
				  , st.[DIC_EARTH_ADDL_CONST_EXP_LIMIT]
				  , st.[DIC_EARTH_ADDL_SOFT_COST_LIMIT]
				  , st.[DIC_EARTH_INCOME_COV_LIMIT]
				  , st.[DIC_EARTH_RENTAL_INCOME_LIMIT]
				  , st.[DIC_FLOOD_ADDL_CONST_EXP_LIMIT]
				  , st.[DIC_FLOOD_ADDL_SOFT_COST_LIMIT]
				  , st.[DIC_FLOOD_INCOME_COV_LIMIT]
				  , st.[DIC_FLOOD_RENTAL_INCOME_LIMIT]
				  , st.[DIC_INCOME_COVERAGE_LIMIT]
				  , st.[DIC_RENTAL_INCOME_LIMIT]
				  , st.[EARTHQUAKE_BUILDING_LIMIT]
				  , st.[EARTHQUAKE_CAT_LIMIT]
				  , st.[EARTHQUAKE_OCC_LIMIT]
				  , st.[EMERGENCY_REMOVAL_EXP_LIMIT]
				  , st.[EXISTING_BUILDING_LIMIT]
				  , st.[EXPEDITING_EXPENSES_LIMIT]
				  , st.[EXPENSES_REERECT_SCAF_LIMIT]
				  , st.[FLOOD_BUILDING_LIMIT]
				  , st.[FLOOD_CAT_LIMIT]
				  , st.[FLOOD_OCC_LIMIT]
				  , st.[FIRE_DEP_SERVICE_CHARGES_LIMIT]
				  , st.[FRAUD_DECEIT_LIMIT]
				  , st.[GENERAL_ADMIN_EXPENSES_LIMIT]
				  , st.[INCOME_COV_30DAY_LIMIT]
				  , st.[INCOME_COV_OCC_LIMIT]
				  , st.[OCC_LIMIT]
				  , st.[ORDINANCE_LAW_REPAIR_LIMIT]
				  , st.[PERSONAL_PROPERTY_LIMIT]
				  , st.[RENTAL_INCOME_30DAY_LIMIT]
				  , st.[RENTAL_INCOME_OCC_LIMIT]
				  , st.[REWARDS_LIMIT]
				  , st.[SEWER_BACKUP_LIMIT]
				  , st.[SEWER_BACKUP_COV_LIMIT]
				  , st.[TEMP_STORAGE_LOC_LIMIT]
				  , st.[TRANSIT_LIMIT]
				  , st.[TREES_SHRUBS_PLANTS_LIMIT]
				  , st.[WATERBORNE_PROPERTY_LIMIT]
				  , st.[PHYSICAL_DAMAGE_LIMIT]
				  , st.[JOBSITE_LIMIT]
				  , st.[AOP_DED_PCT]
				  , st.[EARTH_A_DED_PCT]
				  , st.[EARTH_B_DED_PCT]
				  , st.[FLOOD_A_DED_PCT]
				  , st.[FLOOD_B_DED_PCT]
				  , st.[FLOOD_C_DED_PCT]
				  , st.[WIND_A_DED_PCT]
				  , st.[WIND_B_DED_PCT]
				  , st.[AOP_DED]
				  , st.[WIND_DED]
				  , st.[EARTH_A_DED]
				  , st.[EARTH_B_DED]
				  , st.[FLOOD_A_DED]
				  , st.[FLOOD_B_DED]
				  , st.[FLOOD_C_DED]
				  , st.[WIND_A_DED]
				  , st.[WIND_B_DED]
				  , st.[EQUIP_BREAK_TESTING_DED]
				  , st.[QUOTA_SHARE_LIMIT]
				  , st.[IM7055]
				  , st.[IM7059]
				  , st.[IM7062]
				  , st.[IM7080]
				  , st.[IM7086]
				  , st.[IM7095]
				  , st.[AOP_PREMIUM]
				  , st.[GREEN_BUILDING_PREMIUM]
				  , st.[FLOOD_PREMIUM]
				  , st.[EARTHQUAKE_PREMIUM]
				  , st.[WIND_PREMIUM]
				  , st.[DIC_PREMIUM]
				  , st.[TERRORISM_PREMIUM]
				  , st.[POLLUTANT_CLEANUP_LIMIT]
				  , st.[POLLUTANTS_LIMIT]
				  , st.[PROPERTY_DAMAGE_LIMIT]
				  , st.[DIC_WAITING_PERIOD_DAYS]
				  , st.[EMERGENCY_REMOVAL_DAYS]
				  , st.[INTER_CIVIL_AUTH_WEEKS]
				  , st.[LIMITED_FUNGS_COV_DAYS]
				  , st.[WAITING_PERIOD_DAYS]
				  , st.[RATE_FACTOR_BASIC_LOAD]
				  , st.[RATE_FACTOR_DIC]
				  , st.[RATE_FACTOR_EARTH_LOAD]
				  , st.[RATE_FACTOR_FLOOD_LOAD]
				  , st.[RATE_FACTOR_GREEN_BUILD]
				  , st.[RATE_FACTOR_HIST_PRES]
				  , st.[LIMIT_OF_INSURANCE]
				  , st.[DIC_DED_DAYS]
				  , st.[RATE_FACTOR_CRANE]
				  , st.[RATE_FACTOR_ASPHALT]
				  , st.[RATE_FACTOR_TOOLS]
				  , st.[RATE_FACTOR_WATERBORNE]
				  , st.[RATE_FACTOR_TRAILER]
				  , st.[RATE_FACTOR_EQUIPMENT]
				  , st.[RATE_FACTOR_RENTAL]
				  , st.[RATE_FACTOR_COMPOSITE]
				  , st.[RATE_FACTOR_LEASED]
				  , st.[RATE_FACTOR_INCOME]
				  , st.[RATE_FACTOR_LOSS_COST]
				  , st.[RATE_FACTOR_IRPM]
				  , st.[EQUIP_LIMIT]
				  , st.[EQUIP_LEASED_OTHERS_LIMIT]
				  , st.[EQUIP_LOANED_OTHERS_LIMIT]
				  , st.[TRAILER_ONE_TRAILER_LIMIT]
				  , st.[TRAILER_ONE_LOSS_LIMIT]
				  , st.[EMPLOYEE_TOOLS_LIMIT]
				  , st.[FIRE_EXTINGUISHER_LIMIT]
				  , st.[RENTAL_REIMBURSE_LIMIT]
				  , st.[SPARE_PARTS_LIMIT]
				  , st.[CE_REP_RATE_LIMIT]
				  , st.[CE_DEP_PREM_LIMIT]
				  , st.[CE_MIN_PREM_LIMIT]
				  , st.[LEASED_FROM_REP_RATE_LIMIT]
				  , st.[LEASED_FROM_DEP_PREM_LIMIT]
				  , st.[LEASED_FROM_MIN_PREM_LIMIT]
				  , st.[LEASED_TO_REP_RATE_LIMIT]
				  , st.[LEASED_TO_DEP_PREM_LIMIT]
				  , st.[LEASED_TO_MIN_PREM_LIMIT]
				  , st.[FLAT_DED]
				  , st.[DED_PCT]
				  , st.[MAX_DED]
				  , st.[MIN_DED]
				  , st.[IM7007]
				  , st.[IM7032]
				  , st.[IM7033]
				  , st.[CO1072]
				  , st.[IM7032_INCOME_COV_LIMIT]
				  , st.[CLASSIFICATION]
				  , st.[AAIS_FREEFORM]
				  , st.[FF_PARTICIPATION_LIMIT]
				  , st.[FF_LIMITS_OF_INSURANCE]
				  , st.[FF_EQ_PARTICIPATION_LIMIT]
				  , st.[FF_EQ_LIMITS_OF_INSURANCE]
				  , st.[FF_EQ_EXCESS_OF_LIMIT]
				  , st.[FF_FLOOD_PARTICIPATION_LIMIT]
				  , st.[FF_FLOOD_LIMITS_OF_INSURANCE]
				  , st.[FF_FLOOD_EXCESS_OF_LIMIT]
				  , st.[FF_WIND_PARTICIPATION_LIMIT]
				  , st.[FF_WIND_LIMITS_OF_INSURANCE]
				  , st.[FF_WIND_EXCESS_OF_LIMIT]
				  , st.[FF_OTHER_PARTICIPATION_LIMIT]
				  , st.[FF_OTHER_LIMITS_OF_INSURANCE]
				  , st.[FF_OTHER_EXCESS_OF_LIMIT]
				  , st.TOTAL_LAYER_LMT 
				  , st.CONSTRUCTION_TYPE
				  , st.PROTECTION_CLASS

			  FROM AW_SRC.darwin.DW_POLICY_IMBR as st
				LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY as att_plcy 
						ON att_plcy.DRSubmissionID = st.SUBID
				WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.transaction_id, 0))
								FROM  AW_SRC.darwin.DW_POLICY_IMBR y
								WHERE st.SUBID = y.SUBID
							)
						AND att_plcy.PolicyReferenceID IS NOT NULL ;

			TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_IMCOP;
			INSERT INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_IMCOP
				   ([PLCY_NBR]
				   ,[SUBID]
				   ,[DRAGON_OBJECT_ID]
				   ,[USER_SESSION_ID]
				   ,[TRANSACTION_ID]
				   ,[TIMESTAMP]
				   ,[ACCOUNTS_RECEIVABLE_LIMIT]
				   ,[AUTOMATIC_INCREASE_PCT]
				   ,[BLANKET_REFRIDGERATION]
				   ,[BLANKET_SELLING_PRICE_VAL]
				   ,[BRANDS_LABEL_EXPENSE_LIMIT]
				   ,[BREAKDOWN_MALFUNCTION_FAILURE]
				   ,[BUILDING_PROPERTY_LIMIT]
				   ,[BUSINESS_PERSONAL_PROP_LIMIT]
				   ,[COMBINED_BLANKET_LIMIT]
				   ,[CONSEQUENTIAL_LOSS_LIMIT]
				   ,[CONTRACT_PENALTY_12_MON_LIMIT]
				   ,[CONTRACT_PENALTY_ONE_OCC_LIMIT]
				   ,[COVERAGE_OPTIONS]
				   ,[DAMAGE_FROM_THEFT_LIMIT]
				   ,[DEDUCTIBLE]
				   ,[DEPENDENT_LOCATIONS_LIMIT]
				   ,[EARTHQUAKE_AGG_LIMIT]
				   ,[EARTHQUAKE_BLANKET_CAT_LIMIT]
				   ,[EARTHQUAKE_BLANKET_DED]
				   ,[EARTHQUAKE_COVERAGE]
				   ,[EARTHQUAKE_OCC_LIMIT]
				   ,[EARTHQUAKE_SCHEDULED_CAT_LIMIT]
				   ,[EARTHQUAKE_SCHEDULED_DED]
				   ,[EB_EXPEDITING_EXPENSE_LIMIT]
				   ,[EB_INCOME_COVERAGE_OPTIONS]
				   ,[EB_INCOME_COVERAGES_COINS]
				   ,[EB_INCOME_COVERAGES_DED]
				   ,[EB_INCOME_COVERAGES_LIMIT]
				   ,[EB_OFF_PREMISES_UTILITY_LIMIT]
				   ,[EB_ORDINANCE_OR_LAW_INC_LIMIT]
				   ,[EB_ORDINANCE_OR_LAW_UND_LIMIT]
				   ,[EB_PERIOD_LOSS_EXT_DAYS]
				   ,[EB_POLLUTANTS_LIMIT]
				   ,[EB_PROPERTY_COVERAGES_DED]
				   ,[EB_PROPERTY_DAMAGE_COINSURANCE]
				   ,[EB_PROPERTY_DAMAGE_LIMIT]
				   ,[ELECTRICAL_MAGNETIC_LIMIT]
				   ,[EQUIPMENT_BREAKDOWN_COVERAGE]
				   ,[FINE_ARTS_LIMIT]
				   ,[FLOOD_AGG_LIMIT]
				   ,[FLOOD_BLANKET_CAT_LIMIT]
				   ,[FLOOD_BLANKET_DED]
				   ,[FLOOD_COVERAGE]
				   ,[FLOOD_OCC_LIMIT]
				   ,[FLOOD_SCHEDULED_CAT_LIMIT]
				   ,[FLOOD_SCHEDULED_DED]
				   ,[IC_COINSURANCE]
				   ,[IC_COVERAGE_OPTIONS]
				   ,[IC_MONTHLY_LIMITATION]
				   ,[IC_NEWLY_BUILT_LIMIT]
				   ,[IC_OFF_PREMISES_UTILITY_LIMIT]
				   ,[IC_OVERHEAD_TRANS_LINES_EXC]
				   ,[IC_POLLUTANTS_CLEANUP_LIMIT]
				   ,[IC_PROPERTY_IN_TRANSIT_LIMIT]
				   ,[IC_VIRUS_12_MONTH_LIMIT]
				   ,[IC_VIRUS_ONE_OCC_LIMIT]
				   ,[IC_VIRUS_WAITING_PERIOD]
				   ,[IC_WAITING_PERIOD]
				   ,[INCOME_COVERAGE_PART_COVERAGE]
				   ,[INVENTORY_APPRAISAL_EXP_LIMIT]
				   ,[LOCATION_LIMIT]
				   ,[LOCATIONS_ELECT_NOT_DESC_LIMIT]
				   ,[NEWLY_BUILT_LIMIT]
				   ,[OFF_PREMISES_COMPUTERS_LIMIT]
				   ,[OFF_PREMISES_UTILITY_LIMIT]
				   ,[ORDINANCE_OR_LAW_UND_LIMIT]
				   ,[OVERHEAD_TRANS_LINES_EXC]
				   ,[PERIOD_LOSS_EXT_DAYS]
				   ,[PERSONAL_EFFECTS_LIMIT]
				   ,[POWER_DISRUPTION_EB]
				   ,[POWER_DISRUPTION_OTHER]
				   ,[POWER_SUPPLY_DISTURBANCE_LIMIT]
				   ,[PROPERTY_IN_TRANSIT_LIMIT]
				   ,[PROPERTY_ON_EXHIBITION_LIMIT]
				   ,[REFRIGERANT_CONTAMINATION_EB]
				   ,[REFRIGERANT_CONTAMINATION_OT]
				   ,[SALES_REP_SAMPLES_LIMIT]
				   ,[SCHEDULED_REFRIDGE_MAINTENANCE]
				   ,[SCHEDULED_SELLING_PRICE_VAL]
				   ,[SOFTWARE_STORAGE_LIMIT]
				   ,[SPOILAGE_BLANKET_CAT_LIMIT]
				   ,[SPOILAGE_BLANKET_DEDUCTIBLE]
				   ,[SPOILAGE_COVERAGE]
				   ,[SPOILAGE_SCHEDULED_CAT_LIMIT]
				   ,[SPOILAGE_SCHEDULED_DED]
				   ,[UNDERGROUND_PIPES_LIMIT]
				   ,[VALUABLE_PAPERS_LIMIT]
				   ,[VIRUS_12_MONTH_LIMIT]
				   ,[VIRUS_ONE_OCC_LIMIT]
				   ,[RATE_FACTOR_BUILDING_PROPERTY]
				   ,[RATE_FACTOR_BUS_PER_PROPERTY]
				   ,[RATE_FACTOR_IRPM]
				   ,[CLASSIFICATION_GROUP_NUMBER]
				   ,[IC_OFF_PREMISES_WAITING_PERIOD]
				   ,[PERIL_WIND]
				   ,[PERIL_WIND_A]
				   ,[PERIL_WIND_B]
				   ,[PERIL_WIND_FREE_FORM_OPT]
				   ,[PERIL_INCOME]
				   ,[TOTAL_INCOME_PREMIUM]
				   ,[FLOOD_BLANKET_DED_TYPE]
				   ,[FLOOD_SCHEDULED_DED_TYPE]
				   ,[EARTHQUAKE_BLANKET_DED_TYPE]
				   ,[EARTHQUAKE_SCHEDULED_DED_TYPE]
				   ,[FLOOD_BLANKET_DED_MIN]
				   ,[FLOOD_BLANKET_DED_MAX]
				   ,[FLOOD_BLANKET_DED_PCT]
				   ,[FLOOD_SCHEDULED_DED_MIN]
				   ,[FLOOD_SCHEDULED_DED_MAX]
				   ,[FLOOD_SCHEDULED_DED_PCT]
				   ,[EARTHQUAKE_BLANKET_DED_MIN]
				   ,[EARTHQUAKE_BLANKET_DED_MAX]
				   ,[EARTHQUAKE_BLANKET_DED_PCT]
				   ,[EARTHQUAKE_SCHEDULED_DED_MIN]
				   ,[EARTHQUAKE_SCHEDULED_DED_MAX]
				   ,[EARTHQUAKE_SCHEDULED_DED_PCT]
				   , CONSTRUCTION_TYPE
				   , PROTECTION_CLASS
			)
			SELECT 
			att_plcy.PolicyReferenceID as PLCY_NBR
			  , st.[SUBID]
			  , st.[DRAGON_OBJECT_ID]
			  , st.[USER_SESSION_ID]
			  , st.[TRANSACTION_ID]
			  , st.[TIMESTAMP]
			  , st.[ACCOUNTS_RECEIVABLE_LIMIT]
			  , st.[AUTOMATIC_INCREASE_PCT]
			  , st.[BLANKET_REFRIDGERATION]
			  , st.[BLANKET_SELLING_PRICE_VAL]
			  , st.[BRANDS_LABEL_EXPENSE_LIMIT]
			  , st.[BREAKDOWN_MALFUNCTION_FAILURE]
			  , st.[BUILDING_PROPERTY_LIMIT]
			  , st.[BUSINESS_PERSONAL_PROP_LIMIT]
			  , st.[COMBINED_BLANKET_LIMIT]
			  , st.[CONSEQUENTIAL_LOSS_LIMIT]
			  , st.[CONTRACT_PENALTY_12_MON_LIMIT]
			  , st.[CONTRACT_PENALTY_ONE_OCC_LIMIT]
			  , st.[COVERAGE_OPTIONS]
			  , st.[DAMAGE_FROM_THEFT_LIMIT]
			  , st.[DEDUCTIBLE]
			  , st.[DEPENDENT_LOCATIONS_LIMIT]
			  , st.[EARTHQUAKE_AGG_LIMIT]
			  , st.[EARTHQUAKE_BLANKET_CAT_LIMIT]
			  , st.[EARTHQUAKE_BLANKET_DED]
			  , st.[EARTHQUAKE_COVERAGE]
			  , st.[EARTHQUAKE_OCC_LIMIT]
			  , st.[EARTHQUAKE_SCHEDULED_CAT_LIMIT]
			  , st.[EARTHQUAKE_SCHEDULED_DED]
			  , st.[EB_EXPEDITING_EXPENSE_LIMIT]
			  , st.[EB_INCOME_COVERAGE_OPTIONS]
			  , st.[EB_INCOME_COVERAGES_COINS]
			  , st.[EB_INCOME_COVERAGES_DED]
			  , st.[EB_INCOME_COVERAGES_LIMIT]
			  , st.[EB_OFF_PREMISES_UTILITY_LIMIT]
			  , st.[EB_ORDINANCE_OR_LAW_INC_LIMIT]
			  , st.[EB_ORDINANCE_OR_LAW_UND_LIMIT]
			  , st.[EB_PERIOD_LOSS_EXT_DAYS]
			  , st.[EB_POLLUTANTS_LIMIT]
			  , st.[EB_PROPERTY_COVERAGES_DED]
			  , st.[EB_PROPERTY_DAMAGE_COINSURANCE]
			  , st.[EB_PROPERTY_DAMAGE_LIMIT]
			  , st.[ELECTRICAL_MAGNETIC_LIMIT]
			  , st.[EQUIPMENT_BREAKDOWN_COVERAGE]
			  , st.[FINE_ARTS_LIMIT]
			  , st.[FLOOD_AGG_LIMIT]
			  , st.[FLOOD_BLANKET_CAT_LIMIT]
			  , st.[FLOOD_BLANKET_DED]
			  , st.[FLOOD_COVERAGE]
			  , st.[FLOOD_OCC_LIMIT]
			  , st.[FLOOD_SCHEDULED_CAT_LIMIT]
			  , st.[FLOOD_SCHEDULED_DED]
			  , st.[IC_COINSURANCE]
			  , st.[IC_COVERAGE_OPTIONS]
			  , st.[IC_MONTHLY_LIMITATION]
			  , st.[IC_NEWLY_BUILT_LIMIT]
			  , st.[IC_OFF_PREMISES_UTILITY_LIMIT]
			  , st.[IC_OVERHEAD_TRANS_LINES_EXC]
			  , st.[IC_POLLUTANTS_CLEANUP_LIMIT]
			  , st.[IC_PROPERTY_IN_TRANSIT_LIMIT]
			  , st.[IC_VIRUS_12_MONTH_LIMIT]
			  , st.[IC_VIRUS_ONE_OCC_LIMIT]
			  , st.[IC_VIRUS_WAITING_PERIOD]
			  , st.[IC_WAITING_PERIOD]
			  , st.[INCOME_COVERAGE_PART_COVERAGE]
			  , st.[INVENTORY_APPRAISAL_EXP_LIMIT]
			  , st.[LOCATION_LIMIT]
			  , st.[LOCATIONS_ELECT_NOT_DESC_LIMIT]
			  , st.[NEWLY_BUILT_LIMIT]
			  , st.[OFF_PREMISES_COMPUTERS_LIMIT]
			  , st.[OFF_PREMISES_UTILITY_LIMIT]
			  , st.[ORDINANCE_OR_LAW_UND_LIMIT]
			  , st.[OVERHEAD_TRANS_LINES_EXC]
			  , st.[PERIOD_LOSS_EXT_DAYS]
			  , st.[PERSONAL_EFFECTS_LIMIT]
			  , st.[POWER_DISRUPTION_EB]
			  , st.[POWER_DISRUPTION_OTHER]
			  , st.[POWER_SUPPLY_DISTURBANCE_LIMIT]
			  , st.[PROPERTY_IN_TRANSIT_LIMIT]
			  , st.[PROPERTY_ON_EXHIBITION_LIMIT]
			  , st.[REFRIGERANT_CONTAMINATION_EB]
			  , st.[REFRIGERANT_CONTAMINATION_OT]
			  , st.[SALES_REP_SAMPLES_LIMIT]
			  , st.[SCHEDULED_REFRIDGE_MAINTENANCE]
			  , st.[SCHEDULED_SELLING_PRICE_VAL]
			  , st.[SOFTWARE_STORAGE_LIMIT]
			  , st.[SPOILAGE_BLANKET_CAT_LIMIT]
			  , st.[SPOILAGE_BLANKET_DEDUCTIBLE]
			  , st.[SPOILAGE_COVERAGE]
			  , st.[SPOILAGE_SCHEDULED_CAT_LIMIT]
			  , st.[SPOILAGE_SCHEDULED_DED]
			  , st.[UNDERGROUND_PIPES_LIMIT]
			  , st.[VALUABLE_PAPERS_LIMIT]
			  , st.[VIRUS_12_MONTH_LIMIT]
			  , st.[VIRUS_ONE_OCC_LIMIT]
			  , st.[RATE_FACTOR_BUILDING_PROPERTY]
			  , st.[RATE_FACTOR_BUS_PER_PROPERTY]
			  , st.[RATE_FACTOR_IRPM]
			  , st.[CLASSIFICATION_GROUP_NUMBER]
			  , st.[IC_OFF_PREMISES_WAITING_PERIOD]
			  , st.[PERIL_WIND]
			  , st.[PERIL_WIND_A]
			  , st.[PERIL_WIND_B]
			  , st.[PERIL_WIND_FREE_FORM_OPT]
			  , st.[PERIL_INCOME]
			  , st.[TOTAL_INCOME_PREMIUM]
			  , st.[FLOOD_BLANKET_DED_TYPE]
			  , st.[FLOOD_SCHEDULED_DED_TYPE]
			  , st.[EARTHQUAKE_BLANKET_DED_TYPE]
			  , st.[EARTHQUAKE_SCHEDULED_DED_TYPE]
			  , st.[FLOOD_BLANKET_DED_MIN]
			  , st.[FLOOD_BLANKET_DED_MAX]
			  , st.[FLOOD_BLANKET_DED_PCT]
			  , st.[FLOOD_SCHEDULED_DED_MIN]
			  , st.[FLOOD_SCHEDULED_DED_MAX]
			  , st.[FLOOD_SCHEDULED_DED_PCT]
			  , st.[EARTHQUAKE_BLANKET_DED_MIN]
			  , st.[EARTHQUAKE_BLANKET_DED_MAX]
			  , st.[EARTHQUAKE_BLANKET_DED_PCT]
			  , st.[EARTHQUAKE_SCHEDULED_DED_MIN]
			  , st.[EARTHQUAKE_SCHEDULED_DED_MAX]
			  , st.[EARTHQUAKE_SCHEDULED_DED_PCT]
			  , st.CONSTRUCTION_TYPE
			  , st.PROTECTION_CLASS

		  FROM AW_SRC.darwin.DW_POLICY_IMCOP as st
						LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY as att_plcy 
								ON att_plcy.DRSubmissionID = st.SUBID
						WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.transaction_id, 0))
										FROM  AW_SRC.darwin.DW_POLICY_IMCOP y
										WHERE st.SUBID = y.SUBID
								)
								AND att_plcy.PolicyReferenceID IS NOT NULL;

				TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_IMWLL;
				INSERT INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_IMWLL
					   (
           				[PLCY_NBR]
					   ,[SUBID]
					   ,[DRAGON_OBJECT_ID]
					   ,[USER_SESSION_ID]
					   ,[TRANSACTION_ID]
					   ,[TIMESTAMP]
					   ,[IM7655]
					   ,[IM7667]
					   ,[IM7672]
					   ,[IM7675]
					   ,[IM7655_CAT_LIMIT]
					   ,[IM7655_ADDL_DEBRIS]
					   ,[IM7655_EMER_DAYS]
					   ,[IM7655_FRAUD_DECEIT]
					   ,[IM7655_EARNED_WAREHOUSE]
					   ,[IM7655_NEWLY_ACQUIRED]
					   ,[IM7655_POLLUTANT_CLEANUP]
					   ,[IM7655_REWARDS]
					   ,[IM7655_DED]
					   ,[IM7655_COMMENT]
					   ,[IM7667_REPORTING_PERIOD]
					   ,[IM7667_ADJUSTMENT_PERIOD]
					   ,[IM7667_DEPOSIT_PREMIUM]
					   ,[IM7667_MINIMUM_PREMIUM]
					   ,[IM7672_CAT_LIMIT]
					   ,[IM7672_SPOIL_DED]
					   ,[IM7672_REFRIG]
					   ,[IM7672_BREAKDOWN]
					   ,[IM7672_RCEB]
					   ,[IM7672_PDEB]
					   ,[IM7672_RCOC]
					   ,[IM7672_PDOC]
					   ,[IM7675_LIMIT_ALL_LOCATIONS]
					   ,[IM7675_TRANSIT_LIMIT]
					   ,[IM7675_PROCESS_WORK_DED]
					   ,[IM7675_PROP_DESC]
					   ,[AOP_PREMIUM]
					   ,[TERRORISM_PREMIUM]
					   ,[FLOOD_PREMIUM]
					   ,[WIND_PREMIUM]
					   ,[EARTHQUAKE_PREMIUM]
					   ,[EB_PREMIUM]
					   ,[RF_FIRE_LOI]
					   ,[RF_FIRE_MONTH_RECEIPTS]
					   ,[RF_FIRE_LIMITATION]
					   ,[RF_FIRE_GROUP1_LOSS]
					   ,[RF_FIRE_GROUP2_LOSS]
					   ,[RF_FIRE_AFLL]
					   ,[RF_FIRE_SPECIAL_PERILS]
					   ,[RF_FIRE_LOSS_COST]
					   ,[RF_FIRE_DEDUCTIBLE]
					   ,[RF_FIRE_IRPM]
					   ,[RF_HP_RECEIPTS]
					   ,[RF_HP_LOAD]
					   ,[RF_SPRINKLER_FACTOR]
					   ,[RF_HP_DEDUCTIBLE]
					   ,[RF_HP_IRPM]
					   ,[RF_CS_GROSS_RECEIPTS]
					   ,[RF_CS_RECEIPTS]
					   ,CONSTRUCTION_TYPE
					   ,PROTECTION_CLASS 
				)
				SELECT 
					  att_plcy.PolicyReferenceID as PLCY_NBR
					  , st.[SUBID]
					  , st.[DRAGON_OBJECT_ID]
					  , st.[USER_SESSION_ID]
					  , st.[TRANSACTION_ID]
					  , st.[TIMESTAMP]
					  , st.[IM7655]
					  , st.[IM7667]
					  , st.[IM7672]
					  , st.[IM7675]
					  , st.[IM7655_CAT_LIMIT]
					  , st.[IM7655_ADDL_DEBRIS]
					  , st.[IM7655_EMER_DAYS]
					  , st.[IM7655_FRAUD_DECEIT]
					  , st.[IM7655_EARNED_WAREHOUSE]
					  , st.[IM7655_NEWLY_ACQUIRED]
					  , st.[IM7655_POLLUTANT_CLEANUP]
					  , st.[IM7655_REWARDS]
					  , st.[IM7655_DED]
					  , st.[IM7655_COMMENT]
					  , st.[IM7667_REPORTING_PERIOD]
					  , st.[IM7667_ADJUSTMENT_PERIOD]
					  , st.[IM7667_DEPOSIT_PREMIUM]
					  , st.[IM7667_MINIMUM_PREMIUM]
					  , st.[IM7672_CAT_LIMIT]
					  , st.[IM7672_SPOIL_DED]
					  , st.[IM7672_REFRIG]
					  , st.[IM7672_BREAKDOWN]
					  , st.[IM7672_RCEB]
					  , st.[IM7672_PDEB]
					  , st.[IM7672_RCOC]
					  , st.[IM7672_PDOC]
					  , st.[IM7675_LIMIT_ALL_LOCATIONS]
					  , st.[IM7675_TRANSIT_LIMIT]
					  , st.[IM7675_PROCESS_WORK_DED]
					  , st.[IM7675_PROP_DESC]
					  , st.[AOP_PREMIUM]
					  , st.[TERRORISM_PREMIUM]
					  , st.[FLOOD_PREMIUM]
					  , st.[WIND_PREMIUM]
					  , st.[EARTHQUAKE_PREMIUM]
					  , st.[EB_PREMIUM]
					  , st.[RF_FIRE_LOI]
					  , st.[RF_FIRE_MONTH_RECEIPTS]
					  , st.[RF_FIRE_LIMITATION]
					  , st.[RF_FIRE_GROUP1_LOSS]
					  , st.[RF_FIRE_GROUP2_LOSS]
					  , st.[RF_FIRE_AFLL]
					  , st.[RF_FIRE_SPECIAL_PERILS]
					  , st.[RF_FIRE_LOSS_COST]
					  , st.[RF_FIRE_DEDUCTIBLE]
					  , st.[RF_FIRE_IRPM]
					  , st.[RF_HP_RECEIPTS]
					  , st.[RF_HP_LOAD]
					  , st.[RF_SPRINKLER_FACTOR]
					  , st.[RF_HP_DEDUCTIBLE]
					  , st.[RF_HP_IRPM]
					  , st.[RF_CS_GROSS_RECEIPTS]
					  , st.[RF_CS_RECEIPTS]

					  , st.CONSTRUCTION_TYPE
					  , st.PROTECTION_CLASS 

				  FROM AW_SRC.darwin.DW_POLICY_IMWLL as st
					LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY as att_plcy 
							ON att_plcy.DRSubmissionID = st.SUBID
					WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.transaction_id, 0))
									FROM  AW_SRC.darwin.DW_POLICY_IMWLL y
									WHERE st.SUBID = y.SUBID
							)
							AND att_plcy.PolicyReferenceID IS NOT NULL; 

			TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_IMPKG2;
			INSERT INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_IMPKG2
				   ([PLCY_NBR]
				   ,[SUBID]
				   ,[DRAGON_OBJECT_ID]
				   ,[USER_SESSION_ID]
				   ,[TRANSACTION_ID]
				   ,[TIMESTAMP]
				   ,[IMBR_AOP_PREM]
				   ,[IMBR_DELAY_IN_COMP_PREM]
				   ,[IMBR_GREEN_BUILDING_PREM]
				   ,[IMBR_TERRORISM_PREM]
				   ,[IMBR_WIND_PREM]
				   ,[IMBR_FLOOD_PREM]
				   ,[IMBR_EARTHQUAKE_PREM]
				   ,[IMBR_EB_PREM]
				   ,[IMCE_AOP_PREM]
				   ,[IMCE_TERRORISM_PREM]
				   ,[IMCE_WIND_PREM]
				   ,[IMCE_FLOOD_PREM]
				   ,[IMCE_EARTHQUAKE_PREM]
				   ,[IMCE_EB_PREM]
				   ,[IMMTC_AOP_PREM]
				   ,[IMMTC_TERRORISM_PREM]
				   ,[IMMTC_WIND_PREM]
				   ,[IMMTC_FLOOD_PREM]
				   ,[IMMTC_EARTHQUAKE_PREM]
				   ,[IMMTC_EB_PREM]
				   ,[IMWLL_AOP_PREM]
				   ,[IMWLL_TERRORISM_PREM]
				   ,[IMWLL_WIND_PREM]
				   ,[IMWLL_FLOOD_PREM]
				   ,[IMWLL_EARTHQUAKE_PREM]
				   ,[IMWLL_EB_PREM]
				   ,[IMEXH_AOP_PREM]
				   ,[IMEXH_TERRORISM_PREM]
				   ,[IMEXH_WIND_PREM]
				   ,[IMEXH_FLOOD_PREM]
				   ,[IMEXH_EARTHQUAKE_PREM]
				   ,[IMMBP_AOP_PREM]
				   ,[IMMBP_TERRORISM_PREM]
				   ,[IMMBP_WIND_PREM]
				   ,[IMMBP_FLOOD_PREM]
				   ,[IMMBP_EARTHQUAKE_PREM]
				   ,[IMMBP_EB_PREM]
				   ,[IMMEF_AOP_PREM]
				   ,[IMMEF_TERRORISM_PREM]
				   ,[IMMEF_WIND_PREM]
				   ,[IMMEF_FLOOD_PREM]
				   ,[IMMEF_EARTHQUAKE_PREM]
				   ,[IMMEF_EB_PREM]
				   ,[IMSPF_AOP_PREM]
				   ,[IMSPF_TERRORISM_PREM]
				   ,[IMSPF_WIND_PREM]
				   ,[IMSPF_FLOOD_PREM]
				   ,[IMSPF_EARTHQUAKE_PREM]
				   ,[IMSPF_EB_PREM]
				   ,[IMBR_IM7055]
				   ,[IMBR_IM7059]
				   ,[IMBR_IM7062]
				   ,[IMBR_IM7080]
				   ,[IMBR_IM7086]
				   ,[IMBR_IM7095]
				   ,[IMBR_IM7007]
				   ,[IMBR_IM7032]
				   ,[IMBR_IM7033]
				   ,[IMBR_CO1072]
				   ,[IMCE_IM7055]
				   ,[IMCE_IM7059]
				   ,[IMCE_IM7062]
				   ,[IMCE_IM7080]
				   ,[IMCE_IM7086]
				   ,[IMCE_IM7095]
				   ,[IMCE_IM7007]
				   ,[IMCE_IM7032]
				   ,[IMCE_IM7033]
				   ,[IMCE_CO1072]
				   ,[IMEXH_IM7509]
				   ,[IMEXH_IM7513]
				   ,[IMMBP_IM7507]
				   ,[IMMEF_IM7514]
				   ,[IMMEF_IM7517]
				   ,[IMMTC_IM7455]
				   ,[IMMTC_IM7456]
				   ,[IMMTC_IM7469]
				   ,[IMMTC_IM7472]
				   ,[IMMTC_IM7486]
				   ,[IMWLL_IM7655]
				   ,[IMWLL_IM7667]
				   ,[IMWLL_IM7672]
				   ,[IMWLL_IM7675]
				   ,[IMSPF_IM7506]
				   ,[IMBR_CLASSIFICATION]
				   ,[IMCOP_CLASSIFICATION]
				   ,[IMCE_CLASSIFICATION]
				   ,[IMEF_CLASSIFICATION]
				   ,[IMMEF_CLASSIFICATION]
				   ,[IMMTC_CLASSIFICATION]
				   ,[IMWLL_CLASSIFICATION]
				   ,[IMSPF_CLASSIFICATION]
				   ,[IMMBP_CLASSIFICATION]
				   ,[IMBR_CONSTRUCTION_TYPE]
				   ,[IMCOP_CONSTRUCTION_TYPE]
				   ,[IMWLL_CONSTRUCTION_TYPE]
				   ,[IMBR_PROTECTION_CLASS]
				   ,[IMCOP_PROTECTION_CLASS]
				   ,[IMWLL_PROTECTION_CLASS]
				   ,[IMPKG_PRODUCT]
				   ,[IMPKG_TRIA]
				   ,[IMCOP_CO_1051_FLOOD_COVERAGE]
				   ,[IMCOP_CO_1051_FLOOD_OCC_LMT]
				   ,[IMCOP_CO_1051_EARTHQUAKE_COV]
				   ,[IMCOP_CO_1051_EQ_OCC_LMT]
			)
			SELECT 
			  att_plcy.PolicyReferenceID as PLCY_NBR
				, st.[SUBID]
				, st.[DRAGON_OBJECT_ID]
				, st.[USER_SESSION_ID]
				, st.[TRANSACTION_ID]
				, st.[TIMESTAMP]
				, st.[IMBR_AOP_PREM]
				, st.[IMBR_DELAY_IN_COMP_PREM]
				, st.[IMBR_GREEN_BUILDING_PREM]
				, st.[IMBR_TERRORISM_PREM]
				, st.[IMBR_WIND_PREM]
				, st.[IMBR_FLOOD_PREM]
				, st.[IMBR_EARTHQUAKE_PREM]
				, st.[IMBR_EB_PREM]
				, st.[IMCE_AOP_PREM]
				, st.[IMCE_TERRORISM_PREM]
				, st.[IMCE_WIND_PREM]
				, st.[IMCE_FLOOD_PREM]
				, st.[IMCE_EARTHQUAKE_PREM]
				, st.[IMCE_EB_PREM]
				, st.[IMMTC_AOP_PREM]
				, st.[IMMTC_TERRORISM_PREM]
				, st.[IMMTC_WIND_PREM]
				, st.[IMMTC_FLOOD_PREM]
				, st.[IMMTC_EARTHQUAKE_PREM]
				, st.[IMMTC_EB_PREM]
				, st.[IMWLL_AOP_PREM]
				, st.[IMWLL_TERRORISM_PREM]
				, st.[IMWLL_WIND_PREM]
				, st.[IMWLL_FLOOD_PREM]
				, st.[IMWLL_EARTHQUAKE_PREM]
				, st.[IMWLL_EB_PREM]
				, st.[IMEXH_AOP_PREM]
				, st.[IMEXH_TERRORISM_PREM]
				, st.[IMEXH_WIND_PREM]
				, st.[IMEXH_FLOOD_PREM]
				, st.[IMEXH_EARTHQUAKE_PREM]
				, st.[IMMBP_AOP_PREM]
				, st.[IMMBP_TERRORISM_PREM]
				, st.[IMMBP_WIND_PREM]
				, st.[IMMBP_FLOOD_PREM]
				, st.[IMMBP_EARTHQUAKE_PREM]
				, st.[IMMBP_EB_PREM]
				, st.[IMMEF_AOP_PREM]
				, st.[IMMEF_TERRORISM_PREM]
				, st.[IMMEF_WIND_PREM]
				, st.[IMMEF_FLOOD_PREM]
				, st.[IMMEF_EARTHQUAKE_PREM]
				, st.[IMMEF_EB_PREM]
				, st.[IMSPF_AOP_PREM]
				, st.[IMSPF_TERRORISM_PREM]
				, st.[IMSPF_WIND_PREM]
				, st.[IMSPF_FLOOD_PREM]
				, st.[IMSPF_EARTHQUAKE_PREM]
				, st.[IMSPF_EB_PREM]
				, st.[IMBR_IM7055]
				, st.[IMBR_IM7059]
				, st.[IMBR_IM7062]
				, st.[IMBR_IM7080]
				, st.[IMBR_IM7086]
				, st.[IMBR_IM7095]
				, st.[IMBR_IM7007]
				, st.[IMBR_IM7032]
				, st.[IMBR_IM7033]
				, st.[IMBR_CO1072]
				, st.[IMCE_IM7055]
				, st.[IMCE_IM7059]
				, st.[IMCE_IM7062]
				, st.[IMCE_IM7080]
				, st.[IMCE_IM7086]
				, st.[IMCE_IM7095]
				, st.[IMCE_IM7007]
				, st.[IMCE_IM7032]
				, st.[IMCE_IM7033]
				, st.[IMCE_CO1072]
				, st.[IMEXH_IM7509]
				, st.[IMEXH_IM7513]
				, st.[IMMBP_IM7507]
				, st.[IMMEF_IM7514]
				, st.[IMMEF_IM7517]
				, st.[IMMTC_IM7455]
				, st.[IMMTC_IM7456]
				, st.[IMMTC_IM7469]
				, st.[IMMTC_IM7472]
				, st.[IMMTC_IM7486]
				, st.[IMWLL_IM7655]
				, st.[IMWLL_IM7667]
				, st.[IMWLL_IM7672]
				, st.[IMWLL_IM7675]
				, st.[IMSPF_IM7506]
				, st.[IMBR_CLASSIFICATION]
				, st.[IMCOP_CLASSIFICATION]
				, st.[IMCE_CLASSIFICATION]
				, st.[IMEF_CLASSIFICATION]
				, st.[IMMEF_CLASSIFICATION]
				, st.[IMMTC_CLASSIFICATION]
				, st.[IMWLL_CLASSIFICATION]
				, st.[IMSPF_CLASSIFICATION]
				, st.[IMMBP_CLASSIFICATION]
				, st.[IMBR_CONSTRUCTION_TYPE]
				, st.[IMCOP_CONSTRUCTION_TYPE]
				, st.[IMWLL_CONSTRUCTION_TYPE]
				, st.[IMBR_PROTECTION_CLASS]
				, st.[IMCOP_PROTECTION_CLASS]
				, st.[IMWLL_PROTECTION_CLASS]
				, st.[IMPKG_PRODUCT]
				, st.[IMPKG_TRIA]
				, st.[IMCOP_CO_1051_FLOOD_COVERAGE]
				, st.[IMCOP_CO_1051_FLOOD_OCC_LMT]
				, st.[IMCOP_CO_1051_EARTHQUAKE_COV]
				, st.[IMCOP_CO_1051_EQ_OCC_LMT]

		  FROM AW_SRC.darwin.DW_POLICY_IMPKG2 as st
			LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY as att_plcy 
					ON att_plcy.DRSubmissionID = st.SUBID
			WHERE   st.transaction_id = ( SELECT    MAX(ISNULL(y.transaction_id, 0))
							FROM  AW_SRC.darwin.DW_POLICY_IMPKG2 y
							WHERE st.SUBID = y.SUBID
					)
					AND att_plcy.PolicyReferenceID IS NOT NULL;

			UPDATE  att_plcy
			SET IMBR_CONSTRUCTION_TYPE = source.CONSTRUCTION_TYPE,
			    IMBR_PROTECTION_CLASS  = source.PROTECTION_CLASS
			FROM    EDW_Staging.Dragon.Policy AS att_plcy
					INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_IMBR AS source
					ON att_plcy.DRSubmissionID = source.SUBID

			UPDATE  att_plcy
			SET IMCOP_CONSTRUCTION_TYPE =  source.CONSTRUCTION_TYPE,
			    IMCOP_PROTECTION_CLASS = source.PROTECTION_CLASS
			FROM    EDW_Staging.Dragon.Policy AS att_plcy
					INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_IMCOP AS source
					ON att_plcy.DRSubmissionID = source.SUBID

			UPDATE  att_plcy
			SET	IMWLL_CONSTRUCTION_TYPE =  source.CONSTRUCTION_TYPE,
			    IMWLL_PROTECTION_CLASS = source.PROTECTION_CLASS
			FROM    EDW_Staging.Dragon.Policy AS att_plcy
					INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_IMWLL AS source
					ON att_plcy.DRSubmissionID = source.SUBID

			UPDATE  att_plcy
			SET	IMBR_CONSTRUCTION_TYPE = source.IMBR_CONSTRUCTION_TYPE,
				IMBR_PROTECTION_CLASS  = source.IMBR_PROTECTION_CLASS,
				IMCOP_CONSTRUCTION_TYPE =  source.IMCOP_CONSTRUCTION_TYPE,
				IMCOP_PROTECTION_CLASS = source.IMCOP_PROTECTION_CLASS,
				IMWLL_CONSTRUCTION_TYPE =  source.IMWLL_CONSTRUCTION_TYPE,
				IMWLL_PROTECTION_CLASS = source.IMWLL_PROTECTION_CLASS
			FROM    EDW_Staging.Dragon.Policy AS att_plcy
					INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_IMPKG2 AS source
					ON att_plcy.DRSubmissionID = source.SUBID


-- POLICY_AH lookup from Dragon Source Table: [AW_SRC].[darwin].[DW_POLICY_AH]

				TRUNCATE TABLE EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_AH
				INSERT INTO EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_AH
						   ([PLCY_NBR],
							[subid],
							[dragon_object_id],
							[transaction_id],
							[user_session_id],
							[timestamp],
							[number_of_employees])
				SELECT 
				    att_plcy.PolicyReferenceID as PLCY_NBR,
					st.[subid],
					st.[dragon_object_id],
					st.[transaction_id],
					st.[user_session_id],
					st.[timestamp] [datetime],
					st.[number_of_employees]
				FROM AW_SRC.darwin.DW_POLICY_AH as st
					LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_POLICY as att_plcy 
						ON att_plcy.DRSubmissionID = st.[subid]
				WHERE   
					ISNULL(st.transaction_id,0) = ( SELECT MAX(ISNULL(y.TRANSACTION_ID, 0))
							FROM  AW_SRC.darwin.DW_POLICY_AH y
							WHERE st.subid = y.subid
						) AND
						att_plcy.PolicyReferenceID IS NOT NULL ; 

			UPDATE  att_plcy 
			SET	NumEmployees = source.[number_of_employees]
			FROM EDW_Staging.Dragon.Policy AS att_plcy
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_POLICY_AH AS source
					ON att_plcy.DRSubmissionID = source.SUBID

			----------------------------------------------------------------------------------

-- BEGIN 28/11/2024	 Robert Mc Gonigle  SD-312697 Adding Submission fields : SURPLUS_LINES_HOME_STATE, SURPLUS_LINES_ENTITY, SURPLUS_LINES_NPN.

			UPDATE  att_plcy 
			SET	SURPLUS_LINES_HOME_STATE = source.SURPLUS_LINES_HOME_STATE
			  , SURPLUS_LINES_ENTITY = source.SURPLUS_LINES_ENTITY
			  , SURPLUS_LINES_NPN = source.SURPLUS_LINES_NPN
			FROM EDW_Staging.Dragon.Policy AS att_plcy
			INNER JOIN EDW_PREPROD.dbo.LOOKUP_SUBMISSION AS source  -- this table is built before the Dragon EDW2 build by SRC_DRW_DB.SSIS.usp_DRW_Data_Extracts_PolicyRating_Tables
					ON att_plcy.DRSubmissionID = source.SUBID

-- END 28/11/2024	 Robert Mc Gonigle  SD-312697 Adding Submission fields : SURPLUS_LINES_HOME_STATE, SURPLUS_LINES_ENTITY, SURPLUS_LINES_NPN.

			----------------------------------------------------------------------------------
			--	POLICY	- LOAD SKELETON POLICY FOR CLAIMS WITH NO EXISTING POLICY IN DRAGON
			----------------------------------------------------------------------------------
			----------------------------------------------------------------------------------

			INSERT INTO	EDW_Staging.dbo.MAP_DRW_POLICY
				(
			PolicyCode, PolicyName, PolicyEndorsementNumber, MasterEndorsementStartDate, MasterEndorsementEndDate, Kalido_TransactionDateTime, 
			PolicyReferenceID, PolicyRenewalOf, LastUpdatedDate, AWAC_Percent_Share, Commission_Percent, ReasonCode, CancellationTermsCode, 
			ProductCode, PolicyTermCode, PolicyFormCode, BranchCode, PolicyCoverageTypeCode, InwardOutwardCode, PolicyTypeCode, 
			NewRenewalCode, InstallmentFrequencyCode, PolicyStatusCode, PolicyRecordTypeCode, CountryOfOriginCode, NoOfInstallmentsCode, 
			Employee_UnderwriterCode, Employee_UACode, BrokerContact_BrokerCode, BrokerContact_OrigBrokerCode, Company_BrokerCode, 
			Company_InsuredCode, Company_AssuredCode, Company_ReAssuredCode, Company_RSCBrokerCode, Company_OriginatingBrokerCode, 
			CompanyCaptiveCode, LOBCode, PolicyInceptionDate, PolicyExpiryDate, PolicyWrittenDate, UnderwritingYear, PolicyInternalStatusCode, 
			PLCY_RENEW_BUS_CD, PLCY_ASSMD_DIRECT_CD, DEPT_CD, SKELETON_CD, AUTH_CD, DateRecieved, BoundDate, DateQuoted, PendingLitDate, 
			LineOfBusinessCode, PUCCode, SectionCode, FET_Percent, Other_Percent, Tax_Percent, Comm_Percent, RSC_Comm_Percent, 
			RI_Override_Percent, IPT_Tax_Flat_Amount, HQ_State, HQ_Country, HQ_Region, LossAdjusterCode, AdmittedFlag, ICP, ICP_FLAG, USBusType,
			 USBusTypeFlag, CountType, CountAmount, ADRLevel, PGM_RevenuePerPolicy, PGM_PrimaryClass, PGM_SecondaryClass, PolicySource, 
			PolicySubProduct, DRPrimaryExcess, DRPublicFlag, DRReinsuranceOnly, DRSubDefenseIVO, DRSource, DRSubprogram, DRTypeOfOrg, DRTypeOfOrgID, 
			DRSideADIC, DRASPN, DRCoreCraft, DRGoalGroup, DRPlanGroup, DRLineOfBusiness, DRLeadGroup, DRStatusComments, DRSubmissionID, 
			PGM_ProgramManager, DRPolicyNumber, DRSUBAWPRODUCTLINE,SUBNYFTZCODE, ORIGINAL_CURRENCY_CODE, EXCHANGE_RATE, NEW_BUSINESS_RUNOFF
				)

			select 
			[PolicyCode]					= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)),
			[PolicyName]					= CLM.INSURED_NAME1,
			[PolicyEndorsementNumber]		= '000',
			[MasterEndorsementStartDate]	= case when month(CLM.POLICY_EFFECTIVE_DATE) < 10 then '0' else '' end + convert(varchar(2),month(CLM.POLICY_EFFECTIVE_DATE)) + '/' + case when day(CLM.POLICY_EFFECTIVE_DATE) < 10 then '0' else '' end + convert(varchar(2),day(CLM.POLICY_EFFECTIVE_DATE)) + '/' + convert(varchar(4),year(CLM.POLICY_EFFECTIVE_DATE))  ,
			[MasterEndorsementEndDate]		= case when month(CLM.POLICY_EXPIRATION_DATE) < 10 then '0' else '' end + convert(varchar(2),month(CLM.POLICY_EXPIRATION_DATE)) + '/' + case when day(CLM.POLICY_EXPIRATION_DATE) < 10 then '0' else '' end + convert(varchar(2),day(CLM.POLICY_EXPIRATION_DATE)) + '/' + convert(varchar(4),year(CLM.POLICY_EXPIRATION_DATE))  ,
			[Kalido_TransactionDateTime]	= case when month(CLM.POLICY_EFFECTIVE_DATE) < 10 then '0' else '' end + convert(varchar(2),month(CLM.POLICY_EFFECTIVE_DATE)) + '/' + case when day(CLM.POLICY_EFFECTIVE_DATE) < 10 then '0' else '' end + convert(varchar(2),day(CLM.POLICY_EFFECTIVE_DATE)) + '/' + convert(varchar(4),year(CLM.POLICY_EFFECTIVE_DATE))  ,
			[PolicyReferenceID]				= 'CLM-' + 'D' + LTRIM(RTRIM(CLM.CLAIM_ID)) + LTRIM(RTRIM(CLM.CLAIMANT_ID)),
			[PolicyRenewalOf]				= 'NewPolicy',
			[LastUpdatedDate]				= CONVERT(VARCHAR(10),GETDATE(),101),
			[AWAC_Percent_Share]			= '.0000000',
			[Commission_Percent]			= '0.0000000',
			[ReasonCode]					= '-9999',			
			[CancellationTermsCode]			= '-9999',
			[ProductCode]					= isnull(upper(left(replace(replace(replace(replace(CLM.DRAGON_PRODUCT,' ',''),'/',''),'-',''),'&',''),25)),'-9999'),
			[PolicyTermCode]				= datediff(month,CLM.POLICY_EFFECTIVE_DATE,CLM.POLICY_EXPIRATION_DATE),
			[PolicyFormCode]				= '-9999',
			[BranchCode]					= '-9999', 
			[PolicyCoverageTypeCode]		= case when CLM.DRAGON_PRODUCT in ('MEDIAOCC','PGUOCC','ALLIEDAPA') then 'OCC' else 'CM' end,
			[InwardOutwardCode]				= '1', -- inwards
			[PolicyTypeCode]				= 'CAS', 
			[NewRenewalCode]				= '1',
			[InstallmentFrequencyCode]		= '01', -- single
			[PolicyStatusCode]				= '-9999',
			[PolicyRecordTypeCode]			= '1', -- 1=policy, 2=quote
			[CountryOfOriginCode]			= 'USA',
			[NoOfInstallmentsCode]			= '-9999',
			[Employee_UnderwriterCode]		= '-9999',
			[Employee_UACode]				= '-9999',
			[BrokerContact_BrokerCode]		= '-9999',
			[BrokerContact_OrigBrokerCode]	= '-9999',
			[Company_BrokerCode]			= '-9999',
			[Company_InsuredCode]			= CASE WHEN CLM.CARRIER_ABBREV='AWNAC' THEN 'NUIC' WHEN CLM.CARRIER_ABBREV='AWSLIC' THEN 'DSI' WHEN CLM.CARRIER_ABBREV='AWSIC' THEN 'DNA' ELSE CLM.CARRIER_ABBREV END,
			[Company_AssuredCode]			= '-9999',
			[Company_ReAssuredCode]			= '-9999',
			[Company_RSCBrokerCode]			= '-9999',
			[Company_OriginatingBrokerCode]	= '-9999',
			[CompanyCaptiveCode]			= '-9999',
			[LOBCode]						= NULL, ---- seee LineOfBusinessCode below
			[PolicyInceptionDate]			= case when month(CLM.POLICY_EFFECTIVE_DATE) < 10 then '0' else '' end + convert(varchar(2),month(CLM.POLICY_EFFECTIVE_DATE)) + '/' + case when day(CLM.POLICY_EFFECTIVE_DATE) < 10 then '0' else '' end + convert(varchar(2),day(CLM.POLICY_EFFECTIVE_DATE)) + '/' + convert(varchar(4),year(CLM.POLICY_EFFECTIVE_DATE))  ,
			[PolicyExpiryDate]				= case when month(CLM.POLICY_EXPIRATION_DATE) < 10 then '0' else '' end + convert(varchar(2),month(CLM.POLICY_EXPIRATION_DATE)) + '/' + case when day(CLM.POLICY_EXPIRATION_DATE) < 10 then '0' else '' end + convert(varchar(2),day(CLM.POLICY_EXPIRATION_DATE)) + '/' + convert(varchar(4),year(CLM.POLICY_EXPIRATION_DATE))  , 
			[PolicyWrittenDate]				= '01/01/1900',
			[UnderwritingYear]				= year(CLM.POLICY_EFFECTIVE_DATE),
			[PolicyInternalStatusCode]		= '1', -- current
			[PLCY_RENEW_BUS_CD]				= 'N',
			[PLCY_ASSMD_DIRECT_CD]			= 'D', -- direct (if sub_reinsusrnace = Y then assumed else direct)
			[DEPT_CD]						= '-9999',
			[SKELETON_CD]					= '0', -- not skeleton
			[AUTH_CD]						= '1', -- 1=auth(policy), 2=unauth(quote),
			[DateRecieved]					= '01/01/1900',
			[BoundDate]						= '01/01/1900',
			[DateQuoted]					= '01/01/1900',
			[PendingLitDate]				= '01/01/1900',	
			[LineOfBusinessCode]			= '-9999' , -- check
			[PUCCode]						= '-9999',
			[SectionCode]					= '-9999',
			[FET_Percent]					= null,
			[Other_Percent]					= null,
			[Tax_Percent]					= null,
			[Comm_Percent]					= '0.0000000' ,
			[RSC_Comm_Percent]				= null,
			[RI_Override_Percent]			= null,
			[IPT_Tax_Flat_Amount]			= null,
			[HQ_State]						= '-9999',
			[HQ_Country]					= '-9999',
			[HQ_Region]						= '-9999',
			[LossAdjusterCode]				= '-9999',
			[AdmittedFlag]					= 'Uncoded',
			[ICP]							= case when CONVERT(DATETIME,CLM.POLICY_EFFECTIVE_DATE) >= '10/20/2008' then '0.7' else '0' end,
			[ICP_FLAG]						= case when CONVERT(DATETIME,CLM.POLICY_EFFECTIVE_DATE) >= '01/01/2008' then 'Gross' else 'Net' end,
			[USBusType]						= 'Uncoded',
			[USBusTypeFlag]					= '-9999',
			[CountType]						= null,
			[CountAmount]					= null,
			[ADRLevel]						= null,
			[PGM_RevenuePerPolicy]			= null,
			[PGM_PrimaryClass]				= null,	
			[PGM_SecondaryClass]			= null,
			[PolicySource]					= 'DRAGON',
			[PolicySubProduct]				= '-9999',
			[DRPrimaryExcess]				= 'Uncoded',
			[DRPublicFlag]					= '',
			[DRReinsuranceOnly]				= '',
			[DRSubDefenseIVO]				= 'Uncoded',
			[DRSource]						= 'Uncoded',
			[DRSubprogram]					= 'Uncoded',
			[DRTypeOfOrg]					= 'Uncoded',
			[DRTypeOfOrgID]					= '-9999',
			[DRSideADIC]					= '',
			[DRASPN]						= '',
			[DRCoreCraft]					= 'Uncoded',
			[DRGoalGroup]					= 'Uncoded',
			[DRPlanGroup] 					= 'Uncoded',
			[DRLineOfBusiness] 				= 'Uncoded',
			[DRLeadGroup]					= 'Uncoded',
			[DRStatusComments]				= NULL,
			[DRSubmissionID]				= NULL,
			PGM_ProgramManager				= NULL,
			[DRPolicyNumber]				= CLM.POLICY_NUMBER,
			DRSUBAWPRODUCTLINE				= 'Uncoded',
			SUBNYFTZCODE					= '-9999',
			ORIGINAL_CURRENCY_CODE			= 'USD',
			EXCHANGE_RATE					= '1',
			NEW_BUSINESS_RUNOFF				= 'No'
			from SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER CLM
			WHERE NOT EXISTS (
					SELECT 1 FROM EDW_Staging.dbo.MAP_DRW_POLICY pc WHERE pc.PolicyCode = CLM.subid_EDW 
					)


			;WITH CTE AS (
				SELECT SUBID_EDW, NEW_SUBID_EDW = 'CLM-' + 'D' + LTRIM(RTRIM(CLAIM_ID)) + LTRIM(RTRIM(CLAIMANT_ID))
				FROM SRC_DRW_DB.dbo.V_EDW_CLAIM_MASTER
				WHERE NOT EXISTS (
					SELECT 1 FROM EDW_Staging.dbo.MAP_DRW_POLICY pc WHERE pc.PolicyCode = V_EDW_CLAIM_MASTER.subid_EDW 
					)
			)
			UPDATE CTE
			SET SUBID_EDW = NEW_SUBID_EDW
			WHERE SUBID_EDW <> NEW_SUBID_EDW


			-- CLEANUP
			update EDW_Staging.dbo.MAP_DRW_POLICY
			set		policyinceptiondate = '01/01/1900'
			where	PolicyInceptionDate = '//' OR PolicyInceptionDate IS NULL

			update EDW_Staging.dbo.MAP_DRW_POLICY
			set		policyexpirydate = '01/01/1900'
			where	policyexpirydate = '//' OR policyexpirydate IS NULL

			update EDW_Staging.dbo.MAP_DRW_POLICY
			set		MasterEndorsementStartDate = '01/01/1900'
			where	MasterEndorsementStartDate = '//' OR MasterEndorsementStartDate IS NULL

			update EDW_Staging.dbo.MAP_DRW_POLICY
			set		MasterEndorsementEndDate = '01/01/1900'
			where	MasterEndorsementEndDate = '//' OR MasterEndorsementEndDate IS NULL

			update EDW_Staging.dbo.MAP_DRW_POLICY
			set		Kalido_TransactionDateTime = '01/01/1900'
			where	Kalido_TransactionDateTime = '//' OR Kalido_TransactionDateTime IS NULL

			UPDATE 	EDW_Staging.dbo.MAP_DRW_POLICY
			SET		PolicyTermCode='-9999' 
			WHERE	PolicyTermCode IS NULL

			INSERT INTO EDW_Staging.Dragon.Policy
                 (
						PolicyCode,
						PolicyName,
						PolicyEndorsementNumber,
						MasterEndorsementStartDate,
						MasterEndorsementEndDate,
						Kalido_TransactionDateTime,
						PolicyReferenceID,
						PolicyRenewalOf,
						LastUpdatedDate,
						AWAC_Percent_Share,
						Commission_Percent,
						ReasonCode,
						CancellationTermsCode,
						ProductCode,
						PolicyTermCode,
						PolicyFormCode,
						BranchCode,
						PolicyCoverageTypeCode,
						InwardOutwardCode,
						PolicyTypeCode,
						NewRenewalCode,
						InstallmentFrequencyCode,
						PolicyStatusCode,
						PolicyRecordTypeCode,
						CountryOfOriginCode,
						NoOfInstallmentsCode,
						Employee_UnderwriterCode,
						Employee_UACode,
						BrokerContact_BrokerCode,
						BrokerContact_OrigBrokerCode,
						Company_BrokerCode,
						Company_InsuredCode,
						Company_AssuredCode,
						Company_ReAssuredCode,
						Company_RSCBrokerCode,
						Company_OriginatingBrokerCode,
						CompanyCaptiveCode,
						LOBCode,
						PolicyInceptionDate,
						PolicyExpiryDate,
						PolicyWrittenDate,
						UnderwritingYear,
						PolicyInternalStatusCode,
						PLCY_RENEW_BUS_CD,
						PLCY_ASSMD_DIRECT_CD,
						DEPT_CD,
						SKELETON_CD,
						AUTH_CD,
						DateRecieved,
						BoundDate,
						DateQuoted,
						PendingLitDate,
						LineOfBusinessCode,
						PUCCode,
						SectionCode,
						FET_Percent,
						Other_Percent,
						Tax_Percent,
						Comm_Percent,
						RSC_Comm_Percent,
						RI_Override_Percent,
						IPT_Tax_Flat_Amount,
						HQ_State,
						HQ_Country,
						HQ_Region,
						LossAdjusterCode,
						AdmittedFlag,
						ICP,
						ICP_FLAG,
						USBusType,
						USBusTypeFlag,
						CountType,
						CountAmount,
						ADRLevel,
						PGM_RevenuePerPolicy,
						PGM_PrimaryClass,
						PGM_SecondaryClass,
						PolicySource,
						PolicySubProduct,
						DRPrimaryExcess,
						DRPublicFlag,
						DRReinsuranceOnly,
						DRSubDefenseIVO,
						DRSource,
						DRSubprogram,
						DRTypeOfOrg,
						DRTypeOfOrgID,
						DRSideADIC,
						DRASPN,
						DRCoreCraft,
						DRGoalGroup,
						DRPlanGroup,
						DRLineOfBusiness,
						DRLeadGroup,
						DRStatusComments,
						DRSubmissionID,
						PGM_ProgramManager,
						DRSubAWProductLine,
						GENIUSEXPIRINGPOLICYNUM,
						POLICY_HAS_SUBJECTIVITIES,
						SUBMARKETCAP,
						SUBTOTALASSETS,
						SUBTOTALREVENUE,
						SUBNYFTZCLASS,
						SUBNYFTZCODE,
						SURPLUS_LINES_CONTACT_NAME,
						SURPLUS_LINES_AGENCY_NAME,
						SURPLUS_LINES_ADDRESS_1,
						SURPLUS_LINES_ADDRESS_2,
						SURPLUS_LINES_CITY,
						SURPLUS_LINES_STATE,
						SURPLUS_LINES_ZIP_CODE,
						SURPLUS_LINES_LICENSE_NUMBER,
						SURPLUS_LINES_NJ_TRX_NUMBER,
						SURPLUS_LINES_NH_EMP_ID_NUMBER,
						CONSTRUCTION,
						SUBPREMOPSATTACH,
						SUBPREMOPSPRIMARYLIMIT,
						SUBPRODUCTSATTACH,
						SUBPRODUCTSPRIMARYLIMIT,
						SUBAUTOATTACH,
						SUBAUTOPRIMARYLIMIT,
						SUBTREATYALLOC,
						SUBPOLLUTIONATTACH,
						SUBPOLLUTIONPRIMARYLIMIT,
						SUBLIMIT37,
						SUBLIMIT38,
						SUBLIMIT39,
						SUBLIMIT40,
						SUBLIMIT41,
						SUBLIMIT42,
						SUBLIMIT43,
						SUBLIMIT44,
						SUBDED18,
						SUBDED19,
						SUBDED20,
						FACULTATIVE_REINSURANCE,
						FACULTATIVE_REINSURANCE2,
						SUBPRODUCTIONSEGMENTID,
						SUBPRODUCTIONSEGMENTDESC,
						REINSDESIGNATIONCODE1,
						REINSDESIGNATIONCODE2,
						SUBLIMIT1,
						SUBLIMIT2,
						SUBLIMIT3,
						SUBLIMIT4,
						SUBLIMIT5,
						SUBLIMIT6,
						SUBLIMIT7,
						SUBLIMIT8,
						SUBLIMIT9,
						SUBLIMIT10,
						SUBLIMIT11,
						SUBLIMIT12,
						SUBLIMIT13,
						SUBLIMIT14,
						SUBLIMIT15,
						SUBLIMIT16,
						SUBLIMIT17,
						SUBLIMIT18,
						SUBLIMIT19,
						SUBLIMIT20,
						SUBLIMIT21,
						SUBLIMIT22,
						SUBLIMIT23,
						SUBLIMIT24,
						SUBLIMIT25,
						SUBLIMIT26,
						SUBLIMIT27,
						SUBLIMIT28,
						SUBLIMIT29,
						SUBLIMIT30,
						SUBLIMIT31,
						SUBLIMIT32,
						SUBLIMIT33,
						SUBLIMIT34,
						SUBLIMIT35,
						SUBLIMIT36,
						SUBDED1,
						SUBDED2,
						SUBDED3,
						SUBDED4,
						SUBDED5,
						SUBDED6,
						SUBDED7,
						SUBDED8,
						SUBDED9,
						SUBDED10,
						SUBDED11,
						SUBDED12,
						SUBDED13,
						SUBDED14,
						SUBDED15,
						SUBDED16,
						SUBDED17,
						MIN_QUOTED_PREMIUM,
						PROOF_ISSUANCE_DATE,
						ISSUANCE_DATE,
						MIDTERM_ISSUANCE_DATE,
						ISSUE_COMMENT,
						SUBJECTIVITY_ALL_COMPLETE,
						EMAIL_DATE_BROKER,
						NOTES_DUE_DATE,
						NOTES_COMPLETED_SENT_DATE,
						ACCOUNTCOORDINATOR,
						SUBJECTIVITIES_FOLLOWUP_DATE,
						SUBENROLLEESNO,
						EXP_DATE_GEN_WARRANTIES,
						SHARP_ACCOUNT,
						SUBQUOTASHARE,
						SUBLAYERPCT,
						AUDITABLE_POLICY,
						RPG_ACCOUNT,
						ORIGINAL_CURRENCY_CODE,
						EXCHANGE_RATE,
						NEW_BUSINESS_RUNOFF,
						SUBCANCELLATIONDATE,
						CATEGORY_ONTARIO,
						INDUSTRY_CLASS_ONTARIO,
						INDUSTRY_CLASS_CODE_ONTARIO,
						INDUSTRY_STD_EXP_TYPE_ONTARIO,
						EXPOSURE_UNITS_ONTARIO,
						STACKED,
						STACKED_OVER_SUBID,
						MIN_EARN,
						MIN_EARN_PCT,
						HAZARDGROUP,
						INDUSTRYCLASS,
						EARN_FULLY_AT_INCEPTION,
						SUBLIMIT45,
						SUBLIMIT46,
						SUBLIMIT47,
						SUBLIMIT48,
						SUBLIMIT49,
						SUBLIMIT50,
						SUBLIMIT51,
						SUBLIMIT52,
						SUBLIMIT53,
						SUBLIMIT54,
						SUBLIMIT55,
						SUBLIMIT56,
						SUBLIMIT57,
						SUBLIMIT58,
						SUBLIMIT59,
						SUBLIMIT60,
						SUBLIMIT61,
						SUBLIMIT62,
						SUBLIMIT63,
						SUBLIMIT64,
						SUBLIMIT65,
						SUBLIMIT66,
						SUBLIMIT67,
						SUBLIMIT68,
						SUBLIMIT69,
						SUBLIMIT70,
						SUBLIMIT71,
						SUBLIMIT72,
						SUBLIMIT73,
						SUBLIMIT74,
						SUBLIMIT75,
						SUBLIMIT76,
						SUBLIMIT77,
						SUBLIMIT78,
						SUBLIMIT79,
						SUBLIMIT80,
						SUBLIMIT81,
						SUBLIMIT82,
						SUBLIMIT83,
						SUBLIMIT84,
						SUBLIMIT85,
						SUBLIMIT86,
						SUBLIMIT87,
						SUBLIMIT88,
						SUBLIMIT89,
						SUBDED21,
						SUBDED22,
						SUBDED23,
						SUBDED24,
						SUBDED25,
						SUBDED26,
						SUBDED27,
						SUBDED28,
						SUBDED29,
						SUBDED30,
						SUBDED31,
						SUBDED32,
						SUBDED33,
						SUBDED34,
						SUBDED35,
						SUBDED36,
						SUBDED37,
						SUBDED38,
						SUBDED39,
						SUBDED40,
						SUBDED41,
						SUBDED42,
						SUBDED43,
						SUBDED44,
						SUBDED45,
						SUBDED46,
						SUBDED47,
						SUBDED48,
						NON_RENEWABLE_INDICATOR,
						STOP_LOSS_INDICATOR,
						CEDENT_CARRIER,
						SUBCREATEDBY,
						DR_PLCY_NBR,
						DR_SUBRETRODATE,
						SUBPRIORPOLICYNO,
						CANCELLATION_METHOD,
						WORKPLACE_HOTLINE, 
						FULL_SRVC_OR_CONTENT_ONLY,
						ACC_NAME,
						ACC_REGION,
						ACC_BRANCH_OFFICE,
						ACC_UNDERWRITER,
						ACC_STATUS,
						ACC_ULTIMATE_DISPOSITION,
						SUBDED49,
						SUBDED50,
						SUBDED51,
						SUBDED52,
						SUBDED53,
						SUBDED54,
						SUBDED55,
						SUBDED56,
						SUBDED57,
						SUBDED58,
						SUBDED59,
						SUBDED60,
						TRIA_ACCEPTED,
						SUBSIC,
						[SUBAUDITFREQUENCY],
						[SUBPREMAUDITAPPDATE],
						[SUBPREMAUDITBROKERDATE],
						source_key
				) 
			SELECT  'D' + PolicyCode as PolicyCode, 
				PolicyName, 
				PolicyEndorsementNumber, 
				MasterEndorsementStartDate, 
				MasterEndorsementEndDate, 
				Kalido_TransactionDateTime, 
				PolicyReferenceID, 
				PolicyRenewalOf, 
				LastUpdatedDate, 
				AWAC_Percent_Share, 
				Commission_Percent, 
				ReasonCode, 
				CancellationTermsCode, 
				ProductCode, 
				PolicyTermCode, 
				PolicyFormCode, 
				BranchCode, 
				PolicyCoverageTypeCode, 
				InwardOutwardCode, 
				PolicyTypeCode, 
				NewRenewalCode, 
				InstallmentFrequencyCode, 
				PolicyStatusCode, 
				PolicyRecordTypeCode, 
				CountryOfOriginCode, 
				NoOfInstallmentsCode, 
				Employee_UnderwriterCode, 
				Employee_UACode, 
				BrokerContact_BrokerCode, 
				BrokerContact_OrigBrokerCode, 
				Company_BrokerCode, 
				Company_InsuredCode, 
				Company_AssuredCode, 
				Company_ReAssuredCode, 
				Company_RSCBrokerCode, 
				Company_OriginatingBrokerCode, 
				CompanyCaptiveCode, 
				LOBCode, 
				PolicyInceptionDate, 
				PolicyExpiryDate, 
				PolicyWrittenDate, 
				UnderwritingYear, 
				PolicyInternalStatusCode, 
				PLCY_RENEW_BUS_CD, 
				PLCY_ASSMD_DIRECT_CD, 
				DEPT_CD, 
				SKELETON_CD, 
				AUTH_CD, 
				DateRecieved, 
				BoundDate, 
				DateQuoted, 
				PendingLitDate, 
				LineOfBusinessCode, 
				PUCCode, 
				SectionCode, 
				FET_Percent, 
				Other_Percent, 
				Tax_Percent, 
				Comm_Percent, 
				RSC_Comm_Percent, 
				RI_Override_Percent, 
				IPT_Tax_Flat_Amount, 
				HQ_State, 
				HQ_Country, 
				HQ_Region, 
				LossAdjusterCode, 
				AdmittedFlag, 
				ICP, 
				ICP_FLAG, 
				USBusType, 
				USBusTypeFlag, 
				CountType, 
				CountAmount, 
				ADRLevel, 
				PGM_RevenuePerPolicy, 
				PGM_PrimaryClass, 
				PGM_SecondaryClass, 
				PolicySource, 
				PolicySubProduct, 
				DRPrimaryExcess, 
				DRPublicFlag, 
				DRReinsuranceOnly, 
				DRSubDefenseIVO, 
				DRSource, 
				DRSubprogram, 
				DRTypeOfOrg, 
				DRTypeOfOrgID, 
				DRSideADIC, 
				DRASPN, 
				DRCoreCraft, 
				DRGoalGroup, 
				DRPlanGroup, 
				DRLineOfBusiness, 
				DRLeadGroup, 
				DRStatusComments, 
				DRSubmissionID, 
				PGM_ProgramManager, 
				DRSubAWProductLine, 
				GENIUSEXPIRINGPOLICYNUM, 
				POLICY_HAS_SUBJECTIVITIES, 
				SUBMARKETCAP, 
				SUBTOTALASSETS, 
				SUBTOTALREVENUE, 
				SUBNYFTZCLASS, 
				SUBNYFTZCODE, 
				SURPLUS_LINES_CONTACT_NAME, 
				SURPLUS_LINES_AGENCY_NAME, 
				SURPLUS_LINES_ADDRESS_1, 
				SURPLUS_LINES_ADDRESS_2, 
				SURPLUS_LINES_CITY, 
				SURPLUS_LINES_STATE, 
				SURPLUS_LINES_ZIP_CODE, 
				SURPLUS_LINES_LICENSE_NUMBER, 
				SURPLUS_LINES_NJ_TRX_NUMBER, 
				SURPLUS_LINES_NH_EMP_ID_NUMBER, 
				CONSTRUCTION, 
				SUBPREMOPSATTACH, 
				SUBPREMOPSPRIMARYLIMIT, 
				SUBPRODUCTSATTACH, 
				SUBPRODUCTSPRIMARYLIMIT, 
				SUBAUTOATTACH, 
				SUBAUTOPRIMARYLIMIT, 
				SUBTREATYALLOC, 
				SUBPOLLUTIONATTACH, 
				SUBPOLLUTIONPRIMARYLIMIT, 
				SUBLIMIT37, 
				SUBLIMIT38, 
				SUBLIMIT39, 
				SUBLIMIT40, 
				SUBLIMIT41, 
				SUBLIMIT42, 
				SUBLIMIT43, 
				SUBLIMIT44, 
				SUBDED18, 
				SUBDED19, 
				SUBDED20, 
				FACULTATIVE_REINSURANCE, 
				FACULTATIVE_REINSURANCE2, 
				SUBPRODUCTIONSEGMENTID, 
				SUBPRODUCTIONSEGMENTDESC,							
				REINSDESIGNATIONCODE1, 
				REINSDESIGNATIONCODE2, 
				SUBLIMIT1, 
				SUBLIMIT2, 
				SUBLIMIT3, 
				SUBLIMIT4, 
				SUBLIMIT5, 
				SUBLIMIT6, 
				SUBLIMIT7, 
				SUBLIMIT8, 
				SUBLIMIT9, 
				SUBLIMIT10, 
				SUBLIMIT11, 
				SUBLIMIT12, 
				SUBLIMIT13, 
				SUBLIMIT14, 
				SUBLIMIT15, 
				SUBLIMIT16, 
				SUBLIMIT17, 
				SUBLIMIT18, 
				SUBLIMIT19, 
				SUBLIMIT20, 
				SUBLIMIT21, 
				SUBLIMIT22, 
				SUBLIMIT23, 
				SUBLIMIT24, 
				SUBLIMIT25, 
				SUBLIMIT26, 
				SUBLIMIT27, 
				SUBLIMIT28, 
				SUBLIMIT29, 
				SUBLIMIT30, 
				SUBLIMIT31, 
				SUBLIMIT32, 
				SUBLIMIT33, 
				SUBLIMIT34, 
				SUBLIMIT35, 
				SUBLIMIT36, 
				SUBDED1, 
				SUBDED2, 
				SUBDED3, 
				SUBDED4, 
				SUBDED5, 
				SUBDED6, 
				SUBDED7, 
				SUBDED8, 
				SUBDED9, 
				SUBDED10, 
				SUBDED11, 
				SUBDED12, 
				SUBDED13, 
				SUBDED14, 
				SUBDED15, 
				SUBDED16, 
				SUBDED17, 
				MIN_QUOTED_PREMIUM,
				PROOF_ISSUANCE_DATE,
				ISSUANCE_DATE,
				MIDTERM_ISSUANCE_DATE,
				ISSUE_COMMENT,
				SUBJECTIVITY_ALL_COMPLETE,
				EMAIL_DATE_BROKER,
				NOTES_DUE_DATE,
				NOTES_COMPLETED_SENT_DATE,
				ACCOUNTCOORDINATOR,
		 		SUBJECTIVITIES_FOLLOWUP_DATE,
		 		SUBENROLLEESNO,
		 		EXP_DATE_GEN_WARRANTIES,
				SHARP_ACCOUNT,
				SUBQUOTASHARE,
				SUBLAYERPCT,
				AUDITABLE_POLICY,
				RPG_ACCOUNT,
				ORIGINAL_CURRENCY_CODE,
				EXCHANGE_RATE,
				NEW_BUSINESS_RUNOFF,
				SUBCANCELLATIONDATE,
				CATEGORY_ONTARIO,
				INDUSTRY_CLASS_ONTARIO,
				INDUSTRY_CLASS_CODE_ONTARIO,
				INDUSTRY_STD_EXP_TYPE_ONTARIO,
				EXPOSURE_UNITS_ONTARIO,
				STACKED, 
				STACKED_OVER_SUBID, 
				MIN_EARN, 
				MIN_EARN_PCT,
				HAZARDGROUP,  
				INDUSTRYCLASS,
				EARN_FULLY_AT_INCEPTION,
				SUBLIMIT45,
				SUBLIMIT46,
				SUBLIMIT47,
				SUBLIMIT48,
				SUBLIMIT49,
				SUBLIMIT50,
				SUBLIMIT51,
				SUBLIMIT52,
				SUBLIMIT53,
				SUBLIMIT54,
				SUBLIMIT55,
				SUBLIMIT56,
				SUBLIMIT57,
				SUBLIMIT58,
				SUBLIMIT59,
				SUBLIMIT60,
				SUBLIMIT61,
				SUBLIMIT62,
				SUBLIMIT63,
				SUBLIMIT64,
				SUBLIMIT65,
				SUBLIMIT66,
				SUBLIMIT67,
				SUBLIMIT68,
				SUBLIMIT69,
				SUBLIMIT70,
				SUBLIMIT71,
				SUBLIMIT72,
				SUBLIMIT73,
				SUBLIMIT74,
				SUBLIMIT75,
				SUBLIMIT76,
				SUBLIMIT77,
				SUBLIMIT78,
				SUBLIMIT79,
				SUBLIMIT80,
				SUBLIMIT81,
				SUBLIMIT82,
				SUBLIMIT83,
				SUBLIMIT84,
				SUBLIMIT85,
				SUBLIMIT86,
				SUBLIMIT87,
				SUBLIMIT88,
				SUBLIMIT89,
				SUBDED21,
				SUBDED22,
				SUBDED23,
				SUBDED24,
				SUBDED25,
				SUBDED26,
				SUBDED27,
				SUBDED28,
				SUBDED29,
				SUBDED30,
				SUBDED31,
				SUBDED32,
				SUBDED33,
				SUBDED34,
				SUBDED35,
				SUBDED36,
				SUBDED37,
				SUBDED38,
				SUBDED39,
				SUBDED40,
				SUBDED41,
				SUBDED42,
				SUBDED43,
				SUBDED44,
				SUBDED45,
				SUBDED46,
				SUBDED47,
				SUBDED48,
				NON_RENEWABLE_INDICATOR,
				STOP_LOSS_INDICATOR,
				CEDENT_CARRIER,
				SUBCREATEDBY,
				DR_PLCY_NBR,
				DR_SUBRETRODATE,
				SUBPRIORPOLICYNO,
				CANCELLATION_METHOD,
				WORKPLACE_HOTLINE, 
				FULL_SRVC_OR_CONTENT_ONLY,
				ACC_NAME,
				ACC_REGION,
				ACC_BRANCH_OFFICE,
				ACC_UNDERWRITER,
				ACC_STATUS,
				ACC_ULTIMATE_DISPOSITION,
				SUBDED49,
				SUBDED50,
				SUBDED51,
				SUBDED52,
				SUBDED53,
				SUBDED54,
				SUBDED55,
				SUBDED56,
				SUBDED57,
				SUBDED58,
				SUBDED59,
				SUBDED60,
				TRIA_ACCEPTED,
				SUBSIC,
				[SUBAUDITFREQUENCY],
				[SUBPREMAUDITAPPDATE],
				[SUBPREMAUDITBROKERDATE],
				@source_key
			from EDW_Staging.dbo.MAP_DRW_POLICY
			WHERE PolicyCode LIKE 'CLM%'

-- Actuarial LOB for Darwin records
			SELECT    policy_subid
					, financial_product_grp
					, MAX(CONVERT(VARCHAR(4) , YEAR(policy_trx_booking_date)) + 'M' + CASE
									  WHEN MONTH(policy_trx_booking_date) < 10
									  THEN '0'
									  ELSE ''
									  END + CONVERT(VARCHAR(2) , MONTH(policy_trx_booking_date)) + 'D' + CASE
									  WHEN DAY(policy_trx_booking_date) < 10
									  THEN '0'
									  ELSE ''
									  END + CONVERT(VARCHAR(2) , DAY(policy_trx_booking_date))) AS MaxDate
			INTO #temp_T2
			FROM SRC_DRW_DB.dbo.V_EDW_TRANSACTIONS_FULL_WITH_CDC trx
			GROUP BY policy_subid, financial_product_grp

			--SELECT policy_subid, COUNT(*) FROM #temp_T2 GROUP BY policy_subid HAVING COUNT(*) > 1 ORDER BY policy_subid

			--SELECT TOp 10 * FROM EDW_Staging.Dragon.Policy WHERE PolicyCode = 'D2571842'
			--SELECT TOp 10 * FROM #temp_T2 WHERE policy_subid = 2571842
			--SELECT TOp 10 * FROM #temp_T2 WHERE policy_subid = 2976448

			/*
			--current update
			UPDATE  EDW_Staging.Dragon.Policy
			SET     ACTUARIAL_LOB = CASE WHEN financial_product_grp IS NULL OR financial_product_grp = '' THEN 'Uncoded' ELSE financial_product_grp	END
			FROM    EDW_Staging.Dragon.Policy att_plcy
					LEFT OUTER JOIN #temp_T2 T2 ON att_plcy.PolicyCode = 'D' + T2.policy_subid COLLATE database_default
			*/
			--proposed update
			UPDATE  EDW_Staging.Dragon.Policy
			SET     ACTUARIAL_LOB = CASE WHEN financial_product_grp IS NULL OR financial_product_grp = '' THEN 'Uncoded' ELSE financial_product_grp	END
			FROM    EDW_Staging.Dragon.Policy att_plcy
                LEFT OUTER JOIN (
                  SELECT DISTINCT policy_subid, financial_product_grp, MaxDate
                  , ROW_NUMBER() OVER ( PARTITION BY policy_subid ORDER BY policy_subid, financial_product_grp ) AS RowNum
                  FROM #temp_T2 T2
                  WHERE 1 = 1
				  --AND policy_subid = 2571842
                ) T2
                ON att_plcy.PolicyCode = 'D' + T2.policy_subid COLLATE database_default
        WHERE 1 = 1
        AND T2.RowNum = 1
        --AND att_plcy.PolicyCode = 'D2571842'


-- NYFTZ Updates
-- Class 1
        UPDATE  attp
		SET 
                SUBNYFTZCLASS = '1'
        FROM    EDW_Staging.Dragon.Policy attp
                INNER JOIN EDW_PREPROD.cognos.att_plcy_lob lob ON attp.LineOfBusinessCode = lob.plcy_lob_cd and lob.end_date = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_NYFTZ_OVERRIDES OVR ON OVR.PLCY_LOB_NAME collate database_default = left(lob.be_name,50) AND OVR.FTZ_Class = '1'
        WHERE   ISNULL(SUBNYFTZCODE, '-9999') <> '1';

-- Class 2
        UPDATE  attp
		SET 
                SUBNYFTZCLASS = '2'
        FROM    EDW_Staging.Dragon.Policy attp
                INNER JOIN EDW_PREPROD.cognos.att_plcy_lob lob ON attp.LineOfBusinessCode = lob.plcy_lob_cd and lob.end_date = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_NYFTZ_OVERRIDES OVR ON OVR.PLCY_LOB_NAME collate database_default = left(lob.be_name,50) AND OVR.FTZ_Class = '2'
        WHERE   ISNULL(SUBNYFTZCODE, '-9999') <> '2';
		
-- Non-FTZ
        UPDATE  attp
		SET 
                SUBNYFTZCLASS = 'N'
        FROM    EDW_Staging.Dragon.Policy attp
                INNER JOIN EDW_PREPROD.cognos.att_plcy_lob lob ON attp.LineOfBusinessCode = lob.plcy_lob_cd and lob.end_date = '12/31/9999'
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_NYFTZ_OVERRIDES OVR ON OVR.PLCY_LOB_NAME collate database_default = left(lob.be_name,50) AND OVR.FTZ_Class = 'Non-FTZ'
        WHERE   ISNULL(SUBNYFTZCODE, '-9999') <> 'Non-FTZ';

        UPDATE  EDW_Staging.Dragon.Policy
        SET     PolicySubProduct = CASE WHEN ty.be_name IN (
                                              'Fac Proportional',
                                              'Reinsurance (Treaty)',
                                              'Reinsurance International',
                                              'Treaty RI' ) THEN 'Other'
                                         ELSE PolicySubProduct
                                    END
        FROM    EDW_Staging.Dragon.Policy att
                INNER JOIN EDW_PREPROD.cognos.att_plcy_lob lob ON att.LineOfBusinessCode = lob.plcy_lob_cd and lob.end_date = '12/31/9999'
                INNER JOIN EDW_PREPROD.cognos.att_plcy_type ty ON att.PolicyTypeCode = ty.plcy_type_cd and ty.end_date = '12/31/9999'
        WHERE   PolicySubProduct IS NULL AND lob.BE_NAME <> 'Uncoded'

		-- Update SubProducts where null based upon mapping table
        UPDATE  att
        SET     PolicySubProduct = lkp.POLICY_SUBPRODUCT
        FROM    EDW_Staging.Dragon.Policy att
                INNER JOIN edw_preprod.dbo.LOOKUP_SUBPRODUCT lkp ON lkp.LOB_CD collate database_default = att.LineOfBusinessCode
        WHERE   att.PolicySubProduct IS NULL

	-- 2014-09-26 changes as per Andrew Starr - tp ME CCB 4130
        UPDATE  EDW_Staging.Dragon.Policy
        SET     DEPT_CD = 'C6' ,
                PolicyTypeCode = 'CAS'
        WHERE   PolicyReferenceID = '0309-1722-P/1320745'

    -- Hartan Primary Construction Fix INC0173172 / CCB 4223
        UPDATE  att
        SET     DEPT_CD = 'C5'
        FROM    EDW_Staging.Dragon.Policy att
                INNER JOIN EDW_PREPROD.cognos.att_uw uw ON uw.uw_cd = att.Employee_UnderwriterCode and uw.end_date = '12/31/9999'
                INNER JOIN EDW_PREPROD.cognos.att_brkr brk ON brk.brkr_cd = att.Company_BrokerCode and brk.end_date = '12/31/9999'
        WHERE   1 = 1
                AND att.DEPT_CD = 'CPC'
                AND uw.uw_last_nm IN ( 'Panchal', 'Pianowski' )
                AND att.PolicyRecordTypeCode = '2'
                AND brk.be_name LIKE 'hartan brokerage%' 

	-- Change Renewal Indicator on Insteel Knight MedAssets and Allscripts
	
        UPDATE  EDW_Staging.Dragon.Policy
        SET     NewRenewalCode = '2',PLCY_RENEW_BUS_CD = 'Y'
        WHERE   PolicyReferenceID collate database_default IN ( SELECT DISTINCT
                                        PLCY_NBR
                              FROM      EDW_PREPROD.dbo.LOOKUP_POLICIES_TO_FIX
                              WHERE     REASON_CD = 'CHGTORENEWAL' )

	-- tom q fix renewal flags for renewal/retention reporting
        UPDATE  EDW_Staging.Dragon.Policy
        SET     NewRenewalCode = '2',PLCY_RENEW_BUS_CD = 'Y'
        FROM    EDW_Staging.Dragon.Policy mp
                INNER JOIN EDW_PREPROD.dbo.LOOKUP_RENEWAL_FIXES rn ON rn.PolicyNumber collate database_default = mp.PolicyReferenceID;

        UPDATE  EDW_Staging.Dragon.Policy
        SET     join_PolicyCode = PolicyCode
        WHERE   join_PolicyCode IS NULL;

	-- clear fake claims from cognos.att_plcy tables
        DELETE FROM [EDW_PREPROD].[cognos].[att_plcy]
        where source_key = 3 and plcy_cd LIKE 'DCLM%';

        DELETE FROM [EDW_PREPROD].[cognos].[att_mstr_plcy]
        where source_key = 3 and mstr_plcy_cd like 'D%CLM-%';

        DELETE FROM [EDW_PREPROD].[cognos].[map_policy]
        where source_key = 3 and MSTR_PLCY_CD like 'DCLM-%';

	-- clear delta policy level 3 and 4 data from cognos.att_mstr_plcy table
        delete from [EDW_PREPROD].[cognos].[att_mstr_plcy]
        where source_key = 3 and policy_level = 3 and mstr_plcy_cd collate database_default in (
                select distinct mstr_plcy_cd_2 FROM [EDW_PREPROD].[cognos].[map_policy]
                where source_key = 3 and MSTR_PLCY_CD collate database_default in (SELECT DISTINCT 'D' + CASE   WHEN  LEN(subid) < 6 THEN  REPLICATE('0',6-LEN(subid)) + subid ELSE  subid END AS subid FROM  SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta))

        delete from [EDW_PREPROD].[cognos].[att_mstr_plcy]
        where source_key = 3 and policy_level = 4 and mstr_plcy_cd collate database_default in (
                select distinct mstr_plcy_cd_3 FROM [EDW_PREPROD].[cognos].[map_policy]
                where source_key = 3 and MSTR_PLCY_CD collate database_default in (SELECT DISTINCT 'D' + CASE   WHEN  LEN(subid) < 6 THEN  REPLICATE('0',6-LEN(subid)) + subid ELSE  subid END AS subid FROM  SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta))

	-- clear delta policy data from cognos.map_policy table
        delete FROM [EDW_PREPROD].[cognos].[map_policy]
        where source_key = 3 and MSTR_PLCY_CD collate database_default in (SELECT DISTINCT 'D' + CASE   WHEN  LEN(subid) < 6 THEN  REPLICATE('0',6-LEN(subid)) + subid ELSE  subid END AS subid FROM  SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)

		/*Gather info for etl_controller*/
			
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

