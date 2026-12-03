-- Database: EDW_PREPROD
-- Schema: aorta
-- Procedure: usp_load_CoverAllUsRiskAuto


-- EXEC [aorta].[usp_load_CoverAllUsRiskAuto]

CREATE PROCEDURE [aorta].[usp_load_CoverAllUsRiskAuto]
AS
	DECLARE  @FeedInternalId INT

			 SELECT   veh.ENTITY_REFERENCE ,
                        veh.GID ,
                        veh.VIN ,
						veh.VEHICLE_NO ,
                        veh.MAKE ,
                        veh.MODEL ,
                        veh.YEAR ,
                        cov.COVERAGE_CODE ,
                        covotc.STAT_CODE ,
                        covotc.GLASS_DED_APPLY ,
                        veh_cov.OTC ,
                        veh_cov.TOWING_AND_LABOR ,
                        covtow.LIMIT ,
                        covotc.LOSS_TYPE ,
                        cov.DEDUCTIBLE
			   INTO #OTC_COVERAGE_CODE
               FROM     AW_SRC.ca.RT_MIS_VEHICLES veh
                        INNER JOIN AW_SRC.ca.RT_MIS_CA_ALL_COVERAGES cov ON veh.ENTITY_REFERENCE = cov.ENTITY_REFERENCE
                                                              AND cov.VEHICLE_NO = veh.VEHICLE_NO
                        INNER JOIN AW_SRC.ca.RT_MIS_CA_VEHICLE_COVERAGES veh_cov ON veh_cov.VEHICLE_COVERAGE_INFO = veh.GID
                        LEFT JOIN AW_SRC.ca.RT_MIS_COV_CA_TOWING_AND_LABOR covtow ON cov.GID = covtow.GID
                                                              AND covtow.ENTITY_REFERENCE = cov.ENTITY_REFERENCE
                        LEFT JOIN AW_SRC.ca.RT_MIS_COV_CA_OTC covotc ON cov.GID = covotc.GID
                                                              AND covotc.ENTITY_REFERENCE = cov.ENTITY_REFERENCE
						--INNER JOIN AW_SRC.CA.STG_US_RISK_AUTO stg ON stg.ENTITY_REFERENCE = veh.ENTITY_REFERENCE
						--										AND stg.VIN = veh.VIN
						--										AND stg.VEHICLE_NO = veh.VEHICLE_NO
						--										AND stg.COVERAGE_CODE = cov.COVERAGE_CODE
               WHERE    1 = 1
						--AND veh.ENTITY_REFERENCE = 'PDNCA0000003381011'
                        AND cov.COVERAGE_CODE IN ( 'OTC', 'TOWING' )
             

	

    DELETE FROM  EDW_PREPROD.aorta.CoverallUsRiskAuto
    WHERE ENTITY_REFERENCE IN (SELECT DISTINCT ENTITY_REFERENCE COLLATE DATABASE_DEFAULT FROM AW_SRC.ca.STG_US_RISK_AUTO) 

    SELECT  @FeedInternalId = COALESCE(MAX(AW_FEED_INTERNAL_ID) + 1, 1)
    FROM    EDW_PREPROD.aorta.CoverAllUsRiskAuto;
            
    INSERT  INTO EDW_PREPROD.aorta.CoverAllUsRiskAuto
            ( AW_FEED_INTERNAL_ID ,
              AW_FEED_TYPE_NAME ,
              AW_HASHVALUE ,
              ENTITY_REFERENCE ,
              POLICY_NUMBER ,
              POLICY_GID ,
              COVERAGE_GID ,
              POLICY_DATE_CREATED ,
              POLICY_DATE_MODIFIED ,
              DISPLAY_POLICY_NUMBER ,
              RENEWAL_COUNTER ,
              REVISION_NUMBER ,
              POLICY_TYPE_CD ,
              VEHICLE_NO ,
              VIN ,
              VEHICLE_YEAR ,
              VEHICLE_MAKE ,
              VEHICLE_MODEL ,
              VEHICLE_AGE ,
              AGE_CODE ,
              VEHICLE_USAGE_RADIUS ,
              VEHICLE_RISK_STATE ,
              POLICY_RISK_STATE ,
              VEHICLE_ANTI_THEFT_DISCOUNT ,
              VEHICLE_MECH_LIFT_INDICATOR ,
              VEHICLE_CLASSIFICATION_CD ,
              COMPANY_CD ,
              COMPANY_NUMBER ,
              EXP_RATING_MOD_CD ,
              POLICY_INCEPTION_DATE ,
              POLICY_EXPIRATION_DATE ,
              TRANSACTION_EFFECTIVE_DATE ,
              VEHICLE_COST_NEW ,
              ORIG_COST_NEW_CODE ,
              VEHICLE_TERRITORY_CD ,
              VEHICLE_TERRITORY ,
              TRANSACTION_CD ,
              TRANSACTION_DESC ,
              RISK_TYPE ,
              VALUE_PER_RATING_UNIT_CD ,
              INSURED_ZIP_CODE ,
              ZONE_RATING_CODE ,
              COVERAGE_CODE ,
              TRANSACTION_PREMIUM ,
              DEDUCTIBLE ,
              RISK_STATE ,
              LIMIT ,
              BI_EACH_OCC_LIMIT ,
              PROPERTY_DAM_LIMIT ,
              ZONE_RATED ,
              BODILY_INJURY_LIMIT ,
              PROPERTY_DAMAGE_LIMIT ,
              PIP_LIMIT_CODE ,
              UM_LIMITS_CODE ,
              UIM_LIMITS_CODE ,
              MEDPAY_LIMIT_CODE ,
              DEDUCTIBLE_CODE ,
              RATING_BASIS_CODE ,
              EXPOSURE ,
              ASLOB ,
              STATE_EXCEPTION ,
              LIMITS_IDENTIFIER_CODE ,
              LOSS_COST_MULTIPLIER ,
              RISK_SUB_TYPE ,
              PASSIVE_RESRTRAINT_DEVICE ,
              ALL_OTHER_RATING_MOD_FACT ,
              CAR_ID_CODE ,
              AGG_LIMIT_ID_CODE ,
              SIC_CODE ,
              SUBLINE ,
              POLICY_TYPE_CODE ,
              TRANS_EFFECTIVE_DATE ,
              TRANS_EXPIRATION_DATE ,
              SYMBOL_CODE ,
              TRANSACTION_ID ,
              PIP_RATING_BASIS_CODE ,
              PRODUCER_CODE ,
              VALUE_PER_RATING_UNIT_CODE ,
              SCHEDULE_RATING_MODIFICATION ,
              PRE_INSURANCE_INSPECTION_ID ,
              RATING_MODIFICATION_FACTOR ,
              PIP_COVERAGE_CODE ,
              SECONDARY_CLASS_CODE ,
              POLLUTION_LIAB_COVERAGE_CODE ,
              RATING_IDENTIFICATION_CODE ,
              TERRORISM_COVERAGE_CODE ,
              TRANSACTION_TYPE_CODE ,
              TYPE_OF_RISK_CODE ,
              ACCOUNTING_DATE ,
              PREMIUM_TOWN_CODE ,
              COLLISION_COVERAGE_CODE ,
              OTHER_THAN_COLLISION_COVERAGE_CODE ,
              COVERAGE_CODE_STAT ,
              BODILY_INJURY_LIMITS_CODE ,
              PROPERTY_DAMAGE_LIMIT_CODE ,
			  BOOKING_DATE ,
			  VEHICLE_SIZE ,
			  HIRED_AUTO_TYPE ,
		      NUMBER_OF_EMPLOYEES,
			  COMBINED_SINGLE_LIMIT_DISP--,
--			  ANTI_THEFT_MASS_CODE
            )
            SELECT  DISTINCT 
				@FeedInternalId AS AW_FEED_INTERNAL_ID ,
                    'CoverAll US Auto Risk' AS AW_FEED_TYPE_NAME ,
                    s.AW_HASHVALUE ,
                    s.ENTITY_REFERENCE ,
                    s.POLICY_NUMBER ,
                    s.POLICY_GID ,
                    s.COVERAGE_GID ,
                    s.POLICY_DATE_CREATED ,
                    s.POLICY_DATE_MODIFIED ,
                    COALESCE (rn.ORIGINAL_POLICY_NUMBER, s.DISPLAY_POLICY_NUMBER) ,
                    s.RENEWAL_COUNTER ,
                    s.REVISION_NUMBER ,
                    s.POLICY_TYPE_CD ,
                    s.VEHICLE_NO ,
                    s.VIN ,
                    s.VEHICLE_YEAR ,
                    s.VEHICLE_MAKE ,
                    s.VEHICLE_MODEL ,
                    s.VEHICLE_AGE ,
                    s.AGE_CODE ,
                    s.VEHICLE_USAGE_RADIUS ,
                    s.VEHICLE_RISK_STATE ,
                    s.POLICY_RISK_STATE ,
                    s.VEHICLE_ANTI_THEFT_DISCOUNT ,
                    s.VEHICLE_MECH_LIFT_INDICATOR ,
                    s.VEHICLE_CLASSIFICATION_CD ,
                    s.COMPANY_CD ,
                    s.COMPANY_NUMBER ,
                    s.EXP_RATING_MOD_CD ,
                    s.POLICY_INCEPTION_DATE ,
                    s.POLICY_EXPIRATION_DATE ,
                    s.TRANSACTION_EFFECTIVE_DATE ,
                    s.VEHICLE_COST_NEW ,
                    s.ORIG_COST_NEW_CODE ,
                    s.VEHICLE_TERRITORY_CD ,
                    s.VEHICLE_TERRITORY ,
                    s.TRANSACTION_CD ,
                    s.TRANSACTION_DESC ,
                    s.RISK_TYPE ,
                    s.VALUE_PER_RATING_UNIT_CD ,
                    s.INSURED_ZIP_CODE ,
                    s.ZONE_RATING_CODE ,
                    s.COVERAGE_CODE ,
                    s.TRANSACTION_PREMIUM ,
                    s.DEDUCTIBLE ,
                    s.RISK_STATE ,
                    s.LIMIT ,
                    s.BI_EACH_OCC_LIMIT ,
                    s.PROPERTY_DAM_LIMIT ,
                    s.ZONE_RATED ,
                    s.BODILY_INJURY_LIMIT ,
                    s.PROPERTY_DAMAGE_LIMIT ,
                    s.PIP_LIMIT_CODE ,
					CASE s.COVERAGE_CODE
						WHEN 'UM' THEN COALESCE(lcma.CODE, 49)
						ELSE '00'
					END AS UM_LIMITS_CODE,
     --               CASE 
					--	WHEN s.COVERAGE_CODE = 'MEDPAY' AND s.BODILY_INJURY_LIMIT = 0 THEN '??'
					--	WHEN s.COVERAGE_CODE = 'MEDPAY' AND s.BODILY_INJURY_LIMIT IS NULL THEN '??'
					--	WHEN s.COVERAGE_CODE = 'MEDPAY' THEN COALESCE(lim_medpay.CODE, '49')
					--	ELSE '00'
					--END AS UIM_LIMITS_CODE ,
					s.UIM_LIMITS_CODE AS MEDPAY_LIMIT_CODE,
					COALESCE(s.MEDPAY_LIMIT_CODE, '00') ,
					--CASE 
					--	WHEN s.COVERAGE_CODE = 'MEDPAY' AND s.BODILY_INJURY_LIMIT = 0 THEN '??'
					--	WHEN s.COVERAGE_CODE = 'MEDPAY' AND s.BODILY_INJURY_LIMIT IS NULL THEN '??'
					--	WHEN s.COVERAGE_CODE = 'MEDPAY' THEN COALESCE(lim_medpay.CODE, '49')
					--	ELSE '00'
					--END AS MEDPAY_LIMIT_CODE ,
                    s.DEDUCTIBLE_CODE ,
                    s.RATING_BASIS_CODE ,
                    s.EXPOSURE ,
                    s.ASLOB ,
                    s.STATE_EXCEPTION ,
                    COALESCE(s.LIMITS_IDENTIFIER_CODE, '??') ,
                    s.LOSS_COST_MULTIPLIER ,
                    s.RISK_SUB_TYPE ,
                    s.PASSIVE_RESRTRAINT_DEVICE ,
                    s.ALL_OTHER_RATING_MOD_FACT ,
                    s.CAR_ID_CODE ,
					CASE 
						WHEN VEHICLE_CLASSIFICATION_CD = '999000' THEN '0'
						WHEN s.LIMITS_IDENTIFIER_CODE = '2' AND s.VEHICLE_CLASSIFICATION_CD IN ('7301','7302','7311','7312','7321','7322','7331','7332',
																							'7820','7821','7830','7831','7341','7342','7351','7352',
																							'7361','7362','7808','7809','7810','7811','7812','7813',
																							'0708','0709','0704','0705','0750','7070') THEN '9'
						ELSE '0'
					END AS AGG_LIMIT_ID_CODE ,
                    --s.AGG_LIMIT_ID_CODE ,
                    s.SIC_CODE ,
                    s.SUBLINE ,
                    s.POLICY_TYPE_CODE ,
                    s.TRANS_EFFECTIVE_DATE ,
                    s.TRANS_EXPIRATION_DATE ,
                    s.SYMBOL_CODE ,
                    s.TRANSACTION_ID ,
                    s.PIP_RATING_BASIS_CODE ,
                    s.PRODUCER_CODE ,
                    s.VALUE_PER_RATING_UNIT_CODE ,
                    s.SCHEDULE_RATING_MODIFICATION ,
                    s.PRE_INSURANCE_INSPECTION_ID ,
                    s.RATING_MODIFICATION_FACTOR ,
                    s.PIP_COVERAGE_CODE ,
                    s.SECONDARY_CLASS_CODE ,
                    s.POLLUTION_LIAB_COVERAGE_CODE ,
                    s.RATING_IDENTIFICATION_CODE ,
                    s.TERRORISM_COVERAGE_CODE ,
                    s.TRANSACTION_TYPE_CODE ,
                    s.TYPE_OF_RISK_CODE ,
                    s.ACCOUNTING_DATE ,
                    s.PREMIUM_TOWN_CODE ,
                    CASE
						WHEN s.COVERAGE_CODE IN ('DOC-COLL','HA-COLL') THEN '099'
						ELSE s.COLLISION_COVERAGE_CODE
					END ,
                    CASE
						WHEN s.COVERAGE_CODE IN ('DOC-OTC','HA-OTC') THEN '089'
						WHEN s.COVERAGE_CODE IN ('RENT-MA') THEN '083'
						ELSE s.OTHER_THAN_COLLISION_COVERAGE_CODE 
					END,
                    s.COVERAGE_CODE_STAT ,
                     CASE 
						WHEN s.LIMITS_IDENTIFIER_CODE = 2 AND s.COVERAGE_CODE = 'LIAB' THEN COALESCE(lim_csl.CODE,'??')
						WHEN s.LIMITS_IDENTIFIER_CODE=  3 AND s.COVERAGE_CODE = 'LIAB' THEN COALESCE(lim_bi.CODE,'??')
						WHEN s.LIMITS_IDENTIFIER_CODE = 2 AND s.COVERAGE_CODE = 'LIAB-DISCOUNT' THEN COALESCE(lim_csl.CODE,'??')
						WHEN s.LIMITS_IDENTIFIER_CODE=  3 AND s.COVERAGE_CODE = 'LIAB-DISCOUNT' THEN COALESCE(lim_bi.CODE,'??')
						ELSE '??'
					END  AS BODILY_INJURY_LIMITS_CODE ,
                    CASE 
						WHEN s.COVERAGE_CODE IN ('LIAB','LIABPD') AND s.DEDUCTIBLE > 0 THEN '08'
						WHEN s.COVERAGE_CODE IN ('LIAB','LIABPD') AND s.LIMITS_IDENTIFIER_CODE = 2 THEN '00'
						WHEN s.COVERAGE_CODE IN ('LIAB','LIABPD') AND s.LIMITS_IDENTIFIER_CODE = 3 THEN COALESCE(lim_pd.CODE,'??')
						WHEN s.COVERAGE_CODE IN ('LIAB','LIABPD') AND s.PROPERTY_DAMAGE_LIMIT > 0 THEN COALESCE(lim_pd.CODE,'??')
						ELSE '??'
					END AS PROPERTY_DAMAGE_LIMIT_CODE ,
				    s.BOOKING_DATE ,
					s.VEHICLE_SIZE ,
					s.HIRED_AUTO_TYPE ,
					s.NUMBER_OF_EMPLOYEES,
					s.COMBINED_SINGLE_LIMIT_DISP--,
