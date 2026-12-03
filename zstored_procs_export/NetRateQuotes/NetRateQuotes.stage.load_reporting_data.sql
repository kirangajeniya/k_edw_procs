-- Database: NetRateQuotes
-- Schema: stage
-- Procedure: load_reporting_data




CREATE PROCEDURE [stage].[load_reporting_data]
AS 

	/*****************************************************************************
	**		Name:	Stage.load_reporting_data
	**		Desc:	called from Import_NetRate_Source.dtsx

					loads clean staging data into final reporting tables
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		2/15/13		rmm				ver 1
	**
	**
	******************************************************************************/

    SET NOCOUNT ON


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


TRUNCATE TABLE NetRateQuotes.Reporting.[broadenedpip] ; 
TRUNCATE TABLE NetRateQuotes.Reporting.[businessauto] ;
TRUNCATE TABLE NetRateQuotes.Reporting.[businessautopolicylimits] ;
TRUNCATE TABLE NetRateQuotes.Reporting.[buybacks] ;
TRUNCATE TABLE NetRateQuotes.Reporting.[collision] ;
TRUNCATE TABLE NetRateQuotes.Reporting.[comprehensive] ;
TRUNCATE TABLE NetRateQuotes.Reporting.[dealer] ;
TRUNCATE TABLE NetRateQuotes.Reporting.[dealer_attributes] ;
TRUNCATE TABLE NetRateQuotes.Reporting.[dealertotals] ;
TRUNCATE TABLE NetRateQuotes.Reporting.[garagekeepers] ;
TRUNCATE TABLE NetRateQuotes.Reporting.[hiredauto] ;
TRUNCATE TABLE NetRateQuotes.Reporting.[insured] ;
TRUNCATE TABLE NetRateQuotes.Reporting.[location] ; 
TRUNCATE TABLE NetRateQuotes.Reporting.[location_attributes] ; 
TRUNCATE TABLE NetRateQuotes.Reporting.[medical] ; 
TRUNCATE TABLE NetRateQuotes.Reporting.[nonownedauto] ;
TRUNCATE TABLE NetRateQuotes.Reporting.[personalinjury] ; 
TRUNCATE TABLE NetRateQuotes.Reporting.[policytotals] ; 
TRUNCATE TABLE NetRateQuotes.reporting.policytotals_attributes ;
TRUNCATE TABLE NetRateQuotes.reporting.quote ; 
TRUNCATE TABLE NetRateQuotes.Reporting.[scheduled] ;
TRUNCATE TABLE NetRateQuotes.Reporting.[service] ; 
TRUNCATE TABLE NetRateQuotes.Reporting.[taxbases] ;
TRUNCATE TABLE NetRateQuotes.Reporting.towing ;
TRUNCATE TABLE NetRateQuotes.Reporting.TrailerInterchange ;
TRUNCATE TABLE NetRateQuotes.Reporting.[vehicle] ;
TRUNCATE TABLE NetRateQuotes.Reporting.[vehicleclassification] ;
TRUNCATE TABLE NetRateQuotes.Reporting.[vehiclecoverages] ;
TRUNCATE TABLE NetRateQuotes.Reporting.[vehiclepolicylimits] ;
TRUNCATE TABLE NetRateQuotes.Reporting.[vehiclepremiums] ;
TRUNCATE TABLE NetRateQuotes.Reporting.[vehicletotals] ;
TRUNCATE TABLE NetRateQuotes.Reporting.driveothercar ;



INSERT  NetRateQuotes.Reporting.[broadenedpip]
        ( BroadenedPIP_ID
        , BroadenedPIPDeathBenefitBroadenedPIP
        , BroadenedPIPMedExpenseBroadenedPIP
        , BroadenedPIPWorkLossBroadenedPIP
        , BroadenedPIPFuneralExpenseBroadenedPIP
        , BroadenedPIPCombinationBroadenedPIP
        , BroadenedPIPAdditionalBroadenedPIP
        , BroadenedPIPExcludingWorkLossBroadenedPIP
        , BroadenedPIPExtendedBroadenedPIP
        , BroadenedPIPWorkCompBroadenedPIP
        , BroadenedPIPPremiums_ID
        , BroadenedPIPPremiumsTotalEndorse
        , BroadenedPIPPremiumsTotal
        , DeathBenefitBroadenedPIPPremiumsTotal
        , DeathBenefitBroadenedPIPPremiumsTotalEndorse
        , AdditionalBroadenedPIPPremiumsTotal
        , AdditionalBroadenedPIPPremiumsTotalEndorse
        , ExtendedBroadenedPIPPremiumsTotal
        , ExtendedBroadenedPIPPremiumsTotalEndorse
        , Quote_ID
        )
        SELECT DISTINCT BroadenedPIP_ID
              , BroadenedPIPDeathBenefitBroadenedPIP
              , BroadenedPIPMedExpenseBroadenedPIP
              , BroadenedPIPWorkLossBroadenedPIP
              , BroadenedPIPFuneralExpenseBroadenedPIP
              , BroadenedPIPCombinationBroadenedPIP
              , BroadenedPIPAdditionalBroadenedPIP
              , BroadenedPIPExcludingWorkLossBroadenedPIP
              , BroadenedPIPExtendedBroadenedPIP
              , BroadenedPIPWorkCompBroadenedPIP
              , BroadenedPIPPremiums_ID
              , BroadenedPIPPremiumsTotalEndorse
              , BroadenedPIPPremiumsTotal
              , DeathBenefitBroadenedPIPPremiumsTotal
              , DeathBenefitBroadenedPIPPremiumsTotalEndorse
              , AdditionalBroadenedPIPPremiumsTotal
              , AdditionalBroadenedPIPPremiumsTotalEndorse
              , ExtendedBroadenedPIPPremiumsTotal
              , ExtendedBroadenedPIPPremiumsTotalEndorse
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_broadenedpip
 
