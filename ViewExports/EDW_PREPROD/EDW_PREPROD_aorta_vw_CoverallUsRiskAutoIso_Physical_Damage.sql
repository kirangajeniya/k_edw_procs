
CREATE VIEW aorta.vw_CoverallUsRiskAutoIso_Physical_Damage
AS

SELECT  INSURER_ISO AS [Company Number] ,
        1 AS [Transaction Type Code] ,
        '' AS [Accounting Date] ,
        pol.EFFECTIVE_DATE AS [Inception Date] ,
        pol.TRANS_EFFECTIVE_DATE AS [Transaction Effective Date] ,
        pol.EXPIRATION_DATE AS [Transaction Expiration Date] ,
        CASE acov.COVERAGE_CODE
			WHEN 'OTC' THEN otc.RISK_STATE 
			WHEN 'COLL' THEN coll.RISK_STATE 
		END AS [State Code] ,												-- OTC
        CASE WHEN COMPOSITE_RATING = 'Y' THEN NULL
             WHEN COMPOSITE_RATING = 'N' THEN TERRITORY_CODE
             ELSE '??'
        END AS [Territory Code] ,
        10 AS [Type of Policy Code] ,
        CASE acov.COVERAGE_CODE
			WHEN 'OTC' THEN otc.AS_LOB 
			WHEN 'COLL' THEN coll.ASLOB
		END AS [Annual Statement Line of Business Code] ,						-- OTC
        CASE acov.COVERAGE_CODE
			WHEN 'OTC' THEN otc.CSP_SUBLINE_CODE 
			WHEN 'COLL' THEN coll.CSP_SUBLINE_CODE 
		END AS [Commercial Statistical Plan (CSP) Subline Code] ,		-- OTC
        CASE 
			WHEN crs.MMY_COMP_RISK_CLASS_CODE IS NOT NULL THEN crs.MMY_COMP_RISK_CLASS_CODE
			WHEN acov.COVERAGE_CODE = 'OTC' AND otc.CLASSIFICATION_CODE IS NOT NULL THEN otc.CLASSIFICATION_CODE			
			WHEN acov.COVERAGE_CODE = 'COLL' AND coll.CLASSIFICATION_CODE IS NOT NULL THEN coll.CLASSIFICATION_CODE			
			ELSE '??????' 
		END AS [Classification Code] ,													-- OTC
        CASE acov.COVERAGE_CODE
			WHEN 'OTC' THEN otc.STAT_CODE 
		END AS [Coverage Code-Other Than Collision] ,							-- OTC
        CASE acov.COVERAGE_CODE
			WHEN 'COLL' THEN coll.STAT_CODE
		END AS [Coverage Code-Collision] ,
        CASE acov.COVERAGE_CODE
			WHEN 'OTC' THEN otc.STATE_EXCEPTION 
			WHEN 'COLL' THEN coll.STATE_EXCEPTION 
		END AS [State Exception Code] ,
        otc.ANTI_THEFT_DEVICE_CODE AS [Anti-Theft Device Code ] ,
        CASE 
			WHEN acov.COVERAGE_CODE = 'OTC' AND COALESCE(crs.MMY_COMP_RISK_CLASS_CODE, otc.CLASSIFICATION_CODE) IN (7987, 7988) THEN bir.BUSI_INRPT_NO_OF_DAYS_CODE
			WHEN acov.COVERAGE_CODE = 'OTC' AND otc.AGE_GROUP_CODE IS NOT NULL THEN otc.AGE_GROUP_CODE
			WHEN acov.COVERAGE_CODE = 'COLL' AND COALESCE(crs.MMY_COMP_RISK_CLASS_CODE, coll.CLASSIFICATION_CODE) IN (7987, 7988) THEN bir.BUSI_INRPT_NO_OF_DAYS_CODE
			WHEN acov.COVERAGE_CODE = 'COLL' AND coll.VEHICLE_AGE_GROUP_CODE IS NOT NULL THEN otc.AGE_GROUP_CODE
			ELSE NULL
		END AS [Age Code/Extended Business Income Number of Days Code/Building and Open Lots Code ] ,
        CASE acov.COVERAGE_CODE
			WHEN 'OTC' THEN otc.PER_RATING_UNIT_CODE 
			WHEN 'COLL' THEN coll.VALUE_RATING_UNIT_CODE 
		END AS [Value Per Rating Unit Codes/original unpaid balance code/stated amount identifier] ,
        CASE
			WHEN TERRITORY_CODE = 999 THEN otc.ZONE_RATING_CODE
			WHEN pol.EFFECTIVE_DATE > '2017-01-01' AND veh.VEHICLE_SIZE = 'Light Trucks' AND veh.VEHICLE_TYPE = 'Private Passenger' THEN veh.TNC_INDICATOR_CODE
		END AS [Zone Rating Code/Ride Sharing Arrangements Indicator ] ,
        CASE
			WHEN veh_cov.STATED_AMOUNT IS NOT NULL THEN RIGHT('000' + CAST(veh_cov.STATED_AMOUNT/1000 AS VARCHAR(30)),3) 
			WHEN veh_cov.ORG_COST_NEW IS NOT NULL THEN RIGHT('000' + CAST(veh_cov.ORG_COST_NEW/1000 AS VARCHAR(30)),3) 
		END AS [Price Bracket (Original Cost New/Stated Amount) Code/Business Interruption Exposure Code  ] ,
        CASE
			WHEN cov.MCO_RATING_ID IN (2,8) THEN veh_count_excl.EXCL_VEHICLE_COUNT 
		END AS [Number of Powered Vehicles on the Policy ] ,
        
        cov.MCO_RATING_ID AS [Rating Identification Code ] ,
        CASE 
			WHEN acov.COVERAGE_CODE = 'OTC' THEN otc.DEDUCTIBLE 
			WHEN acov.COVERAGE_CODE = 'COLL' AND TERRITORY_CODE IN (000,050,99) THEN vadr.ZIP_CODE
		END AS [Deductible Amount/ZIP Code] ,
        NULL AS [Transaction Effective Day] ,
        NULL AS [Transaction Expiration Day] ,
        NULL AS [MGA Indicator] ,
        lob.MOA_TERRORISM_COVERAGE_CODE AS [Terrorism Coverage Code] ,
        scr.SCR_TOTAL_MODIFIER AS [Schedule Rating Modification] ,
        otc.EXPOSURE AS [Exposure] ,
        cov.MCO_RATE_MODIFICATION_FACTOR AS [Rating Modification Factor] ,
        otc.LOSS_COST_MULTIPLIER AS [Rate Departure Factor/Company Loss Cost Multiplier ] ,
        pol.STAT_TRANSACTION_ID AS [Transaction ID (TX)] ,
        otc.TRANSACTION_PREMIUM AS [Other Than Collision Premium Amount ] ,
        coll.TRANSACTION_PREMIUM AS [Collision Premium Amount ] ,
        pol.NAIC_CODE AS [North American Industrial Classification System (NAICS) Code/Standard Industrial Classification (SIC)] ,
        pol.DISPLAY_POLICY_NUMBER AS [Premium Record Identification] ,
        veh.VEHICLE_NO AS [Positions For Company Use]
