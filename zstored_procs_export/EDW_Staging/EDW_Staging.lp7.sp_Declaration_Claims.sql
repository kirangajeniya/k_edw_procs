-- Database: EDW_Staging
-- Schema: lp7
-- Procedure: sp_Declaration_Claims


--exec [lp7].[sp_Declaration_Claims] '2021-04-03'
--EXEC [lp7].[sp_ActiveTriage] '2020-12-30'
CREATE PROCEDURE [lp7].[sp_Declaration_Claims]
	(
		@dtGetDate DATETIME
	)
AS

	/*****************************************************************************
	**		Name:	[amlg].[spLoad*]
	**		Desc:	This proc loads data into
	**          EDW_Staging.lp7 schema
	**
	**		Date:	      Author:            Description:
	**		----------	-----------------  ---------------------------------------
	**		2020-12-08	Max Hill			Adding to dbo.etl_controller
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
		@vdt_data_datetime = @dtGetDate

BEGIN TRY 
	--------------------
	SET NOCOUNT ON
	SET ANSI_WARNINGS OFF

	TRUNCATE TABLE [lp7].[Declaration_Claims];

	
	/*************************************************
	/	Prepare for some gymnastics!!
	/
	/	VIPR data has been historically messy but still leaves rome for improvement
	/	ViprBase finds the relevant fields from VIPR_Warehouse
	/	ViprAggregate collapses multiple entries within each upload/bordereaux period
	/	ViprLastValueIgnoreNullSteps 1 & 2 carry forward valid information which was entered in previous uploads but are currently missing or invalid - this simulates LAST_VALUE() IGNORE NULLS which isn't available in SQL Server 2016
	/	ViprLatestUpload tidies up from ViprLastValueIgnoreNullSteps then finds the latest update for each UMR. Each upload should be a complete set of data for the UMR so if a claim is no longer there it's probably because its UMR has been corrected
	/
	*************************************************/

	--54544827936
	
	WITH [ViprBase] AS
	(
		SELECT
			[UMR]=			RTRIM([Binder_UMR]), 
			[CER]= 			RTRIM([References_CertificateReference]),
			[CHCR]=			RTRIM([References_ClaimReference]),
			[RCC-C]=		NULLIF(RTRIM([ContractDetails_RiskCode]), ''),
			[CRRL]=			NULLIF(NULLIF([LocationOfRisk_Country], 'NA'), 'WW'),
			[TD]=			CONVERT(DATETIME, [User_ProductionMonth]),--[UploadDate],--DATEFROMPARTS(Vipr.[Period_YearFrom], Vipr.[Period_MonthFrom], 1),
			[COCCY]=		[ContractDetails_OriginalCurrency],
			[DMC]=			[InsuredDetails_Country],
			[DOL]=			[ClaimDetails_DateOfLossFrom],
			[CND]=			CONVERT(VARCHAR, NULLIF([ClaimDetails_DateClaimMade], '9999-01-01'), 112),
			[CLL]=			NULLIF(NULLIF(NULLIF([LocationOfLoss_Country], 'WW'), 'NA'), 'TBA'),
			[CLN]=			NULLIF(REPLACE(ISNULL(NULLIF([ClaimDetails_ClaimantName], ''), [InsuredDetails_FullNameOrCompanyName]), '"', ''), ''),
			[CST]=			CASE 
							WHEN Vipr.[TransactionDetailsOriginalCurrency_Reserve_Indemnity] <> 0 OR Vipr.[TransactionDetailsOriginalCurrency_Reserve_Fees] <> 0 THEN 'Open' 
							WHEN Vipr.[ClaimDetails_ClaimStatus] IN ('C','Closed') THEN 'Closed' 
							ELSE 'Open' 
							END,
			[CPTD-I-O]=		-(ISNULL(Vipr.[TransactionDetailsOriginalCurrency_PaidThisMonth_Indemnity], 0) + ISNULL(Vipr.[TransactionDetailsOriginalCurrency_PreviouslyPaid_Indemnity], 0)),
			[CPTD-F-O]=		-(ISNULL(Vipr.[TransactionDetailsOriginalCurrency_PaidThisMonth_Fees], 0) + ISNULL(Vipr.[TransactionDetailsOriginalCurrency_PreviouslyPaid_Fees], 0)),
			[COS-I-O]=		-Vipr.[TransactionDetailsOriginalCurrency_Reserve_Indemnity],
			[COS-F-O]=		-Vipr.[TransactionDetailsOriginalCurrency_Reserve_Fees],
			[SSY]=			'VIPR',
			[LDL]=			NULLIF(REPLACE([ClaimDetails_LossDescription],'"',''), ''),
			[UploadDate],
			[User_ProductionMonth] = CONVERT(DATETIME, [User_ProductionMonth])
		FROM [AW_SRC].[Vipr_Warehouse].[Bordereaux_LloydsClaim] Vipr 
	),	
	[ViprAggregate] AS
	(
		SELECT	[UMR],
				[CER],
				[CHCR],
				[RCC-C],
				[CRRL],
				[TD],
				[COCCY],
				[DMC],
				[DOL],
				[CND],
				[CLL],
				[CLN],
				[CST],
				[CPTD-I-O]=		SUM([CPTD-I-O]),
				[CPTD-F-O]=		SUM([CPTD-F-O]),
				[COS-I-O]=		SUM([COS-I-O]),
				[COS-F-O]=		SUM([COS-F-O]),
				[SSY],
				[LDL],
				[UploadDate],
				[User_ProductionMonth]
		FROM	[ViprBase]
		GROUP BY 
				[UMR],
				[CER],
				[CHCR],
				[RCC-C],
				[CRRL],
				[TD],
				[COCCY],
				[DMC],
				[DOL],
				[CND],
				[CLL],
				[CLN],
				[CST],
				[SSY],
				[LDL],
				[UploadDate],
				[User_ProductionMonth]
	),
	[ViprLastValueIgnoreNullStep1] AS
	(
		SELECT	[UMR], 
				[CER],
				[CHCR],
				[RCC-C]=		CONVERT(VARCHAR, Vipr.[UploadDate], 112) + CONVERT(VARCHAR, Vipr.[User_ProductionMonth], 112) + '@IGNORENULLS@' + [RCC-C],
				[CRRL]=			CONVERT(VARCHAR, Vipr.[UploadDate], 112) + CONVERT(VARCHAR, Vipr.[User_ProductionMonth], 112) + '@IGNORENULLS@' + [CRRL],
				[TD],
				[COCCY],
				[DMC]=			CONVERT(VARCHAR, Vipr.[UploadDate], 112) + CONVERT(VARCHAR, Vipr.[User_ProductionMonth], 112) + '@IGNORENULLS@' + [DMC],
				[DOL]=			CONVERT(VARCHAR, Vipr.[UploadDate], 112) + CONVERT(VARCHAR, Vipr.[User_ProductionMonth], 112) + '@IGNORENULLS@' + CONVERT(VARCHAR, [DOL], 112),
				[CND]=			CONVERT(VARCHAR, Vipr.[UploadDate], 112) + CONVERT(VARCHAR, Vipr.[User_ProductionMonth], 112) + '@IGNORENULLS@' + CONVERT(VARCHAR, [CND], 112),
				[CLL]=			CONVERT(VARCHAR, Vipr.[UploadDate], 112) + CONVERT(VARCHAR, Vipr.[User_ProductionMonth], 112) + '@IGNORENULLS@' + [CLL],
				[CLN]=			CONVERT(VARCHAR, Vipr.[UploadDate], 112) + CONVERT(VARCHAR, Vipr.[User_ProductionMonth], 112) + '@IGNORENULLS@' + [CLN],
				[CST]=			CONVERT(VARCHAR, Vipr.[UploadDate], 112) + CONVERT(VARCHAR, Vipr.[User_ProductionMonth], 112) + '@IGNORENULLS@' + [CST],
				[CPTD-I-O]=		CONVERT(VARCHAR, Vipr.[UploadDate], 112) + CONVERT(VARCHAR, Vipr.[User_ProductionMonth], 112) + '@IGNORENULLS@' + CONVERT(VARCHAR, [CPTD-I-O]),
				[CPTD-F-O]=		CONVERT(VARCHAR, Vipr.[UploadDate], 112) + CONVERT(VARCHAR, Vipr.[User_ProductionMonth], 112) + '@IGNORENULLS@' + CONVERT(VARCHAR, [CPTD-F-O]),
				[COS-I-O]=		CONVERT(VARCHAR, Vipr.[UploadDate], 112) + CONVERT(VARCHAR, Vipr.[User_ProductionMonth], 112) + '@IGNORENULLS@' + CONVERT(VARCHAR, [COS-I-O]),
				[COS-F-O]=		CONVERT(VARCHAR, Vipr.[UploadDate], 112) + CONVERT(VARCHAR, Vipr.[User_ProductionMonth], 112) + '@IGNORENULLS@' + CONVERT(VARCHAR, [COS-F-O]),
				[SSY],
				[LDL]=			CONVERT(VARCHAR, Vipr.[UploadDate], 112) + CONVERT(VARCHAR, Vipr.[User_ProductionMonth], 112)  + '@IGNORENULLS@' + [LDL]
		FROM [ViprAggregate] Vipr
	),	
	[ViprLastValueIgnoreNullStep2] AS
	(
		SELECT	[UMR],
				[CER],
				[CHCR],
				MAX([RCC-C]) [RCC-C],
				MAX([CRRL]) [CRRL],
				MAX([TD]) [TD],
				[COCCY],
				MAX([DMC]) [DMC],
				MAX([DOL]) [DOL],
				MAX([CND]) [CND],
				MAX([CLL]) [CLL],
				MAX([CLN]) [CLN],
				MAX([CST]) [CST],
				MAX([CPTD-I-O]) [CPTD-I-O],
				MAX([CPTD-F-O]) [CPTD-F-O],
				MAX([COS-I-O]) [COS-I-O],
				MAX([COS-F-O]) [COS-F-O],
				[SSY],
				MAX([LDL]) [LDL]
		FROM	[ViprLastValueIgnoreNullStep1]
		GROUP BY 
				[UMR],
				[CER],
				[CHCR],
				[COCCY],
				[SSY]
	),
	[ViprLatestUpload] AS
	(
		SELECT	[UMR],
				[CER],
				[CHCR],
				SUBSTRING([RCC-C], CHARINDEX('@IGNORENULLS@', [RCC-C], 1) + LEN('@IGNORENULLS@'), 1000) [RCC-C],
				SUBSTRING([CRRL], CHARINDEX('@IGNORENULLS@', [CRRL], 1) + LEN('@IGNORENULLS@'), 1000) [CRRL],
				[TD],
				[COCCY],
				SUBSTRING([DMC], CHARINDEX('@IGNORENULLS@', [DMC], 1) + LEN('@IGNORENULLS@'), 1000) [DMC],
				CONVERT(DATETIME, SUBSTRING([DOL], CHARINDEX('@IGNORENULLS@', [DOL], 1) + LEN('@IGNORENULLS@'), 1000), 112) [DOL],
				CONVERT(DATETIME, SUBSTRING([CND], CHARINDEX('@IGNORENULLS@', [CND], 1) + LEN('@IGNORENULLS@'), 1000), 112) [CND],
				SUBSTRING([CLL], CHARINDEX('@IGNORENULLS@', [CLL], 1) + LEN('@IGNORENULLS@'), 1000) [CLL],
				SUBSTRING([CLN], CHARINDEX('@IGNORENULLS@', [CLN], 1) + LEN('@IGNORENULLS@'), 1000) [CLN],
				SUBSTRING([CST], CHARINDEX('@IGNORENULLS@', [CST], 1) + LEN('@IGNORENULLS@'), 1000) [CST],
				CONVERT(NUMERIC(19,4), SUBSTRING([CPTD-I-O], CHARINDEX('@IGNORENULLS@', [CPTD-I-O], 1) + LEN('@IGNORENULLS@'), 1000), 112) [CPTD-I-O],
				CONVERT(NUMERIC(19,4), SUBSTRING([CPTD-F-O], CHARINDEX('@IGNORENULLS@', [CPTD-F-O], 1) + LEN('@IGNORENULLS@'), 1000), 112) [CPTD-F-O],
				CONVERT(NUMERIC(19,4), SUBSTRING([COS-I-O], CHARINDEX('@IGNORENULLS@', [COS-I-O], 1) + LEN('@IGNORENULLS@'), 1000), 112) [COS-I-O],
				CONVERT(NUMERIC(19,4), SUBSTRING([COS-F-O], CHARINDEX('@IGNORENULLS@', [COS-F-O], 1) + LEN('@IGNORENULLS@'), 1000), 112) [COS-F-O],
				[SSY],
				SUBSTRING([LDL], CHARINDEX('@IGNORENULLS@', [LDL], 1) + LEN('@IGNORENULLS@'), 1000) [LDL],
				[latestUpload]=	RANK() OVER (PARTITION BY [UMR]/*, Vipr.[References_ClaimReference] each upload is for entire UMR*/ ORDER BY [TD] DESC)
		FROM	[ViprLastValueIgnoreNullStep2]
		
	),
	[PolicyDet] AS --We only really need this to link DeclarationsList via OSND
	(	
		SELECT * FROM
			(
				SELECT	
					 [IsLead]
					,[TransferringLogic]
					,[UMR]
					,[CTT]
					,[RIT]
					,[LOD/RAD]
					,[RCC-P]
					,[PRRL]
					,[POCCY]
					,[PSCCY]
					,[YOA]
					,[INC]
					,[EXP]
					,[DMC]
					,[UWL]
					,rn_umr=    ROW_NUMBER() OVER (PARTITION BY [UMR] ORDER BY CONVERT(DATETIME, SUBSTRING([SNAD], 9, 10), 103), LEFT([SNAD], 5), RIGHT([SNAD], 2)) --Order by LPSO date
					,rn_umr_ccy_dmc=ROW_NUMBER() OVER (PARTITION BY [UMR], [POCCY], [DMC] ORDER BY CONVERT(DATETIME, SUBSTRING([SNAD], 9, 10), 103), LEFT([SNAD], 5), RIGHT([SNAD], 2))
				FROM	[lp7].[Premiums] prems
				WHERE	prems.[IsLead] = 1
				AND		prems.[IsTransferring] = 1
		) pd
		WHERE rn_umr_ccy_dmc=1
	)

	INSERT INTO [lp7].[Declaration_Claims]
		(
			[InsertDatetime],
			[IsTransferring],
			[TransferringLogic],
			[IsLead],
			[UMR],
			[CER],
			[CHCR],
			[SYN],
			[CTT],
			[RCC-C],
			[CRRL],
			[TD],
			[COCCY],
			[CSCCY],
			[DMC],
			[CLI],
			[DOL],
			[CND],
			[CAT],
			[CLL],
			[CLN],
			[CDOB],
			[CLMC],
			[CLA],
			[CST],
			[CRD],
			[CPTD-I-S],
			[CPTD-F-S],
			[COS-I-S],
			[COS-F-S],
			[CIN-I-S],
			[CIN-F-S],
			[SSY],
			[LDL]
		)
	SELECT
		[InsertDatetime] = @dtGetDate,
		[IsTransferring],
		[TransferringLogic],
		[IsLead],
		[UMR],
		[CER],
		[CHCR],
		[SYN],
		[CTT],
		[RCC-C],
		[CRRL],
		[TD],
		[COCCY],
		[CSCCY],
		[DMC],
		[CLI],
		[DOL],
		[CND],
		[CAT],
		[CLL],
		[CLN],
		[CDOB],
		[CLMC],
		[CLA],
		[CST],
		[CRD],
		[CPTD-I-S],
		[CPTD-F-S],
		[COS-I-S],
		[COS-F-S],
		[CIN-I-S] = ROUND(ISNULL([CPTD-I-S], 0), 4) + ROUND(ISNULL([COS-I-S], 0), 4),
		[CIN-F-S] = ROUND(ISNULL([CPTD-F-S], 0), 4) + ROUND(ISNULL([COS-F-S], 0), 4),
		[SSY],
		[LDL]
	FROM
	(	
		SELECT
			[Islead]=		PolicyDet.[Islead],
			[IsTransferring] =	CASE 
								WHEN PolicyDet.[TransferringLogic] = 'DeclarationsList T' THEN 1
								WHEN PolicyDet.[TransferringLogic] = 'DeclarationsList N' THEN 0
								END,
			[TransferringLogic]=	CASE WHEN PolicyDet.[TransferringLogic] LIKE 'DeclarationsList%' THEN PolicyDet.[TransferringLogic] END,
			[UMR]=			COALESCE(Vipr.[UMR], '{NONE}'), 
			[CER]= 			ISNULL(Vipr.[CER], '0'),
			[CHCR]=			Vipr.[CHCR],
			[SYN]=			'2232',
			[CTT]=			ISNULL(PolicyDet.[CTT], 'DR'),
			[RCC-C]=		COALESCE(Vipr.[RCC-C], PolicyDet.[RCC-P], '{ZZ}'),
			[CRRL]=			COALESCE(Vipr.[CRRL], Vipr.[DMC], PolicyDet.[DMC], '{Z}'),
			[TD]=			Vipr.[TD],--DATEFROMPARTS(Vipr.[Period_YearFrom], Vipr.[Period_MonthFrom], 1),
			[COCCY]=		ISNULL(Vipr.[COCCY],'{Z}'),
			[CSCCY]=		PolicyDet.[PSCCY],
			[DMC]=			COALESCE(Vipr.[DMC], PolicyDet.[DMC], '{Z}'),
			[CLI]=			'N',
			[DOL]=			COALESCE(Vipr.[DOL], '9999-01-01'),
			[CND]=			COALESCE(Vipr.[CND], '9999-01-01'),
			[CAT]=			'',
			[CLL]=			COALESCE(Vipr.[CLL], /*NULLIF(NULLIF(NULLIF(Vipr.[LocationOfRisk_Country], 'WW'), 'NA'), 'TBA'),*/ '{Z}') ,
			[CLN]=			ISNULL(NULLIF(Vipr.[CLN], ''), '{NONE}'),
			[CDOB]=			'9999-01-01', 
			[CLMC]=			'{Z}',
			[CLA]=			'',	
			[CST]=			Vipr.[CST],
			[CRD]=			NULL,
			[CPTD-I-S]=		Vipr.[CPTD-I-O] * RoeOC.[ExchangeRate] / RoeSC.[ExchangeRate],
			[CPTD-F-S]=		Vipr.[CPTD-F-O] * RoeOC.[ExchangeRate] / RoeSC.[ExchangeRate],
			[COS-I-S]=		Vipr.[COS-I-O] * RoeOC.[ExchangeRate] / RoeSC.[ExchangeRate],
			[COS-F-S]=		Vipr.[COS-F-O] * RoeOC.[ExchangeRate] / RoeSC.[ExchangeRate],
			[SSY]=			'VIPR',
			[LDL]=			ISNULL(Vipr.[LDL], ''),
			--find the earliest SNAD, preferably with the same Original Currency and Domicile Country
			[row_picker]=	ROW_NUMBER() OVER (PARTITION BY --Vipr.[InternalReference], 
															Vipr.[UMR],
															Vipr.[CER],
															Vipr.[CHCR],
															Vipr.[RCC-C],
															Vipr.[CRRL],
															vipr.[COCCY],
															Vipr.[TD]
												ORDER BY CASE WHEN Vipr.[COCCY] = PolicyDet.[POCCY] THEN 1 ELSE 2 END, CASE WHEN Vipr.[DMC] = PolicyDet.[DMC] THEN 1 ELSE 2 END, rn_umr)
		FROM [ViprLatestUpload] Vipr 
		JOIN PolicyDet ON Vipr.[UMR] = PolicyDet.[UMR]
		LEFT JOIN [EDW_PREPROD].[dbo].[LOOKUP_GENIUS_CURRENCYRATES] RoeOC ON RoeOC.[ISOCode] COLLATE DATABASE_DEFAULT = Vipr.[COCCY] AND RoeOC.[ExchangeRateDate] = CONVERT(CHAR(7), Vipr.[TD], 111)
		LEFT JOIN [EDW_PREPROD].[dbo].[LOOKUP_GENIUS_CURRENCYRATES] RoeSC ON RoeSC.[ISOCode] COLLATE DATABASE_DEFAULT = PolicyDet.[PSCCY] AND RoeSC.[ExchangeRateDate] = CONVERT(CHAR(7), Vipr.[TD], 111)
		WHERE Vipr.[latestUpload] = 1
	) decs
	WHERE	[row_picker] = 1
	ORDER BY UMR, CER

	SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
	
	--If claim details not found in VIPR then replicate from the Declarations
	INSERT INTO [lp7].[Declaration_Claims]
		(
			[InsertDatetime],
			[IsTransferring],
			[TransferringLogic],
			[IsLead],
			[UMR],
			[CER],
			[CHCR],
			[SYN],
			[CTT],
			[RCC-C],
			[CRRL],
			[TD],
			[COCCY],
			[CSCCY],
			[DMC],
			[CLI],
			[DOL],
			[CND],
			[CAT],
			[CLL],
			[CLN],
			[CDOB],
			[CLMC],
			[CLA],
			[CST],
			[CRD],
			[CPTD-I-S],
			[CPTD-F-S],
			[COS-I-S],
			[COS-F-S],
			[CIN-I-S],
			[CIN-F-S],
			[SSY],
			[LDL]
		)
	SELECT 
		[InsertDatetime] = @dtGetDate,
		[IsTransferring],
		[TransferringLogic],
		[IsLead],
		[UMR],
		[CER],
		[CHCR],
		[SYN],
		[CTT],
		[RCC-C],
		[CRRL],
		[TD],
		[COCCY],
		[CSCCY],
		[DMC],
		[CLI],
		[DOL],
		[CND],
		[CAT],
		[CLL],
		[CLN],
		[CDOB],
		[CLMC],
		[CLA],
		[CST],
		[CRD],
		SUM([CPTT-I-S]),
		SUM([CPTT-F-S]),
		SUM([COS-I-S]),
		SUM([COS-F-S]),
		SUM([CIN-I-S]),
		SUM([CIN-F-S]),
		[SSY],
		[LDL]
	FROM
	(
		SELECT
			[IsTransferring],
			[TransferringLogic],
			[IsLead],
			[UMR],
			[CER] = [COR],
			[CHCR] = [COR],
			[SYN],
			[CTT],
			[RCC-C],
			[CRRL],
			[TD],
			[COCCY],
			[CSCCY],
			[DMC],
			[CLI],
			[DOL],
			[CND],
			[CAT],
			[CLL],
			[CLN],
			[CDOB],
			[CLMC],
			[CLA],
			[CST],
			[CRD],
			SUM([CPTT-I-S]) OVER (PARTITION BY [UMR], [COR], [COCCY], [CSCCY] ORDER BY [TD]) [CPTT-I-S],
			SUM([CPTT-F-S]) OVER (PARTITION BY [UMR], [COR], [COCCY], [CSCCY] ORDER BY [TD]) [CPTT-F-S],
			SUM([COS-I-S]) OVER (PARTITION BY [UMR], [COR], [COCCY], [CSCCY] ORDER BY [TD]) [COS-I-S],
			SUM([COS-F-S]) OVER (PARTITION BY [UMR], [COR], [COCCY], [CSCCY] ORDER BY [TD]) [COS-F-S],
			SUM([CIN-I-S]) OVER (PARTITION BY [UMR], [COR], [COCCY], [CSCCY] ORDER BY [TD]) [CIN-I-S],
			SUM([CIN-F-S]) OVER (PARTITION BY [UMR], [COR], [COCCY], [CSCCY] ORDER BY [TD]) [CIN-F-S],
			[SSY],
			[LDL]
		FROM	[lp7].[Claims]
		WHERE	[MOP] <> 'OM'
		AND		[IsLead] = 1
		AND NOT [UMR] IN
			(SELECT [UMR] FROM [lp7].[Declaration_Claims])
		) openbox
	GROUP BY 
		[IsTransferring],
		[TransferringLogic],
		[IsLead],
		[UMR],
		[CER],
		[CHCR],
		[SYN],
		[CTT],
		[RCC-C],
		[CRRL],
		[TD],
		[COCCY],
		[CSCCY],
		[DMC],
		[CLI],
		[DOL],
		[CND],
		[CAT],
		[CLL],
		[CLN],
		[CDOB],
		[CLMC],
		[CLA],
		[CST],
		[CRD],
		[SSY],
		[LDL]
	
	SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
	
	UPDATE STATISTICS [lp7].[Declaration_Claims]

	------------------------Validation Errors--------------------------------------

		
	UPDATE	clms
	SET		clms.[CRRL]=	prdmnt.[CRRL],
			clms.[RCC-C]=	prdmnt.[RCC-C],
			clms.[DMC]=		prdmnt.[DMC],
			clms.[CLN]=		prdmnt.[CLN],
			clms.[DOL]=		prdmnt.[DOL],
			clms.[LDL]=		prdmnt.[LDL]
	FROM	[lp7].[Declaration_Claims] clms
	JOIN
		(
			SELECT	[UMR],
					[CHCR],
					[CRRL],
					[RCC-C],
					[DMC],
					[CLN],
					[DOL],
					[LDL],
					ROW_NUMBER() OVER (PARTITION BY [UMR], [CHCR] ORDER BY SUM((ISNULL([CIN-I-S], 0) + ISNULL([CIN-F-S], 0)) * RoeOC.[ExchangeRate]) DESC, [CRRL]) [predominantFil1]
			FROM	[lp7].[Declaration_Claims] clms
			LEFT JOIN [EDW_PREPROD].[dbo].[LOOKUP_GENIUS_CURRENCYRATES] RoeOC ON RoeOC.[ISOCode] COLLATE DATABASE_DEFAULT = clms.[COCCY] AND RoeOC.[ExchangeRateDate] = '*CURRENT'
			WHERE	clms.[RCC-C] <> '{Z}'
			GROUP BY [UMR],
					[CHCR],
					[CRRL],
					[RCC-C],
					[DMC],
					[CLN],
					[DOL],
					[LDL]
		) prdmnt ON clms.[UMR] = prdmnt.[UMR] AND clms.[CHCR] = prdmnt.[CHCR] AND prdmnt.[predominantFil1] = 1 


	------------------------------- Transferring Triage ------------------------------------------------

	UPDATE		clms
	SET			[IsTransferring] = ISNULL(rrl.[European Economic Area Member_Code],	dmc.[European Economic Area Member_Code]),
				[TransferringLogic] = 'CRRL/DMC'
	FROM		[lp7].[Declaration_Claims] clms
	LEFT JOIN	[MDS].[mdm].[Country] rrl ON rrl.[ISO Alpha-2 Code] = clms.[CRRL]
	LEFT JOIN	[MDS].[mdm].[Country] dmc ON dmc.[ISO Alpha-2 Code] = clms.[DMC]
	WHERE		clms.[IsTransferring] IS NULL
	AND NOT		ISNULL(rrl.[European Economic Area Member_Code],	dmc.[European Economic Area Member_Code]) IS NULL

	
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
		@pn_max_external_event_id  = @vn_max_event_id
						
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
        @pn_max_processed_event_id = @vn_max_event_id
            
	/*Log error in error_log table */

    EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
        @object_name = @vs_object_name, @user_message = @vs_user_message,
        @status = 0, @remedy = 'Contact EDW team'

	/*Raise error to SQL Agent*/
	RAISERROR ( @vs_user_message, @vn_error_severity, @vn_error_state )

END CATCH	