INSERT  NetRateQuotes.Reporting.[businessauto]
        ( BusinessAuto_ID
        , TaxBases_Id
        , LocationTotals_Id
        , Location_Id
        , PolicyTotals_Id
        , BusinessAutoBusAutoSurcharges
        , BusinessAutoGKEndorsePremium
        , BusinessAutoUninsuredPassengers
        , BusinessAutoCombinedPhysical
        , BusinessAutoNJPIPMethod
        , BusinessAutoServiceLossCostDate
        , BusinessAutoServiceILFDate
        , BusinessAutoGKOtherThanCollisionLimit
        , BusinessAutoGKCollisionLimit
        , BusinessAutoGKBaileeCoverage
        , VehiclePremiumReductionApplies
        , ActiveVehicleCount
        , VehiclePremiumReductionLiabVehs
        , VehiclePremiumReductionPhysVehs
        , VehiclePremiumReductionLiabFactor
        , VehiclePremiumReductionPhysFactor
        , VehiclePremiumReductionMedApplies
        , CompanyVersionDate
        , BusAutoVersionDate
        , BusAutoPhysVersionDate
        , BusAutoLCMVersionDate
        , BusAutoILFVersionDate
        , BusAutoClassVersionDate
        , LiabilityCalcMethod
        , PhysicalCostBasis
        , PhysicalAgeBasis
        , BasicPIPClassApplication
        , AddlPIPClassApplication
        , BasicPIPFleetApplication
        , PPIFleetApplication
        , CompanyKey
        , Multistate2010
        , Endorsement
        , Liability
        , LiabilityExperienceRate
        , ExcessLiability
        , VolunteerFirefighters
        , SupplementalSpouse
        , Medical
        , PersonalInjury
        , VehicleBroadenedPIPTotal
        , PPI
        , Uninsured
        , UninsuredDed
        , Underinsured
        , UninsuredPD
        , SpecifiedCause
        , Comprehensive
        , Collision
        , Towing
        , Rental
        , Audio
        , Tapes
        , Total
        , PickUpDelivery
        , ExcessPickUpDelivery
        , SpecifiedPerils
        , BlanketCollision
        , FalsePretense
        , DriveAwayCollision
        , MCCASurcharge
        , DriveOtherCar
        , NonOwnedAuto
        , HiredAuto
        , WindHailQuake
        , ExcessLiabilityEndorse
        , ExcessPickUpDeliveryEndorse
        , Cargo
        , TotalWithGKLL
        , TotalNoCommon
        , VehicleNoFaultTotalAccDeathBen
        , VehicleNoFaultTotalAdditional
        , VehicleNoFaultTotalBasic
        , VehicleNoFaultTotalDeath
        , VehicleNoFaultTotalExtended
        , VehicleNoFaultTotalExtMed
        , VehicleNoFaultTotalFuneral
        , VehicleNoFaultTotalIncomeBen
        , VehicleNoFaultTotalMedBen
        , VehicleNoFaultTotalResRel
        , VehicleNoFaultTotalWorkLoss
        , DealerNoFaultTotalAccDeathBen
        , DealerNoFaultTotalAdditional
        , DealerNoFaultTotalBasic
        , DealerNoFaultTotalDeath
        , DealerNoFaultTotalExtended
        , DealerNoFaultTotalExtMed
        , DealerNoFaultTotalFuneral
        , DealerNoFaultTotalIncomeBen
        , DealerNoFaultTotalMedBen
        , DealerNoFaultTotalResRel
        , DealerNoFaultTotalWorkLoss
        , TotalNoFaultAccDeathBen
        , TotalNoFaultAdditional
        , TotalNoFaultBasic
        , TotalNoFaultDeath
        , TotalNoFaultExtended
        , TotalNoFaultExtMed
        , TotalNoFaultFuneral
        , TotalNoFaultIncomeBen
        , TotalNoFaultMedBen
        , TotalNoFaultResRel
        , TotalNoFaultWorkLoss
        , TotalMIMCCA
        , MCCADealers
        , EndorsePremium
        , EndorseTerrorism
        , Terrorism
        , Garagekeepers
        , CommonTotal
        , TerrorismLiab
        , TerrorismPD
        , EndorseTotalPremium
        , PDComp
        , PDColl
        , Manual
        , ManualTerrorism
        , VehiclesTotal
        , DealersTotal
        , ServiceTotal
        , CompositePremium
        , PhysCompositePremium
        , CompositeEndorse
        , PhysCompositeEndorse
        , LocationTerrorismLiability
        , LocationTerrorismPhysicalDamage
        , RentalOperationsAPrem
        , RentalOperationsMPrem
        , RentalOperationsPCPM
        , RentalOperationsAPremEndorse
        , RentalOperationsMPremEndorse
        , GarageKeeperPremiumTotal
        , Quote_ID
        )
        SELECT DISTINCT  BusinessAuto_ID
              , TaxBases_Id
              , LocationTotals_Id
              , Location_Id
              , PolicyTotals_Id
              , BusinessAutoBusAutoSurcharges
              , BusinessAutoGKEndorsePremium
              , BusinessAutoUninsuredPassengers
              , BusinessAutoCombinedPhysical
              , BusinessAutoNJPIPMethod
              , BusinessAutoServiceLossCostDate
              , BusinessAutoServiceILFDate
              , BusinessAutoGKOtherThanCollisionLimit
              , BusinessAutoGKCollisionLimit
              , BusinessAutoGKBaileeCoverage
              , VehiclePremiumReductionApplies
              , ActiveVehicleCount
              , VehiclePremiumReductionLiabVehs
              , VehiclePremiumReductionPhysVehs
              , VehiclePremiumReductionLiabFactor
              , VehiclePremiumReductionPhysFactor
              , VehiclePremiumReductionMedApplies
              , CompanyVersionDate
              , BusAutoVersionDate
              , BusAutoPhysVersionDate
              , BusAutoLCMVersionDate
              , BusAutoILFVersionDate
              , BusAutoClassVersionDate
              , LiabilityCalcMethod
              , PhysicalCostBasis
              , PhysicalAgeBasis
              , BasicPIPClassApplication
              , AddlPIPClassApplication
              , BasicPIPFleetApplication
              , PPIFleetApplication
              , CompanyKey
              , Multistate2010
              , Endorsement
              , Liability
              , LiabilityExperienceRate
              , ExcessLiability
              , VolunteerFirefighters
              , SupplementalSpouse
              , Medical
              , PersonalInjury
              , VehicleBroadenedPIPTotal
              , PPI
              , Uninsured
              , UninsuredDed
              , Underinsured
              , UninsuredPD
              , SpecifiedCause
              , Comprehensive
              , Collision
              , Towing
              , Rental
              , Audio
              , Tapes
              , Total
              , PickUpDelivery
              , ExcessPickUpDelivery
              , SpecifiedPerils
              , BlanketCollision
              , FalsePretense
              , DriveAwayCollision
              , MCCASurcharge
              , DriveOtherCar
              , NonOwnedAuto
              , HiredAuto
              , WindHailQuake
              , ExcessLiabilityEndorse
              , ExcessPickUpDeliveryEndorse
              , Cargo
              , TotalWithGKLL
              , TotalNoCommon
              , VehicleNoFaultTotalAccDeathBen
              , VehicleNoFaultTotalAdditional
              , VehicleNoFaultTotalBasic
              , VehicleNoFaultTotalDeath
              , VehicleNoFaultTotalExtended
              , VehicleNoFaultTotalExtMed
              , VehicleNoFaultTotalFuneral
              , VehicleNoFaultTotalIncomeBen
              , VehicleNoFaultTotalMedBen
              , VehicleNoFaultTotalResRel
              , VehicleNoFaultTotalWorkLoss
              , DealerNoFaultTotalAccDeathBen
              , DealerNoFaultTotalAdditional
              , DealerNoFaultTotalBasic
              , DealerNoFaultTotalDeath
              , DealerNoFaultTotalExtended
              , DealerNoFaultTotalExtMed
              , DealerNoFaultTotalFuneral
              , DealerNoFaultTotalIncomeBen
              , DealerNoFaultTotalMedBen
              , DealerNoFaultTotalResRel
              , DealerNoFaultTotalWorkLoss
              , TotalNoFaultAccDeathBen
              , TotalNoFaultAdditional
              , TotalNoFaultBasic
              , TotalNoFaultDeath
              , TotalNoFaultExtended
              , TotalNoFaultExtMed
              , TotalNoFaultFuneral
              , TotalNoFaultIncomeBen
              , TotalNoFaultMedBen
              , TotalNoFaultResRel
              , TotalNoFaultWorkLoss
              , TotalMIMCCA
              , MCCADealers
              , EndorsePremium
              , EndorseTerrorism
              , Terrorism
              , Garagekeepers
              , CommonTotal
              , TerrorismLiab
              , TerrorismPD
              , EndorseTotalPremium
              , PDComp
              , PDColl
              , Manual
              , ManualTerrorism
              , VehiclesTotal
              , DealersTotal
              , ServiceTotal
              , CompositePremium
              , PhysCompositePremium
              , CompositeEndorse
              , PhysCompositeEndorse
              , LocationTerrorismLiability
              , LocationTerrorismPhysicalDamage
              , RentalOperationsAPrem
              , RentalOperationsMPrem
              , RentalOperationsPCPM
              , RentalOperationsAPremEndorse
              , RentalOperationsMPremEndorse
              , GarageKeeperPremiumTotal
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_businessauto
 
INSERT  NetRateQuotes.Reporting.[businessautopolicylimits]
        ( Fleet
        , Liability
        , LiabilityDeductible
        , LiabilityDedPDOnly
        , ExcludeVehLiability
        , WaivePIPBenefits
        , CoverageForm
        , BaseModelYear
        , GovernmentalSubdivision
        , UMConverted
        , [Transaction]
        , TransactionDate
        , Quote_Id
        , AnnualSales
        , BodilyInjuryPerPerson
        , DealerLabor
        , DealerLaborFactor
        , DealerParts
        , ASDealerPartsFactor
        , DrugTesting
        , EndorsementNumber
        , GarageModsApply
        , GKLLLabor
        , GKLLLaborFactor
        , GKLLParts
        , GKLLPartsFactor
        , PolicyType
        , PriorLossExperience
        , PropertyDamage
        , PublicEntity
        , SICCode
        , SICDescription
        , Symbols
        , TargetCompositeOption
        , TargetLiability
        , TargetLiabilityFactor
        , TargetPhysical
        , TargetPhysicalFactor
        , TargetPremium
        , TargetPremiumFactor
        , UMSpecialAsPPT
        , Uninsured
        , WindHailDeductible
        , WrapCoverage
        , YearsInBusiness
        )
        SELECT DISTINCT  Fleet
              , Liability
              , LiabilityDeductible
              , LiabilityDedPDOnly
              , ExcludeVehLiability
              , WaivePIPBenefits
              , CoverageForm
              , BaseModelYear
              , GovernmentalSubdivision
              , UMConverted
              , [Transaction]
              , TransactionDate
              , Quote_Id
              , AnnualSales
              , BodilyInjuryPerPerson
              , DealerLabor
              , DealerLaborFactor
              , DealerParts
              , ASDealerPartsFactor
              , DrugTesting
              , EndorsementNumber
              , GarageModsApply
              , GKLLLabor
              , GKLLLaborFactor
              , GKLLParts
              , GKLLPartsFactor
              , PolicyType
              , PriorLossExperience
              , PropertyDamage
              , PublicEntity
              , SICCode
              , SICDescription
              , Symbols
              , TargetCompositeOption
              , TargetLiability
              , TargetLiabilityFactor
              , TargetPhysical
              , TargetPhysicalFactor
              , TargetPremium
              , TargetPremiumFactor
              , UMSpecialAsPPT
              , Uninsured
              , WindHailDeductible
              , WrapCoverage
              , YearsInBusiness
        FROM    NetRateQuotes.Stage.vw_businessautopolicylimits
 
INSERT  NetRateQuotes.Reporting.[buybacks]
        ( Quote_ID
        , Location_Id
        , Payroll
        , Occurrence
        , [Aggregate]
        , Deductible
        )
        SELECT DISTINCT  Quote_ID
              , Location_Id
              , Payroll
              , Occurrence
              , [Aggregate]
              , Deductible
        FROM    NetRateQuotes.Stage.vw_buybacks
 
 INSERT  NetRateQuotes.Reporting.[collision]
        ( LayUp
        , LossCost
        , StatedAmountFactor
        , Zone
        , Rate
        , DedCost
        , DedAge
        , DedRate
        , DedFactor
        , DedPremium
        , Cost
        , Age
        , CostRate
        , ExcessK
        , ExcessFactor
        , ExcessRate
        , BasePremium
        , AuxRunningLamps
        , AccidentPrev
        , Fleet
        , ClassFactor
        , Modifier
        , LimitedFactor
        , DedCostBasis
        , LCM
        , ExcessBaseDed
        , ExcessBaseDedFactor
        , PremiumReduction
        , LimitedMinApplies
        , StatedAmountRate
        , Worksheet_Id
        , LimitedMinimum
        , Quote_ID
        )
        SELECT DISTINCT  LayUp
              , LossCost
              , StatedAmountFactor
              , Zone
              , Rate
              , DedCost
              , DedAge
              , DedRate
              , DedFactor
              , DedPremium
              , Cost
              , Age
              , CostRate
              , ExcessK
              , ExcessFactor
              , ExcessRate
              , BasePremium
              , AuxRunningLamps
              , AccidentPrev
              , Fleet
              , ClassFactor
              , Modifier
              , LimitedFactor
              , DedCostBasis
              , LCM
              , ExcessBaseDed
              , ExcessBaseDedFactor
              , PremiumReduction
              , LimitedMinApplies
              , StatedAmountRate
              , Worksheet_Id
              , LimitedMinimum
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_collision
 
