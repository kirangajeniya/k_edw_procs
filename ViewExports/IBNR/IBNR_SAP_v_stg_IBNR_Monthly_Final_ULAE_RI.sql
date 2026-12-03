

CREATE   VIEW [SAP].[v_stg_IBNR_Monthly_Final_ULAE_RI]
AS
SELECT [SunPeriod]				= stg.SunPeriod
    ,[PolicySource]				= CASE WHEN Stg.POLICY_SOURCE = 'OBOX' THEN 'OPENBOX' ELSE Stg.POLICY_SOURCE END
    ,[ContractNumber]			= ISNULL(OBOX.CONTRACT_NBR, ISNULL(NULLIF(stg.CHILD_POLICY_NUMBER, ''), stg.POLICY_NUMBER))
    ,[ReportingOffice]			= C.ReportingOffice
    ,[ActuarialLob]				= ISNULL(COALESCE(NULLIF(stg.[ACTUARIAL_LOB],'') COLLATE DATABASE_DEFAULT, ame.ActuarialLob, alm.ActuarialLob, obox.actuariallob), 'Uncoded')
    ,[Sun_T1_Code]				= 'R' 
    ,[Sun_T2_Code]				= NULLIF(COALESCE(T.T2_code, obox.Financial_LOB), '')
    ,[Sun_T8_Code]				= CASE WHEN C.ReportingOffice IN ('Singapore','Labuan','Lloyds','Lloyds China') THEN ISNULL(c.sif_oif, 'Uncoded') COLLATE SQL_Latin1_General_CP1_CI_AS ELSE 'A'END
    ,[T9_PropCasualtyFlag]		= ISNULL(T.T9_CODE, OBOX.T9_CODE)
    ,[TransactionInsurerCode]	= ISNULL(tim.InsurerCode, obox.InsurerCode)
    ,[TransactionBranchCode]	= CASE WHEN C.ReportingOffice ='FIRV' THEN 'FIRV' ELSE ISNULL(c.branch_code, '') END --L6.L6_Name
    ,[AccidentYear]				= CASE WHEN Stg.ACCIDENT_YEAR IS NULL  OR LTRIM(RTRIM(Stg.ACCIDENT_YEAR)) = '' THEN CAST(YEAR(Stg.SunPeriod) AS varchar(4)) ELSE LEFT(Stg.ACCIDENT_YEAR, 4) END
    ,[YearOfAccount]			= ISNULL(C.UNDERWRITING_YEAR, 1900)
    ,[TransactionICP]			= CASE WHEN Year(C.UNDERWRITING_YEAR) >= 2025
				AND C.ReportingOffice IN ('Swiss Operating Co.')
				AND ISNULL(T.MBU, 'LYC') = 'SWC'
				AND Coalesce(CASE WHEN L01.Roll_Cnt = 1 THEN L01.EDW_Code END COLLATE SQL_Latin1_General_CP1_CI_AS, CASE WHEN L01.Roll_Cnt > 1 THEN T.L01 END, Stg.L01) = 'SOC'
				AND Coalesce(CASE WHEN L03.Roll_Cnt = 1 THEN L03.EDW_Code END COLLATE SQL_Latin1_General_CP1_CI_AS, CASE WHEN L03.Roll_Cnt > 1 THEN T.L03 END, stg.L03) <> 'RPR0203' THEN CONVERT(NUMERIC(18, 4), 0) ELSE 0 END --ISNULL(ICP.LossICP, 0.0) END
    ,[TransactionASLOB]			= COALESCE(NULLIF(LTRIM(RTRIM(stg.[TRANSACTION_ASLOB])), ''), ISNULL(TASLOB.ASLOB COLLATE SQL_Latin1_General_CP1_CI_AS, '0')) --ISNULL(stg.[TRANSACTION_ASLOB],)
    ,[OnShoreFlag]				= ISNULL(c.sif_oif, 'Uncoded') COLLATE SQL_Latin1_General_CP1_CI_AS -- no column to map
    ,[Sol2Key]					= ISNULL(OSol2Key.solvency_II_regulatory_key, TSol2Key.solvency_II_regulatory_key)
    ,[LloydsFlag]				= IIF(tim.insurercode IN ('LSL', 'LSS'), 1, 0) 
	,[GrossIBNR_ITD]			= CASE
									    WHEN stg.L01 = 'UAI'
									        THEN CONVERT(DECIMAL(38,12),
									                ISNULL([GROSSIBNR_ITD - GR CURR],0)
									              + ISNULL([IBNR_GROSSLAECHANGE - GR CURR],0))
									    ELSE CONVERT(DECIMAL(38,12), [GROSSIBNR_ITD - GR CURR])
									END
    ,[ITD_ReserveUSD]			= CONVERT(DECIMAL(38, 12), [ITD_RESERVE - GR CURR])
    ,[ITD_ReserveExpUSD]		= CONVERT(DECIMAL(38, 12), 0) -- no column to map, derived from CLAIM in SP
    ,[ULAEPercent]				= lp.[ULAE Percent]
    ,[ULAE_AMT]					= CONVERT(DECIMAL(38, 12), [ULAE_AMT - GR CURR])
    ,[ULAE_AMT_ICP_VERSION]		= CONVERT(DECIMAL(38, 12), [ULAE_AMT_ICP_VERSION - GR CURR])
    ,[GROSS_ALAE_AMT_ITD]		= CONVERT(DECIMAL(38, 12), [IBNR_GROSSLAECHANGE - GR CURR])
    ,[GROSS_NON_ALAE_AMT_ITD]	= CONVERT(DECIMAL(38, 12), [IBNR_GROSSLOSSCHANGE - GR CURR])
    ,[AlaePercent]				= lp.[Alae Percent]
    ,[AdhocAllocationFlag]		= CONVERT(VARCHAR(15), 0)
	,[GrossIBNR_ITD_Orig]		= CASE
								    WHEN stg.L01 = 'UAI'
								        THEN CONVERT(DECIMAL(38,12),
								                ISNULL([GROSSIBNR_ITD - TR CURR],0)
								              + ISNULL([IBNR_GROSSLAECHANGE - TR CURR],0))
								    ELSE CONVERT(DECIMAL(38,12), [GROSSIBNR_ITD - TR CURR])
								END
    ,[ITD_ReserveOrig]			= CONVERT(DECIMAL(38, 12), [ITD_RESERVE - TR CURR])
    ,[ITD_ReserveExpOrig]		= CONVERT(DECIMAL(38, 12), 0) -- no column to map, derived from CLAIM in SP
    ,[ULAE_AMT_Orig]			= CONVERT(DECIMAL(38, 12), [ULAE_AMT - TR CURR])
    ,[ULAE_AMT_ICP_VERSION_Orig]	= CONVERT(DECIMAL(38, 12), [ULAE_AMT_ICP_VERSION - TR CURR])
    ,[GROSS_ALAE_AMT_ITD_Orig]	= CONVERT(DECIMAL(38, 12), [IBNR_GROSSLAECHANGE - TR CURR])
    ,[GROSS_NON_ALAE_AMT_ITD_Orig]	= CONVERT(DECIMAL(38, 12), [IBNR_GROSSLOSSCHANGE - TR CURR])
    ,[OrigCurCode]				= [ORIG_CURR_CODE]
    ,[MBU]						= ISNULL(T.MBU,CASE WHEN Stg.POLICY_SOURCE = 'OBOX'THEN 'LYC' ELSE NULL END)
    ,[L01]						= COALESCE(CASE WHEN L01.Roll_Cnt = 1 THEN L01.EDW_Code END COLLATE SQL_Latin1_General_CP1_CI_AS, CASE WHEN L01.Roll_Cnt > 1 THEN T.L01 END, Stg.L01)
    ,[L02]						= ISNULL(T.L02, LMAP.L02)
    ,[L03]						= COALESCE(CASE WHEN L03.Roll_Cnt = 1 THEN L03.EDW_Code END COLLATE SQL_Latin1_General_CP1_CI_AS, CASE WHEN L03.Roll_Cnt > 1 THEN T.L03 END, stg.L03)
    ,[L04]						=  CASE WHEN Stg.ACCIDENT_YEAR IS NULL  OR LTRIM(RTRIM(Stg.ACCIDENT_YEAR)) = '' THEN CAST(YEAR(Stg.[POSTING_DATE]) AS varchar(4)) ELSE LEFT(Stg.ACCIDENT_YEAR, 4) END
    ,[L05]						= CONVERT(VARCHAR(15), NULL)
    ,[L06]						= COALESCE(CASE WHEN L06.Roll_Cnt = 1 THEN L06.EDW_Code END COLLATE SQL_Latin1_General_CP1_CI_AS, CASE WHEN L06.Roll_Cnt > 1 THEN T.L06 END, stg.L06)
    ,[L07]						= CONVERT(VARCHAR(15), COALESCE(TASLOB.L07, ol7.L07)) --T7.L07
    ,[L08]						= CONVERT(VARCHAR(15), NULL)
    ,[L09]						= CONVERT(VARCHAR(15), NULL)
    ,[L10]						= TASLOB.L10 --T7.L10
    ,[GD1]						= ISNULL(T.GD1,CASE WHEN Stg.POLICY_SOURCE = 'OBOX'THEN 'OPENBOX' ELSE NULL END)
    ---------------
    ,stg.[etl_load_dts]
    ,stg.[etl_audit_key]
