-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_Policy


CREATE PROCEDURE SSIS.usp_DRW_Policy

AS

/* 
 *  Proc Name: SRC_DRW_DB.SSIS.usp_DRW_Policy

 *	Revision:		2012-05-16 T.Pickrell - Fix data going into SUBPREMOPSPRIMARYLIMIT column of SRC_DRW_DB.dbo.V_EDW_SUBMISSION_FULL_WITH_CDC
 *                                          it was loading SUBPREMOPSATTACH in error
 *				2012-07-24	Gray Eastaugh	New fields added : PROOF_ISSUANCE_DATE,	  ISSUANCE_DATE, MIDTERM_ISSUANCE_DATE,
											ISSUE_COMMENT,  SUBJECTIVITY_ALL_COMPLETE, EMAIL_DATE_BROKER, NOTES_DUE_DATE, NOTES_COMPLETED_SENT_DATE,  ACCOUNTCOORDINATOR
                2012-10-10  tom quinn fix for 2 x branch descs for Bermuda    on join to STG_CBE_BRANCH                                                          
                2012-10-17  tom pickrell code CountryOfOriginCode to assured domicile country instead of hard coding to USD
                2012-11-27  tom pickrell Update proc for subid >= 1000000
				1/2/13		rmm			template
				1/30/13		tap			performance tune
				2/6/13		tap			add puc code and subenrolleesno
				4/15/13		tap			add EXP_DATE_GEN_WARRANTIES
				2/18/14		tap			Add sharp account, quota share, auditable flag, rpg account flag, orig curr code and exchange rate
				3/10/14		tap			Add new business runoff flag
				5/5/14		tap			Add subcancellationdate, CATEGORY_ONTARIO, INDUSTRY_CLASS_ONTARIO, INDUSTRY_CLASS_CODE_ONTARIO, INDUSTRY_STD_EXP_TYPE_ONTARIO & EXPOSURE_UNITS_ONTARIO
				12/24/2014  Edwin Ignaci Add STACKED, STACKED_OVER_SUBID, MIN_EARN, MIN_EARN_PCT
				01/14/2015  Edwin Ignaci Added 1TOM fileds and HazardGroup, IndustryClass to code
				2/17/15		tap			Convert carrier AWSLIC to DSI
				3/11/15		tap			Add EARN_FULLY_AT_INCEPTION flag
				04/27/2015	Edwin Ignaci  Add 73 NEW COLUMNS (SUBLIMITS 45-89, SUBDED 21-48) - IssueId: 1392
				04/28/2015 Edwin Ignaci Add NON_RENEWABLE_INDICATOR flag
				06/16/2015 Edwin Ignaci Add STOP_LOSS_INDICATOR Column
				7/17/15		tap			Convert carrier AWSIC to DNA
				10/13/2015	Edwin Ignaci	- Merge operation added to load data into [EDW_Staging].[dbo].[MAP_DRW_POLICY]  &  EDW_Staging.dbo.STG_CBE_POLICY_DRW tables..
				11/11/2015  Edwin Ignaci	- Modified case statment for COLUMNS: USBusType, USBusTypeFlag Values: International & I
				05/13/2016	Edwin Ignaci - 2 new columns added  to Submission Table Select & Inserts (CEDENT_CARRIER, SUBCREATEDBY)
				08/09/2016	Edwin Ignaci - 1 new column  DR_PLCY_NBR added  to  EDW_Staging.dbo.MAP_DRW_POLICY

				08/19/2016	 Edwin Ignaci - DR_SUBRETRODATE column select list added to MAP_DRW_POLICY & EDW_Staging.dbo.STG_CBE_POLICY_DRW Tables
				19-Sep-2016	 Edwin Ignaci 	SUBPRIORPOLICYNO column select list added to MAP_DRW_POLICY & EDW_Staging.dbo.STG_CBE_POLICY_DRW Tables

				07-Dec-2016  Edwin Ignaci 	CANCELLATION_METHOD column added to Submission Tables
				14-Dec-2016  Edwin Ignaci 	WORKPLACE_HOTLINE, FULL_SRVC_OR_CONTENT_ONLY columns added to Submission Tables
				02-May-2017  Tom Pickrell 	ACC_(NAME,REGION,BRANCH_OFFICE,UNDERWRITER,STATUS,ULTIMATE_DISPOSITION) columns added to Submission Tables
				30-Jan-2019  Tom Pickrell 	SUBDED49 thru SUBDED60 and TRIA_ACCEPTED columns added to Submission Table
				16-Sept-2019 CDA		add SIC from dragon to submission
				24-Sept-2019 CDA		add audit cols for submission

 */

  
    SET NOCOUNT ON
    --SET ANSI_WARNINGS OFF 
	
    DECLARE @v_process_name VARCHAR(100),
        @v_last_processed_event_id BIGINT,
        @v_max_event_id BIGINT,
        @v_process_start_datetime DATETIME,
        @v_process_end_datetime DATETIME,
        @v_rows_processed BIGINT,
        @v_data_datetime DATETIME,
        @v_user_message VARCHAR(8000),
        @v_error INT,
        @v_error_severity INT,
        @v_error_state INT,
        @v_object_name VARCHAR(50)

    SET @v_error = 0
    SET @v_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @v_rows_processed = 0
    SET @v_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION
        
			DELETE FROM EDW_Staging.dbo.MAP_DRW_POLICY WHERE PolicyCode LIKE 'CLM%'

			MERGE EDW_Staging.dbo.MAP_DRW_POLICY AS Dest
    USING 
        ( 
				SELECT  [PolicyCode] = case when LEN(subid) < 6 then REPLICATE('0',  6 - LEN(subid)) + subid else subid end, 
							[PolicyName] = ins.CompanyName, 
							[PolicyEndorsementNumber] = '000', 
							[MasterEndorsementStartDate] = CASE WHEN MONTH(subeffdate) < 10
																THEN '0'
																ELSE ''
														   END
							+ CONVERT(VARCHAR(2),  MONTH(subeffdate)) + '/'
							+ CASE WHEN DAY(subeffdate) < 10 THEN '0'
								   ELSE ''
							  END + CONVERT(VARCHAR(2),  DAY(subeffdate)) + '/'
							+ CONVERT(VARCHAR(4),  YEAR(subeffdate)), 
							[MasterEndorsementEndDate] = CASE WHEN MONTH(subexpdate) < 10
															  THEN '0'
															  ELSE ''
														 END
							+ CONVERT(VARCHAR(2),  MONTH(subexpdate)) + '/'
							+ CASE WHEN DAY(subexpdate) < 10 THEN '0'
								   ELSE ''
							  END + CONVERT(VARCHAR(2),  DAY(subexpdate)) + '/'
							+ CONVERT(VARCHAR(4),  YEAR(subexpdate)), 
							[Kalido_TransactionDateTime] = CASE WHEN MONTH(subeffdate) < 10
																THEN '0'
																ELSE ''
														   END
							+ CONVERT(VARCHAR(2),  MONTH(subeffdate)) + '/'
							+ CASE WHEN DAY(subeffdate) < 10 THEN '0'
								   ELSE ''
							  END + CONVERT(VARCHAR(2),  DAY(subeffdate)) + '/'
							+ CONVERT(VARCHAR(4),  YEAR(subeffdate)), 
							[PolicyReferenceID] = ISNULL(subpolicyno, case when LEN(subid) < 6 then REPLICATE('0', 6 - LEN(subid)) + subid else subid end), 
							[PolicyRenewalOf] = 'NewPolicy', 
							[LastUpdatedDate] = ISNULL(CASE WHEN MONTH(lastupdatedate) < 10
															THEN '0'
															ELSE ''
													   END
													   + CONVERT(VARCHAR(2),  MONTH(lastupdatedate))
													   + '/'
													   + CASE WHEN DAY(lastupdatedate) < 10
															  THEN '0'
															  ELSE ''
														 END
													   + CONVERT(VARCHAR(2),  DAY(lastupdatedate))
													   + '/'
													   + CONVERT(VARCHAR(4),  YEAR(lastupdatedate)), 
													   '01/01/1900'), 
							[AWAC_Percent_Share] = '.0000000', 
							[Commission_Percent] = CASE WHEN subcommrate IS NULL
														THEN '0.0000000'
														WHEN subcommrate = '0'
														THEN '0.0000000'
														WHEN LEN(CONVERT(VARCHAR(20),  CONVERT(FLOAT,  subcommrate)
																 * 100)) = 1
														THEN CONVERT(VARCHAR(20),  CONVERT(FLOAT,  subcommrate)
															 * 100) + '.0000000'
														WHEN LEN(CONVERT(VARCHAR(20),  CONVERT(FLOAT,  subcommrate)
																 * 100)) = 2
														THEN CONVERT(VARCHAR(20),  CONVERT(FLOAT,  subcommrate)
															 * 100) + '.0000000'
														ELSE CONVERT(VARCHAR(20),  CONVERT(FLOAT,  subcommrate)
															 * 100)
															 + REPLICATE('0', 
																  10
																  - LEN(CONVERT(VARCHAR(20),  CONVERT(FLOAT,  subcommrate)
																  * 100)))
												   END, 
							[ReasonCode] = ISNULL(mapreason.awreasoncode,  '-9999'), 	-- TBD		
							[CancellationTermsCode] = '-9999', 
							[ProductCode] = ISNULL(UPPER(LEFT(REPLACE(REPLACE(REPLACE(REPLACE(productcode, 
																  ' ',  ''),  '/', 
																  ''),  '-',  ''), 
																  '&',  ''),  25)), 
												   '-9999'), 
							[PolicyTermCode] = DATEDIFF(month,  subeffdate, 
														subexpdate), 
							[PolicyFormCode] = CASE WHEN policyform IS NULL
													THEN '-9999'
													ELSE LTRIM(RTRIM('DRPF_'
																  + REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(policyform, 
																  '-',  '_'),  ' ', 
																  ''),  '/',  ''), 
																  '(',  '_'),  ')', 
																  '_')))
											   END, 
							[BranchCode] = CASE WHEN branchdesc IS NULL
													 OR branchdesc = 'AWAC Farmington'
												THEN 'FARMGTN'
												ELSE brn.branchcode
										   END,  -- tbd
							[PolicyCoverageTypeCode] = policycoveragetypecode, 
							[InwardOutwardCode] = '1',  -- inwards
							[PolicyTypeCode] = ISNULL(lob.ProductGroupCode, 
													  '-9999'), 
							[NewRenewalCode] = CASE WHEN subrenewalindicator = 'Y'
													THEN '2'
													ELSE '1'
											   END, 
							[InstallmentFrequencyCode] = '01',  -- single
							[PolicyStatusCode] = ISNULL(stat.AWStatusCode,  '-9999'), 
							[PolicyRecordTypeCode] = CASE WHEN subpolicyno IS NULL
														  THEN '2'
														  ELSE '1'
													 END,  -- 1=policy,  2=quote
							[CountryOfOriginCode] = CAST(ISNULL(ins.domicilecountry,  'USA') AS VARCHAR(5)), 
							[NoOfInstallmentsCode] = '-9999', 
							[Employee_UnderwriterCode] = ISNULL(CASE
																  WHEN LTRIM(RTRIM(subundfirstname))
																  + ' '
																  + LTRIM(RTRIM(subundlastname)) = 'Jeff Anderson'
																  THEN 'JEA'
																  WHEN LTRIM(RTRIM(subundfirstname))
																  + ' '
																  + LTRIM(RTRIM(subundlastname)) = 'Doug Markey'
																  THEN 'DOUMAR'
																  WHEN LTRIM(RTRIM(subundfirstname))
																  + ' '
																  + LTRIM(RTRIM(subundlastname)) = 'Margaret Hyland'
																  THEN 'MARHYN'
																  WHEN LTRIM(RTRIM(subundfirstname))
																  + ' '
																  + LTRIM(RTRIM(subundlastname)) = 'Sue Ann Bauer'
																  THEN 'SUABAU'
																  ELSE UPPER(LEFT(LTRIM(RTRIM(subundfirstname)), 
																  2)
																  + LEFT(LTRIM(RTRIM(subundlastname)), 
																  2)
																  + RIGHT(LTRIM(RTRIM(subundlastname)), 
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
							[Company_AssuredCode] = ISNULL(ins.companycode, 
														   '-9999'), 
							[Company_ReAssuredCode] = '-9999', 
							[Company_RSCBrokerCode] = '-9999', 
							[Company_OriginatingBrokerCode] = '-9999', 
							[CompanyCaptiveCode] = '-9999', 
							[LOBCode] = NULL,  ---- seee LineOfBusinessCode below
							[PolicyInceptionDate] = CASE WHEN MONTH(subeffdate) < 10
														 THEN '0'
														 ELSE ''
													END
							+ CONVERT(VARCHAR(2),  MONTH(subeffdate)) + '/'
							+ CASE WHEN DAY(subeffdate) < 10 THEN '0'
								   ELSE ''
							  END + CONVERT(VARCHAR(2),  DAY(subeffdate)) + '/'
							+ CONVERT(VARCHAR(4),  YEAR(subeffdate)), 
							[PolicyExpiryDate] = CASE WHEN MONTH(subexpdate) < 10
													  THEN '0'
													  ELSE ''
												 END
							+ CONVERT(VARCHAR(2),  MONTH(subexpdate)) + '/'
							+ CASE WHEN DAY(subexpdate) < 10 THEN '0'
								   ELSE ''
							  END + CONVERT(VARCHAR(2),  DAY(subexpdate)) + '/'
							+ CONVERT(VARCHAR(4),  YEAR(subexpdate)), 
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
							[UnderwritingYear] = YEAR(subeffdate), 
							[PolicyInternalStatusCode] = '1',  -- current
							[PLCY_RENEW_BUS_CD] = subrenewalindicator, 
							[PLCY_ASSMD_DIRECT_CD] = CASE WHEN SUBREINSURANCEONLY = 'Y'
														  THEN 'A'
														  ELSE 'D'
													 END,  -- direct (if sub_reinsusrnace = Y then assumed else direct)
				-- [DEPT_CD] revised by Tom Q on 2009-10-19 to add GC and prop
							[DEPT_CD] = CASE WHEN SUBAWPRODUCTLINE = 'P1'
											 THEN 'P1'
											 ELSE SUBAWLOBCODE
										END, 
							[SKELETON_CD] = '0',  -- not skeleton
							[AUTH_CD] = CASE WHEN subpolicyno IS NULL THEN '2'
											 ELSE '1'
										END,  -- 1=auth(policy),  2=unauth(quote), 
							[DateRecieved] = CASE WHEN MONTH(subenterdate) < 10
												  THEN '0'
												  ELSE ''
											 END
							+ CONVERT(VARCHAR(2),  MONTH(subenterdate)) + '/'
							+ CASE WHEN DAY(subenterdate) < 10 THEN '0'
								   ELSE ''
							  END + CONVERT(VARCHAR(2),  DAY(subenterdate)) + '/'
							+ CONVERT(VARCHAR(4),  YEAR(subenterdate)), 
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
							[DateQuoted] = CASE WHEN MONTH(subenterdate) < 10
												THEN '0'
												ELSE ''
										   END
							+ CONVERT(VARCHAR(2),  MONTH(subenterdate)) + '/'
							+ CASE WHEN DAY(subenterdate) < 10 THEN '0'
								   ELSE ''
							  END + CONVERT(VARCHAR(2),  DAY(subenterdate)) + '/'
							+ CONVERT(VARCHAR(4),  YEAR(subenterdate)), 
							[PendingLitDate] = '01/01/1900', 
							[LineOfBusinessCode] = ISNULL(lob.LOB_CD,  '-9999'),  -- check
							[PUCCode] = ISNULL(pol.PUC_CODE,  '-9999'), 
							[SectionCode] = ISNULL(lob.sectioncode,  '-9999'), 
							[FET_Percent] = NULL, 
							[Other_Percent] = NULL, 
							[Tax_Percent] = NULL, 
							[Comm_Percent] = CASE WHEN subcommrate IS NULL
												  THEN '0.0000000'
												  WHEN subcommrate = '0'
												  THEN '0.0000000'
												  WHEN LEN(CONVERT(VARCHAR(20),  CONVERT(FLOAT,  subcommrate)
														   * 100)) = 2
												  THEN CONVERT(VARCHAR(20),  CONVERT(FLOAT,  subcommrate)
													   * 100) + '.0000000'
												  ELSE CONVERT(VARCHAR(20),  CONVERT(FLOAT,  subcommrate)
													   * 100) + REPLICATE('0', 
																  10
																  - LEN(CONVERT(VARCHAR(20),  CONVERT(FLOAT,  subcommrate)
																  * 100)))
											 END, 
							[RSC_Comm_Percent] = NULL, 
							[RI_Override_Percent] = NULL, 
							[IPT_Tax_Flat_Amount] = NULL, 
							[HQ_State] = ISNULL(ins.DomicileState,  '-9999'), 
							[HQ_Country] = CAST(ISNULL(ins.domicilecountry,  'USA') AS VARCHAR(5)), 
							[HQ_Region] = ISNULL(ins.domicileregion,  'NAMER'), 
							[LossAdjusterCode] = '-9999', 
							[AdmittedFlag] = CASE subadmitted
											   WHEN 'Yes' THEN 'Y'
											   WHEN 'No' THEN 'N'
											   ELSE 'Uncoded'
											 END, 
							[ICP] = CASE WHEN CONVERT(DATETIME,  subeffdate) >= '10/20/2008'
										 THEN '0.7'
										 ELSE '0'
									END, 
							[ICP_FLAG] = CASE WHEN CONVERT(DATETIME,  subeffdate) >= '01/01/2008'
											  THEN 'Gross'
											  ELSE 'Net'
										 END, 
							[USBusType] = CASE WHEN subawt2code = 'Runoff'THEN subawt2code
											   WHEN subbusinesstype = 'B' THEN 'Brokerage'
											   WHEN subbusinesstype = 'S' THEN 'Specialty'
											   WHEN subbusinesstype = 'I' THEN 'International'
											   ELSE 'Uncoded'
										  END, 
							[USBusTypeFlag] = CASE WHEN subawt2code = 'Runoff'
												   THEN 'X'
												   WHEN subbusinesstype IN ( 'B', 'S','I' )
												   THEN subbusinesstype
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
							[DRPrimaryExcess] = ISNULL(subprimaryExcess,  'Uncoded'), 
							[DRPublicFlag] = ISNULL(subpublic,  'Uncoded'), 
							[DRReinsuranceOnly] = ISNULL(subreinsuranceonly,  'Uncoded'), 
							[DRSubDefenseIVO] = ISNULL(SubDefenseIVO,  'Uncoded'), 
							[DRSource] = ISNULL(source,  'Uncoded'), 
							[DRSubprogram] = ISNULL(subprogram,  'Uncoded'), 
							[DRTypeOfOrg] = ISNULL(type_of_org,  'Uncoded'), 
							[DRTypeOfOrgID] = ISNULL(type_of_org_id,  '-9999'), 
							[DRSideADIC] = ISNULL(a_side_dic,  'Uncoded'), 
							[DRASPN] = ISNULL(aspn,  'Uncoded'), 
							[DRCoreCraft] = ISNULL(subcorecraft,  'Uncoded'), 
							[DRGoalGroup] = ISNULL(subgoalgroup,  'Uncoded'), 
							[DRPlanGroup] = ISNULL(subplangroup,  'Uncoded'), 
							[DRLineOfBusiness] = ISNULL(sublineofbusiness,  'Uncoded'), 
							[DRLeadGroup] = ISNULL(subleadgroup,  'Uncoded'), 
							[DRStatusComments] = LEFT(substatuscomments,  200), 
							[DRSubmissionID] = case when LEN(subid) < 6 then REPLICATE('0',  6 - LEN(subid)) + subid else subid end, 
							PGM_ProgramManager = CASE WHEN subawt2code = 'Programs' THEN SubProgram ELSE NULL END, 
							[DRPolicyNumber] = ISNULL(subpolicyno, case when LEN(subid) < 6 then REPLICATE('0',  6 - LEN(subid)) + subid else subid end), 
							DRSUBAWPRODUCTLINE = ISNULL(SUBAWPRODUCTLINE,  'Uncoded'), 
							GENIUSEXPIRINGPOLICYNUM = GENIUSEXPIRINGPOLICYNUM, 
							POLICY_HAS_SUBJECTIVITIES = POLICY_HAS_SUBJECTIVITIES, 
							SUBMARKETCAP = SUBMARKETCAP, 
							SUBTOTALASSETS = SUBTOTALASSETS, 
							SUBTOTALREVENUE = SUBTOTALREVENUE, 
							SUBNYFTZCLASS = SUBNYFTZCLASS, 
							SUBNYFTZCODE = SUBNYFTZCODE, 
							SURPLUS_LINES_CONTACT_NAME = SURPLUS_LINES_CONTACT_NAME, 
							SURPLUS_LINES_AGENCY_NAME = SURPLUS_LINES_AGENCY_NAME, 
							SURPLUS_LINES_ADDRESS_1 = SURPLUS_LINES_ADDRESS_1, 
							SURPLUS_LINES_ADDRESS_2 = SURPLUS_LINES_ADDRESS_2, 
							SURPLUS_LINES_CITY = SURPLUS_LINES_CITY, 
							SURPLUS_LINES_STATE = SURPLUS_LINES_STATE, 
							SURPLUS_LINES_ZIP_CODE = SURPLUS_LINES_ZIP_CODE, 
							SURPLUS_LINES_LICENSE_NUMBER = SURPLUS_LINES_LICENSE_NUMBER, 
							SURPLUS_LINES_NJ_TRX_NUMBER = SURPLUS_LINES_NJ_TRX_NUMBER, 
							SURPLUS_LINES_NH_EMP_ID_NUMBER = SURPLUS_LINES_NH_EMP_ID_NUMBER, 
							SUBTREATYALLOC = SUBTREATYALLOC, 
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
							FACULTATIVE_REINSURANCE = FACULTATIVE_REINSURANCE, 
							FACULTATIVE_REINSURANCE2 = FACULTATIVE_REINSURANCE2, 
							SUBPRODUCTIONSEGMENTID = SUBPRODUCTIONSEGMENTID, 
							SUBPRODUCTIONSEGMENTDESC = SUBPRODUCTIONSEGMENTDESC, 
							[REINSDESIGNATIONCODE1] = [REINSDESIGNATIONCODE1], 
							[REINSDESIGNATIONCODE2] = [REINSDESIGNATIONCODE2], 
							[SUBLIMIT1] = [SUBLIMIT1], 
							[SUBLIMIT2] = [SUBLIMIT2], 
							[SUBLIMIT3] = [SUBLIMIT3], 
							[SUBLIMIT4] = [SUBLIMIT4], 
							[SUBLIMIT5] = [SUBLIMIT5], 
							[SUBLIMIT6] = [SUBLIMIT6], 
							[SUBLIMIT7] = [SUBLIMIT7], 
							[SUBLIMIT8] = [SUBLIMIT8], 
							[SUBLIMIT9] = [SUBLIMIT9], 
							[SUBLIMIT10] = [SUBLIMIT10], 
							[SUBLIMIT11] = [SUBLIMIT11], 
							[SUBLIMIT12] = [SUBLIMIT12], 
							[SUBLIMIT13] = [SUBLIMIT13], 
							[SUBLIMIT14] = [SUBLIMIT14], 
							[SUBLIMIT15] = [SUBLIMIT15], 
							[SUBLIMIT16] = [SUBLIMIT16], 
							[SUBLIMIT17] = [SUBLIMIT17], 
							[SUBLIMIT18] = [SUBLIMIT18], 
							[SUBLIMIT19] = [SUBLIMIT19], 
							[SUBLIMIT20] = [SUBLIMIT20], 
							[SUBLIMIT21] = [SUBLIMIT21], 
							[SUBLIMIT22] = [SUBLIMIT22], 
							[SUBLIMIT23] = [SUBLIMIT23], 
							[SUBLIMIT24] = [SUBLIMIT24], 
							[SUBLIMIT25] = [SUBLIMIT25], 
							[SUBLIMIT26] = [SUBLIMIT26], 
							[SUBLIMIT27] = [SUBLIMIT27], 
							[SUBLIMIT28] = [SUBLIMIT28], 
							[SUBLIMIT29] = [SUBLIMIT29], 
							[SUBLIMIT30] = [SUBLIMIT30], 
							[SUBLIMIT31] = [SUBLIMIT31], 
							[SUBLIMIT32] = [SUBLIMIT32], 
							[SUBLIMIT33] = [SUBLIMIT33], 
							[SUBLIMIT34] = [SUBLIMIT34], 
							[SUBLIMIT35] = [SUBLIMIT35], 
							[SUBLIMIT36] = [SUBLIMIT36], 
							[SUBDED1] = [SUBDED1], 
							[SUBDED2] = [SUBDED2], 
							[SUBDED3] = [SUBDED3], 
							[SUBDED4] = [SUBDED4], 
							[SUBDED5] = [SUBDED5], 
							[SUBDED6] = [SUBDED6], 
							[SUBDED7] = [SUBDED7], 
							[SUBDED8] = [SUBDED8], 
							[SUBDED9] = [SUBDED9], 
							[SUBDED10] = [SUBDED10], 
							[SUBDED11] = [SUBDED11], 
							[SUBDED12] = [SUBDED12], 
							[SUBDED13] = [SUBDED13], 
							[SUBDED14] = [SUBDED14], 
							[SUBDED15] = [SUBDED15], 
							[SUBDED16] = [SUBDED16], 
							[SUBDED17] = [SUBDED17], 
							[MIN_QUOTED_PREMIUM] = [MIN_QUOTED_PREMIUM], 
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
							EARN_FULLY_AT_INCEPTION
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
						 , NON_RENEWABLE_INDICATOR
						 , STOP_LOSS_INDICATOR 
						 
						, CEDENT_CARRIER -- New Columns added on 13-May-2016, Edwin I.
						, SUBCREATEDBY		
						, DR_PLCY_NBR = pol.SUBPOLICYNO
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
							LEFT OUTER JOIN (select * from edw_staging.dbo.stg_cbe_branch where BranchCode <> 'BDA') brn ON brn.branchname = pol.branchdesc
							LEFT OUTER JOIN src_drw_db.dbo.MAP_LOB_DRAGON lob ON lob.LOB_CD = pol.subedwlob
							LEFT OUTER JOIN EDW_Staging.dbo.MAP_DRW_PolicyStatus stat ON stat.substatus = pol.substatus
							LEFT OUTER JOIN edw_staging.dbo.MAP_DRW_ReasonCodes mapreason ON mapreason.subreason = pol.substatusreason 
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
				
				CEDENT_CARRIER = src.CEDENT_CARRIER, -- New Columns added on 13-May-2016, Edwin I.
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
					CEDENT_CARRIER,-- New Columns added on 13-May-2016, Edwin I.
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
					
					src.CEDENT_CARRIER,	-- New Columns added on 13-May-2016, Edwin I.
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


			DELETE FROM EDW_Staging.dbo.STG_CBE_POLICY_DRW WHERE PolicyCode LIKE 'DCLM%'

			MERGE EDW_Staging.dbo.STG_CBE_POLICY_DRW AS Dest
    USING 
        (		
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
				CEDENT_CARRIER,-- New Columns added on 13-May-2016, Edwin I.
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


		FROM    EDW_Staging.dbo.MAP_DRW_POLICY
		WHERE	DRSubmissionID in (SELECT distinct case when LEN(subid) < 6 then REPLICATE('0',  6 - LEN(subid)) + subid else subid end FROM SRC_DRW_DB.dbo.V_EDW_SUBMISSION_delta)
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
			DRSubAWProductLine = SRC.DRSubAWProductLine,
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
			CONSTRUCTION = SRC.CONSTRUCTION,
			SUBPREMOPSATTACH = SRC.SUBPREMOPSATTACH,
			SUBPREMOPSPRIMARYLIMIT = SRC.SUBPREMOPSPRIMARYLIMIT,
			SUBPRODUCTSATTACH = SRC.SUBPRODUCTSATTACH,
			SUBPRODUCTSPRIMARYLIMIT = SRC.SUBPRODUCTSPRIMARYLIMIT,
			SUBAUTOATTACH = SRC.SUBAUTOATTACH,
			SUBAUTOPRIMARYLIMIT = SRC.SUBAUTOPRIMARYLIMIT,
			SUBTREATYALLOC = SRC.SUBTREATYALLOC,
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
			STOP_LOSS_INDICATOR  = SRC.STOP_LOSS_INDICATOR,
			
			CEDENT_CARRIER = src.CEDENT_CARRIER,-- New Columns added on 13-May-2016, Edwin I.
			SUBCREATEDBY = src.SUBCREATEDBY,
			DR_PLCY_NBR = src.DR_PLCY_NBR,
			DR_SUBRETRODATE = src.DR_SUBRETRODATE,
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
			SUBSIC = src.subsic,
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
						CEDENT_CARRIER, -- New Columns added on 13-May-2016, Edwin I.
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
		VALUES    
			( 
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
				SRC.DRSubAWProductLine,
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
				SRC.CONSTRUCTION,
				SRC.SUBPREMOPSATTACH,
				SRC.SUBPREMOPSPRIMARYLIMIT,
				SRC.SUBPRODUCTSATTACH,
				SRC.SUBPRODUCTSPRIMARYLIMIT,
				SRC.SUBAUTOATTACH,
				SRC.SUBAUTOPRIMARYLIMIT,
				SRC.SUBTREATYALLOC,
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
				SRC.CEDENT_CARRIER, -- New Columns added on 13-May-2016, Edwin I.
				SRC.SUBCREATEDBY,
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
				src.subsic,
		  		src.SUBAUDITFREQUENCY, 
	  			src.SUBPREMAUDITAPPDATE, 
	  			src.SUBPREMAUDITBROKERDATE

		);
			
			/* End  of logic */
						
		/*Gather info for etl_controller*/
			
        SET @v_rows_processed = ROWCOUNT_BIG()
        SET @v_last_processed_event_id = SCOPE_IDENTITY()
        SET @v_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @v_max_event_id = ISNULL(@v_last_processed_event_id,
                                         @v_max_event_id)
            
        SELECT  @v_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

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

        SET @v_user_message = 'Error: Loading destination_table_name between '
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
        SELECT  *
        FROM    etl.dbo.error_log

    END CATCH	

