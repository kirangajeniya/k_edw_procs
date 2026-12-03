-- Database: EDW_PREPROD
-- Schema: aorta
-- Procedure: usp_load_CoverallUsRiskAutoIso


CREATE PROCEDURE aorta.usp_load_CoverallUsRiskAutoIso
AS
    DECLARE @FeedInternalId INT

    SELECT  @FeedInternalId = COALESCE(MAX(AW_FEED_INTERNAL_ID) + 1, 1)
    FROM    EDW_PREPROD.aorta.CoverAllUsRiskAutoIso;

    DELETE  FROM aorta.CoverallUsRiskAutoIso
    WHERE   ENTITY_REFERENCE IN ( SELECT    ENTITY_REFERENCE COLLATE DATABASE_DEFAULT
                                  FROM      AW_SRC.ca.RT_MIS_QUOTE_POLICIES
                                  WHERE     DATE_MODIFIED > GETDATE() - 7 )

    INSERT  INTO aorta.CoverallUsRiskAutoIso
            ( AW_FEED_INTERNAL_ID ,
              ENTITY_REFERENCE ,
              DISPLAY_POLICY_NUMBER ,
			  RENEWAL_COUNTER,
			  REVISION_NUMBER,
			  VIN,
			  COVERAGE_CODE,
              COMPANY_CODE ,
              COMPANY_NAME ,
              COMPANY_NUMBER ,
              TRANSACTION_TYPE_CODE ,
              ACCOUNTING_DATE ,
              INCEPTION_DATE ,
              TRANSACTION_EFFECTIVE_DATE ,
              TRANSACTION_EXPIRATION_DATE ,
              STATE_CODE ,
              TERRITORY_CODE ,
              TYPE_OF_POLICY_CODE ,
              ANNUAL_STATEMENT_LINE_OF_BUSINESS_CODE ,
              COMMERCIAL_STATISTICAL_PLAN_SUBLINE_CODE ,
              CLASSIFICATION_CODE ,
              LIMITS_IDENTIFIER ,
              LIMITS_CODES ,
              RESERVED_FOR_FUTURE_USE ,
              LIABILITY_DEDUCTIBLE_CODE ,
              STATE_EXCEPTION_CODE ,
              DRIVER_RECORD_SURCHARGE ,
              OCN ,
              STATED_AMOUNT ,
              GARAGE_AND_DEALERS_AGGREGATE_LIMIT ,
              MECHANICAL_LIFT_INDICATOR ,
              AGE ,
              STATED_AMOUNT_ID ,
              ZONE_RATING ,
              ENDORSEMENT_INDICATOR_CODE ,
              RIDE_SHARING_ARANGEMENTS_INDICATOR ,
              PER_OCCURRENCE_LIMIT ,
              RESERVED_FOR_FUTURE ,
              RATING_ID ,
              RESERVED_FOR_ISO_USE ,
              DEDUCTIBLE_AMOUNT ,
              PER_CLAIMANT_LIMIT ,
              TRANSACTION_EFFECTIVE_DAY ,
              TRANSACTION_EXPIRATION_DAY ,
              MGA_INDICATOR ,
              TERRORISM_COVERAGE_CODE ,
              SCHEDULE_RATING_MODIFICATION ,
              EXPOSURE ,
              RATING_MODIFICATION_FACTOR ,
              LOSS_COST_MULTIPLIER ,
              TRANSACTION_ID ,
              BODILY_INJURY_PREMIUM_AMOUNT ,
              PROPERTY_DAMAGE_PREMIUM_AMOUNT ,
              NAICS ,
              SIC ,
              PREMIUM_RECORD_IDENTIFICATION ,
              POSITIONS_FOR_COMPANY_USE,
			  RISK_STATE_CODE,
			  VEHICLE_TERRITORY_CODE,
			  LIABILITY_DEDUCTIBLE_CODE_OR_VEH_COUNT,
			  TRANSACTION_ID_OR_VEH_COUNT,
			  NUMBER_OF_POWERED_VEHICLES
            )
            SELECT  @FeedInternalId ,
                    pol.ENTITY_REFERENCE ,
                    pol.DISPLAY_POLICY_NUMBER ,
					pol.RENEWAL_COUNTER,
					pol.REVISION_NUMBER,
					veh.VIN,
					cov.MCO_CTI_COVERAGE_CODE,
                    pol.COMPANY_CODE ,
                    pol.COMPANY_NAME ,
                    iso.INSURER_ISO AS COMPANY_NUMBER ,
                    1 AS TRANSACTION_TYPE_CODE ,
                    pol.TRANS_EFFECTIVE_DATE AS ACCOUNTING_DATE ,
                    pol.EFFECTIVE_DATE AS INCEPTION_DATE ,
                    pol.EFFECTIVE_DATE AS TRANSACTION_EFFECTIVE_DATE ,
                    pol.EXPIRATION_DATE AS TRANSACTION_EXPIRATION_DATE ,
                    pol.RISK_STATE AS STATE_CODE ,
                    CASE lob.MOA_COMPOSITE_RATING
                      WHEN 'Y' THEN NULL
                      ELSE loc.TERRITORY_CODE
                    END AS TERRITORY_CODE ,
                    10 AS TYPE_OF_POLICY_CODE ,
                    liab.MOY_ASLOB AS ANNUAL_STATEMENT_LINE_OF_BUSINESS_CODE ,
                    liab.MOY_CSP_SUBLINE_CODE AS COMMERCIAL_STATISTICAL_PLAN_SUBLINE_CODE ,
                    liab.MOY_CLASSIFICATION_CODE AS CLASSIFICATION_CODE ,
                    liab.MOY_LIMITS_IDENTIFIER AS LIMITS_IDENTIFIER ,
                    liab.MOY_LIMIT_CODE AS LIMITS_CODES ,
                    NULL AS RESERVED_FOR_FUTURE_USE ,
                    liab.MOY_LIABILITY_DEDUCTIBLE_CODE AS LIABILITY_DEDUCTIBLE_CODE ,
                    liab.MOY_STATE_EXCEPTION AS STATE_EXCEPTION_CODE ,
                    'XXXXX' AS DRIVER_RECORD_SURCHARGE ,
                    'XXXXX' AS OCN ,
                    'XXXXX' AS STATED_AMOUNT ,
                    liab.MOY_AGGREGATE_LIMIT AS GARAGE_AND_DEALERS_AGGREGATE_LIMIT ,
                    liab.MOY_MECH_LFT_IND_CODE_LIAB AS MECHANICAL_LIFT_INDICATOR ,
                    col.MOI_VEHICLE_AGE_GROUP_CODE AS AGE ,
                    col.MOI_VALUE_RATING_UNIT_CODE AS STATED_AMOUNT_ID ,
                    col.MOI_STAT_ZONE_RATING_CODE AS ZONE_RATING ,
                    aeo.IAY_NON_INSU_AGNT_IND AS ENDORSEMENT_INDICATOR_CODE ,
                    veh.TNC_INDICATOR_CODE AS RIDE_SHARING_ARANGEMENTS_INDICATOR ,
                    CASE WHEN pol.RISK_STATE_STAT_CODE <> '42' THEN NULL
                         WHEN pol.RISK_STATE_STAT_CODE = '42'
                              AND liab.MOY_USE_SPLIT_LIMITS = 'Y'
                         THEN liab.MOY_COMBINED_SINGLE_LIMIT
                         WHEN pol.RISK_STATE_STAT_CODE = '42'
                              AND liab.MOY_USE_SPLIT_LIMITS = 'N'
                         THEN liab.MOY_BI_EACH_OCC_LIMIT
                    END AS PER_OCCURRENCE_LIMIT ,
                    NULL AS RESERVED_FOR_FUTURE ,
                    cov.MCO_RATING_ID AS RATING_ID ,
                    NULL AS RESERVED_FOR_ISO_USE ,
                    CASE WHEN pol.RISK_STATE_STAT_CODE = '42'
                         THEN CONVERT(VARCHAR(256), liab.MOY_DEDUCTIBLE)
                         WHEN pol.RISK_STATE_STAT_CODE <> '42'
                              AND loc.TERRITORY_CODE = '000' THEN NULL
                         WHEN pol.RISK_STATE_STAT_CODE <> '42'
                              AND loc.TERRITORY_CODE = '050' THEN NULL
                         WHEN pol.RISK_STATE_STAT_CODE <> '42'
                              AND loc.TERRITORY_CODE NOT IN ( '000', '050' )
                         THEN vadr.ZIP_CODE
                         ELSE '?????'
                    END AS DEDUCTIBLE_AMOUNT ,
                    'XXXXX' AS PER_CLAIMANT_LIMIT ,
                    pol.TRANS_EFFECTIVE_DATE AS TRANSACTION_EFFECTIVE_DAY ,
                    'XXXXX' AS TRANSACTION_EXPIRATION_DAY ,
                    NULL AS MGA_INDICATOR ,
                    lob.MOA_TERRORISM_COVERAGE_CODE AS TERRORISM_COVERAGE_CODE ,
                    'XXXXX' AS SCHEDULE_RATING_MODIFICATION ,
                    liab.MOY_EXPOSURE AS EXPOSURE ,
                    cov.MCO_RATE_MODIFICATION_FACTOR AS RATING_MODIFICATION_FACTOR ,
                    liab.MOY_LOSS_COST_MULTIPLIER AS LOSS_COST_MULTIPLIER ,
                    pol.STAT_TRANSACTION_ID AS TRANSACTION_ID ,
                    liab.MOY_BI_PREMIUM AS BODILY_INJURY_PREMIUM_AMOUNT ,
                    liab.MOY_PD_PREMIUM AS PROPERTY_DAMAGE_PREMIUM_AMOUNT ,
                    iso.INSURER_NAIC AS NAICS ,
                    'XXXXX' AS SIC ,
                    'XXXXX' AS PREMIUM_RECORD_IDENTIFICATION ,
                    'XXXXX' AS POSITIONS_FOR_COMPANY_USE,
					liab.MOY_STATE_CODE AS RISK_STATE_CODE,
					CASE pol.COMPOSITE_RATING WHEN 'Y' THEN NULL
						WHEN 'N' THEN veh.TERRITORY_CODE
						ELSE '??' END AS VEHICLE_TERRITORY_CODE ,
					CASE 
						WHEN liab.MOY_STATE_CODE = '42' AND (cov.MCO_RATING_ID = 2 OR cov.MCO_RATING_ID = 8)THEN veh_count.VEHICLE_COUNT
						WHEN liab.MOY_STATE_CODE = '42' AND (cov.MCO_RATING_ID = 1 OR cov.MCO_RATING_ID = 9)THEN NULL
						WHEN liab.MOY_STATE_CODE <> '42'THEN liab.MOY_LIABILITY_DEDUCTIBLE_CODE
						ELSE '??'
					END AS LIABILITY_DEDUCTIBLE_CODE_OR_VEH_COUNT,
					CASE 
						WHEN liab.MOY_STATE_CODE = '42' THEN pol.STAT_TRANSACTION_ID
						WHEN liab.MOY_STATE_CODE = '42' AND (cov.MCO_RATING_ID = 2 OR cov.MCO_RATING_ID = 8)THEN veh_count.VEHICLE_COUNT
						WHEN (cov.MCO_RATING_ID = 1 OR cov.MCO_RATING_ID = 9)THEN NULL
						ELSE '??'
					END AS TRANSACTION_ID_OR_VEH_COUNT,
					CASE 
						WHEN liab.MOY_STATE_CODE = '42' AND (cov.MCO_RATING_ID = 2 OR cov.MCO_RATING_ID = 8)THEN veh_count.VEHICLE_COUNT
						WHEN liab.MOY_STATE_CODE = '42' AND (cov.MCO_RATING_ID = 1 OR cov.MCO_RATING_ID = 9)THEN NULL
						ELSE '??'
					END AS NUMBER_OF_POWERED_VEHICLES
            FROM    AW_SRC.ca.RT_MIS_QUOTE_POLICIES pol
                    INNER JOIN EDW_PREPROD.dbo.LOOKUP_STAT_INSURER_FEIN_NAIC_ISO_ISS iso ON pol.COMPANY_CODE = iso.INSURER_SHORT_CODE COLLATE DATABASE_DEFAULT
                    INNER JOIN AW_SRC.ca.RT_MIS_CA_ALL_COVERAGES acov ON pol.ENTITY_REFERENCE = acov.ENTITY_REFERENCE
                    INNER JOIN AW_SRC.ca.MIS_LOB_CA lob ON lob.MOA_ENTITY_REFERENCE = pol.ENTITY_REFERENCE
                    INNER JOIN AW_SRC.ca.MIS_COVERAGES cov ON pol.ENTITY_REFERENCE = cov.MCO_POLICY_REFERENCE
                                                              AND acov.COVERAGE_CODE = cov.MCO_CTI_COVERAGE_CODE
                                                              AND acov.ID = CONVERT(INTEGER, SUBSTRING(cov.MCO_COVERAGE_REFERENCE,
                                                              CHARINDEX('_',
                                                              cov.MCO_COVERAGE_REFERENCE)
                                                              + 1,
                                                              LEN(cov.MCO_COVERAGE_REFERENCE)))
                    LEFT JOIN AW_SRC.ca.RT_MIS_VEHICLES veh ON veh.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
                                                              AND veh.VEHICLE_NO = acov.VEHICLE_NO
                                                              AND veh.ID = CONVERT(INTEGER, SUBSTRING(cov.MCO_RISK_REFERENCE,
                                                              CHARINDEX('_',
                                                              cov.MCO_RISK_REFERENCE)
                                                              + 1,
                                                              LEN(cov.MCO_RISK_REFERENCE)))
                    LEFT JOIN AW_SRC.ca.RT_MIS_ADDRESSES vadr ON pol.ENTITY_REFERENCE = vadr.ENTITY_REFERENCE
                                                              AND vadr.FK_COLUMN_NAME = 'VEHICLE_ADDRESS'
                                                              AND vadr.FK_COLUMN_VALUE = veh.GID
                    LEFT JOIN AW_SRC.ca.MIS_COV_CA_LIABILITY liab ON pol.ENTITY_REFERENCE = liab.MOY_ENTITY_REFERENCE
                                                              AND acov.COVERAGE_CODE = liab.MOY_COVERAGE_CODE
                                                              AND CONVERT(INTEGER, SUBSTRING(ADDITIONAL_COVERAGE_REF_NO,
                                                              LEN(ADDITIONAL_COVERAGE_REF_NO)
                                                              - CHARINDEX('-',
                                                              REVERSE(ADDITIONAL_COVERAGE_REF_NO))
                                                              + 2,
                                                              LEN(ADDITIONAL_COVERAGE_REF_NO))) = liab.MOY_FK_COLUMN_VALUE
                    LEFT JOIN AW_SRC.ca.RT_MIS_LOCATIONS loc ON veh.ENTITY_REFERENCE = loc.ENTITY_REFERENCE
                                                              AND veh.FK_COLUMN_VALUE = loc.FK_COLUMN_VALUE
                                                              AND loc.FK_COLUMN_NAME = 'LOB_CA_LOCATIONS'
                                                              AND veh.FK_COLUMN_NAME = 'LOB_CA_VEHICLES'
                                                              AND veh.C_LOCATION_ID = loc.GID
                    LEFT JOIN AW_SRC.ca.MIS_COV_CA_COLLISION col ON pol.ENTITY_REFERENCE = col.MOI_ENTITY_REFERENCE
                                                              AND acov.COVERAGE_CODE = col.MOI_COVERAGE_CODE
                                                              AND CONVERT(INTEGER, SUBSTRING(ADDITIONAL_COVERAGE_REF_NO,
                                                              LEN(ADDITIONAL_COVERAGE_REF_NO)
                                                              - CHARINDEX('-',
                                                              REVERSE(ADDITIONAL_COVERAGE_REF_NO))
                                                              + 2,
                                                              LEN(ADDITIONAL_COVERAGE_REF_NO))) = col.MOI_FK_COLUMN_VALUE
                    LEFT JOIN AW_SRC.ca.MIS_COV_CA_AEO_LIABILITY aeo ON pol.ENTITY_REFERENCE = aeo.IAY_ENTITY_REFERENCE
                                                              AND acov.COVERAGE_CODE = aeo.IAY_COVERAGE_CODE
                                                              AND CONVERT(INTEGER, SUBSTRING(ADDITIONAL_COVERAGE_REF_NO,
                                                              LEN(ADDITIONAL_COVERAGE_REF_NO)
                                                              - CHARINDEX('-',
                                                              REVERSE(ADDITIONAL_COVERAGE_REF_NO))
                                                              + 2,
                                                              LEN(ADDITIONAL_COVERAGE_REF_NO))) = aeo.IAY_FK_COLUMN_VALUE
					INNER JOIN (SELECT COUNT(*) AS VEHICLE_COUNT, veh.ENTITY_REFERENCE
								FROM AW_SRC.ca.RT_MIS_VEHICLES veh
								WHERE veh.VEHICLE_SIZE NOT IN ('Service or Utility Trailer','Trailers','Semitrailers')
								GROUP BY veh.ENTITY_REFERENCE
								) veh_count ON veh_count.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
            -- WHERE   pol.ENTITY_REFERENCE = 'PAUCA0000002702000'
			WHERE   pol.ENTITY_REFERENCE IN ( SELECT    ENTITY_REFERENCE COLLATE DATABASE_DEFAULT
                                  FROM      AW_SRC.ca.RT_MIS_QUOTE_POLICIES
                                  WHERE     DATE_MODIFIED > GETDATE() - 7 )