--					s.ANTI_THEFT_MASS_CODE
            FROM    AW_SRC.ca.STG_US_RISK_AUTO s                                                   
					LEFT JOIN AW_SRC.ca.LOOKUP_LIMITS_CODE_MASS_AUTO lcma ON s.COVERAGE_CODE = lcma.COVERAGE_CODE
						AND s.BODILY_INJURY_LIMIT = lcma.PER_CLAIM
						AND s.BI_EACH_OCC_LIMIT = lcma.PER_ACCIDENT
					LEFT JOIN AW_SRC.ca.LOOKUP_POLICY_NUMBER_RENEWALS rn ON s.DISPLAY_POLICY_NUMBER = rn.RENEWAL_POLICY_NUMBER
					LEFT JOIN AW_SRC.ca.LOOKUP_LIMITS_CODE_MASS_AUTO lim_csl ON s.COMBINED_SINGLE_LIMIT_DISP = lim_csl.PER_ACCIDENT
						AND lim_csl.COVERAGE_CODE = 'CSL'
					LEFT JOIN AW_SRC.ca.LOOKUP_LIMITS_CODE_MASS_AUTO lim_bi ON s.COMBINED_SINGLE_LIMIT_DISP = lim_bi.PER_ACCIDENT
						AND lim_bi.COVERAGE_CODE = 'BI'
					LEFT JOIN AW_SRC.ca.LOOKUP_LIMITS_CODE_MASS_AUTO lim_pd ON s.PROPERTY_DAMAGE_LIMIT = lim_pd.PER_ACCIDENT
						AND lim_pd.COVERAGE_CODE = 'PD'
					LEFT JOIN AW_SRC.ca.LOOKUP_LIMITS_CODE_MASS_AUTO lim_medpay ON s.BODILY_INJURY_LIMIT = lim_medpay.PER_ACCIDENT
						AND lim_medpay.COVERAGE_CODE = 'MEDPAY'
            WHERE   1 = 1
		

