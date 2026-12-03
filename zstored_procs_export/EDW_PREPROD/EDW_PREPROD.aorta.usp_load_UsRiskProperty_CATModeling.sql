-- Database: EDW_PREPROD
-- Schema: aorta
-- Procedure: usp_load_UsRiskProperty_CATModeling

     
CREATE PROCEDURE aorta.usp_load_UsRiskProperty_CATModeling
AS

 /***************************************************************************************************
	**		Name:	aorta.usp_load_UsRiskProperty_CATModeling
	**		Desc:	This proc loads data into - [EDW_PREPROD].[aorta].[UsRiskProperty_CATModeling]
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		02/07/2020	Unknown				 Initial version
	**		03/17/2022	Sonal Pathak		 SD-181775 Creating a concatenated PolicyNumber for policies beginning with 5103, 
	**                                   		for more accurate grouping and aggregations
 
*************************************************************************************************************/

IF  OBJECT_ID('tempdb..#Program_Name') IS NOT NULL
DROP TABLE tempdb..#Program_Name

IF  OBJECT_ID('tempdb..#UsRiskProperty_SUM_MAX') IS NOT NULL
DROP TABLE tempdb..#UsRiskProperty_SUM_MAX

if exists (select * from sys.tables t inner join sys.schemas s on t.schema_id=s.schema_id  where s.name = 'aorta' and t.name = 'UsRiskProperty_CATModeling')
			begin
				TRUNCATE table [aorta].[UsRiskProperty_CATModeling]
			end
			

