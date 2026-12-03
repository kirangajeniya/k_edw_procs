

CREATE VIEW [dbo].[vw_audit_openbox_claim]
AS


WITH edw_direct AS (
	SELECT  mpd.PLCY_NBR AS PolicyNumber ,
			ISNULL(SUM(CLM_RES_ORIG), 0) AS vnEDWClaimReserveDirect, -- represent field from ClaimMovement.dTotalReserveMovementSettShare
			ISNULL(SUM(CLM_PD_ORIG), 0) AS vnEDWClaimPaymentDirect -- represent field from ClaimMovement.dPaidThisTimeSettShare
	FROM    EDW_PREPROD.WHSUSR.RS_DIRECT_CLAIM rsdc
		INNER JOIN EDW_PREPROD.dbo.MAP_POLICY_DIRECT mpd
			ON mpd.BE_ID = rsdc.DIRECT_MSTR_PLCY_OID 
	WHERE   CLM_SECT_OID LIKE 'L%'
	GROUP BY mpd.PLCY_NBR
)
, edw_assumed AS (	
    SELECT  CASE WHEN mc.CONTRACT_REFERENCE <> '' THEN mc.CONTRACT_REFERENCE
                 ELSE mc.CONTRACT_NBR
            END AS PolicyNumber ,
            ISNULL(SUM(CHNG_R_1 + CHNG_AC_R_1 + CHNG_RES_F_1), 0) AS vnEDWClaimReserveAssumed ,-- represent field FROM ClaimMovement.dTotalReserveMovementSettShare        
            ISNULL(SUM(IDMNT_A_1), 0) AS vnEDWClaimPaymentAssumed-- represent field FROM ClaimMovement.dPaidThisTimeSettShare
    FROM    EDW_PREPROD.WHSUSR.RS_RI_CLAIMS rsric
            INNER JOIN EDW_PREPROD.dbo.ATT_CNTRCT_SEC cs ON rsric.CNTRCT_SEC_OID = cs.BE_ID
            INNER JOIN EDW_PREPROD.dbo.MAP_CONTRACT mc ON cs.BE_ID = mc.CNTRCT_SEC
    WHERE   CLM_CD LIKE 'L%'
            AND mc.START_DATE <= GETDATE()
            AND mc.END_DATE > GETDATE()
            AND cs.START_DATE <= GETDATE()
            AND cs.END_DATE > GETDATE()
    GROUP BY mc.CONTRACT_REFERENCE
			, mc.CONTRACT_NBR
)
, ob_source AS (	 
		--openbox
SELECT  p.sPolicyReference AS PolicyNumber,
		ISNULL(SUM(CM.dTotalReserveMovementOrigShare), 0) AS vnSCRClaimReserveDirectAssumed,
        ISNULL(SUM(CM.dPaidThisTimeOrigShare), 0) AS vnSCRClaimPaymentDirectAssumed
FROM    SRC_LLOYDS_DB.dbo.ClaimMovement CM
        JOIN SRC_LLOYDS_DB.dbo.ClaimSection CS ON CM.lClaimSectionKey = CS.lClaimSectionKey
        JOIN SRC_LLOYDS_DB.dbo.PolicySection PS ON PS.lPolicySectionKey = CS.lPolicySectionKey
		JOIN SRC_LLOYDS_DB.dbo.Policy P ON PS.lPolicyKey = P.lPolicyKey
        LEFT JOIN SRC_LLOYDS_DB.dbo.EntityInstanceStates EIS ON EIS.lInstanceKey = PS.lPolicySectionKey
        LEFT JOIN SRC_LLOYDS_DB.dbo.EntitystateMembers ESM ON ESM.lEntityStateMemberKey = EIS.lEntityStateMemberKey
WHERE   EIS.lEntityKey = 614
        AND sSectionReference NOT LIKE '0%'
        AND ( ESM.sEntityStateMember <> 'VOID'
              OR sSectionReference = 'P00161V10AA'
            )
GROUP BY p.sPolicyReference
)


	
SELECT 'ClaimPayment' AS PaymentOrReserve,
		ob_source.PolicyNumber ,
		bt.business_type_name ,
		vnSCRClaimPaymentDirectAssumed ,
		vnEDWClaimPaymentDirect ,
		vnEDWClaimPaymentAssumed ,
		(COALESCE(vnEDWClaimPaymentDirect,0) + COALESCE(vnEDWClaimPaymentAssumed,0)) - COALESCE(vnSCRClaimPaymentDirectAssumed,0) AS diff
FROM ob_source
	LEFT JOIN edw_direct
		ON edw_direct.PolicyNumber = ob_source.PolicyNumber COLLATE DATABASE_DEFAULT
	LEFT JOIN edw_assumed
		ON edw_assumed.PolicyNumber = ob_source.PolicyNumber COLLATE DATABASE_DEFAULT
	INNER JOIN Insight.mapping.policies p
		ON p.policy_reference = ob_source.PolicyNumber
	INNER JOIN Insight.dbo.business_types bt
		ON bt.business_type_key = p.business_type_key
WHERE (COALESCE(vnEDWClaimPaymentDirect,0) + COALESCE(vnEDWClaimPaymentAssumed,0)) - COALESCE(vnSCRClaimPaymentDirectAssumed,0) <> 0
--OR ob_source.PolicyNumber = 'P04365K16A'

UNION

SELECT 'ClaimReserve',
		ob_source.PolicyNumber ,
		bt.business_type_name ,
		vnSCRClaimReserveDirectAssumed ,
		vnEDWClaimReserveDirect ,
		vnEDWClaimReserveAssumed ,
		(COALESCE(vnEDWClaimReserveDirect,0) + COALESCE(vnEDWClaimReserveAssumed,0)) - COALESCE(vnSCRClaimReserveDirectAssumed,0) AS diff
FROM ob_source
	LEFT JOIN edw_direct
		ON edw_direct.PolicyNumber = ob_source.PolicyNumber COLLATE DATABASE_DEFAULT
	LEFT JOIN edw_assumed
		ON edw_assumed.PolicyNumber = ob_source.PolicyNumber COLLATE DATABASE_DEFAULT
	INNER JOIN Insight.mapping.policies p
		ON p.policy_reference = ob_source.PolicyNumber
	INNER JOIN Insight.dbo.business_types bt
		ON bt.business_type_key = p.business_type_key
WHERE (COALESCE(vnEDWClaimReserveDirect,0) + COALESCE(vnEDWClaimReserveAssumed,0)) - COALESCE(vnSCRClaimReserveDirectAssumed,0) <> 0
--OR ob_source.PolicyNumber = 'P04365K16A'


