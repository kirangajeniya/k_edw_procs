--select count(*) from  [SAP].[v_stg_IBNR_Monthly_Final_ULAE_RI_DP]
--select count(*) from  IBNR.[SAP].[v_stg_IBNR_Monthly_Final_ULAE_RI]
--AS

CREATE    VIEW [SAP].[v_stg_IBNR_Monthly_Final_ULAE_RI_DP]
AS

--WITH L04_Derived AS
--(
--    SELECT
--        s.Policy_Number,
--        Derived_L04 = L4Map.L04
--    FROM IBNR.SAP.stg_IBNR_Monthly_Final_ULAE_RI AS s

--    OUTER APPLY
--    (
--        SELECT TOP (1)
--            L04 = lm.L4
--        FROM DM_DataStandard.dbo.L4Mapping AS lm
--        WHERE
--            s.ACCIDENT_YEAR COLLATE Latin1_General_CI_AI
--                = lm.AccidentYear COLLATE Latin1_General_CI_AI
--            AND
--            (
--                (
--                    s.POLICY_SOURCE <> 'OBOX'
--                    AND s.POLICY_SOURCE COLLATE Latin1_General_CI_AI
--                        = lm.Source_System COLLATE Latin1_General_CI_AI
--                )
--                OR
--                (
--                    s.POLICY_SOURCE = 'OBOX'
--                    AND 'OPENBOX' COLLATE Latin1_General_CI_AI
--                        = lm.Source_System COLLATE Latin1_General_CI_AI
--                )
--            )
--    ) AS L4Map

--    WHERE s.POLICY_SOURCE <> 'FSCD'
--),
--L04_Rollup AS
--(
--    SELECT
--        Policy_Number,

--        L04_Value =
--            MAX
--            (
--                CASE
--                    WHEN NULLIF(LTRIM(RTRIM(Derived_L04)), '') IS NOT NULL
--                     AND LTRIM(RTRIM(Derived_L04)) <> '0000'
--                    THEN Derived_L04
--                END
--            ),

--        L04_Cnt =
--            COUNT
--            (
--                DISTINCT
--                CASE
--                    WHEN NULLIF(LTRIM(RTRIM(Derived_L04)), '') IS NOT NULL
--                     AND LTRIM(RTRIM(Derived_L04)) <> '0000'
--                    THEN Derived_L04
--                END
--            )
--    FROM L04_Derived
--    GROUP BY Policy_Number
--)