FROM [SAP].[IBNR_Monthly_Final_ULAE_RI] stg
LEFT JOIN (
    SELECT DISTINCT plcy_SRC
        ,RPT_OFF_NAME
        ,DIV_NAME
        ,SUB_DEPT_CD
        ,PRO_RATA_XOL_NAME
        ,TRTY_FAC_NAME
        ,DEPT_NAME
        ,DEPT_CD
        ,ICPFLAG
        ,CONTRACT_NBR
        ,CONTRACT_REFERENCE
        ,ACTUARIALLOB
        ,SUB_DEPT_NAME
        ,FINANCIAL_LOB
        ,SUNBRANCHCODE AS T7_CODE
        ,SIF_OIF AS T8_CODE
        ,T9_CODE
        ,INSURERCODE
    FROM EDW_PREPROD.dbo.MAP_CONTRACT_EDW
    WHERE PLCY_SRC = 'OPENBOX'
        AND CNTRCT_SEC = '$NOOID'
) OBOX
    ON stg.POLICY_NUMBER COLLATE Latin1_General_CI_AI = OBOX.CONTRACT_REFERENCE
LEFT JOIN (
	SELECT dc.CONTRACT_REFERENCE
		,L07 = MIN(ida.L07)
	FROM EDW_PREPROD.assumed.FactUnderwriting fu
	INNER JOIN EDW_PREPROD.assumed.DimContract dc
		ON dc.DimContractID = fu.DimContractID
	INNER JOIN EDW_PREPROD.assumed.DimAccounting ida
		ON ida.DimAccountingID = fu.Intended_DimAccountingID
	WHERE dc.PLCY_SRC = 'OPENBOX'
	GROUP BY dc.CONTRACT_REFERENCE
	HAVING COUNT(DISTINCT ida.L07) = 1
	) ol7
	ON ol7.CONTRACT_REFERENCE = stg.POLICY_NUMBER COLLATE Latin1_General_CI_AI
