


create  
    

 VIEW [SAP].[V_IBNR_WorkTable_Monthly_Final_RI]
AS
SELECT SunPeriod						= stg.SunPeriod
    ,PolicySource						= CASE WHEN Stg.POLICY_SOURCE = 'OBOX' THEN 'OPENBOX' ELSE Stg.POLICY_SOURCE END
    ,Sun_T1_Code						= 'R'
    ,TransactionBranchCode				= ISNULL(c.branch_code, '')
    ,TransactionInsurerCode				= ISNULL(tim.InsurerCode, obox.InsurerCode)
    ,ReportingOffice					= C.ReportingOffice
    ,Sun_T2_Code						= NULLIF(COALESCE(adj.FINANCIAL_LOB, T.T2_code, obox.Financial_LOB), '') -- One to Many relationship between contract and Sun_T2_Code
    ,ActuarialLOB						= ISNULL(NULLIF(COALESCE(ame.ActuarialLob, alm.ActuarialLob, obox.actuariallob), ''),'Uncoded')
    ,YearOfAccount						= ISNULL(Stg.POLICY_YEAR, C.UNDERWRITING_YEAR)
    ,AssumedDirectFlag					= 'A'
    ,TransactionASLOB					= CONVERT(VARCHAR(100), ISNULL(TASLOB.ASLOB, '0')) -- Wait for lookup tables from SAP.
    ,AccidentYear						= CASE WHEN ISNULL(REPLACE(LTRIM(RTRIM(Stg.ACCIDENT_YEAR)),'0',''),'')='' THEN LEFT(CAST(Stg.SunPeriod AS varchar(10)),4) ELSE LEFT(Stg.ACCIDENT_YEAR,4) END
    ,OnShoreFlag						= ISNULL(c.sif_oif, 'Uncoded') COLLATE SQL_Latin1_General_CP1_CI_AS --Coalesce( CASE WHEN sif_oif.Roll_Cnt = 1 THEN sif_oif.EDW_Code END COLLATE SQL_Latin1_General_CP1_CI_AS,CASE WHEN sif_oif.Roll_Cnt > 1 THEN c.sif_oif END,stg.ONSHORE_FLAG)
    ,T9_PropCasualtyFlag				= ISNULL(T.T9_CODE, OBOX.T9_CODE)
    ,WrittenPremUSD						= NULL --RSU.WrittenPremUSD -- is wrong becuase of multiple contracts for example l01,l03, origcode
    ,UeprUSD							= NULL -- RSU.UEPRUSD
    ,EarnPremUSD						= Stg.[EARNPREM - GR.CURR]
    ,EarnCededPremUSD					= 0
    ,PaidLossUSD						= Stg.[PAIDCLAIM - GR.CURR]
    ,PaidExpUSD							= NULL --RCU.PaidExpUSD
    ,PaidLAEUSD							= stg.[PAIDLAE - GR.CURR]
    ,PaidLossCededUSD					= 0
    ,PaidExpCededUSD					= 0
    ,PaidLAECededUSD					= 0
    ,ReserveUSD							= Stg.[CLAIMRESERVE - GR.CURR]
    ,ReserveExpUSD						= NULL --RCU.ReserveExpUSD
    ,ReserveCededUSD					= 0
    ,ReserveExpCededUSD					= 0
    ,NoClaimRebatePremCreditUSD			= NULL --RSU.NoClaimRebatePremCreditUSD
    ,LossPickPercentage					= COALESCE(T2.LossPickPercent, T3.LossPickPercent, 0)
    ,ULAEPercentage						= COALESCE(T2.ULAEPercent, T3.ULAEPercent, 0)
    ,IBNR_LossPercentage				= T4.IBNR_LossPercentage
    ,IBNR_AlaePercentage				= T4.IBNR_AlaePercentage
    ,IBNR_GrossLossChange				= Stg.[IBNR_GROSSLOSSCHANGE - GR.CURR]
    ,IBNR_GrossAlaeChange				= Stg.[IBNR_GROSSALAECHANGE - GR.CURR]
    ,IBNR_CededLossChange				= 0
    ,IBNR_CededAlaeChange				= 0
    ,GrossIBNRChange					= Stg.[GROSSIBNRCHANGE - GR.CURR]
    ,CededIBNRChange					= 0
    ,Accrued_GrossIBNR					= COALESCE(T2.LossPickPercent, T3.LossPickPercent, 0) * Stg.[EARNPREM - GR.CURR]
    ,Accrued_CededIBNR					= NULL
    ,LossPickPercentageCeded			= COALESCE(T2.LossPickPercentCeded, T3.LossPickPercentCeded, 0)
    ,TransactionICP						= CASE WHEN Year(C.UNDERWRITING_YEAR) >= 2025
											AND C.ReportingOffice IN ('Swiss Operating Co.')
											AND ISNULL(T.MBU, 'LYC') = 'SWC'
											AND Coalesce(CASE WHEN L01.Roll_Cnt = 1 THEN L01.EDW_Code END COLLATE SQL_Latin1_General_CP1_CI_AS, CASE WHEN L01.Roll_Cnt > 1 THEN T.L01 END, Stg.L01) = 'SOC'
											AND Coalesce(CASE WHEN L03.Roll_Cnt = 1 THEN L03.EDW_Code END COLLATE SQL_Latin1_General_CP1_CI_AS, CASE WHEN L03.Roll_Cnt > 1 THEN T.L03 END, stg.L03) <> 'RPR0203' THEN CONVERT(NUMERIC(18, 4), 0) ELSE ISNULL(ICP.LossICP, 0.0) END
    ,Sol2Key							= ISNULL(OSol2Key.solvency_II_regulatory_key, TSol2Key.solvency_II_regulatory_key) --T7.solvency_II_regulatory_key
    ,LloydsFlag							= IIF(tim.insurercode IN ('LSL', 'LSS'), 1, 0)
    ,ContractNumber						= ISNULL(OBOX.CONTRACT_NBR, Stg.POLICY_NUMBER)
    ,WrittenPremOrig					= NULL --RSU.WrittenPremOrig
    ,UeprOrig							= NULL --RSU.UEPROrig
    ,EarnPremOrig						= Stg.[EARNPREM - TR.CURR]
    ,EarnCededPremOrig					= 0
    ,PaidLossOrig						= Stg.[PAIDCLAIM - TR.CURR]
    ,PaidExpOrig						= NULL --RCU.PaidExpOrig
    ,PaidLAEOrig						= stg.[PAIDLAE - TR.CURR]
    ,PaidLossCededOrig					= 0
    ,PaidExpCededOrig					= 0
    ,PaidLAECededOrig					= 0
    ,ReserveOrig						= stg.[CLAIMRESERVE - TR.CURR]
    ,ReserveExpOrig						= NULL --RCU.ReserveExpOrig
    ,ReserveCededOrig					= 0
    ,ReserveExpCededOrig				= 0
    ,NoClaimRebatePremCreditOrig		= NULL --RSU.NoClaimRebatePremCreditOrig
    ,IBNR_GrossLossChangeOrig			= stg.[IBNR_GROSSLOSSCHANGE - TR.CURR]
    ,IBNR_GrossAlaeChangeOrig			= stg.[IBNR_GROSSALAECHANGE - TR.CURR]
    ,IBNR_CededLossChangeOrig			= 0
    ,IBNR_CededAlaeChangeOrig			= 0
    ,GrossIBNRChangeOrig				= stg.[GROSSIBNRCHANGE - TR.CURR]
    ,CededIBNRChangeOrig				= 0
    ,Accrued_GrossIBNROrig				= COALESCE(T2.LossPickPercent, T3.LossPickPercent, 0) * Stg.[EARNPREM - TR.CURR]
    ,Accrued_CededIBNROrig				= NULL
    ,OrigCurCode						= stg.ORIG_CUR_CODE
    ,MBU								= ISNULL(T.MBU,CASE WHEN Stg.POLICY_SOURCE = 'OBOX'THEN 'LYC' ELSE NULL END)
    ,L01								= Coalesce(CASE WHEN L01.Roll_Cnt = 1 THEN L01.EDW_Code END COLLATE SQL_Latin1_General_CP1_CI_AS, CASE WHEN L01.Roll_Cnt > 1 THEN T.L01 END, Stg.L01)
    ,L02								= ISNULL(T.L02, LMAP.L02)
    ,L03								= Coalesce(CASE WHEN L03.Roll_Cnt = 1 THEN L03.EDW_Code END COLLATE SQL_Latin1_General_CP1_CI_AS, CASE WHEN L03.Roll_Cnt > 1 THEN T.L03 END, stg.L03)
    ,L04								=  CASE WHEN ISNULL(REPLACE(LTRIM(RTRIM(Stg.L04)),'0',''),'')='' THEN LEFT(CAST(Stg.SunPeriod AS varchar(10)),4) ELSE LEFT(Stg.L04,4) END
	,L05								= CONVERT(VARCHAR(15), NULL)
    ,L06								= Coalesce(CASE WHEN L06.Roll_Cnt = 1 THEN L06.EDW_Code END COLLATE SQL_Latin1_General_CP1_CI_AS, CASE WHEN L06.Roll_Cnt > 1 THEN T.L06 END, stg.L06)
    ,L07								= CONVERT(VARCHAR(15), TASLOB.L07) --T7.L07
    ,L08								= CONVERT(VARCHAR(15), NULL)
    ,L09								= CONVERT(VARCHAR(15), NULL)
    ,L10								= COALESCE(TASLOB.L10,'') --T7.L10
    ,GD1								= ISNULL(T.GD1,CASE WHEN Stg.POLICY_SOURCE = 'OBOX'THEN 'OPENBOX' ELSE NULL END)
    ,RPTCURR1_CD						= ISNULL(T.RPTCURR1_CD, 'GBP')
    ,RPTCURR2_CD						= ISNULL(T.RPTCURR2_CD, '')
    ,CatCode							= CONVERT(VARCHAR(15),  '')
    ,ibnrwmfr_id						= NULL
    ,insert_date						= Getdate()
    ,ParticipantCode					= stg.PARTICIPANT_ID
    ,CededContractNbr					= NULL
    ,lob_name							= ISNULL(TSol2Key.desc_txt, 'N/A')
    ,[etl_load_dts]
    ,[etl_audit_key]
