-- Database: EDW_PREPROD
-- Schema: aorta
-- Procedure: usp_load_CoverAllUsRiskAuto_PK



CREATE PROCEDURE [aorta].[usp_load_CoverAllUsRiskAuto_PK]
AS
	
	DECLARE  @FeedInternalId INT

	SELECT @FeedInternalId = COALESCE(MAX(AW_FeedInternalId) + 1, 1)
	FROM aorta.CoverAllUsRiskAuto_PK

	INSERT INTO aorta.CoverAllUsRiskAuto_PK
	        ( AW_FeedInternalId ,
		   AW_FeedTypeName ,
		   AW_InsertDatetime ,
	       EntityReference ,
	       AccountingDate ,
	       AgeofVehicleCode ,
	       AggregateLimitIndicator ,
	       AllOtherRatingModificationFactorCode ,
	       AnnualStatementLineofBusiness ,
	       AntiTheftDeviceCode ,
	       BodilyInjuryLimitsCode ,
	       BodilyInjuryPremiumAmount ,
	       BusinessInterruptionExposureCode ,
	       BusinessUse ,
	       CarIdentificationCode ,
	       CatastropheCode ,
	       ClassificationCode ,
	       CollisionPremiumAmount ,
	       CompanyNumber ,
	       CostNew ,
	       CoverageCode ,
	       CoverageCodeWrittenPremium ,
	       CoverageCodeTransactionPremium ,
	       CoverageCodeLimit ,
	       CoverageCodeDeductible ,
	       DeductibleAmount ,
	       DeductibleCollision ,
	       DeductibleComprehensive ,
	       DriverRecordSurcharge ,
	       EffectiveDay ,
	       EffectiveMonth ,
	       EffectiveYear ,
	       EndorsementIndicatorCode ,
	       ExperienceRatingModificationFactorCode ,
	       ExpirationDay ,
	       ExpirationMonth ,
	       ExpirationYear ,
	       Exposure ,
	       ExtendedBusinessIncomeNumberofDays ,
	       ExtendedAddlPIP ,
	       ExtendedPIP ,
	       FactorCombinedLiability ,
	       FactorCombinedPhysical ,
	       FactorPrimaryLiability ,
	       FactorPrimaryPhysical ,
	       FactorSecondaryLiability ,
	       FactorSecondaryPhysical ,
	       FleetRating ,
	       FullClassCode ,
	       GarageAndAutoDealersAggregateLimitIndicator ,
	       GaragedPostalCode ,
	       GaragedSubdivision ,
	       InceptionDate ,
	       IntensifiedAppraisalIdentificationCode ,
	       LiabilityDeductible ,
	       LiabilityLimitsCode ,
	       LimitCSLLiability ,
	       LimitMedical ,
	       LimitPDLiability ,
	       LimitPIP ,
	       LimitsCode ,
	       LimitsIdentifier ,
	       LimitUIMCSL ,
	       LimitUMCSL ,
	       LossCostMultiplier ,
	       Make ,
	       MechanicalLiftIndicator ,
	       MedicalPaymentsLimitCode ,
	       MGAIndicator ,
	       Model ,
	       ModelYear ,
	       NoFaultLimit ,
	       OccurrenceIdentifier ,
	       OperatingRadius ,
	       OriginalUnpaidBalanceNewCode ,
	       OtherThanCollisionPremiumAmount ,
	       PartialTotalLossIndicator ,
	       PassiveRestraintDeviceDiscountCode ,
	       PerClaimantLimit ,
	       PerOccurrenceLimit ,
	       PersonalInjuryProtectionDeductibleCode ,
	       PersonalInjuryProtectionLimitCode ,
	       PersonalInjuryProtectionRatingBasisCode ,
	       PipNoFaultPremiumAmount ,
	       PipCoverageCode ,
	       PolicyNumber ,
	       PolicyEffectiveDate ,
	       PolicyExpirationDate ,
	       PolicyIdentificationNumber ,
	       PolicyLimitperOccurrence ,
	       PollutionLiabilityBroadenedCoverageCode ,
	       PreInsuranceInspectionIdentificationCode ,
	       PremiumAmount ,
	       PremiumRecordID ,
	       PremiumTownCode ,
	       PriceBracket ,
	       ProducerCode ,
	       PropertyDamageLimitCode ,
	       PropertyDamagePremiumAmount ,
	       RatingIdentificationCode ,
	       RatingModificationFactor ,
	       RegistrationSubdivision ,
	       Rental ,
	       ReportingDate ,
	       ScheduleRatingModification ,
	       SIC ,
	       StateCode ,
	       StateExceptionIndicatorCode ,
	       StateExceptionIndicatorCodeLiability ,
	       StateExceptionIndicatorCodeNoFault ,
	       StateExceptionIndicatorCodePhysDam ,
	       Subline ,
	       SymbolCode ,
	       Territory ,
	       TerritoryCode ,
	       TerrorismCoverageCode ,
	       Towing ,
	       TransactionEffectiveDate ,
	       TransactionEffectiveDay ,
	       TransactionExpirationDate ,
	       TransactionExpirationDay ,
	       TransactionID ,
	       TransactionType ,
	       TypeofLoss ,
	       TypeofPolicyCode ,
	       TypeOfRiskCode ,
	       UnderinsuredMotoristLimitsCode ,
	       UninsuredMotoristLimitsCode ,
	       UninsuredAtFaultLiability ,
	       ValuePerRatingUnit ,
	       VehAgeGroup ,
	       VehicleIdentificationNumber ,
	       VehicleBroadenedPIP ,
	       VehicleSymbol ,
	       VehicleType ,
	       VehicleNo ,
	       VehRateCollision ,
	       VehRateComprehensive ,
	       VehRateLiability ,
	       VehRateMedical ,
	       VehRateSupplementalSpouse ,
	       VehRateTowing ,
	       VehRateUninsured ,
	       VehRateUninsuredPD ,
	       VIN ,
	       WeightClass ,
	       ZipCode ,
	       ZoneRating
	        )
	SELECT @FeedInternalId AS AW_FeedInternalId ,
		   'CoverAll US Auto Risk' AS AW_FeedTypeName ,
		   TransactionEffectiveDate + 1 AS AW_InsertDatetime ,
	       EntityReference ,
	       AccountingDate ,
	       AgeofVehicleCode ,
	       AggregateLimitIndicator ,
	       AllOtherRatingModificationFactorCode ,
	       AnnualStatementLineofBusiness ,
	       AntiTheftDeviceCode ,
	       BodilyInjuryLimitsCode ,
	       BodilyInjuryPremiumAmount ,
	       BusinessInterruptionExposureCode ,
	       BusinessUse ,
	       CarIdentificationCode ,
	       CatastropheCode ,
	       ClassificationCode ,
	       CollisionPremiumAmount ,
	       CompanyNumber ,
	       CostNew ,
	       CoverageCode ,
	       CoverageCodeWrittenPremium ,
	       CoverageCodeTransactionPremium ,
	       CoverageCodeLimit ,
	       CoverageCodeDeductible ,
	       DeductibleAmount ,
	       DeductibleCollision ,
	       DeductibleComprehensive ,
	       DriverRecordSurcharge ,
	       EffectiveDay ,
	       EffectiveMonth ,
	       EffectiveYear ,
	       EndorsementIndicatorCode ,
	       ExperienceRatingModificationFactorCode ,
	       ExpirationDay ,
	       ExpirationMonth ,
	       ExpirationYear ,
	       Exposure ,
	       ExtendedBusinessIncomeNumberofDays ,
	       ExtendedAddlPIP ,
	       ExtendedPIP ,
	       FactorCombinedLiability ,
	       FactorCombinedPhysical ,
	       FactorPrimaryLiability ,
	       FactorPrimaryPhysical ,
	       FactorSecondaryLiability ,
	       FactorSecondaryPhysical ,
	       FleetRating ,
	       FullClassCode ,
	       GarageAndAutoDealersAggregateLimitIndicator ,
	       GaragedPostalCode ,
	       GaragedSubdivision ,
	       InceptionDate ,
	       IntensifiedAppraisalIdentificationCode ,
	       LiabilityDeductible ,
	       LiabilityLimitsCode ,
	       LimitCSLLiability ,
	       LimitMedical ,
	       LimitPDLiability ,
	       LimitPIP ,
	       LimitsCode ,
	       LimitsIdentifier ,
	       LimitUIMCSL ,
	       LimitUMCSL ,
	       LossCostMultiplier ,
	       Make ,
	       MechanicalLiftIndicator ,
	       MedicalPaymentsLimitCode ,
	       MGAIndicator ,
	       Model ,
	       ModelYear ,
	       NoFaultLimit ,
	       OccurrenceIdentifier ,
	       OperatingRadius ,
	       OriginalUnpaidBalanceNewCode ,
	       OtherThanCollisionPremiumAmount ,
	       PartialTotalLossIndicator ,
	       PassiveRestraintDeviceDiscountCode ,
	       PerClaimantLimit ,
	       PerOccurrenceLimit ,
	       PersonalInjuryProtectionDeductibleCode ,
	       PersonalInjuryProtectionLimitCode ,
	       PersonalInjuryProtectionRatingBasisCode ,
	       PipNoFaultPremiumAmount ,
	       PipCoverageCode ,
	       PolicyNumber ,
	       PolicyEffectiveDate ,
	       PolicyExpirationDate ,
	       PolicyIdentificationNumber ,
	       PolicyLimitperOccurrence ,
	       PollutionLiabilityBroadenedCoverageCode ,
	       PreInsuranceInspectionIdentificationCode ,
	       PremiumAmount ,
	       PremiumRecordID ,
	       PremiumTownCode ,
	       PriceBracket ,
	       ProducerCode ,
	       PropertyDamageLimitCode ,
	       PropertyDamagePremiumAmount ,
	       RatingIdentificationCode ,
	       RatingModificationFactor ,
	       RegistrationSubdivision ,
	       Rental ,
	       ReportingDate ,
	       ScheduleRatingModification ,
	       SIC ,
	       StateCode ,
	       StateExceptionIndicatorCode ,
	       StateExceptionIndicatorCodeLiability ,
	       StateExceptionIndicatorCodeNoFault ,
	       StateExceptionIndicatorCodePhysDam ,
	       Subline ,
	       SymbolCode ,
	       Territory ,
	       TerritoryCode ,
	       TerrorismCoverageCode ,
	       Towing ,
	       TransactionEffectiveDate ,
	       TransactionEffectiveDay ,
	       TransactionExpirationDate ,
	       TransactionExpirationDay ,
	       TransactionID ,
	       TransactionType ,
	       TypeofLoss ,
	       TypeofPolicyCode ,
	       TypeOfRiskCode ,
	       UnderinsuredMotoristLimitsCode ,
	       UninsuredMotoristLimitsCode ,
	       UninsuredAtFaultLiability ,
	       ValuePerRatingUnit ,
	       VehAgeGroup ,
	       VehicleIdentificationNumber ,
	       VehicleBroadenedPIP ,
	       VehicleSymbol ,
	       VehicleType ,
	       VehicleNo ,
	       VehRateCollision ,
	       VehRateComprehensive ,
	       VehRateLiability ,
	       VehRateMedical ,
	       VehRateSupplementalSpouse ,
	       VehRateTowing ,
	       VehRateUninsured ,
	       VehRateUninsuredPD ,
	       VIN ,
	       WeightClass ,
	       ZipCode ,
	       ZoneRating  
	FROM AW_SRC.CA.CA_US_RISK_AUTO
	WHERE AW_IsProcessed = 0

	UPDATE AW_SRC.CA.CA_US_RISK_AUTO
	SET AW_IsProcessed = 1