INSERT  NetRateQuotes.Reporting.[comprehensive]
        ( LossCost
        , StatedAmountFactor
        , LCM
        , Zone
        , Rate
        , DedCost
        , DedAge
        , DedRate
        , DedFactor
        , DedPremium
        , Cost
        , Age
        , CostRate
        , ExcessK
        , ExcessFactor
        , ExcessRate
        , BasePremium
        , AccidentPrev
        , Fleet
        , ClassFactor
        , Modifier
        , DedCostBasis
        , ExcessBaseDed
        , ExcessBaseDedFactor
        , GlassDed
        , AntiTheft
        , StatedAmountRate
        , Worksheet_Id
        , Quote_ID
        )
        SELECT DISTINCT  LossCost
              , StatedAmountFactor
              , LCM
              , Zone
              , Rate
              , DedCost
              , DedAge
              , DedRate
              , DedFactor
              , DedPremium
              , Cost
              , Age
              , CostRate
              , ExcessK
              , ExcessFactor
              , ExcessRate
              , BasePremium
              , AccidentPrev
              , Fleet
              , ClassFactor
              , Modifier
              , DedCostBasis
              , ExcessBaseDed
              , ExcessBaseDedFactor
              , GlassDed
              , AntiTheft
              , StatedAmountRate
              , Worksheet_Id
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_comprehensive
 
 INSERT  NetRateQuotes.Reporting.[dealer]
        ( Dealer_ID
        , BusinessAuto_Id
        , DealerClassI1
        , DealerClassI2
        , DealerClassI3
        , DealerClassI4
        , DealerClassII1
        , DealerClassII2
        , DealerInventoryValue
        , DealerPlates
        , BlanketCollisionBrackets
        , BlanketCollisionInventoryValue
        , BlanketCollisionLimit
        , BlanketCollisionCollisionType
        , BlanketCollisionDeductible
        , BlanketCollisionWaiver
        , DealerUnderinsuredBPID
        , DealerUnderinsuredLimit
        , DriveAwayDeductible
        , DriveAwayDeductType
        , DriveAwayBlanket
        , DriveAwayWaiver
        , DriveAwayAutos
        , DriveAwayMileage
        , DriveAwayPriceNew
        , DriveAwayTrips
        , FalsePretenseLimit
        , [Current]
        , [Type]
        , Coverage
        , Deductible
        , InventoryValue
        , Limit
        , GlassCoverage
        , HailOption
        , FloodOption
        , WindHailOption
        , EQZone
        , EQDed
        , FloodZone
        , FloodDed
        , WindHailDed
        , DeductMin
        , DeductMax
        , UnitNumber
        , Quote_ID
        )
        SELECT DISTINCT  Dealer_ID
              , BusinessAuto_Id
              , DealerClassI1
              , DealerClassI2
              , DealerClassI3
              , DealerClassI4
              , DealerClassII1
              , DealerClassII2
              , DealerInventoryValue
              , DealerPlates
              , BlanketCollisionBrackets
              , BlanketCollisionInventoryValue
              , BlanketCollisionLimit
              , BlanketCollisionCollisionType
              , BlanketCollisionDeductible
              , BlanketCollisionWaiver
              , DealerUnderinsuredBPID
              , DealerUnderinsuredLimit
              , DriveAwayDeductible
              , DriveAwayDeductType
              , DriveAwayBlanket
              , DriveAwayWaiver
              , DriveAwayAutos
              , DriveAwayMileage
              , DriveAwayPriceNew
              , DriveAwayTrips
              , FalsePretenseLimit
              , [Current]
              , [Type]
              , Coverage
              , Deductible
              , InventoryValue
              , Limit
              , GlassCoverage
              , HailOption
              , FloodOption
              , WindHailOption
              , EQZone
              , EQDed
              , FloodZone
              , FloodDed
              , WindHailDed
              , DeductMin
              , DeductMax
              , UnitNumber
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_dealer
 
INSERT  NetRateQuotes.Reporting.[dealer_attributes]
        ( Dealer_ID
        , DealerMedicalCoverage
        , DealerMedicalLimit
        , DealerMedicalDescription
        , DealerUnderinsuredStacked
        , DealerUnderinsuredConversionCvg
        , DealerUninsuredLimit
        , DealerUninsuredUMBIPD
        , DealerUninsuredStacked
        , DealerUninsuredSubjNoFault
        , DealerUninsuredUMPD
        , DealerUninsuredIncludesUnderinsured
        , DealerUninsuredUninsuredInterpolicy
        , DealerUninsuredWaiver
        , DealerUnderinsuredBPID
        , DealerUnderinsuredLimit
        , DealerPremiumsTotalEndorse
        , DealerPIPPersonalInjury
        , [Aggregate]
        , AggregateLimit
        , UnlimitedCoverage
        , CompletedOperations
        , OwnerOfPremises
        , PersonalInjuryLiability
        , BroadFormProducts
        , BroadenedCoverage
        , DamageToRentedPremises
        , TitleEO
        , FederalOdometer
        , TruthInLending
        , FederalOdometerLimit
        , FederalOdometerDeduct
        , TruthInLendingLimit
        , TruthInLendingDeduct
        , TitleEOLimit
        , TitleEODeduct
        , InsAgentsEOLimit
        , InsAgentsEODeduct
        , EOEmployees
        , Quote_ID
        )
        SELECT DISTINCT  Dealer_ID
              , DealerMedicalCoverage
              , DealerMedicalLimit
              , DealerMedicalDescription
              , DealerUnderinsuredStacked
              , DealerUnderinsuredConversionCvg
              , DealerUninsuredLimit
              , DealerUninsuredUMBIPD
              , DealerUninsuredStacked
              , DealerUninsuredSubjNoFault
              , DealerUninsuredUMPD
              , DealerUninsuredIncludesUnderinsured
              , DealerUninsuredUninsuredInterpolicy
              , DealerUninsuredWaiver
              , DealerUnderinsuredBPID
              , DealerUnderinsuredLimit
              , DealerPremiumsTotalEndorse
              , DealerPIPPersonalInjury
              , [Aggregate]
              , AggregateLimit
              , UnlimitedCoverage
              , CompletedOperations
              , OwnerOfPremises
              , PersonalInjuryLiability
              , BroadFormProducts
              , BroadenedCoverage
              , DamageToRentedPremises
              , TitleEO
              , FederalOdometer
              , TruthInLending
              , FederalOdometerLimit
              , FederalOdometerDeduct
              , TruthInLendingLimit
              , TruthInLendingDeduct
              , TitleEOLimit
              , TitleEODeduct
              , InsAgentsEOLimit
              , InsAgentsEODeduct
              , EOEmployees
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_dealer_attributes
        
 INSERT  NetRateQuotes.Reporting.[dealertotals]
        ( PhysicalDamage
        , LiabilityOnly
        , PIP
        , Medical
        , UM
        , UMDed
        , UIM
        , PremiumForEndorsements
        , Liability
        , FalsePretense
        , Comprehensive
        , Collision
        , DesignatedInsuredsTotal
        , TitleEOTotal
        , FederalOdometerTotal
        , TruthInLendingTotal
        , ConsumerComplaintTotal
        , LossToCustomerPersonalPropertyTotal
        , GovernmentalConfiscationTotal
        , CompletedOperationsTotal
        , OwnerOfPremisesTotal
        , PersonalInjuryLiabilityTotal
        , BroadFormProductsTotal
        , BroadenedCoverageTotal
        , DamageToRentedPremisesTotal
        , FireLegalTotal
        , InsAgentsEOTotal
        , BusinessAuto_Id
        , Quote_ID
        )
        SELECT DISTINCT  PhysicalDamage
              , LiabilityOnly
              , PIP
              , Medical
              , UM
              , UMDed
              , UIM
              , PremiumForEndorsements
              , Liability
              , FalsePretense
              , Comprehensive
              , Collision
              , DesignatedInsuredsTotal
              , TitleEOTotal
              , FederalOdometerTotal
              , TruthInLendingTotal
              , ConsumerComplaintTotal
              , LossToCustomerPersonalPropertyTotal
              , GovernmentalConfiscationTotal
              , CompletedOperationsTotal
              , OwnerOfPremisesTotal
              , PersonalInjuryLiabilityTotal
              , BroadFormProductsTotal
              , BroadenedCoverageTotal
              , DamageToRentedPremisesTotal
              , FireLegalTotal
              , InsAgentsEOTotal
              , BusinessAuto_Id
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_dealertotals
 
 INSERT  NetRateQuotes.Reporting.driveothercar
        ( Common_Id
        , Quote_ID
        , NumberofPersons
        , Medical
        , Comprehensive
        , Collision
        , UninsuredStacked
        , UnderinsuredStacked
        , Uninsured
        , UninsuredDeductible
        , UninsuredAtFaultLiab
        , UninsuredBIPD
        , Underinsured
        , Rule18DoesNotApply
        , DriveOtherCarPremiumsTotal
        , DriveOtherCarPremiumsTotalEndorse
        )
        SELECT DISTINCT  Common_Id
              , Quote_ID
              , NumberofPersons
              , Medical
              , Comprehensive
              , Collision
              , UninsuredStacked
              , UnderinsuredStacked
              , Uninsured
              , UninsuredDeductible
              , UninsuredAtFaultLiab
              , UninsuredBIPD
              , Underinsured
              , Rule18DoesNotApply
              , DriveOtherCarPremiumsTotal
              , DriveOtherCarPremiumsTotalEndorse
        FROM    NetRateQuotes.Stage.vw_driveothercar
 
 
 INSERT  NetRateQuotes.Reporting.[garagekeepers]
        ( Garagekeepers_Id
        , GaragekeepersEndorsementNumber
        , GKCollisionDeductible
        , GKCollisionSymbols
        , GKCollisionLegal
        , GKCollisionPrimary
        , GKCollisionExcess
        , GKOtherThanCollisionLegal
        , GKOtherThanCollisionPrimary
        , GKOtherThanCollisionExcess
        , GKOtherThanCollisionCoverage
        , GKOtherThanCollisionEQZone
        , GKOtherThanCollisionEQDed
        , GKOtherThanCollisionFloodZone
        , GKOtherThanCollisionFloodDed
        , GKOtherThanCollisionWindHailDed
        , GKOtherThanCollisionDeductible
        , GKOtherThanCollisionDeductMin
        , GKOtherThanCollisionDeductMax
        , GKOtherThanCollisionSymbols
        , Quote_Id
        )
        SELECT DISTINCT  Garagekeepers_Id
              , GaragekeepersEndorsementNumber
              , GKCollisionDeductible
              , GKCollisionSymbols
              , GKCollisionLegal
              , GKCollisionPrimary
              , GKCollisionExcess
              , GKOtherThanCollisionLegal
              , GKOtherThanCollisionPrimary
              , GKOtherThanCollisionExcess
              , GKOtherThanCollisionCoverage
              , GKOtherThanCollisionEQZone
              , GKOtherThanCollisionEQDed
              , GKOtherThanCollisionFloodZone
              , GKOtherThanCollisionFloodDed
              , GKOtherThanCollisionWindHailDed
              , GKOtherThanCollisionDeductible
              , GKOtherThanCollisionDeductMin
              , GKOtherThanCollisionDeductMax
              , GKOtherThanCollisionSymbols
              , Quote_Id
        FROM    NetRateQuotes.Stage.vw_garagekeepers
 
 
 INSERT  NetRateQuotes.Reporting.[hiredauto]
        ( IfAnyCost
        , [Primary]
        , VehicleType
        , UninsuredMotorist
        , UnderinsMotorist
        , Medical
        , ExcludeLiability
        , HoldHarmless
        , Lessor
        , Comp
        , Coll
        , ClassCode
        , Common_Id
        , HiredAuto_ID
        , Age
        , Autos
        , DAYS
        , Dumping
        , Logging
        , OTCCoverage
        , Radius
        , StatedAmount
        , Symbols
        , TaxiLimo
        , HiredAutoTotalCost
        , HiredAutoPremiums_ID
        , HiredAutoPremiumsComprehensive
        , HiredAutoPremiumsMinimumCombinedApplies
        , HiredAutoPremiumsSpecifiedCause
        , HiredAutoPremiumsTotalEndorse
        , HiredAutoPremiumsUninsuredPD
        , HiredAutoPremiumsCollision
        , HiredAutoPremiumsLiability
        , HiredAutoPremiumsMedical
        , HiredAutoPremiumsLiabilityExperienceRate
        , HiredAutoPremiumsUninsured
        , HiredAutoPremiumsUnderinsured
        , HiredAutoPremiumsMinimumLiabilityApplies
        , HiredAutoPremiumsMinimumPhysicalApplies
        , HiredAutoPremiumsTotal
        , Quote_ID
        )
        SELECT DISTINCT  IfAnyCost
              , [Primary]
              , VehicleType
              , UninsuredMotorist
              , UnderinsMotorist
              , Medical
              , ExcludeLiability
              , HoldHarmless
              , Lessor
              , Comp
              , Coll
              , ClassCode
              , Common_Id
              , HiredAuto_ID
              , Age
              , Autos
              , DAYS
              , Dumping
              , Logging
              , OTCCoverage
              , Radius
              , StatedAmount
              , Symbols
              , TaxiLimo
              , HiredAutoTotalCost
              , HiredAutoPremiums_ID
              , HiredAutoPremiumsComprehensive
              , HiredAutoPremiumsMinimumCombinedApplies
              , HiredAutoPremiumsSpecifiedCause
              , HiredAutoPremiumsTotalEndorse
              , HiredAutoPremiumsUninsuredPD
              , HiredAutoPremiumsCollision
              , HiredAutoPremiumsLiability
              , HiredAutoPremiumsMedical
              , HiredAutoPremiumsLiabilityExperienceRate
              , HiredAutoPremiumsUninsured
              , HiredAutoPremiumsUnderinsured
              , HiredAutoPremiumsMinimumLiabilityApplies
              , HiredAutoPremiumsMinimumPhysicalApplies
              , HiredAutoPremiumsTotal
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_hiredauto
 
