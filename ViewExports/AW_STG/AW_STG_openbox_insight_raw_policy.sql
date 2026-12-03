
CREATE VIEW openbox_insight.[raw_policy]
AS
    /**********************************************************************************
	**		Name:	openbox_insight.raw_policy
	**		Desc:	Used as the source for the lloyds policy etl.
	**
	**		Date:			Author:			Description:
	**		----------		-----------		--------------------------------------
	**		18/08/2011		Neil Reilly		A view to present the lloyds policy policy 
	**										data as it appears in the source tables.
	**		
	**********************************************************************************/
    SELECT  DISTINCT F.sFolderReference ,
            f.sName , -- policy_name
            f.lAccountContactKey ,
            f.lSecurityUserKey ,
            f.lInsuredDomicileKey ,
            f.lReInsuredDomicileKey ,
            p.lPolicyKey ,
            f.lActivePolicyKey ,
            p.lActivePolicyActivityKey ,
            p.lTypeOfPolicyActivityKey ,
            p.sPolicyReference , -- policy_number
            pa.sUMR , -- UMR
            PA.dtEnquiryReceived ,
            p.dtPeriodFrom ,
            p.dtPeriodTo ,
            PA.dtPeriodToTruncated ,
            PA.dtWrittenDate ,
            PA.dt1stWritten ,
            PA.dtCancel ,
            p.nYearOfAccount ,
            p.lPolicyCurrencyKey ,
            p.lPolicySettlementCurrencyKey ,
            p.bRenewalCreated , -- move to staging view * -1 AS bRenewalCreated ,
            p.lReinsuredContactKey ,
            p.lProfitCommissionBasisKey ,
            p.lPolicyDivisionKey ,
            p.d1stSectionROLPC ,
            P.nPricingCondition ,
            p.nEndorsementCount ,
            pa.lPolicyActivityKey ,
            pa.nVersion ,
            pa.bPartSigned , -- move to staging view * -1 AS bPartSigned ,
            pa.bEndorsing , -- move to staging view * -1 AS bEndorsing ,
            pa.sBureauStatusIndicator ,
            pa.bLatestVersion , -- move to staging view * -1 AS bLatestVersion ,
            pa.bLive , -- move to staging view * -1 AS bLive ,
            PA.dtRenewal ,
            ESM.lEntitystatememberKey ,  -- policy status
			--EIS.LentitySTateMemberkey, 
            PA.lPrimarySectionKey ,
            PA.lOriginalInsuredContactKey , -- insured
            PA.lTypeOfOccupancyKey , -- PUC
            PA.lUnderwriterContactKey , -- underwriter
            --PS.lTypeOfSectionKey , -- line of business
            PA.lReassuredContactKey , -- reassured
            PS.lPSTypeOfPeriodKey , -- policy form
            PA.lBrokerLiaisonKey , -- broker liason
            PA.lTypeOfOffice , -- branch
            PA.lBrokerContactKey , -- broker
            PA.lTypeOfReportingLayerKey , -- product
            PA.ltypeOfClientMOPKey , -- policy_types
            PA.lLeaderContactKey , -- lloyds leader 1
            PA.lLeader2ContactKey , -- lloyds leader 2
            PS.lTypeOfCoverageKey ,
            PS.lTypeOfFILCode2Key ,
            PS.lTypeOfFILCode4Key ,
            lActivitySubdivisionKey , --department
            lTypeOfPeriodKey ,
            PS.dtWrittenDisplay ,
            PS.dtGeneralWarrantyExpiryDate,
			tr.lTypeOfProductGroupKey,
			pa.lInsuredPersonKey,
            --PS.dtCompleted,
            src.source_key
			--SELECT p.*
	FROM    AW_SRC.openbox_insight.PolicyFolder F
			INNER JOIN AW_SRC.openbox_insight.Policy P ON f.lPolicyFolderKey = p.lPolicyFolderKey--
			INNER JOIN AW_SRC.openbox_insight.PolicyActivity PA ON P.lActivePolicyActivityKey = PA.lPolicyActivityKey
			INNER JOIN AW_SRC.openbox_insight.PolicySection PS ON PA.lPolicyActivityKey = PS.lPolicyActivityKey AND PA.lPrimarySectionKey = PS.lPolicySectionKey
			INNER JOIN AW_SRC.openbox_insight.EntityInstanceStates EIS ON EIS.lInstanceKey = P.lActivePolicyActivityKey
			INNER JOIN AW_SRC.openbox_insight.EntitystateMembers ESM ON ESM.lEntitystatememberKey = EIS.LentitySTateMemberkey
			INNER JOIN AW_SRC.openbox_insight.Typeofreportinglayer TR ON PA.lTypeOfReportingLayerKey = TR.lTypeOfReportingLayerKey
			CROSS JOIN (SELECT TOP 1 source_key FROM INSIGHT.dbo.sources WHERE source_name = 'openbox') src 
    WHERE   1 = 1 
            AND EIS.lEntityKey = 611 -- policy activity