UPDATE  rsk
SET     EXP_RATING_MOD_CD = CASE WHEN rsk.ASLOB IN (194,193)
                                      AND rsk.RATING_IDENTIFICATION_CODE IN (1, 7 )
                                      AND COALESCE(erdLiab.OVERRIDE_EXPERIENCE_FACTOR,erdLiab194.OVERRIDE_EXPERIENCE_FACTOR,0) <> 0 THEN COALESCE(erdLiab.OVERRIDE_EXPERIENCE_FACTOR,erdLiab194.OVERRIDE_EXPERIENCE_FACTOR,0) * 100
                                 WHEN rsk.ASLOB IN (194,193)
                                      AND rsk.RATING_IDENTIFICATION_CODE IN (1, 7 )
                                      AND COALESCE(erdLiab.OVERRIDE_EXPERIENCE_FACTOR,erdLiab194.OVERRIDE_EXPERIENCE_FACTOR,0) = 0  THEN COALESCE(erdLiab.EXPERIENCE_FACTOR,erdLiab194.EXPERIENCE_FACTOR,0) * 100
                                 WHEN rsk.ASLOB IN (194,193)
                                      AND rsk.RATING_IDENTIFICATION_CODE IN (0, 9 ) THEN 100
                                 WHEN rsk.ASLOB = 212
                                      AND rsk.RATING_IDENTIFICATION_CODE IN (1, 7 ) AND COALESCE(erdPd.OVERRIDE_EXPERIENCE_FACTOR, 0) <> 0 THEN erdPd.OVERRIDE_EXPERIENCE_FACTOR * 100
                                 WHEN rsk.ASLOB = 212
                                      AND rsk.RATING_IDENTIFICATION_CODE IN (1, 7 ) AND COALESCE(erdPd.OVERRIDE_EXPERIENCE_FACTOR, 0) = 0 THEN erdPd.EXPERIENCE_FACTOR * 100
                                 WHEN rsk.ASLOB = 212
                                      AND rsk.RATING_IDENTIFICATION_CODE IN (0, 9 ) THEN 100
                            END