INSERT  NetRateQuotes.Reporting.[insured]
        ( Insured_Id
        , AgencyID
        , AgencyName
        , AgencyCode
        , AgencyAddress
        , AgencyAddress2
        , AgencyCity
        , AgencyEmail
        , AgencyLicensedDate
        , AgencyLicenseNumber
        , AgencyPhone
        , AgencyState
        , AgencyZipCode
        , UserID
        , UserName
        , UserLogin
        , UserRole
        , ProducerID
        , ProducerName
        , ProducerLogin
        , ProducerRole
        , InsuredUnitNumber
        , InsuredState
        , InsuredLastName
        , InsuredZipCode
        , InsuredPhone
        , InsuredFax
        , InsuredAddress
        , InsuredCity
        , InsuredEmail
        , InsuredFEIN
        , InsuredFirstName
        , InsuredPOBox
        , ProducerCode
        , ProducerEmail
        , UserCode
        , UserEmail
        )
        SELECT  DISTINCT Insured_Id
              , AgencyID
              , AgencyName
              , AgencyCode
              , AgencyAddress
              , AgencyAddress2
              , AgencyCity
              , AgencyEmail
              , AgencyLicensedDate
              , AgencyLicenseNumber
              , AgencyPhone
              , AgencyState
              , AgencyZipCode
              , UserID
              , UserName
              , UserLogin
              , UserRole
              , ProducerID
              , ProducerName
              , ProducerLogin
              , ProducerRole
              , InsuredUnitNumber
              , InsuredState
              , InsuredLastName
              , InsuredZipCode
              , InsuredPhone
              , InsuredFax
              , InsuredAddress
              , InsuredCity
              , ISNULL(InsuredEmail,'')
              , ISNULL(InsuredFEIN,'')
              , ISNULL(InsuredFirstName,'')
              , ISNULL(InsuredPOBox,'')
              , ProducerCode
              , ProducerEmail
              , UserCode
              , UserEmail
        FROM    NetRateQuotes.Stage.vw_insured


INSERT  NetRateQuotes.Reporting.[location]
        ( LocationCurrent
        , LocationUnitNumber
        , LocationState
        , LocationZipCode
        , LocationCity
        , LocationCounty
        , LocationKYTax
        , LocationPropertyTerritory
        , LocationPropertyTier
        , LocationPropertyStatCode
        , LocationPropertyTerritoryII
        , LocationCrimeTerritory
        , LocationEQTerritory
        , LocationLiabilityTerritory
        , LocationApplyStopGap
        , LocationBusinessAutoTerritory
        , LocationBusType
        , LocationBusRestType
        , LocationLeadExclusion
        , LocationCompany
        , LocationPhysTerritory
        , LocationServiceTerritory
        , LocationBusinessAutoTerritoryChanged
        , LocationAAISCE
        , LocationAAISMTC
        , LocationAddress
        , LocationBOP
        , LocationBOPTerritory
        , LocationBusDBAName
        , LocationBusDesc
        , LocationBusinessDescription
        , LocationCompanyCode
        , LocationCountyCode
        , LocationInspectionFee
        , LocationKYCityCode
        , LocationLiabCommMod
        , LocationLiabDirectorsCommOccup
        , LocationLiabDirectorsGarageOccup
        , LocationLiabDirectorsRetention
        , LocationLiabDirectorsUnits
        , LocationLiabExpenseMod
        , LocationLiabExperMod
        , LocationLiabIRPMMod
        , LocationLiabOtherMod
        , LocationLiabRenCr
        , LocationLiabRiskQuality
        , LocationLiabRMF
        , LocationLiabSOP
        , LocationLiabTierFactor
        , LocationMailingAddress
        , LocationMAPPTTerritory
        , LocationMAPublicTerritory
        , LocationNYTerritory
        , LocationOtherAddlInterests
        , LocationPOBox
        , LocationPopulationSize
        , LocationPropertyTierTower
        , LocationTransaction
        , LocationTransactionDate
        , LocationWorkersComp
        , Location_Id
        , Quote_Id
        , LocationTotalsLiability
        , LocationTotalsTaxEndorse
        , LocationTotalsTaxPremium
        , LocationTotals_Id
        , OperatingTerritoryApplies
        , OperatingTerritoryServiceTerritory
        , OperatingTerritoryState
        , OperatingTerritoryZipCode
        , OperatingTerritoryCity
        , OperatingTerritoryCounty
        , OperatingTerritoryTerritory
        )
        SELECT DISTINCT  LocationCurrent
              , LocationUnitNumber
              , LocationState
              , LocationZipCode
              , LocationCity
              , LocationCounty
              , LocationKYTax
              , LocationPropertyTerritory
              , LocationPropertyTier
              , LocationPropertyStatCode
              , LocationPropertyTerritoryII
              , LocationCrimeTerritory
              , LocationEQTerritory
              , LocationLiabilityTerritory
              , LocationApplyStopGap
              , LocationBusinessAutoTerritory
              , LocationBusType
              , LocationBusRestType
              , LocationLeadExclusion
              , LocationCompany
              , LocationPhysTerritory
              , LocationServiceTerritory
              , LocationBusinessAutoTerritoryChanged
              , LocationAAISCE
              , LocationAAISMTC
              , LocationAddress
              , LocationBOP
              , LocationBOPTerritory
              , LocationBusDBAName
              , LocationBusDesc
              , LocationBusinessDescription
              , LocationCompanyCode
              , LocationCountyCode
              , LocationInspectionFee
              , LocationKYCityCode
              , LocationLiabCommMod
              , LocationLiabDirectorsCommOccup
              , LocationLiabDirectorsGarageOccup
              , LocationLiabDirectorsRetention
              , LocationLiabDirectorsUnits
              , LocationLiabExpenseMod
              , LocationLiabExperMod
              , LocationLiabIRPMMod
              , LocationLiabOtherMod
              , LocationLiabRenCr
              , LocationLiabRiskQuality
              , LocationLiabRMF
              , LocationLiabSOP
              , LocationLiabTierFactor
              , LocationMailingAddress
              , LocationMAPPTTerritory
              , LocationMAPublicTerritory
              , LocationNYTerritory
              , LocationOtherAddlInterests
              , LocationPOBox
              , LocationPopulationSize
              , LocationPropertyTierTower
              , LocationTransaction
              , LocationTransactionDate
              , LocationWorkersComp
              , Location_Id
              , Quote_Id
              , LocationTotalsLiability
              , LocationTotalsTaxEndorse
              , LocationTotalsTaxPremium
              , LocationTotals_Id
              , OperatingTerritoryApplies
              , OperatingTerritoryServiceTerritory
              , OperatingTerritoryState
              , OperatingTerritoryZipCode
              , OperatingTerritoryCity
              , OperatingTerritoryCounty
              , OperatingTerritoryTerritory
        FROM    NetRateQuotes.Stage.vw_location