SELECT Pol_Block, Program_Name  INTO #Program_Name FROM (
SELECT '5021' AS Pol_Block , 'Habitational' as Program_Name UNION ALL
SELECT '5022' AS Pol_Block , 'Habitational' as Program_Name UNION ALL
SELECT '5023' AS Pol_Block , 'Hotels' as Program_Name UNION ALL
SELECT '5024' AS Pol_Block , 'Hotels' as Program_Name UNION ALL
SELECT '5040' AS Pol_Block , 'APA Health Prof Liab Programs' as Program_Name UNION ALL
SELECT '5050' AS Pol_Block , 'RT Contractors Liability Program (Hartan)' as Program_Name UNION ALL
SELECT '5051' AS Pol_Block , 'RT Contractors Liability Program (Hartan)' as Program_Name UNION ALL
SELECT '5052' AS Pol_Block , 'RT Contractors Liability Program (Hartan)' as Program_Name UNION ALL
SELECT '5053' AS Pol_Block , 'RT Contractors Liability Program (Hartan)' as Program_Name UNION ALL
SELECT '5054' AS Pol_Block , 'C&S Underwriters' as Program_Name UNION ALL
SELECT '5055' AS Pol_Block , 'C&S Underwriters' as Program_Name UNION ALL
SELECT '5056' AS Pol_Block , 'C&S Underwriters' as Program_Name UNION ALL
SELECT '5057' AS Pol_Block , 'C&S Underwriters' as Program_Name UNION ALL
SELECT '5058' AS Pol_Block , 'C&S Underwriters' as Program_Name UNION ALL
SELECT '5070' AS Pol_Block , 'Grocers' as Program_Name UNION ALL
SELECT '5071' AS Pol_Block , 'Grocers' as Program_Name UNION ALL
SELECT '5072' AS Pol_Block , 'Restaurants' as Program_Name UNION ALL
SELECT '5074' AS Pol_Block , 'Restaurants' as Program_Name UNION ALL
SELECT '5075' AS Pol_Block , 'Sports and Wellness' as Program_Name UNION ALL
SELECT '5076' AS Pol_Block , 'Sports and Wellness' as Program_Name UNION ALL
SELECT '5077' AS Pol_Block , 'Sports and Wellness' as Program_Name UNION ALL
SELECT '5078' AS Pol_Block , 'Sports and Wellness' as Program_Name UNION ALL
SELECT '5079' AS Pol_Block , 'Sports and Wellness' as Program_Name UNION ALL
SELECT '5080' AS Pol_Block , 'Restaurants' as Program_Name UNION ALL
SELECT '5081' AS Pol_Block , 'Grocers' as Program_Name UNION ALL
SELECT '5082' AS Pol_Block , 'GMI Auto Rental' as Program_Name UNION ALL
SELECT '5083' AS Pol_Block , 'GMI Auto Rental' as Program_Name UNION ALL
SELECT '5084' AS Pol_Block , 'GMI Auto Rental' as Program_Name UNION ALL
SELECT '5085' AS Pol_Block , 'GMI Auto Rental' as Program_Name UNION ALL
SELECT '5086' AS Pol_Block , 'GMI Auto Rental' as Program_Name UNION ALL
SELECT '5087' AS Pol_Block , 'GMI Business Auto' as Program_Name UNION ALL
SELECT '5088' AS Pol_Block , 'Addiction Treatment Program' as Program_Name UNION ALL
SELECT '5089' AS Pol_Block , 'Addiction Treatment Program' as Program_Name UNION ALL
SELECT '5090' AS Pol_Block , 'Addiction Treatment Program' as Program_Name UNION ALL
SELECT '5091' AS Pol_Block , 'Addiction Treatment Program' as Program_Name UNION ALL
SELECT '5092' AS Pol_Block , 'Addiction Treatment Program' as Program_Name UNION ALL
SELECT '5101' AS Pol_Block , 'APR MuniPak Program' as Program_Name UNION ALL
SELECT '5102' AS Pol_Block , 'APR MuniPak Program' as Program_Name UNION ALL
SELECT '5103' AS Pol_Block , 'JPIA' as Program_Name UNION ALL
SELECT '5105' AS Pol_Block , 'WaterPlus' as Program_Name UNION ALL
SELECT '5106' AS Pol_Block , 'WaterPlus' as Program_Name UNION ALL
SELECT '5107' AS Pol_Block , 'WaterPlus' as Program_Name UNION ALL
SELECT '5108' AS Pol_Block , 'APR-WaterPlus' as Program_Name UNION ALL
SELECT '5110' AS Pol_Block , 'APR - SIR' as Program_Name UNION ALL
SELECT '5111' AS Pol_Block , 'APR - SIR' as Program_Name UNION ALL
SELECT '5112' AS Pol_Block , 'APR - POOLS' as Program_Name UNION ALL
SELECT '5113' AS Pol_Block , 'APR - POOLS' as Program_Name UNION ALL
SELECT '5114' AS Pol_Block , 'APR - POOLS' as Program_Name UNION ALL
SELECT '5115' AS Pol_Block , 'WineryPlus' as Program_Name UNION ALL
SELECT '5116' AS Pol_Block , 'WineryPlus Program' as Program_Name UNION ALL
SELECT '5117' AS Pol_Block , 'WineryPlus Program' as Program_Name UNION ALL
SELECT '5118' AS Pol_Block , 'WineryPlus Program' as Program_Name UNION ALL
SELECT '5131' AS Pol_Block , 'WineryPlus Program' as Program_Name UNION ALL
SELECT '5119' AS Pol_Block , 'WineryPlus Program' as Program_Name UNION ALL
SELECT '5120' AS Pol_Block , 'Venture Country Club Program' as Program_Name UNION ALL
SELECT '5121' AS Pol_Block , 'Venture Country Club Program' as Program_Name UNION ALL
SELECT '5122' AS Pol_Block , 'Venture Country Club Program' as Program_Name UNION ALL
SELECT '5123' AS Pol_Block , 'Venture Country Club Program' as Program_Name UNION ALL
SELECT '5124' AS Pol_Block , 'WineRE' as Program_Name UNION ALL
SELECT '5125' AS Pol_Block , 'WineRE' as Program_Name UNION ALL
SELECT '5126' AS Pol_Block , 'BreweryPlus' as Program_Name UNION ALL
SELECT '5127' AS Pol_Block , 'BreweryPlus' as Program_Name UNION ALL
SELECT '5128' AS Pol_Block , 'WineRE' as Program_Name UNION ALL
SELECT '5129' AS Pol_Block , 'BreweryPlus' as Program_Name UNION ALL
SELECT '5130' AS Pol_Block , 'APR - SIR' as Program_Name UNION ALL
SELECT '5140' AS Pol_Block , 'APA Health Prof Liab Programs' as Program_Name UNION ALL
SELECT '5152' AS Pol_Block , 'Crump Contractor Pollution Program' as Program_Name UNION ALL
SELECT '5152' AS Pol_Block , 'Crump Contractor Pollution Program' as Program_Name UNION ALL
SELECT '5152' AS Pol_Block , 'Crump Contractor Pollution Program' as Program_Name UNION ALL
SELECT '5155' AS Pol_Block , 'APR - Public Risk Special Excess' as Program_Name UNION ALL
SELECT '5160' AS Pol_Block , 'Grocers' as Program_Name UNION ALL
SELECT '5161' AS Pol_Block , 'Restaurants' as Program_Name UNION ALL
SELECT '5200' AS Pol_Block , 'Mechanic Security Guard Liab Prog' as Program_Name UNION ALL
SELECT '5201' AS Pol_Block , 'Mechanic Security Guard Liab Prog' as Program_Name UNION ALL
SELECT '5202' AS Pol_Block , 'Mechanic Security Guard Liab Prog' as Program_Name UNION ALL
SELECT '5305' AS Pol_Block , 'WaterPlus' as Program_Name UNION ALL
SELECT '5306' AS Pol_Block , 'WaterPlus' as Program_Name UNION ALL
SELECT '5307' AS Pol_Block , 'WaterPlus' as Program_Name UNION ALL
SELECT '5400' AS Pol_Block , 'Vikco K2/DIC' as Program_Name UNION ALL
SELECT '5500' AS Pol_Block , 'APA Health Prof Liab Programs' as Program_Name UNION ALL
SELECT '5501' AS Pol_Block , 'APA Health Prof Liab Programs' as Program_Name UNION ALL
SELECT '5600' AS Pol_Block , 'APA Health Prof Liab Programs' as Program_Name UNION ALL
SELECT '5700' AS Pol_Block , 'APR MuniPlus' as Program_Name UNION ALL
SELECT '5800' AS Pol_Block , 'APR MuniPlus' as Program_Name UNION ALL
SELECT '5900' AS Pol_Block , 'APR MuniPlus' as Program_Name UNION ALL
SELECT '6100' AS Pol_Block , 'Vikco/DIC - Assumed Business' as Program_Name UNION ALL
SELECT '6200' AS Pol_Block , 'Vikco/DIC - Ceded Business' as Program_Name UNION ALL
SELECT '6202' AS Pol_Block , 'RT Contractors Liability Program (Hartan)' as Program_Name UNION ALL
SELECT '6203' AS Pol_Block , 'Auto Dealership' as Program_Name UNION ALL
SELECT '6300' AS Pol_Block , 'FirePlus' as Program_Name UNION ALL
SELECT '6400' AS Pol_Block , 'FirePlus' as Program_Name UNION ALL
SELECT '6500' AS Pol_Block , 'FirePlus' as Program_Name UNION ALL
SELECT '6601' AS Pol_Block , 'Venture Sportsman' as Program_Name UNION ALL
SELECT '6602' AS Pol_Block , 'Venture Sportsman' as Program_Name UNION ALL
SELECT '6603' AS Pol_Block , 'Venture Sportsman' as Program_Name  UNION ALL
SELECT '5515' AS Pol_Block , 'WineryPlus' as Program_Name 
)  Program_Name