LEFT JOIN EDW_PREPROD.assumed.DimContract AS C
    ON C.Contract_NBR = CASE WHEN Stg.POLICY_SOURCE = 'OBOX' THEN OBOX.CONTRACT_NBR COLLATE Latin1_General_CI_AI ELSE Stg.POLICY_NUMBER COLLATE Latin1_General_CI_AI END
        AND C.ENDDATE = CONVERT(DATE, '99991231')
LEFT JOIN EDW_Staging.dbo.TIRS_InsurerCodeMapping tim
    ON C.ReportingOffice = tim.rpt_ofc_nm
OUTER APPLY (
    SELECT DISTINCT GD1
        ,MBU
        ,L02
        ,L06
        ,T9_CODE
        ,T2_CODE
        ,--,L07
        L01
        ,L03
    FROM EDW_PREPROD.dbo.T_Code_History T
    WHERE T.Contract_NBR = stg.POLICY_NUMBER Collate Latin1_General_CI_AI
		--AND RowIsCurrent='Y'
        AND CONVERT(DATETIME, stg.[POSTING_DATE]) BETWEEN START_DATE AND END_DATE
) T
--OUTER APPLY (
--    SELECT TOP (1) L04 = M.[L4]
--    FROM DM_DataStandard.dbo.L4Mapping AS M
--    WHERE M.[AccidentYear] COLLATE Latin1_General_CI_AI = Stg.[ACCIDENT_YEAR]
--        AND M.[Source_System] COLLATE Latin1_General_CI_AI = CASE WHEN Stg.[POLICY_SOURCE] = 'OBOX' THEN 'OPENBOX' ELSE Stg.[POLICY_SOURCE] END
--    ORDER BY M.[L4]
--) L4
OUTER APPLY (
    SELECT TOP (1) L01.[edw_code]
        ,L01.[sap_code]
        ,COUNT(*) OVER (PARTITION BY L01.[sap_code]) AS [Roll_Cnt]
    FROM EDW_Staging.[fdr].[map_code_block_mapping] AS L01
    WHERE L01.[code_block_category] = 'L01'
        AND L01.[sap_code] COLLATE SQL_Latin1_General_CP1_CI_AS = Stg.[L01]
    ORDER BY L01.[edw_code]
) L01
OUTER APPLY (
    SELECT TOP (1) L03.[edw_code]
        ,L03.[sap_code]
        ,COUNT(*) OVER (PARTITION BY L03.[sap_code]) AS [Roll_Cnt]
    FROM EDW_Staging.[fdr].[map_code_block_mapping] AS L03
    WHERE L03.[code_block_category] = 'L03'
        AND L03.[sap_code] COLLATE SQL_Latin1_General_CP1_CI_AS = Stg.[L03]
    ORDER BY L03.[edw_code]
) L03
OUTER APPLY (
    SELECT TOP (1) L06.[edw_code]
        ,L06.[sap_code]
        ,COUNT(*) OVER (PARTITION BY L06.[sap_code]) AS [Roll_Cnt]
    FROM EDW_Staging.[fdr].[map_code_block_mapping] AS L06
    WHERE L06.[code_block_category] = 'L06'
        AND L06.[sap_code] COLLATE SQL_Latin1_General_CP1_CI_AS = Stg.[L06]
    ORDER BY L06.[edw_code]
) L06
OUTER APPLY (
    SELECT TOP 1 *
    FROM DM_DataStandard.TIRS.l02_L03_mapping LMAP
    WHERE 1 = 1
        AND ISNULL(NULLIF(CAST(LMAP.rpt_ofc_nm AS VARCHAR(100)), '%'), ISNULL(OBOX.RPT_OFF_NAME COLLATE DATABASE_DEFAULT, '')) = ISNULL(OBOX.RPT_OFF_NAME COLLATE DATABASE_DEFAULT, '')
        AND ISNULL(NULLIF(CAST(LMAP.DIV_NAME AS VARCHAR(100)), '%'), ISNULL(OBOX.DIV_NAME COLLATE DATABASE_DEFAULT, '')) = ISNULL(OBOX.DIV_NAME COLLATE DATABASE_DEFAULT, '')
        AND ISNULL(NULLIF(CAST(LMAP.DEPT_NAME AS VARCHAR(100)), '%'), ISNULL(OBOX.DEPT_NAME COLLATE DATABASE_DEFAULT, '')) = ISNULL(OBOX.DEPT_NAME COLLATE DATABASE_DEFAULT, '')
        AND ISNULL(NULLIF(CAST(LMAP.SUB_DEPT_NAME AS VARCHAR(100)), '%'), ISNULL(OBOX.SUB_DEPT_NAME COLLATE DATABASE_DEFAULT, '')) = ISNULL(OBOX.SUB_DEPT_NAME COLLATE DATABASE_DEFAULT, '')
        AND ISNULL(NULLIF(CAST(LMAP.YearOfAccount AS VARCHAR(100)), '%'), ISNULL(cast(C.UNDERWRITING_YEAR AS CHAR(4)), '')) = ISNULL(cast(C.UNDERWRITING_YEAR AS CHAR(4)), '')
        AND ISNULL(NULLIF(CAST(LMAP.t9 AS VARCHAR(100)), '%'), ISNULL(OBOX.t9_code COLLATE DATABASE_DEFAULT, '')) = ISNULL(OBOX.t9_code COLLATE DATABASE_DEFAULT, '')
        AND ISNULL(NULLIF(CAST(LMAP.PolicySource AS VARCHAR(100)), '%'), ISNULL(OBOX.PLCY_SRC COLLATE DATABASE_DEFAULT, '')) = ISNULL(OBOX.PLCY_SRC COLLATE DATABASE_DEFAULT, '')
    ORDER BY Priority_Key DESC
) LMAP
--loss pick
OUTER APPLY (
    SELECT TOP (1) lp.*
    FROM [DM_DataStandard].[SAP].[ztpa_loss_pick] AS lp
    WHERE lp.[Company Code] = stg.[L01]
        AND lp.[Profit Center] = ISNULL(stg.[L03], '')
        AND lp.[Business Area] IN (stg.[L06], '')
        AND lp.[Year of Account] IN (ISNULL(C.[UNDERWRITING_YEAR], 1900) COLLATE DATABASE_DEFAULT, '')
        AND lp.[Acturial Lob] IN (stg.[ACTUARIAL_LOB], '')
    ORDER BY CASE WHEN lp.[Business Area] = stg.[L06] THEN 0 ELSE 1 END
        ,CASE WHEN lp.[Year of Account] = ISNULL(C.[UNDERWRITING_YEAR], 1900) COLLATE DATABASE_DEFAULT THEN 0 ELSE 1 END
        ,CASE WHEN lp.[Acturial Lob] = stg.[ACTUARIAL_LOB] THEN 0 ELSE 1 END
) AS lp
--LEFT JOIN (
--    SELECT *
--    FROM (
--        VALUES ( '151832013','INRI','RPR0102' )
--            ,( NULL,NULL,NULL)
--    ) adj(CONTRACT_NBR, FINANCIAL_LOB, L03)
--) adj
--    ON COALESCE(adj.CONTRACT_NBR, c.CONTRACT_NBR) = c.CONTRACT_NBR