SELECT [SunPeriod]                   = CONCAT(YEAR([POSTING_DATE]), FORMAT(MONTH([POSTING_DATE]), '000'))
     , [PolicySource]                = CASE WHEN Stg.POLICY_SOURCE='OBOX' THEN 'OPENBOX' ELSE Stg.POLICY_SOURCE END
     , [ContractNumber]              = ISNULL(OBOX.CONTRACT_NBR, COALESCE(NULLIF(TRIM([CHILD_POLICY_NUMBER]), ''), stg.[POLICY_NUMBER]))
     , [ReportingOffice]             = C.ReportingOffice                              -- derived
     , [ActuarialLob]                = [ACTUARIAL_LOB]
     , [Sun_T1_Code]                 = 'R'                                            -- derived. it's unique value for [dbo].[IBNR_Monthly_Final_ULAE_RI]
     , [Sun_T2_Code]                 = NULLIF(COALESCE(adj.FINANCIAL_LOB, T.T2_code,obox.Financial_LOB), '') -- derived-- no need, confirmed with Sekhar 
     , [Sun_T8_Code]				 = CONVERT(varchar(15),null)					  -- no need, confirmed with Sekhar
     , [T9_PropCasualtyFlag]         = ISNULL(T.T9_CODE,OBOX.T9_CODE)                 -- derived
     , [TransactionInsurerCode]      = ISNULL(tim.InsurerCode,obox.InsurerCode)       -- derived
     , [TransactionBranchCode]       = ISNULL(c.branch_code,'') --L6.L6_Name          -- derived
     , [AccidentYear]                = LEFT(NULLIF(Stg.[ACCIDENT_YEAR], '0000'), 4)
     , [YearOfAccount]               = ISNULL(C.UNDERWRITING_YEAR, 1900)              -- derived
     , [TransactionICP]              = CASE WHEN Year(C.UNDERWRITING_YEAR) >= 2025
										AND C.ReportingOffice IN ('Swiss Operating Co.')
										AND ISNULL(T.MBU,'LYC') = 'SWC'
										AND Coalesce( CASE WHEN L01.Roll_Cnt = 1 THEN L01.EDW_Code END COLLATE SQL_Latin1_General_CP1_CI_AS,CASE WHEN L01.Roll_Cnt > 1 THEN T.L01 END, Stg.L01) = 'SOC'
										AND Coalesce( CASE WHEN L03.Roll_Cnt = 1 THEN L03.EDW_Code END COLLATE SQL_Latin1_General_CP1_CI_AS,CASE WHEN L03.Roll_Cnt > 1 THEN T.L03 END,stg.L03) <> 'RPR0203'
										THEN CONVERT(NUMERIC(18, 4), 0) ELSE 0 END --ISNULL(ICP.LossICP, 0.0) END
										--CONVERT(decimal(38, 12), [TRANSACTION ICP%])
     , [TransactionASLOB]            = COALESCE(NULLIF(LTRIM(RTRIM(stg.[TRANSACTION_ASLOB])),''),ISNULL(TASLOB.ASLOB  COLLATE SQL_Latin1_General_CP1_CI_AS,'0'))--ISNULL(stg.[TRANSACTION_ASLOB],)
     , [OnShoreFlag]                 = ISNULL(c.sif_oif,'Uncoded') COLLATE SQL_Latin1_General_CP1_CI_AS                                         -- no column to map
     , [Sol2Key]                     = ISNULL(OSol2Key.solvency_II_regulatory_key, TSol2Key.solvency_II_regulatory_key)
     , [LloydsFlag]                  = IIF(tim.insurercode IN ( 'LSL', 'LSS' ), 1, 0) --derived
     , [GrossIBNR_ITD]               = CONVERT(decimal(38, 12), [GROSSIBNR_ITD - GR CURR])
     , [ITD_ReserveUSD]              = CONVERT(decimal(38, 12), [ITD_RESERVE - GR CURR])
     , [ITD_ReserveExpUSD]           = CONVERT(decimal(38, 12), '-1')                 -- no column to map, derived from CLAIM in SP
     , [ULAEPercent]                 = lp.[ULAE Percent]                -- derived from XL table in SP
     , [ULAE_AMT]                    = CONVERT(decimal(38, 12), [ULAE_AMT - GR CURR])
     , [ULAE_AMT_ICP_VERSION]        = CONVERT(decimal(38, 12), [ULAE_AMT_ICP_VERSION - GR CURR])
     , [GROSS_ALAE_AMT_ITD]          = CONVERT(decimal(38, 12), [IBNR_GROSSLAECHANGE - GR CURR])
     , [GROSS_NON_ALAE_AMT_ITD]      = CONVERT(decimal(38, 12), [IBNR_GROSSLOSSCHANGE - GR CURR])
	 , [AlaePercent]				 = lp.[Alae Percent]
     , [AdhocAllocationFlag]		 = CONVERT(varchar(15),null)
     , [GrossIBNR_ITD_Orig]          = CONVERT(decimal(38, 12), [GROSSIBNR_ITD - TR CURR])
     , [ITD_ReserveOrig]             = CONVERT(decimal(38, 12), [ITD_RESERVE - TR CURR])
     , [ITD_ReserveExpOrig]          = CONVERT(decimal(38, 12), '-1')                 -- no column to map, derived from CLAIM in SP
     , [ULAE_AMT_Orig]               = CONVERT(decimal(38, 12), [ULAE_AMT - TR CURR])
     , [ULAE_AMT_ICP_VERSION_Orig]   = CONVERT(decimal(38, 12), [ULAE_AMT_ICP_VERSION - TR CURR])
     , [GROSS_ALAE_AMT_ITD_Orig]     = CONVERT(decimal(38, 12), [IBNR_GROSSLAECHANGE - TR CURR])
     , [GROSS_NON_ALAE_AMT_ITD_Orig] = CONVERT(decimal(38, 12), [IBNR_GROSSLOSSCHANGE - TR CURR])
     , [OrigCurCode]                 = [ORIG_CURR_CODE]
     , [MBU]                         = ISNULL(T.MBU,'LYC')                                         -- derived
     , [L01]                         = Coalesce( CASE WHEN L01.Roll_Cnt = 1 THEN L01.EDW_Code END COLLATE SQL_Latin1_General_CP1_CI_AS,CASE WHEN L01.Roll_Cnt > 1 THEN T.L01 END, Stg.L01)
     , [L02]                         = ISNULL(T.L02,LMAP.L02)                                        -- no need
	 , [L03]						 = Coalesce( CASE WHEN L03.Roll_Cnt = 1 THEN L03.EDW_Code END COLLATE SQL_Latin1_General_CP1_CI_AS,CASE WHEN L03.Roll_Cnt > 1 THEN T.L03 END,stg.L03)
	, [L04]						 = L4.L04--LEFT(NULLIF(Stg.[ACCIDENT_YEAR], '0000'), 4)  
	--, [L04] =
 --          CASE
 --              WHEN
 --              (
 --                  NULLIF(LTRIM(RTRIM(L4.L04)), '') IS NULL
 --                  OR LTRIM(RTRIM(L4.L04)) = '0000'
 --              )
 --              AND L04Rollup.L04_Cnt = 1
 --              THEN L04Rollup.L04_Value
 --              ELSE L4.L04
       --    END
	 , [L05]						 = CONVERT(VARCHAR(15),NUll)
	 , [L06]						 = Coalesce( CASE WHEN L06.Roll_Cnt = 1 THEN L06.EDW_Code END COLLATE SQL_Latin1_General_CP1_CI_AS,CASE WHEN L06.Roll_Cnt > 1 THEN T.L06 END,stg.L06)
	 , [L07]						 = CONVERT(VARCHAR(15),TASLOB.L07)--T7.L07
	 , [L08]						 = CONVERT(VARCHAR(15),Null)
	 , [L09]						 = CONVERT(VARCHAR(15),Null)
	 , [L10]						 = TASLOB.L10--T7.L10
	 , [GD1]						 = ISNULL(T.GD1,'OPENBOX')
     ---------------
     , stg.[etl_load_dts]
     , stg.[etl_audit_key]
     , stg.[etl_row_status]
     , stg.[etl_source_row]
     , stg.[etl_row_hash]