FROM    EDW_PREPROD.aorta.CoverAllUsRiskAuto rsk
		LEFT JOIN AW_SRC.ca.RT_MIS_EXP_RATING_DETAILS erdLiab ON rsk.ENTITY_REFERENCE = erdLiab.ENTITY_REFERENCE COLLATE DATABASE_DEFAULT
                                                              AND rsk.ASLOB = 193
															  AND erdLiab.FK_COLUMN_NAME = 'LIAB_EXP_RATING'
        LEFT JOIN AW_SRC.ca.RT_MIS_EXP_RATING_DETAILS erdLiab194 ON rsk.ENTITY_REFERENCE = erdLiab194.ENTITY_REFERENCE COLLATE DATABASE_DEFAULT
                                                              AND rsk.ASLOB = 194
                                                              AND erdLiab194.FK_COLUMN_NAME = 'LIAB_EXP_RATING'
        LEFT JOIN AW_SRC.ca.RT_MIS_EXP_RATING_DETAILS erdPd ON rsk.ENTITY_REFERENCE = erdPd.ENTITY_REFERENCE COLLATE DATABASE_DEFAULT
                                                              AND rsk.ASLOB = 212
                                                              AND erdPd.FK_COLUMN_NAME = 'PHY_DAM_EXP_RATING'
