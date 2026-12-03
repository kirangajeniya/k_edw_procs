
CREATE
    

 VIEW [SAP].[v_stg_IBNR_Monthly_Final_ULAE_RI_DmMuza]
AS
SELECT [SunPeriod] = CONCAT (
        YEAR([POSTING_DATE])
        ,FORMAT(MONTH([POSTING_DATE]), '000')
    )
    ,[PolicySource] = CASE WHEN Stg.POLICY_SOURCE = 'OBOX' THEN 'OPENBOX' ELSE Stg.POLICY_SOURCE END
    ,[ContractNumber] = ISNULL(OBOX.CONTRACT_NBR, COALESCE(NULLIF(TRIM([CHILD_POLICY_NUMBER]), ''), [POLICY_NUMBER]))
    ,[ReportingOffice] = C.ReportingOffice -- derived
    ,[ActuarialLob] = [ACTUARIAL_LOB]
    ,[Sun_T1_Code] = 'R' -- derived. it's unique value for [dbo].[IBNR_Monthly_Final_ULAE_RI]
    ,[Sun_T2_Code] = NULLIF(COALESCE(adj.FINANCIAL_LOB, T.T2_code, obox.Financial_LOB), '') -- derived-- no need, confirmed with Sekhar 
    ,[Sun_T8_Code] = CONVERT(VARCHAR(15), NULL) -- no need, confirmed with Sekhar
    ,[T9_PropCasualtyFlag] = ISNULL(T.T9_CODE, OBOX.T9_CODE) -- derived
    ,[TransactionInsurerCode] = ISNULL(tim.InsurerCode, obox.InsurerCode) -- derived
    ,[TransactionBranchCode] = ISNULL(c.branch_code, '') --L6.L6_Name          -- derived
    ,[AccidentYear] = LEFT(NULLIF(Stg.[ACCIDENT_YEAR], '0000'), 4)
    ,[YearOfAccount] = ISNULL(C.UNDERWRITING_YEAR, 1900) -- derived
    ,[TransactionICP] = CASE WHEN Year(C.UNDERWRITING_YEAR) >= 2025
            AND C.ReportingOffice IN ('Swiss Operating Co.')
            AND ISNULL(T.MBU, 'LYC') = 'SWC'
            AND Coalesce(L01.EDW_Code COLLATE SQL_Latin1_General_CP1_CI_AS, T.L01, Stg.L01) = 'SOC'
            AND Coalesce(L03.EDW_Code COLLATE SQL_Latin1_General_CP1_CI_AS, T.L03, stg.L03) <> 'RPR0203' THEN CONVERT(NUMERIC(18, 4), 0) ELSE 0 END --ISNULL(ICP.LossICP, 0.0) END
    --CONVERT(decimal(38, 12), [TRANSACTION ICP%])
    ,[TransactionASLOB] = COALESCE(NULLIF(LTRIM(RTRIM(stg.[TRANSACTION_ASLOB])), ''), ISNULL(TASLOB.ASLOB COLLATE SQL_Latin1_General_CP1_CI_AS, '0')) --ISNULL(stg.[TRANSACTION_ASLOB],)
    ,[OnShoreFlag] = ISNULL(c.sif_oif, 'Uncoded') COLLATE SQL_Latin1_General_CP1_CI_AS -- no column to map
    ,[Sol2Key] = ISNULL(OSol2Key.solvency_II_regulatory_key, TSol2Key.solvency_II_regulatory_key)
    ,[LloydsFlag] = IIF(tim.insurercode IN ('LSL', 'LSS'), 1, 0) --derived
    ,[GrossIBNR_ITD] = CONVERT(DECIMAL(38, 12), [GROSSIBNR_ITD - GR CURR])
    ,[ITD_ReserveUSD] = CONVERT(DECIMAL(38, 12), [ITD_RESERVE - GR CURR])
    ,[ITD_ReserveExpUSD] = CONVERT(DECIMAL(38, 12), '-1') -- no column to map, derived from CLAIM in SP
    ,[ULAEPercent] = lp.[ULAE Percent] -- derived from XL table in SP
    ,[ULAE_AMT] = CONVERT(DECIMAL(38, 12), [ULAE_AMT - GR CURR])
    ,[ULAE_AMT_ICP_VERSION] = CONVERT(DECIMAL(38, 12), [ULAE_AMT_ICP_VERSION - GR CURR])
    ,[GROSS_ALAE_AMT_ITD] = CONVERT(DECIMAL(38, 12), [IBNR_GROSSLAECHANGE - GR CURR])
    ,[GROSS_NON_ALAE_AMT_ITD] = CONVERT(DECIMAL(38, 12), [IBNR_GROSSLOSSCHANGE - GR CURR])
    ,[AlaePercent] = lp.[Alae Percent]
    ,[AdhocAllocationFlag] = CONVERT(VARCHAR(15), NULL)
    ,[GrossIBNR_ITD_Orig] = CONVERT(DECIMAL(38, 12), [GROSSIBNR_ITD - TR CURR])
    ,[ITD_ReserveOrig] = CONVERT(DECIMAL(38, 12), [ITD_RESERVE - TR CURR])
    ,[ITD_ReserveExpOrig] = CONVERT(DECIMAL(38, 12), '-1') -- no column to map, derived from CLAIM in SP
    ,[ULAE_AMT_Orig] = CONVERT(DECIMAL(38, 12), [ULAE_AMT - TR CURR])
    ,[ULAE_AMT_ICP_VERSION_Orig] = CONVERT(DECIMAL(38, 12), [ULAE_AMT_ICP_VERSION - TR CURR])
    ,[GROSS_ALAE_AMT_ITD_Orig] = CONVERT(DECIMAL(38, 12), [IBNR_GROSSLAECHANGE - TR CURR])
    ,[GROSS_NON_ALAE_AMT_ITD_Orig] = CONVERT(DECIMAL(38, 12), [IBNR_GROSSLOSSCHANGE - TR CURR])
    ,[OrigCurCode] = [ORIG_CURR_CODE]
    ,[MBU] = ISNULL(T.MBU, 'LYC') -- derived
    ,[L01] = Coalesce(L01.EDW_Code COLLATE SQL_Latin1_General_CP1_CI_AS, T.L01, Stg.L01)
    ,[L02] = ISNULL(T.L02, LMAP.L02) -- no need
    ,[L03] = Coalesce(L03.EDW_Code COLLATE SQL_Latin1_General_CP1_CI_AS, T.L03, stg.L03)
    ,[L04] = L4.L04 --LEFT(NULLIF(Stg.[ACCIDENT_YEAR], '0000'), 4)  
    ,[L05] = CONVERT(VARCHAR(15), NULL)
    ,[L06] = Coalesce(L06.EDW_Code COLLATE SQL_Latin1_General_CP1_CI_AS, T.L06, stg.L06)
    ,[L07] = CONVERT(VARCHAR(15), TASLOB.L07) --T7.L07
    ,[L08] = CONVERT(VARCHAR(15), NULL)
    ,[L09] = CONVERT(VARCHAR(15), NULL)
    ,[L10] = TASLOB.L10 --T7.L10
    ,[GD1] = ISNULL(T.GD1, 'OPENBOX')
    ---------------
    ,stg.[etl_load_dts]
    ,stg.[etl_audit_key]
    ,stg.[etl_row_status]
    ,stg.[etl_source_row]
    ,stg.[etl_row_hash]