INSERT  NetRateQuotes.Reporting.[location_attributes]
        ( UnitNumber
        , [Current]
        , [Transaction]
        , TransactionDate
        , LOB
        , [Description]
        , OtherDesc
        , Limit
        , Amount
        , Basis
        , Deductible
        , Rate
        , RateOverride
        , RatingMethod
        , Modifier
        , PremiumOverride
        , StatCodesNotApplicable
        , AppendToLOBMinimum
        , ExtendedReporting
        , HasGoverningClass
        , CoverageCode
        , CoverageLevel
        , ApplyTaxes
        , ApplyTerrorism
        , StatASLOB
        , StatSubline
        , StatClass
        , CoverageRisk
        , Location_Id
        , Quote_ID
        )
        SELECT DISTINCT  UnitNumber
              , [Current]
              , [Transaction]
              , TransactionDate
              , LOB
              , [Description]
              , OtherDesc
              , Limit
              , Amount
              , Basis
              , Deductible
              , Rate
              , RateOverride
              , RatingMethod
              , Modifier
              , PremiumOverride
              , StatCodesNotApplicable
              , AppendToLOBMinimum
              , ExtendedReporting
              , HasGoverningClass
              , CoverageCode
              , CoverageLevel
              , ApplyTaxes
              , ApplyTerrorism
              , StatASLOB
              , StatSubline
              , StatClass
              , CoverageRisk
              , Location_Id
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_location_attributes



INSERT  NetRateQuotes.Reporting.[medical]
        ( LayUp
        , LossCost
        , Rate
        , Factor
        , AccidentPrev
        , ClassFactor
        , Modifier
        , LCM
        , Fleet
        , AuxRunningLamps
        , PremiumReduction
        , ZoneFactor
        , [Dump]
        , Logging
        , PassiveRestraint
        , Worksheet_Id
        , Quote_ID
        )
        SELECT DISTINCT  LayUp
              , LossCost
              , Rate
              , Factor
              , AccidentPrev
              , ClassFactor
              , Modifier
              , LCM
              , Fleet
              , AuxRunningLamps
              , PremiumReduction
              , ZoneFactor
              , [Dump]
              , Logging
              , PassiveRestraint
              , Worksheet_Id
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_medical


INSERT  NetRateQuotes.Reporting.[nonownedauto]
        ( [Non-OwnedAuto_ID]
        , NonOwnedPremiums_ID
        , NonOwnedAutoEmployeeOwned
        , NonOwnedAutoPartners
        , NonOwnedAutoVolunteers
        , NonOwnedAutoVolunteerDonors
        , NonOwnedAutoSymbols
        , NonOwnedAutoMinimum
        , NonOwnedAutoDriverTrainingInstructors
        , NumberofEmployees
        , GarageServiceOps
        , EmployeeOwnedExtended
        , SocialServiceRisk
        , DriverTrainingMedical
        , UninsuredLimit
        , UnderinsuredLimit
        , Medical
        , MinimumApplies
        , DealerRated
        , GarageRated
        , ClassCode
        , Common_Id
        , NonOwnedPremiumsTotalEndorse
        , NonOwnedPremiumsEmployeesLiabilityEndorse
        , NonOwnedPremiumsUninsuredEndorse
        , NonOwnedPremiumsEmployeesLiability
        , NonOwnedPremiumsEmplyeesLiabilityExperienceRate
        , NonOwnedPremiumsVolunteerLiability
        , NonOwnedPremiumsVolunteerLiabilityExperienceRate
        , NonOwnedPremiumsDonorLiability
        , NonOwnedPremiumsDonorLiabilityExperienceRate
        , NonOwnedPremiumsMedical
        , NonOwnedPremiumsUninsured
        , NonOwnedPremiumsUnderinsured
        , NonOwnedPremiumsMinimumVolunteerLiabilityApplies
        , NonOwnedPremiumsMinumumDonorLiabilityApplies
        , NonOwnedPremiumsTotal
        , Quote_ID
        )
        SELECT DISTINCT  [Non-OwnedAuto_ID]
              , NonOwnedPremiums_ID
              , NonOwnedAutoEmployeeOwned
              , NonOwnedAutoPartners
              , NonOwnedAutoVolunteers
              , NonOwnedAutoVolunteerDonors
              , NonOwnedAutoSymbols
              , NonOwnedAutoMinimum
              , NonOwnedAutoDriverTrainingInstructors
              , NumberofEmployees
              , GarageServiceOps
              , EmployeeOwnedExtended
              , SocialServiceRisk
              , DriverTrainingMedical
              , UninsuredLimit
              , UnderinsuredLimit
              , Medical
              , MinimumApplies
              , DealerRated
              , GarageRated
              , ClassCode
              , Common_Id
              , NonOwnedPremiumsTotalEndorse
              , NonOwnedPremiumsEmployeesLiabilityEndorse
              , NonOwnedPremiumsUninsuredEndorse
              , NonOwnedPremiumsEmployeesLiability
              , NonOwnedPremiumsEmplyeesLiabilityExperienceRate
              , NonOwnedPremiumsVolunteerLiability
              , NonOwnedPremiumsVolunteerLiabilityExperienceRate
              , NonOwnedPremiumsDonorLiability
              , NonOwnedPremiumsDonorLiabilityExperienceRate
              , NonOwnedPremiumsMedical
              , NonOwnedPremiumsUninsured
              , NonOwnedPremiumsUnderinsured
              , NonOwnedPremiumsMinimumVolunteerLiabilityApplies
              , NonOwnedPremiumsMinumumDonorLiabilityApplies
              , NonOwnedPremiumsTotal
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_nonownedauto


INSERT  NetRateQuotes.Reporting.[personalinjury]
        ( PersonalInjuryLayUp
        , PersonalInjuryModifier
        , PersonalInjuryTotal
        , PersonalInjuryLossCost
        , PersonalInjuryLCM
        , PersonalInjuryDeductibleFactor
        , PersonalInjuryZoneFactor
        , PersonalInjuryClassFactor
        , PersonalInjuryZoneMod
        , PersonalInjuryWorkLoss
        , PersonalInjuryFactor
        , PersonalInjuryAuxRunningLamps
        , PersonalInjuryMedExpElim
        , PersonalInjuryFleet
        , Worksheet_Id
        , Quote_ID
        )
        SELECT DISTINCT  PersonalInjuryLayUp
              , PersonalInjuryModifier
              , PersonalInjuryTotal
              , PersonalInjuryLossCost
              , PersonalInjuryLCM
              , PersonalInjuryDeductibleFactor
              , PersonalInjuryZoneFactor
              , PersonalInjuryClassFactor
              , PersonalInjuryZoneMod
              , PersonalInjuryWorkLoss
              , PersonalInjuryFactor
              , PersonalInjuryAuxRunningLamps
              , PersonalInjuryMedExpElim
              , PersonalInjuryFleet
              , Worksheet_Id
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_personalinjury


INSERT  NetRateQuotes.Reporting.[policytotals]
        ( UnitNumber
        , Company
        , CompanyCode
        , CompositePremium
        , OriginalPremium
        , ExposureAmount
        , ExposureBasis
        , RatePer
        , TotalPremium
        , SurchargePremium
        , TerrorismPremium
        , TotalwoSurchargePremium
        , ExcessLiabilityMinimumApplies
        , PolicyTotalsTaxesEndorse
        , PolicyTotalsTargetModifier
        , PolicyTotalsEndorsementPremium
        , PolicyTotalsTerrorismEndorse
        , PolicyTotalsVenturePolicyPremium
        , PolicyTotalsVentureTRIAPremium
        , PolicyTotalsVentureFinalPremium
        , PolicyTotals_Id
        , Quote_Id
        )
        SELECT DISTINCT  UnitNumber
              , Company
              , CompanyCode
              , CompositePremium
              , OriginalPremium
              , ExposureAmount
              , ExposureBasis
              , RatePer
              , TotalPremium
              , SurchargePremium
              , TerrorismPremium
              , TotalwoSurchargePremium
              , ExcessLiabilityMinimumApplies
              , PolicyTotalsTaxesEndorse
              , PolicyTotalsTargetModifier
              , PolicyTotalsEndorsementPremium
              , PolicyTotalsTerrorismEndorse
              , PolicyTotalsVenturePolicyPremium
              , PolicyTotalsVentureTRIAPremium
              , PolicyTotalsVentureFinalPremium
              , PolicyTotals_Id
              , Quote_Id
        FROM    NetRateQuotes.Stage.vw_policytotals 
 


INSERT  NetRateQuotes.Reporting.policytotals_attributes
        ( TypeofRisk
        , LiabApplied
        , PDApplied
        , AnnualBasicLimits
        , IncludableLosses
        , Detrend1
        , Detrend2
        , Detrend3
        , AnnualBasicTotal1
        , AnnualBasicTotal2
        , AnnualBasicTotal3
        , AnnualBasicTotal
        , EER
        , LDFMonths1
        , LDFMonths2
        , LDFMonths3
        , LDF1
        , LDF2
        , LDF3
        , AdjustedTotal1
        , AdjustedTotal2
        , AdjustedTotal3
        , AdjustedTotal
        , TotalIncludable
        , Credibility
        , MSLValue
        , AER
        , CreditDebit
        , PDIndemnity
        , PDAnnualLossCost
        , PDHistoryYears
        , PDDetrend1
        , PDDetrend2
        , PDDetrend3
        , PDTotal1
        , PDTotal2
        , PDTotal3
        , PDTotal
        , PDCredibility
        , PDEER
        , PDMSLValue
        , PDAER
        , PDCreditDebit
        , TotalLiability
        , CompanyFactor
        , TotalPD
        , PDCompanyFactor
        , PolicyTotals_ID
        , Quote_Id
        )
        SELECT DISTINCT  TypeofRisk
              , LiabApplied
              , PDApplied
              , AnnualBasicLimits
              , IncludableLosses
              , Detrend1
              , Detrend2
              , Detrend3
              , AnnualBasicTotal1
              , AnnualBasicTotal2
              , AnnualBasicTotal3
              , AnnualBasicTotal
              , EER
              , LDFMonths1
              , LDFMonths2
              , LDFMonths3
              , LDF1
              , LDF2
              , LDF3
              , AdjustedTotal1
              , AdjustedTotal2
              , AdjustedTotal3
              , AdjustedTotal
              , TotalIncludable
              , Credibility
              , MSLValue
              , AER
              , CASE CreditDebit WHEN 'INF' THEN NULL ELSE CreditDebit END
              , PDIndemnity
              , PDAnnualLossCost
              , PDHistoryYears
              , PDDetrend1
              , PDDetrend2
              , PDDetrend3
              , PDTotal1
              , PDTotal2
              , PDTotal3
              , PDTotal
              , PDCredibility
              , PDEER
              , PDMSLValue
              , PDAER
              , PDCreditDebit
              , TotalLiability
              , CompanyFactor
              , TotalPD
              , PDCompanyFactor
              , PolicyTotals_ID
              , Quote_Id
        FROM    NetRateQuotes.Stage.vw_policytotals_attributes