FROM IBNR.[SAP].[stg_IBNR_Monthly_Final_ULAE_RI]           stg
  --LEFT JOIN L04_Rollup AS L04Rollup
  --  ON L04Rollup.Policy_Number = stg.Policy_Number
  LEFT OUTER JOIN
(SELECT distinct plcy_SRC,RPT_OFF_NAME, DIV_NAME,SUB_DEPT_CD,PRO_RATA_XOL_NAME,TRTY_FAC_NAME,DEPT_NAME, DEPT_CD,ICPFLAG,
		 contract_NBR, Contract_Reference, actuariallob, sub_dept_name,Financial_LOB, SunBranchCode AS t7_code,SIF_OIF as T8_CODE ,t9_code, insurercode

		 FROM edw_preprod.dbo.MAP_CONTRACT_EDW
		where plcy_SRC='OPENBOX' 
		  and CNTRCT_SEC='$NOOID')OBOX ON stg.POLICY_NUMBER COLLATE Latin1_General_CI_AI= OBOX.CONTRACT_REFERENCE

   LEFT OUTER JOIN EDW_PREPROD.assumed.DimContract C
    ON ((Stg.POLICY_SOURCE<>'OBOX'AND Stg.POLICY_NUMBER Collate Latin1_General_CI_AI = C.Contract_NBR) 
	OR (Stg.POLICY_SOURCE='OBOX'AND OBOX.CONTRACT_NBR Collate Latin1_General_CI_AI = C.Contract_NBR))
   AND C.ENDDATE = '12/31/9999'
  LEFT JOIN EDW_Staging.dbo.TIRS_InsurerCodeMapping tim
    ON C.ReportingOffice = tim.rpt_ofc_nm

 OUTER APPLY (   SELECT DISTINCT GD1,
                        MBU,
                        L02,
                        L06,
                        T9_CODE,
                        T2_CODE, --,L07
						L01, L03
                   FROM EDW_PREPROD.dbo.T_Code_History T
                  WHERE T.Contract_NBR = stg.POLICY_NUMBER Collate Latin1_General_CI_AI
                    and Convert(Datetime, stg.[POSTING_DATE]) between START_DATE and END_DATE) T

 /*OUTER APPLY
		( SELECT TOP 1 GD1 FROM
		DM_DataStandard.sap.Source_System SS WHERE Stg.POLICY_SOURCE = SS.source_system )SS
	*/
