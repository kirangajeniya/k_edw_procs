-- Database: EIOPA
-- Schema: amlg
-- Procedure: spLoadClaim


CREATE PROCEDURE [amlg].[spLoadClaim]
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
	**		2022-0527	Colin Daley			SD-163509 updating join to use ATT_CLAIM_MVMT_TYPE_2_EDW as Genius no longer uses ATT_CLAIM_MVMT_TYPE_2 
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

		/*
		Set up variables
		*/
		DECLARE @PeriodStartDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), @dtPeriodStart, 112)),
				@PeriodEndDateKey INT = CONVERT(INT, CONVERT(VARCHAR(255), @dtPeriodEnd, 112)),
				@DataSourceKey INT = 1

		DECLARE @Today_src_Code VARCHAR(255)

		SELECT	@Today_src_Code = [src_Code] 
		FROM	[amlg].[dimDate] 
		WHERE	[DateKey] = 19000100

		/*
		Main Code
		*/
		
		TRUNCATE TABLE [tmpdb].[ClaimSource]

		INSERT INTO [tmpdb].[ClaimSource]
			(	
				[src_Code],
				[PolicyContract_src_Code],
				[ClaimDetail_src_Code],
				[OriginalCurrency_src_Code],
				[LedgerCode_HashValue],
				[solvency_II_regulatory_key],
				[AccountingDate_src_Code],
				[EdwDate_src_Code],
				[Participant_src_Code],
				[InternalCessionPercent],
				[ClaimsPaidExcLAEOrig],
				[LAEPaidOrig],
				[ExternalCedeClaimsPaidExcLAEOrig],
				[ExternalCedeLAEPaidOrig],
				[ClaimsPaidExcLAEUSD],
				[LAEPaidUSD],
				[ExternalCedeClaimsPaidExcLAEUSD],
				[ExternalCedeLAEPaidUSD],
				[OutstandingClaimsExcLAEOrig],
				[OutstandingLAEOrig],
				[ExternalCedeOutstandingClaimsExcLAEOrig],
				[ExternalCedeOutstandingLAEOrig],
				[OutstandingClaimsExcLAEUSD],
				[OutstandingLAEUSD],
				[ExternalCedeOutstandingClaimsExcLAEUSD],
				[ExternalCedeOutstandingLAEUSD]
			)
		SELECT	 
			CONVERT(VARCHAR(255), ISNULL(dc.[DIRECT_MSTR_PLCY_OID], '') +'|'+ COALESCE(dc.[STATSHEADERSEQ], dc.[audit_number], '') +'|'+ ISNULL(CONVERT(VARCHAR(255),dc.[STATSSECTIONSEQ]),'') +'|'+	ISNULL(CONVERT(VARCHAR(255),'no unique identifier'),'')) COLLATE DATABASE_DEFAULT [src_Code],
			CONVERT(VARCHAR(255), ISNULL(mp.[BE_ID], '$NOOID')) COLLATE DATABASE_DEFAULT [PolicyContract_src_Code],
			CONVERT(VARCHAR(255), ISNULL(clm.[BE_ID], '$NOOID')) COLLATE DATABASE_DEFAULT [ClaimDetail_src_Code],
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
			[solvency_II_regulatory_key],
			CONVERT(VARCHAR(255), dc.[REPORTING_DAY__OID]) COLLATE DATABASE_DEFAULT [AccountingDate_src_Code],	
			CONVERT(VARCHAR(255), dc.[ENTRY_DATE_DAY__OID]) COLLATE DATABASE_DEFAULT [EdwDate_src_Code],	
			CONVERT(VARCHAR(255), part.[PART_CD]) COLLATE DATABASE_DEFAULT [Participant_src_Code],		
			CONVERT(DECIMAL(18,8), [TRANSACTIONICP]) [InternalCessionPercent],
			CONVERT(DECIMAL(18,4), -CASE 
									WHEN ap.POLICY_SOURCE = 'GENIUS' 
									THEN	CASE 
											WHEN ISNULL(gnslookup.RevenueCode, '-9999') = 'LAE' 
											THEN 0
											ELSE dc.CLM_PD_ORIG
											END
									ELSE (ISNULL(dc.CLM_IND_PD_ORIG,0)+ISNULL(dc.[CLM_SUB_PD_ORIG],0)+ISNULL(dc.[CLM_SAL_PD_ORIG],0)) 
									END) [ClaimsPaidExcLAEOrig],
			CONVERT(DECIMAL(18,4), -CASE 
									WHEN ap.POLICY_SOURCE = 'GENIUS' 
									THEN	CASE 
											WHEN ISNULL(gnslookup.RevenueCode, '-9999') = 'LAE' 
											THEN dc.CLM_PD_ORIG
											ELSE 0
											END
									ELSE (ISNULL(dc.CLM_DEF_PD_ORIG,0)+ISNULL(dc.CLM_LIT_PD_ORIG,0)+ISNULL(dc.CLM_LEG_PD_ORIG,0)+ISNULL(dc.CLM_EXP_PD_ORIG,0)+ISNULL(dc.CLM_ALAE_PD_ORIG,0))
									END) [LAEPaidOrig],

			CONVERT(DECIMAL(18,4), -CASE 
									WHEN ap.POLICY_SOURCE = 'GENIUS' 
									THEN	CASE 
											WHEN ISNULL(gnslookup.RevenueCode, '-9999') = 'LAE' 
											THEN 0
											ELSE dc.CLM_PD_RI_ORIG
											END
									ELSE(ISNULL(dc.CLM_IND_PD_RI_ORIG,0)+ISNULL(dc.[CLM_SUB_PD_RI_ORIG],0)+ISNULL(dc.[CLM_SAL_PD_RI_ORIG],0))
									END*ISNULL([CalcShareMissingCedent], 1.0)) [ExternalCedeClaimsPaidExcLAEOrig],
			CONVERT(DECIMAL(18,4), -CASE 
									WHEN ap.POLICY_SOURCE = 'GENIUS' 
									THEN	CASE 
											WHEN ISNULL(gnslookup.RevenueCode, '-9999') = 'LAE' 
											THEN dc.CLM_PD_RI_ORIG
											ELSE 0
											END
									ELSE(ISNULL(dc.CLM_DEF_PD_RI_ORIG,0)+ISNULL(dc.CLM_LIT_PD_RI_ORIG,0)+ISNULL(dc.CLM_LEG_PD_RI_ORIG,0)+ISNULL(dc.CLM_EXP_PD_RI_ORIG,0)+ISNULL(dc.CLM_ALAE_PD_RI_ORIG,0))
									END*ISNULL([CalcShareMissingCedent], 1.0)) [ExternalCedeLAEPaidOrig],

			CONVERT(DECIMAL(18,4), -CASE 
									WHEN ap.POLICY_SOURCE = 'GENIUS' 
									THEN	CASE 
											WHEN ISNULL(gnslookup.RevenueCode, '-9999') = 'LAE' 
											THEN 0
											ELSE dc.CLM_PD_USD
											END
									ELSE (ISNULL(dc.CLM_IND_PD_USD,0)+ISNULL(dc.[CLM_SUB_PD_USD],0)+ISNULL(dc.[CLM_SAL_PD_USD],0))
									END) [ClaimsPaidExcLAEUSD],
			CONVERT(DECIMAL(18,4), -CASE 
									WHEN ap.POLICY_SOURCE = 'GENIUS' 
									THEN	CASE 
											WHEN ISNULL(gnslookup.RevenueCode, '-9999') = 'LAE' 
											THEN dc.CLM_PD_USD
											ELSE 0
											END
									ELSE (ISNULL(dc.CLM_DEF_PD_USD,0)+ISNULL(dc.CLM_LIT_PD_USD,0)+ISNULL(dc.CLM_LEG_PD_USD,0)+ISNULL(dc.CLM_EXP_PD_USD,0)+ISNULL(dc.CLM_ALAE_PD_USD,0))
									END) [LAEPaidUSD],
			CONVERT(DECIMAL(18,4), -CASE 
									WHEN ap.POLICY_SOURCE = 'GENIUS' 
									THEN	CASE 
											WHEN ISNULL(gnslookup.RevenueCode, '-9999') = 'LAE' 
											THEN 0
											ELSE dc.CLM_PD_RI_USD
											END
									ELSE (ISNULL(dc.CLM_IND_PD_RI_USD,0)+ISNULL(dc.[CLM_SUB_PD_RI_USD],0)+ISNULL(dc.[CLM_SAL_PD_RI_USD],0)) 
									END * ISNULL([CalcShareMissingCedent], 1.0)) [ExternalCedeClaimsPaidExcLAEUSD],
			CONVERT(DECIMAL(18,4), -CASE 
									WHEN ap.POLICY_SOURCE = 'GENIUS' 
									THEN	CASE 
											WHEN ISNULL(gnslookup.RevenueCode, '-9999') = 'LAE' 
											THEN dc.CLM_PD_RI_USD
											ELSE 0
											END
									ELSE (ISNULL(dc.CLM_DEF_PD_RI_USD,0)+ISNULL(dc.CLM_LIT_PD_RI_USD,0)+ISNULL(dc.CLM_LEG_PD_RI_USD,0)+ISNULL(dc.CLM_EXP_PD_RI_USD,0)+ISNULL(dc.CLM_ALAE_PD_RI_USD,0))
									END * ISNULL([CalcShareMissingCedent], 1.0)) [ExternalCedeLAEPaidUSD],

			CONVERT(DECIMAL(18,4), -(CASE WHEN ACT2.CLM_MVMT_TYP2_CD NOT IN ('DEF','LEG','LIT','EXP','ALA') THEN CLM_RES_ORIG END)) [OutstandingClaimsExcLAEOrig],
			CONVERT(DECIMAL(18,4), -(CASE WHEN ACT2.CLM_MVMT_TYP2_CD IN ('DEF','LEG','LIT','EXP','ALA') THEN CLM_RES_ORIG END)) [OutstandingLAEOrig],
			CONVERT(DECIMAL(18,4), -(CASE WHEN ACT2.CLM_MVMT_TYP2_CD NOT IN ('DEF','LEG','LIT','EXP','ALA') THEN CLM_RES_RI_ORIG END)*ISNULL([CalcShareMissingCedent], 1.0)) [ExternalCedeOutstandingClaimsExcLAEOrig],
			CONVERT(DECIMAL(18,4), -(CASE WHEN ACT2.CLM_MVMT_TYP2_CD IN ('DEF','LEG','LIT','EXP','ALA') THEN CLM_RES_RI_ORIG END)*ISNULL([CalcShareMissingCedent], 1.0)) [ExternalCedeOutstandingLAEOrig],
		
			CONVERT(DECIMAL(18,4), -(CASE WHEN ACT2.CLM_MVMT_TYP2_CD NOT IN ('DEF','LEG','LIT','EXP','ALA') THEN CLM_RES_USD END)) [OutstandingClaimsExcLAEUSD],
			CONVERT(DECIMAL(18,4), -(CASE WHEN ACT2.CLM_MVMT_TYP2_CD IN ('DEF','LEG','LIT','EXP','ALA') THEN CLM_RES_USD END)) [OutstandingLAEUSD],
			CONVERT(DECIMAL(18,4), -(CASE WHEN ACT2.CLM_MVMT_TYP2_CD NOT IN ('DEF','LEG','LIT','EXP','ALA') THEN CLM_RES_RI_USD*ISNULL([CalcShareMissingCedent], 1.0) END)) [ExternalCedeOutstandingClaimsExcLAEUSD],
			CONVERT(DECIMAL(18,4), -(CASE WHEN ACT2.CLM_MVMT_TYP2_CD IN ('DEF','LEG','LIT','EXP','ALA') THEN CLM_RES_RI_USD*ISNULL([CalcShareMissingCedent], 1.0) END)) [ExternalCedeOutstandingLAEUSD]

		FROM [EDW_PREPROD].[WHSUSR].[RS_Direct_Claim] dc
		JOIN [EIOPA].[amlg].[dimLedger] ldg ON dc.[L01] COLLATE DATABASE_DEFAULT = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
		JOIN [EIOPA].[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN [EDW_PREPROD].[dbo].[MAP_TIME] edw ON dc.[ENTRY_DATE_DAY__OID] = edw.[BE_ID] 
		JOIN [EDW_PREPROD].[dbo].[MAP_ORIGINAL_CURRENCY] cur ON cur.BE_ID = dc.[ORIG_ORIG_CURR_OID]
		JOIN [EDW_PREPROD].[dbo].[MAP_ORIGINAL_CURRENCY_KAL] curk ON cur.ORIG_CURR_CD = curk.ORIG_CURR_CD
		JOIN [EDW_PREPROD].[dbo].[MAP_TIME] mt ON dc.[REPORTING_DAY__OID] = mt.BE_ID
		--JOIN [EDW_PREPROD].[dbo].[EDW_TIRS_ROE] Roe ON Roe.K1PERIOD_OF_TIME = mt.K1PERIOD_OF_TIME
		--JOIN [SRC_TIRS_DB].[dbo].[xrf_curr_names] tcurr ON tcurr.curr_cd COLLATE DATABASE_DEFAULT = Roe.tirs_currency_code AND tcurr.curr_iso_cd COLLATE DATABASE_DEFAULT = cur.ORIG_CURR_CD COLLATE DATABASE_DEFAULT --AND cur.END_DATE = '9999-12-31'
		LEFT JOIN [EDW_PREPROD].[dbo].MAP_POLICY_DIRECT mp ON mp.BE_ID = dc.DIRECT_MSTR_PLCY_OID AND mp.END_DATE = '9999-12-31'  --filter facts without dimension records
			JOIN EDW_PREPROD.dbo.ATT_PLCY_EDW ap ON ap.MSTR_PLCY_CD = mp.MSTR_PLCY_CD

		LEFT JOIN [EDW_PREPROD].[dbo].[MAP_CLM_EDW] clm ON dc.[CLM_SECT_OID] = clm.[BE_ID]
		LEFT JOIN [EDW_PREPROD].[dbo].[MAP_PARTICIPANT_EDW] part_orig on part_orig.[BE_ID] = dc.[PART_OID] AND part_orig.[END_DATE] = '9999-12-31'
		LEFT JOIN 
			(	
				SELECT	clm.[CLM_CD] [NO_PART_CLM_CD],
						part.[BE_ID] [PART_OID], 
						CASE part.[PART_CD] WHEN '-9999' THEN -1.0 ELSE SUM(dc.[CLM_RES_RI_USD]) / NoPart.[ALLOCATED_CLM_RES_RI_USD] END [CalcShareMissingCedent]
				FROM [EDW_PREPROD].[WHSUSR].[RS_Direct_Claim] dc
				JOIN [EDW_PREPROD].[dbo].[MAP_PARTICIPANT_EDW] part on part.[BE_ID] = dc.[PART_OID] AND part.[END_DATE] = '9999-12-31'
				JOIN [EDW_PREPROD].[dbo].[MAP_CLM_EDW] clm ON dc.[CLM_SECT_OID] = clm.[BE_ID]
				JOIN
					(
						SELECT	 
							clm.[CLM_CD] [NO_PART_CLM_CD],
							--CONVERT(DECIMAL(19,8), SUM(CASE WHEN part.[PART_CD] = '-9999' THEN dc.[CLM_RES_RI_USD] END)) [UNALLOCATED_CLM_RES_RI_USD],
							CONVERT(DECIMAL(19,8), SUM(CASE WHEN part.[PART_CD] != '-9999' THEN dc.[CLM_RES_RI_USD] END)) [ALLOCATED_CLM_RES_RI_USD]--,
							--CONVERT(DECIMAL(19,8), SUM(CASE WHEN part.[PART_CD] = '-9999' THEN dc.[CLM_RES_RI_ORIG] END)) [UNALLOCATED_CLM_RES_RI_ORIG],
							--CONVERT(DECIMAL(19,8), SUM(CASE WHEN part.[PART_CD] != '-9999' THEN dc.[CLM_RES_RI_ORIG] END)) [ALLOCATED_CLM_RES_RI_ORIG]
						FROM [EDW_PREPROD].[WHSUSR].[RS_Direct_Claim] dc
						LEFT JOIN [EDW_PREPROD].[dbo].[MAP_PARTICIPANT_EDW] part on part.[BE_ID] = dc.[PART_OID] AND part.[END_DATE] = '9999-12-31'
						LEFT JOIN [EDW_PREPROD].[dbo].[MAP_CLM_EDW] clm ON dc.[CLM_SECT_OID] = clm.[BE_ID]
						GROUP BY 	clm.[CLM_CD]
						HAVING	SUM(CASE WHEN part.[PART_CD] = '-9999' THEN dc.[CLM_RES_RI_USD] END) != 0
						AND		SUM(CASE WHEN part.[PART_CD] != '-9999' THEN dc.[CLM_RES_RI_USD] END) != 0
					) NoPart ON NoPart.[NO_PART_CLM_CD] = clm.[CLM_CD]
				WHERE	part.[PART_CD] != '-9999'
				GROUP BY clm.[CLM_CD],
						part.[BE_ID],
						part.[PART_CD],
						NoPart.[ALLOCATED_CLM_RES_RI_USD]
			) MissingCedentInfo ON part_orig.[PART_CD] = '-9999' AND clm.[CLM_CD] = MissingCedentInfo.[NO_PART_CLM_CD]
								AND (ISNULL(CLM_RES_RI_ORIG,0)!=0 OR ISNULL(CLM_PD_RI_ORIG,0)!=0 OR ISNULL(CLM_RES_RI_USD,0)!=0 OR ISNULL(CLM_PD_RI_USD,0)!=0)

		LEFT JOIN [EDW_PREPROD].[dbo].[MAP_PARTICIPANT_EDW] AS part ON part.[BE_ID] = ISNULL(MissingCedentInfo.[PART_OID], dc.[PART_OID]) AND part.[END_DATE] = '9999-12-31'
		LEFT JOIN [EDW_PREPROD].[dbo].[ATT_CLAIM_MVMT_TYPE_2_EDW] ACT2 ON ACT2.BE_ID = dc.CLAIM_MVMT_TYPE_2_OID
		LEFT JOIN (
			SELECT --DISTINCT
										FAFAMR ClaimMasterReference ,
										FAFANO ClaimCode ,
										CONVERT(VARCHAR(20), G3F3CD) COLLATE DATABASE_DEFAULT ClaimTransactionHeaderCode ,
										CONVERT(VARCHAR(20), G3F8CD) COLLATE DATABASE_DEFAULT ClaimTransactionAmountCode ,
										CONVERT(VARCHAR(10), zkg3.G3AMCD) RevenueCode,
										CONVERT(VARCHAR(10),G0E0CD) StatsHeaderSequence,
										CONVERT(VARCHAR(10),G0E2CD) StatsSectionSequence
								FROM      SRC_GENIUS_DB.dbo.ZKFADF00_ClaimMaster zkfa
										INNER JOIN SRC_GENIUS_DB.dbo.ZKFBDF00_ClaimSection zkfb ON zkfa.FAFANO = zkfb.FBFANO
										INNER JOIN SRC_GENIUS_DB.dbo.ZUMADF00_Master ON FAFANU = MAMANU
																	AND FAFASE = MAMASE
										INNER JOIN SRC_GENIUS_DB.dbo.ZKG0DF00_ClaimTransHeader zkg0 ON G0FANO = FAFANO
																	AND zkfb.FBFBCD = zkg0.G0FBCD
										INNER JOIN SRC_GENIUS_DB.dbo.ZKG3DF00_ClaimTransAmount zkg3 ON G0FANO = zkg3.G3FANO
																	AND zkg0.G0FBCD = zkg3.G3FBCD
																	AND G0F3CD = zkg3.G3F3CD
								WHERE     1 = 1
										AND zkg3.G3G3PO = '1'
										AND zkg0.G0CTHA <> '2'
										--AND G3G3M2 = 'ALA'
							) gnslookup ON gnslookup.ClaimMasterReference COLLATE DATABASE_DEFAULT = clm.CLM_MSTR_REF
											AND gnslookup.ClaimTransactionHeaderCode = dc.CLM_TXN_HDR
											AND gnslookup.ClaimTransactionAmountCode = dc.CLM_TXN_AMT
											AND gnslookup.StatsHeaderSequence = dc.STATSHEADERSEQ
											AND gnslookup.StatsSectionSequence = dc.STATSSECTIONSEQ
		LEFT OUTER JOIN	[EDW_PREPROD].[dbo].[LOOKUP_GENIUS_CURRENCYRATES] fxrate ON fxrate.[ISOCode] = cur.[ORIG_CURR_CD] AND REPLACE(mt.[MONTH_CODE],'M','/') = fxrate.[JoinMonth] COLLATE DATABASE_DEFAULT
		LEFT join EDW_PREPROD.dbo.MAP_AUTH_STATUS AUTH ON DC.AUTH_STATUS_OID=AUTH.BE_ID AND AUTH.END_DATE='9999-12-31'

		WHERE mt.K2PERIOD_OF_TIME BETWEEN @dtPeriodStart AND @dtPeriodEnd
		AND NOT ISNULL(dc.CLM_TXN_HDR,'') LIKE 'WO-PROCEDE%' 
		AND		ISNULL(AUTH.AUTH_STATUS_NAME,'') <>'Un-Authorised'

		INSERT INTO [tmpdb].[ClaimSource]
			(	
				[src_Code],
				[PolicyContract_src_Code],
				[ClaimDetail_src_Code],
				[OriginalCurrency_src_Code],
				[LedgerCode_HashValue],
				[solvency_II_regulatory_key],
				[AccountingDate_src_Code],
				[EdwDate_src_Code],
				[Participant_src_Code],
				[InternalCessionPercent],
				[ClaimsPaidExcLAEOrig],
				[LAEPaidOrig],
				[ExternalCedeClaimsPaidExcLAEOrig],
				[ExternalCedeLAEPaidOrig],
				[ClaimsPaidExcLAEUSD],
				[LAEPaidUSD],
				[ExternalCedeClaimsPaidExcLAEUSD],
				[ExternalCedeLAEPaidUSD],
				[OutstandingClaimsExcLAEOrig],
				[OutstandingLAEOrig],
				[ExternalCedeOutstandingClaimsExcLAEOrig],
				[ExternalCedeOutstandingLAEOrig],
				[OutstandingClaimsExcLAEUSD],
				[OutstandingLAEUSD],
				[ExternalCedeOutstandingClaimsExcLAEUSD],
				[ExternalCedeOutstandingLAEUSD]
			)
		SELECT 
			CONVERT(VARCHAR(255), tc.[ID]) [src_Code],
			CONVERT(VARCHAR(255), ISNULL(mc.[BE_ID], '$NOOID')) COLLATE DATABASE_DEFAULT [PolicyContract_src_Code],
			CONVERT(VARCHAR(255), tc.[ID]) COLLATE DATABASE_DEFAULT [ClaimDetail_src_Code],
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
			[solvency_II_regulatory_key],
			CONVERT(VARCHAR(255), mt.BE_ID) COLLATE DATABASE_DEFAULT [AccountingDate_src_Code],	
			@Today_src_Code [EdwDate_src_Code],	
			CONVERT(VARCHAR(255), 'NULL') COLLATE DATABASE_DEFAULT [Participant_src_Code],	
			CONVERT(DECIMAL(18,8), [lossICP]) [InternalCessionPercent],
		
			CONVERT(DECIMAL(18,4), -(ISNULL(tc.SUMMABLE_LOSS_PAID,0) + ISNULL(tc.SUMMABLE_LOSS_EXP_PAID,0) + ISNULL(tc.SUMMABLE_CASH_LOSS_ADV_AMT,0) - ISNULL(tc.SUMMABLE_CASH_LOSS_REFUND,0))) [ClaimsPaidExcLAEOrig],
			CONVERT(DECIMAL(18,4), -tc.SUMMABLE_LAE) [LAEPaidOrig],
		
			--CONVERT(DECIMAL(18,4), -(ISNULL(tc.SUMMABLE_ceded_LOSS_PAID,0) + ISNULL(tc.SUMMABLE_ceded_LOSS_EXP_PAID,0) + ISNULL(tc.SUMMABLE_ceded_LAE,0) + ISNULL(tc.SUMMABLE_ceded_CASH_LOSS_ADV_AMT,0) - ISNULL(tc.SUMMABLE_ceded_CASH_LOSS_REFUND,0))) [ExternalCedeClaimsPaidOrig],
			CONVERT(DECIMAL(18,4), -(ISNULL(tc.SUMMABLE_ceded_LOSS_PAID,0) + ISNULL(tc.SUMMABLE_ceded_LOSS_EXP_PAID,0) + ISNULL(tc.SUMMABLE_ceded_CASH_LOSS_ADV_AMT,0) - ISNULL(tc.SUMMABLE_ceded_CASH_LOSS_REFUND,0))) [ExternalCedeClaimsPaidExcLAEOrig],
			CONVERT(DECIMAL(18,4), -(tc.SUMMABLE_ceded_LAE)) [ExternalCedeLAEPaidOrig],	

			CONVERT(DECIMAL(18,4), -(ISNULL(tc.SUMMABLE_LOSS_PAID_USD,0) + ISNULL(tc.SUMMABLE_LOSS_EXP_PAID_USD,0) + ISNULL(tc.SUMMABLE_CASH_LOSS_ADV_AMT_USD,0) - ISNULL(tc.SUMMABLE_CASH_LOSS_REFUND_USD,0))) [ClaimsPaidExcLAEUSD],
			CONVERT(DECIMAL(18,4), -tc.SUMMABLE_LAE_USD) [LAEPaidUSD],
			--CONVERT(DECIMAL(18,4), -(ISNULL(tc.SUMMABLE_ceded_LOSS_PAID_USD,0) + ISNULL(tc.SUMMABLE_ceded_LOSS_EXP_PAID_USD,0) + ISNULL(tc.SUMMABLE_ceded_LAE_USD,0) + ISNULL(tc.SUMMABLE_ceded_CASH_LOSS_ADV_AMT_USD,0) - ISNULL(tc.SUMMABLE_ceded_CASH_LOSS_REFUND_USD,0))) [ExternalCedeClaimsPaidUSD],
			CONVERT(DECIMAL(18,4), (ISNULL(tc.SUMMABLE_ceded_LOSS_PAID_USD,0) + ISNULL(tc.SUMMABLE_ceded_LOSS_EXP_PAID_USD,0) + ISNULL(tc.SUMMABLE_ceded_CASH_LOSS_ADV_AMT_USD,0) - ISNULL(tc.SUMMABLE_ceded_CASH_LOSS_REFUND_USD,0))) [ExternalCedeClaimsPaidExcLAEUSD],
			CONVERT(DECIMAL(18,4), -(tc.SUMMABLE_ceded_LAE_USD)) [ExternalCedeLAEPaidUSD],
		
			--CONVERT(DECIMAL(18,4), -(ISNULL(tc.SUMMABLE_OS_LOSS,0) + ISNULL(tc.SUMMABLE_OS_LOSS_EXP,0) )) [OutstandingClaimsOrig],
			CONVERT(DECIMAL(18,4), -(tc.SUMMABLE_OS_LOSS)) [OutstandingClaimsExcLAEOrig],
			CONVERT(DECIMAL(18,4), -(tc.SUMMABLE_OS_LOSS_EXP )) [OutstandingLAEOrig],
			--CONVERT(DECIMAL(18,4), (ISNULL(tc.SUMMABLE_ceded_OS_LOSS,0) + ISNULL(tc.SUMMABLE_ceded_OS_LOSS_EXP,0))) [ExternalCedeOutstandingClaimsOrig],
			CONVERT(DECIMAL(18,4), (tc.SUMMABLE_ceded_OS_LOSS)) [ExternalCedeOutstandingClaimsExcLAEOrig],
			CONVERT(DECIMAL(18,4), (tc.SUMMABLE_ceded_OS_LOSS_EXP)) [ExternalCedeOutstandingLAEOrig],
		
			--CONVERT(DECIMAL(18,4), -(ISNULL(tc.SUMMABLE_OS_LOSS_USD,0) + ISNULL(tc.SUMMABLE_OS_LOSS_EXP_USD,0) )) [OutstandingClaimsUSD],
			CONVERT(DECIMAL(18,4), -(tc.SUMMABLE_OS_LOSS_USD)) [OutstandingClaimsExcLAEUSD],
			CONVERT(DECIMAL(18,4), -(tc.SUMMABLE_OS_LOSS_EXP_USD )) [OutstandingLAEUSD],
			--CONVERT(DECIMAL(18,4), (ISNULL(tc.SUMMABLE_ceded_OS_LOSS_USD,0) + ISNULL(tc.SUMMABLE_ceded_OS_LOSS_EXP_USD,0))) [ExternalCedeOutstandingClaimsUSD],
			CONVERT(DECIMAL(18,4), (tc.SUMMABLE_ceded_OS_LOSS_USD)) [ExternalCedeOutstandingClaimsExcLAEUSD],
			CONVERT(DECIMAL(18,4), (tc.SUMMABLE_ceded_OS_LOSS_EXP_USD)) [ExternalCedeOutstandingLAEUSD]

		FROM [EDW_PREPROD].[dbo].[RS_TIRS_CLAIMS] tc
		JOIN [EIOPA].[amlg].[dimLedger] ldg ON tc.[L01] COLLATE DATABASE_DEFAULT = ldg.[LedgerCode] AND ldg.[IsCurrent] = 1
		JOIN [EIOPA].[amlg].[dimJurisdiction] jur ON ldg.[JurisdictionKey] = jur.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
		JOIN [EDW_PREPROD].[dbo].[MAP_CONTRACT_EDW] mc ON tc.CONTRACT_NBR = mc.CONTRACT_NBR AND mc.CNTRCT_SEC = '$NOOID' AND mc.END_DATE = '9999-12-31' AND NOT mc.BE_ID = '-9999'
		JOIN [EDW_PREPROD].[dbo].[MAP_TIME] mt ON tc.reg_date = mt.K2PERIOD_OF_TIME --duw.ACCOUNTING_PERIOD_MONTH__ = mt.BE_ID]
		--JOIN [EDW_PREPROD].[dbo].[EDW_TIRS_ROE] Roe ON Roe.K1PERIOD_OF_TIME = mt.K2PERIOD_OF_TIME AND Roe.TIRS_CURRENCY_CODE =  tc.TIRS_ORIG_CURR_CD 
		--JOIN [EDW_PREPROD].[dbo].[MAP_ORIGINAL_CURRENCY_KAL] curk ON Roe.K1CURRENCY_CODE = curk.ORIG_CURR_CD
		LEFT JOIN [SRC_TIRS_DB].[dbo].[xrf_curr_names] tcurr ON tcurr.curr_cd COLLATE DATABASE_DEFAULT = tc.TIRS_ORIG_CURR_CD
		JOIN [EDW_PREPROD].[dbo].[MAP_ORIGINAL_CURRENCY_KAL] curk ON isnull(tcurr.curr_iso_cd, tc.TIRS_ORIG_CURR_CD) COLLATE DATABASE_DEFAULT = curk.ORIG_CURR_CD COLLATE DATABASE_DEFAULT --AND cur.END_DATE = '9999-12-31'
		WHERE  tc.reg_date BETWEEN @dtPeriodStart AND @dtPeriodEnd

		UPDATE STATISTICS [tmpdb].[ClaimSource]

		TRUNCATE TABLE [tmpdb].[Claim]

		INSERT INTO [tmpdb].[Claim] WITH (TABLOCK)
			( 
				[InsertAuditKey],
				[DataSourceKey],
				[src_Code],
				[PolicyContractKey],
				[YearKey],
				[ClaimDetailKey],
				[OriginalCurrencyKey],
				[OrganisationKey],
				[LedgerCodeKey],
				[SolvencyClassKey],
				[AccountingDateKey],
				[EdwDateKey],
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[RiskCodeKey],
				[InternalCessionPercent],
				[ClaimsPaidOrig],
				[ClaimsPaidExcLAEOrig],
				[LAEPaidOrig],
				[ExternalCedeClaimsPaidOrig],
				[ExternalCedeClaimsPaidExcLAEOrig],
				[ExternalCedeLAEPaidOrig],
				[InternalCedeClaimsPaidOrig],
				[InternalCedeClaimsPaidExcLAEOrig],
				[InternalCedeLAEPaidOrig],
				[ClaimsPaidUSD],
				[ClaimsPaidExcLAEUSD],
				[LAEPaidUSD],
				[ExternalCedeClaimsPaidUSD],
				[ExternalCedeClaimsPaidExcLAEUSD],
				[ExternalCedeLAEPaidUSD],
				[InternalCedeClaimsPaidUSD],
				[InternalCedeClaimsPaidExcLAEUSD],
				[InternalCedeLAEPaidUSD],
				[OutstandingClaimsOrig],
				[OutstandingClaimsExcLAEOrig],
				[OutstandingLAEOrig],
				[ExternalCedeOutstandingClaimsOrig],
				[ExternalCedeOutstandingClaimsExcLAEOrig],
				[ExternalCedeOutstandingLAEOrig],
				[InternalCedeOutstandingClaimsOrig],
				[InternalCedeOutstandingClaimsExcLAEOrig],
				[InternalCedeOutstandingLAEOrig],
				[OutstandingClaimsUSD],
				[OutstandingClaimsExcLAEUSD],
				[OutstandingLAEUSD],
				[ExternalCedeOutstandingClaimsUSD],
				[ExternalCedeOutstandingClaimsExcLAEUSD],
				[ExternalCedeOutstandingLAEUSD],
				[InternalCedeOutstandingClaimsUSD],
				[InternalCedeOutstandingClaimsExcLAEUSD],
				[InternalCedeOutstandingLAEUSD]
			)
		SELECT	@intAuditKey [InsertAuditKey],
				@DataSourceKey [DataSourceKey],
				src.[src_Code],
				ISNULL(pc.[PolicyContractKey], -1) [PolicyContractKey],
				CASE @vchJurisdictionCode
				WHEN 'Lloyds' THEN ISNULL(pc.[UnderwritingYearKey], -1) 
				ELSE ISNULL(cd.[AccidentYearKey], -1) 
				END [YearKey],
				ISNULL(cd.[ClaimDetailKey], -1) [ClaimDetailKey],
				ISNULL(cur.[CurrencyKey], -1) [OriginalCurrencyKey],
				ISNULL(pc.[OrganisationKey], -1) [OrganisationKey],
				lc.[LedgerCodeKey],
				CASE 
					WHEN @vchJurisdictionCode = 'Lloyds' THEN ISNULL([risksplits].[SolvencyClassKey],-1) -- use mop and risk code split to get the key
					ELSE ISNULL(sc.SolvencyClassKey, CASE WHEN s2.[EIOPA_(AWAC_Europe_-_Solvency_II_Lines_of_business)] IS NULL THEN -1 ELSE 0 END) 
				END [SolvencyClassKey],
				ISNULL(accdt.[DateKey], 19000100) [AccountingDateKey],
				edwdt.[DateKey] [EdwDateKey],
				ISNULL(part.[ParticipantKey], -1) [ParticipantKey],
				CASE
					WHEN @vchJurisdictionCode = 'Lloyds' THEN ISNULL([risksplits].[SolvencyLocationKey],-1) -- use mop and risk code split to get the key
				ELSE 
				COALESCE(	NULLIF(CASE WHEN sc.[SolvencyClassGroup] = 'Direct' AND sc.[IsLocalisedRisk] = 1 THEN pc.[RiskLocationKey] END,-1),
							NULLIF(CASE WHEN sc.[SolvencyClassGroup] = 'Direct' AND sc.[IsLocalisedRisk] = 1 THEN pc.[AssuredLocationKey] END,-1),
							NULLIF(CASE WHEN sc.[SolvencyClassGroup] = 'RI' THEN pc.[AssuredLocationKey] END,-1),
							br.LocationKey
						 )
				END		  
						 [SolvencyLocationKey],
				COALESCE(	NULLIF(CASE WHEN rcnt.[SolvencyRegionKey] < 1 THEN -1 ELSE pc.[RiskLocationKey] END,-1),
							NULLIF(CASE WHEN acnt.[SolvencyRegionKey] < 1 THEN -1 ELSE pc.[AssuredLocationKey] END,-1),
							br.LocationKey
						 ) 	[SCRLocationKey],
				ISNULL([risksplits].[RiskCodeKey],-1) AS [RiskCodeKey],
				src.[InternalCessionPercent],

				(ISNULL(src.[ClaimsPaidExcLAEOrig],0) + ISNULL([src].[LAEPaidOrig],0)) * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ClaimsPaidOrig] , 
				src.[ClaimsPaidExcLAEOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ClaimsPaidExcLAEOrig] , 
				src.[LAEPaidOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [LAEPaidOrig] , 
				(ISNULL(src.[ExternalCedeClaimsPaidExcLAEOrig],0) + ISNULL([src].[ExternalCedeLAEPaidOrig],0)) * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeClaimsPaidOrig] , 
				src.[ExternalCedeClaimsPaidExcLAEOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeClaimsPaidExcLAEOrig] , 
				src.[ExternalCedeLAEPaidOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeLAEPaidOrig] , 
				-1 * (ISNULL(src.[ClaimsPaidExcLAEOrig],0) + ISNULL(src.[LAEPaidOrig],0) + ISNULL(src.[ExternalCedeClaimsPaidExcLAEOrig],0) + ISNULL(src.[ExternalCedeLAEPaidOrig],0)) * src.[InternalCessionPercent] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [InternalCedeClaimsPaidOrig],
				-1 * (ISNULL(src.[ClaimsPaidExcLAEOrig],0) + ISNULL(src.[ExternalCedeClaimsPaidExcLAEOrig],0)) * src.[InternalCessionPercent] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [InternalCedeClaimsPaidExcLAEOrig],
				-1 * (ISNULL(src.[LAEPaidOrig],0) + ISNULL(src.[ExternalCedeLAEPaidOrig],0)) * src.[InternalCessionPercent] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [InternalCedeLAEPaidOrig],
				(ISNULL(src.[ClaimsPaidExcLAEUSD], 0) + ISNULL([src].[LAEPaidUSD], 0)) * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ClaimsPaidUSD] , 
				src.[ClaimsPaidExcLAEUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ClaimsPaidExcLAEUSD] , 
				src.[LAEPaidUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [LAEPaidUSD] , 
				(ISNULL(src.[ExternalCedeClaimsPaidExcLAEUSD], 0) + ISNULL([src].[ExternalCedeLAEPaidUSD], 0)) * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeClaimsPaidUSD] , 
				src.[ExternalCedeClaimsPaidExcLAEUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeClaimsPaidExcLAEUSD] , 
				src.[ExternalCedeLAEPaidUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeLAEPaidUSD] , 
				-1 * (ISNULL(src.[ClaimsPaidExcLAEUSD],0) + ISNULL(src.[LAEPaidUSD],0) + ISNULL(src.[ExternalCedeClaimsPaidExcLAEUSD],0) + ISNULL(src.[ExternalCedeLAEPaidUSD],0)) * src.[InternalCessionPercent] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [InternalCedeClaimsPaidUSD],
				-1 * (ISNULL(src.[ClaimsPaidExcLAEUSD],0) + ISNULL(src.[ExternalCedeClaimsPaidExcLAEUSD],0)) * src.[InternalCessionPercent] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [InternalCedeClaimsPaidExcLAEUSD],
				-1 * (ISNULL(src.[LAEPaidUSD],0) + ISNULL(src.[ExternalCedeLAEPaidUSD],0)) * src.[InternalCessionPercent] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [InternalCedeLAEPaidUSD],
				(ISNULL(src.[OutstandingClaimsExcLAEOrig], 0) + ISNULL(src.[OutstandingLAEOrig], 0)) * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [OutstandingClaimsOrig] , 
				src.[OutstandingClaimsExcLAEOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [OutstandingClaimsExcLAEOrig] , 
				src.[OutstandingLAEOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [OutstandingLAEOrig] , 
				(ISNULL(src.[ExternalCedeOutstandingClaimsExcLAEOrig], 0) + ISNULL(src.[ExternalCedeOutstandingLAEOrig], 0)) * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeOutstandingClaimsOrig] , 
				src.[ExternalCedeOutstandingClaimsExcLAEOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeOutstandingClaimsExcLAEOrig] , 
				src.[ExternalCedeOutstandingLAEOrig] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeOutstandingLAEOrig] ,
				-1 * (ISNULL(src.[OutstandingClaimsExcLAEOrig],0) + ISNULL(src.[OutstandingLAEOrig],0) + ISNULL(src.[ExternalCedeOutstandingClaimsExcLAEOrig],0) + ISNULL(src.[ExternalCedeOutstandingLAEOrig],0)) * src.[InternalCessionPercent] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [InternalCedeOutstandingClaimsOrig],
				-1 * (ISNULL(src.[OutstandingClaimsExcLAEOrig],0) + ISNULL(src.[ExternalCedeOutstandingClaimsExcLAEOrig],0)) * src.[InternalCessionPercent] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [InternalCedeOutstandingClaimsExcLAEOrig],
				-1 * (ISNULL(src.[OutstandingLAEOrig],0) + ISNULL(src.[ExternalCedeOutstandingLAEOrig],0)) * src.[InternalCessionPercent] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [InternalCedeOutstandingLAEOrig], 
				(ISNULL(src.[OutstandingClaimsExcLAEUSD], 0) + ISNULL(src.[OutstandingLAEUSD], 0)) * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [OutstandingClaimsUSD] , 
				src.[OutstandingClaimsExcLAEUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [OutstandingClaimsExcLAEUSD] , 
				src.[OutstandingLAEUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [OutstandingLAEUSD] , 
				(ISNULL(src.[ExternalCedeOutstandingClaimsExcLAEUSD], 0) + ISNULL(src.[ExternalCedeOutstandingLAEUSD], 0)) * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeOutstandingClaimsUSD] , 
				src.[ExternalCedeOutstandingClaimsExcLAEUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeOutstandingClaimsExcLAEUSD] , 
				src.[ExternalCedeOutstandingLAEUSD] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) AS [ExternalCedeOutstandingLAEUSD] , 
				-1 * (ISNULL(src.[OutstandingClaimsExcLAEUSD],0) + ISNULL(src.[OutstandingLAEUSD],0) + ISNULL(src.[ExternalCedeOutstandingClaimsExcLAEUSD],0) + ISNULL(src.[ExternalCedeOutstandingLAEUSD],0)) * src.[InternalCessionPercent] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [InternalCedeOutstandingClaimsUSD],
				-1 * (ISNULL(src.[OutstandingClaimsExcLAEUSD],0) + ISNULL(src.[ExternalCedeOutstandingClaimsExcLAEUSD],0)) * src.[InternalCessionPercent] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [InternalCedeOutstandingClaimsExcLAEUSD],
				-1 * (ISNULL(src.[OutstandingLAEUSD],0) + ISNULL(src.[ExternalCedeOutstandingLAEUSD],0)) * src.[InternalCessionPercent] * ISNULL([risksplits].[RiskCodeSplitPercentage],1) [InternalCedeOutstandingLAEUSD]

				/* Ledger still uses incorrect historic USD values so do not revalue until this issue is resolved
				CONVERT(DECIMAL(18,4), src.[OutstandingClaimsOrig] * Roe.ExchangeRate) [OutstandingClaimsUSD],
				CONVERT(DECIMAL(18,4), src.[OutstandingClaimsExcLAEOrig] * Roe.ExchangeRate) [OutstandingClaimsExcLAEUSD],
				CONVERT(DECIMAL(18,4), src.[OutstandingLAEOrig] * Roe.ExchangeRate) [OutstandingLAEUSD],
				CONVERT(DECIMAL(18,4), src.[ExternalCedeOutstandingClaimsOrig] * Roe.ExchangeRate) [ExternalCedeOutstandingClaimsUSD],
				CONVERT(DECIMAL(18,4), src.[ExternalCedeOutstandingClaimsExcLAEOrig] * Roe.ExchangeRate) [ExternalCedeOutstandingClaimsExcLAEUSD],
				CONVERT(DECIMAL(18,4), src.[ExternalCedeOutstandingLAEOrig] * Roe.ExchangeRate) [ExternalCedeOutstandingLAEUSD],
				CONVERT(DECIMAL(18,4), src.[InternalCedeOutstandingClaimsOrig] * Roe.ExchangeRate) [InternalCedeOutstandingClaimsUSD],
				CONVERT(DECIMAL(18,4), src.[InternalCedeOutstandingClaimsExcLAEOrig] * Roe.ExchangeRate) [InternalCedeOutstandingClaimsExcLAEUSD],
				CONVERT(DECIMAL(18,4), src.[InternalCedeOutstandingLAEOrig] * Roe.ExchangeRate) [InternalCedeOutstandingLAEUSD]
				*/
		FROM	[tmpdb].[ClaimSource] src
		JOIN	[amlg].[dimPolicyContract] pc ON pc.[src_Code] = src.[PolicyContract_src_Code] AND pc.IsCurrent = 1
		JOIN	[amlg].[dimLocation] rloc ON rloc.[LocationKey] = pc.[RiskLocationKey]
		JOIN	[amlg].[dimCountry] rcnt ON rloc.[CountryKey] = rcnt.[CountryKey]
		JOIN	[amlg].[dimLocation] aloc ON aloc.[LocationKey] = pc.[AssuredLocationKey]
		JOIN	[amlg].[dimCountry] acnt ON aloc.[CountryKey] = acnt.[CountryKey]
		JOIN	[amlg].[dimLedgerCode] lc ON lc.[HashValue] = src.[LedgerCode_HashValue]
		JOIN	[amlg].[dimOrganisation] org ON pc.[OrganisationKey] = org.[OrganisationKey]
		JOIN	[amlg].[dimBranch] br ON br.[BranchKey] = org.[IssuingBranchKey]
		LEFT JOIN [amlg].[dimClaimDetail] cd ON cd.[src_Code] = src.[ClaimDetail_src_Code] AND cd.IsCurrent = 1
		LEFT JOIN [amlg].[dimCurrency] cur ON  cur.[src_Code] = src.[OriginalCurrency_src_Code] AND cur.IsCurrent = 1
		LEFT JOIN [amlg].[dimDate] accdt ON  accdt.[src_Code] = src.[AccountingDate_src_Code]
		LEFT JOIN [amlg].[dimDate] edwdt ON  edwdt.[src_Code] = src.[EdwDate_src_Code]
		LEFT JOIN [amlg].[dimParticipant] part ON  part.[src_Code] = src.[Participant_src_Code] AND part.IsCurrent = 1
		LEFT JOIN [EDW_PREPROD].[dbo].[solvency_II_regulatory_lookup] s2 ON s2.[solvency_II_regulatory_key] = src.[solvency_II_regulatory_key]
		LEFT JOIN [EIOPA].[amlg].[dimSolvencyClass] sc ON s2.[EIOPA_(AWAC_Europe_-_Solvency_II_Lines_of_business)] COLLATE DATABASE_DEFAULT = sc.[SolvencyClass] AND sc.[IsCurrent] = 1
		LEFT JOIN [amlg].[brdgeRiskSplit] risksplits on pc.PolicyContractKey = risksplits.PolicyContractKey

		UPDATE STATISTICS [tmpdb].[Claim]

		IF @bitMaintainHistory = 1 
		BEGIN
			INSERT INTO [tmpdb].[Claim] WITH (TABLOCK)
			( 
				[InsertAuditKey],
				[DataSourceKey],
				[src_Code],
				[PolicyContractKey],
				[YearKey],
				[ClaimDetailKey],
				[OriginalCurrencyKey],
				[OrganisationKey],
				[LedgerCodeKey],
				[SolvencyClassKey],
				[AccountingDateKey],
				[EdwDateKey],
				[ParticipantKey],
				[SolvencyLocationKey],
				[SCRLocationKey],
				[RiskCodeKey],
				[InternalCessionPercent],
				[ClaimsPaidOrig],
				[ClaimsPaidExcLAEOrig],
				[LAEPaidOrig],
				[ExternalCedeClaimsPaidOrig],
				[ExternalCedeClaimsPaidExcLAEOrig],
				[ExternalCedeLAEPaidOrig],
				[InternalCedeClaimsPaidOrig],
				[InternalCedeClaimsPaidExcLAEOrig],
				[InternalCedeLAEPaidOrig],
				[ClaimsPaidUSD],
				[ClaimsPaidExcLAEUSD],
				[LAEPaidUSD],
				[ExternalCedeClaimsPaidUSD],
				[ExternalCedeClaimsPaidExcLAEUSD],
				[ExternalCedeLAEPaidUSD],
				[InternalCedeClaimsPaidUSD],
				[InternalCedeClaimsPaidExcLAEUSD],
				[InternalCedeLAEPaidUSD],
				[OutstandingClaimsOrig],
				[OutstandingClaimsExcLAEOrig],
				[OutstandingLAEOrig],
				[ExternalCedeOutstandingClaimsOrig],
				[ExternalCedeOutstandingClaimsExcLAEOrig],
				[ExternalCedeOutstandingLAEOrig],
				[InternalCedeOutstandingClaimsOrig],
				[InternalCedeOutstandingClaimsExcLAEOrig],
				[InternalCedeOutstandingLAEOrig],
				[OutstandingClaimsUSD],
				[OutstandingClaimsExcLAEUSD],
				[OutstandingLAEUSD],
				[ExternalCedeOutstandingClaimsUSD],
				[ExternalCedeOutstandingClaimsExcLAEUSD],
				[ExternalCedeOutstandingLAEUSD],
				[InternalCedeOutstandingClaimsUSD],
				[InternalCedeOutstandingClaimsExcLAEUSD],
				[InternalCedeOutstandingLAEUSD]
			)
			SELECT 
				@intAuditKey [InsertAuditKey],
				clm.[DataSourceKey],
				clm.[src_Code],
				clm.[PolicyContractKey],
				clm.[YearKey],
				clm.[ClaimDetailKey],
				clm.[OriginalCurrencyKey],
				clm.[OrganisationKey],
				clm.[LedgerCodeKey],
				clm.[SolvencyClassKey],
				clm.[AccountingDateKey],
				clm.[EdwDateKey],
				clm.[ParticipantKey],
				clm.[SolvencyLocationKey],
				clm.[SCRLocationKey],
				clm.[RiskCodeKey],
				clm.[InternalCessionPercent],
				[ClaimsPaidOrig] *-1.0,
				[ClaimsPaidExcLAEOrig] *-1.0,
				[LAEPaidOrig] *-1.0,
				[ExternalCedeClaimsPaidOrig] *-1.0,
				[ExternalCedeClaimsPaidExcLAEOrig] *-1.0,
				[ExternalCedeLAEPaidOrig] *-1.0,
				[InternalCedeClaimsPaidOrig] *-1.0,
				[InternalCedeClaimsPaidExcLAEOrig] *-1.0,
				[InternalCedeLAEPaidOrig] *-1.0,
				[ClaimsPaidUSD] *-1.0,
				[ClaimsPaidExcLAEUSD] *-1.0,
				[LAEPaidUSD] *-1.0,
				[ExternalCedeClaimsPaidUSD] *-1.0,
				[ExternalCedeClaimsPaidExcLAEUSD] *-1.0,
				[ExternalCedeLAEPaidUSD] *-1.0,
				[InternalCedeClaimsPaidUSD] *-1.0,
				[InternalCedeClaimsPaidExcLAEUSD] *-1.0,
				[InternalCedeLAEPaidUSD] *-1.0,
				[OutstandingClaimsOrig] *-1.0,
				[OutstandingClaimsExcLAEOrig] *-1.0,
				[OutstandingLAEOrig] *-1.0,
				[ExternalCedeOutstandingClaimsOrig] *-1.0,
				[ExternalCedeOutstandingClaimsExcLAEOrig] *-1.0,
				[ExternalCedeOutstandingLAEOrig] *-1.0,
				[InternalCedeOutstandingClaimsOrig] *-1.0,
				[InternalCedeOutstandingClaimsExcLAEOrig] *-1.0,
				[InternalCedeOutstandingLAEOrig] *-1.0,
				[OutstandingClaimsUSD] *-1.0,
				[OutstandingClaimsExcLAEUSD] *-1.0,
				[OutstandingLAEUSD] *-1.0,
				[ExternalCedeOutstandingClaimsUSD] *-1.0,
				[ExternalCedeOutstandingClaimsExcLAEUSD] *-1.0,
				[ExternalCedeOutstandingLAEUSD] *-1.0,
				[InternalCedeOutstandingClaimsUSD] *-1.0,
				[InternalCedeOutstandingClaimsExcLAEUSD] *-1.0,
				[InternalCedeOutstandingLAEUSD] *-1.0
			FROM	[amlg].[fctClaim] clm
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = clm.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			WHERE	[AccountingDateKey] BETWEEN @PeriodStartDateKey AND @PeriodEndDateKey
			AND		[DataSourceKey] = @DataSourceKey
		END
		ELSE
		BEGIN
			DELETE	clm
			FROM	[amlg].[fctClaim] clm
			JOIN	[amlg].[dimLedgerCode] lc ON lc.[LedgerCodeKey] = clm.[LedgerCodeKey]
			JOIN	[amlg].[dimJurisdiction] jur ON jur.[JurisdictionKey] = lc.[JurisdictionKey] AND jur.[JurisdictionCode] = @vchJurisdictionCode
			WHERE	[AccountingDateKey] BETWEEN @PeriodStartDateKey AND @PeriodEndDateKey
			AND		[DataSourceKey] = @DataSourceKey
		END

		INSERT INTO [amlg].[fctClaim] WITH (TABLOCK)
		( 
			[InsertAuditKey],
			[DataSourceKey],
			[src_Code],
			[PolicyContractKey],
			[YearKey],
			[ClaimDetailKey],
			[OriginalCurrencyKey],
			[OrganisationKey],
			[LedgerCodeKey],
			[SolvencyClassKey],
			[AccountingDateKey],
			[EdwDateKey],
			[ParticipantKey],
			[SolvencyLocationKey],
			[SCRLocationKey],
			[RiskCodeKey],
			[InternalCessionPercent],
			[ClaimsPaidOrig],
			[ClaimsPaidExcLAEOrig],
			[LAEPaidOrig],
			[ExternalCedeClaimsPaidOrig],
			[ExternalCedeClaimsPaidExcLAEOrig],
			[ExternalCedeLAEPaidOrig],
			[InternalCedeClaimsPaidOrig],
			[InternalCedeClaimsPaidExcLAEOrig],
			[InternalCedeLAEPaidOrig],
			[ClaimsPaidUSD],
			[ClaimsPaidExcLAEUSD],
			[LAEPaidUSD],
			[ExternalCedeClaimsPaidUSD],
			[ExternalCedeClaimsPaidExcLAEUSD],
			[ExternalCedeLAEPaidUSD],
			[InternalCedeClaimsPaidUSD],
			[InternalCedeClaimsPaidExcLAEUSD],
			[InternalCedeLAEPaidUSD],
			[OutstandingClaimsOrig],
			[OutstandingClaimsExcLAEOrig],
			[OutstandingLAEOrig],
			[ExternalCedeOutstandingClaimsOrig],
			[ExternalCedeOutstandingClaimsExcLAEOrig],
			[ExternalCedeOutstandingLAEOrig],
			[InternalCedeOutstandingClaimsOrig],
			[InternalCedeOutstandingClaimsExcLAEOrig],
			[InternalCedeOutstandingLAEOrig],
			[OutstandingClaimsUSD],
			[OutstandingClaimsExcLAEUSD],
			[OutstandingLAEUSD],
			[ExternalCedeOutstandingClaimsUSD],
			[ExternalCedeOutstandingClaimsExcLAEUSD],
			[ExternalCedeOutstandingLAEUSD],
			[InternalCedeOutstandingClaimsUSD],
			[InternalCedeOutstandingClaimsExcLAEUSD],
			[InternalCedeOutstandingLAEUSD]
		)
		SELECT 
			[InsertAuditKey],
			[DataSourceKey],
			[src_Code],
			[PolicyContractKey],
			[YearKey],
			[ClaimDetailKey],
			[OriginalCurrencyKey],
			[OrganisationKey],
			[LedgerCodeKey],
			[SolvencyClassKey],
			[AccountingDateKey],
			[EdwDateKey],
			[ParticipantKey],
			[SolvencyLocationKey],
			[SCRLocationKey],
			[RiskCodeKey],
			[InternalCessionPercent],
			SUM([ClaimsPaidOrig]) [ClaimsPaidOrig],
			SUM([ClaimsPaidExcLAEOrig]) [ClaimsPaidExcLAEOrig],
			SUM([LAEPaidOrig]) [LAEPaidOrig],
			SUM([ExternalCedeClaimsPaidOrig]) [ExternalCedeClaimsPaidOrig],
			SUM([ExternalCedeClaimsPaidExcLAEOrig]) [ExternalCedeClaimsPaidExcLAEOrig],
			SUM([ExternalCedeLAEPaidOrig]) [ExternalCedeLAEPaidOrig],
			SUM([InternalCedeClaimsPaidOrig]) [InternalCedeClaimsPaidOrig],
			SUM([InternalCedeClaimsPaidExcLAEOrig]) [InternalCedeClaimsPaidExcLAEOrig],
			SUM([InternalCedeLAEPaidOrig]) [InternalCedeLAEPaidOrig],
			SUM([ClaimsPaidUSD]) [ClaimsPaidUSD],
			SUM([ClaimsPaidExcLAEUSD]) [ClaimsPaidExcLAEUSD],
			SUM([LAEPaidUSD]) [LAEPaidUSD],
			SUM([ExternalCedeClaimsPaidUSD]) [ExternalCedeClaimsPaidUSD],
			SUM([ExternalCedeClaimsPaidExcLAEUSD]) [ExternalCedeClaimsPaidExcLAEUSD],
			SUM([ExternalCedeLAEPaidUSD]) [ExternalCedeLAEPaidUSD],
			SUM([InternalCedeClaimsPaidUSD]) [InternalCedeClaimsPaidUSD],
			SUM([InternalCedeClaimsPaidExcLAEUSD]) [InternalCedeClaimsPaidExcLAEUSD],
			SUM([InternalCedeLAEPaidUSD]) [InternalCedeLAEPaidUSD],
			SUM([OutstandingClaimsOrig]) [OutstandingClaimsOrig],
			SUM([OutstandingClaimsExcLAEOrig]) [OutstandingClaimsExcLAEOrig],
			SUM([OutstandingLAEOrig]) [OutstandingLAEOrig],
			SUM([ExternalCedeOutstandingClaimsOrig]) [ExternalCedeOutstandingClaimsOrig],
			SUM([ExternalCedeOutstandingClaimsExcLAEOrig]) [ExternalCedeOutstandingClaimsExcLAEOrig],
			SUM([ExternalCedeOutstandingLAEOrig]) [ExternalCedeOutstandingLAEOrig],
			SUM([InternalCedeOutstandingClaimsOrig]) [InternalCedeOutstandingClaimsOrig],
			SUM([InternalCedeOutstandingClaimsExcLAEOrig]) [InternalCedeOutstandingClaimsExcLAEOrig],
			SUM([InternalCedeOutstandingLAEOrig]) [InternalCedeOutstandingLAEOrig],
			SUM([OutstandingClaimsUSD]) [OutstandingClaimsUSD],
			SUM([OutstandingClaimsExcLAEUSD]) [OutstandingClaimsExcLAEUSD],
			SUM([OutstandingLAEUSD]) [OutstandingLAEUSD],
			SUM([ExternalCedeOutstandingClaimsUSD]) [ExternalCedeOutstandingClaimsUSD],
			SUM([ExternalCedeOutstandingClaimsExcLAEUSD]) [ExternalCedeOutstandingClaimsExcLAEUSD],
			SUM([ExternalCedeOutstandingLAEUSD]) [ExternalCedeOutstandingLAEUSD],
			SUM([InternalCedeOutstandingClaimsUSD]) [InternalCedeOutstandingClaimsUSD],
			SUM([InternalCedeOutstandingClaimsExcLAEUSD]) [InternalCedeOutstandingClaimsExcLAEUSD],
			SUM([InternalCedeOutstandingLAEUSD]) [InternalCedeOutstandingLAEUSD]
		FROM [tmpdb].[Claim]
		GROUP BY [InsertAuditKey],
			[DataSourceKey],
			[src_Code],
			[PolicyContractKey],
			[YearKey],
			[ClaimDetailKey],
			[OriginalCurrencyKey],
			[OrganisationKey],
			[LedgerCodeKey],
			[SolvencyClassKey],
			[AccountingDateKey],
			[EdwDateKey],
			[ParticipantKey],
			[SolvencyLocationKey],
			[SCRLocationKey],
			[RiskCodeKey],
			[InternalCessionPercent]
		HAVING SUM([ClaimsPaidOrig]) != 0
			OR SUM([ClaimsPaidExcLAEOrig]) != 0
			OR SUM([LAEPaidOrig]) != 0
			OR SUM([ExternalCedeClaimsPaidOrig]) != 0
			OR SUM([ExternalCedeClaimsPaidExcLAEOrig]) != 0
			OR SUM([ExternalCedeLAEPaidOrig]) != 0
			OR SUM([InternalCedeClaimsPaidOrig]) != 0
			OR SUM([InternalCedeClaimsPaidExcLAEOrig]) != 0
			OR SUM([InternalCedeLAEPaidOrig]) != 0
			OR SUM([ClaimsPaidUSD]) != 0
			OR SUM([ClaimsPaidExcLAEUSD]) != 0
			OR SUM([LAEPaidUSD]) != 0
			OR SUM([ExternalCedeClaimsPaidUSD]) != 0
			OR SUM([ExternalCedeClaimsPaidExcLAEUSD]) != 0
			OR SUM([ExternalCedeLAEPaidUSD]) != 0
			OR SUM([InternalCedeClaimsPaidUSD]) != 0
			OR SUM([InternalCedeClaimsPaidExcLAEUSD]) != 0
			OR SUM([InternalCedeLAEPaidUSD]) != 0
			OR SUM([OutstandingClaimsOrig]) != 0
			OR SUM([OutstandingClaimsExcLAEOrig]) != 0
			OR SUM([OutstandingLAEOrig]) != 0
			OR SUM([ExternalCedeOutstandingClaimsOrig]) != 0
			OR SUM([ExternalCedeOutstandingClaimsExcLAEOrig]) != 0
			OR SUM([ExternalCedeOutstandingLAEOrig]) != 0
			OR SUM([InternalCedeOutstandingClaimsOrig]) != 0
			OR SUM([InternalCedeOutstandingClaimsExcLAEOrig]) != 0
			OR SUM([InternalCedeOutstandingLAEOrig]) != 0
			OR SUM([OutstandingClaimsUSD]) != 0
			OR SUM([OutstandingClaimsExcLAEUSD]) != 0
			OR SUM([OutstandingLAEUSD]) != 0
			OR SUM([ExternalCedeOutstandingClaimsUSD]) != 0
			OR SUM([ExternalCedeOutstandingClaimsExcLAEUSD]) != 0
			OR SUM([ExternalCedeOutstandingLAEUSD]) != 0
			OR SUM([InternalCedeOutstandingClaimsUSD]) != 0
			OR SUM([InternalCedeOutstandingClaimsExcLAEUSD]) != 0
			OR SUM([InternalCedeOutstandingLAEUSD]) != 0
	
		SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()

		--UPDATE STATISTICS [amlg].[fctClaim]
		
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

