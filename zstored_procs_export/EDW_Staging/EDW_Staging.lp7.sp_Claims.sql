-- Database: EDW_Staging
-- Schema: lp7
-- Procedure: sp_Claims


--SELECT CRR, LSYN, COR, CFIL1, CFIL2, [SNAD], SUM([COS-I-S]) [COS-I-S], SUM([COS-F-S]) [COS-F-S], SUM([CIN-I-S]) [CIN-I-S], SUM([CIN-F-S]) [CIN-F-S] FROM [lp7].[Claims] WHERE TransferringLogic = 'LMC - T' GROUP BY TransferringLogic, IsActive, CRR, LSYN, COR, CFIL1, CFIL2, [SNAD] 
--SELECT distinct TransferringLogic FROM [lp7].[Claims] WHERE TransferringLogic = 'LMC - N' GROUP BY TransferringLogic, CRR, COR, CFIL1, CFIL2, [SNAD] HAVING ISNULL(SUM([COS-I-S]), 0) <> 0 ORDER BY CRR

--EXEC [lp7].[sp_Claims] '2019-04-13','2020-12-21', '2024-01-01'
--EXEC [lp7].[sp_ActiveTriage] '2020-12-30'
CREATE PROCEDURE [lp7].[sp_Claims]
	(
		@dtBrusselsProcess DATETIME,
		@dtTransfer DATETIME,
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
	**		2023-11-14	Colin Daley			SD-259897 deleting non-zero claims paid amounts which do not have a SNAD and cause the Part 7 upload to fail (related to SD-241925)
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

	TRUNCATE TABLE [lp7].[Claims]
	--DELETE [lp7].[Claims] WHERE [TD] > @dtTransfer;

	INSERT INTO	[lp7].[Claims]
		(
			[InsertDatetime],
			[Islead],
			[IsTransferring],
			[TransferringLogic],
			[UMR],
			[CRR],
			[CHP],
			[UCR],
			[COR],
			[MCR],
			[OSND],
			[SNAD],
			[SYN],
			[LSYN],
			[LBC],
			[LBP],
			[TPM],
			[MOP],
			[CTT],
			[RIT],
			[LOD/RAD],
			[RCC-C],
			[CFIL],
			[CFIL1],
			[CFIL2],
			[CRRL],
			[TD],
			[YOA],
			[COCCY],
			[CSCCY],
			[CROE],
			[DMC],
			[CLI],
			[SSS],
			[AFC],
			[AFCP],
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
			[CPTT-I-O],
			[CPTT-F-O],
			[CPTT-FNLB-O],
			[CPTT-VAT-O],
			[CPTT-F-NOVAT-O],
			[CPTT-F-VATEX-O],
			[COS-I-O],
			[COS-F-O],
			[CIN-I-O],
			[CIN-F-O],
			[CRCHTT-O],
			[CRCH-O],
			[CEDTT-O],
			[CED-O],
			[CROCTT-O],
			[CROC-O],
			[CPTT-I-S],
			[CPTT-F-S],
			[CPTT-FNLB-S],
			[CPTT-VAT-S],
			[CPTT-F-NOVAT-S],
			[CPTT-F-VATEX-S],
			[COS-I-S],
			[COS-F-S],
			[CIN-I-S],
			[CIN-F-S],
			[CRCHTT-S],
			[CRCH-S],
			[CEDTT-S],
			[CED-S],
			[CROCTT-S],
			[CROC-S],
			[A-DBE],
			[A-UBE],
			[A-DUR],
			[A-DURM],
			[A-ARR],
			[A-WMC],
			[A-BA],
			[A-BL],
			[A-FQP],
			[A-FQC],
			[A-TOB],
			[A-DTOB],
			[A-GEN],
			[A-INF],
			[A-INC],
			[A-ICD],
			[A-WP],
			[A-OPT],
			[A-DB],
			--[UNREC],
			[SSY],
			--[RID],
			[LDL],
			[CRI]
		)
		SELECT 
			[InsertDatetime] = @dtGetDate,
			[Islead],
			[IsTransferring],
			[TransferringLogic],
			[UMR],
			[CRR],
			[CHP],
			[UCR],
			[COR],
			[MCR],
			[OSND],
			[SNAD],
			[SYN],
			[LSYN],
			[LBC],
			[LBP],
			[TPM],
			[MOP],
			[CTT],
			[RIT],
			[LOD/RAD],
			[RCC-C],
			[CFIL],
			[CFIL1],
			[CFIL2],
			[CRRL],
			[TD],
			[YOA],
			[COCCY],
			[CSCCY],
			[CROE],
			[DMC],
			[CLI],
			[SSS],
			[AFC],
			[AFCP],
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
			[CPTT-I-O],
			[CPTT-F-O],
			[CPTT-FNLB-O],
			[CPTT-VAT-O],
			[CPTT-F-NOVAT-O],
			[CPTT-F-VATEX-O],
			[COS-I-O],
			[COS-F-O],
			[CIN-I-O],
			[CIN-F-O],
			[CRCHTT-O],
			[CRCH-O],
			[CEDTT-O],
			[CED-O],
			[CROCTT-O],
			[CROC-O],
			[CPTT-I-S],
			[CPTT-F-S],
			[CPTT-FNLB-S],
			[CPTT-VAT-S],
			[CPTT-F-NOVAT-S],
			[CPTT-F-VATEX-S],
			[COS-I-S],
			[COS-F-S],
			[CIN-I-S],
			[CIN-F-S],
			[CRCHTT-S],
			[CRCH-S],
			[CEDTT-S],
			[CED-S],
			[CROCTT-S],
			[CROC-S],
			[A-DBE],
			[A-UBE],
			[A-DUR],
			[A-DURM],
			[A-ARR],
			[A-WMC],
			[A-BA],
			[A-BL],
			[A-FQP],
			[A-FQC],
			[A-TOB],
			[A-DTOB],
			[A-GEN],
			[A-INF],
			[A-INC],
			[A-ICD],
			[A-WP],
			[A-OPT],
			[A-DB],
			--[UNREC],
			[SSY],
			--[RID],
			[LDL],
			[CRI]
		FROM 
			(
			SELECT	
					[Islead]=		CASE 
									WHEN mstr.[LeadFollow] = 'Y' THEN 1
									WHEN mstr.[LeadFollow] = 'N' THEN 0
									WHEN 'L2232' IN (ldr.[sBrokerCode], ldr2.[sBrokerCode]) THEN 1 
									ELSE 0 
									END
					,[IsTransferring] =		CASE 
											/*--due to some dodgy signings continue to look at master list where available
											WHEN mstr.[TransStatus] = 'T' THEN 1 
											WHEN mstr.[TransStatus] = 'N' THEN 0  
											--due to some dodgy signings continue to look at master list where available*/
											--Post Transfer - Bureau Business - The Part VII Trust Fund Codes will be the sole indicator that a premium or claim transaction is Part VII transferred
											WHEN /*mstr.[TransStatus] is null and*/ llc.[ClaimMovementDate] >= @dtTransfer THEN
												CASE 
												WHEN tfc.[Code] IS NULL 
												THEN 0 
												ELSE 1 
												END
											WHEN mstr.[TransStatus] = 'T' THEN 1 
											WHEN mstr.[TransStatus] = 'N' THEN 0 
											WHEN ISNULL(too.[SCODE], '') = 'LBRU' THEN 0 
											WHEN pol.[dtPeriodFrom] >= @dtBrusselsProcess THEN 0
											END
					,[TransferringLogic] =	CASE  
											/*--due to some dodgy signings continue to look at master list where available
											WHEN mstr.[TransStatus] = 'T' THEN 'MasterList T' 
											WHEN mstr.[TransStatus] = 'N' THEN 'MasterList N'
											--due to some dodgy signings continue to look at master list where available*/
											WHEN /*mstr.[TransStatus] is null and*/ llc.[ClaimMovementDate] >= @dtTransfer THEN
												CASE 
												WHEN tfc.[Code] IS NULL 
												THEN 'Part 7 Trust Fund Indicator - N' 
												ELSE 'Part 7 Trust Fund Indicator - ' + llc.[TrustFund]
												END
											WHEN mstr.[TransStatus] = 'T' THEN 'MasterList T' 
											WHEN mstr.[TransStatus] = 'N' THEN 'MasterList N' 
											WHEN pol.[dtPeriodFrom] >=  '2019-01-01' AND pol.[dtPeriodFrom] < @dtBrusselsProcess THEN 'Interim'
											WHEN ISNULL(too.[SCODE], '') = 'LBRU' THEN 'Already Brussels' 
											WHEN pol.[dtPeriodFrom] >= @dtBrusselsProcess THEN 'Incepted After Lloyds Brussels new business cut off'
											END
					,[UMR]=			RTRIM(COALESCE(m.[u1_r_lmr], pol.[sUMR], '{NONE}'))
					,[CRR]=			RTRIM(COALESCE(m.[u1_r_corr_uw_ref], m1.[i5_r_corr_uwref], ps.[sSectionReference], '{NONE}'))
					,[CHP]= 		CASE WHEN ISNULL(tmpol.[sTypeOfMasterPolicy], 'Open Market') != 'Open Market' THEN llocov.[CoverHolderPIN] ELSE '{NONE}' END
					,[UCR]=			COALESCE(m1.[i5_r_ucr], llc.[UCR], '{NONE}') COLLATE DATABASE_DEFAULT
					,[COR] = 		ISNULL(llc.[SCMReference], '{NONE}') COLLATE DATABASE_DEFAULT
					,[MCR] = 		ISNULL(SUBSTRING(llc.[SCMReference],2,20), '') COLLATE DATABASE_DEFAULT
					,[OSND]=		ISNULL(m1.[i5_r_orig_lpso_no], 'NNNNN') + ' - ' + ISNULL(CONVERT(VARCHAR, m1.[i5_d_orig_lpso_dte], 103), '01/01/9999')
					--LPSO versions are rare on claims and do not come through Openbox. It would require a total rewrite of claim payments to include them so hard-coded to 01
					,[SNAD]=		ISNULL(llc.[lpsono], 'NNNNN') + ' - ' + ISNULL(CONVERT(VARCHAR, llc.[lpsodate], 103), '01/01/9999') COLLATE DATABASE_DEFAULT + ' 01'
					,[SYN]=			ISNULL(m1.[i5_c_synd], '')	
					,[LSYN]=		COALESCE(CASE 
										WHEN SUBSTRING(ldr.[sBrokerCode], 1, 1) = 'L' AND ISNUMERIC(SUBSTRING(ldr.[sBrokerCode], 2, 4)) = 1 AND LEN(ldr.[sBrokerCode]) BETWEEN 4 AND 5 THEN RIGHT('0' + SUBSTRING(ldr.[sBrokerCode], 2, 4), 4) 
										WHEN SUBSTRING(ldr2.[sBrokerCode], 1, 1) = 'L' AND ISNUMERIC(SUBSTRING(ldr2.[sBrokerCode], 2, 4)) = 1  AND LEN(ldr2.[sBrokerCode]) BETWEEN 4 AND 5 THEN RIGHT('0' + SUBSTRING(ldr2.[sBrokerCode], 2, 4), 4) 
										END, '-1')
					,[LBC]=			COALESCE(bkr.[sBrokerCode], '{NONE}')
					,[LBP]=			COALESCE(CONVERT(VARCHAR(6), NULLIF(bkr.[sBrokerPseudonym],'')), '{NONE}') 
					,[TPM]=			'XIS'
					,[MOP]=			CASE 
									WHEN ISNULL(tmpol.[sTypeOfMasterPolicy], 'Open Market') = 'Open Market' THEN 'OM'
									WHEN tmpol.[sTypeOfMasterPolicy] LIKE '%Lineslip%' THEN 'LS'
									WHEN tmpol.[sTypeOfMasterPolicy] LIKE '%Consortium%' THEN 'CON'
									ELSE 'BIN'
									END
					,[CTT]=			CASE RIGHT(llc.[FIL4],1)
									WHEN '1' THEN 'DR'
									WHEN '2' THEN 'FR'
									WHEN '3' THEN 'XL'
									WHEN '4' THEN 'TR'
									ELSE '{NONE}' --default
									END
									/*this would have been our own logic but MDC rejects clashes with the above
									CASE 
									WHEN ISNULL(pf.[sAccountRIContact], '') = '' 
									THEN 'DR' 
									ELSE 'FR' 
									END*/
					,[RIT]=			CASE 
									--WHEN ISNULL(pf.[sAccountRIContact], '') = '' 
									WHEN RIGHT(llc.[FIL4],1) = '1'
									THEN 'ZZ' 
									ELSE	CASE 
											WHEN ISNULL(ps.[dExcessOf], 0) <> 0 
											THEN 'NP' 
											ELSE 'PR' 
											END
									END
					,[LOD/RAD]=		CASE 
									--WHEN ISNULL(pf.[sAccountRIContact], '') = '' 
									WHEN RIGHT(llc.[FIL4],1) = '1'
									THEN '{Z}' 
									ELSE	CASE tp.[sTypeOfPeriod]
											WHEN 'Losses occurring during' THEN 'LOD'
											WHEN 'Risks attaching during' THEN 'RAD'
											ELSE 'LOD' --default for now
											END
									END
		
					,[RCC-C] = 		COALESCE(llc.[RCC], '{ZZ}')
					,[CFIL] = 		ISNULL(llc.[FIL2], '')
					,[CFIL1] = 		COALESCE(m.[u1_c_fil1], m1.[i5_c_fil4], llc.[FIL4], '{ZZ}')
					,[CFIL2] = 		COALESCE(tfil42.[sFILCode4], '{ZZ}') --bug in EDW loading llc.[2ndFIL4]
					,[CRRL] = 		COALESCE(NULLIF(llc.[CountryOfRegulation], ''), '{Z}')
					,[TD] =			ISNULL(c.[u1_d_actl_pay_date], llc.[ClaimMovementDate])
					,[YOA] = 		COALESCE(CONVERT(CHAR(4), m1.[i5_r_yr_ac]), CONVERT(CHAR(4), m.[u1_d_yr_ac]), '')
					,[COCCY] =		COALESCE(llc.[OriginalCCY], 'Z')
					,[CSCCY] = 		COALESCE(llc.[SettlementCCY], 'Z')
					,[CROE] =		CONVERT(DECIMAL(18,4), cm.[dSettROE])
					,[DMC]=			REPLACE(REPLACE(COALESCE(NULLIF(m.[u1_c_country_orig], ''), NULLIF(idc.[ISO Alpha-2 Code], ''), '{Z}'), 'AN', 'CW'), 'XC','{Z}')
					,[CLI]=			'N' --may have to be blank or y/n

					,[SSS]=			ISNULL(m1.[i5_p_sign_line], -1)
					,[AFC]=			'N'
					,[AFCP]=		'N'
					,[DOL]=			COALESCE(llc.[DateofLossFrom], llc.[DateAdvised], m1.[i5_d_adv], '9999-01-01')
					,[CND] = 		COALESCE(CONVERT(VARCHAR, CONVERT(DATETIME, llc.[DateAdvised]), 23), '9999-01-01')
					,[CAT]=			COALESCE(NULLIF(llc.[CatCode], '-9999'), '')
					,[CLL]=			COALESCE(NULLIF(clm.[sLocationDescription], 'TBA'), '{Z}')
					,[CLN]=			COALESCE(llc.[ClaimAssured], '{NONE}')
					,[CDOB]=		'9999-01-01'
					,[CLMC]=		'{Z}'
					,[CLA]=			''  
					,[CST]=			CASE WHEN ISNULL(llc.[STATUS],'') = 'C' THEN 'Closed' ELSE 'Open' END
					,[CRD]=			NULL
			
					,[CPTT-I-O] = 		-ISNULL((CASE WHEN llc.[TransactionType] = 'Indemnity' THEN llc.[OCSyndicatePaidtoDate] ELSE 0 END), 0)
					,[CPTT-F-O] = 		-ISNULL((CASE WHEN llc.[TransactionType] = 'Fee' THEN llc.[OCSyndicatePaidtoDate] ELSE 0 END), 0)
					,[CPTT-FNLB-O]=		0
					,[CPTT-VAT-O]=		c.[u1_a_synd_vat_amnt]
					,[CPTT-F-NOVAT-O]=	CASE WHEN ISNULL(c.[u1_a_synd_vat_amnt], 0) = 0 THEN -ISNULL((CASE WHEN llc.[TransactionType] = 'Fee' THEN llc.[OCSyndicatePaidtoDate] ELSE 0 END), 0) END
					,[CPTT-F-VATEX-O]=	CASE WHEN ISNULL(c.[u1_a_synd_vat_amnt], 0) = 0 THEN -ISNULL((CASE WHEN llc.[TransactionType] = 'Fee' THEN llc.[OCSyndicatePaidtoDate] ELSE 0 END), 0) END
			
					,[COS-I-O] = 		-(CASE WHEN llc.[TransactionType] = 'Indemnity' THEN llc.[OCSyndicateOutstanding] ELSE 0 END)
					,[COS-F-O] = 		-(CASE WHEN llc.[TransactionType] = 'Fee' THEN llc.[OCSyndicateOutstanding] ELSE 0 END)
					,[CIN-I-O] = 		-(CASE WHEN llc.[TransactionType] = 'Indemnity' THEN ISNULL(llc.[OCSyndicatePaidtoDate], 0) + ISNULL([OCSyndicateOutstanding], 0) ELSE 0 END)
					,[CIN-F-O] = 		-(CASE WHEN llc.[TransactionType] = 'Fee' THEN ISNULL(llc.[OCSyndicatePaidtoDate], 0) + ISNULL([OCSyndicateOutstanding], 0) ELSE 0 END)
					--,[NRD-O] = 		-(CASE WHEN pay.[sPaymentType] LIKE '%Recovery%' THEN llc.[OCSyndicatePaidtoDate] ELSE 0 END)  --requirement removed
					,[CRCHTT-O] = 		NULL
					,[CRCH-O] = 		NULL
					,[CEDTT-O] = 		NULL
					,[CED-O] = 			NULL
					,[CROCTT-O] = 		NULL
					,[CROC-O] = 		NULL
			
					,[CPTT-I-S] = 		-ISNULL((CASE WHEN llc.[TransactionType] = 'Indemnity' THEN llc.[SettlementCCYSyndicatePaidtoDate] ELSE 0 END), 0)
					,[CPTT-F-S] = 		-ISNULL((CASE WHEN llc.[TransactionType] = 'Fee' THEN llc.[SettlementCCYSyndicatePaidtoDate] ELSE 0 END), 0)
					,[CPTT-FNLB-S]=		0
					,[CPTT-VAT-S]=		c.[u1_a_synd_vat_amnt] / ad.[u1_p_roe]
					,[CPTT-F-NOVAT-S]=	CASE WHEN ISNULL(c.[u1_a_synd_vat_amnt], 0) = 0 THEN -ISNULL((CASE WHEN llc.[TransactionType] = 'Fee' THEN llc.[SettlementCCYSyndicatePaidtoDate] ELSE 0 END), 0) END
					,[CPTT-F-VATEX-S]=	CASE WHEN ISNULL(c.[u1_a_synd_vat_amnt], 0) = 0 THEN -ISNULL((CASE WHEN llc.[TransactionType] = 'Fee' THEN llc.[SettlementCCYSyndicatePaidtoDate] ELSE 0 END), 0) END
					,[COS-I-S] = 		-(CASE WHEN llc.[TransactionType] = 'Indemnity' THEN llc.[SettlementCCYSyndicateOutstanding] ELSE 0 END)
					,[COS-F-S] = 		-(CASE WHEN llc.[TransactionType] = 'Fee' THEN llc.[SettlementCCYSyndicateOutstanding] ELSE 0 END)
					,[CIN-I-S] = 		-(CASE WHEN llc.[TransactionType] = 'Indemnity' THEN ISNULL(llc.[SettlementCCYSyndicatePaidtoDate], 0) + ISNULL(llc.[SettlementCCYSyndicateOutstanding], 0) ELSE 0 END)
					,[CIN-F-S] = 		-(CASE WHEN llc.[TransactionType] = 'Fee' THEN ISNULL(llc.[SettlementCCYSyndicatePaidtoDate], 0) + ISNULL(llc.[SettlementCCYSyndicateOutstanding], 0) ELSE 0 END)
					--,[NRD-S] = 			-(CASE WHEN pay.[sPaymentType] LIKE '%Recovery%' THEN llc.[SettlementCCYSyndicatePaidtoDate] ELSE 0 END) --requirement removed
					,[CRCHTT-S] = 		NULL
					,[CRCH-S] = 		NULL
					,[CEDTT-S] = 		NULL
					,[CED-S] = 			NULL
					,[CROCTT-S] = 		NULL
					,[CROC-S] = 		NULL
					,[A-DBE]=			NULL
					,[A-UBE]=			NULL
					,[A-DUR]=			NULL
					,[A-DURM]=			NULL
					,[A-ARR]=			NULL
					,[A-WMC]=			NULL
					,[A-BA]=			-1
					,[A-BL]=			NULL
					,[A-FQP]=			NULL
					,[A-FQC]=			NULL
					,[A-TOB]=			NULL
					,[A-DTOB]=			NULL
					,[A-GEN]=			NULL
					,[A-INF]=			NULL
					,[A-INC]=			NULL
					,[A-ICD]=			NULL
					,[A-WP]=			NULL
					,[A-OPT]=			NULL
					,[A-DB]=			NULL
					,[SSY]=				'Openbox'
					,[LDL]=			clm.[sClaimDescription]
					,[CRI]=				'S'--Standard
					,ROW_NUMBER() OVER (PARTITION BY m1.[lClaimKey], m1.[i5_c_orig_curr], m1.[i5_c_sett_curr], llc.[TransactionType], llc.[ClaimMovementDate], llc.[LatestMovementReference] 
										ORDER BY m.[u1_r_lpso_ref_ver] DESC, m.[u1_r_transn_key_date] DESC, m.[u1_r_transn_key_no] DESC, pol.[nVersion] DESC, pa.[nVersion] DESC) latestversion
			FROM	[AW_SRC].[openbox_insight].[m1_6_claims] m1 
			LEFT JOIN	[AW_SRC].[openbox_insight].[Claim] clm ON clm.[lClaimKey] = m1.[lClaimKey]
			LEFT JOIN	[EDW_PREPROD].[dbo].[LOOKUP_LLOYDS_CLAIM] llc  ON llc.[lClaimSummaryKey] = clm.[lClaimKey]
																	AND llc.[OriginalCCY] = m1.[i5_c_orig_curr]
																	AND llc.[SettlementCCY] = m1.[i5_c_sett_curr]
	
			LEFT JOIN	[lp7].[MasterList_Concise] mstr ON mstr.[OrigSigningNumber] = m1.[i5_r_orig_lpso_no] AND mstr.[OrigSigningDate] = m1.[i5_d_orig_lpso_dte] 
			LEFT JOIN	[AW_SRC].[openbox_insight].[Policy] pol ON pol.[lPolicyKey] = clm.[lPolicyKey]-- c.[i3_n_omr]
			LEFT JOIN	(
				SELECT 
					[sBrokerCode], 
					MIN([sBrokerPseudonym]) [sBrokerPseudonym] -- sBrokerCode -> sBrokerPseudonym is currently uniform but not enforced
				FROM [AW_SRC].[openbox_insight].[Contact] 
				GROUP BY [sBrokerCode]
						) bkr ON bkr.[sBrokerCode] = m1.[i5_c_bkr] --c.[u1_c_bkr]
			LEFT JOIN	[AW_SRC].[openbox_insight].[PolicyFolder] pf ON pf.[lPolicyFolderKey] = pol.[lPolicyFolderKey]
			LEFT JOIN	[AW_SRC].[openbox_insight].[TypeOfMasterPolicy] tmpol ON tmpol.[lTypeOfMasterPolicyKey] = pf.lTypeOfMasterPolicyKey
			LEFT JOIN	[AW_SRC].[openbox_insight].[PolicyActivity] pa ON pa.[lPolicyActivityKey] = clm.[lPolicyActivityKey]
			LEFT JOIN	[AW_SRC].[openbox_insight].[PolicySection] ps ON ps.[lPolicyActivityKey] = pa.[lPolicyActivityKey]
			LEFT JOIN	[AW_SRC].[openbox_insight].[Contact] ldr ON ldr.[lContactKey] = pa.[lLeaderContactKey]
			LEFT JOIN	[AW_SRC].[openbox_insight].[Contact] ldr2 ON ldr2.[lContactKey] = pa.[lLeader2ContactKey]
			LEFT JOIN	[AW_SRC].[openbox_insight].[TypeOfPeriod] tp ON tp.[lTypeOfPeriodKey] = ps.[lPSTypeOfPeriodKey]
			LEFT JOIN	[AW_SRC].[openbox_insight].[TYPEOFOFFICE] too ON too.[LTYPEOFOFFICEKEY] = pa.[lTypeOfOffice]

	
			LEFT JOIN	[AW_SRC].[openbox_insight].[ClaimMovementBureauLloyds] cmbl ON  cmbl.[lClaimMovementKey] = llc.[lClaimMovementKey]
			LEFT JOIN	[AW_SRC].[openbox_insight].[ClaimBureauLloyds] cbl ON  cbl.[lClaimKey] = llc.[lClaimSummaryKey]
			LEFT JOIN	[AW_SRC].[openbox_insight].[TypeOfFILCode4] tfil42 ON TFIL42.lTypeOfFILCode4Key = cbl.lLatestTypeOfFILCode4SecondKey
			LEFT JOIN	[AW_SRC].[openbox_insight].[ClaimMovement] cm ON cm.[lClaimMovementKey] = cmbl.[lClaimMovementKey]
			LEFT JOIN	[AW_SRC].[openbox_insight].[PaymentType] pay ON pay.[lPaymentTypeKey] = cm.[lPaymentTypeKey]
			LEFT JOIN	[AW_SRC].[openbox_insight].[ZoneCountry] zasc ON zasc.[lCountryKey] = ps.[LASSUREDDOMICILE]
			LEFT JOIN	[MDS].[mdm].[Location] idl ON idl.[Code] COLLATE DATABASE_DEFAULT = zasc.[sCountry]
			LEFT JOIN	[MDS].[mdm].[Country] idc ON idc.[ID] = idl.[Country_ID]
			LEFT JOIN	[MDS].[mdm].[Lists] tfc ON tfc.[Code] = llc.[TrustFund] AND tfc.[Name] = 'Lloyds Part VII Trust Fund Code'
		
			LEFT JOIN	[AW_SRC].[openbox_insight].[u1_1_main] m ON m.[u1_r_lpso_no] = llc.[lpsono] COLLATE DATABASE_DEFAULT  AND m.[u1_r_lpso_date] = llc.[lpsodate] --ON m.[u1_r_lpso_no] = RIGHT(delta.[reverseSNAD], 5) COLLATE DATABASE_DEFAULT  AND m.[u1_r_lpso_date] = CONVERT(DATETIME, LEFT(delta.[reverseSNAD],  10), 103) --
			LEFT JOIN	[AW_SRC].[openbox_insight].[u1_2_additional] ad ON m.[u1_r_transn_key_no] = ad.[u1_r_transn_key_no] AND m.[u1_r_transn_key_date] = ad.[u1_r_transn_key_date]
			LEFT JOIN	[AW_SRC].[openbox_insight].[u1_b_values_cash] c ON m.[u1_r_transn_key_no] = c.[u1_r_transn_key_no] AND m.[u1_r_transn_key_date] = c.[u1_r_transn_key_date]
																		AND	c.[u1_c_usr_split_cd] IN (0,1)      -- exclude user splits
																		AND	c.[u1_c_instal_split_cd] IN (0,1)   -- exclude instalment splits
			
			LEFT JOIN (
					SELECT		llo.[UMR],
								ISNULL(NULLIF(mstr.[CoverHolderPIN], 'N/A'), NULLIF(llo.[CoverHolderPIN], 'N/A')) [CoverholderPIN],
								ROW_NUMBER() OVER (PARTITION BY llo.[UMR] ORDER BY SUM(llo.[Written_Premium_USD_Reporting]) DESC) [predominantPIN]
					FROM		[EDW_PREPROD].[dbo].[LOOKUP_LLOYDS_OPENBOX] llo 
					LEFT JOIN	[EDW_PREPROD].[dbo].[LOOKUP_LLOYDS_OPENBOX] mstr ON mstr.[PolicyNumber] = llo.[Master_Policy]
					GROUP BY	llo.[UMR],
								ISNULL(NULLIF(mstr.[CoverHolderPIN], 'N/A'), NULLIF(llo.[CoverHolderPIN], 'N/A'))
					) llocov ON llocov.[UMR] COLLATE DATABASE_DEFAULT = pol.[sUMR] AND llocov.[predominantPIN] = 1
			WHERE (ISNULL(c.[u1_d_actl_pay_date], llc.[ClaimMovementDate]) >= @dtTransfer OR NOT mstr.[TransStatus] IS NULL) 
		) scm
		WHERE latestversion = 1
	
	SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
	
	-- deleting non-zero claims paid amounts for 17 Oct 2023 which do not have a SNAD
	DELETE
	FROM lp7.Claims 
	WHERE snad = 'NNNNN - 01/01/9999 01' 
	AND CAST(TD AS DATE) = '2023-10-17'  
	AND ([CPTT-I-O] <> 0 OR [CPTT-F-O] <> 0)

	UPDATE STATISTICS [lp7].[Claims]
	
	---------------------------------------- Validation Errors ------------------------------------------	

	--Invalid Syndicates
	UPDATE	clms 
	SET		[LSYN] = ISNULL(syn.[Code], '-1')
	FROM	[lp7].[Claims] clms
	LEFT JOIN	[MDS].[mdm].[Lloyds_Syndicate] syn ON CONVERT(INT, syn.[Code]) = CONVERT(INT, clms.[LSYN])


	--binder business was entered as open market prior to 2015
	UPDATE	clms
	SET		[CHP] = latestYOA.[CHP],
			[MOP] = latestYOA.[MOP]
	FROM	[lp7].[Claims] clms
	JOIN
		(
			SELECT	[UMR],
					[CHP],
					[MOP],
					ROW_NUMBER() OVER (PARTITION BY [UMR] ORDER BY [YOA] DESC) yoa
			FROM	[lp7].[Claims] clms
			WHERE	[MOP] = 'BIN'
		) latestYOA ON clms.[UMR] = latestYOA.[UMR] AND latestYOA.yoa = 1
	WHERE	clms.[YOA] = 2014


	-------------------------------------------Triage--------------------------------------

	--Combined FIL Code Status
	UPDATE		clms
	SET			[IsCombinedFilCodeEEA] = 
				CASE 
				WHEN 1 IN (ISNULL(fil1.[Regulated Excluded Code_Code], 0), ISNULL(fil2.[Regulated Excluded Code_Code], 0)) THEN 0
				WHEN 'T' IN (fil1.[Part 7 Transferring Status_Code], fil2.[Part 7 Transferring Status_Code]) THEN 1
				WHEN 'U' IN (fil1.[Part 7 Transferring Status_Code], fil2.[Part 7 Transferring Status_Code]) THEN NULL
				WHEN fil1.[Part 7 Transferring Status_Code] = 'N' AND (fil2.[Part 7 Transferring Status_Code] IN ('I', 'N') OR [CFIL2] = '{ZZ}') THEN 0
				ELSE NULL
				END
	FROM		[lp7].[Claims] clms
	LEFT JOIN	[MDS].[mdm].[Lloyds_Fil_Codes] fil1 ON clms.[CFIL1] = fil1.[Code]
	LEFT JOIN	[MDS].[mdm].[Lloyds_Fil_Codes] fil2 ON clms.[CFIL2] = fil2.[Code]


	--Part 7 Transfer Triage
	
	
	--Trust Fund Code update since transfer overrules previous triage including master list
	UPDATE		clms
	SET			[IsTransferring] = [IsTransferringTrustFundCode],
				[TransferringLogic] = [TransferringLogicTrustFundCode]
	FROM		[lp7].[Claims] clms
	JOIN	(
		SELECT	[MCR], 
				[IsTransferring] [IsTransferringTrustFundCode], 
				[TransferringLogic] [TransferringLogicTrustFundCode], 
				ROW_NUMBER() OVER (PARTITION BY [MCR] ORDER BY [TD] DESC, [ID]) [mostRecent]
		FROM	[lp7].[Claims]
		WHERE	LEFT([TransferringLogic], 27) = 'Part 7 Trust Fund Indicator'
			) TrustFundCode ON TrustFundCode.[MCR] = clms.[MCR] AND TrustFundCode.[mostRecent] = 1

	
	--Trust Fund Code update since transfer overrules previous triage including master list
	UPDATE		clms
	SET			[IsTransferring] = [IsTransferringTrustFundCode],
				[TransferringLogic] = [TransferringLogicTrustFundCode]
	FROM		[lp7].[Claims] clms
	JOIN	(
		SELECT	[MCR], 
				[IsTransferring] [IsTransferringTrustFundCode], 
				[TransferringLogic] [TransferringLogicTrustFundCode], 
				ROW_NUMBER() OVER (PARTITION BY [MCR] ORDER BY [TD] DESC, [ID]) [mostRecent]
		FROM	[lp7].[Claims]
		WHERE	LEFT([TransferringLogic], 27) = 'Part 7 Trust Fund Indicator'
			) TrustFundCode ON TrustFundCode.[MCR] = clms.[MCR] AND TrustFundCode.[mostRecent] = 1


	--If RI then must be German Fil Code
	UPDATE		clms
	SET			[IsTransferring] = 0,
				[TransferringLogic] = 'RI (not German)'
	FROM		[lp7].[Claims] clms
	WHERE		[IsTransferring] IS NULL
	--AND			[MOP] = 'OM'
	AND	NOT		clms.[CTT] = 'DR'
	AND	NOT		clms.[IsCombinedFilCodeEEA] = 1

	--Direct OM 



	/* Master list segmentation logic*/

	/*
	--OS1A 
	UPDATE	clms
	SET		[IsTransferring] = 0,
			[TransferringLogic] = 'OS1 - Regulated FIL Code'
	FROM	[lp7].[Claims] clms
	WHERE	clms.[IsTransferring] IS NULL
	--AND		clms.[CTT] = 'DR'
	--AND		clms.[MOP] = 'OM'
	AND		clms.[OSND] IN
	(
		SELECT	[OSND]
		FROM	[lp7].[Claims] clms
		LEFT JOIN	[MDS].[mdm].[Lloyds_Fil_Codes] fil1 ON clms.[CFIL1] = fil1.[Code]
		LEFT JOIN	[MDS].[mdm].[Lloyds_Fil_Codes] fil2 ON clms.[CFIL2] = fil2.[Code]
		WHERE	[IsTransferring] IS NULL
		GROUP BY [OSND]
		HAVING
			SUM(CASE WHEN ISNULL(fil1.[Regulated Excluded Code_Code], 0) = 1 THEN 1 ELSE 0 END) > 0 
		OR	SUM(CASE WHEN ISNULL(fil2.[Regulated Excluded Code_Code], 0) = 1 THEN 1 ELSE 0 END) > 0 
	)


	--OS3 rules. Simpler to apply prior to OS2
	UPDATE	clms
	SET		[IsTransferring] = 1,
			[TransferringLogic] = 'OS3 - Any EEA FIL, RRL, DMC'
	FROM	[lp7].[Claims] clms
	WHERE	clms.[IsTransferring] IS NULL
	--AND		clms.[CTT] = 'DR'
	--AND		clms.[MOP] = 'OM'
	AND		clms.[OSND] IN
	(
		SELECT	[OSND]
		FROM	[lp7].[Claims] clms
		LEFT JOIN	[MDS].[mdm].[Country] dmc ON dmc.[ISO Alpha-2 Code] = clms.[DMC]
		LEFT JOIN	[MDS].[mdm].[Country] rrl ON rrl.[ISO Alpha-2 Code] = clms.[CRRL]
		WHERE	clms.[IsTransferring] IS NULL
		--AND		clms.[CTT] = 'DR'
		--AND		clms.[MOP] = 'OM'
		GROUP BY [OSND]
		HAVING	(	SUM(CASE WHEN ISNULL(dmc.[European Economic Area Member_Code], 0) = 1 THEN 1 ELSE 0 END) > 0 
		AND			SUM(CASE WHEN ISNULL(dmc.[European Economic Area Member_Code], 1) = 0 THEN 1 ELSE 0 END) = 0)
		OR		(	SUM(CASE WHEN ISNULL(rrl.[European Economic Area Member_Code], 0) = 1 THEN 1 ELSE 0 END) > 0 
		AND			SUM(CASE WHEN ISNULL(rrl.[European Economic Area Member_Code], 1) = 0 THEN 1 ELSE 0 END) = 0)
		OR		(	SUM(CASE WHEN ISNULL(clms.[IsCombinedFilCodeEEA], 0) = 1 THEN 1 ELSE 0 END) > 0 
		AND			SUM(CASE WHEN ISNULL(clms.[IsCombinedFilCodeEEA], 1) = 0 THEN 1 ELSE 0 END) = 0)

	)



	--OS2
	UPDATE	clms
	SET		[IsTransferring] = 0,
			[TransferringLogic] = 'OS2 - Non-EEA DMC and 1 other'
	FROM	[lp7].[Claims] clms
	WHERE	clms.[IsTransferring] IS NULL
	--AND		clms.[CTT] = 'DR'
	--AND		clms.[MOP] = 'OM'
	AND		clms.[OSND] IN
	(
		SELECT	[OSND]
		FROM	[lp7].[Claims] clms
		LEFT JOIN	[MDS].[mdm].[Country] dmc ON dmc.[ISO Alpha-2 Code] = clms.[DMC]
		LEFT JOIN	[MDS].[mdm].[Country] rrl ON rrl.[ISO Alpha-2 Code] = clms.[CRRL]
		WHERE	[IsTransferring] IS NULL
		--AND		[CTT] = 'DR'
		--AND		[MOP] = 'OM'
		GROUP BY [OSND]	--OS2 Two or more fields are non-EEA, providing Policyholder Domicile is Non-EEA
		HAVING	(	SUM(CASE WHEN ISNULL(dmc.[European Economic Area Member_Code], 1) = 0 THEN 1 ELSE 0 END) > 0 --Some Non-EEA DMC
				AND	SUM(CASE WHEN ISNULL(dmc.[European Economic Area Member_Code], 0) = 1 THEN 1 ELSE 0 END) = 0)--No EEA DMC
		AND		(
					(	SUM(CASE WHEN ISNULL(rrl.[European Economic Area Member_Code], 1) = 0 THEN 1 ELSE 0 END) > 0 --Some Non-EEA RRL
					AND	SUM(CASE WHEN ISNULL(rrl.[European Economic Area Member_Code], 0) = 1 THEN 1 ELSE 0 END) = 0)--No EEA RRL
			OR		(	SUM(CASE WHEN ISNULL(clms.[IsCombinedFilCodeEEA], 1) = 0 THEN 1 ELSE 0 END) > 0 --Some Non-EEA Combined FIL
					AND	SUM(CASE WHEN ISNULL(clms.[IsCombinedFilCodeEEA], 0) = 1 THEN 1 ELSE 0 END) = 0)--No EEA Combined FIL
				)
	)
	*/





	--------------------- Transaction Triage rules ------------------------

	--1
	UPDATE	clms
	SET		[IsTransferring] = 0,
			[TransferringLogic] = '1 - Regulated FIL Code'
	FROM	[lp7].[Claims] clms
	LEFT JOIN	[MDS].[mdm].[Lloyds_Fil_Codes] fil1 ON clms.[CFIL1] = fil1.[Code]
	LEFT JOIN	[MDS].[mdm].[Lloyds_Fil_Codes] fil2 ON clms.[CFIL2] = fil2.[Code]
	WHERE	[IsTransferring] IS NULL
	AND	(	ISNULL(fil1.[Regulated Excluded Code_Code], 0) = 1
	OR		ISNULL(fil2.[Regulated Excluded Code_Code], 0) = 1 )
	--AND		clms.[CTT] = 'DR'
	--AND		clms.[MOP] = 'OM'

	
	--Last minute change to business incepting 2019-01-01 to 2019-04-12
	UPDATE		clms
	SET			[IsTransferring] = ISNULL(clms.[IsCombinedFilCodeEEA], 0),
				[TransferringLogic] = 'Interim - ' + CASE clms.[IsCombinedFilCodeEEA] WHEN 1 THEN 'T' ELSE 'N' END
	FROM		[lp7].[Claims] clms
	WHERE		clms.[TransferringLogic] = 'Interim'
	
	--5
	UPDATE		clms
	SET			[IsTransferring] = 1,
				[TransferringLogic] = '5 - Mixed OSND - Any EEA FIL, DMC'
	FROM		[lp7].[Claims] clms
	LEFT JOIN	[MDS].[mdm].[Country] dmc ON dmc.[ISO Alpha-2 Code] = clms.[DMC]
	WHERE		clms.[IsTransferring] IS NULL
	--AND			clms.[CTT] = 'DR'
	--AND			clms.[MOP] = 'OM'
	AND	(	--OS4 Any definitively EEA property
			ISNULL(dmc.[European Economic Area Member_Code], 0) = 1	
		OR	clms.[IsCombinedFilCodeEEA] = 1
		)


	--6
	UPDATE		clms
	SET			[IsTransferring] = 0,
				[TransferringLogic] = '6 - Mixed OSND - Non-EEA DMC and 1 other'
	FROM		[lp7].[Claims] clms
	LEFT JOIN	[MDS].[mdm].[Country] dmc ON dmc.[ISO Alpha-2 Code] = clms.[DMC]
	LEFT JOIN	[MDS].[mdm].[Country] rrl ON rrl.[ISO Alpha-2 Code] = clms.[CRRL]
	WHERE		clms.[IsTransferring] IS NULL
	--AND			clms.[CTT] = 'DR'
	--AND			clms.[MOP] = 'OM'
	AND (--OS5 Two or more fields are non-EEA, providing Policyholder Domicile is Non-EEA
		ISNULL(dmc.[European Economic Area Member_Code], 1) = 0	
		AND (
				ISNULL(rrl.[European Economic Area Member_Code], 1) = 0
			OR	clms.[IsCombinedFilCodeEEA] = 0
			)
		)

	--OS6 Everything else is unknown by default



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