OUTER APPLY
( SELECT TOP 1 L6_Name
FROM DM_DataStandard.dbo.DirectL6Mapping L6 WHERE Stg.L06  = L6.L6 COLLATE Latin1_General_CI_AI)L6
OUTER APPLY
(
    SELECT TOP (1)
        L04 = m.L4
    FROM DM_DataStandard.dbo.L4Mapping m
    WHERE Stg.ACCIDENT_YEAR COLLATE DATABASE_DEFAULT
          = m.AccidentYear COLLATE DATABASE_DEFAULT
      AND m.Source_System COLLATE DATABASE_DEFAULT IN
          (
              CASE WHEN Stg.POLICY_SOURCE = 'OBOX'
                   THEN 'OPENBOX'
                   ELSE Stg.POLICY_SOURCE
              END COLLATE DATABASE_DEFAULT,
              '%' COLLATE DATABASE_DEFAULT
          )
    ORDER BY
          CASE WHEN m.Source_System = '%' THEN 2 ELSE 1 END
        , m.Priority_Key DESC
) L4
OUTER APPLY
(select Top 1 edw_code,sap_code,Count(sap_code)Over(partition by sap_code) as Roll_Cnt from EDW_Staging.[fdr].[map_code_block_mapping] L01
where code_block_category = 'L01' AND Stg.L01 = L01.sap_code Collate SQL_Latin1_General_CP1_CI_AS )L01

OUTER APPLY
(select Top 1 edw_code,sap_code,Count(sap_code)Over(partition by sap_code) as Roll_Cnt from EDW_Staging.[fdr].[map_code_block_mapping] L01
where code_block_category = 'L03' AND Stg.L03 = L01.sap_code Collate SQL_Latin1_General_CP1_CI_AS )L03

OUTER APPLY
(select Top 1 edw_code,sap_code,Count(sap_code)Over(partition by sap_code) as Roll_Cnt from EDW_Staging.[fdr].[map_code_block_mapping] L01
where code_block_category = 'L06' AND Stg.L06 = L01.sap_code Collate SQL_Latin1_General_CP1_CI_AS )L06
OUTER APPLY ( SELECT TOP 1 * FROM  DM_DataStandard.TIRS.l02_L03_mapping LMAP WHERE 1=1
				AND ISNULL(NULLIF(CAST( LMAP.rpt_ofc_nm		AS VARCHAR(100)),'%') ,ISNULL(OBOX.RPT_OFF_NAME COLLATE DATABASE_DEFAULT,''))			 = ISNULL(OBOX.RPT_OFF_NAME COLLATE DATABASE_DEFAULT,'')
				AND ISNULL(NULLIF(CAST( LMAP.DIV_NAME		AS VARCHAR(100)),'%') ,ISNULL(OBOX.DIV_NAME COLLATE DATABASE_DEFAULT ,''))				 = ISNULL(OBOX.DIV_NAME COLLATE DATABASE_DEFAULT,'')
				AND ISNULL(NULLIF(CAST( LMAP.DEPT_NAME		AS VARCHAR(100)),'%') ,ISNULL(OBOX.DEPT_NAME COLLATE DATABASE_DEFAULT ,''))			 = ISNULL(OBOX.DEPT_NAME COLLATE DATABASE_DEFAULT,'')
				AND ISNULL(NULLIF(CAST( LMAP.SUB_DEPT_NAME  AS VARCHAR(100)),'%') ,ISNULL(OBOX.SUB_DEPT_NAME COLLATE DATABASE_DEFAULT,''))			 = ISNULL(OBOX.SUB_DEPT_NAME COLLATE DATABASE_DEFAULT,'')
				AND ISNULL(NULLIF(CAST( LMAP.YearOfAccount  AS VARCHAR(100)),'%') ,ISNULL(cast (C.UNDERWRITING_YEAR  AS char(4))  ,'')) = ISNULL(cast (C.UNDERWRITING_YEAR  as char(4)) ,'')
				AND ISNULL(NULLIF(CAST( LMAP.t9			    AS VARCHAR(100)),'%') ,ISNULL(OBOX.t9_code  COLLATE DATABASE_DEFAULT,''))				 = ISNULL(OBOX.t9_code COLLATE DATABASE_DEFAULT,'')
				AND ISNULL(NULLIF(CAST( LMAP.PolicySource   AS VARCHAR(100)),'%') ,ISNULL(OBOX.PLCY_SRC  COLLATE DATABASE_DEFAULT,''))				 = ISNULL(OBOX.PLCY_SRC COLLATE DATABASE_DEFAULT,'')
				ORDER BY Priority_Key DESC 
			) LMAP
  --loss pick