WHERE rsk.ENTITY_REFERENCE IN (SELECT DISTINCT ENTITY_REFERENCE COLLATE DATABASE_DEFAULT FROM AW_SRC.ca.STG_US_RISK_AUTO)


    
UPDATE  rsk
SET     rsk.OTHER_THAN_COLLISION_COVERAGE_CODE = lkpotc.MASS_OTC_COVERAGE_CODE
FROM    #OTC_COVERAGE_CODE otc
	LEFT JOIN  #OTC_COVERAGE_CODE tow ON tow.ENTITY_REFERENCE = otc.ENTITY_REFERENCE
                                               AND tow.VIN = otc.VIN
                                               AND tow.VEHICLE_NO = otc.VEHICLE_NO
                                               AND tow.COVERAGE_CODE = 'TOWING'
	LEFT JOIN AW_SRC.ca.LOOKUP_COVERALL_OTC_COVERAGE_CODE_MASS lkpotc ON lkpotc.GLASS_DEDUCTIBLE_APPLIES = otc.GLASS_DED_APPLY
                                                              AND lkpotc.TOWING_AND_LABOR_INDICATOR = COALESCE(otc.TOWING_AND_LABOR,'N')
                                                              AND lkpotc.TOWING_AND_LABOR_LIMIT = COALESCE(tow.LIMIT,0)
                                                              AND lkpotc.OTHER_THAN_COLLISION_INDICATOR = otc.OTC
                                                              AND lkpotc.TYPE = otc.LOSS_TYPE
                                                              AND lkpotc.DEDUCTIBLE = otc.DEDUCTIBLE
	INNER JOIN EDW_PREPROD.aorta.CoverallUsRiskAuto rsk ON otc.ENTITY_REFERENCE = rsk.ENTITY_REFERENCE COLLATE DATABASE_DEFAULT
                                                              AND otc.VEHICLE_NO = rsk.VEHICLE_NO
                                                              AND otc.COVERAGE_CODE = rsk.COVERAGE_CODE COLLATE DATABASE_DEFAULT