FROM [IBNR].[SAP].[stg_IBNR_Monthly_Final_ULAE_RI] stg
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
        ,contract_NBR
        ,Contract_Reference
        ,actuariallob
        ,sub_dept_name
        ,Financial_LOB
        ,SunBranchCode AS t7_code
        ,SIF_OIF AS T8_CODE
        ,t9_code
        ,insurercode
    FROM edw_preprod.dbo.MAP_CONTRACT_EDW
    WHERE plcy_SRC = 'OPENBOX'
        AND CNTRCT_SEC = '$NOOID'
) OBOX
    ON stg.POLICY_NUMBER COLLATE Latin1_General_CI_AI = OBOX.CONTRACT_REFERENCE
LEFT JOIN EDW_PREPROD.assumed.DimContract C ON c.Contract_NBR = COALESCE(OBOX.CONTRACT_NBR COLLATE database_default, Stg.POLICY_NUMBER COLLATE database_default) and C.ENDDATE = '12/31/9999'
LEFT JOIN EDW_Staging.dbo.TIRS_InsurerCodeMapping tim
    ON C.ReportingOffice = tim.rpt_ofc_nm
LEFT JOIN (
    SELECT GD1= CASE WHEN COUNT(DISTINCT GD1)=1 THEN MAX(GD1) END
        ,MBU = CASE WHEN COUNT(DISTINCT MBU)=1 THEN MAX(MBU) END
        ,L02 = CASE WHEN COUNT(DISTINCT L02)=1 THEN MAX(L02) END
        ,L06 = CASE WHEN COUNT(DISTINCT L06)=1 THEN MAX(L06) END
        ,T9_CODE = CASE WHEN COUNT(DISTINCT T9_CODE)=1 THEN MAX(T9_CODE) END
        ,T2_CODE = CASE WHEN COUNT(DISTINCT T2_CODE)=1 THEN MAX(T2_CODE) END
		,L01 = CASE WHEN COUNT(DISTINCT L01)=1 THEN MAX(L01) END
        ,L03 = CASE WHEN COUNT(DISTINCT L03)=1 THEN MAX(L03) END
		,Contract_NBR
    FROM EDW_PREPROD.dbo.T_Code_History T
    WHERE  END_DATE = '9999-12-31'
	group by Contract_NBR
) T on T.Contract_NBR = stg.POLICY_NUMBER Collate Latin1_General_CI_AI
        
