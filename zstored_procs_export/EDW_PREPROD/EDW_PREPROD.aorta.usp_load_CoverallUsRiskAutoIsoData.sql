-- Database: EDW_PREPROD
-- Schema: aorta
-- Procedure: usp_load_CoverallUsRiskAutoIsoData


CREATE PROCEDURE aorta.usp_load_CoverallUsRiskAutoIsoData
AS
    IF EXISTS ( SELECT  1
                FROM    sys.objects
                WHERE   object_id = OBJECT_ID(N'aorta.CoverallUsRiskAutoIsoData')
                        AND type IN ( N'U', N'V' ) )
        BEGIN
            TRUNCATE TABLE  EDW_PREPROD.aorta.CoverallUsRiskAutoIsoData
        END 

    INSERT  INTO EDW_PREPROD.aorta.CoverallUsRiskAutoIsoData
            ( IAY_INSU_AGNT_END_IND ,
              IAY_NON_INSU_AGNT_IND ,
              MOI_STAT_ZONE_RATING_CODE ,
              MOI_VALUE_RATING_UNIT_CODE ,
              MOI_VEHICLE_AGE_GROUP_CODE ,
              MCO_LOSS_COST_MULTIPLIER ,
              MCO_RATING_ID ,
              MOY_AGGREGATE_LIMIT ,
              MOY_ASLOB ,
              MOY_BI_EACH_OCC_LIMIT ,
              MOY_BI_PREMIUM ,
              MOY_CLASSIFICATION_CODE ,
              MOY_COMBINED_SINGLE_LIMIT_DISP ,
              MOY_CSP_SUBLINE_CODE ,
              MOY_DEDUCTIBLE ,
              MOY_EXPOSURE ,
              MOY_LIABILITY_DEDUCTIBLE_CODE ,
              MOY_LIMIT_CODE ,
              MOY_LIMITS_IDENTIFIER ,
              MOY_LOSS_COST_MULTIPLIER ,
              MOY_MECH_LFT_IND_CODE_LIAB ,
              MOY_PD_PREMIUM ,
              MOY_RISK_STATE ,
              MOY_STATE_EXCEPTION ,
              MOY_USE_SPLIT_LIMITS ,
              MOA_TERRORISM_COVERAGE_CODE ,
              ASLOB ,
              COVERAGE_CODE ,
              CSP_SUBLINE_CODE ,
              DEDUCTIBLE ,
              EXPOSURE ,
              LIMIT ,
              LIMIT_CODE ,
              PIP_DED_CODE ,
              MCO_RATE_MODIFICATION_FACTOR ,
              RATING_BASIS ,
              RISK_STATE ,
              RISK_STATE_STAT_CODE ,
              STAT_ZONE_RATING_CODE ,
              STATE_EXCEPTION ,
              ENTITY_REFERENCE ,
              RENEWAL_COUNTER ,
              REVISION_NUMBER ,
              STAT_TRANSACTION_ID ,
              COMPANY_NAME ,
              COMPOSITE_RATING ,
              DISPLAY_POLICY_NUMBER ,
              EFFECTIVE_DATE ,
              EXPIRATION_DATE ,
              NAIC_CODE ,
              TRANS_EFFECTIVE_DATE ,
              --SCR_TOTAL_MODIFIER ,
              ORG_COST_NEW ,
              STATED_AMOUNT ,
              MMY_COMP_RISK_CLASS_CODE ,
              ZIP_CODE ,
              MECH_LIFT_OPT ,
              VEH_STAT_ZONE_RATING_CODE ,
              TERRITORY_CODE ,
              TNC_INDICATOR_CODE ,
              VEHICLE_NO ,
              VEHICLE_SIZE ,
              VEHICLE_TYPE ,
              VIN ,
              VEHICLE_COUNT ,
              EXCL_VEHICLE_COUNT ,
			  POLICY_DATE_CREATED

            )
            SELECT DISTINCT
                    aeo.IAY_INSU_AGNT_END_IND ,
                    aeo.IAY_NON_INSU_AGNT_IND ,
                    col.MOI_STAT_ZONE_RATING_CODE ,
                    col.MOI_VALUE_RATING_UNIT_CODE ,
                    col.MOI_VEHICLE_AGE_GROUP_CODE ,
                    cov.MCO_LOSS_COST_MULTIPLIER ,
                    cov.MCO_RATING_ID ,
                    liab.MOY_AGGREGATE_LIMIT ,
                    liab.MOY_ASLOB ,
                    liab.MOY_BI_EACH_OCC_LIMIT ,
                    liab.MOY_BI_PREMIUM ,
                    liab.MOY_CLASSIFICATION_CODE ,
                    liab.MOY_COMBINED_SINGLE_LIMIT_DISP ,
                    liab.MOY_CSP_SUBLINE_CODE ,
                    liab.MOY_DEDUCTIBLE ,
                    liab.MOY_EXPOSURE ,
                    liab.MOY_LIABILITY_DEDUCTIBLE_CODE ,
                    liab.MOY_LIMIT_CODE ,
                    liab.MOY_LIMITS_IDENTIFIER ,
                    liab.MOY_LOSS_COST_MULTIPLIER ,
                    liab.MOY_MECH_LFT_IND_CODE_LIAB ,
                    liab.MOY_PD_PREMIUM ,
                    liab.MOY_RISK_STATE ,
                    liab.MOY_STATE_EXCEPTION ,
                    liab.MOY_USE_SPLIT_LIMITS ,
                    lob.MOA_TERRORISM_COVERAGE_CODE ,
                    pip.ASLOB ,
                    pip.COVERAGE_CODE ,
                    pip.CSP_SUBLINE_CODE ,
                    pip.DEDUCTIBLE ,
                    pip.EXPOSURE ,
                    pip.LIMIT ,
                    pip.LIMIT_CODE ,
                    pip.PIP_DED_CODE ,
                    cov.MCO_RATE_MODIFICATION_FACTOR ,
                    pip.RATING_BASIS ,
                    pip.RISK_STATE ,
                    pip.RISK_STATE_STAT_CODE ,
                    pip.STAT_ZONE_RATING_CODE ,
                    pip.STATE_EXCEPTION ,
                    pol.ENTITY_REFERENCE ,
                    pol.RENEWAL_COUNTER ,
                    pol.REVISION_NUMBER ,
                    pol.STAT_TRANSACTION_ID ,
                    pol.COMPANY_NAME ,
                    pol.COMPOSITE_RATING ,
                    pol.DISPLAY_POLICY_NUMBER ,
                    pol.EFFECTIVE_DATE ,
                    pol.EXPIRATION_DATE ,
                    pol.NAIC_CODE ,
                    pol.TRANS_EFFECTIVE_DATE ,
                    --'' AS SCR_TOTAL_MODIFIER ,
                    veh_cov.ORG_COST_NEW ,
                    veh_cov.STATED_AMOUNT ,
                    crs.MMY_COMP_RISK_CLASS_CODE ,
                    vadr.ZIP_CODE ,
                    veh.MECH_LIFT_OPT ,
                    veh.STAT_ZONE_RATING_CODE AS VEH_STAT_ZONE_RATING_CODE ,
                    veh.TERRITORY_CODE ,
                    veh.TNC_INDICATOR_CODE ,
                    veh.VEHICLE_NO ,
                    veh.VEHICLE_SIZE ,
                    veh.VEHICLE_TYPE ,
                    veh.VIN ,
                    veh_count.VEHICLE_COUNT ,
                    veh_count_excl.EXCL_VEHICLE_COUNT,
					pol.DATE_CREATED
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
                    LEFT JOIN AW_SRC.ca.RT_MIS_COV_CA_PIP pip ON acov.ENTITY_REFERENCE = pip.ENTITY_REFERENCE
                                                              AND acov.COVERAGE_CODE = pip.COVERAGE_CODE
                                                              AND CONVERT(INTEGER, SUBSTRING(ADDITIONAL_COVERAGE_REF_NO,
                                                              LEN(ADDITIONAL_COVERAGE_REF_NO)
                                                              - CHARINDEX('-',
                                                              REVERSE(ADDITIONAL_COVERAGE_REF_NO))
                                                              + 2,
                                                              LEN(ADDITIONAL_COVERAGE_REF_NO))) = pip.FK_COLUMN_VALUE
                    LEFT JOIN AW_SRC.ca.RT_MIS_CA_VEHICLE_COVERAGES veh_cov ON veh.GID = veh_cov.FK_COLUMN_VALUE
                    LEFT JOIN AW_SRC.ca.MIS_COMP_RATING_SUMMARY crs ON pol.ENTITY_REFERENCE = crs.MMY_ENTITY_REFERENCE
                    LEFT JOIN ( SELECT  COUNT(*) AS EXCL_VEHICLE_COUNT ,
                                        veh.ENTITY_REFERENCE
                                FROM    AW_SRC.ca.RT_MIS_VEHICLES veh
                                WHERE   veh.VEHICLE_SIZE NOT IN (
                                        'Service or Utility Trailer',
                                        'Trailers', 'Semitrailers' )
                                GROUP BY veh.ENTITY_REFERENCE
                              ) veh_count_excl ON veh_count_excl.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
                    INNER JOIN ( SELECT ENTITY_REFERENCE ,
                                        COUNT(*) AS VEHICLE_COUNT
                                 FROM   ( SELECT DISTINCT
                                                    ENTITY_REFERENCE ,
                                                    VIN
                                          FROM      AW_SRC.ca.RT_MIS_VEHICLES
                                        ) veh_count
                                 GROUP BY ENTITY_REFERENCE
                               ) veh_count ON veh_count.ENTITY_REFERENCE = pol.ENTITY_REFERENCE
            WHERE   pol.BOOKING_DATE IS NOT NULL  
			

