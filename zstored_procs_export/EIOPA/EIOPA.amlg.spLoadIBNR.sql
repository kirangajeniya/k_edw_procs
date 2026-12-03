-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadIBNR


CREATE PROCEDURE [amlg].[spLoadIBNR]
	(
		@vchJurisdictionCode VARCHAR(255),
		@intAuditKey INT,
		@dtPeriodStart DATETIME,
		@dtPeriodEnd DATETIME,
		@bitMaintainHistory BIT = 1
	)
AS

	/*****************************************************************************
	**		Name:	[amlg].[spLoad*]
	**		Desc:	This proc loads data into
	**          EIOPA.amlg.*
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2019-07-04	Max Hill			Adding to dbo.etl_controller
	******************************************************************************/

DECLARE @vs_process_name VARCHAR(100),
		@vn_last_processed_event_id BIGINT,
		@vn_max_event_id BIGINT,
		@vdt_process_start_datetime DATETIME,
		@vdt_process_end_datetime DATETIME,
		@vn_rows_processed BIGINT,
		@vdt_data_datetime DATETIME,
		@vs_user_message VARCHAR(8000),
		@vn_error INT,
		@vn_error_severity INT,
		@vn_error_state INT,
		@vs_object_name VARCHAR(50);
	
SELECT	@vn_error = 0,
		@vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID),
		@vn_rows_processed = 0,
		@vdt_process_start_datetime = CURRENT_TIMESTAMP,
		@vdt_data_datetime = @dtPeriodEnd

