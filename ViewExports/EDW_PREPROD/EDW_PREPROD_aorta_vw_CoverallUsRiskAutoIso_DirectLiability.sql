
CREATE VIEW aorta.vw_CoverallUsRiskAutoIso_DirectLiability
AS
SELECT INSURER_ISO AS [Company Number] ,
		INSURER_CODE ,
		EFFECTIVE_DATE ,
        1 AS [Transaction Type Code] ,
        '1900-01-01' AS [Accounting Date] ,
        CASE WHEN DATEPART(MONTH, EFFECTIVE_DATE) < 10
             THEN CONVERT(VARCHAR(1), DATEPART(MONTH, EFFECTIVE_DATE))
             WHEN DATEPART(MONTH, EFFECTIVE_DATE) = 10 THEN '0'
             WHEN DATEPART(MONTH, EFFECTIVE_DATE) = 11 THEN '-'
             WHEN DATEPART(MONTH, EFFECTIVE_DATE) = 12 THEN '&'
        END + RIGHT(DATEPART(YEAR, EFFECTIVE_DATE), 2) AS [Inception Date] ,
        CASE WHEN DATEPART(MONTH, EFFECTIVE_DATE) < 10
             THEN CONVERT(VARCHAR(1), DATEPART(MONTH, EFFECTIVE_DATE))
             WHEN DATEPART(MONTH, EFFECTIVE_DATE) = 10 THEN '0'
             WHEN DATEPART(MONTH, EFFECTIVE_DATE) = 11 THEN '-'
             WHEN DATEPART(MONTH, EFFECTIVE_DATE) = 12 THEN '&'
        END + RIGHT(DATEPART(YEAR, EFFECTIVE_DATE), 2) AS [Transaction Effective Date] ,
        CASE WHEN DATEPART(MONTH, EXPIRATION_DATE) < 10
             THEN CONVERT(VARCHAR(1), DATEPART(MONTH, EXPIRATION_DATE))
             WHEN DATEPART(MONTH, EXPIRATION_DATE) = 10 THEN '0'
             WHEN DATEPART(MONTH, EXPIRATION_DATE) = 11 THEN '-'
             WHEN DATEPART(MONTH, EXPIRATION_DATE) = 12 THEN '&'
        END + RIGHT(DATEPART(YEAR, EXPIRATION_DATE), 2) AS [Transaction Expiration Date] ,
        RISK_STATE AS [State Code] ,
        CASE WHEN COMPOSITE_RATING = 'Y' THEN NULL
             WHEN COMPOSITE_RATING = 'N' THEN TERRITORY_CODE
             ELSE '??'
        END AS [Territory Code] ,
        '10' AS [Type of Policy Code] ,
        ASLOB AS [Annual Statement Line of Business Code] ,
        CSP_SUBLINE_CODE AS [Commercial Statistical Plan (CSP) Subline Code] ,
        MMY_COMP_RISK_CLASS_CODE AS [Classification Code] ,
        MOY_LIMITS_IDENTIFIER AS [Limits Identifier] ,
        MOY_LIMIT_CODE AS [Limits Codes] ,
        CASE WHEN RISK_STATE <> 42 THEN MOY_LIABILITY_DEDUCTIBLE_CODE
             WHEN RISK_STATE = 42
                  AND ( MCO_RATING_ID = '2'
                        OR MCO_RATING_ID = '8'
                      ) THEN CONVERT(VARCHAR(32), EXCL_VEHICLE_COUNT)
             WHEN RISK_STATE = 42
                  AND ( MCO_RATING_ID = '1'
                        OR MCO_RATING_ID = '9'
                      ) THEN NULL
             ELSE '??'
        END AS [Liability Deductible Code/No. of Power Veh on Policy (TX)] ,
        MOY_STATE_EXCEPTION AS [State Exception Code] ,
        CASE WHEN RISK_STATE = '42' THEN NULL
             WHEN RISK_STATE <> '42'
                  AND ( MCO_RATING_ID = '1'
                        OR MCO_RATING_ID = '9'
                      ) THEN NULL
             WHEN RISK_STATE <> '42'
                  AND ( MCO_RATING_ID = '2'
                        OR MCO_RATING_ID = '8'
                      )
                  AND ( VEHICLE_TYPE = 'Trucks, Tractors and Trailers'
                        OR VEHICLE_TYPE = 'Private Passenger'
                      ) THEN ORG_COST_NEW
             ELSE -99999
        END AS [Driver Record Surcharge/OCN/Stated Amount] ,
        CASE WHEN MOY_CLASSIFICATION_CODE IN ( '7301', '7302', '7303', '7311',
                                               '7312', '7313', '7321', '7322',
                                               '7323', '7331', '7332', '7333',
                                               '7341', '7342', '7343', '7351',
                                               '7352', '7353', '7344', '7345',
                                               '7346', '7354', '7355', '7356',
                                               '7070', '7802', '7804', '7800',
                                               '7813', '7304', '7305', '7314',
                                               '7315', '7324', '7325', '7334',
                                               '7335', '7347', '7348', '7357',
                                               '7358', '7361', '7362', '7363',
                                               '7364', '7365', '7366' )
             THEN MOY_AGGREGATE_LIMIT
             WHEN ( CSP_SUBLINE_CODE = '611'
                    OR CSP_SUBLINE_CODE = '620'
                  )
                  AND VEHICLE_TYPE = 'Public Transportation'
             THEN MOY_MECH_LFT_IND_CODE_LIAB
             ELSE MCO_RATING_ID
        END AS [Garage and Dealers Aggregate Limit/Mechanical Lift Ind./Age/Stated Amount ID] ,
        CASE WHEN TERRITORY_CODE = '999' THEN MOI_STAT_ZONE_RATING_CODE
             WHEN ( CSP_SUBLINE_CODE = '611'
                    OR CSP_SUBLINE_CODE = '620'
                  )
                  AND MOY_CLASSIFICATION_CODE IN ( '7304', '7305', '7314',
                                                   '7315', '7324', '7325',
                                                   '7334', '7335', '7347',
                                                   '7348', '7357', '7358',
                                                   '7361', '7362', '7363',
                                                   '7364', '7365', '7366' )
             THEN IAY_NON_INSU_AGNT_IND + ' ' + IAY_INSU_AGNT_END_IND
             ELSE VEHICLE_SIZE
        END AS [Zone Rating/ Endorsement Indicator Code/Ride Sharing Arangements Indicator] ,
		
		CASE
			WHEN RISK_STATE <> '42' THEN NULL
			WHEN RISK_STATE = '42' AND MOY_USE_SPLIT_LIMITS = 'N' AND MOY_COMBINED_SINGLE_LIMIT_DISP > 0 THEN RIGHT('000000' + CAST(MOY_COMBINED_SINGLE_LIMIT_DISP/1000 AS VARCHAR(30)), 6)
			WHEN RISK_STATE = '42' AND MOY_USE_SPLIT_LIMITS = 'Y' AND MOY_BI_EACH_OCC_LIMIT > 0 THEN RIGHT('000000' + CAST(MOY_BI_EACH_OCC_LIMIT/1000 AS VARCHAR(30)), 6)
			ELSE '000000'
		END AS [Per Occurence Limit],
        
		MCO_RATING_ID AS [Rating ID],

		CASE WHEN RISK_STATE = '42'
             THEN COALESCE(CAST(MOY_DEDUCTIBLE AS VARCHAR(254)), '00000')
             WHEN RISK_STATE <> '42'
                  AND ( TERRITORY_CODE = '000'
                        OR TERRITORY_CODE = '050'
                      ) THEN NULL
             WHEN RISK_STATE <> '42'
                  AND ( TERRITORY_CODE <> '000'
                        AND TERRITORY_CODE <> '050'
                      ) THEN ZIP_CODE
             ELSE '??????'
        END AS [Deductible Amount/ZIP Code] ,

		CASE
			WHEN RISK_STATE <> '42' THEN NULL
			WHEN RISK_STATE = '42' AND MOY_USE_SPLIT_LIMITS = 'N' AND MOY_COMBINED_SINGLE_LIMIT_DISP > 0 THEN RIGHT('000000' + CAST(MOY_COMBINED_SINGLE_LIMIT_DISP/1000 AS VARCHAR(30)), 6)
			WHEN RISK_STATE = '42' AND MOY_USE_SPLIT_LIMITS = 'Y' AND MOY_BI_EACH_OCC_LIMIT > 0 THEN RIGHT('000000' + CAST(MOY_BI_EACH_OCC_LIMIT/1000 AS VARCHAR(30)), 6)
			ELSE '000000'
		END AS [Per Claimant Limit],

        CASE WHEN RISK_STATE = '42' THEN CONVERT(VARCHAR(32),DATEPART(DAY, EFFECTIVE_DATE))
             WHEN RISK_STATE <> '42' THEN NULL
             ELSE '??'
        END AS [Transaction Effective Day] ,
        CASE WHEN RISK_STATE = '42' THEN CONVERT(VARCHAR(32),DATEPART(DAY, EXPIRATION_DATE))
             WHEN RISK_STATE <> '42' THEN NULL
             ELSE '??'
        END AS [Transaction Expiration Day] ,


        NULL AS [MGA Indicator] ,
        MOA_TERRORISM_COVERAGE_CODE AS [Terrorism Coverage Code] ,
        CASE WHEN RISK_STATE = '42' THEN NULL
             WHEN RISK_STATE <> '42' THEN NULL
             ELSE '??'
        END AS [Schedule Rating Modification] ,
        EXPOSURE AS [Exposure] ,
        '' AS [Rating Modification Factor] ,
        MOY_LOSS_COST_MULTIPLIER AS [Loss Cost Multiplier] ,
        CASE
			WHEN RISK_STATE = '42' THEN STAT_TRANSACTION_ID
			WHEN RISK_STATE <> '42' AND (MCO_RATING_ID IN ('2','8')) THEN CAST(EXCL_VEHICLE_COUNT AS VARCHAR(128))
			WHEN (MCO_RATING_ID IN ('1','9')) THEN NULL
			ELSE '??'
		END AS [Transaction ID (TX)/No. of Powered Veh on Pol (Other Than TX)] ,
        MOY_BI_PREMIUM AS [Bodily Injury Premium Amount] ,
		MOY_PD_PREMIUM AS [Property Damage Premium Amount] ,        
        DISPLAY_POLICY_NUMBER AS [Premium Record Identification] ,
        VEHICLE_NO AS [Positions For Company Use]
FROM    EDW_PREPROD.aorta.CoverallUsRiskAutoIsoData
INNER JOIN EDW_PREPROD.dbo.LOOKUP_STAT_INSURER_FEIN_NAIC_ISO_ISS ON COMPANY_NAME = Insurer_Name
WHERE ASLOB = '194'
AND RISK_STATE <> 'MA'

