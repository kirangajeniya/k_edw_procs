
CREATE VIEW aorta.vw_CoverallUsRiskAutoIso_NoFault
AS
SELECT TOP 100
        INSURER_ISO AS [Company Number] ,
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
        LIMIT_CODE AS [PIP Limit Code] ,
        PIP_DED_CODE AS [PIP Deductible Code] ,
        RATING_BASIS AS [PIP Rating Basis Code] ,
        STATE_EXCEPTION AS [State Exception Code] ,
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
        '' AS [Mechanical Lift Ind./Age/Stated Amount ID] ,
        CASE WHEN TERRITORY_CODE = '999' THEN STAT_ZONE_RATING_CODE
             WHEN EFFECTIVE_DATE > '2017-01-01'
                  AND ( VEHICLE_SIZE = 'Light Trucks'
                        AND VEHICLE_TYPE = 'Private Passenger'
                      ) THEN TNC_INDICATOR_CODE
        END AS [Zone Rating/Ride Sharing Arangements Indicator] ,
        CASE WHEN RISK_STATE = '42'
                  AND ( MCO_RATING_ID = '2'
                        OR MCO_RATING_ID = '8'
                      ) THEN CONVERT(VARCHAR(32),VEHICLE_COUNT)
             WHEN RISK_STATE = '42'
                  AND ( MCO_RATING_ID = '1'
                        OR MCO_RATING_ID = '9'
                      ) THEN NULL
             ELSE '??'
        END AS [Number of Powered Vehicles on the Policy ] ,
        MCO_RATING_ID AS [Rating Identification Code ] ,
        CASE WHEN RISK_STATE = '42'
             THEN COALESCE(CAST(DEDUCTIBLE AS VARCHAR(254)), '00000')
             WHEN RISK_STATE <> '42'
                  AND ( TERRITORY_CODE = '000'
                        OR TERRITORY_CODE = '050'
                      ) THEN NULL
             WHEN RISK_STATE <> '42'
                  AND ( TERRITORY_CODE <> '000'
                        AND TERRITORY_CODE <> '050'
                      ) THEN ZIP_CODE
             ELSE '??'
        END AS [Deductible Amount/ZIP Code] ,
        CASE WHEN RISK_STATE <> '42' THEN NULL
             WHEN RISK_STATE = '42' THEN CONVERT(VARCHAR(32),LIMIT)
             ELSE '??'
        END AS [No-Fault Limit ] ,
        CASE WHEN RISK_STATE = '42'
             THEN CONVERT(VARCHAR(32), DATEPART(DAY, EFFECTIVE_DATE))
             WHEN RISK_STATE <> '42' THEN NULL
             ELSE '??'
        END AS [Transaction Effective Day] ,
        CASE WHEN RISK_STATE = '42'
             THEN CONVERT(VARCHAR(32), DATEPART(DAY, EXPIRATION_DATE))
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
        MCO_RATE_MODIFICATION_FACTOR AS [Rating Modification Factor] ,
        MCO_LOSS_COST_MULTIPLIER AS [Loss Cost Multiplier] ,
        STAT_TRANSACTION_ID AS [Transaction ID] ,
        '' AS [Premium Amount] ,
        '' AS [Reserved For Future Use ] ,
        NAIC_CODE AS [North American Industrial Classification System (NAICS) Code/Standard Industrial Classification (SIC)] ,
        DISPLAY_POLICY_NUMBER AS [Premium Record Identification] ,
        VEHICLE_NO AS [Positions For Company Use]
FROM    EDW_PREPROD.aorta.CoverallUsRiskAutoIsoData
INNER JOIN EDW_PREPROD.dbo.LOOKUP_STAT_INSURER_FEIN_NAIC_ISO_ISS ON COMPANY_NAME = Insurer_Name


