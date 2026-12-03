-- Database: EDW_PREPROD
-- Schema: dbo
-- Procedure: usp_populate_RS_TIRS_CURRENCY_REVAL


CREATE PROCEDURE dbo.usp_populate_RS_TIRS_CURRENCY_REVAL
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
	**		2019-03-08	Max Hill		Add Ceded Measures
        **              2022-07-07      Brent Dej       Prod Server Reference - Accommodate New Prod Server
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

	--if (  (SELECT ETL.dbo.get_day_key(GETDATE())) - (SELECT  ETL.dbo.get_last_processed_event_id('dbo.usp_populate_RS_TIRS_CURRENCY_REVAL')) > 6 )
	--BEGIN 
	--		SELECT 'HI'
	--END 
	SELECT *
	INTO #acct_doc
	FROM SRC_TIRS_DB.dbo.acct_doc

	CREATE CLUSTERED INDEX PIndex ON #acct_doc (
		doc_key,
		offset_doc_key
		);

	SELECT P2.accounting_period_date AS reg_date,
		ISNULL(P1.accounting_period_close_date + 1, '') Accounting_Start_Date,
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
		) a
	WHERE r = 1

	CREATE CLUSTERED INDEX PIndex ON #TIRS_ACCONTING_PERIOD_T2_Code (
		contract_NBR,
		reg_Date
		);

	WITH overpayment_credits
	AS (
		SELECT RTRIM(LTRIM(CAST(TM.trty_no AS CHAR(5)) + CAST(TM.und_yr AS CHAR(4)))) AS contract_NBR,
			und_yr AS YearofAccount,
			ct.trans_key,
			RO.rpt_ofc_nm,
			offset_trans_no,
			claim.clm_key,
			ct.touch_dt,
			TI.InsurerCode,
			reg_dt,
			ct.curr_cd,
			R.K1CURRENCY_CODE,
			ct.trans_cd,
			XTC.desc_txt,
			xt.xch_rt,
			CASE TM.assumed_ceded_flg WHEN 'A' THEN ct.indmnty_amt ELSE 0 END indmnty_amt,
			CASE TM.assumed_ceded_flg WHEN 'A' THEN ct.settl_amt ELSE 0 END settl_amt,
			CASE TM.assumed_ceded_flg WHEN 'A' THEN ct.indmnty_amt * xt.xch_rt ELSE 0 END AS USD,
			CASE TM.assumed_ceded_flg WHEN 'C' THEN ct.indmnty_amt ELSE 0 END ceded_indmnty_amt,
			CASE TM.assumed_ceded_flg WHEN 'C' THEN ct.settl_amt ELSE 0 END ceded_settl_amt,
			CASE TM.assumed_ceded_flg WHEN 'C' THEN ct.indmnty_amt * xt.xch_rt ELSE 0 END AS ceded_USD
		FROM src_tirs_db.dbo.claim
		INNER JOIN src_tirs_db.dbo.claim_trans ct ON ct.clm_key = claim.clm_key
		LEFT JOIN src_tirs_db.dbo.trty_master tm ON tm.trty_key = claim.trty_key
		LEFT JOIN (
			SELECT DISTINCT TIRS_CURRENCY_CODE,
				K1CURRENCY_CODE
			FROM EDW_PREPROD.dbo.EDW_TIRS_ROE
			) R ON ct.curr_cd COLLATE database_default = R.TIRS_CURRENCY_CODE
		LEFT JOIN SRC_TIRS_DB.dbo.xrf_trans_cds XTC ON ct.trans_cd = XTC.trans_Cd
		LEFT JOIN SRC_TIRS_DB.dbo.xrf_curr_cds AS xt ON ct.curr_cd = xt.curr_cd
			AND ct.reg_dt = xt.xch_rt_dt
		LEFT JOIN [SRC_TIRS_DB].[dbo].[xrf_rpt_ofc] RO ON TM.rpt_ofc_cd = RO.rpt_ofc_cd
		LEFT JOIN EDW_STAGING.dbo.TIRS_InsurerCodeMapping TI ON TI.rpt_ofc_nm = RO.rpt_ofc_nm COLLATE database_default
		WHERE 1 = 1
			-- and ct.trans_cd in ('4','7')
			--and tm.clm_rpt_flg='Y'
		),
	CASH_RECON
	AS (
		SELECT CRC.settl_equiv,
			CRC.total,
			TI.insurercode,
			H.recon_type_cd,
			h.touch_id,
			cr.pymt_no,
			CR.settl_curr_cd,
			CRC.curr_cd,
			R.K1CURRENCY_CODE,
			H.partner_period,
			AD.reg_dt AS Acct_Reg_Date,
			ct.reg_dt AS Claim_Reg_Date,
			ro.rpt_ofc_nm,
			H.applied_period,
			RTRIM(LTRIM(CAST(H.trty_no AS CHAR(5)) + CAST(H.und_yr AS CHAR(4)))) COLLATE Latin1_General_CI_AI AS contract_NBR,
			H.und_yr AS YearofAccount,
			xt.xch_rt,
			xt_settl.xch_rt settl_rate,
			/*NULLIF (*/ NULLIF(CAST(CRC.settl_equiv AS DECIMAL(18, 2)), 0) / NULLIF(CRC.total, 0) /*,1)*/ AS Spot_Rate,
			/*NULLIF (*/ NULLIF(CAST(CRC2.settl_equiv AS DECIMAL(18, 2)), 0) / NULLIF(CRC2.total, 0) /*,1)*/ AS Spot_Rate2
			--,NULLIF ( NULLIF(CAST(CRC.settl_equiv  as decimal(18,2) ),0)/   NULLIF(CRC.total,0) ,1)  as Spot_Rate
			--,NULLIF ( NULLIF(CAST(CRC2.settl_equiv  as decimal(18,2) ),0)/  NULLIF(CRC2.total,0),1) as Spot_Rate2
			,
			ReconAcctDate.xch_rt AS acctrate,
			ReconClaimDate.xch_rt AS claimrate,
			H.partner_key,
			CR2.settl_curr_cd AS settl_curr_cd2,
			CRC2.curr_cd AS curr_cd2,
			h2.recon_type_cd AS recon_type_cd2,
			xt2.xch_rt AS xch_rt2,
			xt_settl2.xch_rt settl_rate2,
			H.recon_key,
			h2.recon_key AS recon_key2,
			CASE CR.assumed_ceded_flg WHEN 'A' THEN CASE WHEN CR.RD_FLG = 'D' THEN - 1 ELSE 1 END * H.applied_amt ELSE 0 END AS applied_amt,
			CASE CR.assumed_ceded_flg WHEN 'C' THEN CASE WHEN CR.RD_FLG = 'D' THEN - 1 ELSE 1 END * H.applied_amt ELSE 0 END AS ceded_applied_amt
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
			) R ON CRC.curr_cd COLLATE database_default = R.TIRS_CURRENCY_CODE
		LEFT JOIN SRC_TIRS_DB.dbo.acct_doc ad ON H.recon_key = AD.recon_key
		LEFT JOIN SRC_TIRS_DB.dbo.xrf_curr_cds AS ReconAcctDate ON ad.curr_cd = ReconAcctDate.curr_cd
			AND ad.reg_dt = ReconAcctDate.xch_rt_dt
		LEFT JOIN SRC_TIRS_DB.dbo.claim_TRANS CT ON ct.recon_key = H.recon_key
		LEFT JOIN SRC_TIRS_DB.dbo.xrf_curr_cds AS ReconClaimDate ON ct.curr_cd = ReconClaimDate.curr_cd
			AND ct.reg_dt = ReconClaimDate.xch_rt_dt
		LEFT JOIN EDW_STAGING.dbo.TIRS_InsurerCodeMapping TI ON TI.rpt_ofc_nm = RO.rpt_ofc_nm COLLATE database_default
		LEFT JOIN SRC_TIRS_DB.dbo.cash_recon H2 ON h.partner_key = H2.recon_key
		LEFT JOIN SRC_TIRS_DB.[dbo].[cash_rd] CR2 ON H2.cash_rd_key = CR2.cash_rd_key
		LEFT JOIN SRC_TIRS_DB.[dbo].[cash_rd_curr] CRC2 ON H2.cash_rd_key = CRC2.cash_rd_key AND H2.cash_curr_key=CRC2.cash_curr_key
		LEFT JOIN SRC_TIRS_DB.dbo.xrf_curr_cds AS xt2 ON CRC2.curr_cd = xt2.curr_cd
			AND h.applied_period = xt2.xch_rt_dt
		LEFT JOIN SRC_TIRS_DB.dbo.xrf_curr_cds AS xt_settl2 ON CR2.settl_curr_cd = xt_settl2.curr_cd
			AND h.applied_period = xt_settl2.xch_rt_dt
		WHERE 1 = 1
			--and R.K1CURRENCY_CODE <> 'USD'
			AND NOT (
				CRC.curr_cd = '001'
				AND CR.settl_curr_cd = '001'
				)
		)
	--, TIRS_ACCONTING_PERIOD_T2_Code as (
	--	SELECT distinct  H.contract_NBR, T2_code,[T8_CODE],[T9_CODE], P.Reg_Date
	--		,[MBU],[L01],[L02],[L03],[L06],[L10],[GD1],[RPTCURR1_CD],[RPTCURR2_CD]
	--	   FROM  #accounting_periods P 
	--	inner join edw_preprod.dbo.T_Code_history H on P.Accounting_End_Date > H.START_DATE and P.Accounting_End_Date < H.end_date
	--)
	SELECT D.*,
		COALESCE(P.[MBU], L.MBU) AS MBU,
		COALESCE(P.[L01], L.L1) AS L01,
		COALESCE(P.[L02], LMAP.l02) AS L02,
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
		RPTCURR1 = CAST(IIF(D.K1CURRENCY_CODE = 'USD', 1, ROrig.exchangeRate) * (1 / NULLIF(RT1.exchangeRate, 0)) AS FLOAT),
		RPTCURR2 = CAST(IIF(D.K1CURRENCY_CODE = 'USD', 1, ROrig.exchangeRate) * (1 / NULLIF(RT2.exchangeRate, 0)) AS FLOAT)
	INTO #CR_LOAD
	FROM (
		SELECT recon_key,
			ISNULL(recon_key2, 0) AS recon_key2,
			contract_nbr,
			YearofAccount COLLATE Latin1_General_CI_AI AS YearofAccount,
			rpt_ofc_nm COLLATE Latin1_General_CI_AI AS rpt_ofc_nm,
			Insurercode,
			k1currency_code,
			applied_period,
			applied_amt,
			CAST(applied_amt * ISNULL(spot_rate * settl_rate, xch_rt) AS MONEY) AS Settled_Curr_Amt,
			CAST(applied_amt * ISNULL(acctrate, claimrate) AS MONEY) AS Booked_Curr_Amt,
			CAST((applied_amt * ISNULL(spot_rate * settl_rate, xch_rt)) - (applied_amt * ISNULL(acctrate, claimrate)) AS MONEY) AS Currency_Reval_Amt_USD,
			ceded_applied_amt,
			CAST(ceded_applied_amt * ISNULL(spot_rate * settl_rate, xch_rt) AS MONEY) AS ceded_Settled_Curr_Amt,
			CAST(ceded_applied_amt * ISNULL(acctrate, claimrate) AS MONEY) AS ceded_Booked_Curr_Amt,
			CAST((ceded_applied_amt * ISNULL(spot_rate * settl_rate, xch_rt)) - (ceded_applied_amt * ISNULL(acctrate, claimrate)) AS MONEY) AS ceded_Currency_Reval_Amt_USD,
			CASE WHEN acctrate IS NOT NULL THEN 'Accounting Detail' WHEN claimrate IS NOT NULL THEN 'Claim Detail' END COLLATE Latin1_General_CI_AI AS TIRS_source
		FROM CASH_RECON
		WHERE 1 = 1
			AND recon_type_cd <> 'RO'
			AND (
				abs((applied_amt * ISNULL(spot_rate * settl_rate, xch_rt)) - (applied_amt * ISNULL(acctrate, claimrate))) > .005
				OR abs((ceded_applied_amt * ISNULL(spot_rate * settl_rate, xch_rt)) - (ceded_applied_amt * ISNULL(acctrate, claimrate))) > .005
				)
		
		UNION ALL
		
		SELECT recon_key,
			ISNULL(recon_key2, 0),
			contract_NBR,
			YearofAccount,
			rpt_ofc_nm,
			Insurercode,
			k1currency_code,
			applied_period,
			applied_amt,
			CAST(applied_amt * ISNULL(spot_rate * settl_rate, xch_rt) AS MONEY) AS [Settled Settlement Curr Amt],
			CAST(applied_amt * ISNULL(spot_rate2 * settl_rate2, xch_rt2) AS MONEY) AS [Booked Settlement Curr Amt],
			CAST((applied_amt * ISNULL(spot_rate * settl_rate, xch_rt)) - (applied_amt * ISNULL(spot_rate2 * settl_rate2, xch_rt2)) AS MONEY) AS [RFE Gain Total],
			ceded_applied_amt,
			CAST(ceded_applied_amt * ISNULL(spot_rate * settl_rate, xch_rt) AS MONEY) AS [ceded_Settled Settlement Curr Amt],
			CAST(ceded_applied_amt * ISNULL(spot_rate2 * settl_rate2, xch_rt2) AS MONEY) AS [ceded_Booked Settlement Curr Amt],
			CAST((ceded_applied_amt * ISNULL(spot_rate * settl_rate, xch_rt)) - (ceded_applied_amt * ISNULL(spot_rate2 * settl_rate2, xch_rt2)) AS MONEY) AS [ceded_RFE Gain Total],
			'Cash Offsets' COLLATE Latin1_General_CI_AI
		FROM cash_recon
		WHERE 1 = 1
			AND recon_type_cd = 'RO'
			AND applied_period IS NOT NULL
			AND (
				abs(applied_amt * ISNULL(spot_rate * settl_rate, xch_rt)) - (applied_amt * ISNULL(spot_rate2 * settl_rate2, xch_rt2)) <> 0
				OR abs(applied_amt * ISNULL(spot_rate * settl_rate, xch_rt)) - (applied_amt * ISNULL(spot_rate2 * settl_rate2, xch_rt2)) <> 0
				)
		
		UNION ALL
		
		SELECT oc.trans_key,
			ISNULL(oc2.trans_key, 0),
			oc.contract_NBR,
			oc.YearofAccount,
			oc.rpt_ofc_nm,
			oc.InsurerCode --,'N/A' as settl_curr_cd,oc.curr_cd,
			,
			oc.K1CURRENCY_CODE,
			oc2.reg_dt
			--,cast (oc.trans_key as int)
			--,null --cast (oc.trans_cd  as int)
			--, null as partner_period, oc.reg_dt, oc2.reg_dt, oc.rpt_ofc_nm, oc2.reg_dt, oc.contract_NBR
			--,oc.xch_rt, null as settl_rate, Null as spot_rate, null as Partner_key, 
			,
			CAST(oc.indmnty_amt AS MONEY) AS OC,
			CAST(oc.USD AS MONEY),
			CAST(oc2.usd AS MONEY),
			CAST(oc.usd - - oc2.USD AS MONEY),
			CAST(oc.ceded_indmnty_amt AS MONEY) AS OC,
			CAST(oc.ceded_USD AS MONEY),
			CAST(oc2.ceded_usd AS MONEY),
			CAST(oc.ceded_usd - - oc2.ceded_USD AS MONEY),
			oc.desc_txt COLLATE Latin1_General_CI_AI
		FROM overpayment_credits oc
		INNER JOIN overpayment_credits oc2 ON oc.trans_key = oc2.offset_trans_no
		LEFT JOIN edw_preprod..att_contract M ON oc2.reg_dt BETWEEN M.START_DATE
				AND M.end_date
			AND M.contract_NBR COLLATE DATABASE_DEFAULT = oc.contract_NBR
		WHERE - oc.usd - oc2.USD <> 0
			AND M.CLMS_PROCSS_CLM_DEPT = 'Y'
		-- and datediff(mm,oc2.reg_dt, oc.reg_dt) >=-2  -- difference is not greater than 2 months
		
		UNION ALL
		
		SELECT ab2.byline_key,
			ISNULL(ab.byline_key, 0),
			RTRIM(LTRIM(CAST(ad.trty_no AS CHAR(5)) + CAST(ad.und_yr AS CHAR(4)))) AS contract_NBR,
			ad.und_yr AS YearofAccount,
			RO.rpt_ofc_nm,
			TI.insurercode,
			R.K1CURRENCY_CODE,
			ad2.reg_dt,
			CASE ad.assumed_ceded_flg WHEN 'A' THEN CAST((ab.prem_wr - ab.brokerage - ab.comm - ab.tax_on_prem) AS MONEY) ELSE 0 END,
			CASE ad.assumed_ceded_flg WHEN 'A' THEN CAST((ab.prem_wr - ab.brokerage - ab.comm - ab.tax_on_prem) * xt.xch_rt AS MONEY) ELSE 0 END [Booked Settlement Curr Amt],
			CASE ad.assumed_ceded_flg WHEN 'A' THEN CAST((ab2.prem_wr - ab2.brokerage - ab2.comm - ab2.tax_on_prem) * xt2.xch_rt AS MONEY) ELSE 0 END AS [Settled Settlement Curr Amt],
			CASE ad.assumed_ceded_flg WHEN 'A' THEN CAST(- ((ab2.prem_wr - ab2.brokerage - ab2.comm - ab2.tax_on_prem) * xt2.xch_rt) - ((ab.prem_wr - ab.brokerage - ab.comm - ab.tax_on_prem) * xt.xch_rt) AS MONEY) ELSE 0 END [RFE Gain Total],
			CASE ad.assumed_ceded_flg WHEN 'C' THEN CAST((ab.prem_wr - ab.brokerage - ab.comm - ab.tax_on_prem) AS MONEY) ELSE 0 END,
			CASE ad.assumed_ceded_flg WHEN 'C' THEN CAST((ab.prem_wr - ab.brokerage - ab.comm - ab.tax_on_prem) * xt.xch_rt AS MONEY) ELSE 0 END [ceded_Booked Settlement Curr Amt],
			CASE ad.assumed_ceded_flg WHEN 'C' THEN CAST((ab2.prem_wr - ab2.brokerage - ab2.comm - ab2.tax_on_prem) * xt2.xch_rt AS MONEY) ELSE 0 END AS [ceded_Settled Settlement Curr Amt],
			CASE ad.assumed_ceded_flg WHEN 'C' THEN CAST(- ((ab2.prem_wr - ab2.brokerage - ab2.comm - ab2.tax_on_prem) * xt2.xch_rt) - ((ab.prem_wr - ab.brokerage - ab.comm - ab.tax_on_prem) * xt.xch_rt) AS MONEY) ELSE 0 END [ceded_RFE Gain Total],
			'accounting credit' COLLATE Latin1_General_CI_AI
		FROM src_tirs_db.dbo.acct_byline ab
		INNER JOIN #acct_doc ad ON ab.doc_key = ad.doc_key
		INNER JOIN #acct_doc ad2 ON ad.offset_doc_key = ad2.doc_key
			AND ab.doc_key <> ad.offset_doc_key --and ad.offset_doc_key <> ad2.doc_key 
		INNER JOIN src_tirs_db.dbo.acct_byline ab2 ON ab2.doc_key = ad2.doc_key
		LEFT JOIN SRC_TIRS_DB.dbo.trty_master tm ON tm.trty_key = ad.trty_key
		LEFT JOIN SRC_TIRS_DB.dbo.xrf_curr_cds AS xt ON ad.curr_cd = xt.curr_cd
			AND ad.reg_dt = xt.xch_rt_dt
		LEFT JOIN SRC_TIRS_DB.dbo.xrf_curr_cds AS xt2 ON ad2.curr_cd = xt2.curr_cd
			AND ad2.reg_dt = xt2.xch_rt_dt
		LEFT JOIN (
			SELECT DISTINCT TIRS_CURRENCY_CODE,
				K1CURRENCY_CODE
			FROM EDW_PREPROD.dbo.EDW_TIRS_ROE
			) R ON XT.curr_cd COLLATE database_default = R.TIRS_CURRENCY_CODE
		LEFT JOIN [SRC_TIRS_DB].[dbo].[xrf_rpt_ofc] RO ON TM.rpt_ofc_cd = RO.rpt_ofc_cd
		LEFT JOIN EDW_STAGING.dbo.TIRS_InsurerCodeMapping TI ON TI.rpt_ofc_nm = RO.rpt_ofc_nm COLLATE database_default
		WHERE 1 = 1
			--and ad2.reg_dt='2013-08-01'
			AND ad.status_flg = 'P'
			AND ad.curr_cd <> '001'
		) D
	LEFT JOIN #TIRS_ACCONTING_PERIOD_T2_Code P ON D.contract_NBR = P.Contract_NBR
		AND D.applied_period = P.reg_date
	LEFT JOIN DM_DataStandard.TIRS.LegalEntity L ON L.rpt_ofc_nm = D.rpt_ofc_nm
	OUTER APPLY (
		SELECT TOP 1 *
		FROM DM_DataStandard.TIRS.l02_L03_mapping LMAP
		WHERE 1 = 1
			AND ISNULL(NULLIF(CAST(LMAP.rpt_ofc_nm AS VARCHAR(100)), '%'), ISNULL(D.rpt_ofc_nm, '')) = ISNULL(D.rpt_ofc_nm, '')
			AND ISNULL(NULLIF(CAST(LMAP.DIV_NAME AS VARCHAR(100)), '%'), ISNULL('n/a', '')) = ISNULL('n/a', '')
			AND ISNULL(NULLIF(CAST(LMAP.DEPT_NAME AS VARCHAR(100)), '%'), ISNULL('n/a', '')) = ISNULL('n/a', '')
			AND ISNULL(NULLIF(CAST(LMAP.SUB_DEPT_NAME AS VARCHAR(100)), '%'), ISNULL('n/a', '')) = ISNULL('n/a', '')
			AND ISNULL(NULLIF(CAST(LMAP.YearOfAccount AS VARCHAR(100)), '%'), ISNULL(D.YearofAccount, '')) = ISNULL(D.YearofAccount, '')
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
	ORDER BY applied_period

	DECLARE @CURRENT_REG_DATE DATETIME;

	SELECT @CURRENT_REG_DATE = reg_date
	FROM #accounting_periods P
	WHERE DATEADD(dd, DATEDIFF(dd, 0, getdate()), 0) BETWEEN DATEADD(dd, DATEDIFF(dd, 0, Accounting_Start_Date), 0) + 1
			AND DATEADD(dd, DATEDIFF(dd, 0, Accounting_End_Date), 0) + 1

	--Reset fields to compare older Reg Dates
	UPDATE EDW_PREPROD.[dbo].[RS_TIRS_CURRENCY_REVAL]
	SET [MATCH_SOURCE_FLAG] = 1,
		[unmatched_fields] = ''

	MERGE EDW_PREPROD.[dbo].[RS_TIRS_CURRENCY_REVAL] AS T
	USING #CR_LOAD AS S
		ON (
				T.recon_key = S.recon_key
				AND ISNULL(NULLIF(T.recon_key2, 0), s.recon_key2) = S.recon_key2
				AND ISNULL(T.TIRS_source, '') = ISNULL(S.TIRS_source, '')
				)
	WHEN MATCHED
		AND (
			ISNULL(T.contract_nbr, '') <> ISNULL(S.contract_nbr, '')
			OR ISNULL(T.recon_key2, '') <> ISNULL(S.recon_key2, '')
			OR ISNULL(T.YearofAccount, '') <> ISNULL(S.YearofAccount, '')
			OR ISNULL(T.rpt_ofc_nm, '') <> ISNULL(S.rpt_ofc_nm, '') COLLATE Latin1_General_CI_AI
			OR ISNULL(T.Insurercode, '') <> ISNULL(S.Insurercode, '')
			OR ISNULL(T.K1CURRENCY_CODE, '') <> ISNULL(S.K1CURRENCY_CODE, '')
			OR ISNULL(T.applied_period, '') <> ISNULL(S.applied_period, '')
			OR ISNULL(T.applied_amt, 0) <> ISNULL(S.applied_amt, 0)
			OR ISNULL(T.Settled_Curr_Amt, 0) <> ISNULL(S.Settled_Curr_Amt, 0)
			OR ISNULL(T.Booked_Curr_Amt, 0) <> ISNULL(S.Booked_Curr_Amt, 0)
			OR ISNULL(T.Currency_Reval_Amt_USD, 0) <> ISNULL(S.Currency_Reval_Amt_USD, 0)
			OR ISNULL(T.ceded_applied_amt, 0) <> ISNULL(S.ceded_applied_amt, 0)
			OR ISNULL(T.ceded_Settled_Curr_Amt, 0) <> ISNULL(S.ceded_Settled_Curr_Amt, 0)
			OR ISNULL(T.ceded_Booked_Curr_Amt, 0) <> ISNULL(S.ceded_Booked_Curr_Amt, 0)
			OR ISNULL(T.ceded_Currency_Reval_Amt_USD, 0) <> ISNULL(S.ceded_Currency_Reval_Amt_USD, 0)
			OR ISNULL(T.[MBU], '') <> ISNULL(S.[MBU], '')
			OR ISNULL(T.[L01], '') <> ISNULL(S.[L01], '')
			OR ISNULL(T.[L02], '') <> ISNULL(S.[L02], '')
			OR ISNULL(T.[L03], '') <> ISNULL(S.[L03], '')
			OR ISNULL(T.[L06], '') <> ISNULL(S.[L06], '')
			OR ISNULL(T.[L07], '') <> ISNULL(S.[L07], '')
			OR ISNULL(T.[L10], '') <> ISNULL(S.[L10], '')
			OR ISNULL(T.[GD1], '') <> ISNULL(S.[GD1], '')
			OR ISNULL(T.[RPTCURR1_CD], '') <> ISNULL(S.[RPTCURR1_CD], '')
			OR ISNULL(T.[RPTCURR2_CD], '') <> ISNULL(S.[RPTCURR2_CD], '')
			OR ISNULL(CAST(T.RPTCURR1 AS NUMERIC(9, 6)), 0) <> ISNULL(CAST(S.RPTCURR1 AS NUMERIC(9, 6)), 0)
			OR ISNULL(CAST(T.RPTCURR2 AS NUMERIC(9, 6)), 0) <> ISNULL(CAST(S.RPTCURR2 AS NUMERIC(9, 6)), 0)
			)
		THEN
			UPDATE
			SET T.contract_nbr = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.contract_nbr ELSE T.contract_nbr END,
				T.YearofAccount = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.YearofAccount ELSE T.YearofAccount END,
				T.rpt_ofc_nm = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.rpt_ofc_nm ELSE T.rpt_ofc_nm END,
				T.Insurercode = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.Insurercode ELSE T.Insurercode END,
				T.K1CURRENCY_CODE = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.K1CURRENCY_CODE ELSE T.K1CURRENCY_CODE END,
				T.applied_period = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.applied_period ELSE T.applied_period END,
				T.applied_amt = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.applied_amt ELSE T.applied_amt END,
				T.Settled_Curr_Amt = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.Settled_Curr_Amt ELSE T.Settled_Curr_Amt END,
				T.Booked_Curr_Amt = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.Booked_Curr_Amt ELSE T.Booked_Curr_Amt END,
				T.Currency_Reval_Amt_USD = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.Currency_Reval_Amt_USD ELSE T.Currency_Reval_Amt_USD END,
				T.ceded_applied_amt = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.ceded_applied_amt ELSE T.ceded_applied_amt END,
				T.ceded_Settled_Curr_Amt = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.ceded_Settled_Curr_Amt ELSE T.ceded_Settled_Curr_Amt END,
				T.ceded_Booked_Curr_Amt = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.ceded_Booked_Curr_Amt ELSE T.ceded_Booked_Curr_Amt END,
				T.ceded_Currency_Reval_Amt_USD = CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN S.ceded_Currency_Reval_Amt_USD ELSE T.ceded_Currency_Reval_Amt_USD END					
				,
				T.recon_key2 = S.recon_key2,
				T.[MBU] = S.[MBU],
				T.[L01] = S.[L01],
				T.[L02] = S.[L02],
				T.[L03] = S.[L03],
				T.[L06] = S.[L06],
				T.[L07] = S.[L07],
				T.[L10] = S.[L10],
				T.[GD1] = S.[GD1],
				T.[RPTCURR1_CD] = S.[RPTCURR1_CD],
				T.[RPTCURR2_CD] = S.[RPTCURR2_CD],
				T.RPTCURR1 = S.RPTCURR1,
				T.RPTCURR2 = S.RPTCURR2
				-----  Store all the values that changed and had reg dates in prior months.  These should be reviewed and the row should be deleted in the the case that the update is approved.	
				,
				T.[Unmatched_Fields] = CASE WHEN ISNULL(T.contract_NBR, '') <> ISNULL(S.contract_NBR, '') THEN CHAR(13) + CHAR(10) + 'contract_NBR:' + ISNULL(T.contract_NBR, '') + ' -> ' + ISNULL(S.contract_NBR, '') ELSE '' END + CASE WHEN ISNULL(T.YearofAccount, '') <> ISNULL(S.YearofAccount, '') THEN CHAR(13) + CHAR(10) + 'YearofAccount:' + ISNULL(T.YearofAccount, '') + ' -> ' + ISNULL(S.YearofAccount, '') ELSE '' END + CASE WHEN ISNULL(T.rpt_ofc_nm, '') <> ISNULL(S.rpt_ofc_nm, 0) THEN CHAR(13) + CHAR(10) + 'rpt_ofc_nm:' + ISNULL(T.rpt_ofc_nm, '') + ' -> ' + ISNULL(S.rpt_ofc_nm, '') ELSE '' END + CASE WHEN ISNULL(T.Insurercode, '') <> ISNULL(S.Insurercode, 0) THEN CHAR(13) + CHAR(10) + 'Insurercode:' + ISNULL(T.Insurercode, '') + ' -> ' + ISNULL(S.Insurercode, '') ELSE '' END + CASE WHEN ISNULL(T.K1CURRENCY_CODE, '') <> ISNULL(S.K1CURRENCY_CODE, '') THEN CHAR(13) + CHAR(10) + 'K1CURRENCY_CODE:' + ISNULL(T.K1CURRENCY_CODE, '') + ' -> ' + ISNULL(S.K1CURRENCY_CODE, '') ELSE '' END + CASE WHEN ISNULL(T.applied_period, '') <> ISNULL(S.applied_period, '') THEN CHAR(13) + CHAR(10) + 'applied_period:' + CONVERT(NVARCHAR(30), T.
								applied_period, 101) + ' -> ' + CONVERT(NVARCHAR(30), S.applied_period, 101) ELSE '' END + CASE WHEN ISNULL(T.applied_amt, 0) <> ISNULL(S.applied_amt, 0) THEN CHAR(13) + CHAR(10) + 'applied_amt:' + CONVERT(VARCHAR, ISNULL(T.applied_amt, 0), 1) + ' -> ' + convert(VARCHAR, ISNULL(S.applied_amt, 0), 1) ELSE '' END + CASE WHEN ISNULL(T.Settled_Curr_Amt, 0) <> ISNULL(S.Settled_Curr_Amt, 0) THEN CHAR(13) + CHAR(10) + 'Settled_Curr_Amt:' + convert(VARCHAR, ISNULL(T.Settled_Curr_Amt, 0), 1) + ' -> ' + convert(VARCHAR, ISNULL(S.Settled_Curr_Amt, 0), 1) ELSE '' END + CASE WHEN ISNULL(T.Booked_Curr_Amt, 0) <> ISNULL(S.Booked_Curr_Amt, 0) THEN CHAR(13) + CHAR(10) + 'Booked_Curr_Amt:' + convert(VARCHAR, ISNULL(T.Booked_Curr_Amt, 0), 1) + ' -> ' + convert(VARCHAR, ISNULL(S.Booked_Curr_Amt, 0), 1) ELSE '' END + CASE WHEN ISNULL(T.Currency_Reval_Amt_USD, 0) <> ISNULL(S.Currency_Reval_Amt_USD, 0) THEN CHAR(13) + CHAR(10) + 'Currency_Reval_Amt_USD:' + convert(VARCHAR, ISNULL(T.Currency_Reval_Amt_USD, 0), 1) + ' -> ' + convert(VARCHAR, ISNULL(S.Currency_Reval_Amt_USD, 0), 1) ELSE '' END + CASE WHEN 
						ISNULL(T.ceded_applied_amt, 0) <> ISNULL(S.ceded_applied_amt, 0) THEN CHAR(13) + CHAR(10) + 'ceded_applied_amt:' + CONVERT(VARCHAR, ISNULL(T.ceded_applied_amt, 0), 1) + ' -> ' + convert(VARCHAR, ISNULL(S.ceded_applied_amt, 0), 1) ELSE '' END + CASE WHEN ISNULL(T.ceded_Settled_Curr_Amt, 0) <> ISNULL(S.ceded_Settled_Curr_Amt, 0) THEN CHAR(13) + CHAR(10) + 'ceded_Settled_Curr_Amt:' + convert(VARCHAR, ISNULL(T.ceded_Settled_Curr_Amt, 0), 1) + ' -> ' + convert(VARCHAR, ISNULL(S.ceded_Settled_Curr_Amt, 0), 1) ELSE '' END + CASE WHEN ISNULL(T.ceded_Booked_Curr_Amt, 0) <> ISNULL(S.ceded_Booked_Curr_Amt, 0) THEN CHAR(13) + CHAR(10) + 'ceded_Booked_Curr_Amt:' + convert(VARCHAR, ISNULL(T.ceded_Booked_Curr_Amt, 0), 1) + ' -> ' + convert(VARCHAR, ISNULL(S.ceded_Booked_Curr_Amt, 0), 1) ELSE '' END + CASE WHEN ISNULL(T.ceded_Currency_Reval_Amt_USD, 0) <> ISNULL(S.ceded_Currency_Reval_Amt_USD, 0) THEN CHAR(13) + CHAR(10) + 'ceded_Currency_Reval_Amt_USD:' + convert(VARCHAR, ISNULL(T.ceded_Currency_Reval_Amt_USD, 0), 1) + ' -> ' + convert(VARCHAR, ISNULL(S.
									ceded_Currency_Reval_Amt_USD, 0), 1) ELSE '' END + CASE WHEN ISNULL(T.recon_key2, '') <> ISNULL(S.recon_key2, 0) THEN CHAR(13) + CHAR(10) + 'recon_key2:' + CONVERT(VARCHAR, ISNULL(T.recon_key2, ''), 1) + ' -> ' + CONVERT(VARCHAR, ISNULL(S.recon_key2, ''), 1) ELSE '' END + CASE WHEN ISNULL(T.[MBU], '') <> ISNULL(S.[MBU], '') THEN CHAR(13) + CHAR(10) + 'MBU:' + ISNULL(T.[MBU], '') + ' -> ' + ISNULL(S.[MBU], '') ELSE '' END + CASE WHEN ISNULL(T.[L01], '') <> ISNULL(S.[L01], '') THEN CHAR(13) + CHAR(10) + 'L01:' + ISNULL(T.[L01], '') + ' -> ' + ISNULL(S.[L01], '') ELSE '' END + CASE WHEN ISNULL(T.[L02], '') <> ISNULL(S.[L02], '') THEN CHAR(13) + CHAR(10) + 'L02:' + ISNULL(T.[L02], '') + ' -> ' + ISNULL(S.[L02], '') ELSE '' END + CASE WHEN ISNULL(T.[L03], '') <> ISNULL(S.[L03], '') THEN CHAR(13) + CHAR(10) + 'L03:' + ISNULL(T.[L03], '') + ' -> ' + ISNULL(S.[L03], '') ELSE '' END + CASE WHEN ISNULL(T.[L06], '') <> ISNULL(S.[L06], '') THEN CHAR(13) + CHAR(10) + 'L06:' + ISNULL(T.[L06], '') + ' -> ' + ISNULL(S.[L06], '') ELSE '' END + CASE WHEN ISNULL(T.[L07], '') <> ISNULL(S.[L07], '') THEN CHAR(13) + CHAR(10) + 'L07:' + ISNULL(T.[L07], '') + ' -> ' + ISNULL(S.[L07], '') ELSE '' END + CASE WHEN ISNULL(T.[L10], '') <> ISNULL(S.[L10], '') THEN CHAR(13) + CHAR(10) + 'L10:' + ISNULL
							(T.[L10], '') + ' -> ' + ISNULL(S.[L10], '') ELSE '' END + CASE WHEN ISNULL(T.[GD1], '') <> ISNULL(S.[GD1], '') THEN CHAR(13) + CHAR(10) + 'GD1:' + ISNULL(T.[GD1], '') + ' -> ' + ISNULL(S.[GD1], '') ELSE '' END + CASE WHEN ISNULL(T.[RPTCURR1_CD], '') <> ISNULL(S.[RPTCURR1_CD], '') THEN CHAR(13) + CHAR(10) + 'RPTCURR1_CD:' + ISNULL(T.[RPTCURR1_CD], '') + ' -> ' + ISNULL(S.[RPTCURR1_CD], '') ELSE '' END + CASE WHEN ISNULL(T.[RPTCURR2_CD], '') <> ISNULL(S.[RPTCURR2_CD], '') THEN CHAR(13) + CHAR(10) + 'RPTCURR2_CD:' + ISNULL(T.[RPTCURR2_CD], '') + ' -> ' + ISNULL(S.[RPTCURR2_CD], '') ELSE '' END + CASE WHEN ISNULL(CAST(T.RPTCURR1 AS NUMERIC(9, 6)), 0) <> ISNULL(CAST(S.RPTCURR1 AS NUMERIC(9, 6)), 0) THEN CHAR(13) + CHAR(10) + 'RPTCURR1:' + convert(VARCHAR, ISNULL(T.RPTCURR1, 0), 1) + ' -> ' + convert(VARCHAR, ISNULL(S.RPTCURR1, 0), 1) ELSE '' END + CASE WHEN ISNULL(CAST(T.RPTCURR2 AS NUMERIC(9, 6)), 0) <> ISNULL(CAST(S.RPTCURR2 AS NUMERIC(9, 6)), 0) THEN CHAR(13) + CHAR(10) + 'RPTCURR2:' + convert(VARCHAR, ISNULL(T.RPTCURR2, 0), 1) + ' -> ' + convert(VARCHAR, ISNULL(S.RPTCURR2, 0), 1) ELSE '' END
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
				recon_key,
				recon_key2,
				TIRS_source,
				contract_nbr,
				YearofAccount,
				rpt_ofc_nm,
				Insurercode,
				K1CURRENCY_CODE,
				applied_period,
				applied_amt,
				Settled_Curr_Amt,
				Booked_Curr_Amt,
				Currency_Reval_Amt_USD,
				ceded_applied_amt,
				ceded_Settled_Curr_Amt,
				ceded_Booked_Curr_Amt,
				ceded_Currency_Reval_Amt_USD,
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
				[MATCH_SOURCE_FLAG],
				[AdjustmentType],
				[Unmatched_Fields]
				)
			VALUES (
				S.recon_key,
				S.recon_key2,
				S.TIRS_source,
				S.contract_nbr,
				S.YearofAccount,
				S.rpt_ofc_nm,
				S.Insurercode,
				S.K1CURRENCY_CODE,
				S.applied_period,
				S.applied_amt,
				S.Settled_Curr_Amt,
				S.Booked_Curr_Amt,
				S.Currency_Reval_Amt_USD,
				S.ceded_applied_amt,
				S.ceded_Settled_Curr_Amt,
				S.ceded_Booked_Curr_Amt,
				S.ceded_Currency_Reval_Amt_USD,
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
				CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN 1 ELSE 0 END,
				'N/A',
				CASE WHEN S.applied_period = @CURRENT_REG_DATE THEN '' ELSE 'Row was added for Reg Date that is not current: ' + CONVERT(VARCHAR(10), @CURRENT_REG_DATE, 111) END
				);

	DROP TABLE #CR_LOAD;

	DROP TABLE #accounting_periods;

	DROP TABLE #TIRS_ACCONTING_PERIOD_T2_Code;

	DROP TABLE #acct_doc;

	EXEC ETL.support.send_alert @ps_alert_name = 'RS tirs unmatched fields'

	IF @@SERVERNAME LIKE 'AWNJPEDWSQL0%'  -- 2022-07-07 BJD
	BEGIN
		UPDATE etl.[support].[etl_alerter]
		SET schedule_override = 1
		WHERE report_name = N'tirs_daily_movement'

		UPDATE etl.[support].[etl_alerter]
		SET schedule_override = 1
		WHERE report_name = N'currency_code_check'
	END

	SET @vn_rows_processed = ROWCOUNT_BIG()
	SET @vn_last_processed_event_id = SCOPE_IDENTITY()
	SET @vdt_process_end_datetime = CURRENT_TIMESTAMP

	SELECT @vn_max_event_id = ETL.dbo.get_day_key(GETDATE()) --ISNULL(@vn_last_processed_event_id, @vn_max_event_id)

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
		@pn_max_processed_event_id = @vn_max_event_id,
		@pn_max_external_event_id = @vn_max_event_id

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
