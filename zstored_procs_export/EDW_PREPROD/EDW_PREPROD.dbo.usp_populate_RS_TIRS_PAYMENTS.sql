-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_populate_RS_TIRS_PAYMENTS


CREATE PROCEDURE [dbo].[usp_populate_RS_TIRS_PAYMENTS]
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
	**		2019-03-08	Max Hill		Add Ceded measures
	**		2022-03-14	Pavan Modem		Update For Ceded 
	**
	******************************************************************************/
SET NOCOUNT ON

--SET ANSI_WARNINGS OFF 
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

	SELECT *
	INTO #XSA
	FROM OPENQUERY(TIRS, 'select * FROM xrf_sun_accounts')

	CREATE CLUSTERED INDEX PIndex ON #XSA (
		cash_bank_key,
		[rpt_ofc_cd]
		)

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
		SELECT H.contract_NBR,
			T2_code,
			[T8_CODE],
			[T9_CODE],
			H.RPT_OFF_NAME,
			IM.InsurerCode,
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
		LEFT JOIN EDW_Staging..TIRS_InsurerCodeMapping IM ON H.RPT_OFF_NAME = IM.rpt_ofc_nm
		) a
	WHERE r = 1

/* Ceded Contract update for L03*/

 
SELECT distinct CONTRACT_NBR,CEDED_CONTRACT_NBR 
into  #CededTreaties
FROM dbo.RS_TIRS_UNDERWRITING ---WHERE CEDED_CONTRACT_NBR IN ('150572014')
where CEDED_CONTRACT_NBR  is not null 


select distinct   a.Contract_NBR,CEDED_CONTRACT_NBR, L03 into #L3Code from  edw_preprod.dbo.T_Code_history  a
inner join  #CededTreaties b on a.Contract_NBR = b.CONTRACT_NBR




