

CREATE VIEW [dbo].[vw_NetworkAdjustersClaimData2]
AS
SELECT  DISTINCT
        mce.CLM_MSTR_REF ClaimNumber,
        REPLACE(mce.CLMT_LGL_NAME,',','') ClaimantLegalName,
        REPLACE(ISNULL(mce.CLMT_ADDR_LINE1,''),',','')  ClaimantAddress1,
        REPLACE(ISNULL(mce.CLMT_ADDR_LINE3,''),',','') ClaimantAddress3,
        REPLACE(REPLACE(mce.CLMT_ADDR_LINE5,'-9999',''),',','') ClaimantAddress5,
        REPLACE(mce.CLMT_DOM_CTRY_NM,'Uncoded','') ClaimantDomicileCountry,
        REPLACE(mce.CLMT_DOM_REG_NM,'Uncoded','') ClaimantDomicileRegion,
        REPLACE(mce.CLMT_DOM_ST_NM,'Uncoded','') ClaimantDomicileState,
        mce.LOSS_AREA_NAME AccidentStateName,
		mce.LOSS_area_cd AccidentStateCode,
        REPLACE(mce.LOSS_CAUSE_NAME,',','') CauseOfLoss,
        REPLACE(mce.CLM_HNDLR_NAME ,',','') ClaimHandler,
		Replace(ISNULL(mce.EXAMINER1 ,''),',','')Examiner1,
		Replace(ISNULL(mce.EXAMINER2 ,''),',','')Examiner2,
		Replace(ISNULL(mce.EXAMINER3 ,''),',','')Examiner3,
		Replace(ISNULL(lct.SuperVisor,''),',','')Supervisor,
        REPLACE(mce.CLAIMSTPADESC,',','') ClaimTPAName,
        mce.SEVERITY_CODE SeverityCode,
        mce.CLM_STAT_NAME ClaimStatus,
        REPLACE(ISNULL(mce.ADDTL_CLAIMANT_STATUS_DESC,''),',','') AdditionalStatus,
        REPLACE(mce.INSURANCE_TYPE_DESC,',','') InsuranceType,
        mce.DT_LOSS_FROM DateOfLoss,
        mce.ADVSD_DT AdvisedDate,
        mce.ATTCH_DT CreatedDate,
		
		
        mce.LITIGATED Litigated,
        mce.REPRESENTED Represented,
        REPLACE(mce.SEVERE_REPORTABLE,',','') SevereReportable,
        ISNULL(mce.CLAIMSMADE_OCCURRENCE,'') CoverageBasis,
        mce.FILE_TYPE FileType,
        REPLACE(REPLACE(REPLACE(REPLACE(REPLACE(mce.INCIDENT_DESC,CHAR(13),''),CHAR(9),' '),CHAR(10),''),',',''),'"', ' ') IncidentDescription,
        REPLACE(ISNULL(mce.INCIDENT_LOCATION_DESC,''),',','') IncidentLocationDescription,
        ISNULL(mce.DATE_IN_INBOX,'') DateInInbox,
        REPLACE(ISNULL(mce.COVERAGE_CONFIRMATION_DESC,''),',','') CoverageConfirmationDescription,
        ISNULL(mce.AFFILIATE_CLAIM_NUMBER,'') AffiliateClaimNumber,
        ISNULL(mce.CLAIMANT_AFFILIATE_NUMBER,'') ClaimantAfiliateNumber,
        mce.LVL1_CAT_CD CatCode,
        ISNULL(mce.DUTY_TO_DEFEND_DESC,'') DutyToDefend,
        ISNULL(mce.MEDICAL_CLASHES_DESC,'') MedicalClashes,
        ISNULL(mce.MEDICAL_CLASHES_FLAG_DESC,'') MedicalClashesFlag,
        mce.IVOS_PRODUCT IVOSProduct,
		ISNULL(mce.CLAIM_CLOSED_DATE ,'') ClaimClosedDate,