/*OUTER APPLY
		( SELECT TOP 1 GD1 FROM
		DM_DataStandard.sap.Source_System SS WHERE Stg.POLICY_SOURCE = SS.source_system )SS
	*/
--OUTER APPLY (
--    SELECT TOP 1 L6_Name
--    FROM DM_DataStandard.dbo.DirectL6Mapping L6
--    WHERE Stg.L06 = L6.L6 COLLATE Latin1_General_CI_AI
--) L6
OUTER APPLY (
    SELECT TOP 1 L04 = L4
    FROM DM_DataStandard.dbo.L4Mapping L4
    WHERE Stg.[ACCIDENT_YEAR] = L4.[AccidentYear] COLLATE Latin1_General_CI_AI
        AND (
            (
                Stg.POLICY_SOURCE <> 'OBOX'
                AND Stg.POLICY_SOURCE = L4.Source_System COLLATE Latin1_General_CI_AI
            )
            OR (
                Stg.POLICY_SOURCE = 'OBOX'
                AND 'OPENBOX' = L4.Source_System Collate Latin1_General_CI_AI
            )
        )
	order by [Priority_Key]
) L4
LEFT JOIN (
    SELECT edw_code =  CASE WHEN COUNT(DISTINCT edw_code) = 1 THEN MAX(edw_code) END
        ,sap_code
    FROM EDW_Staging.[fdr].[map_code_block_mapping] L01
    WHERE code_block_category = 'L01'
	GROUP BY sap_code
) L01 ON Stg.L01 = L01.sap_code Collate SQL_Latin1_General_CP1_CI_AS
LEFT JOIN (
    SELECT  edw_code =  CASE WHEN COUNT(DISTINCT edw_code) = 1 THEN MAX(edw_code) END
        ,sap_code
    FROM EDW_Staging.[fdr].[map_code_block_mapping] L01
    WHERE code_block_category = 'L03'
	GROUP BY sap_code
        
) L03 ON Stg.L03 = L03.sap_code Collate SQL_Latin1_General_CP1_CI_AS
LEFT JOIN (
    SELECT edw_code = CASE WHEN COUNT(DISTINCT edw_code) = 1 THEN MAX(edw_code) END
        ,sap_code
    FROM EDW_Staging.[fdr].[map_code_block_mapping] L01
    WHERE code_block_category = 'L06'
	group by sap_code
) L06 ON Stg.L06 = L06.sap_code Collate SQL_Latin1_General_CP1_CI_AS
OUTER APPLY (
    SELECT TOP (1) *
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
LEFT JOIN [DM_DataStandard].[SAP].[ztpa_loss_pick] lp   
    ON lp.[Company Code] = stg.[L01]   
        AND lp.[Profit Center] = ISNULL(stg.[L03], '')   
        AND (
            lp.[Business Area] = stg.L06
            OR lp.[Business Area] = ''
        )   
        AND (
            lp.[Year of Account] = ISNULL(C.UNDERWRITING_YEAR, 1900) collate database_default
            OR lp.[Year of Account] = ''
        )   
        AND (
            lp.[Acturial Lob] = stg.ACTUARIAL_LOB
            OR lp.[Acturial Lob] = ''
        )
LEFT JOIN (
    SELECT *
    FROM (
        VALUES (
            '151832013'
            ,'INRI'
            ,'RPR0102'
        )
            ,(
            NULL
            ,NULL
            ,NULL
        )
    ) adj(CONTRACT_NBR, FINANCIAL_LOB, L03)
) adj
    ON COALESCE(adj.CONTRACT_NBR, c.CONTRACT_NBR) = c.CONTRACT_NBR
--solvency 
OUTER APPLY (
    SELECT TOP (1) SolII.solvency_II_regulatory_key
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
	ORDER BY START_DATE DESC
) OSol2Key
OUTER APPLY (
    SELECT TOP (1) SolII.solvency_II_regulatory_key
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
	ORDER BY START_DATE DESC
) TSol2Key
OUTER APPLY (
    SELECT TOP (1) ASLOB
        ,L10
        ,L07
        ,ICP_CEDED_FLG
    FROM EDW_PREPROD.dbo.T_Code_History T
    WHERE (T.Contract_NBR = stg.POLICY_NUMBER Collate Latin1_General_CI_AI)
        AND T.lob_name COLLATE SQL_Latin1_General_CP1_CI_AS = TSol2Key.desc_txt
        AND Convert(DATETIME, stg.Posting_Date) >= T.START_DATE
        AND Convert(DATETIME, stg.Posting_Date) < T.END_DATE
	order by t.START_DATE DESC
) TASLOB
WHERE stg.POLICY_SOURCE <> 'FSCD'