left join [DM_DataStandard].[SAP].[ztpa_loss_pick] lp
     on lp.[Company Code]=stg.[L01]
     and lp.[Profit Center]=ISNULL(stg.[L03],'')
     and (lp.[Business Area]=stg.L06  OR  lp.[Business Area] = '' ) 
     and (lp.[Year of Account]=ISNULL(C.UNDERWRITING_YEAR, 1900) collate database_default  OR lp.[Year of Account] = '' ) 
     and (lp.[Acturial Lob]=stg.ACTUARIAL_LOB OR lp.[Acturial Lob] = '' )

  LEFT OUTER JOIN (   SELECT *
                        FROM (   VALUES ('151832013', 'INRI', 'RPR0102'),
                                        (NULL, NULL, null)) adj (CONTRACT_NBR, FINANCIAL_LOB, L03) ) adj
    ON COALESCE(adj.CONTRACT_NBR, c.CONTRACT_NBR) = c.CONTRACT_NBR


 --solvency 
 OUTER APPLY (   SELECT Distinct SolII.solvency_II_regulatory_key
                   FROM EDW_PREPROD.dbo.MAP_CONTRACT mc
                  --INNER JOIN EDW_PREPROD.cognos.att_cntrct_sec cs on mc.CNTRCT_SEC = cs.OLD_BE_ID and cs.END_DATE = '12/31/9999'
                  INNER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_etl solII
                     on solII.source                                                                = mc.PLCY_SRC
                    and isnull(solII.branch_name, 'Uncoded')                                        = isnull(mc.RPT_OFF_NAME, 'Uncoded')
                    and isnull(solII.product_group_name, 'Uncoded')                                 = isnull(mc.DIV_NAME, 'Uncoded')
                    and isnull(solII.product_department_name, 'Uncoded')                            = isnull(mc.DEPT_NAME, 'Uncoded')
                    and isnull(solII.product_department_code, 'Uncoded')                            = isnull(mc.DEPT_CD, 'Uncoded')
                    and isnull(solII.lob_name, 'Uncoded')                                           = isnull(mc.SUB_DEPT_NAME, 'Uncoded')
                    and isnull(solII.lob_code, 'Uncoded')                                           = isnull(mc.SUB_DEPT_CD, 'Uncoded')
                    and isnull(solII.prorata_or_xol, 'Uncoded')                                     = isnull(mc.PRO_RATA_XOL_NAME, 'Uncoded')
                    and isnull(solII.treaty_or_fav, 'Uncoded')                                      = isnull(mc.TRTY_FAC_NAME, 'Uncoded')
                    and isnull(solII.property_or_casualty, 'Uncoded')                               = isnull(
                                                                                                          case
                                                                                                               when mc.DIV_NAME like '%property%' then
                                                                                                                   'PROPERTY'
                                                                                                               when mc.DIV_NAME like '%marine%' then
                                                                                                                   'PROPERTY'
                                                                                                               else 'CASUALTY' END,
                                                                                                          'Uncoded')
                    and solII.assumed_or_direct                                                     = 'assumed'
                    AND COALESCE(solII.InceptionFrom, TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900') <= COALESCE(TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900')
                    AND COALESCE(solII.InceptionTo, TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900')   >= COALESCE(TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900')
                  WHERE stg.POLICY_NUMBER COLLATE Latin1_General_CI_AI = mc.CONTRACT_REFERENCE
                    and mc.END_DATE                                    = '9999-12-31'
                    and mc.PLCY_SRC                                    = 'OPENBOX') OSol2Key
 OUTER APPLY (   SELECT Distinct SolII.solvency_II_regulatory_key,
                        xlob.desc_txt
                   FROM EDW_PREPROD.dbo.MAP_CONTRACT mc
                   --INNER JOIN EDW_PREPROD.dbo.ATT_CNTRCT_SEC cs on mc.CNTRCT_SEC = cs.BE_ID and cs.END_DATE = '12/31/9999'
                   LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_lob_cds xlob
                     on Stg.FIN_PROD_GROUP                                                          = xlob.lob_cd
                   LEFT OUTER JOIN SRC_TIRS_DB.dbo.xrf_annl_stmt_line aslob
                     on xlob.annl_stmt_key                                                          = aslob.annl_stmt_key
                  INNER JOIN EDW_PREPROD.dbo.solvency_II_regulatory_etl solII
                     on solII.source                                                                = mc.PLCY_SRC
                    and isnull(solII.branch_name, 'Uncoded')                                        = isnull(mc.RPT_OFF_NAME, 'Uncoded')
                    and isnull(solII.product_group_name, 'Uncoded')                                 = isnull(mc.DIV_NAME, 'Uncoded')
                    and isnull(solII.product_department_name, 'Uncoded')                            = isnull(mc.DEPT_NAME, 'Uncoded')
                    and isnull(solII.sub_product, 'Uncoded')                                        = isnull(mc.SUB_DEPT_NAME, 'Uncoded')
                    and isnull(solII.lob_name, 'Uncoded') COLLATE SQL_Latin1_General_CP1_CI_AS      = isnull(
                                                                                                          xlob.desc_txt,
                                                                                                          'Uncoded')
                    and isnull(solII.prorata_or_xol, 'Uncoded')                                     = isnull(mc.PRO_RATA_XOL_NAME, 'Uncoded')
                    and isnull(solII.treaty_or_fav, 'Uncoded')                                      = isnull(mc.TRTY_FAC_NAME, 'Uncoded')
                    and isnull(solII.property_or_casualty, 'Uncoded')                               = isnull(
                                                                                                          case
                                                                                                               when mc.DIV_NAME like '%property%' then
                                                                                                                   'PROPERTY'
                                                                                                               when mc.DIV_NAME like '%marine%' then
                                                                                                                   'PROPERTY'
                                                                                                               else 'CASUALTY' END,
                                                                                                          'Uncoded')
                    and isnull(solII.transaction_ASLOB_code, '*')                                   = isnull(aslob.annl_stmt_ln, '*') collate database_default
                    and isnull(solII.is_lloyds, 'Uncoded')                                          = isnull(
                                                                                                          case
                                                                                                               when mc.RPT_OFF_NAME like '%lloyds%' then
                                                                                                                   'Lloyds'
                                                                                                               else 'Non-Lloyds' end,
                                                                                                          'Uncoded')
                    and solII.assumed_or_direct                                                     = 'assumed'
                    AND COALESCE(solII.InceptionFrom, TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900') <= COALESCE(TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900')
                    AND COALESCE(solII.InceptionTo, TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900')   >= COALESCE(TRY_CAST(mc.INCEPT_DT AS DATE), '1 Jan 1900')
                  WHERE stg.POLICY_NUMBER COLLATE Latin1_General_CI_AI = mc.CONTRACT_NBR
                    and mc.END_DATE                                    = '12/31/9999'
                    and mc.PLCY_SRC                                    = 'TIRS') TSol2Key

 OUTER APPLY 
 (SELECT DISTINCT ASLOB,L10,L07,ICP_CEDED_FLG
FROM 
EDW_PREPROD.dbo.T_Code_History T 
WHERE (T.Contract_NBR = stg.POLICY_NUMBER Collate Latin1_General_CI_AI
) AND T.lob_name COLLATE SQL_Latin1_General_CP1_CI_AS = TSol2Key.desc_txt
and Convert(Datetime,stg.Posting_Date) >= T.START_DATE and Convert(Datetime,stg.Posting_Date)<T.END_DATE)
TASLOB
WHERE stg.POLICY_SOURCE<>'FSCD';