FROM    AW_SRC.ca.VW_MIS_QUOTE_POLICIES pol
        INNER JOIN AW_SRC.ca.RT_MIS_CA_ALL_COVERAGES acov ON pol.ENTITY_REFERENCE = acov.ENTITY_REFERENCE
        INNER JOIN AW_SRC.ca.RT_MIS_VEHICLES veh ON pol.ENTITY_REFERENCE = veh.ENTITY_REFERENCE
											AND veh.VEHICLE_NO = acov.VEHICLE_NO
        INNER JOIN AW_SRC.ca.MIS_POLICIES mpol ON pol.ENTITY_REFERENCE = mpol.MPO_POLICY_REFERENCE
        INNER JOIN AW_SRC.ca.MIS_LOB_CA lob ON lob.MOA_ENTITY_REFERENCE = pol.ENTITY_REFERENCE
        LEFT JOIN AW_SRC.ca.RT_MIS_ADDRESSES vadr ON pol.ENTITY_REFERENCE = vadr.ENTITY_REFERENCE
                                                     AND vadr.FK_COLUMN_NAME = 'VEHICLE_ADDRESS'
                                                     AND vadr.FK_COLUMN_VALUE = veh.GID
        LEFT JOIN AW_SRC.ca.RT_MIS_CA_VEHICLE_COVERAGES veh_cov ON veh.GID = veh_cov.FK_COLUMN_VALUE
        INNER JOIN AW_SRC.ca.MIS_COVERAGES cov ON pol.ENTITY_REFERENCE = cov.MCO_POLICY_REFERENCE
                                                  AND acov.COVERAGE_CODE = cov.MCO_CTI_COVERAGE_CODE
                                                  AND acov.ID = CONVERT(INTEGER, SUBSTRING(cov.MCO_COVERAGE_REFERENCE,
                                                              CHARINDEX('_',
                                                              cov.MCO_COVERAGE_REFERENCE)
                                                              + 1,
                                                              LEN(cov.MCO_COVERAGE_REFERENCE)))
        LEFT JOIN AW_SRC.ca.MIS_COMP_RATING_SUMMARY crs ON pol.ENTITY_REFERENCE = crs.MMY_ENTITY_REFERENCE
        LEFT JOIN AW_SRC.ca.RT_MIS_COV_CA_OTC otc ON acov.ENTITY_REFERENCE = otc.ENTITY_REFERENCE
                                                     AND acov.COVERAGE_CODE = otc.COVERAGE_CODE
                                                     AND CONVERT(INTEGER, SUBSTRING(ADDITIONAL_COVERAGE_REF_NO,
                                                              LEN(ADDITIONAL_COVERAGE_REF_NO)
                                                              - CHARINDEX('-',
                                                              REVERSE(ADDITIONAL_COVERAGE_REF_NO))
                                                              + 2,
                                                              LEN(ADDITIONAL_COVERAGE_REF_NO))) = otc.FK_COLUMN_VALUE
        LEFT JOIN AW_SRC.ca.RT_MIS_COV_CA_COLLISION coll ON acov.ENTITY_REFERENCE = coll.ENTITY_REFERENCE
                                                            AND acov.COVERAGE_CODE = coll.COVERAGE_CODE
                                                            AND CONVERT(INTEGER, SUBSTRING(ADDITIONAL_COVERAGE_REF_NO,
                                                              LEN(ADDITIONAL_COVERAGE_REF_NO)
                                                              - CHARINDEX('-',
                                                              REVERSE(ADDITIONAL_COVERAGE_REF_NO))
                                                              + 2,
                                                              LEN(ADDITIONAL_COVERAGE_REF_NO))) = coll.FK_COLUMN_VALUE
        LEFT JOIN AW_SRC.ca.RT_MIS_COV_CA_BUSI_INTRP_RATNG bir ON acov.ENTITY_REFERENCE = bir.ENTITY_REFERENCE
                                                              AND acov.COVERAGE_CODE = bir.COVERAGE_CODE
                                                              AND CONVERT(INTEGER, SUBSTRING(ADDITIONAL_COVERAGE_REF_NO,
                                                              LEN(ADDITIONAL_COVERAGE_REF_NO)
                                                              - CHARINDEX('-',
                                                              REVERSE(ADDITIONAL_COVERAGE_REF_NO))
                                                              + 2,
                                                              LEN(ADDITIONAL_COVERAGE_REF_NO))) = bir.FK_COLUMN_VALUE
        LEFT JOIN AW_SRC.ca.MIS_CA_SCHEDULE_RATING scr ON scr.SCR_ENTITY_REFERENCE = pol.ENTITY_REFERENCE
        INNER JOIN EDW_PREPROD.dbo.LOOKUP_STAT_INSURER_FEIN_NAIC_ISO_ISS ON COMPANY_NAME = Insurer_Name COLLATE DATABASE_DEFAULT
		LEFT JOIN ( SELECT  COUNT(*) AS EXCL_VEHICLE_COUNT ,
                                        veh.ENTITY_REFERENCE
                                FROM    AW_SRC.ca.RT_MIS_VEHICLES veh
                                WHERE   veh.VEHICLE_SIZE NOT IN (
                                        'Service or Utility Trailer',
                                        'Trailers', 'Semitrailers' )
                                GROUP BY veh.ENTITY_REFERENCE
                              ) veh_count_excl ON veh_count_excl.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
WHERE   pol.BOOKING_DATE IS NOT NULL
        AND acov.COVERAGE_CODE IN ( 'OTC', 'COLL' )