INSERT  NetRateQuotes.Reporting.quote
        ( Quote_ID
        , [Description]
        , EffectiveDate
        , OriginalEffectiveDate
        , RatingBasisDate
        , ExpirationDate
        , AnniversaryDate
        , BusAutoSurchargeMethod
        , TypeofBusiness
        , Company
        , AgencyUpdateCode
        , AgencyName
        , AgencyCode
        , LOBBA
        , QuoteIdentifier
        , TransactionStatus
        , LOBProperty
        , LOBLiability
        , LOBDealers
        , LOBGarage
        , CompanyCode
        , LOBService
        , LOBLiabHANO
        , ProgramCode
        , ProRataFactor
        , TermFactor
        , Package
        , ProgramName
        , LegalEntity
        , Terrorism
        , MaritimeTerrorism
        , LOBCrime
        , LiabRailRoad
        , LOBUmbrella
        , LOBBOP
        , LOBAutoServiceMS
        , LOBWC
        , LOBExcessLiability
        , LOBProfessionalLiability
        , LOBInlandMarine
        , SmallPumpers
        , CrimeFlagEmpTheft
        , TerrorismNoCharge
        , ProRateMinimum
        , ModifierCalculationMethod
        , FirstEffectiveDate
        , LastCalcEffectiveDate
        , BusinessAutoWarnings
        , DealerWarnings
        , ServiceWarnings
        , TerrorismChanged
        , SurplusTax
        , StampingFee
        , SCMASCTax
        , ISORecord
        , ISONumberRecords
        , ISOTotal
        , PolicyPremium
        , DatePrepared
        , SavedDate
        , ParentQuoteID
        , ModifierMemo
        , PolicyNumber
        , QuoteProducerName
        , QuoteTaxBasesFlag
        , QuoteShortRate
        , QuoteCalculatedDate
        , QuotePolicyFees
        , QuoteDirty
        , QuoteRenumberAutoProcessed
        , QuoteProducerCode
        , QuoteBindDate
        , QuoteBusinessCode
        , QuotePackagePropRatingPlan
        , QuotePackageLiabRatingPlan
        , QuotePropertySysBreakdownDeduct
        , QuoteAuditStatus
        , QuotePaymentPlan
        , QuoteProfitCenter
        , QuotePolicyModificationFactor
        , QuoteSubBroker
        , QuoteNatureOfBusiness
        , QuoteEndorsementNumber
        , QuoteAdditionalInterestNames
        , QuoteLiabilityLimits
        , QuoteLOBManualIM
        , QuoteInceptionEffectiveDate
        , Insured_Id
        , RowNum
        )
        SELECT DISTINCT  Quote_ID
              , [Description]
              , EffectiveDate
              , OriginalEffectiveDate
              , RatingBasisDate
              , ExpirationDate
              , AnniversaryDate
              , BusAutoSurchargeMethod
              , TypeofBusiness
              , Company
              , AgencyUpdateCode
              , AgencyName
              , AgencyCode
              , LOBBA
              , QuoteIdentifier
              , TransactionStatus
              , LOBProperty
              , LOBLiability
              , LOBDealers
              , LOBGarage
              , CompanyCode
              , LOBService
              , LOBLiabHANO
              , ProgramCode
              , ProRataFactor
              , TermFactor
              , Package
              , ProgramName
              , LegalEntity
              , Terrorism
              , MaritimeTerrorism
              , LOBCrime
              , LiabRailRoad
              , LOBUmbrella
              , LOBBOP
              , LOBAutoServiceMS
              , LOBWC
              , LOBExcessLiability
              , LOBProfessionalLiability
              , LOBInlandMarine
              , SmallPumpers
              , CrimeFlagEmpTheft
              , TerrorismNoCharge
              , ProRateMinimum
              , ModifierCalculationMethod
              , FirstEffectiveDate
              , LastCalcEffectiveDate
              , BusinessAutoWarnings
              , DealerWarnings
              , ServiceWarnings
              , TerrorismChanged
              , SurplusTax
              , StampingFee
              , SCMASCTax
              , ISORecord
              , ISONumberRecords
              , ISOTotal
              , PolicyPremium
              , DatePrepared
              , SavedDate
              , ParentQuoteID
              , ModifierMemo
              , PolicyNumber
              , QuoteProducerName
              , QuoteTaxBasesFlag
              , QuoteShortRate
              , QuoteCalculatedDate
              , QuotePolicyFees
              , QuoteDirty
              , QuoteRenumberAutoProcessed
              , QuoteProducerCode
              , QuoteBindDate
              , QuoteBusinessCode
              , QuotePackagePropRatingPlan
              , QuotePackageLiabRatingPlan
              , QuotePropertySysBreakdownDeduct
              , QuoteAuditStatus
              , QuotePaymentPlan
              , QuoteProfitCenter
              , QuotePolicyModificationFactor
              , QuoteSubBroker
              , QuoteNatureOfBusiness
              , QuoteEndorsementNumber
              , QuoteAdditionalInterestNames
              , QuoteLiabilityLimits
              , QuoteLOBManualIM
              , QuoteInceptionEffectiveDate
              , Insured_Id
              , ROW_NUMBER ( )  OVER (PARTITION BY policynumber order by Quote_ID desc) as RowNum
              
        FROM    NetRateQuotes.Stage.vw_quote 



INSERT  NetRateQuotes.Reporting.[scheduled]
        ( LiabTier
        , LiabIRPM
        , LiabExpense
        , LiabExperience
        , LiabComm
        , LiabMisc
        , LiabTotal
        , MedTotal
        , UMTotal
        , CargoMod
        , CompTier
        , CompIRPM
        , CompExpense
        , CompExperience
        , CompComm
        , CompMisc
        , CompTotal
        , CollisionTier
        , CollisionIRPM
        , CollExpense
        , CollisionExperience
        , CollisionComm
        , CollisionMisc
        , CollisionTotal
        , GarageLiabTotal
        , GarageCompTotal
        , GarageCollisionTotal
        , GarageLiabTier
        , GarageCompTier
        , GarageCollisionTier
        , ScheduledCalculated
        , ScheduledGarageLiabExperience
        , ScheduledGarageCompExperience
        , ScheduledGarageCollisionExperience
        , ScheduledGarageLiabIRPM
        , ScheduledGarageLiabExpense
        , ScheduledGarageLiabComm
        , ScheduledGarageLiabMisc
        , ScheduledGarageCompIRPM
        , ScheduledGarageCompExpense
        , ScheduledGarageCompComm
        , ScheduledGarageCompMisc
        , ScheduledGarageCollisionIRPM
        , ScheduledGarageCollExpense
        , ScheduledGarageCollisionComm
        , ScheduledGarageCollisionMisc
        , BusinessAuto_Id
        , Quote_ID
        )
        SELECT DISTINCT  LiabTier
              , LiabIRPM
              , LiabExpense
              , LiabExperience
              , LiabComm
              , LiabMisc
              , LiabTotal
              , MedTotal
              , UMTotal
              , CargoMod
              , CompTier
              , CompIRPM
              , CompExpense
              , CompExperience
              , CompComm
              , CompMisc
              , CompTotal
              , CollisionTier
              , CollisionIRPM
              , CollExpense
              , CollisionExperience
              , CollisionComm
              , CollisionMisc
              , CollisionTotal
              , GarageLiabTotal
              , GarageCompTotal
              , GarageCollisionTotal
              , GarageLiabTier
              , GarageCompTier
              , GarageCollisionTier
              , ScheduledCalculated
              , ScheduledGarageLiabExperience
              , ScheduledGarageCompExperience
              , ScheduledGarageCollisionExperience
              , ScheduledGarageLiabIRPM
              , ScheduledGarageLiabExpense
              , ScheduledGarageLiabComm
              , ScheduledGarageLiabMisc
              , ScheduledGarageCompIRPM
              , ScheduledGarageCompExpense
              , ScheduledGarageCompComm
              , ScheduledGarageCompMisc
              , ScheduledGarageCollisionIRPM
              , ScheduledGarageCollExpense
              , ScheduledGarageCollisionComm
              , ScheduledGarageCollisionMisc
              , BusinessAuto_Id
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_scheduled 


INSERT  NetRateQuotes.Reporting.[service]
        ( Service_ID
        , BusinessAuto_Id
        , TotalEndorse
        , PhysicalDamage
        , Liability
        , Quote_ID
        )
        SELECT DISTINCT  Service_ID
              , BusinessAuto_Id
              , TotalEndorse
              , PhysicalDamage
              , Liability
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_service 