SELECT 
CASE WHEN PolicyNumber LIKE '5103%' THEN policynumber + '-' + extrafield17 ELSE PolicyNumber END AS PolicyNumber,RiskId,RiskNumber,ISNULL(RiskDescription,'')RiskDescription,
SUM(ISNULL([PremiumTotal],0))  AS [PremiumTotal] ,
SUM(ISNULL([PremiumBuildingBGI],0))  AS [PremiumBuildingBGI] ,
SUM(ISNULL([PremiumBuildingBGIBlkt],0))  AS [PremiumBuildingBGIBlkt] ,
SUM(ISNULL([PremiumBuildingBGII],0))  AS [PremiumBuildingBGII] ,
SUM(ISNULL([PremiumBuildingBGIIBlkt],0))  AS [PremiumBuildingBGIIBlkt] ,
SUM(ISNULL([PremiumBuildingCOL],0))  AS [PremiumBuildingCOL] ,
SUM(ISNULL([PremiumBuildingCOLBlkt],0))  AS [PremiumBuildingCOLBlkt] ,
SUM(ISNULL([PremiumBuildingTotal],0))  AS [PremiumBuildingTotal] ,
SUM(ISNULL([PremiumBuildingOffPremiseBGI],0))  AS [PremiumBuildingOffPremiseBGI] ,
SUM(ISNULL([PremiumBuildingOffPremiseBGII],0))  AS [PremiumBuildingOffPremiseBGII] ,
SUM(ISNULL([PremiumBuildingOffPremiseCOL],0))  AS [PremiumBuildingOffPremiseCOL] ,
SUM(ISNULL([PremiumPersPropBGI],0))  AS [PremiumPersPropBGI] ,
SUM(ISNULL([PremiumPersPropBGIBlkt],0))  AS [PremiumPersPropBGIBlkt] ,
SUM(ISNULL([PremiumPersPropBGII],0))  AS [PremiumPersPropBGII] ,
SUM(ISNULL([PremiumPersPropBGIIBlkt],0))  AS [PremiumPersPropBGIIBlkt] ,
SUM(ISNULL([PremiumPersPropCOL],0))  AS [PremiumPersPropCOL] ,
SUM(ISNULL([PremiumPersPropCOLBlkt],0))  AS [PremiumPersPropCOLBlkt] ,
SUM(ISNULL([PremiumPersPropTheft],0))  AS [PremiumPersPropTheft] ,
SUM(ISNULL([PremiumPersPropTotal],0))  AS [PremiumPersPropTotal] ,
SUM(ISNULL([PremiumPersPropOffPremiseBGI],0))  AS [PremiumPersPropOffPremiseBGI] ,
SUM(ISNULL([PremiumPersPropOffPremiseBGII],0))  AS [PremiumPersPropOffPremiseBGII] ,
SUM(ISNULL([PremiumPersPropOffPremiseCOL],0))  AS [PremiumPersPropOffPremiseCOL] ,
SUM(ISNULL([PremiumBusIncBGI],0))  AS [PremiumBusIncBGI] ,
SUM(ISNULL([PremiumBusIncBGII],0))  AS [PremiumBusIncBGII] ,
SUM(ISNULL([PremiumBusIncCOL],0))  AS [PremiumBusIncCOL] ,
SUM(ISNULL([PremiumBusIncDependentBGI],0))  AS [PremiumBusIncDependentBGI] ,
SUM(ISNULL([PremiumBusIncDependentBGII],0))  AS [PremiumBusIncDependentBGII] ,
SUM(ISNULL([PremiumBusIncDependentCOL],0))  AS [PremiumBusIncDependentCOL] ,
SUM(ISNULL([PremiumExtraExpense],0))  AS [PremiumExtraExpense] ,
SUM(ISNULL([PremiumMineSubsidence],0))  AS [PremiumMineSubsidence] ,
SUM(ISNULL([PremiumEquipmentBreakdown],0))  AS [PremiumEquipmentBreakdown] ,
SUM(ISNULL([PremiumInlandMarine],0))  AS [PremiumInlandMarine] ,
SUM(ISNULL([PremiumFlood],0))  AS [PremiumFlood] ,
SUM(ISNULL([PremiumEQ],0))  AS [PremiumEQ] ,
SUM(ISNULL([PremiumTerrorism],0))  AS [PremiumTerrorism] ,
SUM(ISNULL([PremiumPeakSeason],0))  AS [PremiumPeakSeason] ,
SUM(ISNULL([PremiumSpoilage],0))  AS [PremiumSpoilage] ,
SUM(ISNULL([PremiumSewerBackup],0))  AS [PremiumSewerBackup] ,
SUM(ISNULL([PremiumPollutant],0))  AS [PremiumPollutant] ,
SUM(ISNULL([PremiumDebrisRemoval],0))  AS [PremiumDebrisRemoval] ,
SUM(ISNULL([PremiumOther],0))  AS [PremiumOther] ,
SUM(ISNULL([PremiumSprinklerLeakageEQ],0))  AS [PremiumSprinklerLeakageEQ] ,
MAX(TransactionId) AS TransactionId INTO #UsRiskProperty_SUM_MAX
FROM [aorta].[UsRiskProperty] 
WHERE [IsNewTemplate] = 1
GROUP BY CASE WHEN PolicyNumber LIKE '5103%' THEN policynumber + '-' + extrafield17 ELSE PolicyNumber END,
	RiskId,RiskNumber,ISNULL(RiskDescription,'')
	


