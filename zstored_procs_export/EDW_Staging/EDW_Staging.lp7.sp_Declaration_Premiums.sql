-- Database: EDW_Staging
-- Schema: lp7
-- Procedure: sp_Declaration_Premiums


--exec [lp7].[sp_Declaration_Premiums] '2021-04-03'
--EXEC [lp7].[sp_ActiveTriage] '2020-12-30'
CREATE PROCEDURE [lp7].[sp_Declaration_Premiums]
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
	--------------------------------------------------------------------------------------------

	SET NOCOUNT ON
	SET ANSI_WARNINGS OFF
		
	TRUNCATE TABLE [lp7].[Declaration_Premiums];

	WITH ViprBase AS
	(
			SELECT	[UMR] = [Binder_UMR],
					[MasterPolicyReference] = [User_MasterPolicyReference],
					[CertificateRef] = [Ref_CertificateRef],
					[RiskCode] = [ClassOfBusinessAtLeastOneToBeShown_RiskCode],
					[RegulatoryRiskLocation] = [LocationOfRisk_Country],
					[YearOfAccount] = [LloydsRef_YearOfAccount],
					[InceptionDate] = [RiskDetails_RiskInceptionDate],
					[ExpiryDate] = [RiskDetails_RiskExpiryDate],
					[OriginalCurrency] = [Transaction_OriginalCurrency_OriginalCurrency],
					[InsuredName] = [InsuredOrReinsuredIfReinsurance_FullNameLastNameOrCompanyName],
					[InsuredCountry] = [InsuredOrReinsuredIfReinsurance_Country],
					[InsuredAddress] = [InsuredOrReinsured_FurtherDetails_Address],
					[InsuredPostCode] = [InsuredOrReinsured_FurtherDetails_PostcodeZipCodeOrSimilar],
					[DeductibleCurrency] = [Deductible_Currency],
					[DeductibleAmount] = [Deductible_Amount],
					[SumInsuredCurrency] = [SumInsured_Currency],
					[SumInsuredAmount] = [SumInsured_Amount],
					[PremiumType] = [Transaction_TransactionType_OriginalPremiumEtc],
					[GrossPremiumOriginalCurrency] = [Transaction_OriginalCurrency_GrossPremiumPaidThisTime],
					[NetPremiumOriginalCurrency] = [FinalNetPremium_FinalNetPremiumOriginalCurrency],
					[CommissionOriginalCurrency] = [Transaction_OriginalCurrency_CommissionAmount],
					[TypeOfInsurance] = [Type_TypeOfInsurance],
					[BordereauPeriod] = [UploadDate], --DATEFROMPARTS([Period_YearFrom], [Period_MonthFrom], 1),
					[SSY]= 'VIPR'
			FROM	[AW_SRC].[Vipr_Warehouse].[Bordereaux_LloydsPremium]
			WHERE	[linetype] = 'Written'
		
			UNION ALL

			SELECT	[UMR] = [Binder_UMR],
					[MasterPolicyReference] = [Data_Masterpolicyref],
					[CertificateRef] = [Data_Declarationref],
					[RiskCode] = [Data_Sectionclassriskcode],
					[RegulatoryRiskLocation] = COALESCE([Data_Riskcountry],[Data_Insureddomicile]),
					[YearOfAccount] = [Data_Yearofaccount],
					[InceptionDate] = [Data_Inceptiondate],
					[ExpiryDate] = [Data_Expirydate],
					[OriginalCurrency] = [Data_Originalcurrencycode],
					[InsuredName] = [Data_Insuredname],
					[InsuredCountry] = [Data_Insureddomicile],
					[InsuredAddress] = NULLIF(ISNULL([Data_Addressline1] + ',','')+ISNULL([Data_Addressline2] + ',','')+ISNULL([Data_Addressline3] + ',','')+ISNULL([Data_Addressline4],''), ''),
					[InsuredPostCode] = NULL,
					[DeductibleCurrency] = [Data_Originalcurrencycode],
					[DeductibleAmount] = CASE WHEN [Deductibleoriginalcurrency] > [Data_Policyexcessoriginalcurrency] THEN [Deductibleoriginalcurrency] ELSE [Data_Policyexcessoriginalcurrency] END,
					[SumInsuredCurrency] = [Data_Originalcurrencycode],
					[SumInsuredAmount] = [Data_Totalsuminsured],
					[PremiumType] = [Data_Newrenewalaprp],
					[GrossPremiumOriginalCurrency] = [Data_Awacpremiumgrossoriginalcurrency],
					[NetPremiumOriginalCurrency] = [Data_Awacpremiumnetoriginalcurrency],
					[CommissionOriginalCurrency] = [Data_Brokerageoriginalcurrency]+[Data_Coverholdercommissionoriginalcurrency],
					[TypeOfInsurance],					
					[BordereauPeriod] = [UploadDate], --DATEFROMPARTS([Period_YearFrom], [Period_MonthFrom], 1),
					[SSY]= 'VIPR'
			FROM	[AW_SRC].[Vipr_Warehouse].[Bordereaux_AlliedWorldPremium]
			WHERE	[linetype] = 'Written'

	),
	OpenboxBase AS (
		SELECT	[UMR],
				[MasterPolicyReference],
				[CertificateRef],
				[RiskCode],
				[RegulatoryRiskLocation],
				[YearOfAccount],
				[InceptionDate],
				[ExpiryDate],
				[OriginalCurrency],
				[InsuredName],
				[InsuredCountry],
				[InsuredAddress],
				[InsuredPostCode],
				[DeductibleCurrency],
				[DeductibleAmount],
				[SumInsuredCurrency],
				[SumInsuredAmount],
				[PremiumType],
				[GrossPremiumOriginalCurrency],
				[NetPremiumOriginalCurrency],
				[CommissionOriginalCurrency],
				[TypeOfInsurance],
				[BordereauPeriod],
				[SSY]
		FROM (
			SELECT	[UMR] = RTRIM(COALESCE(mpa.[sUMR], '{NONE}')), 
					[MasterPolicyReference] = mp.[sPolicyReference],
					[CertificateRef] =  COALESCE(ps.[sSectionReference], '{NONE}'),
					[RiskCode] = trc.[sCode],
					[RegulatoryRiskLocation] = RTRIM(COALESCE(NULLIF(rrl.[ISO Alpha-2 Code], ''), '{Z}')),
					[YearOfAccount] = YEAR(pol.[dtPeriodFrom]),
					[InceptionDate] = pol.[dtPeriodFrom],
					[ExpiryDate] = pol.[dtPeriodTo],
					[OriginalCurrency] = cur.[SCCY],
					[InsuredName] = ISNULL(pf.[sAccountContact], '{NONE}'), --[sAssuredName],
					[InsuredCountry] = COALESCE(dmc.[ISO Alpha-2 Code], '{Z}'),
					[InsuredAddress] = '',
					[InsuredPostCode] = '',
					[DeductibleCurrency] = ISNULL(REPLACE(deds.[SCCY], 'BEC', '{Z}'), '{Z}'),
					[DeductibleAmount] = ISNULL(deds.[Deductible], 0.0001),
					[SumInsuredCurrency] = ISNULL(REPLACE(sinc.[SCCY], 'BEC', '{Z}'), '{Z}'),
					[SumInsuredAmount] = ISNULL(ps.[nTSITIV], 0.0001),
					[PremiumType] = tpb.[sTypeOfPremiumBasis],
					[GrossPremiumOriginalCurrency] = ISNULL(NULLIF(pl.[dVersionGrossPremiumShareS], 0), pl.dVersionGrossPremiumShareW)* ( rs.[dSplitPC] * 0.01 * ISNULL(plci.[NAMOUNTPC] * 0.01, 1)),
					[NetPremiumOriginalCurrency] = ISNULL(NULLIF(pl.[dVersionNetPremiumShareS], 0), pl.[dVersionNetPremiumShareW]) * ( rs.[dSplitPC] * 0.01 * ISNULL(plci.[NAMOUNTPC] * 0.01, 1)),
					[CommissionOriginalCurrency] = (COALESCE(NULLIF(pl.[dVersionGrossPremiumShareS], 0), pl.dVersionGrossPremiumShareW, 0) - COALESCE(NULLIF(pl.[dVersionNetPremiumShareS], 0), pl.[dVersionNetPremiumShareW], 0))* ( rs.[dSplitPC] * 0.01 * ISNULL(plci.[NAMOUNTPC] * 0.01, 1) ),
					[TypeOfInsurance] = CASE WHEN pa.[lReassuredContactKey] IS NULL THEN 'Direct' ELSE 'Reinsurance' END,
					[BordereauPeriod] = plci.[dtInstalmentInception],
					[SSY] = 'Openbox',
					RANK() OVER (PARTITION BY ps.[sSectionReference], trc.[lTypeOfRiskCodeKey] ORDER BY mp.[nVersion] DESC, mpa.[nVersion] DESC, pol.[nVersion] DESC, pa.[nVersion] DESC) latest_usm
			FROM	(SELECT DISTINCT [UMR] FROM [lp7].[MasterList_Concise] WHERE [TransStatus] <> 'N') mstr 
			JOIN [AW_SRC].[openbox_insight].[PolicyActivity] mpa ON mpa.[sUMR] = mstr.[UMR] 
			JOIN [AW_SRC].[openbox_insight].[Policy] mp ON mp.[lPolicyKey] = mpa.[lPolicyKey]
			JOIN [AW_SRC].[openbox_insight].[Policy] pol ON pol.[lMasterPolicyKey] = mpa.[lPolicyKey]
			JOIN [AW_SRC].[openbox_insight].[PolicyFolder] pf ON pf.[lPolicyFolderKey] = pol.[lPolicyFolderKey]
			JOIN [AW_SRC].[openbox_insight].[TypeOfMasterPolicy] tmpol ON tmpol.[lTypeOfMasterPolicyKey] = pf.lTypeOfMasterPolicyKey
			JOIN [AW_SRC].[openbox_insight].[PolicyActivity] pa ON pa.[lPolicyKey] = pol.[lPolicyKey]-- ps.[lPolicyActivityKey]
			JOIN [AW_SRC].[openbox_insight].[PolicySection] ps ON ps.[lPolicyActivityKey] = pa.[lPolicyActivityKey] --pol.[lPolicyKey]
			JOIN [AW_SRC].[openbox_insight].[PolicyLiability] pl ON pl.[lPolicySectionKey] = ps.[lPolicySectionKey] 
			LEFT JOIN [AW_SRC].[openbox_insight].[PolicyLiabilityCustomInstalment] plci ON plci.[lPolicyLiabilityKey] = pl.[lPolicyLiabilityKey]
			LEFT JOIN [AW_SRC].[openbox_insight].[currency] cur ON cur.[LCURRENCYKEY] = pl.[lLiabilityPremiumCcyKey]
			LEFT JOIN [AW_SRC].[openbox_insight].[PolicySectionRCCSplit] rs ON pl.lPolicySectionKey = rs.lPolicySectionKey
			LEFT JOIN [AW_SRC].[openbox_insight].[TypeOfRiskCode] trc ON trc.[lTypeOfRiskCodeKey] = rs.[lTypeOfRCCKey]
			LEFT JOIN 
				(
					SELECT	[lPolicySectionKey], 
							lmtc.[SCCY],
							CASE WHEN ISNULL(psl.[dExcessOf], 0) > ISNULL(psl.[dDeductible], 0) THEN psl.[dExcessOf] ELSE psl.[dDeductible] END [Deductible],
							ROW_NUMBER() OVER (PARTITION BY [lPolicySectionKey] ORDER BY CASE WHEN ISNULL(psl.[dExcessOf], 0) > ISNULL(psl.[dDeductible], 0) THEN psl.[dExcessOf] ELSE psl.[dDeductible] END DESC, lmtc.[SCCY]) dedspicker
					FROM	[AW_SRC].[openbox_insight].[PolicySectionLimit] psl 
					JOIN	[AW_SRC].[openbox_insight].[currency] lmtc ON lmtc.[LCURRENCYKEY] = psl.[lSLLimitCcyKey]
					WHERE	psl.[bExposureIncluded] = -1
				) deds ON deds.[lPolicySectionKey] = ps.[lPolicySectionKey] AND deds.[dedspicker] = 1
			LEFT JOIN [AW_SRC].[openbox_insight].[TypeOfPremiumBasis] tpb ON pl.[lTypeOfPremiumBasisKey] = tpb.[lTypeOfPremiumBasisKey]			
			LEFT JOIN [AW_SRC].[openbox_insight].[ZoneCountry] rel on rel.[lCountryKey] = ps.[lTypeOfGeographicAreaKey]
			LEFT JOIN [MDS].[mdm].[Location] rl ON rl.[Code] COLLATE DATABASE_DEFAULT = rel.[sCountry]
			LEFT JOIN [MDS].[mdm].[Country] rrl ON rrl.[ID] = rl.[Country_ID]
			LEFT JOIN [AW_SRC].[openbox_insight].[ZoneCountry] adl on adl.[lCountryKey] = pol.[lAssuredDomicileKey]
			LEFT JOIN [MDS].[mdm].[Location] dmcl ON dmcl.[Code] COLLATE DATABASE_DEFAULT = adl.[sCountry]
			LEFT JOIN [MDS].[mdm].[Country] dmc ON dmc.[ID] = dmcl.[Country_ID]
			LEFT JOIN [AW_SRC].[openbox_insight].[currency] sinc ON sinc.[LCURRENCYKEY] = ps.[lTreatyProRataAccountCurrencyKey]
			WHERE ISNULL(tmpol.[sTypeOfMasterPolicy], 'Open Market') != 'Open Market'
		) openbox_decs
		WHERE latest_usm = 1
		AND NOT [UMR] in 
		(
			SELECT	[UMR] = [Binder_UMR]
			FROM	[AW_SRC].[Vipr_Warehouse].[Bordereaux_LloydsPremium]
			WHERE	[linetype] = 'Written'
			UNION ALL
			SELECT	[UMR] = [Binder_UMR]
			FROM	[AW_SRC].[Vipr_Warehouse].[Bordereaux_AlliedWorldPremium]
			WHERE	[linetype] = 'Written'
		)
	),
	DecsBaseUnion AS
	(
		SELECT	[UMR],
				[MasterPolicyReference],
				[CertificateRef],
				[RiskCode],
				[RegulatoryRiskLocation],
				[YearOfAccount],
				[InceptionDate],
				[ExpiryDate],
				[OriginalCurrency],
				[InsuredName],
				[InsuredCountry],
				[InsuredAddress],
				[InsuredPostCode],
				[DeductibleCurrency],
				[DeductibleAmount],
				[SumInsuredCurrency],
				[SumInsuredAmount],
				[PremiumType],
				[GrossPremiumOriginalCurrency],
				[NetPremiumOriginalCurrency],
				[CommissionOriginalCurrency],
				[TypeOfInsurance],
				[BordereauPeriod],
				[SSY] 
		FROM	ViprBase
		UNION ALL
		SELECT	[UMR],
				[MasterPolicyReference],
				[CertificateRef],
				[RiskCode],
				[RegulatoryRiskLocation],
				[YearOfAccount],
				[InceptionDate],
				[ExpiryDate],
				[OriginalCurrency],
				[InsuredName],
				[InsuredCountry],
				[InsuredAddress],
				[InsuredPostCode],
				[DeductibleCurrency],
				[DeductibleAmount],
				[SumInsuredCurrency],
				[SumInsuredAmount],
				[PremiumType],
				[GrossPremiumOriginalCurrency],
				[NetPremiumOriginalCurrency],
				[CommissionOriginalCurrency],
				[TypeOfInsurance],
				[BordereauPeriod],
				[SSY] 
		FROM	OpenboxBase
	),
	Decs AS
	(
		SELECT  [PRRL]=	COALESCE(	rlocc.[ISO Alpha-2 Code] COLLATE DATABASE_DEFAULT, 
									rc.[ISO Alpha-2 Code] COLLATE DATABASE_DEFAULT, 
									riso2.[ISO Alpha-2 Code] COLLATE DATABASE_DEFAULT, riso.[Name] COLLATE DATABASE_DEFAULT),
				[DMC]=	CASE WHEN Decs.[InsuredCountry] IN ('XK','WW','') THEN NULL ELSE Decs.[InsuredCountry] END,
				[PMT]=	CASE 
						WHEN Decs.[PremiumType] IN ('RP', 'Cancelled Premium', 'Cancel', 'Renewal Reversal' ,'Premium Ristorno') OR SIGN(Decs.[GrossPremiumOriginalCurrency]) = -1 THEN 'RP' 
						WHEN Decs.[PremiumType] IN ('AP') THEN 'AP' 
						ELSE 'OP' 
						END,
				[CTT] = CASE Decs.[TypeOfInsurance] 
						WHEN 'Facultative Reinsurance' THEN 'FR' 
						WHEN 'Reinsurance' THEN 'XL'
						ELSE 'DR'
						END,
				Decs.*
		FROM	DecsBaseUnion Decs
		LEFT JOIN MDS.mdm.Location rloc ON rloc.Code COLLATE DATABASE_DEFAULT = Decs.[RegulatoryRiskLocation]
		LEFT JOIN MDS.mdm.Country rlocc ON rlocc.ID = rloc.Country_ID
		--LEFT JOIN MDS.mdm.Country rdloc ON rdloc.[Name] = SUBSTRING(COALESCE(dlocc.[Name], dc.[Name], diso.[Name]), 1 ,2)
		LEFT JOIN MDS.mdm.Country rc	ON rc.[Name] COLLATE DATABASE_DEFAULT = Decs.[RegulatoryRiskLocation]
		LEFT JOIN MDS.mdm.Country riso2	ON riso2.[ISO Alpha-2 Code] COLLATE DATABASE_DEFAULT = Decs.[RegulatoryRiskLocation]
		LEFT JOIN MDS.mdm.Country riso	ON riso.[ISO English Short Name] COLLATE DATABASE_DEFAULT = Decs.[RegulatoryRiskLocation]
	
	),
	PolicyDet AS --We only really need this to link MasterList via OSND and pick up Settlement Currnecy
	(	
		SELECT * FROM
			(
				SELECT	
					[IsLead]
					,[TransferringLogic]
					,[UMR]
					,[CTT]
					,[RCC-P]
					,[YOA]
					,[POCCY]
					,[PSCCY]
					,[INC]
					,[EXP]
					,[DMC]
					,[UWL]
					,rn_umr=    ROW_NUMBER() OVER (PARTITION BY [UMR] ORDER BY CONVERT(DATETIME, SUBSTRING([SNAD], 9, 10), 103), LEFT([SNAD], 5), RIGHT([SNAD], 2))--Order by LPSO date
					,rn_umr_ccy_dmc=ROW_NUMBER() OVER (PARTITION BY [UMR], [POCCY], [DMC] ORDER BY CONVERT(DATETIME, SUBSTRING([SNAD], 9, 10), 103), LEFT([SNAD], 5), RIGHT([SNAD], 2))
				FROM	[lp7].[Premiums] prems
				WHERE	1=1--prems.[IsLead] = 1 we need to load non-lead so we can check for unexpired certificates to determine if master is active
				AND		prems.[IsTransferring] = 1
				AND NOT [MOP] = 'OM'	
		) pd
		WHERE rn_umr_ccy_dmc=1
	)


	INSERT INTO	[lp7].[Declaration_Premiums]
		(
			[InsertDatetime],
			[IsTransferring],
			[TransferringLogic],
			[IsLead],
			[UMR],
			[CER],
			[SYN],
			[CTT],
			[RCC-P],
			[PRRL],
			[TD],
			[YOA],
			[INC],
			[EXP],
			[POCCY],
			[PSCCY],
			[PMT],
			[EFD],
			[INSN],
			[IDOB],
			[DMC],
			[INA],
			[INPC],
			[INN],
			[CRN],
			[DCCY],
			[DAMT],
			[SICCY],
			[SINS],
			[GPAR-O],
			[GP-O],
			[NPAR-O],
			[SSY]
		) 
	SELECT 
			[InsertDatetime] = @dtGetDate,
			[IsTransferring],
			[TransferringLogic],
			[IsLead],
			[UMR],
			[CER],
			[SYN],
			[CTT],
			[RCC-P],
			[PRRL],
			[TD],
			[YOA],
			[INC],
			[EXP],
			[POCCY],
			[PSCCY],
			[PMT],
			[EFD],
			[INSN],
			[IDOB],
			[DMC],
			[INA],
			[INPC],
			[INN],
			[CRN],
			[DCCY],
			[DAMT],
			[SICCY],
			[SINS],
			[GPAR-O],
			[GP-O],
			[NPAR-O],
			[SSY]
	FROM (
		SELECT	 [Islead]=		PolicyDet.[Islead]
				,[IsTransferring] =	CASE 
									WHEN PolicyDet.[TransferringLogic] = 'MasterList T' THEN 1
									WHEN PolicyDet.[TransferringLogic] = 'MasterList N' THEN 0
									END
				,[TransferringLogic]=	CASE WHEN PolicyDet.[TransferringLogic] LIKE 'MasterList%' THEN PolicyDet.[TransferringLogic] END
				,[UMR]=			RTRIM(COALESCE(Decs.[UMR], '{NONE}')) 
				,[CER]= 		RTRIM(ISNULL(Decs.[CertificateRef],'0'))
				,[SYN]=			'2232'
				,[CTT]=			COALESCE(Decs.[CTT], PolicyDet.[CTT], 'DR')
				,[RCC-P]=		COALESCE(RTRIM(Decs.[RiskCode]), PolicyDet.[RCC-P], '{ZZ}')
				,[PRRL]=		COALESCE(NULLIF(Decs.[PRRL], ''), '{Z}')
				,[TD]=			Decs.[BordereauPeriod]
				,[YOA]=			COALESCE(Decs.[YearOfAccount], PolicyDet.[YOA], 9999) 
				,[INC]=			COALESCE(Decs.[InceptionDate], PolicyDet.[INC], '9999-01-01')
				,[EXP]=			COALESCE(Decs.[ExpiryDate], PolicyDet.[EXP], '9999-01-01')
				,[POCCY]=		ISNULL(Decs.[OriginalCurrency],'{Z}')
				,[PSCCY]=		PolicyDet.[PSCCY]
				,[PMT]=			Decs.[PMT]
				,[EFD]=			NULL --needs to be Zero Length String in submission
				,[INSN]=		ISNULL(REPLACE(Decs.[InsuredName],'"',''),'{NONE}')
				,[IDOB]=		NULL --needs to be Zero Length String in submission
				,[DMC]=			COALESCE(Decs.[DMC], PolicyDet.[DMC], '{Z}')
				,[INA]=			REPLACE(Decs.[InsuredAddress],'"','')
				,[INPC]=		Decs.[InsuredPostCode]
				,[INN]=			'{NONE}'
				,[CRN]=			'{NONE}'
				,[DCCY]=		ISNULL(Decs.[DeductibleCurrency],'{Z}')
				,[DAMT]=		ISNULL(Decs.[DeductibleAmount],0)
				,[SICCY]=		ISNULL(Decs.[SumInsuredCurrency],'{Z}')
				,[SINS]=		ISNULL(Decs.[SumInsuredAmount],0)
				,[GPAR-O]=		ISNULL(Decs.[GrossPremiumOriginalCurrency],0)
				,[GP-O]=		ISNULL(Decs.[GrossPremiumOriginalCurrency],0)
				,[NPAR-O]=		ISNULL(Decs.[NetPremiumOriginalCurrency],0)
				,[SSY]=			Decs.[SSY]
				--find the earliest SNAD, preferably with the same Original Currency and Domicile Country
				,row_picker=	ROW_NUMBER() OVER (PARTITION BY Decs.[MasterPolicyReference], 
																Decs.[UMR],
																Decs.[CertificateRef],
																Decs.[RiskCode],
																Decs.[PRRL],
																Decs.[OriginalCurrency],
																Decs.[BordereauPeriod]
													ORDER BY CASE WHEN Decs.[OriginalCurrency] = PolicyDet.[POCCY] THEN 1 ELSE 2 END, CASE WHEN Decs.[DMC] = PolicyDet.[DMC] THEN 1 ELSE 2 END, rn_umr)
		FROM	Decs 
		JOIN	PolicyDet ON Decs.[UMR] = PolicyDet.[UMR] 
	) decs
	WHERE row_picker = 1
	ORDER BY UMR, CER
	
	SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

	UPDATE STATISTICS [lp7].[Declaration_Premiums]
	
	------------------------Validation Errors--------------------------------------

	UPDATE	prems
	SET		[INC] = DATEADD(YEAR, -1, [EXP])
	FROM	[lp7].[Declaration_Premiums] prems
	WHERE	[INC] >= [EXP]

		
	UPDATE	prems
	SET		prems.[INC]=		prdmnt.[INC],
			prems.[EXP]=		prdmnt.[EXP],
			prems.[PRRL]=		prdmnt.[PRRL],
			prems.[DMC]=		prdmnt.[DMC],
			prems.[INSN]=		prdmnt.[INSN],
			prems.[INA]=		prdmnt.[INA]
	FROM	[lp7].[Declaration_Premiums] prems
	JOIN
		(
			SELECT	[UMR],
					[CER],
					[INC],
					[EXP],
					[PRRL],
					[DMC],
					[INSN],
					[INA],
					ROW_NUMBER() OVER (PARTITION BY [UMR], [CER] ORDER BY SUM([GP-O] * RoeOC.[ExchangeRate]) DESC, [PRRL]) [predominantFil1]
			FROM	[lp7].[Declaration_Premiums] prems
			LEFT JOIN [EDW_PREPROD].[dbo].[LOOKUP_GENIUS_CURRENCYRATES] RoeOC ON RoeOC.[ISOCode] COLLATE DATABASE_DEFAULT = prems.[POCCY] AND RoeOC.[ExchangeRateDate] = '*CURRENT'
			WHERE	prems.[PRRL] <> '{Z}'
			AND		prems.[DMC] <> '{Z}'
			GROUP BY [UMR],
					[CER],
					[INC],
					[EXP],
					[PRRL],
					[DMC],
					[INSN],
					[INA]
		) prdmnt ON prems.[UMR] = prdmnt.[UMR] AND prems.[CER] = prdmnt.[CER] AND prdmnt.[predominantFil1] = 1 

		

	---------------------- Transferring Triage -----------------------------------

	UPDATE		prems
	SET			[IsTransferring] = ISNULL(rrl.[European Economic Area Member_Code],	dmc.[European Economic Area Member_Code]),
				[TransferringLogic] = 'PRRL/DMC'
	FROM		[lp7].[Declaration_Premiums] prems
	LEFT JOIN	[MDS].[mdm].[Country] rrl ON rrl.[ISO Alpha-2 Code] = prems.[PRRL]
	LEFT JOIN	[MDS].[mdm].[Country] dmc ON dmc.[ISO Alpha-2 Code] = prems.[DMC]
	WHERE		prems.[IsTransferring] IS NULL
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

