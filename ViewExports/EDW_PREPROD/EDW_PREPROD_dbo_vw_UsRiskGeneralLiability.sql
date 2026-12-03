
/******************************************************************************************************
**
**	Date:       Author:				Description:
**	----------  ------------		---------------------------------------
**  08/07/2019	Mohammad Mahmood	Convert columns to Varchar 4000 from nVarchar Max. 
**									Updated the column name to the old column names 
**									Added New columns
**
*******************************************************************************************************/
CREATE VIEW  [dbo].[vw_UsRiskGeneralLiability]
AS
SELECT      Id ,
            CONVERT(VARCHAR, PolicyNumber, 4000) AS PolicyNumber ,
            PolicyEffectiveDate ,
            TransactionId ,
            CONVERT(VARCHAR, RiskId, 4000) AS RiskId ,
            CONVERT(VARCHAR, RiskNumber, 4000) AS RiskNumber ,
            CONVERT(VARCHAR, RiskDescription, 4000) AS RiskDescription ,
            CONVERT(VARCHAR, ExposureBasis, 4000) AS ExposureBasis ,
            ExposureCode ,
            Exposure ,
            CONVERT(VARCHAR, AddressLine1, 4000) AS AddressLine1 ,
            CONVERT(VARCHAR, AddressLine2, 4000) AS AddressLine2 ,
            CONVERT(VARCHAR, AddressLine3, 4000) AS AddressLine3 ,
            CONVERT(VARCHAR,City , 4000) AS City,
            CONVERT(VARCHAR, Subdivision, 4000) AS Subdivision ,
            CONVERT(VARCHAR, PostalCode, 4000) AS PostalCode ,
            CONVERT(VARCHAR, County, 4000) AS County ,
            CONVERT(VARCHAR, Country, 4000) AS Country ,
            SICCode ,
            CONVERT(VARCHAR, ClassDescription, 4000) AS ClassDescription ,
            CONVERT(VARCHAR, ISOClassCode, 4000) AS ISOClassCode ,
            CONVERT(VARCHAR, NAICClassCode, 4000) AS NAICClassCode ,
            CONVERT(VARCHAR, Occupancy, 4000) AS Occupancy ,
            ExcludePremises ,
            ExcludeProducts ,
            ExcludeLead ,
            LiquorPremium ,
            PremisesMod ,
            ProductsMod ,
            LiquorClass ,
            PremisesDeductible AS PremiseDeductible ,
            ProdDeductible ,
            PremiseBIPremium AS PremiseTotalPremium ,
            ProductsPDPremium AS ProductsTotalPremium,
            StopGapPremium ,
            LiquorOccurrenceLimit ,
            LiquorAggregateLimit ,
            AdditionalInsured ,
            LiquorClassDeductible ,
            CONVERT(VARCHAR, EBLIndicator, 4000) AS EBLIndicator ,
            EBLEndorsement ,
            EBLEmployeeCount ,
            EBLRetroDate ,
            EBLEachEmployeeorOccurrence ,
            EBLAggregateLimit ,
            EBLPremium ,
            HiredNonOwnedIndicator ,
            HiredNonOwnedEmployeeCount ,
            HiredNonOwnedPerOccLiabLimit ,
            HiredNonOwnedAutoLiabilityAggregateLimit ,
            HiredNonOwnedPremium ,
            ERPPremium ,
            ERPLength ,
            TerrorismCoverage ,
            TerrorismPremium ,
            GaragekeepersIndicator ,
            GaragekeepersPremium ,
            GaragekeepersCompLimitPerAuto ,
            GaragekeepersCompLimitPerLoss ,
            GaragekeepersCompAggregateLimit ,
            GaragekeepersCompDeductible ,
            GaragekeepersSCOLLimitPerAuto ,
            GaragekeepersSCOLLimitPerLoss ,
            GaragekeepersSCOLAggregateLimit ,
            GaragekeepersSCOLDeductible ,
            GaragekeepersCollLimitPerAuto ,
            GaragekeepersCollLimitPerLoss ,
            GaragekeepersCollAggregateLimit ,
            GaragekeepersCollDeductible ,
            StopGapIndicator ,
            StopGapPerAccidentLimit ,
            StopGapDiseaseAggregateLimit ,
            StopGapDiseasePerEeLimit ,
            PredominantISOClassCode ,
            CONVERT(VARCHAR, PredominantSICClassCode, 4000) AS PredominantSICClassCode ,
            CONVERT(VARCHAR, PredominantNAICClassCode, 4000) AS PredominantNAICClassCode ,
            PackageMod ,
            PremisesFinalMod ,
            ProductsFinalMod ,
            AdditionalInsuredPremium ,
            GLOtherPremium AS AllOtherEndorsementPremium,
	       [MoldDamageDesc]
		  ,[MoldDamageLimit]
		  ,[RetroDate]
		  ,[Hazard Description]
		  ,[E-Commerce Insuring Agreement Code]
		  ,[RetentionAmountCoverageB]
		  ,[RetentionAmountCoverageC]
		  ,[UnderlyingPolicyLimit Amt]
		  ,[AreaofPracticePercent]
		  ,[Coinsurance Percentage]
		  ,[BIDedAmount]
		  ,[PDDedAmount]
		  ,[ProductsBIPremium]
		  ,[PremisePDPremium]
		  ,[TransactionEffectiveDate]
		  ,[UndergroundIndicator]
		  ,[UndergroundCredit]
		  ,[PollutionPremium]
		  ,[FiduciaryPremium]
		  ,[CyberAndPrivacyPremium]
		  ,[DronePremium]
		  ,[IdentityTheftPremium]
		  ,[OCP Premium]
		  ,[RPT Premium]
		  ,[ProfHealthCareClaimsTrigger]
		  ,[ProfHealthCareEndorsement]
		  ,[ProfHealthCareAnnualRunsorDispatches]
		  ,[ProfHealthCareRetroDate]
		  ,[ProfHealthCareEachDispatchorRunorOccurrence]
		  ,[ProfHealthCareAggregateLimit]
		  ,[ProfHealthCarePremium]
		  ,[ClaimsTrigger]
		  ,[AssaultAndBatteryPremium]
		  ,[AssaultAndBatteryLimit]
		  ,[SexualAbuseAndMolestationPremium]
		  ,[AbuseAndMolestationLimit]
		  ,[TotalPremium]
		  ,[MinimumPremium]
		  ,[IndividualLimit]
		  ,[AggregateLimit]
		  ,[CompositeExpBasis]
		  ,[CompositeExpAmt]
		  ,[TransactionCode]
		  ,[TransactionReason]
		  ,[ReportingPeriod]
		  ,[InsuredName]
		  ,[PolicyExpirationDate]
		  ,[IsNewTemplate]
		  ,[WarningFlag]
          ,[WarningDesc]
		  ,CONVERT(VARCHAR, ExtraField01, 4000) AS ExtraField01 ,
           CONVERT(VARCHAR, ExtraField02, 4000) AS ExtraField02 ,
           CONVERT(VARCHAR, ExtraField03, 4000) AS ExtraField03 ,
           CONVERT(VARCHAR, ExtraField04, 4000) AS ExtraField04 ,
           CONVERT(VARCHAR, ExtraField05, 4000) AS ExtraField05 ,
           CONVERT(VARCHAR, ExtraField06, 4000) AS ExtraField06 ,
           CONVERT(VARCHAR, ExtraField07, 4000) AS ExtraField07 ,
           CONVERT(VARCHAR, ExtraField08, 4000) AS ExtraField08 ,
           CONVERT(VARCHAR, ExtraField09, 4000) AS ExtraField09 ,
           CONVERT(VARCHAR, ExtraField10, 4000) AS ExtraField10 ,
           CONVERT(VARCHAR, ExtraField11, 4000) AS ExtraField11 ,
           CONVERT(VARCHAR, ExtraField12, 4000) AS ExtraField12 ,
           CONVERT(VARCHAR, ExtraField13, 4000) AS ExtraField13 ,
           CONVERT(VARCHAR, ExtraField14, 4000) AS ExtraField14 ,
           CONVERT(VARCHAR, ExtraField15, 4000) AS ExtraField15 ,
           CONVERT(VARCHAR, ExtraField16, 4000) AS ExtraField16 ,
           CONVERT(VARCHAR, ExtraField17, 4000) AS ExtraField17 ,
           CONVERT(VARCHAR, ExtraField18, 4000) AS ExtraField18 ,
           CONVERT(VARCHAR, ExtraField19, 4000) AS ExtraField19 ,
           CONVERT(VARCHAR, ExtraField20, 4000) AS ExtraField20 ,
           CONVERT(VARCHAR, ExtraField21, 4000) AS ExtraField21 ,
           CONVERT(VARCHAR, ExtraField22, 4000) AS ExtraField22 ,
           CONVERT(VARCHAR, ExtraField23, 4000) AS ExtraField23 ,
           CONVERT(VARCHAR, ExtraField24, 4000) AS ExtraField24 ,
           CONVERT(VARCHAR, ExtraField25, 4000) AS ExtraField25 ,
           CONVERT(VARCHAR, ExtraField26, 4000) AS ExtraField26 ,
           CONVERT(VARCHAR, ExtraField27, 4000) AS ExtraField27 ,
           CONVERT(VARCHAR, ExtraField28, 4000) AS ExtraField28 ,
           CONVERT(VARCHAR, ExtraField29, 4000) AS ExtraField29 ,
           CONVERT(VARCHAR, ExtraField30, 4000) AS ExtraField30 ,
           CONVERT(VARCHAR, ExtraField31, 4000) AS ExtraField31 ,
           CONVERT(VARCHAR, ExtraField32, 4000) AS ExtraField32 ,
           CONVERT(VARCHAR, ExtraField33, 4000) AS ExtraField33 ,
           CONVERT(VARCHAR, ExtraField34, 4000) AS ExtraField34 ,
           CONVERT(VARCHAR, ExtraField35, 4000) AS ExtraField35 ,
           CONVERT(VARCHAR, ExtraField36, 4000) AS ExtraField36 ,
           CONVERT(VARCHAR, ExtraField37, 4000) AS ExtraField37 ,
           CONVERT(VARCHAR, ExtraField38, 4000) AS ExtraField38 ,
           CONVERT(VARCHAR, ExtraField39, 4000) AS ExtraField39 ,
           CONVERT(VARCHAR, ExtraField40, 4000) AS ExtraField40 ,
           CONVERT(VARCHAR, ExtraField41, 4000) AS ExtraField41 ,
           CONVERT(VARCHAR, ExtraField42, 4000) AS ExtraField42 ,
           CONVERT(VARCHAR, ExtraField43, 4000) AS ExtraField43 ,
           CONVERT(VARCHAR, ExtraField44, 4000) AS ExtraField44 ,
           CONVERT(VARCHAR, ExtraField45, 4000) AS ExtraField45 ,
           CONVERT(VARCHAR, ExtraField46, 4000) AS ExtraField46 ,
           CONVERT(VARCHAR, ExtraField47, 4000) AS ExtraField47 ,
           CONVERT(VARCHAR, ExtraField48, 4000) AS ExtraField48 ,
           CONVERT(VARCHAR, ExtraField49, 4000) AS ExtraField49 ,
           CONVERT(VARCHAR, ExtraField50, 4000) AS ExtraField50 ,
           rsk.FeedInternalId,
		   fr.FeedTypeName
	FROM EDW_PREPROD.aorta.UsRiskGeneralLiability rsk
	INNER JOIN edw_preprod.aorta.v_Feedrange fr
		ON fr.FeedInternalId = rsk.FeedInternalId