/* End Ceded Contract update*/

	CREATE CLUSTERED INDEX PIndex ON #TIRS_ACCONTING_PERIOD_T2_Code (
		contract_NBR,
		reg_Date
		)

	SELECT CR.RD_FLG,
		coalesce(XSA.[account_number] collate Latin1_General_CI_AI, CASE WHEN ISNUMERIC(right(CV.desc_txt, 5)) = 1 THEN right(CV.desc_txt, 5) ELSE NULL END collate Latin1_General_CI_AI, TPAM.account_number) AS [account_number],
		H.recon_key,
		isnull(nullif(nullif(cast(CRC.settl_equiv AS DECIMAL(18, 2)), 0) / nullif(CRC.total, 0), 1), xt.xch_rt) AS settle_rate
		--,CRC.curr_cd  COLLATE Latin1_General_CI_AI as curr_cd
		,
		R.K1CURRENCY_CODE COLLATE Latin1_General_CI_AI AS Orig_Currency_Code,
		R2.K1CURRENCY_CODE COLLATE Latin1_General_CI_AI AS Bank_Currency_Code,
		pymt_type_cd COLLATE Latin1_General_CI_AI AS pymt_type_cd,
		und_yr COLLATE Latin1_General_CI_AI AS und_yr
		--,TI.insurercode
		,
		COALESCE(P.InsurerCode COLLATE Latin1_General_CI_AI, TI.insurercode COLLATE Latin1_General_CI_AI) insurercode
		--,RO.rpt_ofc_nm COLLATE Latin1_General_CI_AI as rpt_ofc_nm
		,
		COALESCE(P.RPT_OFF_NAME COLLATE Latin1_General_CI_AI, ro.rpt_ofc_nm COLLATE Latin1_General_CI_AI) AS rpt_ofc_nm,
		CASE CR.assumed_ceded_flg WHEN 'A' THEN (applied_amt + writeoff_amt) * (CASE CR.RD_FLG WHEN 'D' THEN - 1 ELSE 1 END) ELSE 0 END AS orig_applied_amt,
		CASE CR.assumed_ceded_flg WHEN 'A' THEN (applied_amt + writeoff_amt) * CASE WHEN CR.settl_curr_cd = CRC.curr_cd THEN 1 WHEN CRC.total = 0 THEN xt.xch_rt ELSE ISNULL(nullif(cast(CRC.settl_equiv AS DECIMAL(18, 2)), 0) / nullif(CRC.total, 0), 1) END -- convert to settl_curr
					* (CASE WHEN CR.RD_FLG = 'D' THEN - 1 ELSE 1 END)
					-- if the bank rate and the settlement rate differ then 
					* (CASE WHEN cv2.desc_txt <> CR.settl_curr_cd THEN xt_settl.xch_rt ELSE 1 END) -- convert to USD  
					/ (CASE WHEN cv2.desc_txt <> CR.settl_curr_cd THEN xt_bank_currency.xch_rt ELSE 1 END) -- Convert back to Bank Currency 
			ELSE 0 END AS bank_applied_amt,
		CASE CR.assumed_ceded_flg WHEN 'A' THEN (applied_amt + writeoff_amt) * CASE WHEN CR.settl_curr_cd = CRC.curr_cd THEN 1 WHEN CRC.total = 0 THEN xt.xch_rt ELSE ISNULL(nullif(cast(CRC.settl_equiv AS DECIMAL(18, 2)), 0) / nullif(CRC.total, 0), 1) END -- convert to settl_curr
					* xt_settl.xch_rt -- multiply by settl_curr - > USD rate
					* (CASE WHEN CR.RD_FLG = 'D' THEN - 1 ELSE 1 END) ELSE 0 END AS applied_amt_USD,
		-----------------------ceded
		CASE CR.assumed_ceded_flg WHEN 'C' THEN (applied_amt + writeoff_amt) * (CASE CR.RD_FLG WHEN 'D' THEN - 1 ELSE 1 END) ELSE 0 END AS ceded_orig_applied_amt,
		CASE CR.assumed_ceded_flg WHEN 'C' THEN (applied_amt + writeoff_amt) * CASE WHEN CR.settl_curr_cd = CRC.curr_cd THEN 1 WHEN CRC.total = 0 THEN xt.xch_rt ELSE ISNULL(nullif(cast(CRC.settl_equiv AS DECIMAL(18, 2)), 0) / nullif(CRC.total, 0), 1) END -- convert to settl_curr
					* (CASE WHEN CR.RD_FLG = 'D' THEN - 1 ELSE 1 END)
					-- if the bank rate and the settlement rate differ then 
					* (CASE WHEN cv2.desc_txt <> CR.settl_curr_cd THEN xt_settl.xch_rt ELSE 1 END) -- convert to USD  
					/ (CASE WHEN cv2.desc_txt <> CR.settl_curr_cd THEN xt_bank_currency.xch_rt ELSE 1 END) -- Convert back to Bank Currency 
			ELSE 0 END AS ceded_bank_applied_amt,
		CASE CR.assumed_ceded_flg WHEN 'C' THEN (applied_amt + writeoff_amt) * CASE WHEN CR.settl_curr_cd = CRC.curr_cd THEN 1 WHEN CRC.total = 0 THEN xt.xch_rt ELSE ISNULL(nullif(cast(CRC.settl_equiv AS DECIMAL(18, 2)), 0) / nullif(CRC.total, 0), 1) END -- convert to settl_curr
					* xt_settl.xch_rt -- multiply by settl_curr - > USD rate
					* (CASE WHEN CR.RD_FLG = 'D' THEN - 1 ELSE 1 END) ELSE 0 END AS ceded_applied_amt_USD,
		----------------------
		CR.reg_dt AS reg_date,
		RTRIM(LTRIM(CAST(trty_no AS CHAR(5)) + cast(und_yr AS CHAR(4)))) COLLATE Latin1_General_CI_AI AS contract_NBR,
		CV.desc_txt COLLATE Latin1_General_CI_AI AS desc_txt,
		COALESCE(P.[MBU], L.MBU) AS MBU,
		COALESCE(P.[L01], L.L1) AS L01,
		COALESCE(P.[L02], Lmap.l02) AS L02,
		CASE WHEN RO.rpt_ofc_nm IN ('NY Treaty', 'NY Fac')
				AND P.L03 IS NULL THEN 'RCS0101' WHEN RO.rpt_ofc_nm NOT IN ('NY Treaty', 'NY Fac')
				AND P.L03 IS NULL THEN 'RCS0103' ELSE P.L03 END AS L03,
		COALESCE(P.[L06], L.l6) AS L06,
		P.[L07],
		CASE WHEN RO.rpt_ofc_nm IN ('Miami', 'NY Treaty', 'NY Fac')
				AND P.l10 IS NULL THEN '310' WHEN RO.rpt_ofc_nm IN ('lloyds', 'Lloyds China')
				AND P.l10 IS NULL THEN CAST(YEAR(CR.reg_dt) AS CHAR(4)) ELSE P.L10 END AS [L10],
		COALESCE([GD1], 'TIRS') AS [GD1],
		COALESCE(P.[RPTCURR1_CD], L.RPT_CURR_CODE_1) [RPTCURR1_CD],
		COALESCE(P.[RPTCURR2_CD], L.RPT_CURR_CODE_2) [RPTCURR2_CD],
		RPTCURR1 = CAST(IIF(R.K1CURRENCY_CODE = 'USD', 1, ROrig.exchangeRate) * (1 / NULLIF(RT1.exchangeRate, 0)) AS FLOAT),
		RPTCURR2 = CAST(IIF(R.K1CURRENCY_CODE = 'USD', 1, ROrig.exchangeRate) * (1 / NULLIF(RT2.exchangeRate, 0)) AS FLOAT),
		Bank_RPTCURR1 = CAST(IIF(R2.K1CURRENCY_CODE = 'USD', 1, Bank_Rorig.exchangeRate) * (1 / NULLIF(Bank_RT1.exchangeRate, 0)) AS FLOAT),
		Bank_RPTCURR2 = CAST(IIF(R2.K1CURRENCY_CODE = 'USD', 1, Bank_Rorig.exchangeRate) * (1 / NULLIF(Bank_RT2.exchangeRate, 0)) AS FLOAT)
	INTO #PMTS_LOAD
	FROM SRC_TIRS_DB.dbo.cash_recon H
	LEFT JOIN SRC_TIRS_DB.[dbo].[cash_rd] CR ON H.cash_rd_key = CR.cash_rd_key
	LEFT JOIN SRC_TIRS_DB.[dbo].[cash_rd_curr] CRC ON H.cash_rd_key = CRC.cash_rd_key AND H.cash_curr_key=CRC.cash_curr_key
	LEFT JOIN SRC_TIRS_DB.[dbo].[xrf_code_values] CV ON CV.values_key = CR.cash_bank_key
		AND CV.table_key = '20'
	LEFT JOIN SRC_TIRS_DB.[dbo].[xrf_code_values] CV2 ON CV2.values_key = CR.cash_bank_key
		AND CV2.table_key = '46'
	LEFT JOIN [SRC_TIRS_DB].[dbo].[xrf_rpt_ofc] RO ON CR.rpt_ofc_cd = RO.rpt_ofc_cd
	LEFT JOIN SRC_TIRS_DB.dbo.xrf_curr_cds AS xt ON CRC.curr_cd = xt.curr_cd
		AND CR.reg_dt = xt.xch_rt_dt
	LEFT JOIN SRC_TIRS_DB.dbo.xrf_curr_cds AS xt_settl ON CR.settl_curr_cd = xt_settl.curr_cd
		AND CR.reg_dt = xt_settl.xch_rt_dt
	LEFT JOIN SRC_TIRS_DB.dbo.xrf_curr_cds AS xt_bank_currency ON CV2.desc_txt = xt_bank_currency.curr_cd
		AND CR.reg_dt = xt_bank_currency.xch_rt_dt
	LEFT JOIN (
		SELECT DISTINCT TIRS_CURRENCY_CODE,
			K1CURRENCY_CODE
		FROM EDW_PREPROD.dbo.EDW_TIRS_ROE
		) R ON CRC.curr_cd collate database_default = R.TIRS_CURRENCY_CODE
	--LEFT JOIN (SELECT distinct TIRS_CURRENCY_CODE, K1CURRENCY_CODE FROM EDW_PREPROD.dbo.EDW_TIRS_ROE) R on CR.settl_curr_cd collate database_default=R.TIRS_CURRENCY_CODE
	LEFT JOIN (
		SELECT DISTINCT TIRS_CURRENCY_CODE,
			K1CURRENCY_CODE
		FROM EDW_PREPROD.dbo.EDW_TIRS_ROE
		) R2 ON CV2.desc_txt collate database_default = R2.TIRS_CURRENCY_CODE
	--LEFT JOIN  [SRC_TIRS_DB].[dbo].[xrf_sun_accounts] XSA on XSA.[account_desc] =CV.desc_txt and XSA.[rpt_ofc_cd]= CR.rpt_ofc_cd
	--LEFT JOIN OPENQUERY(TIRS, 'select * FROM xrf_sun_accounts')  XSA ON XSA.cash_bank_key=CR.cash_bank_key AND XSA.[rpt_ofc_cd]= CR.rpt_ofc_cd
	LEFT JOIN #XSA XSA ON XSA.cash_bank_key = CR.cash_bank_key
		AND XSA.[rpt_ofc_cd] = CR.rpt_ofc_cd
	LEFT JOIN EDW_STAGING.dbo.TIRS_InsurerCodeMapping TI ON TI.rpt_ofc_nm = RO.rpt_ofc_nm collate database_default
	LEFT JOIN EDW_STAGING..[TIRS_PaymentAccountNumberMapping] TPAM ON TPAM.desc_txt = CV.desc_txt COLLATE Latin1_General_CI_AI
		AND TPAM.rpt_ofc_nm = RO.rpt_ofc_nm COLLATE Latin1_General_CI_AI
	LEFT JOIN #TIRS_ACCONTING_PERIOD_T2_Code P ON RTRIM(LTRIM(CAST(trty_no AS CHAR(5)) + cast(und_yr AS CHAR(4)))) COLLATE Latin1_General_CI_AI = P.Contract_NBR COLLATE Latin1_General_CI_AI
		AND CR.reg_dt = P.reg_date
	LEFT JOIN DM_DataStandard.TIRS.LegalEntity L ON L.rpt_ofc_nm COLLATE DATABASE_DEFAULT = RO.rpt_ofc_nm COLLATE DATABASE_DEFAULT
	OUTER APPLY (
		SELECT TOP 1 *
		FROM DM_DataStandard.TIRS.l02_L03_mapping LMAP
		WHERE 1 = 1
			AND ISNULL(NULLIF(CAST(LMAP.rpt_ofc_nm AS VARCHAR(100)), '%'), ISNULL(RO.rpt_ofc_nm, '')) = ISNULL(RO.rpt_ofc_nm COLLATE DATABASE_DEFAULT, '')
			AND ISNULL(NULLIF(CAST(LMAP.DIV_NAME AS VARCHAR(100)), '%'), ISNULL('n/a', '')) = ISNULL('n/a', '')
			AND ISNULL(NULLIF(CAST(LMAP.DEPT_NAME AS VARCHAR(100)), '%'), ISNULL('n/a', '')) = ISNULL('n/a', '')
			AND ISNULL(NULLIF(CAST(LMAP.SUB_DEPT_NAME AS VARCHAR(100)), '%'), ISNULL('n/a', '')) = ISNULL('n/a', '')
			AND ISNULL(NULLIF(CAST(LMAP.YearOfAccount AS VARCHAR(100)), '%'), ISNULL(h.und_yr, lmap.YearOfAccount)) = ISNULL(h.und_yr COLLATE DATABASE_DEFAULT, lmap.YearOfAccount)
			AND ISNULL(NULLIF(CAST(LMAP.t9 AS VARCHAR(100)), '%'), ISNULL('n/a', '')) = ISNULL('n/a', '')
			AND ISNULL(NULLIF(CAST(LMAP.PolicySource AS VARCHAR(100)), '%'), 'TIRS') = 'TIRS'
		ORDER BY Priority_Key DESC
		) LMAP
	OUTER APPLY (
		SELECT TOP 1 *
		FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES Rorig
		WHERE Rorig.ISOCode COLLATE DATABASE_DEFAULT = R.K1CURRENCY_CODE
			AND Rorig.JoinMonth = FORMAT(CR.reg_dt, 'yyyy/MM', 'en-US')
		) Rorig
	OUTER APPLY (
		SELECT TOP 1 *
		FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT1
		WHERE RT1.ISOCode COLLATE DATABASE_DEFAULT = COALESCE(P.[RPTCURR1_CD], L.RPT_CURR_CODE_1)
			AND RT1.JoinMonth = FORMAT(CR.reg_dt, 'yyyy/MM', 'en-US')
		) RT1
	OUTER APPLY (
		SELECT TOP 1 *
		FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES RT2
		WHERE RT2.ISOCode COLLATE DATABASE_DEFAULT = COALESCE(P.[RPTCURR2_CD], L.RPT_CURR_CODE_2)
			AND RT2.JoinMonth = FORMAT(CR.reg_dt, 'yyyy/MM', 'en-US')
		) RT2
	OUTER APPLY (
		SELECT TOP 1 *
		FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES Bank_Rorig
		WHERE Bank_Rorig.ISOCode COLLATE DATABASE_DEFAULT = R2.K1CURRENCY_CODE
			AND Bank_Rorig.JoinMonth = FORMAT(CR.reg_dt, 'yyyy/MM', 'en-US')
		) Bank_Rorig
	OUTER APPLY (
		SELECT TOP 1 *
		FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES Bank_RT1
		WHERE Bank_RT1.ISOCode COLLATE DATABASE_DEFAULT = COALESCE(P.[RPTCURR1_CD], L.RPT_CURR_CODE_1)
			AND Bank_RT1.JoinMonth = FORMAT(CR.reg_dt, 'yyyy/MM', 'en-US')
		) Bank_RT1
	OUTER APPLY (
		SELECT TOP 1 *
		FROM EDW_PREPROD.dbo.LOOKUP_GENIUS_CURRENCYRATES Bank_RT2
		WHERE Bank_RT2.ISOCode COLLATE DATABASE_DEFAULT = COALESCE(P.[RPTCURR2_CD], L.RPT_CURR_CODE_2)
			AND Bank_RT2.JoinMonth = FORMAT(CR.reg_dt, 'yyyy/MM', 'en-US')
		) Bank_RT2
	WHERE 1 = 1
		AND h.applied_amt + writeoff_amt <> 0
		AND CR.cash_bank_key IS NOT NULL

	DECLARE @CURRENT_REG_DATE DATETIME;

	SELECT @CURRENT_REG_DATE = reg_date
	FROM #accounting_periods P
	WHERE DATEADD(dd, DATEDIFF(dd, 0, getdate()), 0) BETWEEN DATEADD(dd, DATEDIFF(dd, 0, Accounting_Start_Date), 0) + 1
			AND DATEADD(dd, DATEDIFF(dd, 0, Accounting_End_Date), 0) + 1

	--Reset fields to compare older Reg Dates
	UPDATE EDW_PREPROD.[dbo].[RS_TIRS_PAYMENTS]
	SET [MATCH_SOURCE_FLAG] = 1,
		[unmatched_fields] = ''

	MERGE EDW_PREPROD.[dbo].[RS_TIRS_PAYMENTS] AS T
	USING #PMTS_LOAD AS S
		ON (T.business_key = S.recon_key)
	WHEN MATCHED
		AND (
			isnull(T.account_number, '') <> isnull(S.account_number, '')
			OR isnull(T.settle_rate, 0) <> isnull(S.settle_rate, 0)
			OR isnull(T.Orig_Currency_Code, '') <> isnull(S.Orig_Currency_Code, '')
			OR isnull(T.Bank_Currency_Code, '') <> isnull(S.Bank_Currency_Code, '')
			OR isnull(T.pymt_type_cd, '') <> isnull(S.pymt_type_cd, '')
			OR isnull(T.und_yr, '') <> isnull(S.und_yr, '')
			OR isnull(T.insurercode, '') <> isnull(S.insurercode, '')
			OR isnull(T.rpt_ofc_nm, '') <> isnull(S.rpt_ofc_nm, '')
			OR CAST(ISNULL(T.orig_applied_amt, 0) AS MONEY) <> CAST(isnull(S.orig_applied_amt, 0) AS MONEY)
			OR CAST(isnull(T.bank_applied_amt, 0) AS MONEY) <> CAST(isnull(S.bank_applied_amt, 0) AS MONEY)
			OR CAST(isnull(T.applied_amt_USD, 0) AS MONEY) <> CAST(isnull(S.applied_amt_USD, 0) AS MONEY)
			OR CAST(ISNULL(T.ceded_orig_applied_amt, 0) AS MONEY) <> CAST(isnull(S.ceded_orig_applied_amt, 0) AS MONEY)
			OR CAST(isnull(T.ceded_bank_applied_amt, 0) AS MONEY) <> CAST(isnull(S.ceded_bank_applied_amt, 0) AS MONEY)
			OR CAST(isnull(T.ceded_applied_amt_USD, 0) AS MONEY) <> CAST(isnull(S.ceded_applied_amt_USD, 0) AS MONEY)
			OR isnull(T.reg_date, '') <> isnull(S.reg_date, '')
			OR isnull(T.contract_NBR, '') <> isnull(S.contract_NBR, '')
			OR isnull(T.desc_txt, '') <> isnull(S.desc_txt, '')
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
			OR isnull(CAST(T.Bank_RPTCURR1 AS NUMERIC(9, 6)), 0) <> isnull(CAST(S.Bank_RPTCURR1 AS NUMERIC(9, 6)), 0)
			OR isnull(CAST(T.Bank_RPTCURR2 AS NUMERIC(9, 6)), 0) <> isnull(CAST(S.Bank_RPTCURR2 AS NUMERIC(9, 6)), 0)
			)
		THEN
			UPDATE
			SET T.account_number = CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN S.account_number ELSE T.account_number END,
				T.settle_rate = CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN S.settle_rate ELSE T.settle_rate END,
				T.Orig_Currency_Code = CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN S.Orig_Currency_Code ELSE T.Orig_Currency_Code END,
				T.Bank_Currency_Code = CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN S.Bank_Currency_Code ELSE T.Bank_Currency_Code END,
				T.pymt_type_cd = CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN S.pymt_type_cd ELSE T.pymt_type_cd END,
				T.und_yr = CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN S.und_yr ELSE T.und_yr END,
				T.insurercode = CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN S.insurercode ELSE T.insurercode END,
				T.rpt_ofc_nm = CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN S.rpt_ofc_nm ELSE T.rpt_ofc_nm END,
				T.orig_applied_amt = CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN S.orig_applied_amt ELSE T.orig_applied_amt END,
				T.bank_applied_amt = CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN S.bank_applied_amt ELSE T.bank_applied_amt END,
				T.applied_amt_USD = CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN S.applied_amt_USD ELSE T.applied_amt_USD END,
				T.ceded_orig_applied_amt = CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN S.ceded_orig_applied_amt ELSE T.ceded_orig_applied_amt END,
				T.ceded_bank_applied_amt = CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN S.ceded_bank_applied_amt ELSE T.ceded_bank_applied_amt END,
				T.ceded_applied_amt_USD = CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN S.ceded_applied_amt_USD ELSE T.ceded_applied_amt_USD END,
				T.reg_date = CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN S.reg_date ELSE T.reg_date END,
				T.contract_NBR = CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN S.contract_NBR ELSE T.contract_NBR END,
				T.desc_txt = CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN S.desc_txt ELSE T.desc_txt END,
				T.[MBU] = CASE WHEN S.reg_Date = @CURRENT_REG_DATE THEN S.[MBU] ELSE T.[MBU] END,
				T.[L01] = CASE WHEN S.reg_Date = @CURRENT_REG_DATE THEN S.[L01] ELSE T.[L01] END,
				T.[L02] = CASE WHEN S.reg_Date = @CURRENT_REG_DATE THEN S.[L02] ELSE T.[L02] END,
				T.[L03] = CASE WHEN S.reg_Date = @CURRENT_REG_DATE THEN S.[L03] ELSE T.[L03] END,
				T.[L06] = CASE WHEN S.reg_Date = @CURRENT_REG_DATE THEN S.[L06] ELSE T.[L06] END,
				T.[L07] = CASE WHEN S.reg_Date = @CURRENT_REG_DATE THEN S.[L07] ELSE T.[L07] END,
				T.[L10] = CASE WHEN S.reg_Date = @CURRENT_REG_DATE THEN S.[L10] ELSE T.[L10] END,
				T.[GD1] = CASE WHEN S.reg_Date = @CURRENT_REG_DATE THEN S.[GD1] ELSE T.[GD1] END,
				T.[RPTCURR1_CD] = CASE WHEN S.reg_Date = @CURRENT_REG_DATE THEN S.[RPTCURR1_CD] ELSE T.[RPTCURR1_CD] END,
				T.[RPTCURR2_CD] = CASE WHEN S.reg_Date = @CURRENT_REG_DATE THEN S.[RPTCURR2_CD] ELSE T.[RPTCURR2_CD] END,
				T.RPTCURR1 = CASE WHEN S.reg_Date = @CURRENT_REG_DATE THEN S.RPTCURR1 ELSE T.RPTCURR1 END,
				T.RPTCURR2 = CASE WHEN S.reg_Date = @CURRENT_REG_DATE THEN S.RPTCURR2 ELSE T.RPTCURR2 END,
				T.Bank_RPTCURR1 = CASE WHEN S.reg_Date = @CURRENT_REG_DATE THEN S.Bank_RPTCURR1 ELSE T.Bank_RPTCURR1 END,
				T.Bank_RPTCURR2 = CASE WHEN S.reg_Date = @CURRENT_REG_DATE THEN S.Bank_RPTCURR2 ELSE T.Bank_RPTCURR2 END,
				T.[MATCH_SOURCE_FLAG] = CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN 1 ELSE 0 END
				---  Store all the values that changed and had reg dates in prior months.  These should be reviewed and the row should be deleted in the the case that the update is approved.	
				,
				T.[Unmatched_Fields] = CASE WHEN isnull(T.account_number, '') <> isnull(S.account_number, '') THEN 'account_number:' + isnull(T.account_number, '') + ' -> ' + isnull(S.account_number, '') ELSE '' END + CASE WHEN isnull(T.settle_rate, '') <> isnull(S.settle_rate, '') THEN CHAR(13) + CHAR(10) + 'settle_rate:' + CONVERT(VARCHAR(50), isnull(T.settle_rate, 0) * 100) + ' %' + ' -> ' + CONVERT(VARCHAR(50), isnull(S.settle_rate, 0) * 100) + ' %' ELSE '' END + CASE WHEN isnull(T.Orig_Currency_Code, '') <> isnull(S.Orig_Currency_Code, '') THEN CHAR(13) + CHAR(10) + 'Orig_Currency_Code:' + isnull(T.Orig_Currency_Code, '') + ' -> ' + isnull(S.Orig_Currency_Code, '') ELSE '' END + CASE WHEN isnull(T.Bank_Currency_Code, '') <> isnull(S.Bank_Currency_Code, '') THEN CHAR(13) + CHAR(10) + 'Bank_Currency_Code:' + isnull(T.Bank_Currency_Code, '') + ' -> ' + isnull(S.Bank_Currency_Code, '') ELSE '' END + CASE WHEN isnull(T.pymt_type_cd, '') <> isnull(S.pymt_type_cd, '') THEN CHAR(13) + CHAR(10) + 'pymt_type_cd:' + isnull(T.pymt_type_cd, '') + ' -> ' + isnull(S.pymt_type_cd, '') ELSE '' END + CASE WHEN isnull(T.und_yr, '') 
						<> isnull(S.und_yr, '') THEN CHAR(13) + CHAR(10) + 'und_yr:' + isnull(T.und_yr, '') + ' -> ' + isnull(S.und_yr, '') ELSE '' END + CASE WHEN isnull(T.insurercode, '') <> isnull(S.insurercode, '') THEN CHAR(13) + CHAR(10) + 'insurercode:' + isnull(T.insurercode, '') + ' -> ' + isnull(S.insurercode, '') ELSE '' END + CASE WHEN isnull(T.rpt_ofc_nm, '') <> isnull(S.rpt_ofc_nm, 0) THEN CHAR(13) + CHAR(10) + 'rpt_ofc_nm:' + isnull(T.rpt_ofc_nm, '') + ' -> ' + isnull(S.rpt_ofc_nm, '') ELSE '' END + CASE WHEN isnull(CAST(T.orig_applied_amt AS MONEY), 0) <> isnull(CAST(S.orig_applied_amt AS MONEY), 0) THEN CHAR(13) + CHAR(10) + 'orig_applied_amt:' + convert(VARCHAR, isnull(T.orig_applied_amt, 0), 1) + ' -> ' + convert(VARCHAR, isnull(S.orig_applied_amt, 0), 1) ELSE '' END + CASE WHEN isnull(CAST(T.bank_applied_amt AS MONEY), 0) <> isnull(CAST(S.bank_applied_amt AS MONEY), 0) THEN CHAR(13) + CHAR(10) + 'bank_applied_amt:' + convert(VARCHAR, isnull(T.bank_applied_amt, 0), 1) + ' -> ' + convert(VARCHAR, isnull(S.bank_applied_amt, 0), 1) ELSE '' END + CASE WHEN isnull(cast(T.applied_amt_USD AS MONEY), 0) <> isnull(
							CAST(S.applied_amt_USD AS MONEY), 0) THEN CHAR(13) + CHAR(10) + 'applied_amt_USD:' + convert(VARCHAR, isnull(T.applied_amt_USD, 0), 1) + ' -> ' + convert(VARCHAR, isnull(S.applied_amt_USD, 0), 1) ELSE '' END + CASE WHEN isnull(CAST(T.orig_applied_amt AS MONEY), 0) <> isnull(CAST(S.ceded_orig_applied_amt AS MONEY), 0) THEN CHAR(13) + CHAR(10) + 'ceded_orig_applied_amt:' + convert(VARCHAR, isnull(T.ceded_orig_applied_amt, 0), 1) + ' -> ' + convert(VARCHAR, isnull(S.ceded_orig_applied_amt, 0), 1) ELSE '' END + CASE WHEN isnull(CAST(T.bank_applied_amt AS MONEY), 0) <> isnull(CAST(S.ceded_bank_applied_amt AS MONEY), 0) THEN CHAR(13) + CHAR(10) + 'ceded_bank_applied_amt:' + convert(VARCHAR, isnull(T.ceded_bank_applied_amt, 0), 1) + ' -> ' + convert(VARCHAR, isnull(S.ceded_bank_applied_amt, 0), 1) ELSE '' END + CASE WHEN isnull(cast(T.applied_amt_USD AS MONEY), 0) <> isnull(CAST(S.ceded_applied_amt_USD AS MONEY), 0) THEN CHAR(13) + CHAR(10) + 'ceded_applied_amt_USD:' + convert(VARCHAR, isnull(T.ceded_applied_amt_USD, 0), 1) + ' -> ' + convert(VARCHAR, isnull(S.
									ceded_applied_amt_USD, 0), 1) ELSE '' END + CASE WHEN isnull(T.reg_date, '') <> isnull(S.reg_date, '') THEN CHAR(13) + CHAR(10) + 'reg_date:' + CONVERT(NVARCHAR(30), T.reg_date, 101) + ' -> ' + CONVERT(NVARCHAR(30), S.reg_date, 101) ELSE '' END + CASE WHEN isnull(T.contract_NBR, '') <> isnull(S.contract_NBR, '') THEN CHAR(13) + CHAR(10) + 'contract_NBR:' + isnull(T.contract_NBR, '') + ' -> ' + isnull(S.contract_NBR, '') ELSE '' END + CASE WHEN isnull(T.desc_txt, '') <> isnull(S.desc_txt, '') THEN CHAR(13) + CHAR(10) + 'desc_txt:' + isnull(T.desc_txt, '') + ' -> ' + isnull(S.desc_txt, '') ELSE '' END + CASE WHEN isnull(T.[MBU], '') <> isnull(S.[MBU], '') THEN CHAR(13) + CHAR(10) + 'MBU:' + isnull(T.[MBU], '') + ' -> ' + isnull(S.[MBU], '') ELSE '' END + CASE WHEN isnull(T.[L01], '') <> isnull(S.[L01], '') THEN CHAR(13) + CHAR(10) + 'L01:' + isnull(T.[L01], '') + ' -> ' + isnull(S.[L01], '') ELSE '' END + CASE WHEN isnull(T.[L02], '') <> isnull(S.[L02], '') THEN CHAR(13) + CHAR(10) + 'L02:' + isnull(T.[L02], '') + ' -> ' + isnull(S.[L02], '') ELSE '' END + CASE WHEN isnull(T.[L03], '') <> isnull(S.[L03], '') THEN 
							CHAR(13) + CHAR(10) + 'L03:' + isnull(T.[L03], '') + ' -> ' + isnull(S.[L03], '') ELSE '' END + CASE WHEN isnull(T.[L06], '') <> isnull(S.[L06], '') THEN CHAR(13) + CHAR(10) + 'L06:' + isnull(T.[L06], '') + ' -> ' + isnull(S.[L06], '') ELSE '' END + CASE WHEN isnull(T.[L07], '') <> isnull(S.[L07], '') THEN CHAR(13) + CHAR(10) + 'L07:' + isnull(T.[L07], '') + ' -> ' + isnull(S.[L07], '') ELSE '' END + CASE WHEN isnull(T.[L10], '') <> isnull(S.[L10], '') THEN CHAR(13) + CHAR(10) + 'L10:' + isnull(T.[L10], '') + ' -> ' + isnull(S.[L10], '') ELSE '' END + CASE WHEN isnull(T.[GD1], '') <> isnull(S.[GD1], '') THEN CHAR(13) + CHAR(10) + 'GD1:' + isnull(T.[GD1], '') + ' -> ' + isnull(S.[GD1], '') ELSE '' END + CASE WHEN isnull(T.[RPTCURR1_CD], '') <> isnull(S.[RPTCURR1_CD], '') THEN CHAR(13) + CHAR(10) + 'RPTCURR1_CD:' + isnull(T.[RPTCURR1_CD], '') + ' -> ' + isnull(S.[RPTCURR1_CD], '') ELSE '' END + CASE WHEN isnull(T.[RPTCURR2_CD], '') <> isnull(S.[RPTCURR2_CD], '') THEN CHAR(13) + CHAR(10) + 'RPTCURR2_CD:' + isnull(T.[RPTCURR2_CD], '') + ' -> ' + isnull(S.[RPTCURR2_CD], '') ELSE '' END + CASE WHEN isnull(CAST(T.RPTCURR1 AS NUMERIC(9, 6)), 0) <> isnull(CAST(S.RPTCURR1 AS NUMERIC(9, 6)), 0) THEN CHAR(13) + CHAR(10) + 'RPTCURR1:' + convert(VARCHAR, isnull(T.RPTCURR1, 0), 1) + 
							' -> ' + convert(VARCHAR, isnull(S.RPTCURR1, 0), 1) ELSE '' END + CASE WHEN isnull(CAST(T.RPTCURR2 AS NUMERIC(9, 6)), 0) <> isnull(CAST(S.RPTCURR2 AS NUMERIC(9, 6)), 0) THEN CHAR(13) + CHAR(10) + 'RPTCURR2:' + convert(VARCHAR, isnull(T.RPTCURR2, 0), 1) + ' -> ' + convert(VARCHAR, isnull(S.RPTCURR2, 0), 1) ELSE '' END + CASE WHEN isnull(CAST(T.Bank_RPTCURR1 AS NUMERIC(9, 6)), 0) <> isnull(CAST(S.Bank_RPTCURR1 AS NUMERIC(9, 6)), 0) THEN CHAR(13) + CHAR(10) + 'Bank_RPTCURR1:' + convert(VARCHAR, isnull(T.Bank_RPTCURR1, 0), 1) + ' -> ' + convert(VARCHAR, isnull(S.Bank_RPTCURR1, 0), 1) ELSE '' END + CASE WHEN isnull(CAST(T.Bank_RPTCURR2 AS NUMERIC(9, 6)), 0) <> isnull(CAST(S.Bank_RPTCURR2 AS NUMERIC(9, 6)), 0) THEN CHAR(13) + CHAR(10) + 'Bank_RPTCURR2:' + convert(VARCHAR, isnull(T.Bank_RPTCURR2, 0), 1) + ' -> ' + convert(VARCHAR, isnull(S.Bank_RPTCURR2, 0), 1) ELSE '' END
	WHEN NOT MATCHED BY SOURCE
		AND T.reg_date >= @CURRENT_REG_DATE
		THEN
			DELETE
	WHEN NOT MATCHED BY SOURCE
		AND T.reg_date < @CURRENT_REG_DATE
		THEN
			UPDATE
			SET T.[MATCH_SOURCE_FLAG] = 0,
				T.[Unmatched_Fields] = 'Row no longer exists in source'
	WHEN NOT MATCHED BY TARGET
		THEN
			INSERT (
				[contract_NBR],
				[account_number],
				[business_key],
				[settle_rate],
				Orig_Currency_Code,
				Bank_Currency_Code,
				[pymt_type_cd],
				[und_yr],
				[insurercode],
				[rpt_ofc_nm],
				[orig_applied_amt],
				[bank_applied_amt],
				[applied_amt_USD],
				[ceded_orig_applied_amt],
				[ceded_bank_applied_amt],
				[ceded_applied_amt_USD],
				[reg_date],
				[desc_txt],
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
				Bank_RPTCURR1,
				Bank_RPTCURR2,
				[Source],
				[MATCH_SOURCE_FLAG],
				[AdjustmentType],
				[Unmatched_Fields]
				)
			VALUES (
				S.[contract_NBR],
				S.[account_number],
				S.recon_key,
				S.[settle_rate],
				S.[Orig_Currency_Code],
				S.[Bank_Currency_Code],
				S.[pymt_type_cd],
				S.[und_yr],
				S.[insurercode],
				S.[rpt_ofc_nm],
				S.[orig_applied_amt],
				S.[bank_applied_amt],
				S.[applied_amt_USD],
				S.[ceded_orig_applied_amt],
				S.[ceded_bank_applied_amt],
				S.[ceded_applied_amt_USD],
				S.[reg_date],
				S.[desc_txt],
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
				S.Bank_RPTCURR1,
				Bank_RPTCURR2,
				'TIRS',
				CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN 1 ELSE 0 END,
				'N/A',
				CASE WHEN S.reg_date = @CURRENT_REG_DATE THEN '' ELSE 'Row was added for Reg Date that is not current: ' + CONVERT(VARCHAR(10), @CURRENT_REG_DATE, 111) END
				);


