
/*****************************************************************************
**
**	Date:       Author:				Description:
**	----------  ------------		---------------------------------------
**	08/07/2019	Mohammad Mahmood	added new columns from the Aorta table and added Feed Internal ID.
**
*******************************************************************************************************/

CREATE VIEW [dbo].[vw_UsRiskUmbrella]
AS
    SELECT  rsk.Id ,
            rsk.PolicyNumber ,
            rsk.PolicyEffectiveDate ,
            rsk.TransactionId ,
            rsk.RiskId ,
            rsk.RiskNumber ,
            rsk.RiskDescription ,
            rsk.FollowformTrueUmbrella ,
            rsk.CoverGL ,
            rsk.CoverEO ,
            rsk.CoverDO ,
            rsk.CoverEPL ,
            rsk.CoverLawEnforcement ,
            rsk.CoverAutoLiability ,
            rsk.CoverCyberDataLiability ,
            rsk.CoverEBLLiability ,
            rsk.CoverEmployersLiability ,
            rsk.UnderlyingPremiumGL ,
            rsk.UnderlyingPremiumEO ,
            rsk.UnderlyingPremiumDO ,
            rsk.UnderlyingPremiumEPL ,
            rsk.UnderlyingPremiumLawEnforcement ,
            rsk.UnderlyingPremiumAutoLiability ,
            rsk.UnderlyingPremiumCyberDataLiability ,
            rsk.UnderlyingPremiumEBLLiability ,
            rsk.UnderlyingPremiumEmployersLiability ,
            rsk.TerrorismCoverage ,
            rsk.TerrorismPremium ,
            rsk.ScheduleModification ,
            rsk.AutoNumberofPPVehs ,
            rsk.AutoNumberofLtTruckVehs ,
            rsk.AutoNumberofMedTruckVehs ,
            rsk.AutoNumberofHeavyTruckVehs ,
            rsk.LimitPerOccurrence ,
            rsk.LimitPerClaim ,
            rsk.LimitAggregate ,
            rsk.UnderlyingGLCompany ,
            rsk.UnderlyingEOCompany ,
            rsk.UnderlyingDOCompany ,
            rsk.UnderlyingEPLCompany ,
            rsk.UnderlyingLawEnforcementCompany ,
            rsk.UnderlyingAutoLiabilityCompany ,
            rsk.UnderlyingCyberDataLiabilityCompany ,
            rsk.UnderlyingEBLLiabilityCompany ,
            rsk.UnderlyingEmployersLiabilityCompany ,
            rsk.GLAttachment ,
            rsk.EOAttachment ,
            rsk.DOAttachment ,
            rsk.EPLAttachment ,
            rsk.LawEnforcementAttachment ,
            rsk.AutoLiabilityAttachment ,
            rsk.CyberDataLiabilityAttachment ,
            rsk.EBLLiabilityAttachment ,
            rsk.EmployersLiabilityAttachment ,
            rsk.PremiumGL ,
            rsk.PremiumEO ,
            rsk.PremiumDO ,
            rsk.PremiumEPL ,
            rsk.PremiumLawEnforcement ,
            rsk.PremiumAutoLiability ,
            rsk.PremiumCyberDataLiability ,
            rsk.PremiumEBLLiability ,
            rsk.PremiumEmployersLiability ,
            rsk.PremiumLiquor ,
            rsk.AttachmentLiquor ,
            rsk.LimitLiquor ,
            rsk.CompanyLiquor ,
            rsk.UnderlyingLiquor ,
            rsk.ExtraField1 ,
            rsk.ExtraField2 ,
            rsk.ExtraField3 ,
            rsk.ExtraField4 ,
            rsk.ExtraField5 ,
            rsk.ExtraField6 ,
            rsk.ExtraField7 ,
            rsk.ExtraField8 ,
            rsk.ExtraField9 ,
            rsk.ExtraField10 ,
            rsk.ExtraField11 ,
            rsk.ExtraField12 ,
            rsk.ExtraField13 ,
            rsk.ExtraField14 ,
            rsk.ExtraField15 ,
            rsk.ExtraField16 ,
            rsk.ExtraField17 ,
            rsk.ExtraField18 ,
            rsk.ExtraField19 ,
            rsk.ExtraField20 ,
            rsk.ExtraField21 ,
            rsk.ExtraField22 ,
            rsk.ExtraField23 ,
            rsk.ExtraField24 ,
            rsk.ExtraField25 ,
            rsk.ExtraField26 ,
            rsk.ExtraField27 ,
            rsk.ExtraField28 ,
            rsk.ExtraField29 ,
            rsk.ExtraField30 ,
            rsk.ExtraField31 ,
            rsk.ExtraField32 ,
            rsk.ExtraField33 ,
            rsk.ExtraField34 ,
            rsk.ExtraField35 ,
            rsk.ExtraField36 ,
            rsk.ExtraField37 ,
            rsk.ExtraField38 ,
            rsk.ExtraField39 ,
            rsk.ExtraField40 ,
            rsk.ExtraField41 ,
            rsk.ExtraField42 ,
            rsk.ExtraField43 ,
            rsk.ExtraField44 ,
            rsk.ExtraField45 ,
            rsk.ExtraField46 ,
            rsk.ExtraField47 ,
            rsk.ExtraField48 ,
            rsk.ExtraField49 ,
            rsk.ExtraField50 ,
            rsk.FeedInternalId ,
            fr.FeedTypeName
		  , rsk.[ClassCode]
		  , rsk.[Limit Basis]
		  , rsk.[Exclude Lead]
		  , rsk.[TransactionEffectiveDate]
		  , rsk.[TotalPremium]
		  , rsk.[UmbrellaOtherPremium]
		  , rsk.[TransactionCode]
		  , rsk.[TransactionReason]
		  , rsk.[ReportingPeriod]
		  , rsk.[InsuredName]
		  , rsk.[Subdivision]
		  , rsk.[MinimumPremiumApplied]
		  , rsk.[UnderlyingPremiumAutoLight]
		  , rsk.[UnderlyingPremiumAutoHeavy]
		  , rsk.[UnderlyingPremiumAutoXtraHeavy]
		  , rsk.[UnderlyingPremiumAutoAllOther]
		  , rsk.[PolicyExpirationDate]
		  , rsk.[IsNewTemplate]
	FROM EDW_PREPROD.aorta.UsRiskUmbrella rsk
	INNER JOIN EDW_PREPROD.aorta.v_Feedrange fr
		ON fr.FeedInternalId = rsk.FeedInternalId