INSERT  NetRateQuotes.Reporting.[taxbases]
        ( TaxBases_ID
        , LocationTotals_Id
        , CrimeTotalPremium
        , CrimeTerrorism
        , CrimeKYPremium
        , PropertyTotalPremium
        , PropertyTotalPremiumPlusIM
        , PropertyTerrorismIM
        , PropertyEquipmentBreakdown
        , PropertyGroupIPremium
        , PropertyMNCityPremium
        , PropertyMNCityTerrorism
        , PropertyTerrorism
        , PropertyKYPremium
        , LiabilityLayUp
        , LiabilityExperienceRate
        , LiabilityILFOverride
        , LiabilityDedictobleOverride
        , LiabilityFleetOverride
        , LiabilityAccidentPrevOverride
        , LiabilityLossCost
        , LiabilityPIPFactor
        , LiabilityRate
        , LiabilityILF
        , LiabilityILFPremium
        , LiabilityDeductible
        , LiabilityDeductiblePremium
        , LiabilityBasePremium
        , LiabilityAccidentPrev
        , LiabilityFleet
        , LiabilityAuxRunningLamps
        , LiabilityClassFactor
        , LiabilityModifier
        , LiabilityLCM
        , LiabilityOwnerofHiredAuto
        , LiabilityLeasedVehicle
        , LiabilityExcessDed
        , LiabilityPremiumReduction
        , LiabilityWorksheetId
        , LiabilityKYPremium
        , LiabilityTerrorism
        , LiabilityTotalPremium
        , InLandMarineKYPremium
        , InLandMarineTotalPremium
        , InLandMaringTerrorism
        , InlandMarineMinimum
        , InlandMarineEndorsePremium
        , LiabilityNumberOfAutos
        , LiabilityParatransitFactor
        , LiabilityMCCALossCost
        , CrimeEndorsePremium
        , Quote_ID
        )
        SELECT DISTINCT  TaxBases_ID
              , LocationTotals_Id
              , CrimeTotalPremium
              , CrimeTerrorism
              , CrimeKYPremium
              , PropertyTotalPremium
              , PropertyTotalPremiumPlusIM
              , PropertyTerrorismIM
              , PropertyEquipmentBreakdown
              , PropertyGroupIPremium
              , PropertyMNCityPremium
              , PropertyMNCityTerrorism
              , PropertyTerrorism
              , PropertyKYPremium
              , LiabilityLayUp
              , LiabilityExperienceRate
              , LiabilityILFOverride
              , LiabilityDedictobleOverride
              , LiabilityFleetOverride
              , LiabilityAccidentPrevOverride
              , LiabilityLossCost
              , LiabilityPIPFactor
              , LiabilityRate
              , LiabilityILF
              , LiabilityILFPremium
              , LiabilityDeductible
              , LiabilityDeductiblePremium
              , LiabilityBasePremium
              , LiabilityAccidentPrev
              , LiabilityFleet
              , LiabilityAuxRunningLamps
              , LiabilityClassFactor
              , LiabilityModifier
              , LiabilityLCM
              , LiabilityOwnerofHiredAuto
              , LiabilityLeasedVehicle
              , LiabilityExcessDed
              , LiabilityPremiumReduction
              , LiabilityWorksheetId
              , LiabilityKYPremium
              , LiabilityTerrorism
              , LiabilityTotalPremium
              , InLandMarineKYPremium
              , InLandMarineTotalPremium
              , InLandMaringTerrorism
              , InlandMarineMinimum
              , InlandMarineEndorsePremium
              , LiabilityNumberOfAutos
              , LiabilityParatransitFactor
              , LiabilityMCCALossCost
              , CrimeEndorsePremium
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_taxbases


INSERT  NetRateQuotes.Reporting.towing
        ( LossCost
        , LCM
        , Worksheet_Id
        , Quote_ID
        )
        SELECT DISTINCT  LossCost
              , LCM
              , Worksheet_Id
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_towing


INSERT  NetRateQuotes.Reporting.TrailerInterchange
        ( Common_Id
        , Quote_ID
        , InsuredDoesNotKeepRecs
        , Radius
        , GaragedZone
        , FarthestZone
        , MetroZones
        , LimitOfLiability
        , OtherThanCollision
        , CollisionDeductible
        , CoverageDays
        , Trailers
        , OTCDeductible
        , Total
        , TotalEndorse
        )
        SELECT DISTINCT  Common_Id
              , Quote_ID
              , InsuredDoesNotKeepRecs
              , Radius
              , GaragedZone
              , FarthestZone
              , MetroZones
              , LimitOfLiability
              , OtherThanCollision
              , CollisionDeductible
              , CoverageDays
              , Trailers
              , OTCDeductible
              , Total
              , TotalEndorse
        FROM    NetRateQuotes.Stage.vw_TrailerInterchange
 


INSERT  NetRateQuotes.Reporting.[vehicle]
        ( [current]
        , UnitNumber
        , VehicleUnitNumber
        , [Transaction]
        , TransactionDate
        , PremiumBearingChange
        , VehicleType
        , ModelYear
        , Make
        , Model
        , RegState
        , CostNew
        , AgeGroup
        , StatedAmount
        , Suspended
        , OTCOnly
        , PhysOnly
        , ClassCode
        , UsedinDumping
        , UsedinLogging
        , [Use]
        , Operator
        , YearsLicensed
        , PrincipalOperator
        , AccidentPrevention
        , BusinessUse
        , WeightClass
        , LiabIncludedInGL
        , OperatingRadius
        , AuxRunningLamps
        , NonEmergency
        , BobtailOperations
        , Unhooked
        , HousedOrParked
        , VehicleTypeDesc
        , FullClassCode
        , SubjectToNoFault
        , PickupPanelTruck
        , FarmingRanching
        , BusinessPurpose
        , TowTruck
        , LiabilityCalcMethod
        , PhysicalCostBasis
        , PhysicalAgeBasis
        , BasicPIPClassApplication
        , AddlPIPClassApplication
        , BasicPIPFleetApplication
        , PPIFleetApplication
        , ActualAge
        , Secondary
        , Seating
        , FurnishedForRegularUse
        , Vehicle_ID
        , BusinessAuto_Id
        , ACV
        , BAAddlInterests
        , Calculated
        , CoalHauler
        , CollisionOnly
        , CompAndCollision
        , CompositeNumberOf
        , DefensiveDrivingCourse
        , EndorsementNumber
        , FarthestZone
        , GaragedZone
        , GrainHauler
        , LuxuryNonStretched
        , MilestoWork
        , Notes
        , OneTwoUnitDump
        , Paratransit
        , PlateNumber
        , RadiusMiles
        , RegularUseClass
        , StatedAmountValue
        , StretchOver120Inches
        , TractorTowingUnit
        , TrailerAttached
        , Under26k
        , VIN
        , Quote_ID
        , Rownum
        )
        SELECT DISTINCT  [current]
              , UnitNumber
              , VehicleUnitNumber
              , [Transaction]
              , TransactionDate
              , PremiumBearingChange
              , VehicleType
              , ModelYear
              , Make
              , Model
              , RegState
              , CostNew
              , AgeGroup
              , StatedAmount
              , Suspended
              , OTCOnly
              , PhysOnly
              , ClassCode
              , CASE UsedinDumping WHEN '---' THEN 0 WHEN 'yes' THEN 1 ELSE UsedinDumping END
              , UsedinLogging
              , [Use]
              , Operator
              , YearsLicensed
              , PrincipalOperator
              , AccidentPrevention
              , BusinessUse
              , WeightClass
              , LiabIncludedInGL
              , OperatingRadius
              , AuxRunningLamps
              , NonEmergency
              , CASE BobtailOperations WHEN '---' THEN 0 WHEN 'yes' THEN 1 ELSE BobtailOperations END
              , Unhooked
              , HousedOrParked
              , VehicleTypeDesc
              , FullClassCode
              , SubjectToNoFault
              , PickupPanelTruck
              , FarmingRanching
              , BusinessPurpose
              , TowTruck
              , LiabilityCalcMethod
              , PhysicalCostBasis
              , PhysicalAgeBasis
              , BasicPIPClassApplication
              , AddlPIPClassApplication
              , BasicPIPFleetApplication
              , PPIFleetApplication
              , ActualAge
              , Secondary
              , Seating
              , FurnishedForRegularUse
              , Vehicle_ID
              , BusinessAuto_Id
              , ACV
              , BAAddlInterests
              , Calculated
              , CoalHauler
              , CollisionOnly
              , CompAndCollision
              , CompositeNumberOf
              , DefensiveDrivingCourse
              , EndorsementNumber
              , FarthestZone
              , GaragedZone
              , GrainHauler
              , LuxuryNonStretched
              , MilestoWork
              , Notes
              , OneTwoUnitDump
              , Paratransit
              , PlateNumber
              , RadiusMiles
              , RegularUseClass
              , StatedAmountValue
              , StretchOver120Inches
              , TractorTowingUnit
              , TrailerAttached
              , Under26k
              , VIN
              , Quote_ID
              , ROW_NUMBER ( )  OVER (PARTITION BY VIN order by Quote_ID desc) as RowNum
        FROM    NetRateQuotes.Stage.vw_vehicle



INSERT  NetRateQuotes.Reporting.[vehicleclassification]
        ( DualControls
        , PrimaryLiabFactor
        , PrimaryPhysFactor
        , PrimaryOTCFactor
        , PrimaryCollFactor
        , IsZoneRated
        , IsPublicVehicle
        , SecondaryClassCode
        , SecondaryLiabFactor
        , SecondaryPhysFactor
        , CombinedLiabFactor
        , CombinedPhysFactor
        , CombinedOTCFactor
        , CombinedCollFactor
        , VehicleClassificationBobtailClass
        , Vehicle_Id
        , Quote_ID
        )
        SELECT DISTINCT  DualControls
              , PrimaryLiabFactor
              , PrimaryPhysFactor
              , PrimaryOTCFactor
              , PrimaryCollFactor
              , IsZoneRated
              , IsPublicVehicle
              , SecondaryClassCode
              , SecondaryLiabFactor
              , SecondaryPhysFactor
              , CombinedLiabFactor
              , CombinedPhysFactor
              , CombinedOTCFactor
              , CombinedCollFactor
              , VehicleClassificationBobtailClass
              , Vehicle_Id
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_vehicleclassification


