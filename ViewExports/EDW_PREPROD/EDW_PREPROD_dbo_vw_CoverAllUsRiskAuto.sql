
/*****************************************************************************
      **
      **          Date:       Author:       Description:
      **          ----------  ------------  ---------------------------------------
      **          10/21/15    Mohammad Mahmood	Convert columns to Varchar 4000 from Varchar Max.
     
      ******************************************************************************/
CREATE VIEW  dbo.vw_CoverAllUsRiskAuto
AS
Select
	  Id ,
	   BatchId
      ,EntityReference
      ,convert(varchar,PolicyNumber,4000) AS PolicyNumber
	  ,PolicyEffectiveDate 
      ,TransactionId
      ,convert(varchar,RiskId,4000) AS RiskId
      ,convert(varchar,RiskNumber,4000) AS RiskNumber
      ,convert(varchar,VehicleSymbol,4000) AS VehicleSymbol
      ,convert(varchar,VIN,4000) AS VIN
      ,convert(varchar,Make,4000) AS Make
      ,convert(varchar,Model,4000) AS Model
      ,ModelYear
      ,FullClassCode
      ,convert(varchar,RegistrationSubdivision,4000) AS RegistrationSubdivision
      ,convert(varchar,GaragedPostalCode,4000) AS GaragedPostalCode
      ,convert(varchar,GaragedSubdivision,4000) AS GaragedSubdivision
      ,convert(varchar,VehicleType,4000) AS VehicleType
	  ,Territory 
      ,FleetRating
      ,CostNew
      ,StatedAmount
      ,Suspended
      ,Secondary
      ,convert(varchar,Operator,4000) AS Operator
      ,convert(varchar,BusinessUse,4000) AS BusinessUse
      ,convert(varchar,WeightClass,4000) AS WeightClass
      ,LiabilityIncludedInGL
      ,convert(varchar,SpecialLiabilityType,4000) AS SpecialLiabilityType
      ,EmployeeOperated
      ,OwnerOperated
      ,CoveredByWorkComp
      ,Interstate
      ,PersonalInjury
      ,convert(varchar,UninsuredAtFaultLiability,4000) AS UninsuredAtFaultLiability
      ,UninsuredDeductible
      ,UninsuredStacked
      ,UnderinsuredStacked
      ,ConversionCvg
      ,LimitCSLLiability
      ,LimitBILiability
      ,LimitPDLiability
      ,LimitPIP 
      ,LimitUIMCSL 
      ,LimitUIMBI 
      ,LimitUIMPD
      ,LimitUMCSL
      ,LimitUMBI 
      ,LimitUMPD
      ,LimitMedical
      ,convert(varchar,VehicleBroadenedPIP,4000) AS VehicleBroadenedPIP
      ,NamedInsuredOnly 
      ,WorkLoss
      ,BenefitsAccidentalDeath
      ,BenefitsFuneral
      ,ExtendedPIP
      ,SpecifiedCause
      ,DeductibleComprehensive
      ,DeductibleCollision
      ,convert(varchar,TypeOfCollision,4000) AS TypeOfCollision
      ,AudioIncluded
      ,Rental
      ,Tapes
      ,OwnerOfHiredAuto
      ,LeasedVehicle
      ,Towing
      ,FullGlass
      ,UninsuredInterpolicy
      ,MedicalExpOnly
      ,WithTortLimitation
      ,MedicalExpAsSecondary
      ,ExtendedAddlPIP
      ,PIPClassOverride
      ,UninsuredBIPD
      ,convert(varchar,OperatingRadius,4000) AS OperatingRadius
      ,AuxRunningLamps
      ,HousedOrParked
      ,IsZoneRated
      ,IsPublicVehicle
      ,SubjectToNoFault
      ,PickupPanelTruck 
      ,BusinessPurpose
      ,FactorPrimaryLiability
      ,FactorPrimaryPhysical
      ,FactorPrimaryCollision
      ,FactorPrimaryOTC
      ,FactorSecondaryLiability
      ,FactorSecondaryPhysical
      ,FactorCombinedLiability
      ,FactorCombinedPhysical
      ,FactorCombinedCollision
      ,FactorCombinedOTC
      ,LiabTerrorismPremium
      ,CompTerrorismPremium
      ,TotalPremium 
      ,VehAgeGroup
      ,VehActualAge
      ,VehTowTruck
      ,VehFurnishedForRegularUse
      ,VehUnder26k 
      ,VehBAAddlInterests 
      ,VehRateSupplementalSpouse 
      ,VehRateLiability
      ,VehRateMedical
      ,VehRateUninsured 
      ,VehRateComprehensive
      ,VehRateCollision 
      ,VehRateUninsuredPD
      ,VehRateTowing
      ,VehRateTapes 
      ,VehRateCollisionWaiver
      ,VehRateRental 
      ,VehRateAudio 
      ,VehOTCOnly 
      ,VehPhysOnly 
      ,VehUsedinDumping 
      ,VehUsedinLogging 
      ,VehNonEmergency 
      ,VehBobtailOperations 
      ,VehUnhooked 
      ,VehClassDualControls
      ,VehFarmingRanching 
      ,ModIRPMLiability 
      ,ModExpenseLiability
      ,ModExperienceLiab 
      ,CommissionModLiab 
      ,OtherModLiab 
      ,MedTotal 
      ,UMTotal 
      ,CargoMod 
      ,ComprehensiveIRPM 
      ,ComprehensiveExpense 
      ,ComprehensiveExperience 
      ,ComprehensiveComm 
      ,ComprehensiveMisc 
      ,CollisionIRPM
      ,CollisionExpense 
      ,CollisionExperience 
      ,CollisionComm
      ,CollisionMisc
      ,HiredAutoUninsuredMotorist
      ,HiredAutoUnderinsMotorist 
      ,HiredAutoExcludeLiability 
      ,HiredAutoHoldHarmless 
      ,HiredAutoComp 
      ,HiredAutoColl 
      ,HiredAutoRateLiability 
      ,HiredAutoRateComprehensive 
      ,HiredAutoRateCollision 
      ,HiredAutoRateUninsured 
      ,HiredAutoRateUnderinsured 
      ,HiredAutoRateTotal 
      ,HiredAutoLessor
      ,HiredAutoISOClassCode
      ,NonOwnedNumberofEmployees
      ,NonOwnedGarageServiceOps
      ,NonOwnedEmployeeOwnedExtended
      ,NonOwnedSocialServiceRisk
      ,NonOwnedDriverTrainingMedical 
      ,NonOwnedUninsuredLimit
      ,NonOwnedUnderinsuredLimit 
      ,NonOwnedEmployeesLiabilityExperienceRate
      ,NonOwnedVolunteerLiability 
      ,NonOwnedVolunteerLiabilityExperienceRate
      ,NonOwnedDonorLiability 
      ,NonOwnedDonorLiabilityExperienceRate
      ,NonOwnedUninsured 
      ,NonOwnedUnderinsured 
      ,NonOwnedTotal
      ,NonOwnedDealerRated
      ,NonOwnedGarageRated
      ,NonOwnedMinimumApplies 
      ,NonOwnedClassCode 
      ,NonOwnedMinimum 
      ,AllOtherEndorsementsPremium 
      ,convert(varchar,ExtraField01,4000) AS ExtraField01
      ,convert(varchar,ExtraField02,4000) AS ExtraField02
      ,convert(varchar,ExtraField03,4000) AS ExtraField03
      ,convert(varchar,ExtraField04,4000) AS ExtraField04
      ,convert(varchar,ExtraField05,4000) AS ExtraField05
      ,convert(varchar,ExtraField06,4000) AS ExtraField06
      ,convert(varchar,ExtraField07,4000) AS ExtraField07
      ,convert(varchar,ExtraField08,4000) AS ExtraField08
      ,convert(varchar,ExtraField09,4000) AS ExtraField09
      ,convert(varchar,ExtraField10,4000) AS ExtraField10
      ,convert(varchar,ExtraField11,4000) AS ExtraField11
      ,convert(varchar,ExtraField12,4000) AS ExtraField12
      ,convert(varchar,ExtraField13,4000) AS ExtraField13
      ,convert(varchar,ExtraField14,4000) AS ExtraField14
      ,convert(varchar,ExtraField15,4000) AS ExtraField15
      ,convert(varchar,ExtraField16,4000) AS ExtraField16 
      ,convert(varchar,ExtraField17,4000) AS ExtraField17
      ,convert(varchar,ExtraField18,4000) AS ExtraField18
      ,convert(varchar,ExtraField19,4000) AS ExtraField19
      ,convert(varchar,ExtraField20,4000) AS ExtraField20
      ,convert(varchar,ExtraField21,4000) AS ExtraField21
      ,convert(varchar,ExtraField22,4000) AS ExtraField22
      ,convert(varchar,ExtraField23,4000) AS ExtraField23
      ,convert(varchar,ExtraField24,4000) AS ExtraField24
      ,convert(varchar,ExtraField25,4000) AS ExtraField25
      ,convert(varchar,ExtraField26,4000) AS ExtraField26
      ,convert(varchar,ExtraField27,4000) AS ExtraField27
      ,convert(varchar,ExtraField28,4000) AS ExtraField28
      ,convert(varchar,ExtraField29,4000) AS ExtraField29
      ,convert(varchar,ExtraField30,4000) AS ExtraField30
      ,convert(varchar,ExtraField31,4000) AS ExtraField31
      ,convert(varchar,ExtraField32,4000) AS ExtraField32
      ,convert(varchar,ExtraField33,4000) AS ExtraField33
      ,convert(varchar,ExtraField34,4000) AS ExtraField34
      ,convert(varchar,ExtraField35,4000) AS ExtraField35
      ,convert(varchar,ExtraField36,4000) AS ExtraField36
      ,convert(varchar,ExtraField37,4000) AS ExtraField37
      ,convert(varchar,ExtraField38,4000) AS ExtraField38
      ,convert(varchar,ExtraField39,4000) AS ExtraField39
      ,convert(varchar,ExtraField40,4000) AS ExtraField40
      ,convert(varchar,ExtraField41,4000) AS ExtraField41
      ,convert(varchar,ExtraField42,4000) AS ExtraField42
      ,convert(varchar,ExtraField43,4000) AS ExtraField43
      ,convert(varchar,ExtraField44,4000) AS ExtraField44
      ,convert(varchar,ExtraField45,4000) AS ExtraField45
      ,convert(varchar,ExtraField46,4000) AS ExtraField46
      ,convert(varchar,ExtraField47,4000) AS ExtraField47
      ,convert(varchar,ExtraField48,4000) AS ExtraField48
      ,convert(varchar,ExtraField49,4000) AS ExtraField49
      ,convert(varchar,ExtraField50,4000) AS ExtraField50
      ,FeedInternalId

FROM EDW_PREPROD.aorta.CoverAllUsRiskAuto
