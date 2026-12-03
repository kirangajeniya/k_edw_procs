-- Database: EDW_Staging
-- Schema: lp7
-- Procedure: sp_Premiums



--SELECT CRR, SUM([GPRTT-S]) FROM [lp7].[Premiums] WHERE [IsTransferring] = 1 AND [IsActive] = 1  GROUP BY [CRR] HAVING ISNULL(SUM([GPRTT-S]), 0) <> 0 ORDER BY CRR
--EXEC [lp7].[sp_Premiums] '2019-04-13','2020-12-21', '2021-03-03'
--EXEC [lp7].[sp_ActiveTriage] '2020-12-30'
CREATE PROCEDURE [lp7].[sp_Premiums]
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
	**		2022-06-02	Colin Daley			SD-194650 amending join to [u1_b_values_cash].u1_c_bkr as there is a non-numeric value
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

	DECLARE @dtCreditControlLimit DATETIME = DATEADD(YEAR, -1, @dtGetDate)

	TRUNCATE TABLE [lp7].[Premiums];
	--DELETE [lp7].[Premiums] WHERE [TD] > @dtTransfer;

	WITH BaseUSM AS
	(
		SELECT	[IsLead]=			CASE 
									WHEN mstr.[LeadFollow] = 'Y' THEN 1 
									WHEN mstr.[LeadFollow] = 'N' THEN 0 
									END
				,[IsTransferring]=		CASE 
										/*--due to some dodgy signings continue to look at master list where available
										WHEN mstr.[TransStatus] = 'T' THEN 1 
										WHEN mstr.[TransStatus] = 'N' THEN 0  
										--due to some dodgy signings continue to look at master list where available*/
										--Post Transfer - Bureau Business - The Part VII Trust Fund Codes will be the sole indicator that a premium or claim transaction is Part VII transferred
										WHEN /*mstr.[TransStatus] is null and */m.[u1_d_lloyds_process] >= @dtTransfer THEN
											CASE 
											WHEN tfc.[Code] IS NULL 
											THEN 0 
											ELSE 1 
											END
										WHEN mstr.[TransStatus] = 'T' THEN 1 
										WHEN mstr.[TransStatus] = 'N' THEN 0 
										END
				,[TransferringLogic]=	CONVERT(VARCHAR(50), 
										CASE 
										/*--due to some dodgy signings continue to look at master list where available
										WHEN mstr.[TransStatus] = 'T' THEN 'MasterList T' 
										WHEN mstr.[TransStatus] = 'N' THEN 'MasterList N'
										--due to some dodgy signings continue to look at master list where available*/
										WHEN /*mstr.[TransStatus] is null and */m.[u1_d_lloyds_process] >= @dtTransfer THEN
											CASE 
											WHEN tfc.[Code] IS NULL 
											THEN 'Part 7 Trust Fund Indicator - N' 
											ELSE 'Part 7 Trust Fund Indicator - ' + m.[u1_c_trust_fund]
											END
										WHEN mstr.[TransStatus] = 'T' THEN 'MasterList T' 
										WHEN mstr.[TransStatus] = 'N' THEN 'MasterList N' 
										END)
				,[UMR]=			m.[u1_r_lmr]
				,[CRR]=			RTRIM(m.[u1_r_corr_uw_ref])
				,[OSND]=		ISNULL(m.[u1_r_orig_lpso_no], 'NNNNN') + ' - ' + ISNULL(CONVERT(VARCHAR, m.[u1_r_orig_lpso_date], 103), '01/01/9999')
				,[SNAD]=		ISNULL(m.[u1_r_lpso_no], 'NNNNN') + ' - ' + ISNULL(CONVERT(VARCHAR, m.[u1_r_lpso_date], 103), '01/01/9999') + ' ' + RIGHT('0' + CONVERT(VARCHAR, m.[u1_r_lpso_ref_ver]), 2)
				,[SYN]=			ISNULL(m.[u1_c_synd], '')	
				,[LBC]=			ISNULL(bkr.[sBrokerCode], '{NONE}')
				,[LBP]=			ISNULL(CONVERT(VARCHAR(6), NULLIF(bkr.[sBrokerPseudonym],'')), '{NONE}') 
				,[TPM]=			'XIS'
				,[CTT]=			CASE RIGHT(m.[u1_c_fil1],1)
								WHEN '1' THEN 'DR'
								WHEN '2' THEN 'FR'
								WHEN '3' THEN 'XL'
								WHEN '4' THEN 'TR'
								ELSE 'DR' --default
								END
				,[RCC-P]=		RTRIM(ISNULL(m.[u1_c_rclass], '{ZZ}'))
				,[PFIL]=		ISNULL(m.[u1_c_fil_cd], '')
				,[PFIL1]=		ISNULL(m.[u1_c_fil1], '{ZZ}')
				,[PFIL2]=		ISNULL(m.[u1_c_fil2], '{ZZ}')
				,[PRRL]=		RTRIM(m.[u1_c_country_risk])
				,[TD]=			m.[transaction_date]
				,[YOA]=			ISNULL(CONVERT(VARCHAR, m.[u1_d_yr_ac]), '')
				,[INC]=			ad.[u1_d_period_pol_fm]
				,[EXP]=			ad.[u1_d_period_pol_to]
				,[POCCY]=		ISNULL(ad.[u1_c_orig_ccy], '{Z}')
				,[PSCCY]=		ISNULL(m.[u1_c_sett_ccy_is], '{Z}')
				,[PROE]=		ad.[u1_p_roe]
				,[PMT]=			CASE tot.[sTypeOfTransaction]
								WHEN 'PREMIUM' THEN 'OP'
								WHEN 'ADDITNL PREMIUM' THEN 'AP'
								WHEN 'RETURN PREMIUM' THEN 'RP'
								END
				,[EFD]=			''
				,[IDOB] = 		''
				,[DMC]=			RTRIM(NULLIF(m.[u1_c_country_orig], ''))
				,[INA] = 		''
				,[INPC] = 		''
				,[INN] = 		'{NONE}'
				,[CRN] = 		'{NONE}'
				,[SSS]=			ISNULL(m.[u1_p_synd_sign_line], -1) 
				--Better to work back from the net syndicate share as this is the cash amount received. Only really different with non-standard deductions like foreign tax
				,[GP-O]=		CASE WHEN totq.[sTypeOfTransactionQualifier] <> 'PROFIT COMMISSION' THEN CONVERT(NUMERIC(19,4), m.[written_u1_a_100_pc_amnt] * (m.[u1_p_synd_sign_line] / 100)
														--this is effectively overseas tax. it is in narrative [u1_r_lld_narr_lineno] = 'T' but can be entered as either OC or SC with no differentiator or as an amount to cover mulitple transcations - basically a mess so we use it only to indicate that there should be something
														+ CASE WHEN has_tax.[u1_r_lld_narr_lineno] IS NOT NULL THEN ROUND((m.[written_u1_a_synd_net_amnt] * ad.[u1_p_roe])-((m.[written_u1_a_100_pc_amnt] * (m.[u1_p_synd_sign_line] / 100))*(1-(ad.[u1_p_discount]/100))), 2) ELSE 0 END)	ELSE 0 END
				,[NWP-O]=		CASE WHEN totq.[sTypeOfTransactionQualifier] <> 'PROFIT COMMISSION' THEN CONVERT(NUMERIC(19,4), m.[written_u1_a_synd_net_amnt] * ad.[u1_p_roe]) ELSE 0 END
				,[GPRTT-O]=		CASE WHEN totq.[sTypeOfTransactionQualifier] <> 'PROFIT COMMISSION' THEN CONVERT(NUMERIC(19,4), m.[paid_u1_a_100_pc_amnt] * (m.[u1_p_synd_sign_line] / 100) 
														+ CASE WHEN has_tax.[u1_r_lld_narr_lineno] IS NOT NULL THEN ROUND((m.[paid_u1_a_synd_net_amnt] * ad.[u1_p_roe])-((m.[paid_u1_a_100_pc_amnt] * (m.[u1_p_synd_sign_line] / 100))*(1-(ad.[u1_p_discount]/100))), 2) ELSE 0 END) ELSE 0 END
				,[NPRTT-O]=		CASE WHEN totq.[sTypeOfTransactionQualifier] <> 'PROFIT COMMISSION' THEN CONVERT(NUMERIC(19,4), m.[paid_u1_a_synd_net_amnt] * ad.[u1_p_roe]) ELSE 0 END
				,[PCPTT-O]=		-CASE WHEN totq.[sTypeOfTransactionQualifier] =  'PROFIT COMMISSION' THEN CONVERT(NUMERIC(19,4), m.[paid_u1_a_100_pc_amnt] * (m.[u1_p_synd_sign_line] / 100)) ELSE 0 END
				,[GP-S]=		CASE WHEN totq.[sTypeOfTransactionQualifier] <> 'PROFIT COMMISSION' THEN CONVERT(NUMERIC(19,4), ((m.[written_u1_a_100_pc_amnt] / ad.[u1_p_roe]) * (m.[u1_p_synd_sign_line] / 100) ) 
														+ CASE WHEN has_tax.[u1_r_lld_narr_lineno] IS NOT NULL THEN ROUND((m.[written_u1_a_synd_net_amnt])-(((m.[written_u1_a_100_pc_amnt] / ad.[u1_p_roe]) * (m.[u1_p_synd_sign_line] / 100))*(1-(ad.[u1_p_discount]/100))), 2) ELSE 0 END) ELSE 0 END
				,[NWP-S]=		CASE WHEN totq.[sTypeOfTransactionQualifier] <> 'PROFIT COMMISSION' THEN CONVERT(NUMERIC(19,4), m.[written_u1_a_synd_net_amnt]) ELSE 0 END
				,[GPRTT-S]=		CASE WHEN totq.[sTypeOfTransactionQualifier] <> 'PROFIT COMMISSION' THEN CONVERT(NUMERIC(19,4), ((m.[paid_u1_a_100_pc_amnt] / ad.[u1_p_roe]) * (m.[u1_p_synd_sign_line] / 100))
														+ CASE WHEN has_tax.[u1_r_lld_narr_lineno] IS NOT NULL THEN ROUND((m.[paid_u1_a_synd_net_amnt])-(((m.[paid_u1_a_100_pc_amnt] / ad.[u1_p_roe]) * (m.[u1_p_synd_sign_line] / 100))*(1-(ad.[u1_p_discount]/100))), 2) ELSE 0 END) ELSE 0 END
				,[NPRTT-S]=		CASE WHEN totq.[sTypeOfTransactionQualifier] <> 'PROFIT COMMISSION' THEN CONVERT(NUMERIC(19,4), m.[paid_u1_a_synd_net_amnt]) ELSE 0 END
				,[PCPTT-S]=		-CASE WHEN totq.[sTypeOfTransactionQualifier] =  'PROFIT COMMISSION' THEN CONVERT(NUMERIC(19,4), m.[paid_u1_a_100_pc_amnt] * (m.[u1_p_synd_sign_line] / 100) / ad.[u1_p_roe]) ELSE 0 END
				,[SSY]=			'Openbox'
				,[Received]=	FIRST_VALUE(m.[bDelinked]) OVER (PARTITION BY m.[u1_r_lpso_date], m.[u1_r_lpso_no] ORDER BY m.[u1_r_lpso_ref_ver] DESC) --is the latest version of the signing delinked
				,[LastUpdate]=	FIRST_VALUE([transaction_date]) OVER (PARTITION BY m.[u1_r_lpso_date], m.[u1_r_lpso_no] ORDER BY m.[u1_r_lpso_ref_ver] DESC) --if no movement on a delinked signing for over a year we will ignore
				--,m.[u1_r_lpso_date]
				--,CONVERT(NUMERIC(19,14), 1.0/(1.0-(ad.[u1_p_discount]/100))) [GrossFactor]
				,ad.[u1_c_proc_code]
				,m.[i3_n_omr]
				,m.[i3_n_2_uwdata_key]
				,ps.[sSectionReference]--USM links to the version of the section which was active at the time. For consistency we pick the latest version from openbox
				--,ROW_NUMBER() OVER (PARTITION BY m.[u1_r_lpso_date], m.[u1_r_lpso_no] ORDER BY m.[u1_r_lpso_ref_ver] DESC, m.[u1_r_transn_key_date] DESC, m.[u1_r_transn_key_no] DESC) latest_usm_version
		FROM	(
			--UNION serves to carve out the payments from the written premium updates each with their respective dates
			SELECT	m.[u1_r_transn_key_no],
					m.[u1_r_transn_key_date],
					m.[u1_r_orig_lpso_no],
					m.[u1_r_orig_lpso_date],
					m.[u1_r_lpso_no],
					m.[u1_r_lpso_date],
					m.[u1_r_lpso_ref_ver],
					m.[u1_d_lloyds_process],
					m.[u1_c_sett_ccy_is],
					m.[u1_p_synd_sign_line],
					m.[u1_c_trust_fund],
					m.[u1_r_lmr],
					m.[u1_r_corr_uw_ref],
					m.[u1_c_synd],
					m.[u1_c_fil_cd],
					m.[u1_c_fil1],
					m.[u1_c_fil2],
					m.[u1_c_country_orig],
					m.[u1_c_country_risk],
					m.[u1_d_yr_ac],
					COALESCE(c.[u1_d_actl_pay_date], m.[u1_d_lloyds_process]) [transaction_date],
					c.[u1_c_rclass],
					c.[i3_n_omr],
					c.[i3_n_2_uwdata_key],
					c.[u1_c_qualf_cd],
					c.[u1_c_category_cd],
					c.[u1_c_bkr],
					0.0000 [written_u1_a_synd_net_amnt],
					0.0000 [written_u1_a_100_pc_amnt],
					c.[u1_a_synd_net_amnt] [paid_u1_a_synd_net_amnt],
					m.[u1_a_100_pc_amnt] [paid_u1_a_100_pc_amnt],
					SIGN(m.[u1_a_100_pc_amnt]) [pay_sign],
					tbc.[bDelinked]
			FROM	[AW_SRC].[openbox_insight].[u1_1_main] m 
			JOIN	[AW_SRC].[openbox_insight].[u1_b_values_cash] c ON m.[u1_r_transn_key_no] = c.[u1_r_transn_key_no] AND m.[u1_r_transn_key_date] = c.[u1_r_transn_key_date]
																	AND		c.[u1_c_usr_split_cd] in (0,1)      -- exclude user splits
																	AND		c.[u1_c_instal_split_cd] IN (0,1)   -- exclude instalment splits
			JOIN	[AW_SRC].[openbox_insight].[TypeOfBusinessCategory] tbc	ON m.[u1_c_business] = tbc.[sCode]
			WHERE	tbc.[bDelinked] = 0
			UNION ALL
			SELECT	m.[u1_r_transn_key_no],
					m.[u1_r_transn_key_date],
					m.[u1_r_orig_lpso_no],
					m.[u1_r_orig_lpso_date],
					m.[u1_r_lpso_no],
					m.[u1_r_lpso_date],
					m.[u1_r_lpso_ref_ver],
					m.[u1_d_lloyds_process],
					m.[u1_c_sett_ccy_is],
					m.[u1_p_synd_sign_line],
					m.[u1_c_trust_fund],
					m.[u1_r_lmr],
					m.[u1_r_corr_uw_ref],
					m.[u1_c_synd],
					m.[u1_c_fil_cd],
					m.[u1_c_fil1],
					m.[u1_c_fil2],
					m.[u1_c_country_orig],
					m.[u1_c_country_risk],
					m.[u1_d_yr_ac],
					m.[u1_d_lloyds_process] [transaction_date],
					c.[u1_c_rclass],
					c.[i3_n_omr],
					c.[i3_n_2_uwdata_key],
					c.[u1_c_qualf_cd],
					c.[u1_c_category_cd],
					c.[u1_c_bkr],
					c.[u1_a_synd_net_amnt] [written_u1_a_synd_net_amnt],
					m.[u1_a_100_pc_amnt] [written_u1_a_100_pc_amnt],
					0.0000 [paid_u1_a_synd_net_amnt],
					0.0000 [paid_u1_a_100_pc_amnt],
					SIGN(m.[u1_a_100_pc_amnt]) [pay_sign],
					tbc.[bDelinked]
			FROM	[AW_SRC].[openbox_insight].[u1_1_main] m 
			JOIN	[AW_SRC].[openbox_insight].[u1_b_values_cash] c ON m.[u1_r_transn_key_no] = c.[u1_r_transn_key_no] AND m.[u1_r_transn_key_date] = c.[u1_r_transn_key_date]
																	AND		c.[u1_c_usr_split_cd] in (0,1)      -- exclude user splits
																	AND		c.[u1_c_instal_split_cd] IN (0,1)   -- exclude instalment splits
			JOIN	[AW_SRC].[openbox_insight].[TypeOfBusinessCategory] tbc	ON m.[u1_c_business] = tbc.[sCode]
				) m
		LEFT JOIN [AW_SRC].[openbox_insight].[u1_2_additional] ad ON m.[u1_r_transn_key_no] = ad.[u1_r_transn_key_no] AND m.[u1_r_transn_key_date] = ad.[u1_r_transn_key_date]
		LEFT JOIN [SRC_LLOYDS_DB].[rt].[RPT_LS_u1_5_narrative] has_tax ON m.[u1_r_transn_key_no] = has_tax.[u1_r_transn_key_no] AND m.[u1_r_transn_key_date] = has_tax.[u1_r_transn_key_date] AND has_tax.[u1_r_lld_narr_lineno] = 'T'
		LEFT JOIN [lp7].[MasterList_Concise] mstr ON mstr.[OrigSigningNumber] = m.[u1_r_orig_lpso_no] AND mstr.[OrigSigningDate] = m.[u1_r_orig_lpso_date] 
		LEFT JOIN [AW_SRC].[openbox_insight].[TypeOfTransactionQualifier] totq ON m.[u1_c_qualf_cd] = totq.[sCode]
		LEFT JOIN [AW_SRC].[openbox_insight].[TypeOfTransaction] tot ON m.[u1_c_category_cd] = tot.[sCode]
		LEFT JOIN [AW_SRC].[openbox_insight].[Contact] bkr ON CONVERT(VARCHAR(50), bkr.[lContactKey]) = m.[u1_c_bkr] -- SD-194650
		LEFT JOIN [AW_SRC].[openbox_insight].[PolicySection] ps ON ps.[lPolicySectionKey] = m.[i3_n_2_uwdata_key]
		LEFT JOIN [MDS].[mdm].[Lists] tfc ON tfc.[Code] = m.[u1_c_trust_fund] AND tfc.[Name] = 'Lloyds Part VII Trust Fund Code'
		WHERE	1=1
		AND		tot.[sTypeOfTransaction] IN ('PREMIUM', 'ADDITNL PREMIUM', 'RETURN PREMIUM')
		AND		(	
			--Contra signings should be in opposite sign to the expectation for the premium type
					m.[bDelinked] = 0 
					OR
					CASE 
					WHEN [pay_sign] =	CASE tot.[sTypeOfTransaction] 
										WHEN 'PREMIUM' THEN 1
										WHEN 'ADDITNL PREMIUM' THEN 1
										WHEN 'RETURN PREMIUM' THEN -1
										END
					THEN 1
					ELSE -1
					END = CASE WHEN ad.[u1_c_proc_code] = 'CON' THEN -1 ELSE 1 END
				)

		--AND		m.[u1_q_manual_entry] = 'N'         -- exclude manual items, system generated contra's
		--AND		ISNULL(m.[u1_a_100_pc_amnt], 0) != 0  --comment for Master List Attestation
		/*AND (
				tbc.[bDelinked] = 0 --allow delinked for GWP but only look at correctly signed version
			OR	contra.[IsContra] = 0
			)  */
			
		--AND ad.[u1_p_discount] <> 99.9999999
		AND (m.[u1_d_lloyds_process] >= @dtTransfer OR NOT mstr.[TransStatus] IS NULL) 
	),
	USM AS
	(
		SELECT
			[IsLead],
			[IsTransferring],
			[TransferringLogic],
			[UMR],
			[CRR],
			[OSND],
			[SNAD],
			[SYN],
			[LBC],
			[LBP],
			[TPM],
			[CTT],
			[RCC-P],
			[PFIL],
			[PFIL1],
			[PFIL2],
			[PRRL],
			[TD],
			[YOA],
			[INC],
			[EXP],
			[POCCY],
			[PSCCY],
			[PROE],
			[PMT],
			[EFD],
			[IDOB],
			[DMC],
			[INA],
			[INPC],
			[INN],
			[CRN],
			[SSS],
			[GP-O],
			[GPRTT-O],
			[NWP-O],
			[NPRTT-O],
			[OD-O] =	[GP-O] - [NWP-O], 
			[ODPTT-O] = [GPRTT-O] - [NPRTT-O], 
			[PCPTT-O],
			[GP-S],
			[GPRTT-S],
			[NWP-S],
			[NPRTT-S],
			[OD-S] =	[GP-S] - [NWP-S], 
			[ODPTT-S] = [GPRTT-S] - [NPRTT-S],
			[PCPTT-S],
			[i3_n_omr],
			[i3_n_2_uwdata_key],
			[sSectionReference]
		FROM BaseUSM
		WHERE	(
					[Received] = 0
				OR	(	[Received] = -1 
						AND NOT [LastUpdate] <= @dtCreditControlLimit
					) --we are not expecting premium after a year where latest usm is a delinked contras
				)
	),
	Openbox AS
	(
		SELECT	[IsLead] =				CASE
										WHEN 'L2232' IN (ldr.[sBrokerCode], ldr2.[sBrokerCode])
										THEN 1
										ELSE 0
										END,
				[IsTransferring]=		CASE 
										WHEN ISNULL(too.[SCODE], '') = 'LBRU' THEN 0 
										WHEN pol.[dtPeriodFrom] >= @dtBrusselsProcess THEN 0
										--WHEN ISNULL(covc.[European Economic Area Member_Code], 0) = 1 THEN 1  --MDC won't allow this rule
										END
				,[TransferringLogic]=	CASE  
										WHEN ISNULL(too.[SCODE], '') = 'LBRU' THEN 'Already Brussels' 
										WHEN pol.[dtPeriodFrom] >= @dtBrusselsProcess THEN 'Incepted After Lloyds Brussels new business cut off'
										--WHEN ISNULL(covc.[European Economic Area Member_Code], 0) = 1 THEN 'EEA Coverholder'
										END
				/* This should operate at the OSND level in spActiveTriage
				,[IsActive]=	CASE WHEN pd.[lPolicySectionKey] IS NOT NULL THEN 1 END
				,[ActiveLogic]=	CASE WHEN pd.[lPolicySectionKey] IS NOT NULL THEN 'Deferred Profit Commission' END*/
				,[UMR]=			pa.[sUMR]
				,[CRR]=			ps.[sSectionReference]
				,[CHP]= 		CASE WHEN ISNULL(tmpol.[sTypeOfMasterPolicy], 'Open Market') != 'Open Market' THEN llocov.[CoverHolderPIN] ELSE '{NONE}' END
				,[LSYN]=		COALESCE(CASE 
										WHEN SUBSTRING(ldr.[sBrokerCode], 1, 1) = 'L' AND ISNUMERIC(SUBSTRING(ldr.[sBrokerCode], 2, 4)) = 1 AND LEN(ldr.[sBrokerCode]) BETWEEN 4 AND 5 THEN RIGHT('0' + SUBSTRING(ldr.[sBrokerCode], 2, 4), 4) 
										WHEN SUBSTRING(ldr2.[sBrokerCode], 1, 1) = 'L' AND ISNUMERIC(SUBSTRING(ldr2.[sBrokerCode], 2, 4)) = 1  AND LEN(ldr2.[sBrokerCode]) BETWEEN 4 AND 5 THEN RIGHT('0' + SUBSTRING(ldr2.[sBrokerCode], 2, 4), 4)
										END, '-1')
				,[MOP]=			CASE 
								WHEN ISNULL(tmpol.[sTypeOfMasterPolicy], 'Open Market') = 'Open Market' THEN 'OM'
								WHEN tmpol.[sTypeOfMasterPolicy] LIKE '%Lineslip%' THEN 'LS'
								WHEN tmpol.[sTypeOfMasterPolicy] LIKE '%Consortium%' THEN 'CON'
								ELSE 'BIN'
								END
				,[RIT]=			CASE 
								WHEN ISNULL(ps.[dExcessOf], 0) <> 0 
								THEN 'NP' 
								ELSE 'PR' 
								END
				,[LOD/RAD]=		CASE tp.[sTypeOfPeriod]
								WHEN 'Losses occurring during' THEN 'LOD'
								WHEN 'Risks attaching during' THEN 'RAD'
								ELSE 'LOD' --default for now
								END
				,[PRRL]=		NULLIF(dmc.[ISO Alpha-2 Code], '')
				,[INC]=			pol.[dtPeriodFrom]
				,[EXP]=			pol.[dtPeriodTo]
				,[INSN] = 		ISNULL(pf.[sAccountContact], '{NONE}') --[sAssuredName]
				,[DMC]=			dmc.[ISO Alpha-2 Code]
				,[UWL]=			CASE WHEN ISNULL(tmpol.[sTypeOfMasterPolicy], 'Open Market') = 'Open Market' THEN 'GB' ELSE ISNULL(NULLIF(covc.[ISO Alpha-2 Code], ''),'GB') END 
				,[DCCY] = 		ISNULL(REPLACE(lmtc.[SCCY], 'BEC', '{Z}'), '{Z}') -- psl.[lSLLimitCcyKey]?
				,[DAMT] = 		ISNULL(CASE WHEN ISNULL(psl.[dExcessOf], 0) > ISNULL(psl.[dDeductible], 0) THEN psl.[dExcessOf] ELSE psl.[dDeductible] END, 0.0001)
				,[LCY] = 		ISNULL(lmtc.[SCCY], '{Z}') --psl.[lSLLimitCcyKey]
				,[LMT] = 		ISNULL(psl.[dLimit], 0.0001)
				,[SICCY] = 		ISNULL(REPLACE(sinc.[SCCY], 'BEC', '{Z}'), '{Z}') --ps.[lTreatyProRataAccountCurrencyKey]
				,[SINS] = 		ISNULL(ps.[nTSITIV], 0.0001)
				,[BKP]=			llo.[BrokeragePercent]
				,[CCM]=			llo.[CommissionPercent]
				,pol.[lPolicyKey]
				,ps.[lPolicySectionKey]
				,[ProfitCommissionReservePct] = CASE WHEN pd.[lPolicySectionKey] IS NULL THEN 0.0 ELSE 0.015 END
				,ROW_NUMBER() OVER (PARTITION BY ps.[lPolicySectionKey] ORDER BY ps.[lPolicySectionKey]) no_dups
		FROM	[AW_SRC].[openbox_insight].[Policy] pol 
		LEFT JOIN [AW_SRC].[openbox_insight].[PolicyFolder] pf ON pf.[lPolicyFolderKey] = pol.[lPolicyFolderKey]
		LEFT JOIN [AW_SRC].[openbox_insight].[TypeOfMasterPolicy] tmpol ON tmpol.[lTypeOfMasterPolicyKey] = pf.lTypeOfMasterPolicyKey
		LEFT JOIN [AW_SRC].[openbox_insight].[PolicySection] ps ON ps.[lPolicyKey] = pol.[lPolicyKey] AND pol.lActivePolicyActivityKey = ps.lPolicyActivityKey
		--LEFT JOIN [AW_SRC].[openbox_insight].[PolicySection] ps ON ps.[lPolicySectionKey] = c.[i3_n_2_uwdata_key] -- USM connects to the active policy section at the time of the trasnaction. we will link to the current active ssection on section reference in main join
		LEFT JOIN 
			(
				SELECT	psl.[lPolicySectionKey], 
						psl.[lSLLimitCcyKey],
						psl.[lPolicySectionLimitKey],
						psl.[dExcessOf],
						psl.[dDeductible],
						psl.[dLimit],
						ROW_NUMBER() OVER (PARTITION BY psl.[lPolicySectionKey] ORDER BY bDefaultLimit DESC) limitpick
				FROM [AW_SRC].[openbox_insight].[PolicySectionLimit] psl  
				WHERE psl.[bExposureIncluded] = -1
			) psl ON psl.[lPolicySectionKey] = ps.[lPolicySectionKey] AND psl.limitpick = 1
		LEFT JOIN [AW_SRC].[openbox_insight].[PolicyActivity] pa ON pa.[lPolicyActivityKey] = ps.[lPolicyActivityKey]
		LEFT JOIN [AW_SRC].[openbox_insight].[TYPEOFOFFICE] too ON too.[LTYPEOFOFFICEKEY] = pa.[lTypeOfOffice]
		LEFT JOIN 
			(
				SELECT	pd.[lPolicySectionKey]
				FROM	[AW_SRC].[openbox_insight].[PolicyDeduction] pd 
				JOIN	[AW_SRC].[openbox_insight].[TypeOfDeduction] tod ON pd.[lTypeOfDeductionKey] = tod.[lTypeOfDeductionKey] AND tod.[sDeduction] IN ('Profit Commission Payable', 'Profit Commission (Estimate)')
				GROUP BY pd.[lPolicySectionKey]
			) pd ON ps.[lPolicySectionKey] = pd.[lPolicySectionKey]
		LEFT JOIN [AW_SRC].[openbox_insight].[Contact] ldr ON ldr.[lContactKey] = pa.[lLeaderContactKey]
		LEFT JOIN [AW_SRC].[openbox_insight].[Contact] ldr2 ON ldr2.[lContactKey] = pa.[lLeader2ContactKey]
		LEFT JOIN [AW_SRC].[openbox_insight].[TypeOfPeriod] tp ON tp.[lTypeOfPeriodKey] = ps.[lPSTypeOfPeriodKey]
	
		LEFT JOIN (	
					SELECT		llo.[PolicyNumber],
								ISNULL(	CASE 
										WHEN MAX(decs.[Master_Policy]) IS NULL 
										THEN SUM(llo.[Gross_Brokerage_USD_Reporting]) / NULLIF(SUM(llo.[Written_Premium_USD_Reporting]), 0)
										ELSE SUM(decs.[Gross_Brokerage_USD_Reporting]) / NULLIF(SUM(decs.[Written_Premium_USD_Reporting]), 0)
										END, 0) * -100 [BrokeragePercent],
								ISNULL(	CASE 
										WHEN MAX(decs.[Master_Policy]) IS NULL 
										THEN SUM(llo.[Commission_USD_Reporting]) / NULLIF(SUM(llo.[Written_Premium_USD_Reporting]), 0)
										ELSE SUM(decs.[Commission_USD_Reporting]) / NULLIF(SUM(decs.[Written_Premium_USD_Reporting]), 0)
										END, 0) * -100 [CommissionPercent]
					FROM		[EDW_PREPROD].[dbo].[LOOKUP_LLOYDS_OPENBOX] llo 
					LEFT JOIN	[EDW_PREPROD].[dbo].[LOOKUP_LLOYDS_OPENBOX] decs ON llo.[PolicyNumber] = decs.[Master_Policy] AND llo.[OriginalCurrencyCode] = decs.[OriginalCurrencyCode]
					WHERE 1=1
					GROUP BY	llo.[PolicyNumber]
					) llo ON llo.[PolicyNumber] COLLATE DATABASE_DEFAULT = pol.[sPolicyReference] --AND llo.[OriginalCurrencyCode] COLLATE DATABASE_DEFAULT = ad.[u1_c_orig_ccy]

		LEFT JOIN (
					SELECT		llo.[UMR],
								ISNULL(NULLIF(mstr.[CoverHolderPIN], 'N/A'), NULLIF(llo.[CoverHolderPIN], 'N/A')) [CoverholderPIN],
								ROW_NUMBER() OVER (PARTITION BY llo.[UMR] ORDER BY SUM(llo.[Written_Premium_USD_Reporting]) DESC) [predominantPIN]
					FROM		[EDW_PREPROD].[dbo].[LOOKUP_LLOYDS_OPENBOX] llo 
					LEFT JOIN	[EDW_PREPROD].[dbo].[LOOKUP_LLOYDS_OPENBOX] mstr ON mstr.[PolicyNumber] = llo.[Master_Policy]
					GROUP BY	llo.[UMR],
								ISNULL(NULLIF(mstr.[CoverHolderPIN], 'N/A'), NULLIF(llo.[CoverHolderPIN], 'N/A'))
					) llocov ON llocov.[UMR] COLLATE DATABASE_DEFAULT = pol.[sUMR] AND llocov.[predominantPIN] = 1
				
		LEFT JOIN [AW_SRC].[openbox_insight].[ZoneCountry] zc on zc.[lCountryKey] = pol.[lAssuredDomicileKey]
		LEFT JOIN [MDS].[mdm].[Location] dmcl ON dmcl.[Code] COLLATE DATABASE_DEFAULT = zc.[sCountry]
		LEFT JOIN [MDS].[mdm].[Country] dmc ON dmc.[ID] = dmcl.[Country_ID]
		LEFT JOIN [MDS].[mdm].[Coverholder] cov ON cov.[PIN] COLLATE DATABASE_DEFAULT = llocov.[CoverholderPIN]
		LEFT JOIN [MDS].[mdm].[Location] covl ON covl.[Code] COLLATE DATABASE_DEFAULT = cov.[Country]
		LEFT JOIN [MDS].[mdm].[Country] covc ON covc.[ID] = covl.[Country_ID]
		LEFT JOIN [AW_SRC].[openbox_insight].[currency] lmtc ON lmtc.[LCURRENCYKEY] = psl.[lSLLimitCcyKey]
		LEFT JOIN [AW_SRC].[openbox_insight].[currency] sinc ON sinc.[LCURRENCYKEY] = ps.[lTreatyProRataAccountCurrencyKey]
	)



	INSERT INTO	[lp7].[Premiums]
		(
			[InsertDatetime],
			[IsLead],
			[IsTransferring],
			[TransferringLogic],
			[UMR],
			[CRR],
			[CHP],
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
			[RCC-P],
			[PFIL],
			[PFIL1],
			[PFIL2],
			[PRRL],
			[TD],
			[YOA],
			[INC],
			[EXP],
			[POCCY],
			[PSCCY],
			[PROE],
			[PMT],
			[EFD],
			[INSN],
			[IDOB],
			[DMC],
			[INA],
			[INPC],
			[INN],
			[CRN],
			[UWL],
			[SSS],
			[DCCY],
			[DAMT],
			[LCY],
			[LMT],
			[SICCY],
			[SINS],
			[GP-O],
			[GPRTT-O],
			[NWP-O],
			[NPRTT-O],
			[BKP],
			[CCM],
			[OD-O],
			[ODPTT-O],
			[PCRTT-O],
			[PCPTT-O],
			[ECF-O],
			[GP-S],
			[GPRTT-S],
			[NWP-S],
			[NPRTT-S],
			[OD-S],
			[ODPTT-S],
			[ACSP],
			[PCRTT-S],
			[PCPTT-S],
			[ECF-S],
			[SSY]--,
			--[RID],
			--[CRI],
		) 
	SELECT
		[InsertDatetime] = @dtGetDate,
		[IsLead],
		[IsTransferring],
		[TransferringLogic],
		[UMR],
		[CRR],
		[CHP],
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
		[RCC-P],
		[PFIL],
		[PFIL1],
		[PFIL2],
		[PRRL],
		[TD],
		[YOA],
		[INC],
		[EXP],
		[POCCY],
		[PSCCY],
		[PROE],
		[PMT],
		[EFD],
		[INSN],
		[IDOB],
		[DMC],
		[INA],
		[INPC],
		[INN],
		[CRN],
		[UWL],
		[SSS],
		[DCCY],
		[DAMT],
		[LCY],
		[LMT],
		[SICCY],
		[SINS],
		[GP-O],
		[GPRTT-O],
		[NWP-O],
		[NPRTT-O],
		[BKP],
		[CCM],
		[OD-O],
		[ODPTT-O],
		[PCRTT-O],
		[PCPTT-O],
		[ECF-O],
		[GP-S],
		[GPRTT-S],
		[NWP-S],
		[NPRTT-S],
		[OD-S],
		[ODPTT-S],
		[ACSP],
		[PCRTT-S],
		[PCPTT-S],
		[ECF-S],
		[SSY]--,
		--[RID],
		--[CRI],
	FROM (
	
		SELECT	[IsLead]=				COALESCE(usm.[IsLead], obx.[IsLead], 0)
				,[IsTransferring]=		ISNULL(usm.[IsTransferring], obx.[IsTransferring])
				,[TransferringLogic]=	ISNULL(usm.[TransferringLogic], obx.[TransferringLogic])
				,[UMR]=					RTRIM(COALESCE(usm.[UMR], obx.[UMR], '{NONE}'))
				,[CRR]=					RTRIM(COALESCE(usm.[CRR], obx.[CRR], '{NONE}'))
				,[CHP]=		 			obx.[CHP]
				,[OSND]=				USM.[OSND]
				,[SNAD]=				USM.[SNAD]
				,[SYN]=					USM.[SYN]
				,[LSYN]=				obx.[LSYN]
				,[LBC]=					USM.[LBC]
				,[LBP]=					USM.[LBP]
				,[TPM]=					'XIS'
				,[MOP]=					obx.[MOP]
				,[CTT]=					usm.[CTT]
				,[RIT]=					CASE 
										WHEN usm.[CTT] = 'DR'
										THEN '' 
										ELSE obx.[RIT]	
										END
				,[LOD/RAD]=				CASE 
										WHEN usm.[CTT] = 'DR'
										THEN '' 
										ELSE obx.[LOD/RAD]	
										END
				,[RCC-P]=				USM.[RCC-P]
				,[PFIL]=				USM.[PFIL]
				,[PFIL1]=				USM.[PFIL1]
				,[PFIL2]=				USM.[PFIL2]
				,[PRRL]=				COALESCE(usm.[PRRL], obx.[PRRL], '{Z}')
				,[TD]=					usm.[TD]
				,[YOA]=					usm.[YOA]
				,[INC]=					CONVERT(VARCHAR, COALESCE(obx.[INC], usm.[INC], '9999-01-01'), 23)
				,[EXP]=					CONVERT(VARCHAR, COALESCE(obx.[EXP], usm.[EXP], '9999-01-01'), 23)
				,[POCCY]=				ISNULL(USM.[POCCY], '{Z}')
				,[PSCCY]=				ISNULL(USM.[PSCCY], '{Z}')
				,[PROE]=				USM.[PROE]
				,[PMT]=					USM.[PMT]
				,[EFD]=					''
				,[INSN] =				ISNULL(obx.[INSN], '{NONE}') 
				,[IDOB] =				''
				,[DMC]=					RTRIM(REPLACE(REPLACE(COALESCE(NULLIF(usm.[DMC], ''), obx.[DMC], '{Z}'), 'AN', 'CW'), 'XC','{Z}'))
				,[INA] = 				''
				,[INPC] =				''
				,[INN] =				'{NONE}'
				,[CRN] =				'{NONE}'
				,[UWL]=					obx.[UWL]
				,[SSS]=					USM.[SSS]
				,[DCCY] = 				ISNULL(NULLIF(obx.[DCCY], 'BEC'), '{Z}') 
				,[DAMT] = 				ISNULL(obx.[DAMT], 0.0001)
				,[LCY] = 				ISNULL(obx.[LCY], '{Z}') 
				,[LMT] = 				ISNULL(obx.[LMT], 0.0001)
				,[SICCY] = 				ISNULL(NULLIF(obx.[SICCY], 'BEC'), '{Z}') --ps.[lTreatyProRataAccountCurrencyKey]
				,[SINS] = 				ISNULL(obx.[SINS], 0.0001)
				,[GP-O]=				USM.[GP-O]
				,[GPRTT-O]=				USM.[GPRTT-O]
				,[NWP-O]=				USM.[NWP-O]
				,[NPRTT-O]=				USM.[NPRTT-O]
				,[BKP]=					obx.[BKP]
				,[CCM]=					obx.[CCM]
				,[OD-O]=				USM.[OD-O]
				,[ODPTT-O]=				USM.[ODPTT-O]
				,[PCRTT-O]=				USM.[GP-O] * obx.[ProfitCommissionReservePct]
				,[PCPTT-O]=				USM.[PCPTT-O]
				,[ECF-O] = 				NULL	--supply where available
				,[GP-S]=				USM.[GP-S]
				,[GPRTT-S]=				USM.[GPRTT-S]
				,[NWP-S]=				USM.[NWP-S]
				,[NPRTT-S]=				USM.[NPRTT-S]
				,[OD-S]=				USM.[OD-S]
				,[ODPTT-S]=				USM.[ODPTT-S]
				,[ACSP]=				NULL-- CASE WHEN idc.[ISO Alpha-2 Code] = 'IT' THEN Tax END
				,[PCRTT-S]=				USM.[GP-S] * obx.[ProfitCommissionReservePct]
				,[PCPTT-S]=				USM.[PCPTT-S]
				,[ECF-S] = 				NULL--supply where available
				,[SSY]=					'Openbox'
				--,[CRI]=			cast('S' as varchar(4))--Standard
				--,m.[u1_r_transn_key_date]
		
		FROM	USM 
		LEFT JOIN Openbox obx ON obx.[lPolicyKey] = usm.[i3_n_omr] AND obx.[CRR] = USM.[sSectionReference] AND obx.[no_dups] = 1
	
		) usm
	ORDER BY OSND, SNAD

	SET @vn_rows_processed = @vn_rows_processed + ROWCOUNT_BIG()
	
	UPDATE STATISTICS [lp7].[Premiums]	

	------------------------Validation Errors--------------------------------------


	--binder business was entered as open market prior to 2015
	UPDATE	prems
	SET		[CHP] = latestYOA.[CHP],
			[MOP] = latestYOA.[MOP]
	FROM	[lp7].[Premiums] prems
	JOIN
		(
			SELECT	[UMR],
					[CHP],
					[MOP],
					ROW_NUMBER() OVER (PARTITION BY [UMR] ORDER BY [YOA] DESC) yoa
			FROM	[lp7].[Premiums] prems
			WHERE	[MOP] = 'BIN'
		) latestYOA ON prems.[UMR] = latestYOA.[UMR] AND latestYOA.yoa = 1
	WHERE	prems.[YOA] = 2014

	/*UPDATE	prems
	SET		[IsTransferring] = 0,
			[TransferringLogic] = 'Genius policy'
	*/
	DELETE	prems
	FROM	[lp7].[Premiums] prems
	WHERE	[CRR] LIKE '0%'
	--AND		[IsTransferring] IS NULL





	
	--Invalid Syndicates
	UPDATE	prems 
	SET		[LSYN] = ISNULL(syn.[Code], '-1')
	FROM	[lp7].[Premiums] prems
	LEFT JOIN	[MDS].[mdm].[Lloyds_Syndicate] syn ON CONVERT(INT, syn.[Code]) = CONVERT(INT, prems.[LSYN])



	--Combined FIL Code Status    eg OriginalSigningNumberDate-21768 - 20/05/2016 
	UPDATE		prems
	SET			[IsCombinedFilCodeEEA] = 
				CASE 
				WHEN 1 IN (ISNULL(fil1.[Regulated Excluded Code_Code], 0), ISNULL(fil2.[Regulated Excluded Code_Code], 0)) THEN 0
				WHEN 'T' IN (fil1.[Part 7 Transferring Status_Code], fil2.[Part 7 Transferring Status_Code]) THEN 1
				WHEN 'U' IN (fil1.[Part 7 Transferring Status_Code], fil2.[Part 7 Transferring Status_Code]) THEN NULL
				WHEN fil1.[Part 7 Transferring Status_Code] = 'N' AND (fil2.[Part 7 Transferring Status_Code] IN ('I', 'N') OR [PFIL2] = '{ZZ}') THEN 0
				ELSE NULL
				END
	FROM		[lp7].[Premiums] prems
	LEFT JOIN	[MDS].[mdm].[Lloyds_Fil_Codes] fil1 ON prems.[PFIL1] = fil1.[Code]
	LEFT JOIN	[MDS].[mdm].[Lloyds_Fil_Codes] fil2 ON prems.[PFIL2] = fil2.[Code]

	


	--Part 7 Transfer Triage

	--If RI then must be German Fil Code
	UPDATE		prems
	SET			[IsTransferring] = 0,
				[TransferringLogic] = 'RI (not German)'
	FROM		[lp7].[Premiums] prems
	WHERE		[IsTransferring] IS NULL
	--AND			[MOP] = 'OM'
	AND	NOT		prems.[CTT] = 'DR'
	AND	NOT		ISNULL(prems.[IsCombinedFilCodeEEA], 0) = 1

	--Direct OM 
	/* Master list segmentation logic*/
	/*
	--OS1A 
	UPDATE	prems
	SET		[IsTransferring] = 0,
			[TransferringLogic] = 'OS1 - Regulated FIL Code'
	FROM	[lp7].[Premiums] prems
	WHERE	prems.[IsTransferring] IS NULL
	--AND		prems.[CTT] = 'DR'
	--AND		prems.[MOP] = 'OM'
	AND		prems.[OSND] IN
	(
		SELECT	[OSND]
		FROM	[lp7].[Premiums] prems
		LEFT JOIN	[MDS].[mdm].[Lloyds_Fil_Codes] fil1 ON prems.[PFIL1] = fil1.[Code]
		LEFT JOIN	[MDS].[mdm].[Lloyds_Fil_Codes] fil2 ON prems.[PFIL2] = fil2.[Code]
		WHERE	[IsTransferring] IS NULL
		--AND		[CTT] = 'DR'
		--AND		[MOP] = 'OM'
		GROUP BY [OSND]
		HAVING	SUM(CASE WHEN ISNULL(fil1.[Regulated Excluded Code_Code], 0) = 1 THEN 1 ELSE 0 END) > 0 
		OR		SUM(CASE WHEN ISNULL(fil2.[Regulated Excluded Code_Code], 0) = 1 THEN 1 ELSE 0 END) > 0 
	)

	--OS3 rules. Simpler to apply prior to OS2
	UPDATE	prems
	SET		[IsTransferring] = 1,
			[TransferringLogic] = 'OS3 - Any EEA FIL, RRL, DMC'
	FROM	[lp7].[Premiums] prems
	WHERE	prems.[IsTransferring] IS NULL
	--AND		prems.[CTT] = 'DR'
	--AND		prems.[MOP] = 'OM'
	AND		prems.[OSND] IN
	(
		SELECT	[OSND]
		FROM	[lp7].[Premiums] prems
		LEFT JOIN	[MDS].[mdm].[Country] dmc ON dmc.[ISO Alpha-2 Code] = prems.[DMC]
		LEFT JOIN	[MDS].[mdm].[Country] rrl ON rrl.[ISO Alpha-2 Code] = prems.[PRRL]
		WHERE	prems.[IsTransferring] IS NULL
		--AND		prems.[CTT] = 'DR'
		--AND		prems.[MOP] = 'OM'
		GROUP BY [OSND]
		HAVING	(	SUM(CASE WHEN ISNULL(dmc.[European Economic Area Member_Code], 0) = 1 THEN 1 ELSE 0 END) > 0 
		AND			SUM(CASE WHEN ISNULL(dmc.[European Economic Area Member_Code], 1) = 0 THEN 1 ELSE 0 END) = 0)
		OR		(	SUM(CASE WHEN ISNULL(rrl.[European Economic Area Member_Code], 0) = 1 THEN 1 ELSE 0 END) > 0 
		AND			SUM(CASE WHEN ISNULL(rrl.[European Economic Area Member_Code], 1) = 0 THEN 1 ELSE 0 END) = 0)
		OR		(	SUM(CASE WHEN ISNULL(prems.[IsCombinedFilCodeEEA], 0) = 1 THEN 1 ELSE 0 END) > 0 
		AND			SUM(CASE WHEN ISNULL(prems.[IsCombinedFilCodeEEA], 1) = 0 THEN 1 ELSE 0 END) = 0)
	)


	--OS2
	UPDATE	prems
	SET		[IsTransferring] = 0,
			[TransferringLogic] = 'OS2 - Non-EEA DMC and 1 other'
	FROM	[lp7].[Premiums] prems
	WHERE	prems.[IsTransferring] IS NULL
	--AND		prems.[CTT] = 'DR'
	--AND		prems.[MOP] = 'OM'
	AND		prems.[OSND] IN
	(
		SELECT	[OSND]
		FROM	[lp7].[Premiums] prems
		LEFT JOIN	[MDS].[mdm].[Country] dmc ON dmc.[ISO Alpha-2 Code] = prems.[DMC]
		LEFT JOIN	[MDS].[mdm].[Country] rrl ON rrl.[ISO Alpha-2 Code] = prems.[PRRL]
		WHERE	[IsTransferring] IS NULL
		--AND		[CTT] = 'DR'
		--AND		[MOP] = 'OM'
		GROUP BY [OSND]	--OS2 Two or more fields are non-EEA, providing Policyholder Domicile is Non-EEA
		HAVING	(	SUM(CASE WHEN ISNULL(dmc.[European Economic Area Member_Code], 1) = 0 THEN 1 ELSE 0 END) > 0 --Some Non-EEA DMC
				AND	SUM(CASE WHEN ISNULL(dmc.[European Economic Area Member_Code], 0) = 1 THEN 1 ELSE 0 END) = 0)--No EEA DMC
		AND		(
					(	SUM(CASE WHEN ISNULL(rrl.[European Economic Area Member_Code], 1) = 0 THEN 1 ELSE 0 END) > 0 --Some Non-EEA RRL
					AND	SUM(CASE WHEN ISNULL(rrl.[European Economic Area Member_Code], 0) = 1 THEN 1 ELSE 0 END) = 0)--No EEA RRL
			OR		(	SUM(CASE WHEN ISNULL(prems.[IsCombinedFilCodeEEA], 1) = 0 THEN 1 ELSE 0 END) > 0 --Some Non-EEA Combined FIL
					AND	SUM(CASE WHEN ISNULL(prems.[IsCombinedFilCodeEEA], 0) = 1 THEN 1 ELSE 0 END) = 0)--No EEA Combined FIL
				)
	)
	*/


	--------------------- Transaction Triage rules ------------------------
	--1
	UPDATE	prems
	SET		[IsTransferring] = 0,
			[TransferringLogic] = '1 - Regulated FIL Code'
	FROM	[lp7].[Premiums] prems
	LEFT JOIN	[MDS].[mdm].[Lloyds_Fil_Codes] fil1 ON prems.[PFIL1] = fil1.[Code]
	LEFT JOIN	[MDS].[mdm].[Lloyds_Fil_Codes] fil2 ON prems.[PFIL2] = fil2.[Code]
	WHERE	[IsTransferring] IS NULL
	--AND		[CTT] = 'DR'
	--AND		[MOP] = 'OM'
	AND	(	ISNULL(fil1.[Regulated Excluded Code_Code], 0) = 1
	OR		ISNULL(fil2.[Regulated Excluded Code_Code], 0) = 1 )

	
	--Last minute change to business incepting 2019-01-01 to 2019-04-12
	UPDATE		prems
	SET			[IsTransferring] = ISNULL(prems.[IsCombinedFilCodeEEA], 0),
				[TransferringLogic] = 'Interim - ' + CASE prems.[IsCombinedFilCodeEEA] WHEN 1 THEN 'T' ELSE 'N' END
	FROM		[lp7].[Premiums] prems
	WHERE		prems.[IsTransferring] IS NULL
	--AND			prems.[IsCombinedFilCodeEEA] = 1
	AND			prems.[INC] >= '2019-01-01'
	AND			prems.[INC] <= '2019-04-12'
  

	--5
	UPDATE		prems
	SET			[IsTransferring] = 1,
				[TransferringLogic] = '5 - Mixed OSND - Any EEA FIL or DMC'
	FROM		[lp7].[Premiums] prems
	LEFT JOIN	[MDS].[mdm].[Country] dmc ON dmc.[ISO Alpha-2 Code] = prems.[DMC]
	WHERE		prems.[IsTransferring] IS NULL
	--AND			prems.[CTT] = 'DR'
	--AND			prems.[MOP] = 'OM'
	AND	(	--5 Any definitively EEA property
			ISNULL(dmc.[European Economic Area Member_Code], 0) = 1	
		OR	prems.[IsCombinedFilCodeEEA] = 1
		)


	--6
	UPDATE		prems
	SET			[IsTransferring] = 0,
				[TransferringLogic] = '6 - Mixed OSND - Non-EEA DMC and 1 other'
	FROM		[lp7].[Premiums] prems
	LEFT JOIN	[MDS].[mdm].[Country] dmc ON dmc.[ISO Alpha-2 Code] = prems.[DMC]
	WHERE		prems.[IsTransferring] IS NULL
	AND ISNULL(dmc.[European Economic Area Member_Code], 1) = 0	
	AND	prems.[IsCombinedFilCodeEEA] = 0

	--OS6 Everything else is unknown by default

	
	/* Workaround consistency validations
		FIL1 eg OriginalSigningNumberDate-21768 - 20/05/2016 
	
	*/
	
	UPDATE	prems
	SET		prems.[DMC]=		prdmnt.[DMC]
	FROM	[lp7].[Premiums] prems
	JOIN
		(
			SELECT	[UMR],
					[DMC],
					ROW_NUMBER() OVER (PARTITION BY [UMR] ORDER BY SUM([GP-S] * Roe.[ExchangeRate]) DESC, [DMC]) [predominantFil1]
			FROM	[lp7].[Premiums] prems
			JOIN	[EDW_PREPROD].[dbo].[LOOKUP_GENIUS_CURRENCYRATES] Roe ON Roe.[ISOCode] COLLATE DATABASE_DEFAULT = prems.[PSCCY] AND Roe.[ExchangeRateDate] = '*CURRENT'
			WHERE	[IsTransferring] = 1
			GROUP BY [UMR],
					[DMC]
		) prdmnt ON prems.[UMR] = prdmnt.[UMR] AND prdmnt.[predominantFil1] = 1 
	WHERE	[IsTransferring] = 1
	AND		[MOP] <> 'OM'


	UPDATE	prems
	SET		prems.[DMC]=		prdmnt.[DMC]
	FROM	[lp7].[Premiums] prems
	JOIN
		(
			SELECT	[OSND],
					[DMC],
					ROW_NUMBER() OVER (PARTITION BY [OSND] ORDER BY SUM([GP-S] * Roe.[ExchangeRate]) DESC, [DMC]) [predominantFil1]
			FROM	[lp7].[Premiums] prems
			JOIN	[EDW_PREPROD].[dbo].[LOOKUP_GENIUS_CURRENCYRATES] Roe ON Roe.[ISOCode] COLLATE DATABASE_DEFAULT = prems.[PSCCY] AND Roe.[ExchangeRateDate] = '*CURRENT'
			WHERE	[IsTransferring] = 1
			GROUP BY [OSND],
					[DMC]
		) prdmnt ON prems.[OSND] = prdmnt.[OSND] AND prdmnt.[predominantFil1] = 1 
	WHERE	[IsTransferring] = 1
	AND		[MOP] = 'OM'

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