--solvency 
OUTER APPLY (
    SELECT DISTINCT SolII.solvency_II_regulatory_key
    FROM EDW_PREPROD.dbo.MAP_CONTRACT mc
    --INNER JOIN EDW_PREPROD.cognos.att_cntrct_sec cs on mc.CNTRCT_SEC = cs.OLD_BE_ID and cs.END_DATE = '12/31/9999'
    INNER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_etl solII
        ON solII.source = mc.PLCY_SRC
            AND isnull(solII.branch_name, 'Uncoded') = isnull(mc.RPT_OFF_NAME, 'Uncoded')
            AND isnull(solII.product_group_name, 'Uncoded') = isnull(mc.DIV_NAME, 'Uncoded')
            AND isnull(solII.product_department_name, 'Uncoded') = isnull(mc.DEPT_NAME, 'Uncoded')
            AND isnull(solII.product_department_code, 'Uncoded') = isnull(mc.DEPT_CD, 'Uncoded')
            AND isnull(solII.lob_name, 'Uncoded') = isnull(mc.SUB_DEPT_NAME, 'Uncoded')
            AND isnull(solII.lob_code, 'Uncoded') = isnull(mc.SUB_DEPT_CD, 'Uncoded')
            AND isnull(solII.prorata_or_xol, 'Uncoded') = isnull(mc.PRO_RATA_XOL_NAME, 'Uncoded')
            AND isnull(solII.treaty_or_fav, 'Uncoded') = isnull(mc.TRTY_FAC_NAME, 'Uncoded')
            AND isnull(solII.property_or_casualty, 'Uncoded') = isnull(CASE WHEN mc.DIV_NAME LIKE '%property%' THEN 'PROPERTY' WHEN mc.DIV_NAME LIKE '%marine%' THEN 'PROPERTY' ELSE 'CASUALTY' END, 'Uncoded')
            AND solII.assumed_or_direct = 'assumed'
            AND COALESCE(solII.InceptionFrom, TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900') <= COALESCE(TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900')
            AND COALESCE(solII.InceptionTo, TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900') >= COALESCE(TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900')
    WHERE stg.POLICY_NUMBER COLLATE Latin1_General_CI_AI = mc.CONTRACT_REFERENCE
        AND mc.END_DATE = '9999-12-31'
        AND mc.PLCY_SRC = 'OPENBOX'
) OSol2Key
OUTER APPLY (
    SELECT DISTINCT TOP 1 SolII.solvency_II_regulatory_key
        ,xlob.desc_txt
    FROM EDW_PREPROD.dbo.MAP_CONTRACT mc
    --INNER JOIN EDW_PREPROD.dbo.ATT_CNTRCT_SEC cs on mc.CNTRCT_SEC = cs.BE_ID and cs.END_DATE = '12/31/9999'
    LEFT JOIN SRC_TIRS_DB.dbo.xrf_lob_cds xlob
        ON Stg.FIN_PROD_GROUP = xlob.lob_cd
    LEFT JOIN SRC_TIRS_DB.dbo.xrf_annl_stmt_line aslob
        ON xlob.annl_stmt_key = aslob.annl_stmt_key
    INNER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_etl solII
        ON solII.source = mc.PLCY_SRC
            AND isnull(solII.branch_name, 'Uncoded') = isnull(mc.RPT_OFF_NAME, 'Uncoded')
            AND isnull(solII.product_group_name, 'Uncoded') = isnull(mc.DIV_NAME, 'Uncoded')
            AND isnull(solII.product_department_name, 'Uncoded') = isnull(mc.DEPT_NAME, 'Uncoded')
            AND isnull(solII.sub_product, 'Uncoded') = isnull(mc.SUB_DEPT_NAME, 'Uncoded')
            AND isnull(solII.lob_name, 'Uncoded') COLLATE SQL_Latin1_General_CP1_CI_AS = isnull(xlob.desc_txt, 'Uncoded')
            AND isnull(solII.prorata_or_xol, 'Uncoded') = isnull(mc.PRO_RATA_XOL_NAME, 'Uncoded')
            AND isnull(solII.treaty_or_fav, 'Uncoded') = isnull(mc.TRTY_FAC_NAME, 'Uncoded')
            AND isnull(solII.property_or_casualty, 'Uncoded') = isnull(CASE WHEN mc.DIV_NAME LIKE '%property%' THEN 'PROPERTY' WHEN mc.DIV_NAME LIKE '%marine%' THEN 'PROPERTY' ELSE 'CASUALTY' END, 'Uncoded')
            AND isnull(solII.transaction_ASLOB_code, '*') = isnull(aslob.annl_stmt_ln, '*') collate database_default
            AND isnull(solII.is_lloyds, 'Uncoded') = isnull(CASE WHEN mc.RPT_OFF_NAME LIKE '%lloyds%' THEN 'Lloyds' ELSE 'Non-Lloyds' END, 'Uncoded')
            AND solII.assumed_or_direct = 'assumed'
            AND COALESCE(solII.InceptionFrom, TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900') <= COALESCE(TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900')
            AND COALESCE(solII.InceptionTo, TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900') >= COALESCE(TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900')
    WHERE stg.POLICY_NUMBER COLLATE Latin1_General_CI_AI = mc.CONTRACT_NBR
        AND mc.END_DATE = '12/31/9999'
        AND mc.PLCY_SRC = 'TIRS'
) TSol2Key
OUTER APPLY (
    SELECT DISTINCT ASLOB
        ,L10
        ,L07
        ,ICP_CEDED_FLG
    FROM EDW_PREPROD.dbo.T_Code_History T
    WHERE (T.Contract_NBR = stg.POLICY_NUMBER Collate Latin1_General_CI_AI)
        AND T.lob_name COLLATE SQL_Latin1_General_CP1_CI_AS = TSol2Key.desc_txt
		--AND RowIsCurrent='Y'
        AND Convert(DATETIME, stg.Posting_Date) >= T.START_DATE
        AND Convert(DATETIME, stg.Posting_Date) < T.END_DATE
) TASLOB
LEFT JOIN EDW_Staging.dbo.TIRS_ActuarialLobMapping_Exceptions ame
    ON ame.CONTRACT_NBR = c.Contract_NBR
LEFT JOIN EDW_Staging.dbo.TIRS_ActuarialLobMapping alm
    ON alm.rpt_ofc_nm = C.ReportingOffice
        AND alm.division_nm = C.division_name
        AND alm.dept_nm = C.department_name
        AND alm.sub_dept_nm = C.sub_department_name
        AND alm.UNDERWRITING_YEAR = RIGHT(C.CONTRACT_NBR, 4) COLLATE DATABASE_DEFAULT
WHERE stg.POLICY_SOURCE <> 'FSCD'