BEGIN TRY 
	--BEGIN TRANSACTION 
		--------------------------------------------------------------------------------------------

		DECLARE @PeriodStartDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), @dtPeriodStart, 112)),
				@PeriodEndDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), @dtPeriodEnd, 112)),
				@TodayDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), GETDATE(), 112)),
				@DataSourceKey INT = 1

		DECLARE	@MaxIBNRDate DATETIME

		SELECT	@MaxIBNRDate = CONVERT(DATETIME, LEFT(MAX(SunPeriod),4) + '-' + SUBSTRING(CONVERT(CHAR(7), MAX(SunPeriod)),6,2) + '-01')
		FROM	IBNR.dbo.IBNR_History_Direct_Detail_Key
		WHERE	SunPeriod BETWEEN 1899001 AND 2099099

		IF @dtPeriodEnd > @MaxIBNRDate
		BEGIN
			 SET @dtPeriodEnd = @MaxIBNRDate
		END

		IF NOT @dtPeriodStart > @dtPeriodEnd
		BEGIN
			TRUNCATE TABLE [tmpdb].[IBNRSource]

			INSERT INTO [tmpdb].[IBNRSource]
				(
					[PolicyContract_src_Code],
					[YearKey],
					[OriginalCurrency_src_Code],
					[LedgerCode_HashValue],
					[Sol2Key],
					[RiskLocation_src_Code],
					[AccountingDate_src_Code],
					[Participant_src_Code],
					[InternalCessionPercent],
					[GrossIBNROrig],
					[ExternalCedeIBNROrig],
					[InternalCedeIBNROrig],
					[ULAEReserveOrig],
					[InternalCedeULAEReserveOrig],
					[GrossIBNRUSD],
					[ExternalCedeIBNRUSD],
					[InternalCedeIBNRUSD],
					[ULAEReserveUSD],
					[InternalCedeULAEReserveUSD]
				)
			SELECT	 
					CONVERT(VARCHAR(255), ISNULL(mp.[BE_ID], '$NOOID')) COLLATE DATABASE_DEFAULT [PolicyContract_src_Code],
					[AccidentYear] [YearKey],
					CONVERT(VARCHAR(255), curk.[BE_ID]) COLLATE DATABASE_DEFAULT [OriginalCurrency_src_Code],
					CONVERT(VARCHAR(36), HASHBYTES('SHA1',
								ISNULL([L01], '') + '|' +
								ISNULL([L02], '') + '|' +
								ISNULL([L03], '') + '|' +
								ISNULL([L04], '') + '|' +
								ISNULL([L05], '') + '|' +
								ISNULL([L06], '') + '|' +
								ISNULL([L07], '') + '|' +
								ISNULL([L08], '') + '|' +
								ISNULL([L09], '') + '|' +
								ISNULL([L10], '') + '|' +
								ISNULL(CONVERT(VARCHAR(255), ldg.JurisdictionKey), '') 
									)) [LedgerCode_HashValue],
					[Sol2Key],
					CONVERT(VARCHAR(255), ISNULL(MapRiskCountry.[Country], mp.RISK_LOC_CTRY_NAME)) COLLATE DATABASE_DEFAULT [RiskLocation_src_Code],	
					CONVERT(VARCHAR(255), mt.BE_ID) COLLATE DATABASE_DEFAULT [AccountingDate_src_Code],	
					CONVERT(VARCHAR(255), ipart.[ParticipantCode]) COLLATE DATABASE_DEFAULT [Participant_src_Code],
					CONVERT(DECIMAL(18,8), ibnrd.[TransactionICP]) [InternalCessionPercent],
					CONVERT(DECIMAL(18,4), (-ibnrd.[GrossIBNROrigCur])) [GrossIBNROrig],
					CONVERT(DECIMAL(18,4), (ibnrd.[CededIBNROrigCur])) [ExternalCedeIBNROrig],
					CONVERT(DECIMAL(18,4), -(ISNULL(-ibnrd.[GrossIBNROrigCur],0) + ISNULL(ibnrd.[CededIBNROrigCur],0)) * ibnrd.[TransactionICP] ) [InternalCedeIBNROrig],
					CONVERT(DECIMAL(18,4), null) [ULAEReserveOrig],
					CONVERT(DECIMAL(18,4), null) [InternalCedeULAEReserveOrig],
					--CONVERT(DECIMAL(18,4), -(CASE WHEN ISNULL([CatCode], '') != '' THEN ibnrd.[GrossIBNR] ELSE 0 END)) [GrossIBNRMajorLossUSD],
					--CONVERT(DECIMAL(18,4), -(CASE WHEN ISNULL([CatCode], '') = '' THEN ibnrd.[GrossIBNR] ELSE 0 END)) [GrossIBNRExcMajorLossUSD],
					CONVERT(DECIMAL(18,4), (-ibnrd.[GrossIBNR])) [GrossIBNRUSD],
					--CONVERT(DECIMAL(18,4), (CASE WHEN ISNULL([CatCode], '') != '' THEN ibnrd.[CededIBNR] ELSE 0 END)) [ExternalCedeIBNRMajorLossUSD],
					--CONVERT(DECIMAL(18,4), (CASE WHEN ISNULL([CatCode], '') = '' THEN ibnrd.[CededIBNR] ELSE 0 END)) [ExternalCedeIBNRExcMajorLossUSD],
					CONVERT(DECIMAL(18,4), (ibnrd.[CededIBNR])) [ExternalCedeIBNRUSD],
					--CONVERT(DECIMAL(18,4), -(CASE WHEN ISNULL([CatCode], '') != '' THEN (ISNULL(-ibnrd.[GrossIBNR],0) + ISNULL(ibnrd.[CededIBNR],0)) ELSE 0 END) * ibnrd.[TransactionICP] ) [InternalCedeIBNRMajorLossUSD],
					--CONVERT(DECIMAL(18,4), -(CASE WHEN ISNULL([CatCode], '') = '' THEN (ISNULL(-ibnrd.[GrossIBNR],0) + ISNULL(ibnrd.[CededIBNR],0)) ELSE 0 END) * ibnrd.[TransactionICP] ) [InternalCedeIBNRExcMajorLossUSD],
					CONVERT(DECIMAL(18,4), -(ISNULL(-ibnrd.[GrossIBNR],0) + ISNULL(ibnrd.[CededIBNR],0)) * ibnrd.[TransactionICP] ) [InternalCedeIBNRUSD],
					CONVERT(DECIMAL(18,4), null) [ULAEReserveUSD],
					CONVERT(DECIMAL(18,4), null) [InternalCedeULAEReserveUSD]
				FROM [IBNR].[dbo].[IBNR_History_Direct_Detail_Key] ibnrd
				JOIN [EIOPA].[amlg].[dimLedger] ldg ON ibnrd.[L01] COLLATE DATABASE_DEFAULT = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
				JOIN [EIOPA].[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
				JOIN [EDW_PREPROD].[dbo].[MAP_TIME] mt ON CONVERT(DATETIME, LEFT(ibnrd.SunPeriod,4) + '-' + SUBSTRING(CONVERT(CHAR(7), ibnrd.SunPeriod),6,2) + '-01') = K1Period_Of_Time AND mt.DAY_ = '$NOOID' AND ISNUMERIC(REPLACE(mt.MONTH_CODE, 'M', '0') )=1 AND ibnrd.SunPeriod % 100 IN (3,6,9,12)
				JOIN [EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] mp ON mp.[PLCY_NBR] COLLATE DATABASE_DEFAULT = ibnrd.[PolicyNumber] COLLATE DATABASE_DEFAULT AND mp.PLCY_SECT = '$NOOID' AND mp.END_DATE = '9999-12-31' 
				LEFT JOIN [EDW_PREPROD].[dbo].[MAP_ORIGINAL_CURRENCY_KAL] curk ON ibnrd.[OrigCurCode] COLLATE DATABASE_DEFAULT = curk.ORIG_CURR_CD 
				LEFT JOIN [IBNR].[map].[Participant] ipart ON ibnrd.ParticipantID = ipart.ParticipantID
				LEFT JOIN [IBNR].[map].[Country] AS MapRiskCountry ON ibnrd.RiskLocationCountryID = MapRiskCountry.CountryID
				WHERE mt.K1PERIOD_OF_TIME BETWEEN @dtPeriodStart AND @dtPeriodEnd

				INSERT INTO [tmpdb].[IBNRSource]
					(
						[PolicyContract_src_Code],
						[YearKey],
						[OriginalCurrency_src_Code],
						[LedgerCode_HashValue],
						[Sol2Key],
						[RiskLocation_src_Code],
						[AccountingDate_src_Code],
						[Participant_src_Code],
						[InternalCessionPercent],
						[GrossIBNROrig],
						[ExternalCedeIBNROrig],
						[InternalCedeIBNROrig],
						[ULAEReserveOrig],
						[InternalCedeULAEReserveOrig],
						[GrossIBNRUSD],
						[ExternalCedeIBNRUSD],
						[InternalCedeIBNRUSD],
						[ULAEReserveUSD],
						[InternalCedeULAEReserveUSD]
					)
				SELECT 
					CONVERT(VARCHAR(255), ISNULL(mc.[BE_ID], '$NOOID')) COLLATE DATABASE_DEFAULT [PolicyContract_src_Code],
					[AccidentYear] [YearKey],
					CONVERT(VARCHAR(255), curk.[BE_ID]) COLLATE DATABASE_DEFAULT [OriginalCurrency_src_Code],
					CONVERT(VARCHAR(36), HASHBYTES('SHA1',
								ISNULL([L01], '') + '|' +
								ISNULL([L02], '') + '|' +
								ISNULL([L03], '') + '|' +
								ISNULL([L04], '') + '|' +
								ISNULL([L05], '') + '|' +
								ISNULL([L06], '') + '|' +
								ISNULL([L07], '') + '|' +
								ISNULL([L08], '') + '|' +
								ISNULL([L09], '') + '|' +
								ISNULL([L10], '') + '|' +
								ISNULL(CONVERT(VARCHAR(255), ldg.JurisdictionKey), '') 
									)) [LedgerCode_HashValue],
					[Sol2Key],
					CONVERT(VARCHAR(255), mc.EXPOS_TERR_NAME) COLLATE DATABASE_DEFAULT [RiskLocation_src_Code],
					CONVERT(VARCHAR(255), mt.BE_ID) COLLATE DATABASE_DEFAULT [AccountingDate_src_Code],	
					CONVERT(VARCHAR(255), 'NULL') [Participant_src_Code],		
					CONVERT(DECIMAL(18,8), ibnrr.[TransactionICP]) [InternalCessionPercent],
			
					CONVERT(DECIMAL(18,4), -(ibnrr.[GrossIBNROrig])) [GrossIBNROrig],
					CONVERT(DECIMAL(18,4), -(ibnrr.[CededIBNROrig])) [ExternalCedeIBNROrig],
					CONVERT(DECIMAL(18,4), -(ISNULL(-ibnrr.[GrossIBNROrig],0) + ISNULL(ibnrr.[CededIBNROrig],0)) * ibnrr.[TransactionICP] ) [InternalCedeIBNROrig],
					CONVERT(DECIMAL(18,4), null) [ULAEReserveOrig],
					CONVERT(DECIMAL(18,4), null) [InternalCedeULAEReserveOrig],

					--CONVERT(DECIMAL(18,4), -(CASE WHEN ISNULL([CatCode], '') != '' THEN ibnrr.[GrossIBNR] ELSE 0 END)) [GrossIBNRMajorLossUSD],
					--CONVERT(DECIMAL(18,4), -(CASE WHEN ISNULL([CatCode], '') = '' THEN ibnrr.[GrossIBNR] ELSE 0 END)) [GrossIBNRExcMajorLossUSD],
					CONVERT(DECIMAL(18,4), -(ibnrr.[GrossIBNR])) [GrossIBNRUSD],
					--CONVERT(DECIMAL(18,4), -(CASE WHEN ISNULL([CatCode], '') != '' THEN ibnrr.[CededIBNR] ELSE 0 END)) [ExternalCedeIBNRMajorLossUSD],
					--CONVERT(DECIMAL(18,4), -(CASE WHEN ISNULL([CatCode], '') = '' THEN ibnrr.[CededIBNR] ELSE 0 END)) [ExternalCedeIBNR ExcMajorLossUSD],
					CONVERT(DECIMAL(18,4), -(ibnrr.[CededIBNR])) [ExternalCedeIBNRUSD],
					--CONVERT(DECIMAL(18,4), -(CASE WHEN ISNULL([CatCode], '') != '' THEN (ISNULL(-ibnrr.[GrossIBNR],0) + ISNULL(ibnrr.[CededIBNR],0)) ELSE 0 END) * ibnrr.[TransactionICP] ) [InternalCedeIBNRMajorLossUSD],
					--CONVERT(DECIMAL(18,4), -(CASE WHEN ISNULL([CatCode], '') = '' THEN (ISNULL(-ibnrr.[GrossIBNR],0) + ISNULL(ibnrr.[CededIBNR],0)) ELSE 0 END) * ibnrr.[TransactionICP] ) [InternalCedeIBNRExcMajorLossUSD],
					CONVERT(DECIMAL(18,4), -(ISNULL(-ibnrr.[GrossIBNR],0) + ISNULL(ibnrr.[CededIBNR],0)) * ibnrr.[TransactionICP] ) [InternalCedeIBNRUSD],
					CONVERT(DECIMAL(18,4), null) [ULAEReserveUSD],
					CONVERT(DECIMAL(18,4), null) [InternalCedeULAEReserveUSD]
				FROM IBNR.dbo.IBNR_History_RI_Detail ibnrr
				JOIN [EIOPA].[amlg].[dimLedger] ldg ON ibnrr.[L01] COLLATE DATABASE_DEFAULT = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
				JOIN [EIOPA].[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
				JOIN [EDW_PREPROD].[dbo].[MAP_TIME] mt ON CONVERT(DATETIME, LEFT(ibnrr.SunPeriod,4) + '-' + SUBSTRING(CONVERT(CHAR(7), ibnrr.SunPeriod),6,2) + '-01') = K1Period_Of_Time AND mt.DAY_ = '$NOOID' AND ISNUMERIC(REPLACE(mt.MONTH_CODE, 'M', '0') )=1 AND ibnrr.SunPeriod % 100 IN (3,6,9,12)
				JOIN [EDW_PREPROD].[dbo].[MAP_CONTRACT_EDW] mc ON ibnrr.ContractNumber COLLATE DATABASE_DEFAULT = mc.CONTRACT_NBR COLLATE DATABASE_DEFAULT AND mc.CNTRCT_SEC = '$NOOID' AND mc.END_DATE = '9999-12-31' AND NOT mc.BE_ID = '-9999'
				LEFT JOIN [EDW_PREPROD].[dbo].[MAP_ORIGINAL_CURRENCY_KAL] curk ON ibnrr.[OrigCurCode] COLLATE DATABASE_DEFAULT = curk.ORIG_CURR_CD 
				WHERE mt.K1PERIOD_OF_TIME BETWEEN @dtPeriodStart AND @dtPeriodEnd

				INSERT INTO [tmpdb].[IBNRSource]
					(
						[PolicyContract_src_Code],
						[YearKey],
						[OriginalCurrency_src_Code],
						[LedgerCode_HashValue],
						[Sol2Key],
						[RiskLocation_src_Code],
						[AccountingDate_src_Code],
						[Participant_src_Code],
						[InternalCessionPercent],
						[GrossIBNROrig],
						[ExternalCedeIBNROrig],
						[InternalCedeIBNROrig],
						[ULAEReserveOrig],
						[InternalCedeULAEReserveOrig],
						[GrossIBNRUSD],
						[ExternalCedeIBNRUSD],
						[InternalCedeIBNRUSD],
						[ULAEReserveUSD],
						[InternalCedeULAEReserveUSD]
					)
				SELECT	 
					CONVERT(VARCHAR(255), ISNULL(mp.[BE_ID], '$NOOID')) COLLATE DATABASE_DEFAULT [PolicyContract_src_Code],
					[AccidentYear] [YearKey],
					CONVERT(VARCHAR(255), curk.[BE_ID]) COLLATE DATABASE_DEFAULT [OriginalCurrency_src_Code],
					CONVERT(VARCHAR(36), HASHBYTES('SHA1',
								ISNULL([L01], '') + '|' +
								ISNULL([L02], '') + '|' +
								ISNULL([L03], '') + '|' +
								ISNULL([L04], '') + '|' +
								ISNULL([L05], '') + '|' +
								ISNULL([L06], '') + '|' +
								ISNULL([L07], '') + '|' +
								ISNULL([L08], '') + '|' +
								ISNULL([L09], '') + '|' +
								ISNULL([L10], '') + '|' +
								ISNULL(CONVERT(VARCHAR(255), ldg.JurisdictionKey), '') 
									)) [LedgerCode_HashValue],
					[Sol2Key],
					CONVERT(VARCHAR(255), ISNULL(ulaed.[RiskLocationCountry], mp.RISK_LOC_CTRY_NAME)) COLLATE DATABASE_DEFAULT [RiskLocation_src_Code],	
					CONVERT(VARCHAR(255), mt.BE_ID) COLLATE DATABASE_DEFAULT [AccountingDate_src_Code],	
					CONVERT(VARCHAR(255), 'NULL') [Participant_src_Code],
					CONVERT(DECIMAL(18,8), ulaed.[TransactionICP]) [InternalCessionPercent],
					CONVERT(DECIMAL(18,4), (null)) [GrossIBNROrig],
					CONVERT(DECIMAL(18,4), (null)) [ExternalCedeIBNROrig],
					CONVERT(DECIMAL(18,4), (null)) [InternalCedeIBNROrig],
					CONVERT(DECIMAL(18,4), -(ulaed.[ULAE_AMT_OrigCur])) [ULAEReserveOrig],
					CONVERT(DECIMAL(18,4), (ulaed.[ULAE_AMT_ICP_VERSION_OrigCur])) [InternalCedeULAEReserveOrig],
					--CONVERT(DECIMAL(18,4), (null)) [GrossIBNRMajorLossUSD],
					--CONVERT(DECIMAL(18,4), (null)) [GrossIBNRExcMajorLossUSD],
					CONVERT(DECIMAL(18,4), (null)) [GrossIBNRUSD],
					--CONVERT(DECIMAL(18,4), (null)) [ExternalCedeIBNRMajorLossUSD],
					--CONVERT(DECIMAL(18,4), (null)) [ExternalCedeIBNR ExcMajorLossUSD],
					CONVERT(DECIMAL(18,4), (null)) [ExternalCedeIBNRUSD],
					--CONVERT(DECIMAL(18,4), (null)) [InternalCedeIBNRMajorLossUSD],
					--CONVERT(DECIMAL(18,4), (null)) [InternalCedeIBNRExcMajorLossUSD],
					CONVERT(DECIMAL(18,4), (null)) [InternalCedeIBNRUSD],
					CONVERT(DECIMAL(18,4), -(ulaed.[ULAE_AMT])) [ULAEReserveUSD],
					CONVERT(DECIMAL(18,4), (ulaed.[ULAE_AMT_ICP_VERSION])) [InternalCedeULAEReserveUSD]
				FROM IBNR.dbo.IBNR_Monthly_Final_ULAE ulaed
				JOIN [EIOPA].[amlg].[dimLedger] ldg ON ulaed.[L01] COLLATE DATABASE_DEFAULT = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
				JOIN [EIOPA].[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
				JOIN [EDW_PREPROD].[dbo].[MAP_TIME] mt ON CONVERT(DATETIME, LEFT(ulaed.SunPeriod,4) + '-' + SUBSTRING(CONVERT(CHAR(7), ulaed.SunPeriod),6,2) + '-01') = K1Period_Of_Time AND mt.DAY_ = '$NOOID' AND ISNUMERIC(REPLACE(mt.MONTH_CODE, 'M', '0') )=1
				JOIN [EDW_PREPROD].[dbo].[MAP_POLICY_DIRECT] mp ON mp.[PLCY_NBR] COLLATE DATABASE_DEFAULT = ulaed.[PolicyNumber] COLLATE DATABASE_DEFAULT AND mp.PLCY_SECT = '$NOOID' AND mp.END_DATE = '9999-12-31' 
				LEFT JOIN [EDW_PREPROD].[dbo].[MAP_ORIGINAL_CURRENCY_KAL] curk ON ulaed.[OrigCurCode] COLLATE SQL_Latin1_General_CP1_CI_AS = curk.ORIG_CURR_CD 
				WHERE mt.K1PERIOD_OF_TIME BETWEEN @dtPeriodStart AND @dtPeriodEnd

				INSERT INTO [tmpdb].[IBNRSource]
					(
						[PolicyContract_src_Code],
						[YearKey],
						[OriginalCurrency_src_Code],
						[LedgerCode_HashValue],
						[Sol2Key],
						[RiskLocation_src_Code],
						[AccountingDate_src_Code],
						[Participant_src_Code],
						[InternalCessionPercent],
						[GrossIBNROrig],
						[ExternalCedeIBNROrig],
						[InternalCedeIBNROrig],
						[ULAEReserveOrig],
						[InternalCedeULAEReserveOrig],
						[GrossIBNRUSD],
						[ExternalCedeIBNRUSD],
						[InternalCedeIBNRUSD],
						[ULAEReserveUSD],
						[InternalCedeULAEReserveUSD]
					)
				SELECT 
					CONVERT(VARCHAR(255), ISNULL(mc.[BE_ID], '$NOOID')) COLLATE DATABASE_DEFAULT [PolicyContract_src_Code],
					[AccidentYear] [YearKey],
					CONVERT(VARCHAR(255), curk.[BE_ID]) COLLATE DATABASE_DEFAULT [OriginalCurrency_src_Code],
					CONVERT(VARCHAR(36), HASHBYTES('SHA1',
								ISNULL([L01], '') + '|' +
								ISNULL([L02], '') + '|' +
								ISNULL([L03], '') + '|' +
								ISNULL([L04], '') + '|' +
								ISNULL([L05], '') + '|' +
								ISNULL([L06], '') + '|' +
								ISNULL([L07], '') + '|' +
								ISNULL([L08], '') + '|' +
								ISNULL([L09], '') + '|' +
								ISNULL([L10], '') + '|' +
								ISNULL(CONVERT(VARCHAR(255), ldg.JurisdictionKey), '') 
									)) [LedgerCode_HashValue],
					[Sol2Key],
					CONVERT(VARCHAR(255), mc.EXPOS_TERR_NAME) COLLATE DATABASE_DEFAULT [RiskLocation_src_Code],
					CONVERT(VARCHAR(255), mt.BE_ID) COLLATE DATABASE_DEFAULT [AccountingDate_src_Code],	
					CONVERT(VARCHAR(255), 'NULL') [Participant_src_Code],	
					CONVERT(DECIMAL(18,8), ulaer.[TransactionICP]) [InternalCessionPercent],
					CONVERT(DECIMAL(18,4), (null)) [GrossIBNROrig],
					CONVERT(DECIMAL(18,4), (null)) [ExternalCedeIBNROrig],
					CONVERT(DECIMAL(18,4), (null)) [InternalCedeIBNROrig],
					CONVERT(DECIMAL(18,4), -(ulaer.[ULAE_AMT_Orig])) [ULAEReserveOrig],
					CONVERT(DECIMAL(18,4), (ulaer.[ULAE_AMT_ICP_VERSION_Orig])) [InternalCedeULAEReserveOrig],	
					--CONVERT(DECIMAL(18,4), (null)) [GrossIBNRMajorLossUSD],
					--CONVERT(DECIMAL(18,4), (null)) [GrossIBNRExcMajorLossUSD],
					CONVERT(DECIMAL(18,4), (null)) [GrossIBNRUSD],
					--CONVERT(DECIMAL(18,4), (null)) [ExternalCedeIBNRMajorLossUSD],
					--CONVERT(DECIMAL(18,4), (null)) [ExternalCedeIBNR ExcMajorLossUSD],
					CONVERT(DECIMAL(18,4), (null)) [ExternalCedeIBNRUSD],
					--CONVERT(DECIMAL(18,4), (null)) [InternalCedeIBNRMajorLossUSD],
					--CONVERT(DECIMAL(18,4), (null)) [InternalCedeIBNRExcMajorLossUSD],
					CONVERT(DECIMAL(18,4), (null)) [InternalCedeIBNRUSD],
					CONVERT(DECIMAL(18,4), -(ulaer.[ULAE_AMT])) [ULAEReserveUSD],
					CONVERT(DECIMAL(18,4), (ulaer.[ULAE_AMT_ICP_VERSION])) [InternalCedeULAEReserveUSD]
				FROM IBNR.dbo.IBNR_Monthly_Final_ULAE_RI ulaer
				JOIN [EIOPA].[amlg].[dimLedger] ldg ON ulaer.[L01] COLLATE DATABASE_DEFAULT = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
				JOIN [EIOPA].[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
				JOIN [EDW_PREPROD].[dbo].[MAP_TIME] mt ON CONVERT(DATETIME, LEFT(ulaer.SunPeriod,4) + '-' + SUBSTRING(CONVERT(CHAR(7), ulaer.SunPeriod),6,2) + '-01') = K1Period_Of_Time AND mt.DAY_ = '$NOOID' AND ISNUMERIC(REPLACE(mt.MONTH_CODE, 'M', '0') )=1
				JOIN [EDW_PREPROD].[dbo].[MAP_CONTRACT_EDW] mc ON ulaer.ContractNumber COLLATE DATABASE_DEFAULT = mc.CONTRACT_NBR COLLATE DATABASE_DEFAULT AND mc.CNTRCT_SEC = '$NOOID' AND mc.END_DATE = '9999-12-31' AND NOT mc.BE_ID = '-9999'
				LEFT JOIN [EDW_PREPROD].[dbo].[MAP_ORIGINAL_CURRENCY_KAL] curk ON ulaer.[OrigCurCode] COLLATE DATABASE_DEFAULT = curk.ORIG_CURR_CD 
				WHERE mt.K1PERIOD_OF_TIME BETWEEN @dtPeriodStart AND @dtPeriodEnd

			--ITD in source so create reversal in next month
			INSERT INTO [tmpdb].[IBNRSource]
					(
						[PolicyContract_src_Code],
						[YearKey],
						[OriginalCurrency_src_Code],
						[LedgerCode_HashValue],
						[Sol2Key],
						[RiskLocation_src_Code],
						[AccountingDate_src_Code],
						[Participant_src_Code],
						[InternalCessionPercent],
						[GrossIBNROrig],
						[ExternalCedeIBNROrig],
						[InternalCedeIBNROrig],
						[ULAEReserveOrig],
						[InternalCedeULAEReserveOrig],
						[GrossIBNRUSD],
						[ExternalCedeIBNRUSD],
						[InternalCedeIBNRUSD],
						[ULAEReserveUSD],
						[InternalCedeULAEReserveUSD]
					)
			SELECT	[PolicyContract_src_Code],
					[YearKey],
					[OriginalCurrency_src_Code],
					[LedgerCode_HashValue],
					[Sol2Key],
					[RiskLocation_src_Code],
					revdt.[src_Code] [AccountingDate_src_Code],
					[Participant_src_Code],
					[InternalCessionPercent],
					[GrossIBNROrig]*-1.0,
					[ExternalCedeIBNROrig]*-1.0,
					[InternalCedeIBNROrig]*-1.0,
					[ULAEReserveOrig]*-1.0,
					[InternalCedeULAEReserveOrig]*-1.0,
					[GrossIBNRUSD]*-1.0,
					[ExternalCedeIBNRUSD]*-1.0,
					[InternalCedeIBNRUSD]*-1.0,
					[ULAEReserveUSD]*-1.0,
					[InternalCedeULAEReserveUSD]*-1.0
			FROM	[tmpdb].[IBNRSource] src WITH (NOLOCK)
			JOIN	[amlg].[dimDate] accdt ON accdt.[src_Code] = src.[AccountingDate_src_Code]
			JOIN	[amlg].[dimDate] revdt ON revdt.[Date] IS NULL AND accdt.[MonthPeriodEnd] = revdt.[MonthPeriodStart]

			UPDATE STATISTICS [tmpdb].[IBNRSource]
			
			TRUNCATE TABLE [tmpdb].[IBNR]

			INSERT INTO [tmpdb].[IBNR] WITH (TABLOCK)
				( 
					[InsertAuditKey],
					[DataSourceKey],
					[PolicyContractKey],
					[YearKey],
					[OriginalCurrencyKey],
					[OrganisationKey],
					[LedgerCodeKey],
					[SolvencyClassKey],
					[AccountingDateKey],
					[EdwDateKey],
					[ParticipantKey],
					[SolvencyLocationKey],
					[SCRLocationKey],
					[riskCodeKey],
					[InternalCessionPercent],
					[GrossIBNROrig],
					[ExternalCedeIBNROrig],
					[InternalCedeIBNROrig],
					[ULAEReserveOrig],
					[InternalCedeULAEReserveOrig],
					[GrossIBNRMajorLossUSD],
					[GrossIBNRExcMajorLossUSD],
					[GrossIBNRUSD],
					[ExternalCedeIBNRMajorLossUSD],
					[ExternalCedeIBNRExcMajorLossUSD],
					[ExternalCedeIBNRUSD],
					[InternalCedeIBNRMajorLossUSD],
					[InternalCedeIBNRExcMajorLossUSD],
					[InternalCedeIBNRUSD],
					[ULAEReserveUSD],
					[InternalCedeULAEReserveUSD]
				)
			SELECT	@intAuditKey [InsertAuditKey],
					@DataSourceKey [DataSourceKey],
					ISNULL(pc.[PolicyContractKey], -1) [PolicyContractKey],
					CASE @vchJurisdictionCode
					WHEN 'Lloyds' THEN ISNULL(pc.[UnderwritingYearKey], -1)
					ELSE ISNULL(src.[YearKey], -1) 
					END	[YearKey],
					ISNULL(cur.[CurrencyKey], -1) [OriginalCurrencyKey],
					ISNULL(pc.[OrganisationKey], -1) [OrganisationKey],
					lc.[LedgerCodeKey],
					ISNULL(sc.SolvencyClassKey, -1) [SolvencyClassKey],
					ISNULL(accdt.[DateKey], 19000100) [AccountingDateKey],
					@TodayDateKey [EdwDateKey],
					ISNULL(part.[ParticipantKey], -1) [ParticipantKey],
					COALESCE(	NULLIF(CASE WHEN sc.[SolvencyClassGroup] = 'Direct' AND sc.[IsLocalisedRisk] = 1 THEN ISNULL(rloc.[LocationKey], pc.[RiskLocationKey]) END,-1),
								NULLIF(CASE WHEN sc.[SolvencyClassGroup] = 'Direct' AND sc.[IsLocalisedRisk] = 1 THEN pc.[AssuredLocationKey] END,-1),
								NULLIF(CASE WHEN sc.[SolvencyClassGroup] = 'RI' THEN pc.[AssuredLocationKey] END,-1),
								br.LocationKey
							 )	[SolvencyLocationKey],
					COALESCE(	NULLIF(CASE WHEN rcnt.[SolvencyRegionKey] < 1 THEN -1 ELSE ISNULL(rloc.[LocationKey], pc.[RiskLocationKey]) END,-1),
								NULLIF(CASE WHEN acnt.[SolvencyRegionKey] < 1 THEN -1 ELSE pc.[AssuredLocationKey] END,-1),
								br.LocationKey
							 ) 	[SCRLocationKey],
					ISNULL([risksplits].[RiskCodeKey],-1) AS [RiskCodeKey],
					src.[InternalCessionPercent],

					src.[GrossIBNROrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [GrossIBNROrig],
					src.[ExternalCedeIBNROrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeIBNROrig],
					src.[InternalCedeIBNROrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS  [InternalCedeIBNROrig],
					src.[ULAEReserveOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ULAEReserveOrig],
					src.[InternalCedeULAEReserveOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [InternalCedeULAEReserveOrig],

					NULL [GrossIBNRMajorLossUSD],
					src.[GrossIBNRUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [GrossIBNRExcMajorLossUSD],
					src.[GrossIBNRUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [GrossIBNRUSD],
					NULL [ExternalCedeIBNRMajorLossUSD],
					src.[ExternalCedeIBNRUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeIBNRExcMajorLossUSD],
					src.[ExternalCedeIBNRUSD]  * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeIBNRUSD],
					NULL [InternalCedeIBNRMajorLossUSD],
					src.[InternalCedeIBNRUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS  [InternalCedeIBNRExcMajorLossUSD],
					src.[InternalCedeIBNRUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [InternalCedeIBNRUSD],
					src.[ULAEReserveUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ULAEReserveUSD],
					src.[InternalCedeULAEReserveUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [InternalCedeULAEReserveUSD]
			FROM	[tmpdb].[IBNRSource] src
			JOIN [amlg].[dimPolicyContract] pc ON pc.[src_Code] = src.[PolicyContract_src_Code] AND pc.[IsCurrent] = 1
			LEFT JOIN [amlg].[dimLocation] rloc ON rloc.[Location] = src.[RiskLocation_src_Code] AND rloc.[IsCurrent] = 1
			LEFT JOIN [amlg].[dimCountry] rcnt ON rloc.[CountryKey] = rcnt.[CountryKey]
			JOIN [amlg].[dimLocation] aloc ON aloc.[LocationKey] = pc.[AssuredLocationKey]
			JOIN [amlg].[dimCountry] acnt ON aloc.[CountryKey] = acnt.[CountryKey]
			JOIN [amlg].[dimLedgerCode] lc ON lc.[HashValue] = src.[LedgerCode_HashValue]
			JOIN [amlg].[dimOrganisation] org ON pc.[OrganisationKey] = org.[OrganisationKey]
			JOIN [amlg].[dimBranch] br ON br.[BranchKey] = org.[IssuingBranchKey]
			LEFT JOIN [amlg].[dimCurrency] cur ON  cur.[src_Code] = src.[OriginalCurrency_src_Code] AND cur.IsCurrent = 1
			LEFT JOIN [amlg].[dimDate] accdt ON  accdt.[src_Code] = src.[AccountingDate_src_Code]
			LEFT JOIN [amlg].[dimParticipant] part ON  part.[src_Code] = src.[Participant_src_Code] AND part.IsCurrent = 1
			LEFT JOIN [EDW_PREPROD].[dbo].[solvency_II_regulatory_lookup] s2 ON s2.[solvency_II_regulatory_key] = src.[Sol2Key]
			LEFT JOIN [amlg].[brdgeRiskSplit] risksplits ON pc.PolicyContractKey = risksplits.PolicyContractKey
			LEFT JOIN [amlg].[dimSolvencyClass] sc ON	(@vchJurisdictionCode = 'Lloyds' AND sc.[SolvencyClassKey] = ISNULL([risksplits].[SolvencyClassKey],-1) )
													OR	(@vchJurisdictionCode != 'Lloyds' AND s2.[EIOPA_(AWAC_Europe_-_Solvency_II_Lines_of_business)] COLLATE DATABASE_DEFAULT = sc.[SolvencyClass] AND sc.[IsCurrent] = 1)

			UPDATE STATISTICS [tmpdb].[IBNR]

			IF @bitMaintainHistory = 1 
			BEGIN
				INSERT INTO [tmpdb].[IBNR] WITH (TABLOCK)
				( 
					[InsertAuditKey],
					[DataSourceKey],
					[PolicyContractKey],
					[YearKey],
					[OriginalCurrencyKey],
					[OrganisationKey],
					[LedgerCodeKey],
					[SolvencyClassKey],
					[AccountingDateKey],
					[EdwDateKey],
					[ParticipantKey],
					[SolvencyLocationKey],
					[SCRLocationKey],
					[riskCodeKey],
					[InternalCessionPercent],
					[GrossIBNROrig],
					[ExternalCedeIBNROrig],
					[InternalCedeIBNROrig],
					[ULAEReserveOrig],
					[InternalCedeULAEReserveOrig],
					[GrossIBNRMajorLossUSD],
					[GrossIBNRExcMajorLossUSD],
					[GrossIBNRUSD],
					[ExternalCedeIBNRMajorLossUSD],
					[ExternalCedeIBNRExcMajorLossUSD],
					[ExternalCedeIBNRUSD],
					[InternalCedeIBNRMajorLossUSD],
					[InternalCedeIBNRExcMajorLossUSD],
					[InternalCedeIBNRUSD],
					[ULAEReserveUSD],
					[InternalCedeULAEReserveUSD]
				)
				SELECT 
					@intAuditKey [InsertAuditKey],
					ibnr.[DataSourceKey],
					ibnr.[PolicyContractKey],
					ibnr.[YearKey],
					ibnr.[OriginalCurrencyKey],
					ibnr.[OrganisationKey],
					ibnr.[LedgerCodeKey],
					ibnr.[SolvencyClassKey],
					ibnr.[AccountingDateKey],
					@TodayDateKey,
					[ParticipantKey],
					[SolvencyLocationKey],
					[SCRLocationKey],
					[riskCodeKey],
					[InternalCessionPercent],

					SUM([GrossIBNROrig]) * -1 AS [GrossIBNROrig],
					SUM([ExternalCedeIBNROrig]) * -1 AS [ExternalCedeIBNROrig],
					SUM([InternalCedeIBNROrig]) * -1 AS [InternalCedeIBNROrig],
					SUM([ULAEReserveOrig]) * -1 AS [ULAEReserveOrig],
					SUM([InternalCedeULAEReserveOrig]) * -1 AS [InternalCedeULAEReserveOrig],
					SUM([GrossIBNRMajorLossUSD]) * -1 AS [GrossIBNRMajorLossUSD],
					SUM([GrossIBNRExcMajorLossUSD]) * -1 AS [GrossIBNRExcMajorLossUSD],
					SUM([GrossIBNRUSD]) * -1 AS [GrossIBNRUSD],
					SUM([ExternalCedeIBNRMajorLossUSD]) * -1 AS [ExternalCedeIBNRMajorLossUSD],
					SUM([ExternalCedeIBNRExcMajorLossUSD]) * -1 AS [ExternalCedeIBNRExcMajorLossUSD],
					SUM([ExternalCedeIBNRUSD]) * -1 AS [ExternalCedeIBNRUSD],
					SUM([InternalCedeIBNRMajorLossUSD]) * -1 AS [InternalCedeIBNRMajorLossUSD],
					SUM([InternalCedeIBNRExcMajorLossUSD]) * -1 AS [InternalCedeIBNRExcMajorLossUSD],
					SUM([InternalCedeIBNRUSD]) * -1 AS [InternalCedeIBNRUSD],
					SUM([ULAEReserveUSD]) * -1 AS [ULAEReserveUSD],
					SUM([InternalCedeULAEReserveUSD]) * -1 AS [InternalCedeULAEReserveUSD]

				FROM	[amlg].[fctIBNR] ibnr
				JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = ibnr.[LedgerCodeKey]
				JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
				WHERE	[AccountingDateKey] BETWEEN @PeriodStartDateKey AND @PeriodEndDateKey
				AND		[DataSourceKey] = @DataSourceKey
				GROUP BY [ibnr].[DataSourceKey],
						 [ibnr].[PolicyContractKey],
						 [ibnr].[YearKey],
						 [ibnr].[OriginalCurrencyKey],
						 [ibnr].[OrganisationKey],
						 [ibnr].[LedgerCodeKey],
						 [ibnr].[SolvencyClassKey],
						 [ibnr].[AccountingDateKey],
						 [ParticipantKey],
						 [SolvencyLocationKey],
						 [SCRLocationKey],
						 [riskCodeKey],
						 [InternalCessionPercent]

			END
			ELSE
			BEGIN
				DELETE	ibnr
				FROM	[amlg].[fctIBNR] ibnr
				JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = ibnr.[LedgerCodeKey]
				JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
				WHERE	[AccountingDateKey] BETWEEN @PeriodStartDateKey AND @PeriodEndDateKey
				AND		[DataSourceKey] = @DataSourceKey
			END

			INSERT INTO [amlg].[fctIBNR] WITH (TABLOCK)
				( 
					[InsertAuditKey],
					[DataSourceKey],
					[PolicyContractKey],
					[YearKey],
					[OriginalCurrencyKey],
					[OrganisationKey],
					[LedgerCodeKey],
					[SolvencyClassKey],
					[AccountingDateKey],
					[EdwDateKey],
					[ParticipantKey],
					[SolvencyLocationKey],
					[SCRLocationKey],
					[riskCodeKey],
					[InternalCessionPercent],
					[GrossIBNROrig],
					[ExternalCedeIBNROrig],
					[InternalCedeIBNROrig],
					[ULAEReserveOrig],
					[InternalCedeULAEReserveOrig],
					[GrossIBNRMajorLossUSD],
					[GrossIBNRExcMajorLossUSD],
					[GrossIBNRUSD],
					[ExternalCedeIBNRMajorLossUSD],
					[ExternalCedeIBNRExcMajorLossUSD],
					[ExternalCedeIBNRUSD],
					[InternalCedeIBNRMajorLossUSD],
					[InternalCedeIBNRExcMajorLossUSD],
					[InternalCedeIBNRUSD],
					[ULAEReserveUSD],
					[InternalCedeULAEReserveUSD]
				)
			SELECT 
					[InsertAuditKey],
					[DataSourceKey],
					[PolicyContractKey],
					[YearKey],
					[OriginalCurrencyKey],
					[OrganisationKey],
					[LedgerCodeKey],
					[SolvencyClassKey],
					[AccountingDateKey],
					[EdwDateKey],
					[ParticipantKey],
					[SolvencyLocationKey],
					[SCRLocationKey],
					[riskCodeKey],
					[InternalCessionPercent],
					SUM([GrossIBNROrig]) [GrossIBNROrig],
					SUM([ExternalCedeIBNROrig]) [ExternalCedeIBNROrig],
					SUM([InternalCedeIBNROrig]) [InternalCedeIBNROrig],
					SUM([ULAEReserveOrig]) [ULAEReserveOrig],
					SUM([InternalCedeULAEReserveOrig]) [InternalCedeULAEReserveOrig],
					SUM([GrossIBNRMajorLossUSD]) [GrossIBNRMajorLossUSD],
					SUM([GrossIBNRExcMajorLossUSD]) [GrossIBNRExcMajorLossUSD],
					SUM([GrossIBNRUSD]) [GrossIBNRUSD],
					SUM([ExternalCedeIBNRMajorLossUSD]) [ExternalCedeIBNRMajorLossUSD],
					SUM([ExternalCedeIBNRExcMajorLossUSD]) [ExternalCedeIBNRExcMajorLossUSD],
					SUM([ExternalCedeIBNRUSD]) [ExternalCedeIBNRUSD],
					SUM([InternalCedeIBNRMajorLossUSD]) [InternalCedeIBNRMajorLossUSD],
					SUM([InternalCedeIBNRExcMajorLossUSD]) [InternalCedeIBNRExcMajorLossUSD],
					SUM([InternalCedeIBNRUSD]) [InternalCedeIBNRUSD],
					SUM([ULAEReserveUSD]) [ULAEReserveUSD],
					SUM([InternalCedeULAEReserveUSD]) [InternalCedeULAEReserveUSD]
			FROM [tmpdb].[IBNR]
			GROUP BY [InsertAuditKey],
					[DataSourceKey],
					[PolicyContractKey],
					[YearKey],
					[OriginalCurrencyKey],
					[OrganisationKey],
					[LedgerCodeKey],
					[SolvencyClassKey],
					[AccountingDateKey],
					[EdwDateKey],
					[ParticipantKey],
					[SolvencyLocationKey],
					[SCRLocationKey],
					[riskCodeKey],
					[InternalCessionPercent]
			HAVING	ISNULL(SUM([GrossIBNROrig]), 0) !=0
			OR		ISNULL(SUM([ExternalCedeIBNROrig]), 0) !=0
			OR		ISNULL(SUM([InternalCedeIBNROrig]), 0) !=0
			OR		ISNULL(SUM([ULAEReserveOrig]), 0) !=0
			OR		ISNULL(SUM([InternalCedeULAEReserveOrig]), 0) !=0
			OR		ISNULL(SUM([GrossIBNRMajorLossUSD]), 0) !=0
			OR		ISNULL(SUM([GrossIBNRExcMajorLossUSD]), 0) !=0
			OR		ISNULL(SUM([GrossIBNRUSD]), 0) !=0
			OR		ISNULL(SUM([ExternalCedeIBNRMajorLossUSD]), 0) !=0
			OR		ISNULL(SUM([ExternalCedeIBNRExcMajorLossUSD]), 0) !=0
			OR		ISNULL(SUM([ExternalCedeIBNRUSD]), 0) !=0
			OR		ISNULL(SUM([InternalCedeIBNRMajorLossUSD]), 0) !=0
			OR		ISNULL(SUM([InternalCedeIBNRExcMajorLossUSD]), 0) !=0
			OR		ISNULL(SUM([InternalCedeIBNRUSD]), 0) !=0
			OR		ISNULL(SUM([ULAEReserveUSD]), 0) !=0
			OR		ISNULL(SUM([InternalCedeULAEReserveUSD]), 0) !=0
	
			SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

			UPDATE STATISTICS [amlg].[fctIBNR]

		END
		
		--------------------------------------------------------------------------------------------
		
		SET @vn_last_processed_event_id = SCOPE_IDENTITY()
		SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
		SELECT  @vn_max_event_id =  ETL.dbo.get_day_key(GETDATE()) --ISNULL(@vn_last_processed_event_id, @vn_max_event_id)
                                         
		SELECT @vdt_data_datetime = (SELECT sql_date FROM etl.dbo.DAY WHERE today = 1)    

		/*Update etl_controller:*/
                       
		EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
			@pn_rows_processed = @vn_rows_processed,
			@pdt_data_datetime = @vdt_data_datetime,
			@pdt_process_start_datetime = @vdt_process_start_datetime,
			@pdt_process_end_datetime = @vdt_process_end_datetime,
			@pn_error_number = @vn_error, @ps_comment = NULL,
			@pn_max_processed_event_id = @vn_max_event_id,
			@pn_max_external_event_id  = @vn_max_event_id,
			@ps_parameter = @vchJurisdictionCode			
						
    --COMMIT TRANSACTION 

END TRY

BEGIN CATCH
        
    /*IF @@TRANCOUNT > 0 
        BEGIN
            ROLLBACK TRANSACTION ;
        END
	*/
    SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
	SET @vs_user_message = ERROR_MESSAGE() ;
    SET @vn_error_severity = ERROR_SEVERITY() ;
    SET @vn_error_state = ERROR_STATE() ;

	/*Update etl_controller:*/

    EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
        @pn_rows_processed = @vn_rows_processed,
        @pdt_process_start_datetime = @vdt_process_start_datetime,
        @pdt_data_datetime = @vdt_data_datetime,
        @pdt_process_end_datetime = @vdt_process_end_datetime,
        @pn_error_number = @vn_error, @ps_comment = @vs_user_message,
        @pn_max_processed_event_id = @vn_max_event_id,
		@ps_parameter = @vchJurisdictionCode
            
	/*Log error in error_log table */

    EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'

	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	