-- policy fields
        mpd.INCEPT__1 InceptionDate,
        mpd.EXP__1 ExpiryDate,
        mpd.PROD_CD ProductCode,
        mpd.PLCY_COV_TYPE_NAME PolicyCoverageTrigger,
-- litigation fields
        REPLACE(ISNULL(ccl.litigation_type_desc,''),',','')  LitigationType,
        REPLACE(ISNULL(ccl.status,''),',','')  LitigationStatus,
        REPLACE(ISNULL(ccl.litigation_cause_desc,'') ,',','') LitigationCause,
        REPLACE(ISNULL(ccl.asplaintiff_name,'') ,',','') LitigationPlaintiffName,
        REPLACE(ISNULL(ccl.jurisdiction_desc,''),',','')  LitigationJurisdiction,
        REPLACE(ISNULL(ccl.venue_state_code,'') ,',','') LitigationState,
        SUM(ISNULL(CONVERT(DECIMAL, settlement_amount), 0)) LitigationSettlementAmount ,
-- clm txn fields

		SUM(ISNULL(rsc.CLM_IND_RES_USD, 0)) IndemnityReserveUSD ,
		SUM(ISNULL(rsc.CLM_IND_PD_USD, 0)) IndemnityPaidUSD ,

		SUM(ISNULL(rsc.CLM_DEF_RES_USD, 0)) DefenseReserveUSD ,
		SUM(ISNULL(rsc.CLM_DEF_PD_USD, 0)) DefensePaidUSD,

		SUM(ISNULL(rsc.CLM_alae_RES_USD, 0))  ALAEReserveUSD,
		SUM(ISNULL(rsc.CLM_alae_PD_USD, 0))  ALAEPaidUSD,

		SUM(ISNULL(rsc.IND_DED_RES, 0))  IndemnityDeductibleReserveUSD,
		SUM(ISNULL(rsc.IND_DED_PD, 0))  IndemnityDeductiblePaidUSD,
		SUM(ISNULL(rsc.IND_DED_RECOVERED, 0))  IndemnityDeductibleRecoveredUSD,


		SUM(ISNULL(rsc.DEF_DED_RES, 0))  DefenseDeductibleReserveUSD,
		SUM(ISNULL(rsc.DEF_DED_PD, 0))  DefenseDeductiblePaidUSD,
		SUM(ISNULL(rsc.DEF_DED_RECOVERED, 0))  DefenseDeductibleRecoveredUSD,

		-- recoveries
		SUM(ISNULL(rsc.CLM_SAL_RES_USD, 0))  SalvageReserveUSD,
		SUM(ISNULL(rsc.CLM_SAL_PD_USD, 0))  SalvagePaidUSD,
		SUM(ISNULL(rsc.CLM_SUB_RES_USD, 0))  SubrogationReserveUSD,
		SUM(ISNULL(rsc.CLM_SUB_PD_USD, 0))  SubrogationPaidUSD,
		--

        SUM(ISNULL(rsc.CLM_RES_USD, 0))  GrossLossALAEReserveUSD,
        SUM(ISNULL(rsc.CLM_PD_USD, 0))  GrossLossALAEPaidUSD,
        SUM(ISNULL(rsc.CLM_RES_USD, 0)) + SUM(ISNULL(rsc.CLM_PD_USD, 0)) GrossLossALAEIncurredUSD,
		-- 20170217
		mpd.PLCY_NBR AS PolicyNumber ,
		mpd.INSRD_NAME AS InsuredName ,
		mpd.ASSRD_NAME AS AssuredName ,
		mce.CLAIMANT_NAME AS ClaimName ,
		mce.PER_CLAIM_DEDUCTIBLE AS PolicyDeductible ,
		ccl.venue_county AS LitigationCounty 