INSERT  NetRateQuotes.Reporting.[vehiclecoverages]
        ( SpecialLiability
        , EmployeeOperated
        , OwnerOperated
        , CoveredByWorkComp
        , Interstate
        , UninsuredStacked
        , ConversionCvg
        , Uninsured
        , UninsuredPD
        , Medical
        , UnderinsuredStacked
        , PersonalInjury
        , VehicleBroadenedPIP
        , NamedInsuredOnly
        , WorkLoss
        , AccidentalDeathBen
        , IncomeBenefits
        , FuneralBenefits
        , MedicalBenefits
        , ExtendedPIP
        , SpecifiedCause
        , Comprehensive
        , Collision
        , CollisionWaiver
        , TypeOfCollision
        , AudioIncluded
        , Rental
        , Tapes
        , OwnerOfHiredAuto
        , LeasedVehicle
        , LayUp
        , Towing
        , FullGlass
        , UninsuredInterpolicy
        , MedicalExpOnly
        , WithTortLimitation
        , MedicalExpAsSecondary
        , ExtendedAddlPIP
        , PIPClassOverride
        , VehicleCoveragesUninsuredDeductible
        , VehicleCoveragesUninsuredAtFaultLiab
        , VehicleCoveragesUnderinsured
        , VehicleCoveragesAdditionalPIP
        , VehicleCoveragesPIPDeductible
        , VehicleCoveragesUninsuredBIPD
        , VehicleCoveragesUnderinsuredBIPD
        , VehicleCoveragesUMSymbols
        , VehicleCoveragesMedSymbols
        , VehicleCoveragesNoFaultSymbols
        , VehicleCoveragesCompSymbols
        , VehicleCoveragesCollSymbols
        , VehicleCoveragesCycleMedical
        , VehicleCoveragesCollisionDumpingUpset
        , VehicleCoveragesAudio
        , VehicleCoveragesRentalDays
        , VehicleCoveragesRentalLimit
        , VehicleCoveragesVolunteerFirefighters
        , VehicleCoveragesUMIncluded
        , VehicleCoveragesAntiTheft
        , VehicleCoveragesExtendedMedBenefits
        , VehicleCoveragesEPIPSplit1
        , VehicleCoveragesEPIPSplit2
        , VehicleCoveragesEPIPSplit3
        , VehicleCoveragesGuestPIP
        , VehicleCoveragesDeathBenefits
        , VehicleCoveragesEconLoss
        , VehicleCoveragesMedExpElim
        , VehicleCoveragesSupplementalSpouse
        , VehicleCoveragesOwnerDriver
        , VehicleCoveragesBlackCar
        , VehicleCoveragesSafetyFeatureCode
        , VehicleCoveragesCombinedCompCollision
        , VehicleCoveragesCompFlood
        , VehicleCoveragesCompHail
        , VehicleCoveragesCompTheft
        , VehicleCoveragesTowingLimit
        , VehicleCoveragesPDLiabBuyback
        , VehicleCoveragesStatedAmountRate
        , VehicleCoveragesComprehensiveSARate
        , VehicleCoveragesCollisionSARate
        , Vehicle_Id
        , Quote_ID
        )
        SELECT DISTINCT  SpecialLiability
              , EmployeeOperated
              , OwnerOperated
              , CoveredByWorkComp
              , Interstate
              , UninsuredStacked
              , ConversionCvg
              , Uninsured
              , UninsuredPD
              , Medical
              , UnderinsuredStacked
              , PersonalInjury
              , VehicleBroadenedPIP
              , NamedInsuredOnly
              , WorkLoss
              , AccidentalDeathBen
              , IncomeBenefits
              , FuneralBenefits
              , MedicalBenefits
              , ExtendedPIP
              , SpecifiedCause
              , Comprehensive
              , Collision
              , CollisionWaiver
              , TypeOfCollision
              , AudioIncluded
              , Rental
              , Tapes
              , OwnerOfHiredAuto
              , LeasedVehicle
              , LayUp
              , Towing
              , FullGlass
              , UninsuredInterpolicy
              , MedicalExpOnly
              , WithTortLimitation
              , MedicalExpAsSecondary
              , ExtendedAddlPIP
              , PIPClassOverride
              , VehicleCoveragesUninsuredDeductible
              , VehicleCoveragesUninsuredAtFaultLiab
              , VehicleCoveragesUnderinsured
              , VehicleCoveragesAdditionalPIP
              , VehicleCoveragesPIPDeductible
              , VehicleCoveragesUninsuredBIPD
              , VehicleCoveragesUnderinsuredBIPD
              , VehicleCoveragesUMSymbols
              , VehicleCoveragesMedSymbols
              , VehicleCoveragesNoFaultSymbols
              , VehicleCoveragesCompSymbols
              , VehicleCoveragesCollSymbols
              , VehicleCoveragesCycleMedical
              , VehicleCoveragesCollisionDumpingUpset
              , VehicleCoveragesAudio
              , VehicleCoveragesRentalDays
              , VehicleCoveragesRentalLimit
              , VehicleCoveragesVolunteerFirefighters
              , VehicleCoveragesUMIncluded
              , VehicleCoveragesAntiTheft
              , VehicleCoveragesExtendedMedBenefits
              , VehicleCoveragesEPIPSplit1
              , VehicleCoveragesEPIPSplit2
              , VehicleCoveragesEPIPSplit3
              , VehicleCoveragesGuestPIP
              , VehicleCoveragesDeathBenefits
              , VehicleCoveragesEconLoss
              , VehicleCoveragesMedExpElim
              , VehicleCoveragesSupplementalSpouse
              , VehicleCoveragesOwnerDriver
              , VehicleCoveragesBlackCar
              , VehicleCoveragesSafetyFeatureCode
              , VehicleCoveragesCombinedCompCollision
              , VehicleCoveragesCompFlood
              , VehicleCoveragesCompHail
              , VehicleCoveragesCompTheft
              , VehicleCoveragesTowingLimit
              , VehicleCoveragesPDLiabBuyback
              , VehicleCoveragesStatedAmountRate
              , VehicleCoveragesComprehensiveSARate
              , VehicleCoveragesCollisionSARate
              , Vehicle_Id
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_vehiclecoverages


INSERT  NetRateQuotes.Reporting.[vehiclepolicylimits]
        ( Fleet
        , Liability
        , LiabilityDeductible
        , LiabilityDedPDOnly
        , ExcludeVehLiability
        , WaivePIPBenefits
        , OldFleet
        , VehiclePolicyLimitsBodilyInjuryPerPerson
        , VehiclePolicyLimitsPropertyDamage
        , VehiclePolicyLimitsRiskQuality
        , BusinessAuto_Id
        , Quote_ID
        )
        SELECT DISTINCT  Fleet
              , Liability
              , LiabilityDeductible
              , LiabilityDedPDOnly
              , ExcludeVehLiability
              , WaivePIPBenefits
              , OldFleet
              , VehiclePolicyLimitsBodilyInjuryPerPerson
              , VehiclePolicyLimitsPropertyDamage
              , VehiclePolicyLimitsRiskQuality
              , BusinessAuto_Id
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_vehiclepolicylimits


INSERT  NetRateQuotes.Reporting.[vehiclepremiums]
        ( Liability
        , Medical
        , Uninsured
        , Comprehensive
        , Collision
        , Total
        , ClassRelativity
        , SupplementalSpouse
        , VehiclePremiumsPersonalInjury
        , VehiclePremiumsLiabilityEndorse
        , VehiclePremiumsSupplementalSpouseEndorse
        , VehiclePremiumsUninsuredEndorse
        , VehiclePremiumsMedicalEndorse
        , VehiclePremiumsPersonalInjuryEndorse
        , VehiclePremiumsTowing
        , VehiclePremiumsComprehensiveEndorse
        , VehiclePremiumsTowingEndorse
        , VehiclePremiumsTapes
        , VehiclePremiumsTapesEndorse
        , VehiclePremiumsCollisionWaiver
        , VehiclePremiumsCollisionEndorse
        , VehiclePremiumsCollisionWaiverEndorse
        , VehiclePremiumsRental
        , VehiclePremiumsRentalEndorse
        , VehiclePremiumsAudio
        , VehiclePremiumsAudioEndorse
        , VehiclePremiumsUnderinsured
        , VehiclePremiumsPPI
        , VehiclePremiumsMCCA
        , VehiclePremiumsUnderinsuredEndorse
        , VehiclePremiumsUninsuredPD
        , VehiclePremiumsUninsuredPDEndorse
        , VehiclePremiums_ID
        , Vehicle_Id
        , Quote_ID
        )
        SELECT DISTINCT  Liability
              , Medical
              , Uninsured
              , Comprehensive
              , Collision
              , Total
              , ClassRelativity
              , SupplementalSpouse
              , VehiclePremiumsPersonalInjury
              , VehiclePremiumsLiabilityEndorse
              , VehiclePremiumsSupplementalSpouseEndorse
              , VehiclePremiumsUninsuredEndorse
              , VehiclePremiumsMedicalEndorse
              , VehiclePremiumsPersonalInjuryEndorse
              , VehiclePremiumsTowing
              , VehiclePremiumsComprehensiveEndorse
              , VehiclePremiumsTowingEndorse
              , VehiclePremiumsTapes
              , VehiclePremiumsTapesEndorse
              , VehiclePremiumsCollisionWaiver
              , VehiclePremiumsCollisionEndorse
              , VehiclePremiumsCollisionWaiverEndorse
              , VehiclePremiumsRental
              , VehiclePremiumsRentalEndorse
              , VehiclePremiumsAudio
              , VehiclePremiumsAudioEndorse
              , VehiclePremiumsUnderinsured
              , VehiclePremiumsPPI
              , VehiclePremiumsMCCA
              , VehiclePremiumsUnderinsuredEndorse
              , VehiclePremiumsUninsuredPD
              , VehiclePremiumsUninsuredPDEndorse
              , VehiclePremiums_ID
              , Vehicle_Id
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_vehiclepremiums 


INSERT  NetRateQuotes.Reporting.[vehicletotals]
        ( PIP
        , PhysicalDamage
        , LiabilityOnly
        , Medical
        , UM
        , UIM
        , Liability
        , OtherThanCollision
        , Collision
        , Other
        , BusinessAuto_Id
        , Quote_ID
        )
        SELECT DISTINCT  PIP
              , PhysicalDamage
              , LiabilityOnly
              , Medical
              , UM
              , UIM
              , Liability
              , OtherThanCollision
              , Collision
              , Other
              , BusinessAuto_Id
              , Quote_ID
        FROM    NetRateQuotes.Stage.vw_vehicletotals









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