INSERT INTO [EDW_PREPROD].[aorta].[UsRiskProperty_CATModeling]
( [PolicyNumber]
      ,[InsuredName]
      ,[PolicyEffectiveDate]
      ,[TransactionId]
      ,[RiskId]
      ,[RiskNumber]
      ,[RiskDescription]
      ,[AddressLine1]
      ,[AddressLine2]
      ,[AddressLine3]
      ,[City]
      ,[Subdivision]
      ,[PostalCode]
      ,[County]
      ,[Country]
      ,[Latitude]
      ,[Longitude]
      ,[StoryCount]
      ,[TerritoryCode]
      ,[TerritoryCodeEQ]
      ,[ModifierIRPM]
      ,[ModifierExpense]
      ,[ModifierCommission]
      ,[ModifierRenewal]
      ,[ModifierExperience]
      ,[ModifierOther]
      ,[RiskModificationFactor]
      ,[ModifierPackage]
      ,[ClassCode]
      ,[ClassCodeCrime]
      ,[SIC]
      ,[NAIC]
      ,[OccupancyCode]
      ,[ConstructionCode]
      ,[ProtectionClass]
      ,[BCEGS]
      ,[YearBuilt]
      ,[SquareFootage]
      ,[RoofAge]
      ,[RoofType]
      ,[GroupIISymbol]
      ,[ExclusionTheft]
      ,[ExclusionWindHail]
      ,[ExclusionSprinkler]
      ,[Sprinklered]
      ,[ExclusionVandalism]
      ,[ExclusionSinkhole]
      ,[PropertyEnhancement]
      ,[EquipmentBreakdown]
      ,[SpecialHazard]
      ,[ApplyFireCredit]
      ,[AgreedValue]
      ,[InflationGuard]
      ,[CoastalDistance]
      ,[LimitBuilding]
      ,[LimitPP]
      ,[LimitBIEE]
      ,[LimitContentsPP]
      ,[LimitOthersPP]
      ,[LimitInsuredPP]
      ,[LimitStockPP]
      ,[LimitFlood]
      ,[LimitEQ]
      ,[LimitSpoilage]
      ,[LimitDebrisRemoval]
      ,[LimitSewerBackup]
      ,[LimitPollutant]
      ,[LimitVolcanoErupEQ]
      ,[LimitSprinklerLeakageEQ]
      ,[Replacement]
      ,[Coinsurance]
      ,[Deductible]
      ,[DeductibleWindHail]
      ,[DeductibleTheft]
      ,[DeductibleFlood]
      ,[DeductibleEQ]
      ,[DeductibleWindMinimum]
      ,[DeductibleGlass]
      ,[Ordinance]
      ,[ValueReportingPeriod]
      ,[ValueSeasonalRisk]
      ,[ValueReportingPeriodPP]
      ,[ValueSeasonalRiskPP]
      ,[WindProtDevice]
      ,[BuildingAttendant]
      ,[LocalAlarm]
      ,[CentralStation]
      ,[AlarmType]
      ,[ExtraExpenseBI]
      ,[ExtraExpenseOnly]
      ,[TimePeriodBI]
      ,[WaitingPeriodBI]
      ,[MonthlyIndemnityBI]
      ,[ExtendedIndemnityBI]
      ,[OrdinaryPayrollBI]
      ,[ActualLossSustainedBI]
      ,[DependentFormBI]
      ,[UtilityWaterSupply]
      ,[UtilityCommunicationSupply]
      ,[UtilityPowerSupply]
      ,[UtilityPowerLines]
      ,[UtilityCommunicationLines]
      ,[EQCoverageType]
      ,[EQHazardCode]
      ,[EQConstructionType]
      ,[EQClassCode]
      ,[EQGradeCode]
      ,[MineSubsCoverageType]
      ,[BusinessTypeBI]
      ,[InspectionCompletedEB]
      ,[InspectionContactNameEB]
      ,[InspectionTelephoneNumberEB]
      ,[LimitWaterDamage]
      ,[AdditionalInterests]
      ,[BuildingBlanketOption]
      ,[BuildingCauseofLoss]
      ,[BlanketOptionPP]
      ,[PersPropCauseofLoss]
      ,[BlanketOptionBI]
      ,[ExtraField01]
      ,[ExtraField02]
      ,[ExtraField03]
      ,[ExtraField04]
      ,[ExtraField05]
      ,[ExtraField06]
      ,[ExtraField07]
      ,[ExtraField08]
      ,[ExtraField09]
      ,[ExtraField10]
      ,[ExtraField11]
      ,[ExtraField12]
      ,[ExtraField13]
      ,[ExtraField14]
      ,[ExtraField15]
      ,[ExtraField16]
      ,[ExtraField17]
      ,[ExtraField18]
      ,[ExtraField19]
      ,[ExtraField20]
      ,[ExtraField21]
      ,[ExtraField22]
      ,[ExtraField23]
      ,[ExtraField24]
      ,[ExtraField25]
      ,[ExtraField26]
      ,[ExtraField27]
      ,[ExtraField28]
      ,[ExtraField29]
      ,[ExtraField30]
      ,[ExtraField31]
      ,[ExtraField32]
      ,[ExtraField33]
      ,[ExtraField34]
      ,[ExtraField35]
      ,[ExtraField36]
      ,[ExtraField37]
      ,[ExtraField38]
      ,[ExtraField39]
      ,[ExtraField40]
      ,[ExtraField41]
      ,[ExtraField42]
      ,[ExtraField43]
      ,[ExtraField44]
      ,[ExtraField45]
      ,[ExtraField46]
      ,[ExtraField47]
      ,[ExtraField48]
      ,[ExtraField49]
      ,[ExtraField50]
      ,[FeedInternalId]
      ,[TotalTIV]
      ,[BuildingValue]
      ,[EquipmentBreakdownLimit]
      ,[FloodZone]
      ,[PolicyExpirationDate]
      ,[LossLimit]
      ,[RatingIdentificationCode]
      ,[ReportingPeriod]
      ,[Terrorism Coverage]
      ,[TransactionCode]
      ,[TransactionEffectiveDate]
      ,[TransactionReason]
      ,[WarningFlag]
      ,[WarningDesc]
      ,[IsNewTemplate]
      ,[UsRiskPropertyId]
      ,[PremiumFireLegal]
      ,[MinimumPremiumApplied]
      ,[PremiumTotal]
      ,[PremiumBuildingBGI]
      ,[PremiumBuildingBGIBlkt]
      ,[PremiumBuildingBGII]
      ,[PremiumBuildingBGIIBlkt]
      ,[PremiumBuildingCOL]
      ,[PremiumBuildingCOLBlkt]
      ,[PremiumBuildingTotal]
      ,[PremiumBuildingOffPremiseBGI]
      ,[PremiumBuildingOffPremiseBGII]
      ,[PremiumBuildingOffPremiseCOL]
      ,[PremiumPersPropBGI]
      ,[PremiumPersPropBGIBlkt]
      ,[PremiumPersPropBGII]
      ,[PremiumPersPropBGIIBlkt]
      ,[PremiumPersPropCOL]
      ,[PremiumPersPropCOLBlkt]
      ,[PremiumPersPropTheft]
      ,[PremiumPersPropTotal]
      ,[PremiumPersPropOffPremiseBGI]
      ,[PremiumPersPropOffPremiseBGII]
      ,[PremiumPersPropOffPremiseCOL]
      ,[PremiumBusIncBGI]
      ,[PremiumBusIncBGII]
      ,[PremiumBusIncCOL]
      ,[PremiumBusIncDependentBGI]
      ,[PremiumBusIncDependentBGII]
      ,[PremiumBusIncDependentCOL]
      ,[PremiumExtraExpense]
      ,[PremiumMineSubsidence]
      ,[PremiumEquipmentBreakdown]
      ,[PremiumInlandMarine]
      ,[PremiumFlood]
      ,[PremiumEQ]
      ,[PremiumTerrorism]
      ,[PremiumPeakSeason]
      ,[PremiumSpoilage]
      ,[PremiumSewerBackup]
      ,[PremiumPollutant]
      ,[PremiumDebrisRemoval]
      ,[PremiumOther]
      ,[PremiumSprinklerLeakageEQ]
      ,[Program_Name]
)
SELECT 
DISTINCT
	CASE WHEN BASE.PolicyNumber LIKE '5103%' THEN BASE.policynumber + '-' + BASE.extrafield17 ELSE BASE.PolicyNumber END AS [PolicyNumber] ,
    ISNULL([InsuredName] , '' ) AS [InsuredName] ,
	[PolicyEffectiveDate] ,
	BASE.[TransactionId] ,
	BASE.[RiskId] ,
	BASE.[RiskNumber] ,
	ISNULL(BASE.RiskDescription,'') [RiskDescription] ,
	ISNULL([AddressLine1] , '' ) AS [AddressLine1] ,
	ISNULL([AddressLine2] , '' ) AS [AddressLine2] ,
	ISNULL([AddressLine3] , '' ) AS [AddressLine3] ,
	ISNULL([City] , '' ) AS [City] ,
	ISNULL([Subdivision] , '' ) AS [Subdivision] ,
	ISNULL([PostalCode] , '' ) AS [PostalCode] ,
	ISNULL([County] , '' ) AS [County] ,
	ISNULL([Country] , '' ) AS [Country] ,
	ISNULL([Latitude] , 0 ) AS [Latitude] ,
	ISNULL([Longitude] , 0 ) AS [Longitude] ,
	ISNULL([StoryCount] , 0 ) AS [StoryCount] ,
	ISNULL([TerritoryCode] , '' ) AS [TerritoryCode] ,
	ISNULL([TerritoryCodeEQ] , '' ) AS [TerritoryCodeEQ] ,
	ISNULL([ModifierIRPM] , 0 ) AS [ModifierIRPM] ,
	ISNULL([ModifierExpense] , 0 ) AS [ModifierExpense] ,
	ISNULL([ModifierCommission] , 0 ) AS [ModifierCommission] ,
	ISNULL([ModifierRenewal] , 0 ) AS [ModifierRenewal] ,
	ISNULL([ModifierExperience] , 0 ) AS [ModifierExperience] ,
	ISNULL([ModifierOther] , 0 ) AS [ModifierOther] ,
	ISNULL([RiskModificationFactor] , 0 ) AS [RiskModificationFactor] ,
	ISNULL([ModifierPackage] , 0 ) AS [ModifierPackage] ,
	ISNULL([ClassCode] , 0 ) AS [ClassCode] ,
	ISNULL([ClassCodeCrime] , 0 ) AS [ClassCodeCrime] ,
	ISNULL([SIC] , 0 ) AS [SIC] ,
	ISNULL([NAIC] , 0 ) AS [NAIC] ,
	ISNULL([OccupancyCode] , '' ) AS [OccupancyCode] ,
	ISNULL([ConstructionCode] , '' ) AS [ConstructionCode] ,
	ISNULL([ProtectionClass] , '' ) AS [ProtectionClass] ,
	ISNULL([BCEGS] , 0 ) AS [BCEGS] ,
	ISNULL([YearBuilt] , 0 ) AS [YearBuilt] ,
	ISNULL([SquareFootage] , 0 ) AS [SquareFootage] ,
	ISNULL([RoofAge] , 0 ) AS [RoofAge] ,
	ISNULL([RoofType] , '' ) AS [RoofType] ,
	ISNULL([GroupIISymbol] , '' ) AS [GroupIISymbol] ,
	ISNULL([ExclusionTheft] , '' ) AS [ExclusionTheft] ,
	ISNULL([ExclusionWindHail] , '' ) AS [ExclusionWindHail] ,
	ISNULL([ExclusionSprinkler] , '' ) AS [ExclusionSprinkler] ,
	ISNULL([Sprinklered] , '' ) AS [Sprinklered] ,
	ISNULL([ExclusionVandalism] , '' ) AS [ExclusionVandalism] ,
	ISNULL([ExclusionSinkhole] , '' ) AS [ExclusionSinkhole] ,
	ISNULL([PropertyEnhancement] , '' ) AS [PropertyEnhancement] ,
	ISNULL([EquipmentBreakdown] , '' ) AS [EquipmentBreakdown] ,
	ISNULL([SpecialHazard] , '' ) AS [SpecialHazard] ,
	ISNULL([ApplyFireCredit] , '' ) AS [ApplyFireCredit] ,
	ISNULL([AgreedValue] , '' ) AS [AgreedValue] ,
	ISNULL([InflationGuard] , 0 ) AS [InflationGuard] ,
	ISNULL([CoastalDistance] , 0 ) AS [CoastalDistance] ,
	ISNULL([LimitBuilding] , 0 ) AS [LimitBuilding] ,
	ISNULL([LimitPP] , 0 ) AS [LimitPP] ,
	ISNULL([LimitBIEE] , 0 ) AS [LimitBIEE] ,
	ISNULL([LimitContentsPP] , 0 ) AS [LimitContentsPP] ,
	ISNULL([LimitOthersPP] , 0 ) AS [LimitOthersPP] ,
	ISNULL([LimitInsuredPP] , 0 ) AS [LimitInsuredPP] ,
	ISNULL([LimitStockPP] , 0 ) AS [LimitStockPP] ,
	ISNULL([LimitFlood] , 0 ) AS [LimitFlood] ,
	ISNULL([LimitEQ] , 0 ) AS [LimitEQ] ,
	ISNULL([LimitSpoilage] , 0 ) AS [LimitSpoilage] ,
	ISNULL([LimitDebrisRemoval] , 0 ) AS [LimitDebrisRemoval] ,
	ISNULL([LimitSewerBackup] , 0 ) AS [LimitSewerBackup] ,
	ISNULL([LimitPollutant] , 0 ) AS [LimitPollutant] ,
	ISNULL([LimitVolcanoErupEQ] , 0 ) AS [LimitVolcanoErupEQ] ,
	ISNULL([LimitSprinklerLeakageEQ] , 0 ) AS [LimitSprinklerLeakageEQ] ,
	ISNULL([Replacement] , '' ) AS [Replacement] ,
	ISNULL([Coinsurance] , 0 ) AS [Coinsurance] ,
	ISNULL([Deductible] , 0 ) AS [Deductible] ,
	ISNULL([DeductibleWindHail] , 0 ) AS [DeductibleWindHail] ,
	ISNULL([DeductibleTheft] , 0 ) AS [DeductibleTheft] ,
	ISNULL([DeductibleFlood] , 0 ) AS [DeductibleFlood] ,
	ISNULL([DeductibleEQ] , 0 ) AS [DeductibleEQ] ,
	ISNULL([DeductibleWindMinimum] , 0 ) AS [DeductibleWindMinimum] ,
	ISNULL([DeductibleGlass] , 0 ) AS [DeductibleGlass] ,
	ISNULL([Ordinance] , '' ) AS [Ordinance] ,
	ISNULL([ValueReportingPeriod] , '' ) AS [ValueReportingPeriod] ,
	ISNULL([ValueSeasonalRisk] , '' ) AS [ValueSeasonalRisk] ,
	ISNULL([ValueReportingPeriodPP] , '' ) AS [ValueReportingPeriodPP] ,
	ISNULL([ValueSeasonalRiskPP] , '' ) AS [ValueSeasonalRiskPP] ,
	ISNULL([WindProtDevice] , '' ) AS [WindProtDevice] ,
	ISNULL([BuildingAttendant] , '' ) AS [BuildingAttendant] ,
	ISNULL([LocalAlarm] , '' ) AS [LocalAlarm] ,
	ISNULL([CentralStation] , '' ) AS [CentralStation] ,
	ISNULL([AlarmType] , '' ) AS [AlarmType] ,
	ISNULL([ExtraExpenseBI] , '' ) AS [ExtraExpenseBI] ,
	ISNULL([ExtraExpenseOnly] , '' ) AS [ExtraExpenseOnly] ,
	ISNULL([TimePeriodBI] , 0 ) AS [TimePeriodBI] ,
	ISNULL([WaitingPeriodBI] , 0 ) AS [WaitingPeriodBI] ,
	ISNULL([MonthlyIndemnityBI] , 0 ) AS [MonthlyIndemnityBI] ,
	ISNULL([ExtendedIndemnityBI] , 0 ) AS [ExtendedIndemnityBI] ,
	ISNULL([OrdinaryPayrollBI] , '' ) AS [OrdinaryPayrollBI] ,
	ISNULL([ActualLossSustainedBI] , '' ) AS [ActualLossSustainedBI] ,
	ISNULL([DependentFormBI] , '' ) AS [DependentFormBI] ,
	ISNULL([UtilityWaterSupply] , '' ) AS [UtilityWaterSupply] ,
	ISNULL([UtilityCommunicationSupply] , '' ) AS [UtilityCommunicationSupply] ,
	ISNULL([UtilityPowerSupply] , '' ) AS [UtilityPowerSupply] ,
	ISNULL([UtilityPowerLines] , '' ) AS [UtilityPowerLines] ,
	ISNULL([UtilityCommunicationLines] , '' ) AS [UtilityCommunicationLines] ,
	ISNULL([EQCoverageType] , '' ) AS [EQCoverageType] ,
	ISNULL([EQHazardCode] , 0 ) AS [EQHazardCode] ,
	ISNULL([EQConstructionType] , '' ) AS [EQConstructionType] ,
	ISNULL([EQClassCode] , '' ) AS [EQClassCode] ,
	ISNULL([EQGradeCode] , 0 ) AS [EQGradeCode] ,
	ISNULL([MineSubsCoverageType] , '' ) AS [MineSubsCoverageType] ,
	ISNULL([BusinessTypeBI] , '' ) AS [BusinessTypeBI] ,
	ISNULL([InspectionCompletedEB] , '' ) AS [InspectionCompletedEB] ,
	ISNULL([InspectionContactNameEB] , '' ) AS [InspectionContactNameEB] ,
	ISNULL([InspectionTelephoneNumberEB] , '' ) AS [InspectionTelephoneNumberEB] ,
	ISNULL([LimitWaterDamage] , 0 ) AS [LimitWaterDamage] ,
	ISNULL([AdditionalInterests] , '' ) AS [AdditionalInterests] ,
	ISNULL([BuildingBlanketOption] , '' ) AS [BuildingBlanketOption] ,
	ISNULL([BuildingCauseofLoss] , '' ) AS [BuildingCauseofLoss] ,
	ISNULL([BlanketOptionPP] , '' ) AS [BlanketOptionPP] ,
	ISNULL([PersPropCauseofLoss] , '' ) AS [PersPropCauseofLoss] ,
	ISNULL([BlanketOptionBI] , '' ) AS [BlanketOptionBI] ,
	ISNULL([ExtraField01] , '' ) AS [ExtraField01] ,
	ISNULL([ExtraField02] , '' ) AS [ExtraField02] ,
	ISNULL([ExtraField03] , '' ) AS [ExtraField03] ,
	ISNULL([ExtraField04] , '' ) AS [ExtraField04] ,
	ISNULL([ExtraField05] , '' ) AS [ExtraField05] ,
	ISNULL([ExtraField06] , '' ) AS [ExtraField06] ,
	ISNULL([ExtraField07] , '' ) AS [ExtraField07] ,
	ISNULL([ExtraField08] , '' ) AS [ExtraField08] ,
	ISNULL([ExtraField09] , '' ) AS [ExtraField09] ,
	ISNULL([ExtraField10] , '' ) AS [ExtraField10] ,
	ISNULL([ExtraField11] , '' ) AS [ExtraField11] ,
	ISNULL([ExtraField12] , '' ) AS [ExtraField12] ,
	ISNULL([ExtraField13] , '' ) AS [ExtraField13] ,
	ISNULL([ExtraField14] , '' ) AS [ExtraField14] ,
	ISNULL([ExtraField15] , '' ) AS [ExtraField15] ,
	ISNULL([ExtraField16] , '' ) AS [ExtraField16] ,
	ISNULL([ExtraField17] , '' ) AS [ExtraField17] ,
	ISNULL([ExtraField18] , '' ) AS [ExtraField18] ,
	ISNULL([ExtraField19] , '' ) AS [ExtraField19] ,
	ISNULL([ExtraField20] , '' ) AS [ExtraField20] ,
	ISNULL([ExtraField21] , '' ) AS [ExtraField21] ,
	ISNULL([ExtraField22] , '' ) AS [ExtraField22] ,
	ISNULL([ExtraField23] , '' ) AS [ExtraField23] ,
	ISNULL([ExtraField24] , '' ) AS [ExtraField24] ,
	ISNULL([ExtraField25] , '' ) AS [ExtraField25] ,
	ISNULL([ExtraField26] , '' ) AS [ExtraField26] ,
	ISNULL([ExtraField27] , '' ) AS [ExtraField27] ,
	ISNULL([ExtraField28] , '' ) AS [ExtraField28] ,
	ISNULL([ExtraField29] , '' ) AS [ExtraField29] ,
	ISNULL([ExtraField30] , '' ) AS [ExtraField30] ,
	ISNULL([ExtraField31] , '' ) AS [ExtraField31] ,
	ISNULL([ExtraField32] , '' ) AS [ExtraField32] ,
	ISNULL([ExtraField33] , '' ) AS [ExtraField33] ,
	ISNULL([ExtraField34] , '' ) AS [ExtraField34] ,
	ISNULL([ExtraField35] , '' ) AS [ExtraField35] ,
	ISNULL([ExtraField36] , '' ) AS [ExtraField36] ,
	ISNULL([ExtraField37] , '' ) AS [ExtraField37] ,
	ISNULL([ExtraField38] , '' ) AS [ExtraField38] ,
	ISNULL([ExtraField39] , '' ) AS [ExtraField39] ,
	ISNULL([ExtraField40] , '' ) AS [ExtraField40] ,
	ISNULL([ExtraField41] , '' ) AS [ExtraField41] ,
	ISNULL([ExtraField42] , '' ) AS [ExtraField42] ,
	ISNULL([ExtraField43] , '' ) AS [ExtraField43] ,
	ISNULL([ExtraField44] , '' ) AS [ExtraField44] ,
	ISNULL([ExtraField45] , '' ) AS [ExtraField45] ,
	ISNULL([ExtraField46] , '' ) AS [ExtraField46] ,
	ISNULL([ExtraField47] , '' ) AS [ExtraField47] ,
	ISNULL([ExtraField48] , '' ) AS [ExtraField48] ,
	ISNULL([ExtraField49] , '' ) AS [ExtraField49] ,
	ISNULL([ExtraField50] , '' ) AS [ExtraField50] ,
	ISNULL([FeedInternalId] , '' ) AS [FeedInternalId] ,
	ISNULL([TotalTIV] , 0 ) AS [TotalTIV] ,
	ISNULL([BuildingValue] , 0 ) AS [BuildingValue] ,
	ISNULL([EquipmentBreakdownLimit] , 0 ) AS [EquipmentBreakdownLimit] ,
	ISNULL([FloodZone] , '' ) AS [FloodZone] ,

	ISNULL([PolicyExpirationDate] , '' ) AS [PolicyExpirationDate] ,
	ISNULL([LossLimit] , 0 ) AS [LossLimit] ,
	ISNULL([RatingIdentificationCode] , '' ) AS [RatingIdentificationCode] ,
	ISNULL([ReportingPeriod] , '' ) AS [ReportingPeriod] ,
	ISNULL([Terrorism Coverage] , '' ) AS [Terrorism Coverage] ,
	ISNULL([TransactionCode] , 0 ) AS [TransactionCode] ,
	ISNULL([TransactionEffectiveDate] , '' ) AS [TransactionEffectiveDate] ,
	ISNULL([TransactionReason] , '' ) AS [TransactionReason] ,
	ISNULL([WarningFlag] , '' ) AS [WarningFlag] ,
	ISNULL([WarningDesc] , '' ) AS [WarningDesc] ,
	ISNULL([IsNewTemplate] , '' ) AS [IsNewTemplate] ,
	ISNULL([UsRiskPropertyId] , '' ) AS [UsRiskPropertyId] ,
	ISNULL([PremiumFireLegal] , 0 ) AS [PremiumFireLegal] ,
	ISNULL([MinimumPremiumApplied], '' ) AS [MinimumPremiumApplied],
    SUM_MAX.[PremiumTotal] 
	,SUM_MAX.[PremiumBuildingBGI] 
	,SUM_MAX.[PremiumBuildingBGIBlkt] 
	,SUM_MAX.[PremiumBuildingBGII] 
	,SUM_MAX.[PremiumBuildingBGIIBlkt] 
	,SUM_MAX.[PremiumBuildingCOL] 
	,SUM_MAX.[PremiumBuildingCOLBlkt] 
	,SUM_MAX.[PremiumBuildingTotal] 
	,SUM_MAX.[PremiumBuildingOffPremiseBGI] 
	,SUM_MAX.[PremiumBuildingOffPremiseBGII] 
	,SUM_MAX.[PremiumBuildingOffPremiseCOL] 
	,SUM_MAX.[PremiumPersPropBGI] 
	,SUM_MAX.[PremiumPersPropBGIBlkt] 
	,SUM_MAX.[PremiumPersPropBGII] 
	,SUM_MAX.[PremiumPersPropBGIIBlkt] 
	,SUM_MAX.[PremiumPersPropCOL] 
	,SUM_MAX.[PremiumPersPropCOLBlkt] 
	,SUM_MAX.[PremiumPersPropTheft] 
	,SUM_MAX.[PremiumPersPropTotal] 
	,SUM_MAX.[PremiumPersPropOffPremiseBGI] 
	,SUM_MAX.[PremiumPersPropOffPremiseBGII] 
	,SUM_MAX.[PremiumPersPropOffPremiseCOL] 
	,SUM_MAX.[PremiumBusIncBGI] 
	,SUM_MAX.[PremiumBusIncBGII] 
	,SUM_MAX.[PremiumBusIncCOL] 
	,SUM_MAX.[PremiumBusIncDependentBGI] 
	,SUM_MAX.[PremiumBusIncDependentBGII] 
	,SUM_MAX.[PremiumBusIncDependentCOL] 
	,SUM_MAX.[PremiumExtraExpense] 
	,SUM_MAX.[PremiumMineSubsidence] 
	,SUM_MAX.[PremiumEquipmentBreakdown] 
	,SUM_MAX.[PremiumInlandMarine] 
	,SUM_MAX.[PremiumFlood] 
	,SUM_MAX.[PremiumEQ] 
	,SUM_MAX.[PremiumTerrorism] 
	,SUM_MAX.[PremiumPeakSeason] 
	,SUM_MAX.[PremiumSpoilage] 
	,SUM_MAX.[PremiumSewerBackup] 
	,SUM_MAX.[PremiumPollutant] 
	,SUM_MAX.[PremiumDebrisRemoval] 
	,SUM_MAX.[PremiumOther] 
	,SUM_MAX.[PremiumSprinklerLeakageEQ] 
	,Program_Name.Program_Name
--INTO [aorta].[UsRiskProperty_CATModeling]
FROM [aorta].[UsRiskProperty] BASE
	  INNER JOIN #UsRiskProperty_SUM_MAX SUM_MAX
	  ON  CASE WHEN BASE.PolicyNumber LIKE '5103%' THEN BASE.policynumber + '-' + BASE.extrafield17 ELSE BASE.PolicyNumber END
		= SUM_MAX.PolicyNumber 
	  AND BASE.RiskId =       SUM_MAX.RiskId 
	  AND BASE.RiskNumber =   SUM_MAX.RiskNumber
	  AND ISNULL(BASE.RiskDescription,'') = ISNULL(SUM_MAX.RiskDescription,'')
	  AND BASE.TransactionId =SUM_MAX.TransactionId
	  LEFT JOIN tempdb..#Program_Name  Program_Name
	  ON SUBSTRING(BASE.PolicyNumber, 1,4) = Program_Name.Pol_Block
	  WHERE [IsNewTemplate] = 1