--SELECT RSU.*
FROM Sandbox.SAP.stg_IBNR_Monthly_Final_RI_SAP_7 stg
OUTER APPLY (
    SELECT TOP (1) L6_Name
    FROM DM_DataStandard.dbo.DirectL6Mapping L6
    WHERE Stg.L06 = L6.L6 COLLATE Latin1_General_CI_AI
    ORDER BY L6_Name
) L6
OUTER APPLY (
    SELECT TOP (1) edw_code
        ,sap_code
        ,Count(sap_code) OVER (PARTITION BY sap_code) AS Roll_Cnt
    FROM EDW_Staging.[fdr].[map_code_block_mapping] L01
    WHERE code_block_category = 'sif_oif'
        AND Stg.ONSHORE_FLAG = L01.sap_code Collate SQL_Latin1_General_CP1_CI_AS
    ORDER BY edw_code
) sif_oif
OUTER APPLY (
    SELECT TOP (1) edw_code
        ,sap_code
        ,Count(sap_code) OVER (PARTITION BY sap_code) AS Roll_Cnt
    FROM EDW_Staging.[fdr].[map_code_block_mapping] L01
    WHERE code_block_category = 'L01'
        AND Stg.L01 = L01.sap_code Collate SQL_Latin1_General_CP1_CI_AS
    ORDER BY edw_code
) L01
OUTER APPLY (
    SELECT TOP (1) edw_code
        ,sap_code
        ,Count(sap_code) OVER (PARTITION BY sap_code) AS Roll_Cnt
    FROM EDW_Staging.[fdr].[map_code_block_mapping] L01
    WHERE code_block_category = 'L03'
        AND Stg.L03 = L01.sap_code Collate SQL_Latin1_General_CP1_CI_AS
    ORDER BY edw_code
) L03
OUTER APPLY (
    SELECT TOP (1) edw_code
        ,sap_code
        ,Count(sap_code) OVER (PARTITION BY sap_code) AS Roll_Cnt
    FROM EDW_Staging.[fdr].[map_code_block_mapping] L01
    WHERE code_block_category = 'L06'
        AND Stg.L06 = L01.sap_code Collate SQL_Latin1_General_CP1_CI_AS
    ORDER BY edw_code
) L06
OUTER APPLY (
    SELECT TOP 1 edw_code
        ,sap_code
        ,Count(sap_code) OVER (PARTITION BY sap_code) AS Roll_Cnt
    FROM EDW_Staging.[fdr].[map_code_block_mapping] L01
    WHERE code_block_category = 'currency_code'
        AND Stg.ORIG_CUR_CODE = L01.sap_code Collate SQL_Latin1_General_CP1_CI_AS
    ORDER BY edw_code
) Cur
LEFT JOIN EDW_PREPROD.assumed.DimContract C
    ON (
            Stg.POLICY_NUMBER Collate Latin1_General_CI_AI = C.Contract_NBR
            OR Stg.POLICY_NUMBER Collate Latin1_General_CI_AI = c.CONTRACT_REFERENCE
        )
        AND C.ENDDATE = '12/31/9999'
