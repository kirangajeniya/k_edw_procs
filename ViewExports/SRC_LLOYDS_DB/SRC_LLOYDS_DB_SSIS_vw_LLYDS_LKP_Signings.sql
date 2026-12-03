

CREATE       VIEW [SSIS].[vw_LLYDS_LKP_Signings]

/******************************
Created by: rmotiani
Purpose: To Create LKP for Signings Report
Created on: 09/10/2010
Modification History:
	15Nov2018	Paul Cusack	Used rt tables for Scheduled Lloyds Signings report - EDW-2129, CCB-882
*******************************/
AS
     SELECT	
		TRX.transn_id,
		Main.u1_r_corr_uw_ref COLLATE Latin1_General_CI_AI AS SectionReference ,
		TRX.u1_c_sett_ccy_is AS SettlementCcy ,
		TRX.u1_d_ac_mth AS ProcessMonth ,
		Main.u1_q_confirmed AS Confirmed ,
		CASE TRX.u1_c_record_type
			WHEN '10' THEN 'Cash'
			ELSE 'Unknown'
		END AS RecordType ,
		TOT.sTypeOfTransaction AS CategoryCode ,
		TOTQ.sTypeOfTransactionQualifier AS CategoryQualifier ,
		Main.u1_r_lpso_no AS LPSONumber ,
		Main.u1_r_lpso_date AS LPSODate ,
		Main.u1_r_lpso_ref_ver AS LPSOVersion ,
		ISNULL(Main.u1_p_synd_sign_line, 0) AS SignedLinePCT ,
		ISNULL(Main.u1_p_bkr_ord_pc, 0) AS OrderPCT ,
		COALESCE(TRX.u1_c_bkr, 'Uncoded') AS Broker ,
		Main.u1_d_yr_ac AS YearOfAccount ,
		COALESCE(Main.u1_c_trust_fund, 'Uncoded') AS TrustFund ,
		COALESCE(TRX.u1_c_rclass, 'Uncoded') AS RCC ,
		COALESCE(TRX.u1_c_fil_cd, 'Uncoded') AS FILCode2 ,
		COALESCE(Main.u1_c_fil1, 'Uncoded') AS FILCode4 ,
		COALESCE(Addtnl.u1_c_orig_ccy, 'Uncoded') COLLATE Latin1_General_CI_AI AS OriginalCcy ,
		ISNULL(Main.u1_a_100_pc_amnt, 0) AS Amount100Percent ,
		ISNULL(Addtnl.u1_p_roe, 0) AS ROE ,
		ISNULL(Addtnl.u1_p_discount, 0) AS Discount ,
		ISNULL(TRX.u1_a_synd_net_amnt, 0) AS AmountSyndNet ,
		COALESCE(Main.u1_c_mkt_cat_cd, '') AS CatCode ,----ask Dan,
		TRX.u1_d_sett_due_date AS SettlementDueDate ,
		TRX.u1_d_actl_pay_date AS ActualPaymentDate ,
		CASE
				WHEN tbc.bdelinked * -1 = 1 THEN 'Y'
				WHEN tbc.bdelinked * -1 = 0 THEN 'N'
				ELSE '?'
		END AS Delinked ,
		OriginalROE = CURR.DROE ,
		main.u1_r_uw_ref as original_uw_ref,
		main.u1_r_lmr as umr,
		Main.u1_c_dti_code as dti_code,
		Addtnl.u1_c_method_sett as method_sett,
		p.sPolicyReference as policynumber,
		p.sAssuredName as assured,
		sn.sNarrative1,
		sn.sNarrative2,
		sn.sNarrative3,
		sn.sNarrative4,
		sn.sNarrative5,
		sn.sNarrative6,
		sn.sNarrative7,
		sn.sNarrative8,
		sn.sNarrative9
	FROM SRC_LLOYDS_DB.rt.RPT_LS_u1_b_values_cash TRX
	JOIN SRC_LLOYDS_DB.rt.RPT_LS_u1_1_main Main
		ON Main.u1_r_transn_key_date = TRX.u1_r_transn_key_date
		AND Main.u1_r_transn_key_no = TRX.u1_r_transn_key_no
	JOIN SRC_LLOYDS_DB.rt.RPT_LS_u1_2_additional Addtnl
		ON Addtnl.u1_r_transn_key_date = TRX.u1_r_transn_key_date
		AND Addtnl.u1_r_transn_key_no = TRX.u1_r_transn_key_no
	LEFT JOIN SRC_LLOYDS_DB.rt.RPT_LS_TypeOfTransactionQualifier TOTQ
		ON TRX.u1_c_qualf_cd = TOTQ.scode
	LEFT JOIN SRC_LLOYDS_DB.rt.RPT_LS_TypeOfTransaction TOT
		ON TRX.u1_c_category_cd = TOT.sCode
	LEFT JOIN SRC_LLOYDS_DB.rt.RPT_LS_TypeOfBusinessCategory TBC
		ON main.u1_c_business = TBC.sCode
	LEFT JOIN SRC_LLOYDS_DB.rt.RPT_LS_Policy p
		ON TRX.i3_n_omr = p.lPolicyKey
	LEFT JOIN SRC_LLOYDS_DB.rt.AGG_LS_U1_5_Narrative sn
		ON sn.u1_r_transn_key_date = TRX.u1_r_transn_key_date
		AND sn.u1_r_transn_key_no = TRX.u1_r_transn_key_no
	LEFT JOIN
	(
		SELECT TOP(1) WITH TIES 
			C.SCCY,
			CH.DROE,
			CH.DTACTIVEFROM,
			CH.DTACTIVETO
		FROM [SRC_LLOYDS_DB].[dbo].[CURRENCYROEHISTORY] CH
            JOIN SRC_LLOYDS_DB.dbo.CURRENCY C ON c.LCURRENCYKEY = ch.LCURRENCYKEY
		WHERE
			CH.[DTACTIVEFROM] <= CH.[DTACTIVETO]
		ORDER BY ROW_NUMBER() OVER (PARTITION BY CH.[LCURRENCYKEY], CH.[DTACTIVEFROM] ORDER BY [DTACTIVETO] DESC)	
	) CURR ON CURR.SCCY = Addtnl.u1_c_orig_ccy AND ISNULL(TRX.u1_d_actl_pay_date, Main.u1_r_lpso_date) BETWEEN CURR.DTACTIVEFROM AND CURR.DTACTIVETO