WHERE otc.COVERAGE_CODE = 'OTC'
AND	otc.DEDUCTIBLE IN (300, 500, 1000,2000 )

UPDATE  rsk
SET     rsk.OTHER_THAN_COLLISION_COVERAGE_CODE = lkpotc.MASS_OTC_COVERAGE_CODE                                                 
FROM    #OTC_COVERAGE_CODE otc
	LEFT JOIN  #OTC_COVERAGE_CODE tow ON tow.ENTITY_REFERENCE = otc.ENTITY_REFERENCE
                                               AND tow.VIN = otc.VIN
                                               AND tow.VEHICLE_NO = otc.VEHICLE_NO
                                               AND tow.COVERAGE_CODE = 'TOWING'
	LEFT JOIN AW_SRC.ca.LOOKUP_COVERALL_OTC_COVERAGE_CODE_MASS lkpotc ON lkpotc.GLASS_DEDUCTIBLE_APPLIES = otc.GLASS_DED_APPLY
                                                              AND lkpotc.TOWING_AND_LABOR_INDICATOR = COALESCE(otc.TOWING_AND_LABOR,'N')
                                                              AND lkpotc.TOWING_AND_LABOR_LIMIT = COALESCE(tow.LIMIT,0)
                                                              AND lkpotc.OTHER_THAN_COLLISION_INDICATOR = otc.OTC
                                                              AND lkpotc.TYPE = otc.LOSS_TYPE
															  AND lkpotc.DEDUCTIBLE IS NULL
	INNER JOIN EDW_PREPROD.aorta.CoverallUsRiskAuto rsk ON otc.ENTITY_REFERENCE = rsk.ENTITY_REFERENCE COLLATE DATABASE_DEFAULT
                                                              AND otc.VEHICLE_NO = rsk.VEHICLE_NO
                                                              AND otc.COVERAGE_CODE = rsk.COVERAGE_CODE COLLATE DATABASE_DEFAULT
WHERE otc.COVERAGE_CODE = 'OTC'
AND	otc.DEDUCTIBLE NOT IN (300, 500, 1000,2000 )


UPDATE  rsk
SET     rsk.OTHER_THAN_COLLISION_COVERAGE_CODE = lkpotc.MASS_OTC_COVERAGE_CODE                                                   
FROM    #OTC_COVERAGE_CODE tow
	LEFT JOIN  #OTC_COVERAGE_CODE otc ON tow.ENTITY_REFERENCE = otc.ENTITY_REFERENCE
                                               AND tow.VIN = otc.VIN
                                               AND tow.VEHICLE_NO = otc.VEHICLE_NO
                                               AND otc.COVERAGE_CODE = 'OTC'
	LEFT JOIN AW_SRC.ca.LOOKUP_COVERALL_OTC_COVERAGE_CODE_MASS lkpotc ON lkpotc.GLASS_DEDUCTIBLE_APPLIES = COALESCE(otc.GLASS_DED_APPLY,'N')
                                                              AND lkpotc.TOWING_AND_LABOR_INDICATOR = COALESCE(tow.TOWING_AND_LABOR,'N')
                                                              AND lkpotc.TOWING_AND_LABOR_LIMIT = COALESCE(tow.LIMIT,0)
                                                              AND lkpotc.OTHER_THAN_COLLISION_INDICATOR = tow.OTC
                                                              AND lkpotc.TYPE = COALESCE(otc.LOSS_TYPE,'Comprehensive')																  
															  AND lkpotc.DEDUCTIBLE = otc.DEDUCTIBLE														  
	INNER JOIN EDW_PREPROD.aorta.CoverallUsRiskAuto rsk ON tow.ENTITY_REFERENCE = rsk.ENTITY_REFERENCE COLLATE DATABASE_DEFAULT
                                                              AND tow.VEHICLE_NO = rsk.VEHICLE_NO
                                                              AND tow.COVERAGE_CODE = rsk.COVERAGE_CODE COLLATE DATABASE_DEFAULT
