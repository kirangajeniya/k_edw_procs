-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_populate_RS_TIRS_WRITEOFF


CREATE PROCEDURE dbo.usp_populate_RS_TIRS_WRITEOFF
AS
/*****************************************************************************
	**		Name:	schemaname.sproc_name
	**		Desc:	Reformat and poopulate TIRS data
	**		Tables:  
	**			dbo.tablename
	**	 			describe why tables is used
	**
	**		Date:		Author:			Description:
	**		----------	------------	---------------------------------------
	**		12/04/2013	Max Gluzman		Initial Version
	**		2019-02-22	Gray Eastagh	Update to include logic for EUC L10 (per Padraig)
	**
	******************************************************************************/
SET NOCOUNT ON
SET ANSI_WARNINGS OFF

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
	@vs_object_name VARCHAR(50)

SET @vn_error = 0
SET @vs_process_name = OBJECT_SCHEMA_NAME(@@PROCID) + '.' + OBJECT_NAME(@@PROCID)
SET @vn_rows_processed = 0
SET @vdt_process_start_datetime = CURRENT_TIMESTAMP

BEGIN TRY
	BEGIN TRANSACTION

	SELECT P2.accounting_period_date AS reg_date,
		isnull(P1.accounting_period_close_date + 1, '') Accounting_Start_Date,
		P2.accounting_period_close_date AS Accounting_End_Date
	INTO #accounting_periods
	FROM Insight.dbo.accounting_periods P2
	LEFT JOIN Insight.dbo.accounting_periods P1 ON P2.accounting_period_key = P1.accounting_period_key + 1;

	CREATE CLUSTERED INDEX PIndex ON #accounting_periods (
		reg_Date,
		Accounting_End_Date
		)

	SELECT *
	INTO #TIRS_ACCONTING_PERIOD_T2_Code
	FROM (
		SELECT H.RPT_OFF_NAME,
			H.contract_NBR,
			T2_code,
			[T8_CODE],
			[T9_CODE],
			P.Reg_Date,
			[MBU],
			[L01],
			[L02],
			[L03],
			[L06],
			[L07],
			[L10],
			[GD1],
			[RPTCURR1_CD],
			[RPTCURR2_CD],
			ROW_NUMBER() OVER (
				PARTITION BY contract_NBR,
				reg_Date ORDER BY l10
				) AS R
		FROM #accounting_periods P
		INNER JOIN edw_preprod.dbo.T_Code_history H ON P.Accounting_End_Date > H.START_DATE
			AND P.Accounting_End_Date < H.end_date
			--LEFT JOIN EDW_Staging..TIRS_InsurerCodeMapping IM ON H.RPT_OFF_NAME=IM.rpt_ofc_nm
		) a
	WHERE r = 1

	CREATE CLUSTERED INDEX PIndex ON #TIRS_ACCONTING_PERIOD_T2_Code (
		contract_NBR,
		reg_Date
		);

	WITH data
	AS (
		SELECT applied_period,
			recon_key,
			cast(und_yr AS CHAR(4)) AS anal_t0,
			COALESCE(P.RPT_OFF_NAME COLLATE Latin1_General_CI_AI, RO.rpt_ofc_nm COLLATE Latin1_General_CI_AI) rpt_ofc_nm,
			CRC.curr_cd,
			R.K1CURRENCY_CODE,
			RTRIM(LTRIM(CAST(trty_no AS CHAR(5)) + cast(und_yr AS CHAR(4)))) COLLATE Latin1_General_CI_AI AS contract_NBR,
			CASE CR.assumed_ceded_flg WHEN 'A' THEN SUM((
								writeoff_amt * isnull(nullif(nullif(cast(CRC.settl_equiv AS DECIMAL(18, 2)), 0) / nullif(CRC.total, 0), 1), xt.xch_rt) -- obtain settl_cur spot rate 
								* CASE WHEN CR.settl_curr_cd = CRC.curr_cd THEN 1 ELSE xt_settl.xch_rt END -- Convert from settl_cur to USD if necessary 
								) * (CASE WHEN CR.RD_FLG = 'D' THEN - 1 ELSE 1 END)) ELSE 0 END AS writeoff_amt_USD,
			CASE CR.assumed_ceded_flg WHEN 'A' THEN SUM(writeoff_amt * (CASE WHEN CR.RD_FLG = 'D' THEN - 1 ELSE 1 END)) ELSE 0 END AS writeoff_amt,
			-----ceded
			CASE CR.assumed_ceded_flg WHEN 'C' THEN SUM((
								writeoff_amt * isnull(nullif(nullif(cast(CRC.settl_equiv AS DECIMAL(18, 2)), 0) / nullif(CRC.total, 0), 1), xt.xch_rt) -- obtain settl_cur spot rate 
								* CASE WHEN CR.settl_curr_cd = CRC.curr_cd THEN 1 ELSE xt_settl.xch_rt END -- Convert from settl_cur to USD if necessary 
								) * (CASE WHEN CR.RD_FLG = 'D' THEN - 1 ELSE 1 END)) ELSE 0 END AS ceded_writeoff_amt_USD,
			CASE CR.assumed_ceded_flg WHEN 'C' THEN SUM(writeoff_amt * (CASE WHEN CR.RD_FLG = 'D' THEN - 1 ELSE 1 END)) ELSE 0 END AS ceded_writeoff_amt,
			xt.xch_rt,
			SUM(nullif(cast(CRC.settl_equiv AS DECIMAL(18, 2)), 0)) / SUM(nullif(CRC.total, 0)) AS Spot_Rate,
			'Write Off - cash_recon' AS TIRS_SOURCE
		FROM SRC_TIRS_DB.dbo.cash_recon H
		LEFT JOIN SRC_TIRS_DB.[dbo].[cash_rd] CR ON H.cash_rd_key = CR.cash_rd_key
		LEFT JOIN SRC_TIRS_DB.[dbo].[cash_rd_curr] CRC ON H.cash_rd_key = CRC.cash_rd_key AND H.cash_curr_key=CRC.cash_curr_key
		LEFT JOIN [SRC_TIRS_DB].[dbo].[xrf_rpt_ofc] RO ON CR.rpt_ofc_cd = RO.rpt_ofc_cd
		LEFT JOIN SRC_TIRS_DB.dbo.xrf_curr_cds AS xt ON CRC.curr_cd = xt.curr_cd
			AND applied_period = xt.xch_rt_dt
		LEFT JOIN SRC_TIRS_DB.dbo.xrf_curr_cds AS xt_settl ON CR.settl_curr_cd = xt_settl.curr_cd
			AND applied_period = xt_settl.xch_rt_dt
		LEFT JOIN (
			SELECT DISTINCT TIRS_CURRENCY_CODE,
				K1CURRENCY_CODE
			FROM EDW_PREPROD.dbo.EDW_TIRS_ROE
			) R ON CRC.curr_cd collate database_default = R.TIRS_CURRENCY_CODE
		LEFT JOIN #TIRS_ACCONTING_PERIOD_T2_Code P ON RTRIM(LTRIM(CAST(trty_no AS CHAR(5)) + cast(und_yr AS CHAR(4)))) COLLATE Latin1_General_CI_AI = P.Contract_NBR COLLATE Latin1_General_CI_AI
			AND H.applied_period = P.reg_date
		WHERE 1 = 1
			AND writeoff_amt <> 0
		GROUP BY recon_key,
			CR.settl_curr_cd,
			applied_period,
			cast(und_yr AS CHAR(4)),
			COALESCE(P.RPT_OFF_NAME COLLATE Latin1_General_CI_AI, RO.rpt_ofc_nm COLLATE Latin1_General_CI_AI),
			CRC.curr_cd,
			R.K1CURRENCY_CODE, --,  M.insurercode,M.financial_LOB,M.T9_code
			xt.xch_rt,
			xt_settl.xch_rt,
			RTRIM(LTRIM(CAST(trty_no AS CHAR(5)) + cast(und_yr AS CHAR(4)))) COLLATE Latin1_General_CI_AI,
			CR.assumed_ceded_flg
		
		UNION ALL
		
		SELECT [bad_debt_reg_dt],
			recon_key,
			cast(und_yr AS CHAR(4)) AS anal_t0,
			COALESCE(P.RPT_OFF_NAME COLLATE Latin1_General_CI_AI, RO.rpt_ofc_nm COLLATE Latin1_General_CI_AI) rpt_ofc_nm,
			CRC.curr_cd,
			R.K1CURRENCY_CODE,
			RTRIM(LTRIM(CAST(trty_no AS CHAR(5)) + cast(und_yr AS CHAR(4)))) COLLATE Latin1_General_CI_AI AS contract_NBR,
			CASE CR.assumed_ceded_flg WHEN 'A' THEN SUM(applied_amt * isnull(nullif(nullif(cast(CRC.settl_equiv AS DECIMAL(18, 2)), 0) / nullif(CRC.total, 0), 1), xt.xch_rt) * (CASE WHEN CR.RD_FLG = 'D' THEN - 1 ELSE 1 END) -- obtain settl_cur spot rate 
							* CASE WHEN CR.settl_curr_cd = CRC.curr_cd THEN 1 ELSE xt_settl.xch_rt END -- Convert from settl_cur to USD if necessary 
						) ELSE 0 END AS applied_amt_USD,
			CASE CR.assumed_ceded_flg WHEN 'A' THEN SUM(applied_amt * (CASE WHEN CR.RD_FLG = 'D' THEN - 1 ELSE 1 END)) ELSE 0 END AS applied_amt,
			CASE CR.assumed_ceded_flg WHEN 'C' THEN SUM(applied_amt * isnull(nullif(nullif(cast(CRC.settl_equiv AS DECIMAL(18, 2)), 0) / nullif(CRC.total, 0), 1), xt.xch_rt) * (CASE WHEN CR.RD_FLG = 'D' THEN - 1 ELSE 1 END) -- obtain settl_cur spot rate 
							* CASE WHEN CR.settl_curr_cd = CRC.curr_cd THEN 1 ELSE xt_settl.xch_rt END -- Convert from settl_cur to USD if necessary 
						) ELSE 0 END AS ceded_applied_amt_USD,
			CASE CR.assumed_ceded_flg WHEN 'C' THEN SUM(applied_amt * (CASE WHEN CR.RD_FLG = 'D' THEN - 1 ELSE 1 END)) ELSE 0 END AS ceded_applied_amt,
			xt.xch_rt,
			SUM(nullif(cast(CRC.settl_equiv AS DECIMAL(18, 2)), 0) / nullif(CRC.total, 0)) AS Spot_Rate,
			'Bad Debt - cash_recon' AS TIRS_SOURCE
		FROM [SRC_TIRS_DB].[dbo].[cash_recon] H
		LEFT JOIN SRC_TIRS_DB.[dbo].[cash_rd] CR ON H.cash_rd_key = CR.cash_rd_key
		LEFT JOIN SRC_TIRS_DB.[dbo].[cash_rd_curr] CRC ON H.cash_rd_key = CRC.cash_rd_key AND H.cash_curr_key=CRC.cash_curr_key
		LEFT JOIN [SRC_TIRS_DB].[dbo].[xrf_rpt_ofc] RO ON CR.rpt_ofc_cd = RO.rpt_ofc_cd
		LEFT JOIN SRC_TIRS_DB.dbo.xrf_curr_cds AS xt ON CRC.curr_cd = xt.curr_cd
			AND [bad_debt_reg_dt] = xt.xch_rt_dt
		LEFT JOIN SRC_TIRS_DB.dbo.xrf_curr_cds AS xt_settl ON CR.settl_curr_cd = xt_settl.curr_cd
			AND [bad_debt_reg_dt] = xt_settl.xch_rt_dt
		LEFT JOIN (
			SELECT DISTINCT TIRS_CURRENCY_CODE,
				K1CURRENCY_CODE
			FROM EDW_PREPROD.dbo.EDW_TIRS_ROE
			) R ON CRC.curr_cd collate database_default = R.TIRS_CURRENCY_CODE
		LEFT JOIN #TIRS_ACCONTING_PERIOD_T2_Code P ON RTRIM(LTRIM(CAST(trty_no AS CHAR(5)) + cast(und_yr AS CHAR(4)))) COLLATE Latin1_General_CI_AI = P.Contract_NBR COLLATE Latin1_General_CI_AI
			AND H.applied_period = P.reg_date
		WHERE 1 = 1
			--and [bad_debt_reg_dt]='2014-06-01 00:00:00'
			AND recon_type_cd = 'BD'
		GROUP BY recon_key,
			[bad_debt_reg_dt],
			cast(und_yr AS CHAR(4)),
			COALESCE(P.RPT_OFF_NAME COLLATE Latin1_General_CI_AI, RO.rpt_ofc_nm COLLATE Latin1_General_CI_AI),
			CRC.curr_cd,
			R.K1CURRENCY_CODE,
			RTRIM(LTRIM(CAST(trty_no AS CHAR(5)) + cast(und_yr AS CHAR(4)))) COLLATE Latin1_General_CI_AI,
			xt.xch_rt,
			CR.assumed_ceded_flg
		
		UNION ALL
		
		SELECT bad_debt_reg_dt,
			doc_key,
			cast(ad.und_yr AS CHAR(4)),
			COALESCE(P.RPT_OFF_NAME COLLATE Latin1_General_CI_AI, RO.rpt_ofc_nm COLLATE Latin1_General_CI_AI) rpt_ofc_nm,
			RTRIM(LTRIM(ad.curr_cd)) COLLATE Latin1_General_CI_AI AS TIRS_ORIG_CURR_CD,
			R.K1CURRENCY_CODE,
			cast(ad.trty_no AS CHAR(5)) + cast(ad.und_yr AS CHAR(4)),
			CASE ad.assumed_ceded_flg WHEN 'A' THEN - SUM(net_bal_amt * xt.xch_rt) ELSE 0 END AS net_bal_amt_USD,
			CASE ad.assumed_ceded_flg WHEN 'A' THEN - SUM(net_bal_amt) ELSE 0 END AS net_bal_amt,
			CASE ad.assumed_ceded_flg WHEN 'C' THEN - SUM(net_bal_amt * xt.xch_rt) ELSE 0 END AS ceded_net_bal_amt_USD,
			CASE ad.assumed_ceded_flg WHEN 'C' THEN - SUM(net_bal_amt) ELSE 0 END AS ceded_net_bal_amt,
			xt.xch_rt,
			NULL,
			'Bad Debt - acct_doc' AS TIRS_SOURCE
		FROM SRC_TIRS_DB.dbo.acct_doc ad
		LEFT JOIN SRC_TIRS_DB.dbo.xrf_curr_cds AS xt ON ad.curr_cd = xt.curr_cd
			AND cast(isnull(ad.bad_debt_reg_dt, DATEADD(MONTH, DATEDIFF(MONTH, 0, ad.create_dt), 0)) AS DATETIME) = xt.xch_rt_dt
		LEFT JOIN SRC_TIRS_DB.dbo.xrf_curr_names cn ON ad.curr_cd = cn.curr_cd
		LEFT JOIN [SRC_TIRS_DB].[dbo].[xrf_rpt_ofc] RO ON ad.rpt_ofc_cd = RO.rpt_ofc_cd
		LEFT JOIN (
			SELECT DISTINCT TIRS_CURRENCY_CODE,
				K1CURRENCY_CODE
			FROM EDW_PREPROD.dbo.EDW_TIRS_ROE
			) R ON ad.curr_cd collate database_default = R.TIRS_CURRENCY_CODE
		LEFT JOIN #TIRS_ACCONTING_PERIOD_T2_Code P ON RTRIM(LTRIM(CAST(trty_no AS CHAR(5)) + cast(und_yr AS CHAR(4)))) COLLATE Latin1_General_CI_AI = P.Contract_NBR COLLATE Latin1_General_CI_AI
			AND ad.reg_dt = P.reg_date
		WHERE 1 = 1
			AND ad.status_flg = 'P'
			AND [bad_debt_flg] = 'Y'
		--and bad_debt_reg_dt='2014/06/01'
		GROUP BY doc_key,
			cast(ad.trty_no AS CHAR(5)) + cast(ad.und_yr AS CHAR(4)),
			RTRIM(LTRIM(ad.curr_cd)) COLLATE Latin1_General_CI_AI,
			RTRIM(LTRIM(cn.curr_nm)) COLLATE Latin1_General_CI_AI,
			bad_debt_reg_dt,
			cast(ad.und_yr AS CHAR(4)),
			R.K1CURRENCY_CODE,
			xt.xch_rt,
			COALESCE(P.RPT_OFF_NAME COLLATE Latin1_General_CI_AI, RO.rpt_ofc_nm COLLATE Latin1_General_CI_AI),
			ad.assumed_ceded_flg
		
		UNION ALL
		
		SELECT ct.bad_debt_reg_dt,
			trans_key,
			cast(TM.und_yr AS CHAR(4)),
			COALESCE(P.RPT_OFF_NAME COLLATE Latin1_General_CI_AI, RO.rpt_ofc_nm COLLATE Latin1_General_CI_AI) rpt_ofc_nm,
			RTRIM(LTRIM(ct.curr_cd)) COLLATE Latin1_General_CI_AI AS TIRS_ORIG_CURR_CD,
			R.K1CURRENCY_CODE,
			cast(TM.trty_no AS CHAR(5)) + cast(TM.und_yr AS CHAR(4)),
			CASE TM.assumed_ceded_flg WHEN 'A' THEN (indmnty_amt + xpns_amt + trc_xpns) * isnull(xt.xch_rt, 0) ELSE 0 END AS writeoff_usd,
			CASE TM.assumed_ceded_flg WHEN 'A' THEN (indmnty_amt + xpns_amt + trc_xpns) ELSE 0 END writeoff,
			CASE TM.assumed_ceded_flg WHEN 'C' THEN (indmnty_amt + xpns_amt + trc_xpns) * isnull(xt.xch_rt, 0) ELSE 0 END AS ceded_writeoff_usd,
			CASE TM.assumed_ceded_flg WHEN 'C' THEN (indmnty_amt + xpns_amt + trc_xpns) ELSE 0 END ceded_writeoff,
			isnull(xt.xch_rt, 0),
			NULL,
			'Bad Debt - claim_trans' AS TIRS_SOURCE
		FROM src_tirs_db.dbo.claim
		INNER JOIN src_tirs_db.dbo.claim_trans ct ON ct.clm_key = claim.clm_key
		LEFT JOIN src_tirs_db.dbo.trty_master tm ON tm.trty_key = claim.trty_key
		LEFT JOIN [SRC_TIRS_DB].[dbo].[xrf_rpt_ofc] RO ON tm.rpt_ofc_cd = RO.rpt_ofc_cd
		LEFT JOIN SRC_TIRS_DB.dbo.xrf_curr_cds AS xt ON ct.curr_cd = xt.curr_cd
			AND cast(CT.bad_debt_reg_dt AS DATETIME) = xt.xch_rt_dt
		LEFT JOIN (
			SELECT DISTINCT TIRS_CURRENCY_CODE,
				K1CURRENCY_CODE
			FROM EDW_PREPROD.dbo.EDW_TIRS_ROE
			) R ON ct.curr_cd collate database_default = R.TIRS_CURRENCY_CODE
		LEFT JOIN #TIRS_ACCONTING_PERIOD_T2_Code P ON RTRIM(LTRIM(CAST(trty_no AS CHAR(5)) + cast(und_yr AS CHAR(4)))) COLLATE Latin1_General_CI_AI = P.Contract_NBR COLLATE Latin1_General_CI_AI
			AND ct.reg_dt = P.reg_date
		WHERE [bad_debt_flg] = 'Y'
		)
	SELECT D.applied_period,
		D.recon_key,
		D.anal_t0 COLLATE Latin1_General_CI_AI AS anal_t0,
		D.rpt_ofc_nm COLLATE Latin1_General_CI_AI AS rpt_ofc_nm,
		D.curr_cd COLLATE Latin1_General_CI_AI AS curr_cd,
		D.K1CURRENCY_CODE COLLATE Latin1_General_CI_AI AS K1CURRENCY_CODE,
		D.contract_NBR COLLATE Latin1_General_CI_AI AS contract_NBR,
		D.writeoff_amt_USD,
		D.writeoff_amt,
		D.ceded_writeoff_amt_USD,
		D.ceded_writeoff_amt,
		D.xch_rt,
		D.Spot_Rate,
		D.TIRS_SOURCE COLLATE Latin1_General_CI_AI AS TIRS_SOURCE,
		T2_code COLLATE Latin1_General_CI_AI AS T2_code,
		[T8_CODE] COLLATE Latin1_General_CI_AI AS [T8_CODE],
		[T9_CODE] COLLATE Latin1_General_CI_AI AS [T9_CODE],
		COALESCE(P.[MBU], L.MBU) AS MBU,
		COALESCE(P.[L01], L.L1) AS L01,
		COALESCE(P.[L02], Lmap.L02) AS L02,
		CASE WHEN D.rpt_ofc_nm IN ('NY Treaty', 'NY Fac')
				AND P.L03 IS NULL THEN 'RCS0101' WHEN D.rpt_ofc_nm NOT IN ('NY Treaty', 'NY Fac')
				AND P.L03 IS NULL THEN 'RCS0103' ELSE P.L03 END AS L03,
		COALESCE(P.[L06], L.l6) AS L06,
		P.[L07],
		CASE WHEN D.rpt_ofc_nm IN ('Miami', 'NY Treaty', 'NY Fac')
				AND P.l10 IS NULL THEN '310' WHEN D.rpt_ofc_nm IN ('lloyds', 'Lloyds China')
				AND P.l10 IS NULL THEN CAST(YEAR(D.applied_period) AS CHAR(4)) ELSE P.L10 END AS [L10],
		COALESCE([GD1], 'TIRS') AS [GD1],
		COALESCE(P.[RPTCURR1_CD], L.RPT_CURR_CODE_1) [RPTCURR1_CD],
		COALESCE(P.[RPTCURR2_CD], L.RPT_CURR_CODE_2) [RPTCURR2_CD],
		RPTCURR1 = CAST(IIF(D.K1CURRENCY_CODE = 'USD', 1, ROrig.ExchangeRate) * (1 / NULLIF(RT1.ExchangeRate, 0)) AS FLOAT),
		RPTCURR2 = CAST(IIF(D.K1CURRENCY_CODE = 'USD', 1, ROrig.ExchangeRate) * (1 / NULLIF(RT2.ExchangeRate, 0)) AS FLOAT)
	INTO #WRT_LOAD
	FROM data D
	LEFT JOIN #TIRS_ACCONTING_PERIOD_T2_Code P ON D.contract_NBR = P.Contract_NBR
		AND D.applied_period = P.reg_date
	LEFT JOIN DM_DataStandard.TIRS.LegalEntity L ON L.rpt_ofc_nm = D.rpt_ofc_nm COLLATE DATABASE_DEFAULT
	OUTER APPLY (
		SELECT TOP 1 *
		FROM DM_DataStandard.TIRS.l02_L03_mapping LMAP
		WHERE 1 = 1
			AND ISNULL(NULLIF(CAST(LMAP.rpt_ofc_nm AS VARCHAR(100)), '%'), ISNULL(D.rpt_ofc_nm, '')) = ISNULL(D.rpt_ofc_nm COLLATE DATABASE_DEFAULT, '')
			AND ISNULL(NULLIF(CAST(LMAP.DIV_NAME AS VARCHAR(100)), '%'), ISNULL('n/a', '')) = ISNULL('n/a', '')
			AND ISNULL(NULLIF(CAST(LMAP.DEPT_NAME AS VARCHAR(100)), '%'), ISNULL('n/a', '')) = ISNULL('n/a', '')
			AND ISNULL(NULLIF(CAST(LMAP.SUB_DEPT_NAME AS VARCHAR(100)), '%'), ISNULL('n/a', '')) = ISNULL('n/a', '')
			AND ISNULL(NULLIF(CAST(LMAP.YearOfAccount AS VARCHAR(100)), '%'), ISNULL(D.anal_t0, lmap.YearOfAccount)) = ISNULL(D.anal_t0 COLLATE DATABASE_DEFAULT, lmap.YearOfAccount)
			AND ISNULL(NULLIF(CAST(LMAP.t9 AS VARCHAR(100)), '%'), ISNULL('n/a', '')) = ISNULL('n/a', '')
			AND ISNULL(NULLIF(CAST(LMAP.PolicySource AS VARCHAR(100)), '%'), 'TIRS') = 'TIRS'
		ORDER BY Priority_Key DESC
		) LMAP
	OUTER APPLY (
		SELECT TOP 1 *
		FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES Rorig
		WHERE Rorig.ISOCode COLLATE DATABASE_DEFAULT = D.K1CURRENCY_CODE
			AND Rorig.JoinMonth = FORMAT(D.applied_period, 'yyyy/MM', 'en-US')
		) Rorig
	OUTER APPLY (
		SELECT TOP 1 *
		FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1
		WHERE RT1.ISOCode COLLATE DATABASE_DEFAULT = COALESCE(P.[RPTCURR1_CD], L.RPT_CURR_CODE_1)
			AND RT1.JoinMonth = FORMAT(D.applied_period, 'yyyy/MM', 'en-US')
		) RT1
	OUTER APPLY (
		SELECT TOP 1 *
		FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT2
		WHERE RT2.ISOCode COLLATE DATABASE_DEFAULT = COALESCE(P.[RPTCURR2_CD], L.RPT_CURR_CODE_2)
			AND RT2.JoinMonth = FORMAT(D.applied_period, 'yyyy/MM', 'en-US')
		) RT2
	ORDER BY D.applied_period, -- D.anal_t0,
		P.T2_CODE,
		D.K1CURRENCY_CODE,
		D.writeoff_amt

	--SELECT recon_key,TIRS_SOURCE,[curr_cd]  FROM #WRT_LOAD 
	--GROUP BY recon_key,TIRS_SOURCE,[curr_cd] 
	--HAVING COUNT(1) > 1
	--SELECT * FROM #WRT_LOAD WHERE recon_key='117294'
	--SELECT * FROM EDW_PREPROD..T_Code_History WHERE Contract_NBR='159872013'
	DECLARE @CURRENT_REG_DATE DATETIME;

	SELECT @CURRENT_REG_DATE = reg_date
	FROM #accounting_periods P
	WHERE DATEADD(dd, DATEDIFF(dd, 0, getdate()), 0) BETWEEN DATEADD(dd, DATEDIFF(dd, 0, Accounting_Start_Date), 0) + 1
			AND DATEADD(dd, DATEDIFF(dd, 0, Accounting_End_Date), 0) + 1

	--Reset fields to compare older Reg Dates
	UPDATE EDW_PREPROD.[dbo].[RS_TIRS_WRITEOFF]
	SET [MATCH_SOURCE_FLAG] = 1,
		[unmatched_fields] = ''

	MERGE EDW_PREPROD.[dbo].[RS_TIRS_WRITEOFF] AS T
	USING #WRT_LOAD AS S
		ON (
				T.business_key = S.recon_key
				AND T.TIRS_SOURCE = S.TIRS_SOURCE
				AND T.[curr_cd] = S.[curr_cd]
				)
	WHEN MATCHED
		AND (
			isnull(T.applied_period, '') <> isnull(S.applied_period, '')
			OR isnull(T.anal_t0, '') <> isnull(S.anal_t0, '')
			OR isnull(T.rpt_ofc_nm, '') <> isnull(S.rpt_ofc_nm, '')
			OR isnull(T.K1CURRENCY_CODE, '') <> isnull(S.K1CURRENCY_CODE, '')
			OR isnull(T.contract_NBR, '') <> isnull(S.contract_NBR, '')
			OR isnull(T.writeoff_amt_USD, 0) <> isnull(S.writeoff_amt_USD, 0)
			OR isnull(T.writeoff_amt, 0) <> isnull(S.writeoff_amt, 0)
			OR isnull(T.ceded_writeoff_amt_USD, 0) <> isnull(S.ceded_writeoff_amt_USD, 0)
			OR isnull(T.ceded_writeoff_amt, 0) <> isnull(S.ceded_writeoff_amt, 0)
			OR isnull(T.xch_rt, 0) <> isnull(S.xch_rt, 0)
			OR isnull(T.Spot_Rate, 0) <> isnull(S.Spot_Rate, 0)
			OR isnull(T.T2_code, '') <> isnull(S.T2_code, '')
			OR isnull(T.T8_CODE, '') <> isnull(S.T8_CODE, '')
			OR isnull(T.T9_CODE, '') <> isnull(S.T9_CODE, '')
			OR isnull(T.[MBU], '') <> isnull(S.[MBU], '')
			OR isnull(T.[L01], '') <> isnull(S.[L01], '')
			OR isnull(T.[L02], '') <> isnull(S.[L02], '')
			OR isnull(T.[L03], '') <> isnull(S.[L03], '')
			OR isnull(T.[L06], '') <> isnull(S.[L06], '')
			OR isnull(T.[L07], '') <> isnull(S.[L07], '')
			OR isnull(T.[L10], '') <> isnull(S.[L10], '')
			OR isnull(T.[GD1], '') <> isnull(S.[GD1], '')
			OR isnull(T.[RPTCURR1_CD], '') <> isnull(S.[RPTCURR1_CD], '')
			OR isnull(T.[RPTCURR2_CD], '') <> isnull(S.[RPTCURR2_CD], '')
			OR isnull(CAST(T.RPTCURR1 AS NUMERIC(9, 6)), 0) <> isnull(CAST(S.RPTCURR1 AS NUMERIC(9, 6)), 0)
			OR isnull(CAST(T.RPTCURR2 AS NUMERIC(9, 6)), 0) <> isnull(CAST(S.RPTCURR2 AS NUMERIC(9, 6)), 0)
			)
		THEN
			UPDATE
			SET T.anal_t0 = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.anal_t0 ELSE T.anal_t0 END,
				T.rpt_ofc_nm = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.rpt_ofc_nm ELSE T.rpt_ofc_nm END,
				T.K1CURRENCY_CODE = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.K1CURRENCY_CODE ELSE T.K1CURRENCY_CODE END,
				T.contract_NBR = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.contract_NBR ELSE T.contract_NBR END,
				T.writeoff_amt_USD = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.writeoff_amt_USD ELSE T.writeoff_amt_USD END,
				T.writeoff_amt = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.writeoff_amt ELSE T.writeoff_amt END,
				T.ceded_writeoff_amt_USD = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.ceded_writeoff_amt_USD ELSE T.ceded_writeoff_amt_USD END,
				T.ceded_writeoff_amt = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.ceded_writeoff_amt ELSE T.ceded_writeoff_amt END,
				T.xch_rt = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.xch_rt ELSE T.xch_rt END,
				T.Spot_Rate = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.Spot_Rate ELSE T.Spot_Rate END,
				T.T2_code = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.T2_code ELSE T.T2_code END,
				T.T8_CODE = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.T8_CODE ELSE T.T8_CODE END,
				T.T9_CODE = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.T9_CODE ELSE T.T9_CODE END,
				T.[MBU] = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.[MBU] ELSE T.[MBU] END,
				T.[L01] = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.[L01] ELSE T.[L01] END,
				T.[L02] = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.[L02] ELSE T.[L02] END,
				T.[L03] = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.[L03] ELSE T.[L03] END,
				T.[L06] = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.[L06] ELSE T.[L06] END,
				T.[L07] = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.[L07] ELSE T.[L07] END,
				T.[L10] = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.[L10] ELSE T.[L10] END,
				T.[GD1] = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.[GD1] ELSE T.[GD1] END,
				T.[RPTCURR1_CD] = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.[RPTCURR1_CD] ELSE T.[RPTCURR1_CD] END,
				T.[RPTCURR2_CD] = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.[RPTCURR2_CD] ELSE T.[RPTCURR2_CD] END,
				T.RPTCURR1 = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.RPTCURR1 ELSE T.RPTCURR1 END,
				T.RPTCURR2 = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.RPTCURR2 ELSE T.RPTCURR2 END
				--,T.[MBU]												=   S.[MBU]															
				--,T.[L01]												=   S.[L01]													
				--,T.[L02]												=   S.[L02]							
				--,T.[L03]												=   S.[L03]										
				--,T.[L06]												=   S.[L06]												
				--,T.[L10]												=   S.[L10]											
				--,T.[GD1]												=   S.[GD1]												
				--,T.[RPTCURR1_CD]										=   S.[RPTCURR1_CD]											
				--,T.[RPTCURR2_CD]										=   S.[RPTCURR2_CD]																
				--,T.RPTCURR1												=   S.RPTCURR1									
				--,T.RPTCURR2												=   S.RPTCURR2											
				,
				T.[MATCH_SOURCE_FLAG] = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN 1 ELSE 0 END
				---  Store all the values that changed and had reg dates in prior months.  These should be reviewed and the row should be deleted in the the case that the update is approved.	
				,
				T.[Unmatched_Fields] = CASE WHEN isnull(T.applied_period, '') <> isnull(S.applied_period, '') THEN 'applied_period:' + CONVERT(NVARCHAR(30), T.applied_period, 101) + ' -> ' + CONVERT(NVARCHAR(30), S.applied_period, 101) ELSE '' END + CASE WHEN isnull(T.rpt_ofc_nm, '') <> isnull(S.rpt_ofc_nm, '') THEN CHAR(13) + CHAR(10) + 'rpt_ofc_nm:' + isnull(T.rpt_ofc_nm, '') + ' -> ' + isnull(S.rpt_ofc_nm, '') ELSE '' END + CASE WHEN isnull(T.anal_t0, '') <> isnull(S.anal_t0, '') THEN CHAR(13) + CHAR(10) + 'anal_t0:' + isnull(T.anal_t0, '') + ' -> ' + isnull(S.anal_t0, '') ELSE '' END + CASE WHEN isnull(T.K1CURRENCY_CODE, '') <> isnull(S.K1CURRENCY_CODE, '') THEN CHAR(13) + CHAR(10) + 'K1CURRENCY_CODE:' + isnull(T.K1CURRENCY_CODE, '') + ' -> ' + isnull(S.K1CURRENCY_CODE, '') ELSE '' END + CASE WHEN isnull(T.contract_NBR, '') <> isnull(S.contract_NBR, '') THEN CHAR(13) + CHAR(10) + 'contract_NBR:' + isnull(T.contract_NBR, '') + ' -> ' + isnull(S.contract_NBR, '') ELSE '' END + CASE WHEN isnull(T.writeoff_amt_USD, 0) <> isnull(S.writeoff_amt_USD, 0) THEN CHAR(13) + CHAR(10) + 'writeoff_amt_USD:' + convert(VARCHAR, isnull
								(T.writeoff_amt_USD, 0), 1) + ' -> ' + convert(VARCHAR, isnull(S.writeoff_amt_USD, 0), 1) ELSE '' END + CASE WHEN isnull(T.writeoff_amt, 0) <> isnull(S.writeoff_amt, 0) THEN CHAR(13) + CHAR(10) + 'writeoff_amt:' + convert(VARCHAR, isnull(T.writeoff_amt, 0), 1) + ' -> ' + convert(VARCHAR, isnull(S.writeoff_amt, 0), 1) ELSE '' END + CASE WHEN isnull(T.ceded_writeoff_amt_USD, 0) <> isnull(S.ceded_writeoff_amt_USD, 0) THEN CHAR(13) + CHAR(10) + 'writeoff_amt_USD:' + convert(VARCHAR, isnull(T.ceded_writeoff_amt_USD, 0), 1) + ' -> ' + convert(VARCHAR, isnull(S.ceded_writeoff_amt_USD, 0), 1) ELSE '' END + CASE WHEN isnull(T.ceded_writeoff_amt, 0) <> isnull(S.ceded_writeoff_amt, 0) THEN CHAR(13) + CHAR(10) + 'writeoff_amt:' + convert(VARCHAR, isnull(T.ceded_writeoff_amt, 0), 1) + ' -> ' + convert(VARCHAR, isnull(S.ceded_writeoff_amt, 0), 1) ELSE '' END + CASE WHEN isnull(T.xch_rt, 0) <> isnull(S.xch_rt, 0) THEN CHAR(13) + CHAR(10) + 'xch_rt:' + CONVERT(VARCHAR(50), isnull(T.xch_rt, 0) * 100) + ' %' + ' -> ' + CONVERT(VARCHAR(50), isnull(S.xch_rt, 0) * 100) + ' %' ELSE '' END + CASE WHEN isnull(T.
							Spot_Rate, 0) <> isnull(S.Spot_Rate, 0) THEN CHAR(13) + CHAR(10) + 'Spot_Rate:' + CONVERT(VARCHAR(50), isnull(T.Spot_Rate, 0) * 100) + ' %' + ' -> ' + CONVERT(VARCHAR(50), isnull(S.Spot_Rate, 0) * 100) + ' %' ELSE '' END + CASE WHEN isnull(T.T2_code, '') <> isnull(S.T2_code, '') THEN CHAR(13) + CHAR(10) + 'T2_code:' + isnull(T.T2_code, '') + ' -> ' + isnull(S.T2_code, '') ELSE '' END + CASE WHEN isnull(T.T8_CODE, '') <> isnull(S.T8_CODE, '') THEN CHAR(13) + CHAR(10) + 'T8_CODE:' + isnull(T.T8_CODE, '') + ' -> ' + isnull(S.T8_CODE, '') ELSE '' END + CASE WHEN isnull(T.T9_CODE, '') <> isnull(S.T9_CODE, '') THEN CHAR(13) + CHAR(10) + 'T9_CODE:' + isnull(T.T9_CODE, '') + ' -> ' + isnull(S.T9_CODE, '') ELSE '' END + CASE WHEN isnull(T.[MBU], '') <> isnull(S.[MBU], '') THEN CHAR(13) + CHAR(10) + 'MBU:' + isnull(T.[MBU], '') + ' -> ' + isnull(S.[MBU], '') ELSE '' END + CASE WHEN isnull(T.[L01], '') <> isnull(S.[L01], '') THEN CHAR(13) + CHAR(10) + 'L01:' + isnull(T.[L01], '') + ' -> ' + isnull(S.[L01], '') ELSE '' END + CASE WHEN isnull(T.[L02], '') <> isnull(S.[L02], '') THEN CHAR(13) + CHAR(10) + 'L02:' + isnull(T.[L02], '') + ' -> ' 
							+ isnull(S.[L02], '') ELSE '' END + CASE WHEN isnull(T.[L03], '') <> isnull(S.[L03], '') THEN CHAR(13) + CHAR(10) + 'L03:' + isnull(T.[L03], '') + ' -> ' + isnull(S.[L03], '') ELSE '' END + CASE WHEN isnull(T.[L06], '') <> isnull(S.[L06], '') THEN CHAR(13) + CHAR(10) + 'L06:' + isnull(T.[L06], '') + ' -> ' + isnull(S.[L06], '') ELSE '' END + CASE WHEN isnull(T.[L07], '') <> isnull(S.[L07], '') THEN CHAR(13) + CHAR(10) + 'L07:' + isnull(T.[L07], '') + ' -> ' + isnull(S.[L07], '') ELSE '' END + CASE WHEN isnull(T.[L10], '') <> isnull(S.[L10], '') THEN CHAR(13) + CHAR(10) + 'L10:' + isnull(T.[L10], '') + ' -> ' + isnull(S.[L10], '') ELSE '' END + CASE WHEN isnull(T.[GD1], '') <> isnull(S.[GD1], '') THEN CHAR(13) + CHAR(10) + 'GD1:' + isnull(T.[GD1], '') + ' -> ' + isnull(S.[GD1], '') ELSE '' END + CASE WHEN isnull(T.[RPTCURR1_CD], '') <> isnull(S.[RPTCURR1_CD], '') THEN CHAR(13) + CHAR(10) + 'RPTCURR1_CD:' + isnull(T.[RPTCURR1_CD], '') + ' -> ' + isnull(S.[RPTCURR1_CD], '') ELSE '' END + CASE WHEN isnull(T.[RPTCURR2_CD], '') <> isnull(S.[RPTCURR2_CD], '') THEN CHAR(13) + CHAR(10) + 'RPTCURR2_CD:' + isnull(T.[RPTCURR2_CD], '') + ' -> ' + isnull(S.[RPTCURR2_CD], '') ELSE '' END + CASE WHEN isnull(CAST(T.RPTCURR1 AS NUMERIC(9, 6)), 0) <> isnull(CAST(S.RPTCURR1 AS NUMERIC(9, 6)), 
							0) THEN CHAR(13) + CHAR(10) + 'RPTCURR1:' + convert(VARCHAR, isnull(T.RPTCURR1, 0), 1) + ' -> ' + convert(VARCHAR, isnull(S.RPTCURR1, 0), 1) ELSE '' END + CASE WHEN isnull(CAST(T.RPTCURR2 AS NUMERIC(9, 6)), 0) <> isnull(CAST(S.RPTCURR2 AS NUMERIC(9, 6)), 0) THEN CHAR(13) + CHAR(10) + 'RPTCURR2:' + convert(VARCHAR, isnull(T.RPTCURR2, 0), 1) + ' -> ' + convert(VARCHAR, isnull(S.RPTCURR2, 0), 1) ELSE '' END
	WHEN NOT MATCHED BY SOURCE
		AND T.applied_period >= @CURRENT_REG_DATE
		THEN
			DELETE
	WHEN NOT MATCHED BY SOURCE
		AND T.applied_period < @CURRENT_REG_DATE
		THEN
			UPDATE
			SET T.[MATCH_SOURCE_FLAG] = 0,
				T.[Unmatched_Fields] = 'Row no longer exists in source'
	WHEN NOT MATCHED BY TARGET
		THEN
			INSERT (
				[applied_period],
				[anal_t0],
				[rpt_ofc_nm],
				[curr_cd],
				[K1CURRENCY_CODE],
				[contract_NBR],
				[writeoff_amt_USD],
				[writeoff_amt],
				[ceded_writeoff_amt_USD],
				[ceded_writeoff_amt],
				[xch_rt],
				[Spot_Rate],
				[TIRS_SOURCE],
				[T2_code],
				[T8_CODE],
				[T9_CODE],
				[MBU],
				[L01],
				[L02],
				[L03],
				[L06],
				[L07],
				[L10],
				[GD1],
				[RPTCURR1_CD],
				[RPTCURR2_CD],
				RPTCURR1,
				RPTCURR2,
				[Source],
				[business_key],
				[MATCH_SOURCE_FLAG],
				[AdjustmentType],
				[Unmatched_Fields]
				)
			VALUES (
				S.[applied_period],
				S.[anal_t0],
				S.[rpt_ofc_nm],
				S.[curr_cd],
				S.[K1CURRENCY_CODE],
				S.[contract_NBR],
				S.[writeoff_amt_USD],
				S.[writeoff_amt],
				S.[ceded_writeoff_amt_USD],
				S.[ceded_writeoff_amt],
				S.[xch_rt],
				S.[Spot_Rate],
				S.[TIRS_SOURCE],
				S.[T2_code],
				S.[T8_CODE],
				S.[T9_CODE],
				S.[MBU],
				S.[L01],
				S.[L02],
				S.[L03],
				S.[L06],
				S.[L07],
				S.[L10],
				S.[GD1],
				S.[RPTCURR1_CD],
				S.[RPTCURR2_CD],
				S.RPTCURR1,
				S.RPTCURR2,
				'TIRS',
				S.recon_key,
				CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN 1 ELSE 0 END,
				'N/A',
				CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN '' ELSE 'Row was added for Reg Date that is not current: ' + CONVERT(VARCHAR(10), @CURRENT_REG_DATE, 111) END
				);

	DROP TABLE #WRT_LOAD;
	DROP TABLE #accounting_periods;
	DROP TABLE #TIRS_ACCONTING_PERIOD_T2_Code;

	-- Patch to get L10 for WriteOffs from RSU area to fill blanks
	UPDATE	W
		SET L10=ISNULL(RSU.L10,'ZZZ')
	FROM
		edw_preprod.dbo.RS_TIRS_WRITEOFF W
		JOIN EDW_PREPROD.dbo.RS_TIRS_UNDERWRITING rsu ON w.CONTRACT_NBR=rsu.CONTRACT_NBR AND w.l03=rsu.l03
	WHERE w.mbu='EUC'
		AND w.applied_period >= @CURRENT_REG_DATE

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
		ROLLBACK TRANSACTION;
	END

	SET @vdt_process_end_datetime = CURRENT_TIMESTAMP
	SET @vs_user_message = 'Error: Loading destination_table_name between ' + CAST(@vn_last_processed_event_id + 1 AS VARCHAR) + ' and ' + CAST(@vn_max_event_id AS VARCHAR) + '.'

	/*Update etl_controller:*/
	EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
		@pn_rows_processed = @vn_rows_processed,
		@pdt_process_start_datetime = @vdt_process_start_datetime,
		@pdt_data_datetime = @vdt_data_datetime,
		@pdt_process_end_datetime = @vdt_process_end_datetime,
		@pn_error_number = @vn_error,
		@ps_comment = @vs_user_message,
		@pn_max_processed_event_id = @vn_max_event_id

	/*Log error in error_log table */
	EXEC etl.dbo.insert_error_log @process_name = @vs_process_name,
		@object_name = @vs_object_name,
		@user_message = @vs_user_message,
		@status = 0,
		@remedy = 'Contact EDW team'

	/*Raise error to SQL Agent*/
	SET @vs_user_message = ERROR_MESSAGE();
	SET @vn_error_severity = ERROR_SEVERITY();
	SET @vn_error_state = ERROR_STATE();

	RAISERROR (
			@vs_user_message,
			@vn_error_severity,
			@vn_error_state
			)
END CATCH