LEFT JOIN EDW_Staging.dbo.TIRS_InsurerCodeMapping tim
    ON C.ReportingOffice = tim.rpt_ofc_nm
LEFT JOIN EDW_Staging.dbo.TIRS_ActuarialLobMapping alm
    ON alm.rpt_ofc_nm = C.ReportingOffice
        AND alm.division_nm = C.division_name
        AND alm.dept_nm = C.department_name
        AND alm.sub_dept_nm = C.sub_department_name
        AND alm.UNDERWRITING_YEAR = RIGHT(C.CONTRACT_NBR, 4) COLLATE DATABASE_DEFAULT
LEFT JOIN EDW_Staging.dbo.TIRS_ActuarialLobMapping_Exceptions ame
    ON ame.CONTRACT_NBR = c.Contract_NBR
OUTER APPLY (
    SELECT DISTINCT RPTCURR2_CD
        ,RPTCURR1_CD
        ,GD1
        ,MBU
        ,L02
        ,L06
        ,T9_CODE
        ,T2_CODE
        ,L01 --,solvency_II_regulatory_key,L07,L10
        ,L03
    FROM EDW_PREPROD.dbo.T_Code_History T
    WHERE (T.Contract_NBR = stg.POLICY_NUMBER Collate Latin1_General_CI_AI)
		--AND RowIsCurrent='Y'
        AND Convert(DATETIME, stg.[POSTING_DATE]) >= T.START_DATE
        AND Convert(DATETIME, stg.[POSTING_DATE]) < T.END_DATE
) T
LEFT JOIN (
    SELECT *
    FROM (
        VALUES ('151832013','INRI','RPR0102')
            --,(NULL, NULL ,NULL)
    ) adj(CONTRACT_NBR, FINANCIAL_LOB, L03)
) adj
    ON COALESCE(adj.CONTRACT_NBR, c.CONTRACT_NBR) = c.CONTRACT_NBR