WHERE tow.COVERAGE_CODE = 'TOWING'
AND	otc.DEDUCTIBLE IN (300, 500, 1000,2000 )
AND (rsk.OTHER_THAN_COLLISION_COVERAGE_CODE IS NULL
			OR rsk.OTHER_THAN_COLLISION_COVERAGE_CODE = '???')

UPDATE  rsk
SET     rsk.OTHER_THAN_COLLISION_COVERAGE_CODE = lkpotc.MASS_OTC_COVERAGE_CODE                                                   
FROM    #OTC_COVERAGE_CODE tow
	LEFT JOIN  #OTC_COVERAGE_CODE otc ON tow.ENTITY_REFERENCE = otc.ENTITY_REFERENCE
                                               AND tow.VIN = otc.VIN
                                               AND tow.VEHICLE_NO = otc.VEHICLE_NO
                                               AND otc.COVERAGE_CODE = 'OTC'
	LEFT JOIN AW_SRC.ca.LOOKUP_COVERALL_OTC_COVERAGE_CODE_MASS lkpotc ON lkpotc.GLASS_DEDUCTIBLE_APPLIES = COALESCE(otc.GLASS_DED_APPLY,'N')
                                                              AND lkpotc.TOWING_AND_LABOR_INDICATOR = COALESCE(tow.TOWING_AND_LABOR,'N')
                                                              AND lkpotc.TOWING_AND_LABOR_LIMIT = COALESCE(tow.LIMIT,0)
                                                              AND lkpotc.OTHER_THAN_COLLISION_INDICATOR = tow.OTC
                                                              AND lkpotc.TYPE = COALESCE(otc.LOSS_TYPE,'Comprehensive')
															  AND lkpotc.DEDUCTIBLE IS NULL
	INNER JOIN EDW_PREPROD.aorta.CoverallUsRiskAuto rsk ON tow.ENTITY_REFERENCE = rsk.ENTITY_REFERENCE COLLATE DATABASE_DEFAULT
                                                              AND tow.VEHICLE_NO = rsk.VEHICLE_NO
                                                              AND tow.COVERAGE_CODE = rsk.COVERAGE_CODE COLLATE DATABASE_DEFAULT
WHERE tow.COVERAGE_CODE = 'TOWING'
AND	COALESCE(otc.DEDUCTIBLE,0) NOT IN (300, 500, 1000,2000 )
AND (rsk.OTHER_THAN_COLLISION_COVERAGE_CODE IS NULL
			OR rsk.OTHER_THAN_COLLISION_COVERAGE_CODE = '???')

UPDATE rsk
SET rsk.COLLISION_COVERAGE_CODE = lkpcoll.MASS_COLLISION_COVERAGE_CODE
FROM    AW_SRC.ca.RT_MIS_QUOTE_POLICIES pol
        INNER JOIN AW_SRC.ca.RT_MIS_CA_ALL_COVERAGES cov ON pol.ENTITY_REFERENCE = cov.ENTITY_REFERENCE
        INNER JOIN AW_SRC.ca.RT_MIS_VEHICLES veh ON pol.ENTITY_REFERENCE = veh.ENTITY_REFERENCE
                                            AND cov.VEHICLE_NO = veh.VEHICLE_NO
		INNER JOIN AW_SRC.ca.RT_MIS_CA_VEHICLE_COVERAGES veh_cov ON veh.GID = veh_cov.VEHICLE_COVERAGE_INFO
        INNER JOIN AW_SRC.ca.RT_MIS_COV_CA_COLLISION covcoll ON cov.GID = covcoll.GID
                                                        AND covcoll.ENTITY_REFERENCE = cov.ENTITY_REFERENCE
        INNER JOIN AW_SRC.ca.LOOKUP_COVERALL_COLL_COVERAGE_CODE_MASS lkpcoll ON veh_cov.COLLISION = lkpcoll.COLLISION_INDICATOR
                                                              AND covcoll.COLLISION_COVERAGE = lkpcoll.COLLISION_COVERAGE
                                                              AND COALESCE(covcoll.WAIVE_COLL_DEDUCTIBLE,'X') = COALESCE(lkpcoll.WAIVER_OF_DEDUCTIBLE,'X')
                                                              AND covcoll.DEDUCTIBLE = lkpcoll.DEDUCTIBLE_AMOUNT
		INNER JOIN EDW_PREPROD.aorta.CoverallUsRiskAuto rsk ON rsk.ENTITY_REFERENCE = pol.ENTITY_REFERENCE COLLATE DATABASE_DEFAULT
														AND rsk.VEHICLE_NO = veh.VEHICLE_NO
														AND rsk.COVERAGE_CODE = cov.COVERAGE_CODE COLLATE DATABASE_DEFAULT
