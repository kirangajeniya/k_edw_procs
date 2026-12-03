
CREATE   VIEW  [SAP].[V_IBNR_WorkTable_Monthly_Final]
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
	 SunPeriod				= stg.SunPeriod
	,PolicySource			= COALESCE(CASE  WHEN ps.GD1='IVOS'
												THEN 'DRAGON' 
												WHEN ps.GD1='EBAO'
												THEN 'PREMIUM'
												ELSE ps.GD1 END , stg.POLICY_SOURCE)
	,PolicySectionDetailCode= stg.POLICY_SECTION_DETAIL_CODE
	,PolicyNumber			= ISNULL(stg.CHILD_POLICY_NUMBER,stg.POLICY_NUMBER)
	,CededPolicyNumber		= stg.CEDED_POLICY_NUMBER
	,REINSURANCE_CODE		= stg.REINSURANCE_CODE
	,PolicyYear				= stg.YEAR_OF_ACCOUNT
	,AccidentYear			= NULLIF(stg.ACCIDENT_YEAR,'0000')
	,TransactionAssurerCode	= stg.TRANSACTION_ASSURER_CODE
	,TransactionASLOB		= CONVERT(VARCHAR(10),stg.TRANSACTION_AS_LOB) 
	,ActuarialLOB			= stg.ACTUARIAL_LOB
	,FinProdGroup			= stg.FIN_PROD_GROUP
	,StateCode				= stg.STATECODE
	,RiskLocationCountry	= stg.RISK_LOCATION_COUNTRY
	,ParticipantID			= stg.[PARTICPANT ID]
	,L01					= CASE  WHEN sap_mL01.cnt = 1
									THEN sap_mL01.edw_L01	
									ELSE stg.L01 END
	,L03					=  CASE WHEN sap_mL03.cnt = 1
									THEN sap_mL03.edw_L03 COLLATE DATABASE_DEFAULT
									ELSE stg.L03 END
	,L04						= CASE WHEN NULLIF(REPLACE(stg.L04,'0',''),'') IS NULL
										AND stg.[GROSSIBNRCHANGE - GR.CURR] = 0
										THEN YEAR(stg.[POSTING_DATE])
										ELSE stg.L04 END										
	,L06						= CASE  WHEN REPLACE(stg.L06,'0','') =''
										THEN ''
										ELSE stg.L06 END
	,L10						= CASE  WHEN REPLACE(stg.L10,'0','') =''
										THEN ''
										WHEN ISNUMERIC(stg.L10)=1
										THEN FORMAT(TRY_CONVERT(INT,stg.L10),'000')
										ELSE stg.L10 END
	,OrigCurCode			= CASE  WHEN sap_mc.cnt = 1
									THEN sap_mc.edw_currency
									ELSE stg.ORIG_CUR_CODE END
	--Measures
	,TransactionICP				= stg.[TRANSACTION_ICP%]
	,EarnPremUSD				= stg.[EARNPREM - GR.CURR]
	,EarnCededPremUSD			= stg.[CEDED_EARNED_PREMIUM - GR.CURR]
	,PaidClaim_USD				= stg.[PAIDLOSS - GR.CURR]
	,PaidLAE_USD				= stg.[PAIDLAE - GR.CURR]
	,PaidClaim_USD_RI			= stg.[PAIDLOSSCEDED - GR.CURR]
	,ClaimReserve_USD			= stg.[RESERVE - GR.CURR]		
	,ClaimReserve_USD_FX		= stg.[RESERVEEXP - GR.CURR]	
	,ClaimReserve_RI_USD		= stg.[RESERVECEDED - GR.CURR]
	,ClaimReserve_RI_USD_FX		= stg.[RESERVEEXPCEDED - GR.CURR]
	,IBNR_GrossLossChange		= stg.[IBNR_GROSSLOSSCHANGE - GR.CURR]
	,IBNR_GrossAlaeChange		= stg.[IBNR_GROSSALAECHANGE - GR.CURR]
	,IBNR_CededLossChange		= stg.[IBNR_CEDEDLOSSCHANGE - GR.CURR]
	,IBNR_CededAlaeChange		= stg.[IBNR_CEDEDALAECHANGE - GR.CURR]
	,GrossIBNRChange			= stg.[GROSSIBNRCHANGE - GR.CURR]
	,CededIBNRChange			= stg.[CEDEDIBNRCHANGE - GR.CURR]
	,Accrued_GrossIBNR			= stg.[GROSSIBNRCHANGE - GR.CURR]+Stg.[PAIDLOSS - GR.CURR] +Stg.[RESERVE - GR.CURR]			
	,Accrued_CededIBNR			= stg.[CEDEDIBNRCHANGE - GR.CURR]+stg.[PAIDLOSSCEDED - GR.CURR]+Stg.[RESERVECEDED - GR.CURR]
	,IBNR_GrossLossChangeOrigCur= stg.[IBNR_GROSSLOSSCHANGE - TR.CURR]
	,IBNR_GrossAlaeChangeOrigCur= stg.[IBNR_GROSSALAECHANGE - TR.CURR]
	,IBNR_CededLossChangeOrigCur= stg.[IBNR_CEDEDLOSSCHANGE - TR.CURR]
	,IBNR_CededAlaeChangeOrigCur= stg.[IBNR_CEDEDALAECHANGE - TR.CURR]
	,GrossIBNRChangeOrigCur		= stg.[GROSSIBNRCHANGE - TR.CURR]
	,CededIBNRChangeOrigCur		= stg.[CEDEDIBNRCHANGE - TR.CURR]
	,Accrued_GrossIBNROrigCur	= stg.[GROSSIBNRCHANGE - TR.CURR]+Stg.[PAIDLOSS - TR.CURR] +Stg.[RESERVE - TR.CURR]			
	,Accrued_CededIBNROrigCur	= stg.[CEDEDIBNRCHANGE - TR.CURR]+stg.[PAIDLOSSCEDED - TR.CURR]+Stg.[RESERVECEDED - TR.CURR]
	,EarnPremOrigCur			= stg.[EARNPREM - TR.CURR]
	,EarnCededPremOrigCur		= stg.[CEDED_EARNED_PREMIUM - TR.CURR]
	,PaidClaimOrigCur			= stg.[PAIDLOSS - TR.CURR]	
	,CededPaidClaimOrigCur		= stg.[PAIDLOSSCEDED - TR.CURR]
	,ClaimReserveOrigCur		= stg.[RESERVE - TR.CURR]	
	,CededClaimReserveOrigCur	= stg.[RESERVECEDED - TR.CURR]
	,GrossIBNRChangeRpt1		= stg.[GROSSIBNRCHANGE - LOC.CURR] 
	,CededIBNRChangeRpt1		= stg.[CEDEDIBNRCHANGE - LOC.CURR] 
	,Accrued_GrossIBNRRpt1		= stg.[GROSSIBNRCHANGE - LOC.CURR]+Stg.[PAIDLOSS - LOC.CURR] +Stg.[RESERVE - LOC.CURR]	
	,Accrued_CededIBNRRpt1		= stg.[CEDEDIBNRCHANGE - LOC.CURR]+stg.[PAIDLOSSCEDED - LOC.CURR]+Stg.[RESERVECEDED - LOC.CURR]
	,EarnPremRpt1				= stg.[EARNPREM - LOC.CURR]
	,EarnCededPremRpt1			= stg.[CEDED_EARNED_PREMIUM - LOC.CURR]
	,PaidClaimRpt1				= stg.[PAIDLOSS - LOC.CURR]		
	,CededPaidClaimRpt1			= stg.[PAIDLOSSCEDED - LOC.CURR]
	,ClaimReserveRpt1			= stg.[RESERVE - LOC.CURR]		
	,CededClaimReserveRpt1		= stg.[RESERVECEDED - LOC.CURR]	
	-----------------------------------
	,[etl_load_dts]
	,[etl_audit_key]
	------------------------------------
 FROM SAP.IBNR_WorkTable_Monthly_Final		stg	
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
  AND ISNULL(stg.CHILD_POLICY_NUMBER,stg.POLICY_NUMBER) IS NOT NULL

