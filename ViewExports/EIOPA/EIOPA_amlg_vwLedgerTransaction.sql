
CREATE VIEW [amlg].[vwLedgerTransaction]
AS
	
SELECT	lt.[PERIOD] [Period],
		DATEFROMPARTS(lt.[PERIOD] / 1000, lt.[PERIOD] % 100,1) [SunPeriodDate],
		accdt.[DateKey] [AccountingDateKey],
		lt.[LedgerDatabase] + '|' + CONVERT(VARCHAR(255), lt.[JRNAL_NO]) + '|' + CONVERT(VARCHAR(255), lt.[JRNAL_LINE]) [src_Code],
		ISNULL(ldg.[LedgerKey], 0) [LedgerKey],
		ISNULL(yr.[YearKey], 0) [YearKey],
		ISNULL(la.LedgerAccountKey, 0) [LedgerAccountKey],
		ISNULL(cur.CurrencyKey, 0) [OriginalCurrencyKey],
		lc.[LedgerCodeKey],
		CASE lt.[ACNT_TYPE] WHEN '4' THEN -1 ELSE 1 END * lt.[AMOUNT] [AmountUSD],
		CASE lt.[ACNT_TYPE] WHEN '4' THEN -1 ELSE 1 END * lt.[OTHER_AMT] [AmountOrig]
FROM	
	(
		SELECT 'EUC_A_SALFLDG' [LedgerDatabase], [JRNAL_NO], [JRNAL_LINE], [ANAL_T0], [ANAL_T1], [ANAL_T2], [ANAL_T3], [ANAL_T4], [ANAL_T5], [ANAL_T6], [ANAL_T7], [ANAL_T8], [ANAL_T9], [PERIOD], ldg.[ACCNT_CODE], [ACNT_TYPE], ldg.[CONV_CODE], [AMOUNT], [OTHER_AMT] FROM [AW_SRC].[sun].[EUC_A_SALFLDG] ldg  JOIN [AW_SRC].[sun].[EUC_ACNT] acc ON acc.[ACNT_CODE] = ldg.[ACCNT_CODE] UNION ALL
		SELECT 'EUC_C_SALFLDG' [LedgerDatabase], [JRNAL_NO], [JRNAL_LINE], [ANAL_T0], [ANAL_T1], [ANAL_T2], [ANAL_T3], [ANAL_T4], [ANAL_T5], [ANAL_T6], [ANAL_T7], [ANAL_T8], [ANAL_T9], [PERIOD], ldg.[ACCNT_CODE], [ACNT_TYPE], ldg.[CONV_CODE], [AMOUNT], [OTHER_AMT] FROM [AW_SRC].[sun].[EUC_C_SALFLDG] ldg  JOIN [AW_SRC].[sun].[EUC_ACNT] acc ON acc.[ACNT_CODE] = ldg.[ACCNT_CODE] UNION ALL
		SELECT 'LYC_A_SALFLDG' [LedgerDatabase], [JRNAL_NO], [JRNAL_LINE], [ANAL_T0], [ANAL_T1], [ANAL_T2], [ANAL_T3], [ANAL_T4], [ANAL_T5], [ANAL_T6], [ANAL_T7], [ANAL_T8], [ANAL_T9], [PERIOD], ldg.[ACCNT_CODE], [ACNT_TYPE], ldg.[CONV_CODE], [AMOUNT], [OTHER_AMT] FROM [AW_SRC].[sun].[LYC_A_SALFLDG] ldg  JOIN [AW_SRC].[sun].[EUC_ACNT] acc ON acc.[ACNT_CODE] = ldg.[ACCNT_CODE] UNION ALL
		SELECT 'LYC_C_SALFLDG' [LedgerDatabase], [JRNAL_NO], [JRNAL_LINE], [ANAL_T0], [ANAL_T1], [ANAL_T2], [ANAL_T3], [ANAL_T4], [ANAL_T5], [ANAL_T6], [ANAL_T7], [ANAL_T8], [ANAL_T9], [PERIOD], ldg.[ACCNT_CODE], [ACNT_TYPE], ldg.[CONV_CODE], [AMOUNT], [OTHER_AMT] FROM [AW_SRC].[sun].[LYC_C_SALFLDG] ldg  JOIN [AW_SRC].[sun].[EUC_ACNT] acc ON acc.[ACNT_CODE] = ldg.[ACCNT_CODE]
	) lt
JOIN [amlg].[dimLedger] ldg ON ldg.[LedgerCode] = ISNULL(RTRIM(lt.[ANAL_T0]), 'NULL') AND ldg.IsCurrent = 1
JOIN [amlg].[dimLedgerCode] lc ON lc.[HashValue] = CONVERT(VARCHAR(36), HASHBYTES('SHA1',
														ISNULL(CONVERT(VARCHAR(255), RTRIM([ANAL_T0])), '') + '|' +
														ISNULL(CONVERT(VARCHAR(255), RTRIM([ANAL_T1])), '') + '|' +
														ISNULL(CONVERT(VARCHAR(255), RTRIM([ANAL_T2])), '') + '|' +
														ISNULL(CONVERT(VARCHAR(255), RTRIM([ANAL_T3])), '') + '|' +
														ISNULL(CONVERT(VARCHAR(255), RTRIM([ANAL_T4])), '') + '|' +
														ISNULL(CONVERT(VARCHAR(255), RTRIM([ANAL_T5])), '') + '|' +
														ISNULL(CONVERT(VARCHAR(255), RTRIM([ANAL_T6])), '') + '|' +
														ISNULL(CONVERT(VARCHAR(255), RTRIM([ANAL_T7])), '') + '|' +
														ISNULL(CONVERT(VARCHAR(255), RTRIM([ANAL_T8])), '') + '|' +
														ISNULL(CONVERT(VARCHAR(255), RTRIM([ANAL_T9])), '') + '|' +
														ISNULL(CONVERT(VARCHAR(255), ldg.JurisdictionKey), '') 
															))
LEFT JOIN	[amlg].[dimYear] yr ON CONVERT(VARCHAR(255), yr.[Year]) = ISNULL(LEFT(lt.[ANAL_T9],4), -1)
LEFT JOIN	[amlg].[dimLedgerAccount] la ON la.[LedgerAccountCode] = ISNULL(RTRIM(lt.[ACCNT_CODE]), 'NULL') AND la.IsCurrent = 1
LEFT JOIN	[amlg].[dimCurrency] cur ON cur.[CurrencyCode] = ISNULL(RTRIM(lt.[CONV_CODE]), 'NULL') AND cur.IsCurrent = 1
LEFT JOIN	[amlg].[dimDate] accdt ON  accdt.[Date] = DATEFROMPARTS(lt.[PERIOD] / 1000, lt.[PERIOD] % 100,1)
