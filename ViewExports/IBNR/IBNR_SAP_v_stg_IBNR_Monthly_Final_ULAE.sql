CREATE   VIEW [SAP].[v_stg_IBNR_Monthly_Final_ULAE]
AS
WITH remap_PolicySource AS (
        SELECT source_system
            ,GD1
        FROM (
            SELECT source_system
                ,GD1
                ,PriorityMapping = ROW_NUMBER() OVER (
                    PARTITION BY source_system ORDER BY CASE WHEN IIF(LEFT(source_system, 2) = 'PR', SUBSTRING(source_system, 3, 1), LEFT(source_system, 1)) = LEFT(GD1, 1) THEN 1 ELSE 2 END
                        ,source_key
                )
            FROM (
                SELECT source_system
                    ,GD1
                    ,source_key = MIN(source_key)
                FROM DM_DataStandard.sap.Source_System ss
                --WHERE business_type IN ('A','D','C') --direct/ceded
                GROUP BY source_system
                    ,GD1
            ) x
        ) y
        WHERE y.PriorityMapping = 1
    )
SELECT    
    [PolicySource]					= COALESCE(CASE  WHEN ps.GD1='IVOS'
												THEN 'DRAGON' 
												WHEN ps.GD1='EBAO'
												THEN 'PREMIUM'
												ELSE ps.GD1 END , stg.POLICY_SOURCE)
  , [AccidentYear]					= NULLIF(stg.L04,'0000')    
  , [StateCode]						= [STATECODE]
  , [TransactionASLOB]				= [TRANSACTION_ASLOB]
  , [PolicyYear]					= stg.[POLICY_YEAR]
  , [FinProdGroup]					= [FIN_PROD_GROUP]
  , [TransactionICP]				= CONVERT(decimal(38, 12), TRIM([TRANSACION_ICP%]))
  , [GrossIBNR_ITD]					= CONVERT(decimal(38, 12), [GROSSIBNR_ITD -  GR CURR])
  , [ITD_ReserveUSD]				= CONVERT(decimal(38, 12), [ITD_RESERVE - GR CURR])
  , [ULAE_PCT]						= CONVERT(decimal(38, 12), 0)
  , [ULAE_AMT]						= CONVERT(decimal(38, 12), [ULAE_AMT - GR CURR])
  , [ULAE_AMT_ICP_VERSION]			= CONVERT(decimal(38, 12), [ULAE_AMT_ICP_VERSION - GR CURR])
  , [SunPeriod]						=  stg.SunPeriod
  , [ActuarialLob]					= stg.ACTUARIAL_LOB
  , [RiskLocationCountry]			= [RISK_LOCATION_COUNTRY]                                       
  , [PolicyNumber]					= COALESCE(NULLIF(TRIM([CHILD_POLICY_NO]), ''), [POLICY_NUMBER])
  , [OrigCurCode]					= [ORIG_CUR_CODE]
	,L01							= CASE  WHEN sap_mL01.cnt = 1
									THEN sap_mL01.edw_L01	
									ELSE stg.L01 END
	,L03							=  CASE WHEN sap_mL03.cnt = 1
									THEN sap_mL03.edw_L03 COLLATE DATABASE_DEFAULT
									ELSE stg.L03 END
	,L04							= NULLIF(stg.L04,'0000')
	,L06							= stg.L06
	,L10							= stg.L10
  , [GD1]							=  stg.[POLICY_SOURCE]
  , [GrossIbnrOrigCur_ITD]			= CONVERT(decimal(38, 12), [GROSSIBNR_ITD -  TR CURR])
  , [ITD_ReserveOrigCur]			= CONVERT(decimal(38, 12), [ITD_RESERVE - TR CURR])
  , [ULAE_AMT_OrigCur]				= CONVERT(decimal(38, 12), [ULAE_AMT - TR CURR])
  , [ULAE_AMT_ICP_VERSION_OrigCur]	= CONVERT(decimal(38, 12), [ULAE_AMT_ICP_VERSION - TR CURR])
  , [GrossIbnrRpt1]					= CONVERT(decimal(38, 12), [GROSSIBNR_ITD -  LOC CURR])
  , [ITD_ReserveRpt1]				= CONVERT(decimal(38, 12), [ITD_RESERVE - LOC CURR])
  , [ULAE_AMT_Rpt1]					= CONVERT(decimal(38, 12), [ULAE_AMT - LOC CURR])
  , [ULAE_AMT_ICP_VERSION_Rpt1]		= CONVERT(decimal(38, 12), [ULAE_AMT_ICP_VERSION - LOC CURR])	
  ---------------
  , [etl_load_dts]
  , [etl_audit_key]
FROM [SAP].[IBNR_Monthly_Final_ULAE] stg	
LEFT JOIN (
		SELECT sap_L01 = sap_code, edw_L01 = MAX(edw_code) , cnt = COUNT(DISTINCT edw_code)
			FROM EDW_Staging.fdr.map_code_block_mapping	m
			WHERE code_block_category = 'l01'
			GROUP BY sap_code
) sap_mL01	ON sap_mL01.sap_L01 = stg.L01
LEFT JOIN (
		SELECT sap_L03 = sap_code, edw_L03 = MAX(edw_code) , cnt = COUNT(DISTINCT edw_code)
			FROM EDW_Staging.fdr.map_code_block_mapping
			WHERE code_block_category = 'l03'
			GROUP BY sap_code	
) sap_mL03	ON sap_mL03.sap_L03 = stg.L03
LEFT JOIN (
		SELECT sap_currency = sap_code, edw_currency = MAX(edw_code) , cnt = COUNT(DISTINCT edw_code)
			FROM EDW_Staging.fdr.map_code_block_mapping
			WHERE code_block_category = 'currency_code'
			GROUP BY sap_code	
) sap_mc	ON sap_mc.sap_currency = stg.ORIG_CUR_CODE
LEFT JOIN remap_PolicySource PS ON ps.source_system = stg.POLICY_SOURCE
WHERE stg.POLICY_SOURCE<>'FSCD'
  AND ISNULL(stg.[CHILD_POLICY_NO],stg.POLICY_NUMBER) IS NOT NULL