FROM    EDW_PREPROD.dbo.MAP_CLM_EDW mce
        INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd ON mpd.BE_ID = mce.MSTR_PLCY_PARENT
        LEFT OUTER JOIN EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rsc ON rsc.CLM_SECT_OID = mce.BE_ID AND rsc.RI_ATTACHMENT_SEQUENCE_OI = '508699'
        LEFT OUTER JOIN EDW_PREPROD.dbo.LOOKUP_DRAGON_CLAIM_LITIGATION ccl ON ccl.ClaimNo = mce.CLM_MSTR_REF and ccl.litigation_type_desc = mce.litigation_type_desc
		LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_CLAIM_MVMT_TYPE2 mt2 ON rsc.CLAIM_MVMT_TYPE_2_OID = mt2.BE_ID AND mt2.END_DATE = '12/31/9999'
		LEFT OUTER JOIN EDW_PREPROD.dbo.MAP_RI_ATTACHMENT_SEQ attseq ON attseq.BE_ID = rsc.RI_ATTACHMENT_SEQUENCE_OI AND attseq.END_DATE = '12/31/9999'
		LEFT OUTER JOIN EDW_PREPROD.dbo.lookup_claim_team lct ON LTRIM(RTRIM(lct.[Claim Handler Name])) = mce.CLM_HNDLR_NAME


WHERE   1 = 1
        AND mce.CLAIMSTPAID IN ('18','10','20') -- Network Adjusters, Vericlaim, Alteris
		AND LEFT(mce.CLMT_LGL_NAME, 15) != 'opened in error'
GROUP BY mce.CLM_MSTR_REF ,
		mce.CLMT_LGL_NAME ,
        mce.CLMT_ADDR_LINE1 ,
        mce.CLMT_ADDR_LINE3 ,
        mce.CLMT_ADDR_LINE5 ,
        mce.CLMT_DOM_CTRY_NM ,
        mce.CLMT_DOM_REG_NM ,
        mce.CLMT_DOM_ST_NM ,
        mce.LOSS_AREA_NAME ,
        mce.LOSS_AREA_CD ,
        mce.LOSS_CAUSE_NAME ,
        mce.CLM_HNDLR_NAME ,
        mce.EXAMINER1 ,
        mce.EXAMINER2 ,
        mce.EXAMINER3 ,
        lct.Supervisor ,
        mce.CLAIMSTPADESC ,
        mce.SEVERITY_CODE ,
        mce.CLM_STAT_NAME ,
        mce.ADDTL_CLAIMANT_STATUS_DESC ,
        mce.INSURANCE_TYPE_DESC ,
        mce.DT_LOSS_FROM ,
        mce.ADVSD_DT ,
        mce.ATTCH_DT ,
        mce.LITIGATED ,
        mce.REPRESENTED ,
        mce.SEVERE_REPORTABLE ,
        mce.CLAIMSMADE_OCCURRENCE ,
        mce.FILE_TYPE ,
        mce.INCIDENT_DESC ,
        mce.INCIDENT_LOCATION_DESC ,
        mce.DATE_IN_INBOX ,
        mce.COVERAGE_CONFIRMATION_DESC ,
        mce.AFFILIATE_CLAIM_NUMBER ,
        mce.CLAIMANT_AFFILIATE_NUMBER ,
        mce.LVL1_CAT_CD ,
        mce.DUTY_TO_DEFEND_DESC ,
        mce.MEDICAL_CLASHES_DESC ,
        mce.MEDICAL_CLASHES_FLAG_DESC ,
        mce.IVOS_PRODUCT ,
        mce.CLAIM_CLOSED_DATE ,
        mpd.INCEPT__1 ,
        mpd.EXP__1 ,
        mpd.PROD_CD ,
        mpd.PLCY_COV_TYPE_NAME ,
        ccl.litigation_type_desc ,
        ccl.status ,
        ccl.litigation_cause_desc ,
        ccl.asplaintiff_name ,
        ccl.jurisdiction_desc ,
        ccl.venue_state_code ,
		mpd.PLCY_NBR ,
		mpd.INSRD_NAME ,
		mpd.ASSRD_NAME ,
		mce.CLAIMANT_NAME ,
		mce.PER_CLAIM_DEDUCTIBLE ,
		ccl.venue_county