OUTER APPLY (
    SELECT TOP (1) *
    FROM IBNR.dbo.LossPick T2
    WHERE T2.LossPickSource = 'TIRS'
        AND Left(stg.[POSTING_DATE], 4) + '-' + RIGHT(LEFT(stg.[POSTING_DATE], 6), 2) + '-' + '01' BETWEEN t2.LossPickStartDate
            AND t2.LossPickEndDate -- if its a topside from a prior year use that decembers loss pick else use the @reg_date
        AND (
            (
                Tim.InsurerCode = T2.InsurerCode collate database_default
                AND c.branch_code = T2.LossPickT7Code collate database_default
                AND NULLIF(COALESCE(adj.FINANCIAL_LOB, T.T2_code), '') = T2.LossPickT2Code collate DATABASE_DEFAULT
            )
            OR (
                T.L01 = T2.L01 collate DATABASE_DEFAULT
                AND T.l03 = T2.L03 COLLATE DATABASE_DEFAULT
                AND T.l06 = t2.L06 collate DATABASE_DEFAULT
            )
        )
        AND IIF(tim.insurercode IN ('LSL', 'LSS'), 1, 0) = 0
        AND NOT C.ReportingOffice = 'FIRV'
    ORDER BY T2.LossPickID DESC
) T2
OUTER APPLY (
    SELECT TOP (1) *
    FROM IBNR.dbo.LossPick T2
    WHERE T2.LossPickSource = 'LLOYDS'
        AND Left(stg.[POSTING_DATE], 4) + '-' + RIGHT(LEFT(stg.[POSTING_DATE], 6), 2) + '-' + '01' BETWEEN t2.LossPickStartDate
            AND t2.LossPickEndDate -- find the active loss pick for the period the AT is being run for
        AND (
            (
                ISNULL(Stg.POLICY_YEAR, C.UNDERWRITING_YEAR) = T2.YearOfAccount
                AND NULLIF(COALESCE(adj.FINANCIAL_LOB, T.T2_code), '') = T2.LossPickT2Code collate database_default
                AND T.T9_CODE = T2.PropCasFlag collate database_default
                AND Tim.InsurerCode = T2.InsurerCode collate database_default
                AND c.branch_code = T2.Losspickt7code collate database_default
            )
            OR (
                ISNULL(Stg.POLICY_YEAR, C.UNDERWRITING_YEAR) = T2.YearOfAccount
                AND T.L01 = T2.L01 collate database_default
                AND T.l03 = T2.L03 collate database_default
                AND T.l06 = t2.L06 collate database_default
            )
        )
        AND IIF(tim.insurercode IN ('LSL', 'LSS'), 1, 0) = 1
        AND NOT C.ReportingOffice = 'FIRV'
    ORDER BY T2.LossPickID DESC
) T3
OUTER APPLY (
    SELECT DISTINCT SolII.solvency_II_regulatory_key
    FROM EDW_PREPROD.dbo.MAP_CONTRACT mc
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
    SELECT DISTINCT SolII.solvency_II_regulatory_key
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
OUTER APPLY (
    SELECT DISTINCT ASLOB
        ,L10
        ,L07
        ,ICP_CEDED_FLG
    FROM EDW_PREPROD.dbo.T_Code_History T
    WHERE (T.Contract_NBR = stg.POLICY_NUMBER Collate Latin1_General_CI_AI)
        AND T.lob_name COLLATE SQL_Latin1_General_CP1_CI_AS = TSol2Key.desc_txt
		--AND RowIsCurrent='Y'
        AND Convert(DATETIME, stg.[POSTING_DATE]) >= T.START_DATE
        AND Convert(DATETIME, stg.[POSTING_DATE]) < T.END_DATE
) TASLOB
LEFT JOIN DM_DataStandard.tirs.LegalEntity L
    ON C.ReportingOffice = L.rpt_ofc_nm
        AND Stg.POLICY_SOURCE = 'TIRS'
OUTER APPLY EDW_PREPROD..GET_TIRS_ICP(IIF(CASE WHEN Stg.POLICY_SOURCE = 'OBOX' THEN 'OPENBOX' ELSE Stg.POLICY_SOURCE END = 'openbox', 'AWAL', L.insurercode), C.ReportingOffice, C.UNDERWRITING_YEAR, TASLOB.ICP_CEDED_FLG) ICP
OUTER APPLY (
    SELECT IBNR_LossPercentage = T2.LossPercent
        ,IBNR_AlaePercentage = T2.AlaePercent
    FROM IBNR.dbo.LossPickTirsASLOB T2
    WHERE TASLOB.L10 = T2.ASLOB COLLATE database_default
        AND T2.EndPeriod = '9999/12'
        AND T.mbu = 'USC'
        AND NOT C.ReportingOffice = 'FIRV'
) T4
WHERE stg.POLICY_SOURCE <> 'FSCD'

