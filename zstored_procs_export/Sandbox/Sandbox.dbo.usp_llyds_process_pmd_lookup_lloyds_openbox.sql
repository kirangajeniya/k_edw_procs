-- Database: Sandbox
-- Schema: dbo
-- Procedure: usp_llyds_process_pmd_lookup_lloyds_openbox



/**********************************************************************************
**     Name:    usp_llyds_process_pmd_lookup_lloyds_openbox
**     Desc:    Populate PMD specific columns in Lloyds Lookup Monthly table	
**     Tables:  
** 	   EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
**
**
**		Date:       Author:         Description:
**		----------	------------    -------------------------------------
**		06/12/2011	Rohit Motiani   Initial Version
**		07/14/2011	Rohit Motiani	Changed checksum key for pmd_key to include riskcode and Class of business
**		07/14/2011  Rohit Motiani	Added Logic to set has_parent=0 for all records within a section 
									if the parent_pmd_key does not exist for any one of the renewal records within that section
**********************************************************************************/




CREATE PROCEDURE dbo.[usp_llyds_process_pmd_lookup_lloyds_openbox]

AS

BEGIN


SET NOCOUNT ON



DECLARE

@vs_print_message NVARCHAR(2000)=''

BEGIN TRY

/******************************************
 PMD Columns UPDATE
******************************************/

SET @vs_print_message='Updating PMD Fields...'





UPDATE LKP
SET
is_pmd_non_renewal=CASE ISNULL(bPMDNonRenewal,0) WHEN 0 THEN 0 ELSE 1 END,
expiring_premium=ISNULL(dExpiringPremium,0),
deduction_excess_limit_percent=ISNULL(dDedExcessLimitPC,0),
breadth_of_cover_percent=ISNULL(dBreadthOfCoverPC,0),
other_factors_percent=ISNULL(dOtherFactorsPC,0),
change_in_deductions_percent=ISNULL(dChangeInDeductionsPC,0),
pure_rate_change_percent=ISNULL(dPureRateChangePC,0),
current_premium_to_100_percent=ISNULL(dCurrentPremiumTo100PC,0),
aw_combined_ratio=ISNULL(dAWCombinedRatio,0),
pmd_key=CHECKSUM(ReportingPeriodNumeric,SectionReference COLLATE SQL_Latin1_General_CP1_CI_AS,OriginalCurrencyCode,RiskCode,Class,RiskLocationCountryCode),
parent_pmd_key=
CASE ISNULL(P.lrenewalpolicykey,0)
WHEN 0 THEN 0 ELSE CHECKSUM(ReportingPeriodNumeric,((SELECT DISTINCT sPolicyReference FROM SRC_LLOYDS_DB.dbo.Policy Pinner WHERE Pinner.lPolicyKey=P.lrenewalpolicykey and Pinner.lPolicyKey<> P.lpolicyKey) + 'A'),OriginalCurrencyCode,RiskCode,Class,RiskLocationCountryCode) END

FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LKP
LEFT JOIN SRC_LLOYDS_DB.dbo.PolicySection PS---Get Policy Section
ON LKP.sectionreference COLLATE SQL_Latin1_General_CP1_CI_AS=PS.sSectionReference
LEFT JOIN SRC_LLOYDS_DB.dbo.PolicyActivity PA--Get Policy Activity
ON PA.lPolicyActivityKey=PS.lPolicyActivityKey
LEFT JOIN SRC_LLOYDS_DB.dbo.Policy P--Get Policy Information
ON P.lActivePolicyActivityKey=PA.lPolicyActivityKey --Get Latest Policy Activity
WHERE pmd_key=0---for new records


SET @vs_print_message='Updating PMD parent flag...'

UPDATE LKP
SET has_pmd_parent=1
FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LKP
WHERE EXISTS (SELECT 1 FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LKPINNER
WHERE LKP.parent_pmd_key=LKPINNER.pmd_key---check to see if there is a parent record that exists
)

/***********************************************************************
Per Discussion with Gideon, this update enforces the following logic
10A				11A
AUD				AUD
USD				USD
GBP				CAN

So if the parent_pmd_key does not exist for any one of the renewal records within a section,
then the has_pmd_parent should be set to 0 for all the records
************************************************************************/

UPDATE LKP
SET has_pmd_parent=0
FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LKP
WHERE EXISTS (SELECT 1 FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LKPINNER
WHERE LKP.SectionReference=LKPINNER.SectionReference---check to see if there is a parent record that exists
AND has_pmd_parent=0
AND LKP.pmd_key <> LKPINNER.pmd_key
)
AND has_pmd_parent=1---check to see if there are any child records within a sectionreference that do not have a parent


/******************************************************
Update parent_pmd_key=0 if the record has no parent
*******************************************************/
SET @vs_print_message='Updating PMD parent key based on PMD parent flag..'

UPDATE EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY
SET parent_pmd_key=0 WHERE has_pmd_parent=0---for parents the parent_pmd_key=0


/*******************************
UPDATE pmd_flags
*******************************/


SET @vs_print_message='Updating PMD child flag...'

UPDATE LKP
SET has_pmd_child=1
FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LKP
WHERE EXISTS (SELECT 1 FROM EDW_PREPROD.dbo.LOOKUP_LLOYDS_OPENBOX_MONTHLY LKPINNER
WHERE LKP.pmd_key=LKPINNER.parent_pmd_key---check to see if there is a child record that exists
)


END TRY



BEGIN CATCH
EXEC etl.dbo.usp_SSIS_Raise_Error_Message @vs_print_message
END CATCH

SET NOCOUNT OFF

END


