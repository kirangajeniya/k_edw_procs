-- Database: SRC_DRW_DB
-- Schema: SSIS
-- Procedure: usp_DRW_RI_Att_Plcy_Drw_Map_Policy_Drw


CREATE PROCEDURE SSIS.usp_DRW_RI_Att_Plcy_Drw_Map_Policy_Drw
AS 

	/*****************************************************************************
	**		Name:	SSIS.usp_DRW_RI_Att_Plcy_Drw_Map_Policy_Drw
	**		Desc:	add description here



			07/24/2009	rmotiani
			1/2/13		rmm			template
			1/30/13		tap			performance tune


	**
	**
	******************************************************************************/

    SET NOCOUNT ON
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
        @vs_object_name VARCHAR(50)

    SET @vn_error = 0
    SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID)+'.'+OBJECT_NAME(@@PROCID)
    SET @vn_rows_processed = 0
    SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

    BEGIN TRY 

        BEGIN TRANSACTION 

			DELETE EDW_PREPROD.dbo.ATT_PLCY_DRW WHERE BE_ID LIKE 'DRI_%'
			DELETE EDW_PREPROD.dbo.ATT_PLCY_EDW WHERE BE_ID LIKE 'DRI_%'
			DELETE EDW_PREPROD.dbo.MAP_POLICY_DRW WHERE BE_ID LIKE 'DRI_%'

			INSERT INTO EDW_PREPROD.dbo.ATT_PLCY_DRW
				(
				BE_ID, 
				START_DATE, 
				END_DATE, 
				BE_NAME, 
				PLCY_CD, 
				MSTR_PLCY_CD, 
				PLCY_ENDRSMNT_NUM, 
				PLCY_NBR, 
				PLCY_RENEW_OF, 
				LAST_UPDT_DT, 
				AWAC_PCT_SHARE, 
				COMM_P_1, 
				INCEPT__1, 
				EXP__1, 
				WRTTN_DT, 
				PLCY_ADMITTED_FLAG, 
				RECVD_DT, 
				BOUND_DT, 
				QUOTE_DT, 
				PENDLIT_DT, 
				ICP, 
				ICP_FLAG, 
				US_BUSINESS_TYPE, 
				US_BUSINESS_TYPE_FLAG, 
				UW__1, 
				ADR_LEVEL, 
				PGM_POL_REVENUE, 
				PGM_, 
				PGM_SECONDARY_CODE, 
				POL_COUNT_TYPE, 
				POL_COUNT_NUMBER, 
				POLICY_SOURCE, 
				POLICY_SUBPRODUCT, 
				PGM_PROGRAM_MANAGER, 
				DR, 
				DR_PUBLICFLAG,	
				DR_REINSURANCEONLY, 
				DR_SUBDEFENSEIVO, 
				DR_SOURCE, 
				DR_SUBPROGRAM, 
				DR_TYPEOFORG, 
				DR_TYPEOFORGID, 
				DR_SIDEADIC, 
				DR_ASPN, 
				DR_CORECRAFT, 
				DR_GOALGROUP, 
				DR_PLANGROUP, 
				DR_LINEOFBUSINESS, 
				DR_LEADGROUP, 
				DR_STATUSCOMMENTS, 
				DR_SUBMISSIONID
				)
			SELECT
				PolicyCode as BE_ID, 
				'01/01/1990' as START_DATE, 
				'12/31/9999' as END_DATE, 
				PolicyName AS BE_NAME, 
				PolicyCode as PLCY_CD, 
				PolicyCode as MSTR_PLCY_CD, 
				PolicyEndorsementNumber AS PLCY_ENDRSMNT_NUM, 
				PolicyReferenceID AS PLCY_NBR, 
				PolicyRenewalOf AS PLCY_RENEW_OF, 
				LastUpdatedDate AS LAST_UPDT_DT, 
				AWAC_Percent_Share AS AWAC_PCT_SHARE, 
				Commission_Percent AS COMM_P_1, 
				PolicyInceptionDate AS INCEPT__1, 
				PolicyExpiryDate AS EXP__1, 
				PolicyWrittenDate AS WRTTN_DT, 
				AdmittedFlag AS PLCY_ADMITTED_FLAG, 
				DateRecieved AS RECVD_DT, 
				BoundDate AS BOUND_DT, 
				DateQuoted AS QUOTE_DT, 
				PendingLitDate AS PENDLIT_DT, 
				ICP AS ICP, 
				ICP_FLAG AS ICP_FLAG, 
				USBusType AS US_BUSINESS_TYPE, 
				USBusTypeFlag AS US_BUSINESS_TYPE_FLAG, 
				UnderwritingYear AS UW__1, 
				ADRLevel AS ADR_LEVEL, 
				PGM_RevenuePerPolicy AS PGM_POL_REVENUE, 
				PGM_PrimaryClass AS PGM_, 
				PGM_SecondaryClass AS PGM_SECONDARY_CODE, 
				NULL AS POL_COUNT_TYPE, 
				NULL AS POL_COUNT_NUMBER, 
				PolicySource AS POLICY_SOURCE, 
				PolicySubProduct AS POLICY_SUBPRODUCT, 
				PGM_ProgramManager AS PGM_PROGRAM_MANAGER, 
				DRPrimaryExcess AS DR, 
				DRPublicFlag AS DR_PUBLICFLAG,	
				DRReinsuranceOnly AS DR_REINSURANCEONLY, 
				DRSubDefenseIVO AS DR_SUBDEFENSEIVO, 
				DRSource AS DR_SOURCE, 
				DRSubprogram AS DR_SUBPROGRAM, 
				DRTypeOfOrg AS DR_TYPEOFORG, 
				DRTypeOfOrgID AS DR_TYPEOFORGID, 
				DRSideADIC AS DR_SIDEADIC, 
				DRASPN AS DR_ASPN, 
				DRCoreCraft AS DR_CORECRAFT, 
				DRGoalGroup AS DR_GOALGROUP, 
				DRPlanGroup AS DR_PLANGROUP, 
				DRLineOfBusiness AS DR_LINEOFBUSINESS, 
				DRLeadGroup AS DR_LEADGROUP, 
				DRStatusComments AS DR_STATUSCOMMENTS, 
				DRSubmissionID AS DR_SUBMISSIONID
			FROM
				EDW_STAGING.dbo.STG_CBE_POLICY_DRW_RI POL 

			INSERT INTO EDW_PREPROD.dbo.ATT_PLCY_EDW
					   ([BE_ID]
					   ,[START_DATE]
					   ,[END_DATE]
					   ,[BE_NAME]
					   ,[PLCY_CD]
					   ,[MSTR_PLCY_CD]
					   ,[UW__1]
					   ,[PGM_]
					   ,[POLICY_SOURCE]
					   ,[PGM_PROGRAM_MANAGER]
					   ,[DR_TYPEOFORG]
					   ,[DR_CORECRAFT]
					   ,[COMM_P_1]
					   ,[WRTTN_DT]
					   ,[PLCY_ADMITTED_FLAG]
					   ,[RECVD_DT]
					   ,[QUOTE_DT]
					   ,[ICP]
					   ,[POLICY_SUBPRODUCT]
					   ,[DR_GOALGROUP]
					   ,[BOUND_DT]
					   ,[ICP_FLAG]
					   ,[US_BUSINESS_TYPE]
					   ,[ADR_LEVEL]
					   ,[PGM_POL_REVENUE]
					   ,[PGM_SECONDARY_CODE]
					   ,[POL_COUNT_NUMBER]
					   ,[DR]
					   ,[DR_PUBLICFLAG]
					   ,[DR_REINSURANCEONLY]
					   ,[DR_SUBPROGRAM]
					   ,[DR_TYPEOFORGID]
					   ,[DR_SIDEADIC]
					   ,[DR_PLANGROUP]
					   ,[DR_LINEOFBUSINESS]
					   ,[DR_LEADGROUP]
					   ,[PLCY_ENDRSMNT_NUM]
					   ,[PLCY_NBR]
					   ,[PLCY_RENEW_OF]
					   ,[LAST_UPDT_DT]
					   ,[AWAC_PCT_SHARE]
					   ,[INCEPT__1]
					   ,[EXP__1]
					   ,[PENDLIT_DT]
					   ,[US_BUSINESS_TYPE_FLAG]
					   ,[POL_COUNT_TYPE]
					   ,[DR_SUBDEFENSEIVO]
					   ,[DR_SOURCE]
					   ,[DR_ASPN]
					   ,[DR_STATUSCOMMENTS]
					   ,[DR_SUBMISSIONID])

			SELECT [BE_ID]
				  ,convert(datetime, [START_DATE] )
				  ,convert(datetime, [END_DATE] )
				  ,[BE_NAME]
				  ,[PLCY_CD]
				  ,[MSTR_PLCY_CD]
				  ,[UW__1]
				  ,[PGM_]
				  ,[POLICY_SOURCE]
				  ,[PGM_PROGRAM_MANAGER]
				  ,[DR_TYPEOFORG]
				  ,[DR_CORECRAFT]
				  ,[COMM_P_1]
				  ,convert(datetime, [WRTTN_DT] )
				  ,[PLCY_ADMITTED_FLAG]
				  ,convert(datetime, [RECVD_DT] )
				  ,convert(datetime, [QUOTE_DT] )
				  ,[ICP]
				  ,[POLICY_SUBPRODUCT]
				  ,[DR_GOALGROUP]
				  ,convert(datetime, [BOUND_DT] )
				  ,[ICP_FLAG]
				  ,[US_BUSINESS_TYPE]
				  ,[ADR_LEVEL]
				  ,[PGM_POL_REVENUE]
				  ,[PGM_SECONDARY_CODE]
				  ,[POL_COUNT_NUMBER]
				  ,[DR]
				  ,[DR_PUBLICFLAG]
				  ,[DR_REINSURANCEONLY]
				  ,[DR_SUBPROGRAM]
				  ,[DR_TYPEOFORGID]
				  ,[DR_SIDEADIC]
				  ,[DR_PLANGROUP]
				  ,[DR_LINEOFBUSINESS]
				  ,[DR_LEADGROUP]
				  ,[PLCY_ENDRSMNT_NUM]
				  ,[PLCY_NBR]
				  ,[PLCY_RENEW_OF]
				  ,convert(datetime, [LAST_UPDT_DT] )
				  ,[AWAC_PCT_SHARE]
				  ,convert(datetime, [INCEPT__1] )
				  ,convert(datetime, [EXP__1] )
				  ,convert(datetime, [PENDLIT_DT] )
				  ,[US_BUSINESS_TYPE_FLAG]
				  ,[POL_COUNT_TYPE]
				  ,[DR_SUBDEFENSEIVO]
				  ,[DR_SOURCE]
				  ,[DR_ASPN]
				  ,[DR_STATUSCOMMENTS]
				  ,[DR_SUBMISSIONID]
			FROM EDW_PREPROD.dbo.ATT_PLCY_DRW
			WHERE BE_ID LIKE 'DRI_%'

			-- BUILD Coverages
			INSERT INTO EDW_PREPROD.dbo.MAP_POLICY_DRW
				(
				BE_ID, 
				START_DATE, 
				END_DATE, 
				UL, 
				BRCH_GRP, 
				HIGHLVL_BRKRGRP, 
				SKELETON_RISK_FLG, 
				AUTHORIZED_FLG, 
				MASTERCLASS1, 
				RENEW_BUS, 
				ASSMD_DIRECT, 
				RISK_LOC_REG, 
				RISK_LOC_CTRY, 
				RISK_LOC_ST, 
				GEO_CLASS, 
				CONST, 
				PLCY_INTRNL_STAT, 
				PLCY_COV_TYPE, 
				INWD_OTWD, 
				PLCY_TYPE, 
				NEW_RENEW, 
				PLCY_FORM, 
				PLCY_TERM, 
				PROD,	
				CANC_TERM, 
				REASON, 
				INST_FREQ, 
				PLCY_STAT, 
				PLCY_REC_TYPE, 
				CTRY_OF_ORIG, 
				NBR_OF_INST, 
				LOB, PUC, 
				PROD_GRP, 
				UW, 
				U_A, 
				INSRD, 
				ASSRD, 
				REASSRD, 
				RSC, 
				ORIG_BRKR, 
				CAPTIVE, 
				BRKR_CONT, 
				ORIG_BRKR_CONT_CD, 
				MSTR_PLCY, 
				MSTR_PLCY_CD, 
				MSTR_PLCY_TYPE, 
				MSTR_PLCY_MTYPES, 
				MSTR_PLCY_1, 
				MSTR_PLCY_CD_1, 
				MSTR_PLCY_TYPE_1, 
				MSTR_PLCY_MTYPES_1, 
				MSTR_PLCY_2, 
				MSTR_PLCY_CD_2, 
				MSTR_PLCY_TYPE_2, 
				MSTR_PLCY_MTYPES_2, 
				MSTR_PLCY_3, 
				MSTR_PLCY_CD_3, 
				MSTR_PLCY_TYPE_3, 
				MSTR_PLCY_MTYPES_3, 
				PLCY_SECT_DET, 
				PLCY, 
				PLCY_SECT, 
				COV, 
				BRKRGRP, 
				BRANCH, 
				PROD_DEPT, 
				ASLOB, 
				NYFTZ, 
				BRKR, 
				SECT, 
				WRDNG, 
				LOSSADJUSTER, 
				SUBJ, 
				PLCY_LOB, 
				PLCY_PUC, 
				PLCY_PROD_GRP, 
				PLCY_PROD_DEPT, 
				PLCY_PROD_SECT, 
				RISK_LOC_CTRY_PARENT, 
				RISK_LOC_REG_PARENT, 
				RISK_LOC_ST_PARENT
				)
			SELECT
				COV.BE_ID as BE_ID, 
				'01/01/2008' as START_DATE, 
				'12/31/9999' as END_DATE, 
				'$NOOID' as UL, 
				'46242936' as BRCH_GRP, 
				'10586022' as HIGHLVL_BRKRGRP, 
				'7065168' as SKELETON_RISK_FLG, 
				ATF.BE_ID as AUTHORIZED_FLG, 
				MC1.BE_ID as MASTERCLASS1, 
				RB.BE_ID as RENEW_BUS, 
				AD.BE_ID as ASSMD_DIRECT, 
				RR.BE_ID as RISK_LOC_REG, 
				RLC.BE_ID as RISK_LOC_CTRY, 
				RS.BE_ID as RISK_LOC_ST, 
				'7060927' as GEO_CLASS, 
				'7060989' as CONST, 
				'7056268' as PLCY_INTRNL_STAT, 
				PCT.BE_ID as PLCY_COV_TYPE, 
				IOC.BE_ID as INWD_OTWD, 
				APT.BE_ID as PLCY_TYPE, 
				NRF.BE_ID as NEW_RENEW, 
				PF.BE_ID as PLCY_FORM, 
				PT.BE_ID as PLCY_TERM, 
				PRD.BE_ID as PROD,	
				CT.BE_ID as CANC_TERM, 
				RC.BE_ID as REASON, 
				IFQ.BE_ID as INST_FREQ, 
				PSC.BE_ID AS PLCY_STAT, 
				PRT.BE_ID AS PLCY_REC_TYPE, 
				CTO.BE_ID AS CTRY_OF_ORIG, 
				NII.BE_ID AS NBR_OF_INST, 
				LOB.BE_ID AS LOB, 
				'7059664' AS PUC, 
				'7085464' AS PROD_GRP, 
				UW.BE_ID AS UW, 
				UWA.BE_ID AS U_A, 
				INS.BE_ID AS INSRD, 
				ASS.old_BE_ID AS ASSRD, 
				RAS.BE_ID AS REASSRD, 
				RSC.BE_ID AS RSC, 
				OGB.BE_ID AS ORIG_BRKR, 
				CAP.BE_ID AS CAPTIVE, 
				BKC.BE_ID AS BRKR_CONT, 
				INS.BE_ID AS ORIG_BRKR_CONT_CD, 
				PolicyCode AS MSTR_PLCY, 
				PolicyCode AS MSTR_PLCY_CD, 
				'16944' AS MSTR_PLCY_TYPE, 
				'16944' AS MSTR_PLCY_MTYPES, 
				LEFT(COV.be_id,LEN(COV.be_id)-6) AS MSTR_PLCY_1, 
				LEFT(COV.be_id,LEN(COV.be_id)-6) AS MSTR_PLCY_CD_1, 
				'16957' AS MSTR_PLCY_TYPE_1, 
				'16957' AS  MSTR_PLCY_MTYPES_1, 
				LEFT(COV.be_id,LEN(COV.be_id)-3) AS MSTR_PLCY_2, 
				LEFT(COV.be_id,LEN(COV.be_id)-3) AS MSTR_PLCY_CD_2, 
				'16931' AS MSTR_PLCY_TYPE_2, 
				'16931' AS MSTR_PLCY_MTYPES_2, 
				COV.BE_ID AS MSTR_PLCY_3, 
				COV.COV_CD AS MSTR_PLCY_CD_3, 
				'16970' AS MSTR_PLCY_TYPE_3, 
				'16970' AS MSTR_PLCY_MTYPES_3, 
				LEFT(COV.be_id,LEN(COV.be_id)-3) AS PLCY_SECT_DET, 
				PolicyCode as PLCY, 
				LEFT(COV.be_id,LEN(COV.be_id)-6) AS PLCY_SECT,	
				COV.BE_ID AS COV, 
				'10596666' AS BRKRGRP, 
				BRCH.BE_ID AS BRANCH, 
				PDT.BE_ID AS PROD_DEPT,	
				'29210111' AS ASLOB, 
				'29210311' AS NYFTZ, 
				BRK.BE_ID AS BRKR ,
				ASCT.BE_ID AS SECT, 
				'$NOOID' AS WRDNG, 
				'$NOOID' AS LOSSADJUSTER, 
				'$NOOID' AS SUBJ, 
				PLCY_LOB.BE_ID AS PLCY_LOB, 
				'7057014' AS PLCY_PUC, 
				'7056614' as PLCY_PROD_GRP, 
				PLCY_PROD_DEPT.BE_ID as PLCY_PROD_DEPT,
				PPC.BE_ID AS PLCY_PROD_SECT, 
				RLC.BE_ID as RISK_LOC_CTRY, 
				RR.BE_ID as RISK_LOC_REG, 
				RS.BE_ID as RISK_LOC_ST
			FROM
				EDW_STAGING.dbo.STG_CBE_POLICY_DRW_RI POL INNER JOIN
				EDW_PREPROD.dbo.ATT_MASTERCLASS1 MC1 ON POL.DEPT_CD=MC1.MASTERCLASS1_CD collate database_default AND MC1.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_AUTHORIZED_FLG ATF ON POL.AUTH_CD=ATF.AUTHORIZED_FLG_CD collate database_default AND ATF.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RENEW_BUS RB ON POL.PLCY_RENEW_BUS_CD=RB.RENEW_BUS_CD collate database_default AND RB.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_ASSMD_DIRECT AD ON POL.PLCY_ASSMD_DIRECT_CD=AD.ASSMD_DIRECT_CD collate database_default AND AD.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RISK_LOC_REG RR ON POL.HQ_Region=RR.RISK_LOC_REG_CD collate database_default AND RR.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RISK_LOC_CTRY RLC ON POL.HQ_Country=RLC.RISK_LOC_CTRY_CD collate database_default AND RLC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RISK_LOC_ST RS ON POL.HQ_State=RS.RISK_LOC_ST_CD collate database_default AND  RS.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_COV_TYPE PCT ON POL.PolicyCoverageTypeCode=PCT.PLCY_COV_TYPE_CD collate database_default AND  PCT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_INWD_OTWD IOC ON POL.InwardOutwardCode=IOC.INWD_OTWD_CD collate database_default AND  IOC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_TYPE APT ON POL.PolicyTypeCode=APT.PLCY_TYPE_CD collate database_default AND  APT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_NEW_RENEW NRF ON POL.NewRenewalCode=NRF.NEW_RENEW_CD collate database_default AND  NRF.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_FORM PF ON POL.PolicyFormCode=PF.PLCY_FORM_CD collate database_default AND  PF.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_TERM PT ON POL.PolicyTermCode=PT.PLCY_TERM_CD collate database_default AND  PT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PROD PRD ON POL.ProductCode=PRD.PROD_CD collate database_default AND  PRD.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_CANC_TERM CT ON POL.CancellationTermsCode=CT.CANC_TERM_CD collate database_default AND  CT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_REASON RC ON POL.ReasonCode=RC.REASON_CD collate database_default AND  RC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_INST_FREQ IFQ ON POL.InstallmentFrequencyCode=IFQ.INST_FREQ_CD collate database_default AND  IFQ.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_STAT PSC ON POL.PolicyStatusCode=PSC.PLCY_STAT_CD collate database_default AND  PSC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_REC_TYPE PRT ON POL.PolicyRecordTypeCode=PRT.PLCY_REC_TYPE_CD collate database_default AND  PRT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_CTRY_OF_ORIG CTO ON POL.CountryOfOriginCode=CTO.CTRY_OF_ORIG_CD collate database_default AND  CTO.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_NBR_OF_INST NII ON POL.NoOfInstallmentsCode=NII.NBR_OF_INST_CD collate database_default AND  NII.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_LOB LOB ON POL.LineOfBusinessCode=LOB.LOB_CD collate database_default AND  LOB.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_LOB PLCY_LOB ON POL.LineOfBusinessCode=PLCY_LOB.PLCY_LOB_CD collate database_default AND  PLCY_LOB.END_DATE ='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_UW UW ON POL.Employee_UnderwriterCode=UW.UW_CD collate database_default AND  UW.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_U_A UWA ON POL.Employee_UACode=UWA.U_A_CD collate database_default AND  UWA.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_INSRD INS ON POL.Company_InsuredCode=INS.INSRD_CD collate database_default AND  INS.END_DATE='12/31/9999' LEFT OUTER  JOIN
				EDW_PREPROD.cognos.ATT_ASSRD ASS ON POL.Company_AssuredCode=ASS.ASSRD_CD collate database_default AND  ASS.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_REASSRD RAS ON POL.Company_ReAssuredCode=RAS.REASSRD_CODE collate database_default AND  RAS.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RSC RSC ON POL.Company_RSCBrokerCode=RSC.RSC_CD collate database_default AND  RSC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_ORIG_BRKR OGB ON POL.Company_OriginatingBrokerCode=OGB.ORIG_BRKR_CD collate database_default AND  OGB.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_CAPTIVE CAP ON POL.CompanyCaptiveCode=CAP.CAPTIVE_CD collate database_default AND  CAP.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_BRKR_CONT BKC ON POL.BrokerContact_BrokerCode=BKC.BRKR_CONT_CD collate database_default AND  BKC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_BRANCH BRCH ON POL.BranchCode=BRCH.BRANCH_CD collate database_default AND  BRCH.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PROD_DEPT PDT ON POL.DEPT_CD=PDT.PROD_DEPT_CD collate database_default AND  PDT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_PROD_DEPT PLCY_PROD_DEPT ON POL.DEPT_CD=PLCY_PROD_DEPT.PLCY_PROD_DEPT_CD collate database_default AND  PLCY_PROD_DEPT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_BRKR BRK ON POL.Company_BrokerCode=BRK.BRKR_CD collate database_default AND BRK.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_PROD_SECT PPC ON POL.SectionCode=PPC.PLCY_PROD_SECT_CD collate database_default AND PPC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_COV_DRW COV ON POL.PolicyCode=COV.Policy_Code collate database_default INNER JOIN
				EDW_PREPROD.dbo.ATT_SECT ASCT ON POL.DEPT_CD=ASCT.SECT_CD collate database_default AND ASCT.END_DATE='12/31/9999'

			-- BUILD SECTION DETAIL
			INSERT INTO EDW_PREPROD.dbo.MAP_POLICY_DRW
				(
				BE_ID, 
				START_DATE, 
				END_DATE, 
				UL, 
				BRCH_GRP, 
				HIGHLVL_BRKRGRP, 
				SKELETON_RISK_FLG, 
				AUTHORIZED_FLG, 
				MASTERCLASS1, 
				RENEW_BUS, 
				ASSMD_DIRECT, 
				RISK_LOC_REG, 
				RISK_LOC_CTRY, 
				RISK_LOC_ST, 
				GEO_CLASS, 
				CONST, 
				PLCY_INTRNL_STAT, 
				PLCY_COV_TYPE, 
				INWD_OTWD, 
				PLCY_TYPE, 
				NEW_RENEW, 
				PLCY_FORM, 
				PLCY_TERM, 
				PROD,	
				CANC_TERM, 
				REASON, 
				INST_FREQ, 
				PLCY_STAT, 
				PLCY_REC_TYPE, 
				CTRY_OF_ORIG, 
				NBR_OF_INST, 
				LOB, 
				PUC, 
				PROD_GRP, 
				UW, 
				U_A, 
				INSRD, 
				ASSRD, 
				REASSRD, 
				RSC, 
				ORIG_BRKR, 
				CAPTIVE, 
				BRKR_CONT, 
				ORIG_BRKR_CONT_CD, 
				MSTR_PLCY, 
				MSTR_PLCY_CD, 
				MSTR_PLCY_TYPE, 
				MSTR_PLCY_MTYPES, 
				MSTR_PLCY_1, 
				MSTR_PLCY_CD_1, 
				MSTR_PLCY_TYPE_1, 
				MSTR_PLCY_MTYPES_1, 
				MSTR_PLCY_2, 
				MSTR_PLCY_CD_2, 
				MSTR_PLCY_TYPE_2, 
				MSTR_PLCY_MTYPES_2, 
				MSTR_PLCY_3, 
				MSTR_PLCY_CD_3, 
				MSTR_PLCY_TYPE_3, 
				MSTR_PLCY_MTYPES_3, 
				PLCY_SECT_DET, 
				PLCY, 
				PLCY_SECT, 
				COV, 
				BRKRGRP, 
				BRANCH, 
				PROD_DEPT, 
				ASLOB, 
				NYFTZ, 
				BRKR, 
				SECT, 
				WRDNG, 
				LOSSADJUSTER, 
				SUBJ, 
				PLCY_LOB, 
				PLCY_PUC, 
				PLCY_PROD_GRP, 
				PLCY_PROD_DEPT, 
				PLCY_PROD_SECT, 
				RISK_LOC_CTRY_PARENT, 
				RISK_LOC_REG_PARENT, 
				RISK_LOC_ST_PARENT
				)
			SELECT
				SECTDET.BE_ID as BE_ID, 
				'01/01/2008' as START_DATE, 
				'12/31/9999' as END_DATE, 
				'$NOOID' as UL, 
				'46242936' as BRCH_GRP, 
				'10586022' as HIGHLVL_BRKRGRP, 
				'7065168' as SKELETON_RISK_FLG, 
				ATF.BE_ID as AUTHORIZED_FLG, 
				MC1.BE_ID as MASTERCLASS1, 
				RB.BE_ID as RENEW_BUS, 
				AD.BE_ID as ASSMD_DIRECT, 
				RR.BE_ID as RISK_LOC_REG, 
				RLC.BE_ID as RISK_LOC_CTRY, 
				RS.BE_ID as RISK_LOC_ST, 
				'7060927' as GEO_CLASS, 
				'7060989' as CONST, 
				'7056268' as PLCY_INTRNL_STAT, 
				PCT.BE_ID as PLCY_COV_TYPE, 
				IOC.BE_ID as INWD_OTWD, 
				APT.BE_ID as PLCY_TYPE, 
				NRF.BE_ID as NEW_RENEW, 
				PF.BE_ID as PLCY_FORM, 
				PT.BE_ID as PLCY_TERM, 
				PRD.BE_ID as PROD,	
				CT.BE_ID as CANC_TERM, 
				RC.BE_ID as REASON, 
				IFQ.BE_ID as INST_FREQ, 
				PSC.BE_ID AS PLCY_STAT, 
				PRT.BE_ID AS PLCY_REC_TYPE, 
				CTO.BE_ID AS CTRY_OF_ORIG, 
				NII.BE_ID AS NBR_OF_INST, 
				LOB.BE_ID AS LOB, 
				'7059664' AS PUC, 
				'7085464' AS PROD_GRP, 
				UW.BE_ID AS UW, 
				UWA.BE_ID AS U_A, 
				INS.BE_ID AS INSRD, 
				ASS.old_BE_ID AS ASSRD, 
				RAS.BE_ID AS REASSRD, 
				RSC.BE_ID AS RSC, 
				OGB.BE_ID AS ORIG_BRKR, 
				CAP.BE_ID AS CAPTIVE, 
				BKC.BE_ID AS BRKR_CONT, 
				INS.BE_ID AS ORIG_BRKR_CONT_CD, 
				PolicyCode AS MSTR_PLCY, 
				PolicyCode AS MSTR_PLCY_CD, 
				'16944' AS MSTR_PLCY_TYPE, 
				'16944' AS MSTR_PLCY_MTYPES, 
				LEFT(SECTDET.be_id,LEN(SECTDET.be_id)-3) AS MSTR_PLCY_1, 
				LEFT(SECTDET.be_id,LEN(SECTDET.be_id)-3) AS MSTR_PLCY_CD_1, 
				'16957' AS MSTR_PLCY_TYPE_1, 
				'16957' AS  MSTR_PLCY_MTYPES_1, 
				SECTDET.BE_ID AS MSTR_PLCY_2, 
				SECTDET.BE_ID AS MSTR_PLCY_CD_2, 
				'16931' AS MSTR_PLCY_TYPE_2, 
				'16931' AS MSTR_PLCY_MTYPES_2, 
				'$NOOID' AS MSTR_PLCY_3, 
				'Not classified at this level' AS MSTR_PLCY_CD_3, 
				'$NOOID' AS MSTR_PLCY_TYPE_3, 
				'' AS MSTR_PLCY_MTYPES_3, 
				SECTDET.BE_ID AS PLCY_SECT_DET, 
				PolicyCode as PLCY, 
				LEFT(SECTDET.be_id,LEN(SECTDET.be_id)-3) AS PLCY_SECT,	
				'$NOOID' AS COV, 
				'10596666' AS BRKRGRP, 
				BRCH.BE_ID AS BRANCH, 
				PDT.BE_ID AS PROD_DEPT,	
				'29210111' AS ASLOB, 
				'29210311' AS NYFTZ, 
				BRK.BE_ID AS BRKR ,
				ASCT.BE_ID AS SECT, 
				'$NOOID' AS WRDNG, 
				'$NOOID' AS LOSSADJUSTER, 
				'$NOOID' AS SUBJ, 
				PLCY_LOB.BE_ID AS PLCY_LOB, 
				'7057014' AS PLCY_PUC, 
				'7056614' as PLCY_PROD_GRP, 
				PLCY_PROD_DEPT.BE_ID as PLCY_PROD_DEPT,
				PPC.BE_ID AS PLCY_PROD_SECT, 
				RLC.BE_ID as RISK_LOC_CTRY, 
				RR.BE_ID as RISK_LOC_REG, 
				RS.BE_ID as RISK_LOC_ST
			FROM
				EDW_STAGING.dbo.STG_CBE_POLICY_DRW_RI POL INNER JOIN
				EDW_PREPROD.dbo.ATT_MASTERCLASS1 MC1 ON POL.DEPT_CD=MC1.MASTERCLASS1_CD collate database_default AND MC1.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_AUTHORIZED_FLG ATF ON POL.AUTH_CD=ATF.AUTHORIZED_FLG_CD collate database_default AND ATF.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RENEW_BUS RB ON POL.PLCY_RENEW_BUS_CD=RB.RENEW_BUS_CD collate database_default AND RB.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_ASSMD_DIRECT AD ON POL.PLCY_ASSMD_DIRECT_CD=AD.ASSMD_DIRECT_CD collate database_default AND AD.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RISK_LOC_REG RR ON POL.HQ_Region=RR.RISK_LOC_REG_CD collate database_default AND RR.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RISK_LOC_CTRY RLC ON POL.HQ_Country=RLC.RISK_LOC_CTRY_CD collate database_default AND RLC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RISK_LOC_ST RS ON POL.HQ_State=RS.RISK_LOC_ST_CD collate database_default AND  RS.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_COV_TYPE PCT ON POL.PolicyCoverageTypeCode=PCT.PLCY_COV_TYPE_CD collate database_default AND  PCT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_INWD_OTWD IOC ON POL.InwardOutwardCode=IOC.INWD_OTWD_CD collate database_default AND  IOC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_TYPE APT ON POL.PolicyTypeCode=APT.PLCY_TYPE_CD collate database_default AND  APT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_NEW_RENEW NRF ON POL.NewRenewalCode=NRF.NEW_RENEW_CD collate database_default AND  NRF.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_FORM PF ON POL.PolicyFormCode=PF.PLCY_FORM_CD collate database_default AND  PF.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_TERM PT ON POL.PolicyTermCode=PT.PLCY_TERM_CD collate database_default AND  PT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PROD PRD ON POL.ProductCode=PRD.PROD_CD collate database_default AND  PRD.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_CANC_TERM CT ON POL.CancellationTermsCode=CT.CANC_TERM_CD collate database_default AND  CT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_REASON RC ON POL.ReasonCode=RC.REASON_CD collate database_default AND  RC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_INST_FREQ IFQ ON POL.InstallmentFrequencyCode=IFQ.INST_FREQ_CD collate database_default AND  IFQ.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_STAT PSC ON POL.PolicyStatusCode=PSC.PLCY_STAT_CD collate database_default AND  PSC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_REC_TYPE PRT ON POL.PolicyRecordTypeCode=PRT.PLCY_REC_TYPE_CD collate database_default AND  PRT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_CTRY_OF_ORIG CTO ON POL.CountryOfOriginCode=CTO.CTRY_OF_ORIG_CD collate database_default AND  CTO.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_NBR_OF_INST NII ON POL.NoOfInstallmentsCode=NII.NBR_OF_INST_CD collate database_default AND  NII.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_LOB LOB ON POL.LineOfBusinessCode=LOB.LOB_CD collate database_default AND  LOB.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_LOB PLCY_LOB ON POL.LineOfBusinessCode=PLCY_LOB.PLCY_LOB_CD collate database_default AND  PLCY_LOB.END_DATE ='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_UW UW ON POL.Employee_UnderwriterCode=UW.UW_CD collate database_default AND  UW.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_U_A UWA ON POL.Employee_UACode=UWA.U_A_CD collate database_default AND  UWA.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_INSRD INS ON POL.Company_InsuredCode=INS.INSRD_CD collate database_default AND  INS.END_DATE='12/31/9999' LEFT OUTER  JOIN
				EDW_PREPROD.cognos.ATT_ASSRD ASS ON POL.Company_AssuredCode=ASS.ASSRD_CD collate database_default AND  ASS.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_REASSRD RAS ON POL.Company_ReAssuredCode=RAS.REASSRD_CODE collate database_default AND  RAS.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RSC RSC ON POL.Company_RSCBrokerCode=RSC.RSC_CD collate database_default AND  RSC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_ORIG_BRKR OGB ON POL.Company_OriginatingBrokerCode=OGB.ORIG_BRKR_CD collate database_default AND  OGB.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_CAPTIVE CAP ON POL.CompanyCaptiveCode=CAP.CAPTIVE_CD collate database_default AND  CAP.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_BRKR_CONT BKC ON POL.BrokerContact_BrokerCode=BKC.BRKR_CONT_CD collate database_default AND  BKC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_BRANCH BRCH ON POL.BranchCode=BRCH.BRANCH_CD collate database_default AND  BRCH.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PROD_DEPT PDT ON POL.DEPT_CD=PDT.PROD_DEPT_CD collate database_default AND  PDT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_PROD_DEPT PLCY_PROD_DEPT ON POL.DEPT_CD=PLCY_PROD_DEPT.PLCY_PROD_DEPT_CD collate database_default AND  PLCY_PROD_DEPT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_BRKR BRK ON POL.Company_BrokerCode=BRK.BRKR_CD collate database_default AND BRK.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_PROD_SECT PPC ON POL.SectionCode=PPC.PLCY_PROD_SECT_CD collate database_default AND PPC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_SECT_DET_DRW SECTDET ON POL.PolicyCode=SECTDET.PLCY_CD collate database_default INNER JOIN
				EDW_PREPROD.dbo.ATT_SECT ASCT ON POL.DEPT_CD=ASCT.SECT_CD collate database_default AND ASCT.END_DATE='12/31/9999'


			-- BUILD SECTION
			INSERT INTO EDW_PREPROD.dbo.MAP_POLICY_DRW
				(
				BE_ID, 
				START_DATE, 
				END_DATE, 
				UL, 
				BRCH_GRP, 
				HIGHLVL_BRKRGRP, 
				SKELETON_RISK_FLG, 
				AUTHORIZED_FLG, 
				MASTERCLASS1, 
				RENEW_BUS, 
				ASSMD_DIRECT, 
				RISK_LOC_REG, 
				RISK_LOC_CTRY, 
				RISK_LOC_ST, 
				GEO_CLASS, 
				CONST, 
				PLCY_INTRNL_STAT, 
				PLCY_COV_TYPE, 
				INWD_OTWD, 
				PLCY_TYPE, 
				NEW_RENEW, 
				PLCY_FORM, 
				PLCY_TERM, 
				PROD,	
				CANC_TERM, 
				REASON, 
				INST_FREQ, 
				PLCY_STAT, 
				PLCY_REC_TYPE, 
				CTRY_OF_ORIG, 
				NBR_OF_INST, 
				LOB, PUC, 
				PROD_GRP, 
				UW, 
				U_A, 
				INSRD, 
				ASSRD, 
				REASSRD, 
				RSC, 
				ORIG_BRKR, 
				CAPTIVE, 
				BRKR_CONT, 
				ORIG_BRKR_CONT_CD, 
				MSTR_PLCY, 
				MSTR_PLCY_CD, 
				MSTR_PLCY_TYPE, 
				MSTR_PLCY_MTYPES, 
				MSTR_PLCY_1, 
				MSTR_PLCY_CD_1, 
				MSTR_PLCY_TYPE_1, 
				MSTR_PLCY_MTYPES_1, 
				MSTR_PLCY_2, 
				MSTR_PLCY_CD_2, 
				MSTR_PLCY_TYPE_2, 
				MSTR_PLCY_MTYPES_2, 
				MSTR_PLCY_3, 
				MSTR_PLCY_CD_3, 
				MSTR_PLCY_TYPE_3, 
				MSTR_PLCY_MTYPES_3, 
				PLCY_SECT_DET, 
				PLCY, 
				PLCY_SECT, 
				COV, 
				BRKRGRP, 
				BRANCH, 
				PROD_DEPT, 
				ASLOB, 
				NYFTZ, 
				BRKR, 
				SECT, 
				WRDNG, 
				LOSSADJUSTER, 
				SUBJ, 
				PLCY_LOB, 
				PLCY_PUC, 
				PLCY_PROD_GRP, 
				PLCY_PROD_DEPT, 
				PLCY_PROD_SECT, 
				RISK_LOC_CTRY_PARENT, 
				RISK_LOC_REG_PARENT, 
				RISK_LOC_ST_PARENT
				)
			SELECT
				SECT.BE_ID as BE_ID, 
				'01/01/2008' as START_DATE, 
				'12/31/9999' as END_DATE, 
				'$NOOID' as UL, 
				'46242936' as BRCH_GRP, 
				'10586022' as HIGHLVL_BRKRGRP, 
				'7065168' as SKELETON_RISK_FLG, 
				ATF.BE_ID as AUTHORIZED_FLG, 
				MC1.BE_ID as MASTERCLASS1, 
				RB.BE_ID as RENEW_BUS, 
				AD.BE_ID as ASSMD_DIRECT, 
				RR.BE_ID as RISK_LOC_REG, 
				RLC.BE_ID as RISK_LOC_CTRY, 
				RS.BE_ID as RISK_LOC_ST, 
				'7060927' as GEO_CLASS, 
				'7060989' as CONST, 
				'7056268' as PLCY_INTRNL_STAT, 
				PCT.BE_ID as PLCY_COV_TYPE, 
				IOC.BE_ID as INWD_OTWD, 
				APT.BE_ID as PLCY_TYPE, 
				NRF.BE_ID as NEW_RENEW, 
				PF.BE_ID as PLCY_FORM, 
				PT.BE_ID as PLCY_TERM, 
				PRD.BE_ID as PROD,	
				CT.BE_ID as CANC_TERM, 
				RC.BE_ID as REASON, 
				IFQ.BE_ID as INST_FREQ, 
				PSC.BE_ID AS PLCY_STAT, 
				PRT.BE_ID AS PLCY_REC_TYPE, 
				CTO.BE_ID AS CTRY_OF_ORIG, 
				NII.BE_ID AS NBR_OF_INST, 
				LOB.BE_ID AS LOB, 
				'7059664' AS PUC, 
				'7085464' AS PROD_GRP, 
				UW.BE_ID AS UW, 
				UWA.BE_ID AS U_A, 
				INS.BE_ID AS INSRD, 
				ASS.old_BE_ID AS ASSRD, 
				RAS.BE_ID AS REASSRD, 
				RSC.BE_ID AS RSC, 
				OGB.BE_ID AS ORIG_BRKR, 
				CAP.BE_ID AS CAPTIVE, 
				BKC.BE_ID AS BRKR_CONT, 
				INS.BE_ID AS ORIG_BRKR_CONT_CD, 
			-- Weird Fields begin
				PolicyCode AS MSTR_PLCY, 
				PolicyCode AS MSTR_PLCY_CD, 
				'16944' AS MSTR_PLCY_TYPE, 
				'16944' AS MSTR_PLCY_MTYPES, 
				SECT.BE_ID AS MSTR_PLCY_1, 
				SECT.PLCY_SECT_CD AS MSTR_PLCY_CD_1, 
				'16957' AS MSTR_PLCY_TYPE_1, 
				'16957' AS  MSTR_PLCY_MTYPES_1, 
				'$NOOID' AS MSTR_PLCY_2, 
				'Not classified at this level' AS MSTR_PLCY_CD_2, 
				'$NOOID' AS MSTR_PLCY_TYPE_2, 
				'' AS MSTR_PLCY_MTYPES_2, 
				'$NOOID' AS MSTR_PLCY_3, 
				'Not classified at this level' AS MSTR_PLCY_CD_3, 
				'$NOOID' AS MSTR_PLCY_TYPE_3, 
				'' AS MSTR_PLCY_MTYPES_3, 
			-- Weird Fields End
				'$NOOID' AS PLCY_SECT_DET, 
				PolicyCode as PLCY, 
				SECT.BE_ID AS PLCY_SECT,	
				'$NOOID' AS COV, 
				'10596666' AS BRKRGRP, 
				BRCH.BE_ID AS BRANCH, 
				PDT.BE_ID AS PROD_DEPT,	
				'29210111' AS ASLOB, 
				'29210311' AS NYFTZ, 
				BRK.BE_ID AS BRKR ,
				ASCT.BE_ID AS SECT, 
				'$NOOID' AS WRDNG, 
				'$NOOID' AS LOSSADJUSTER, 
				'$NOOID' AS SUBJ, 
				PLCY_LOB.BE_ID AS PLCY_LOB, 
				'7057014' AS PLCY_PUC, 
				'7056614' as PLCY_PROD_GRP, 
				PLCY_PROD_DEPT.BE_ID as PLCY_PROD_DEPT,
				PPC.BE_ID AS PLCY_PROD_SECT, 
				RLC.BE_ID as RISK_LOC_CTRY, 
				RR.BE_ID as RISK_LOC_REG, 
				RS.BE_ID as RISK_LOC_ST
			FROM
				EDW_STAGING.dbo.STG_CBE_POLICY_DRW_RI POL INNER JOIN
				EDW_PREPROD.dbo.ATT_MASTERCLASS1 MC1 ON POL.DEPT_CD=MC1.MASTERCLASS1_CD collate database_default AND MC1.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_AUTHORIZED_FLG ATF ON POL.AUTH_CD=ATF.AUTHORIZED_FLG_CD collate database_default AND ATF.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RENEW_BUS RB ON POL.PLCY_RENEW_BUS_CD=RB.RENEW_BUS_CD collate database_default AND RB.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_ASSMD_DIRECT AD ON POL.PLCY_ASSMD_DIRECT_CD=AD.ASSMD_DIRECT_CD collate database_default AND AD.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RISK_LOC_REG RR ON POL.HQ_Region=RR.RISK_LOC_REG_CD collate database_default AND RR.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RISK_LOC_CTRY RLC ON POL.HQ_Country=RLC.RISK_LOC_CTRY_CD collate database_default AND RLC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RISK_LOC_ST RS ON POL.HQ_State=RS.RISK_LOC_ST_CD collate database_default AND  RS.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_COV_TYPE PCT ON POL.PolicyCoverageTypeCode=PCT.PLCY_COV_TYPE_CD collate database_default AND  PCT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_INWD_OTWD IOC ON POL.InwardOutwardCode=IOC.INWD_OTWD_CD collate database_default AND  IOC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_TYPE APT ON POL.PolicyTypeCode=APT.PLCY_TYPE_CD collate database_default AND  APT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_NEW_RENEW NRF ON POL.NewRenewalCode=NRF.NEW_RENEW_CD collate database_default AND  NRF.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_FORM PF ON POL.PolicyFormCode=PF.PLCY_FORM_CD collate database_default AND  PF.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_TERM PT ON POL.PolicyTermCode=PT.PLCY_TERM_CD collate database_default AND  PT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PROD PRD ON POL.ProductCode=PRD.PROD_CD collate database_default AND  PRD.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_CANC_TERM CT ON POL.CancellationTermsCode=CT.CANC_TERM_CD collate database_default AND  CT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_REASON RC ON POL.ReasonCode=RC.REASON_CD collate database_default AND  RC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_INST_FREQ IFQ ON POL.InstallmentFrequencyCode=IFQ.INST_FREQ_CD collate database_default AND  IFQ.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_STAT PSC ON POL.PolicyStatusCode=PSC.PLCY_STAT_CD collate database_default AND  PSC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_REC_TYPE PRT ON POL.PolicyRecordTypeCode=PRT.PLCY_REC_TYPE_CD collate database_default AND  PRT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_CTRY_OF_ORIG CTO ON POL.CountryOfOriginCode=CTO.CTRY_OF_ORIG_CD collate database_default AND  CTO.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_NBR_OF_INST NII ON POL.NoOfInstallmentsCode=NII.NBR_OF_INST_CD collate database_default AND  NII.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_LOB LOB ON POL.LineOfBusinessCode=LOB.LOB_CD collate database_default AND  LOB.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_LOB PLCY_LOB ON POL.LineOfBusinessCode=PLCY_LOB.PLCY_LOB_CD collate database_default AND  PLCY_LOB.END_DATE ='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_UW UW ON POL.Employee_UnderwriterCode=UW.UW_CD collate database_default AND  UW.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_U_A UWA ON POL.Employee_UACode=UWA.U_A_CD collate database_default AND  UWA.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_INSRD INS ON POL.Company_InsuredCode=INS.INSRD_CD collate database_default AND  INS.END_DATE='12/31/9999' LEFT OUTER JOIN
				EDW_PREPROD.cognos.ATT_ASSRD ASS ON POL.Company_AssuredCode=ASS.ASSRD_CD collate database_default AND  ASS.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_REASSRD RAS ON POL.Company_ReAssuredCode=RAS.REASSRD_CODE collate database_default AND  RAS.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RSC RSC ON POL.Company_RSCBrokerCode=RSC.RSC_CD collate database_default AND  RSC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_ORIG_BRKR OGB ON POL.Company_OriginatingBrokerCode=OGB.ORIG_BRKR_CD collate database_default AND  OGB.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_CAPTIVE CAP ON POL.CompanyCaptiveCode=CAP.CAPTIVE_CD collate database_default AND  CAP.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_BRKR_CONT BKC ON POL.BrokerContact_BrokerCode=BKC.BRKR_CONT_CD collate database_default AND  BKC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_BRANCH BRCH ON POL.BranchCode=BRCH.BRANCH_CD collate database_default AND  BRCH.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PROD_DEPT PDT ON POL.DEPT_CD=PDT.PROD_DEPT_CD collate database_default AND  PDT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_PROD_DEPT PLCY_PROD_DEPT ON POL.DEPT_CD=PLCY_PROD_DEPT.PLCY_PROD_DEPT_CD collate database_default AND  PLCY_PROD_DEPT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_BRKR BRK ON POL.Company_BrokerCode=BRK.BRKR_CD collate database_default AND BRK.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_PROD_SECT PPC ON POL.SectionCode=PPC.PLCY_PROD_SECT_CD collate database_default AND PPC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_SECT_DRW SECT ON POL.PolicyCode=SECT.PLCY_CD collate database_default INNER JOIN
				EDW_PREPROD.dbo.ATT_SECT ASCT ON POL.DEPT_CD=ASCT.SECT_CD collate database_default AND ASCT.END_DATE='12/31/9999'


			-- BUILD POLICY
			INSERT INTO EDW_PREPROD.dbo.MAP_POLICY_DRW
				(
				BE_ID, 
				START_DATE, 
				END_DATE, 
				UL, 
				BRCH_GRP, 
				HIGHLVL_BRKRGRP, 
				SKELETON_RISK_FLG, 
				AUTHORIZED_FLG, 
				MASTERCLASS1, 
				RENEW_BUS, 
				ASSMD_DIRECT, 
				RISK_LOC_REG, 
				RISK_LOC_CTRY, 
				RISK_LOC_ST, 
				GEO_CLASS, 
				CONST, 
				PLCY_INTRNL_STAT, 
				PLCY_COV_TYPE, 
				INWD_OTWD, 
				PLCY_TYPE, 
				NEW_RENEW, 
				PLCY_FORM, 
				PLCY_TERM, 
				PROD,	
				CANC_TERM, 
				REASON, 
				INST_FREQ, 
				PLCY_STAT, 
				PLCY_REC_TYPE, 
				CTRY_OF_ORIG, 
				NBR_OF_INST, 
				LOB, PUC, 
				PROD_GRP, 
				UW, 
				U_A, 
				INSRD, 
				ASSRD, 
				REASSRD, 
				RSC, 
				ORIG_BRKR, 
				CAPTIVE, 
				BRKR_CONT, 
				ORIG_BRKR_CONT_CD, 
				MSTR_PLCY, 
				MSTR_PLCY_CD, 
				MSTR_PLCY_TYPE, 
				MSTR_PLCY_MTYPES, 
				MSTR_PLCY_1, 
				MSTR_PLCY_CD_1, 
				MSTR_PLCY_TYPE_1, 
				MSTR_PLCY_MTYPES_1, 
				MSTR_PLCY_2, 
				MSTR_PLCY_CD_2, 
				MSTR_PLCY_TYPE_2, 
				MSTR_PLCY_MTYPES_2, 
				MSTR_PLCY_3, 
				MSTR_PLCY_CD_3, 
				MSTR_PLCY_TYPE_3, 
				MSTR_PLCY_MTYPES_3, 
				PLCY_SECT_DET, 
				PLCY, 
				PLCY_SECT, 
				COV, 
				BRKRGRP, 
				BRANCH, 
				PROD_DEPT, 
				ASLOB, 
				NYFTZ, 
				BRKR, 
				SECT, 
				WRDNG, 
				LOSSADJUSTER, 
				SUBJ, 
				PLCY_LOB, 
				PLCY_PUC, 
				PLCY_PROD_GRP, 
				PLCY_PROD_DEPT, 
				PLCY_PROD_SECT, 
				RISK_LOC_CTRY_PARENT, 
				RISK_LOC_REG_PARENT, 
				RISK_LOC_ST_PARENT
				)
			SELECT
				PolicyCode as BE_ID, 
				'01/01/2008' as START_DATE, 
				'12/31/9999' as END_DATE, 
				'$NOOID' as UL, 
				'46242936' as BRCH_GRP, 
				'10586022' as HIGHLVL_BRKRGRP, 
				'7065168' as SKELETON_RISK_FLG, 
				ATF.BE_ID as AUTHORIZED_FLG, 
				MC1.BE_ID as MASTERCLASS1, 
				RB.BE_ID as RENEW_BUS, 
				AD.BE_ID as ASSMD_DIRECT, 
				RR.BE_ID as RISK_LOC_REG, 
				RLC.BE_ID as RISK_LOC_CTRY, 
				RS.BE_ID as RISK_LOC_ST, 
				'7060927' as GEO_CLASS, 
				'7060989' as CONST, 
				'7056268' as PLCY_INTRNL_STAT, 
				PCT.BE_ID as PLCY_COV_TYPE, 
				IOC.BE_ID as INWD_OTWD, 
				APT.BE_ID as PLCY_TYPE, 
				NRF.BE_ID as NEW_RENEW, 
				PF.BE_ID as PLCY_FORM, 
				PT.BE_ID as PLCY_TERM, 
				PRD.BE_ID as PROD,	
				CT.BE_ID as CANC_TERM, 
				RC.BE_ID as REASON, 
				IFQ.BE_ID as INST_FREQ, 
				PSC.BE_ID AS PLCY_STAT, 
				PRT.BE_ID AS PLCY_REC_TYPE, 
				CTO.BE_ID AS CTRY_OF_ORIG, 
				NII.BE_ID AS NBR_OF_INST, 
				LOB.BE_ID AS LOB, 
				'7059664' AS PUC, 
				'7085464' AS PROD_GRP, 
				UW.BE_ID AS UW, 
				UWA.BE_ID AS U_A, 
				INS.BE_ID AS INSRD, 
				ASS.old_BE_ID AS ASSRD, 
				RAS.BE_ID AS REASSRD, 
				RSC.BE_ID AS RSC, 
				OGB.BE_ID AS ORIG_BRKR, 
				CAP.BE_ID AS CAPTIVE, 
				BKC.BE_ID AS BRKR_CONT, 
				INS.BE_ID AS ORIG_BRKR_CONT_CD, 
				PolicyCode AS MSTR_PLCY, 
				PolicyCode AS MSTR_PLCY_CD, 
				'16944' AS MSTR_PLCY_TYPE, 
				'16944' AS MSTR_PLCY_MTYPES, 
				'$NOOID' AS MSTR_PLCY_1, 
				'Not classified at this level' AS MSTR_PLCY_CD_1, 
				'$NOOID' AS MSTR_PLCY_TYPE_1, 
				'' AS  MSTR_PLCY_MTYPES_1, 
				'$NOOID' AS MSTR_PLCY_2, 
				'Not classified at this level' AS MSTR_PLCY_CD_2, 
				'$NOOID' AS MSTR_PLCY_TYPE_2, 
				'' AS MSTR_PLCY_MTYPES_2, 
				'$NOOID' AS MSTR_PLCY_3, 
				'Not classified at this level' AS MSTR_PLCY_CD_3, 
				'$NOOID' AS MSTR_PLCY_TYPE_3, 
				'' AS MSTR_PLCY_MTYPES_3, 
				'$NOOID' AS PLCY_SECT_DET, 
				PolicyCode as PLCY, 
				'$NOOID' AS PLCY_SECT,	
				'$NOOID' AS COV, 
				'10596666' AS BRKRGRP, 
				BRCH.BE_ID AS BRANCH, 
				PDT.BE_ID AS PROD_DEPT,	
				'29210111' AS ASLOB, 
				'29210311' AS NYFTZ, 
				BRK.BE_ID AS BRKR ,
				ASCT.BE_ID AS SECT, 
				'$NOOID' AS WRDNG, 
				'$NOOID' AS LOSSADJUSTER, 
				'$NOOID' AS SUBJ, 
				PLCY_LOB.BE_ID AS PLCY_LOB, 
				'7057014' AS PLCY_PUC, 
				'7056614' as PLCY_PROD_GRP, 
				PLCY_PROD_DEPT.BE_ID as PLCY_PROD_DEPT,
				PPC.BE_ID AS PLCY_PROD_SECT, 
				RLC.BE_ID as RISK_LOC_CTRY, 
				RR.BE_ID as RISK_LOC_REG, 
				RS.BE_ID as RISK_LOC_ST
			FROM
				EDW_STAGING.dbo.STG_CBE_POLICY_DRW_RI POL INNER JOIN
				EDW_PREPROD.dbo.ATT_MASTERCLASS1 MC1 ON POL.DEPT_CD=MC1.MASTERCLASS1_CD collate database_default AND MC1.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_AUTHORIZED_FLG ATF ON POL.AUTH_CD=ATF.AUTHORIZED_FLG_CD collate database_default AND ATF.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RENEW_BUS RB ON POL.PLCY_RENEW_BUS_CD=RB.RENEW_BUS_CD collate database_default AND RB.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_ASSMD_DIRECT AD ON POL.PLCY_ASSMD_DIRECT_CD=AD.ASSMD_DIRECT_CD collate database_default AND AD.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RISK_LOC_REG RR ON POL.HQ_Region=RR.RISK_LOC_REG_CD collate database_default AND RR.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RISK_LOC_CTRY RLC ON POL.HQ_Country=RLC.RISK_LOC_CTRY_CD collate database_default AND RLC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RISK_LOC_ST RS ON POL.HQ_State=RS.RISK_LOC_ST_CD collate database_default AND  RS.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_COV_TYPE PCT ON POL.PolicyCoverageTypeCode=PCT.PLCY_COV_TYPE_CD collate database_default AND  PCT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_INWD_OTWD IOC ON POL.InwardOutwardCode=IOC.INWD_OTWD_CD collate database_default AND  IOC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_TYPE APT ON POL.PolicyTypeCode=APT.PLCY_TYPE_CD collate database_default AND  APT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_NEW_RENEW NRF ON POL.NewRenewalCode=NRF.NEW_RENEW_CD collate database_default AND  NRF.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_FORM PF ON POL.PolicyFormCode=PF.PLCY_FORM_CD collate database_default AND  PF.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_TERM PT ON POL.PolicyTermCode=PT.PLCY_TERM_CD collate database_default AND  PT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PROD PRD ON POL.ProductCode=PRD.PROD_CD collate database_default AND  PRD.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_CANC_TERM CT ON POL.CancellationTermsCode=CT.CANC_TERM_CD collate database_default AND  CT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_REASON RC ON POL.ReasonCode=RC.REASON_CD collate database_default AND  RC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_INST_FREQ IFQ ON POL.InstallmentFrequencyCode=IFQ.INST_FREQ_CD collate database_default AND  IFQ.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_STAT PSC ON POL.PolicyStatusCode=PSC.PLCY_STAT_CD collate database_default AND  PSC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_REC_TYPE PRT ON POL.PolicyRecordTypeCode=PRT.PLCY_REC_TYPE_CD collate database_default AND  PRT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_CTRY_OF_ORIG CTO ON POL.CountryOfOriginCode=CTO.CTRY_OF_ORIG_CD collate database_default AND  CTO.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_NBR_OF_INST NII ON POL.NoOfInstallmentsCode=NII.NBR_OF_INST_CD collate database_default AND  NII.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_LOB LOB ON POL.LineOfBusinessCode=LOB.LOB_CD collate database_default AND  LOB.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_LOB PLCY_LOB ON POL.LineOfBusinessCode=PLCY_LOB.PLCY_LOB_CD collate database_default AND  PLCY_LOB.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_UW UW ON POL.Employee_UnderwriterCode=UW.UW_CD collate database_default AND  UW.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_U_A UWA ON POL.Employee_UACode=UWA.U_A_CD collate database_default AND  UWA.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_INSRD INS ON POL.Company_InsuredCode=INS.INSRD_CD collate database_default AND  INS.END_DATE='12/31/9999' LEFT OUTER JOIN
				EDW_PREPROD.cognos.ATT_ASSRD ASS ON POL.Company_AssuredCode=ASS.ASSRD_CD collate database_default AND  ASS.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_REASSRD RAS ON POL.Company_ReAssuredCode=RAS.REASSRD_CODE collate database_default AND  RAS.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_RSC RSC ON POL.Company_RSCBrokerCode=RSC.RSC_CD collate database_default AND  RSC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_ORIG_BRKR OGB ON POL.Company_OriginatingBrokerCode=OGB.ORIG_BRKR_CD collate database_default AND  OGB.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_CAPTIVE CAP ON POL.CompanyCaptiveCode=CAP.CAPTIVE_CD collate database_default AND  CAP.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_BRKR_CONT BKC ON POL.BrokerContact_BrokerCode=BKC.BRKR_CONT_CD collate database_default AND  BKC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_BRANCH BRCH ON POL.BranchCode=BRCH.BRANCH_CD collate database_default AND  BRCH.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PROD_DEPT PDT ON POL.DEPT_CD=PDT.PROD_DEPT_CD collate database_default AND  PDT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_PROD_DEPT PLCY_PROD_DEPT ON POL.DEPT_CD=PLCY_PROD_DEPT.PLCY_PROD_DEPT_CD collate database_default AND  PLCY_PROD_DEPT.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_BRKR BRK ON POL.Company_BrokerCode=BRK.BRKR_CD collate database_default AND BRK.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_PLCY_PROD_SECT PPC ON POL.SectionCode=PPC.PLCY_PROD_SECT_CD collate database_default AND PPC.END_DATE='12/31/9999' INNER JOIN
				EDW_PREPROD.dbo.ATT_SECT ASCT ON POL.DEPT_CD=ASCT.SECT_CD collate database_default AND ASCT.END_DATE='12/31/9999'

		/*Gather info for etl_controller*/
			
        SET @vn_rows_processed = ROWCOUNT_BIG()
        SET @vn_last_processed_event_id = SCOPE_IDENTITY()
        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
        SELECT  @vn_max_event_id = ISNULL(@vn_last_processed_event_id,
                                         @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
           @pn_rows_processed = @vn_rows_processed,
           @pdt_data_datetime = @vdt_data_datetime,
           @pdt_process_start_datetime = @vdt_process_start_datetime,
           @pdt_process_end_datetime = @vdt_process_end_datetime,
           @pn_error_number = @vn_error, @ps_comment = NULL,
           @pn_max_processed_event_id = @vn_max_event_id						
						
        COMMIT TRANSACTION 

    END TRY

    BEGIN CATCH
        
        IF @@TRANCOUNT > 0 
            BEGIN
                ROLLBACK TRANSACTION ;
            END

        SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

        SET @vs_user_message = 'Error: Loading destination_table_name between '
            + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and '
            + CAST(@vn_max_event_id AS VARCHAR) + '.'

		/*Update etl_controller:*/

         EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
            @pn_rows_processed = @vn_rows_processed,
            @pdt_process_start_datetime = @vdt_process_start_datetime,
            @pdt_data_datetime = @vdt_data_datetime,
            @pdt_process_end_datetime = @vdt_process_end_datetime,
            @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
            @pn_max_processed_event_id = @vn_max_event_id
            
		/*Log error in error_log table */

        EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
            @object_name = @vs_object_name, @user_message = @vs_user_message,
            @status = 0, @remedy = 'Contact EDW team'

		/*Raise error to SQL Agent*/

        SET @vs_user_message = ERROR_MESSAGE() ;
        SET @vn_error_severity = ERROR_SEVERITY() ;
        SET @vn_error_state = ERROR_STATE() ;

        RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

    END CATCH	