WHERE   1 =1 
        AND covcoll.DEDUCTIBLE IN ( 300, 500, 1000, 2000 )                        
		AND cov.COVERAGE_CODE = 'COLL'


UPDATE rsk
SET rsk.COLLISION_COVERAGE_CODE = lkpcoll.MASS_COLLISION_COVERAGE_CODE
FROM    AW_SRC.ca.RT_MIS_QUOTE_POLICIES pol
        INNER JOIN AW_SRC.ca.RT_MIS_CA_ALL_COVERAGES cov ON pol.ENTITY_REFERENCE = cov.ENTITY_REFERENCE
        INNER JOIN AW_SRC.ca.RT_MIS_VEHICLES veh ON pol.ENTITY_REFERENCE = veh.ENTITY_REFERENCE
                                            AND cov.VEHICLE_NO = veh.VEHICLE_NO
		INNER JOIN AW_SRC.ca.RT_MIS_CA_VEHICLE_COVERAGES veh_cov ON veh.GID = veh_cov.VEHICLE_COVERAGE_INFO
        INNER JOIN AW_SRC.ca.RT_MIS_COV_CA_COLLISION covcoll ON cov.GID = covcoll.GID
                                                        AND covcoll.ENTITY_REFERENCE = cov.ENTITY_REFERENCE
        INNER JOIN AW_SRC.ca.LOOKUP_COVERALL_COLL_COVERAGE_CODE_MASS lkpcoll ON veh_cov.COLLISION = lkpcoll.COLLISION_INDICATOR
                                                              AND covcoll.COLLISION_COVERAGE = lkpcoll.COLLISION_COVERAGE
                                                              AND COALESCE(covcoll.WAIVE_COLL_DEDUCTIBLE,'X') = COALESCE(lkpcoll.WAIVER_OF_DEDUCTIBLE,'X')
		INNER JOIN EDW_PREPROD.aorta.CoverallUsRiskAuto rsk ON rsk.ENTITY_REFERENCE = pol.ENTITY_REFERENCE COLLATE DATABASE_DEFAULT
														AND rsk.VEHICLE_NO = veh.VEHICLE_NO
														AND rsk.COVERAGE_CODE = cov.COVERAGE_CODE COLLATE DATABASE_DEFAULT	
														AND lkpcoll.DEDUCTIBLE_AMOUNT IS NULL													                                                               
WHERE   1 = 1
        AND covcoll.DEDUCTIBLE NOT IN ( 300, 500, 1000, 2000 )                        
		AND cov.COVERAGE_CODE = 'COLL'


UPDATE rsk1
	SET rsk1.COLLISION_COVERAGE_CODE = rsk2.COLLISION_COVERAGE_CODE
FROM EDW_PREPROD.aorta.CoverallUsRiskAuto rsk1
	INNER JOIN EDW_PREPROD.aorta.CoverallUsRiskAuto rsk2 ON rsk1.ENTITY_REFERENCE = rsk2.ENTITY_REFERENCE														
														AND rsk1.VEHICLE_NO = rsk2.VEHICLE_NO	
														AND COALESCE(rsk1.COLLISION_COVERAGE_CODE,'???') <> COALESCE(rsk2.COLLISION_COVERAGE_CODE ,'???')
														AND rsk1.COVERAGE_CODE = 'COLLWDED'
														AND rsk2.COVERAGE_CODE = 'COLL'	


UPDATE EDW_PREPROD.aorta.CoverallUsRiskAuto
SET COLLISION_COVERAGE_CODE = '099'
WHERE COVERAGE_CODE IN ('DOC-COLL','HA-COLL')
AND COLLISION_COVERAGE_CODE != '099'

UPDATE EDW_PREPROD.aorta.CoverallUsRiskAuto
SET OTHER_THAN_COLLISION_COVERAGE_CODE = '089'
WHERE COVERAGE_CODE IN ('DOC-OTC','HA-OTC')
AND COLLISION_COVERAGE_CODE != '089'

UPDATE EDW_PREPROD.aorta.CoverallUsRiskAuto
SET OTHER_THAN_COLLISION_COVERAGE_CODE = '083'
WHERE COVERAGE_CODE IN ('RENT-MA')
AND COLLISION_COVERAGE_CODE != '083'

			