/* update L3code */

Update a 
Set a.L03 = b.L03
From
EDW_PREPROD.[dbo].[RS_TIRS_PAYMENTS] a 
inner join #L3Code b on 
a.contract_NBR = b.CEDED_CONTRACT_NBR

/*End update */

	DROP TABLE #XSA;

	DROP TABLE #PMTS_LOAD;

	DROP TABLE #accounting_periods;

	DROP TABLE #TIRS_ACCONTING_PERIOD_T2_Code

	/*Gather info for etl_controller*/
	SET @vn_rows_processed = ROWCOUNT_BIG()
	SET @vn_last_processed_event_id = SCOPE_IDENTITY()
	SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

	SELECT @vn_max_event_id = ISNULL(@vn_last_processed_event_id, @vn_max_event_id)

	SELECT @vdt_data_datetime = (
			SELECT sql_date
			FROM etl.dbo.DAY
			WHERE today = 1
			)

	/*Update etl_controller:*/
	EXEC etl.dbo.update_etl_controller @ps_process_name = @vs_process_name,
		@pn_rows_processed = @vn_rows_processed,
		@pdt_data_datetime = @vdt_data_datetime,
		@pdt_process_start_datetime = @vdt_process_start_datetime,
		@pdt_process_end_datetime = @vdt_process_end_datetime,
		@pn_error_number = @vn_error,
		@ps_comment = NULL,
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
